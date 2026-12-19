import SwiftUI
import FinderSync

struct MaccomSettings: View {
    static let dialogKey = "showCompressionDialog"
    @AppStorage(MaccomSettings.dialogKey) private var showDialog = true
    @AppStorage(PDFMenu.advancedKey) private var advanced = false
    @State private var enabled = FIFinderSyncController.isExtensionEnabled
    let selectFiles: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 13) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Maccom").font(.title.bold())
                    Text(L("Images, videos, audio, PDFs, and Office documents."))
                        .foregroundStyle(.secondary)
                }
            }
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label(L("Finder extension"), systemImage: "folder").fontWeight(.medium)
                        Circle().fill(enabled ? Color.green : Color.orange).frame(width: 7, height: 7)
                        Text(enabled ? L("Enabled") : L("Off")).foregroundStyle(.secondary)
                        Spacer()
                        Button(L("Manage Extensions…")) { FIFinderSyncController.showExtensionManagementInterface() }
                    }
                    Text(enabled ? L("Right-click a file in Finder and choose Compress.") : L("Enable MaccomFinder in Finder Extensions or use Choose Files below."))
                        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }.padding(16)
                Divider().padding(.leading, 16)
                Toggle(isOn: $advanced) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("Advanced mode")).fontWeight(.medium)
                        Text(L("Choose Low, Medium, or High in Finder or the file picker."))
                            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.switch)
                .padding(16)
                Divider().padding(.leading, 16)
                Toggle(isOn: $showDialog) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("Show results after processing")).fontWeight(.medium)
                        Text(L("Compare file sizes and reveal the copy in Finder."))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .toggleStyle(.switch)
                .padding(16)
            }
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary))
            DisclosureGroup {
                FolderAccessView().padding(.top, 8)
            } label: {
                Label(L("Folder access"), systemImage: "folder.badge.gearshape").fontWeight(.medium)
            }
            HStack(spacing: 20) {
                Text(L("Copies are saved beside the original. Compression skips larger files."))
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                VStack {
                    Button(L("Choose Files…")) { selectFiles(false) }.buttonStyle(.borderedProminent)
                    Button(L("Convert Files…")) { selectFiles(true) }
                }
            }
        }
        .padding(24).frame(width: 540)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            enabled = FIFinderSyncController.isExtensionEnabled
        }
    }
}
