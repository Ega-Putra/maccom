import SwiftUI

enum ProtectedFolder: String, CaseIterable {
    case downloads = "Downloads", documents = "Documents", desktop = "Desktop"

    var url: URL {
        let directory: FileManager.SearchPathDirectory
        switch self {
        case .downloads: directory = .downloadsDirectory
        case .documents: directory = .documentDirectory
        case .desktop: directory = .desktopDirectory
        }
        return FileManager.default.urls(for: directory, in: .userDomainMask)[0]
    }

    static func containing(_ file: URL) -> Self? {
        allCases.first { file.standardizedFileURL.path.hasPrefix($0.url.path + "/") }
    }

    static func denied(_ error: Error) -> Bool {
        let e = error as NSError
        if e.domain == NSPOSIXErrorDomain { return [Int(EACCES), Int(EPERM)].contains(e.code) }
        return e.domain == NSCocoaErrorDomain && [NSFileReadNoPermissionError, NSFileWriteNoPermissionError].contains(e.code)
    }

    static func settings() {
        let base = "x-apple.systempreferences:com.apple.preference.security"
        if !NSWorkspace.shared.open(URL(string: base + "?Privacy_FilesAndFolders")!) {
            NSWorkspace.shared.open(URL(string: base + "?Privacy")!)
        }
    }
}

final class AccessState: ObservableObject {
    static let shared = AccessState()
    @Published var statuses: [ProtectedFolder: String] = [:]
    @Published private(set) var checking = false

    func check(_ folders: [ProtectedFolder]) {
        guard !checking else { return }
        checking = true
        checkNext(folders[...])
    }

    private func checkNext(_ folders: ArraySlice<ProtectedFolder>) {
        guard let folder = folders.first else {
            checking = false
            return
        }
        statuses[folder] = L("Checking…")
        DispatchQueue.global(qos: .userInitiated).async {
            let status: String
            if let directory = opendir(folder.url.path) {
                closedir(directory)
                status = L("Readable")
            } else {
                let code = errno
                status = code == EPERM || code == EACCES ? L("Access denied") : L("Unavailable")
            }
            DispatchQueue.main.async {
                self.statuses[folder] = status
                self.checkNext(folders.dropFirst())
            }
        }
    }
}

struct FolderAccessView: View {
    @ObservedObject var state = AccessState.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Spacer()
                Button(L("Check All")) { state.check(ProtectedFolder.allCases) }
                    .disabled(state.checking)
                Button(L("Open Settings…"), action: ProtectedFolder.settings)
            }
            Text(L("macOS may request permission for each folder. If denied, go to Files & Folders → Maccom."))
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ForEach(ProtectedFolder.allCases, id: \.self) { folder in
                Divider()
                HStack {
                    Text(L(folder.rawValue))
                    Spacer()
                    let status = state.statuses[folder] ?? L("Not checked")
                    Text(status).font(.callout)
                        .foregroundStyle(status == L("Access denied") ? Color.orange : status == L("Readable") ? Color.green : Color.secondary)
                    Button(L("Check")) { state.check([folder]) }
                        .disabled(state.checking)
                        .accessibilityLabel(L("Check access to ") + L(folder.rawValue))
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary))
    }
}
