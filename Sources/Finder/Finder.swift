import FinderSync

@objc(MaccomFinder)
final class MaccomFinder: FIFinderSync {
    override init() {
        super.init()
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/Users")]
    }

    override func menu(for kind: FIMenuKind) -> NSMenu? {
        guard kind == .contextualMenuForItems,
              let files = FIFinderSyncController.default().selectedItemURLs(),
              !files.isEmpty, files.allSatisfy(Documents.supports) else { return nil }
        let menu = NSMenu()
        let item = menu.addItem(withTitle: Documents.title(files), action: #selector(compress(_:)), keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "arrow.down.right.and.arrow.up.left", accessibilityDescription: nil)
        let advanced = CFPreferencesCopyAppValue(PDFMenu.advancedKey as CFString, "local.maccom.pdf" as CFString) as? Bool ?? false
        if advanced {
            let submenu = NSMenu()
            item.action = nil
            item.submenu = submenu
            let titles = [L("Low — More detail"), L("Medium — Balanced"), L("High — Smaller size")]
            for (index, title) in titles.enumerated() {
                let entry = submenu.addItem(withTitle: title, action: #selector(compress(_:)), keyEquivalent: "")
                entry.tag = index + 1
                entry.target = self
                entry.representedObject = files
            }
        } else {
            item.target = self
            item.representedObject = files
        }
        return menu
    }

    @objc private func compress(_ sender: NSMenuItem) {
        guard let files = FIFinderSyncController.default().selectedItemURLs() ?? (sender.representedObject as? [URL]) else { return }
        let host = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let choice = sender.tag > 0 ? PDFMenu.choices[sender.tag - 1] : nil
        let request = PDFMenu(choice: choice, files: files)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".maccompreset")
        do {
            try JSONEncoder().encode(request).write(to: url, options: .withoutOverwriting)
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            NSWorkspace.shared.open([url], withApplicationAt: host, configuration: config) { _, error in
                if let error {
                    try? FileManager.default.removeItem(at: url)
                    NSLog("Maccom: %@", error.localizedDescription)
                }
            }
        } catch { NSLog("Maccom: %@", error.localizedDescription) }
    }
}
