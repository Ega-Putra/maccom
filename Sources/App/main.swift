import SwiftUI
import FinderSync
import UniformTypeIdentifiers

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    // Main-thread state includes queued work and any result dialog still open.
    private var pendingBatches = 0
    private var settingsOpen = false

    private func quitIfIdle() {
        // Allow the current window or open event to finish before terminating.
        DispatchQueue.main.async {
            guard !self.settingsOpen, self.pendingBatches == 0, NSApp.modalWindow == nil else { return }
            NSApp.terminate(nil)
        }
    }

    let progress = CompressionProgress()
    let queue = DispatchQueue(label: "pdf")
    func applicationDidFinishLaunching(_ notification: Notification) {
        let bar = NSMenu()
        let appMenu = NSMenu(title: "Maccom")
        let root = NSMenuItem()
        bar.addItem(root)
        root.submenu = appMenu
        appMenu.addItem(withTitle: L("About Maccom"), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L("Close Window"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenu.addItem(withTitle: L("Quit Maccom"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = bar
        UserDefaults.standard.register(defaults: [MaccomSettings.dialogKey: true])
    }
    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        choose()
        return true
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        choose()
        return true
    }
    private lazy var settings: NSWindow = {
        let view = MaccomSettings { [weak self] in
            let panel = NSOpenPanel()
            panel.allowedContentTypes = Documents.formats.compactMap { UTType(filenameExtension: $0) }
            panel.allowsMultipleSelection = true
            let advanced = UserDefaults.standard.bool(forKey: PDFMenu.advancedKey)
            let picker = NSPopUpButton(frame: .zero, pullsDown: false)
            if advanced {
                picker.addItems(withTitles: PDFMenu.choices.map(L))
                picker.selectItem(at: 1)
                picker.sizeToFit()
                let row = NSStackView(views: [NSTextField(labelWithString: L("Compression level")), picker])
                row.orientation = .horizontal
                row.frame.size = row.fittingSize
                panel.accessoryView = row
            }
            if panel.runModal() == .OK {
                let level = advanced ? Level(rawValue: PDFMenu.choices[picker.indexOfSelectedItem]) : nil
                self?.process(panel.urls, level: level)
            }
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = L("Maccom Settings")
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }()
    func windowWillClose(_ notification: Notification) {
        guard notification.object as? NSWindow === settings else { return }
        settingsOpen = false
        NSApp.setActivationPolicy(.accessory)
        quitIfIdle()
    }

    func choose() {
        settingsOpen = true
        NSApp.setActivationPolicy(.regular)
        if settings.isMiniaturized { settings.deminiaturize(nil) }
        NSApp.activate(ignoringOtherApps: true)
        settings.makeKeyAndOrderFront(nil)
    }
    func application(_ application: NSApplication, open urls: [URL]) {
        defer { quitIfIdle() }
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/local.maccom.pdf.finder/Data/tmp").resolvingSymlinksInPath()
        for url in urls where url.pathExtension == "maccompreset" {
            guard url.resolvingSymlinksInPath().deletingLastPathComponent().path == folder.path,
                  UUID(uuidString: url.deletingPathExtension().lastPathComponent) != nil else { continue }
            defer { try? FileManager.default.removeItem(at: url) }
            do {
                let request = try JSONDecoder().decode(PDFMenu.self, from: Data(contentsOf: url))
                let files = request.files.filter(Documents.supports)
                let level = request.choice.flatMap(Level.init(rawValue:))
                guard request.choice == nil || level != nil else { continue }
                process(files, level: level)
            } catch { NSAlert(error: error).runModal() }
        }
        let documents = urls.filter(Documents.supports)
        if !documents.isEmpty { process(documents) }
    }

    func process(_ files: [URL], level: Level? = nil) {
        pendingBatches += 1
        queue.async {
            var outputs = [URL]()
            var failed = false
            var blocked = Set<ProtectedFolder>()
            let supported = files.filter(Documents.supports)
            let reports = supported.enumerated().map { index, file in
                DispatchQueue.main.async { self.progress.begin(file, index: index, total: supported.count) }
                return autoreleasepool { () -> String in
                    do {
                        let result = try Compression.run(file, level: level) { stage, value in
                            DispatchQueue.main.async { self.progress.update(stage, value) }
                        }
                        guard let out = result.output else { return file.lastPathComponent + L(" — No smaller version available. No copy saved.") }
                        outputs.append(out)
                        func size(_ n: Int) -> String { ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file) }
                        return "\(out.lastPathComponent)\n\(size(result.original)) → \(size(result.original - result.saved))"
                    } catch {
                        failed = true
                        if ProtectedFolder.denied(error), let folder = ProtectedFolder.containing(file) {
                            blocked.insert(folder)
                            return file.lastPathComponent + L(" — Access denied. Check permissions for ") + L(folder.rawValue) + L(" in Files & Folders → Maccom.")
                        }
                        return file.lastPathComponent + " — " + error.localizedDescription
                    }
                }
            }
            let denied = blocked
            let saved = outputs
            let requiresAttention = failed || reports.isEmpty
            DispatchQueue.main.async {
                defer {
                    self.pendingBatches -= 1
                    self.quitIfIdle()
                }
                self.progress.finish()
                guard requiresAttention || UserDefaults.standard.bool(forKey: MaccomSettings.dialogKey) else { return }
                NSApp.activate(ignoringOtherApps: true)
                let alert = NSAlert()
                alert.messageText = Documents.title(files)
                alert.informativeText = reports.isEmpty ? L("Choose images, videos, audio, PDFs, or Office documents.") : reports.joined(separator: "\n\n")
                if !saved.isEmpty { alert.addButton(withTitle: L("Show in Finder")) }
                for folder in denied { AccessState.shared.statuses[folder] = L("Access denied") }
                if !denied.isEmpty { alert.addButton(withTitle: L("Open Settings…")) }
                alert.addButton(withTitle: L("Close"))
                let action = alert.runModal()
                if !denied.isEmpty && action == (saved.isEmpty ? .alertFirstButtonReturn : .alertSecondButtonReturn) {
                    ProtectedFolder.settings()
                } else if action == .alertFirstButtonReturn && !saved.isEmpty {
                    NSWorkspace.shared.activateFileViewerSelecting(saved)
                }
            }
        }
    }
}
let delegate = App()
NSApplication.shared.delegate = delegate
NSApp.setActivationPolicy(.accessory)
NSApp.run()
