import SwiftUI

final class CompressionProgress: ObservableObject {
    @Published var filename = ""
    @Published var status = ""
    @Published var fraction: Double?
    @Published var completed = 0
    var total = 0
    private var started: Date?
    private lazy var panel: NSPanel = {
        let panel = NSPanel(contentRect: .zero, styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView],
                            backing: .buffered, defer: false)
        panel.title = L("Maccom Progress")
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.contentViewController = NSHostingController(rootView: CompressionStatusView(job: self))
        panel.center()
        return panel
    }()

    func begin(_ file: URL, index: Int, total: Int, converting: Bool = false) {
        self.total = total
        completed = index
        filename = file.lastPathComponent
        status = converting ? L("Converting…") : L("Compressing…")
        fraction = nil
        if index == 0 {
            let start = Date()
            started = start
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                guard let self, self.started == start else { return }
                self.panel.orderFrontRegardless()
            }
        }
    }

    func update(_ stage: String, _ value: Double?) {
        status = stage
        fraction = value
    }

    func finish() {
        if started != nil { panel.orderOut(nil) }
        started = nil
    }
}

private struct CompressionStatusView: View {
    @ObservedObject var job: CompressionProgress
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Maccom").font(.headline)
                    Text(job.filename).lineLimit(1).truncationMode(.middle).help(job.filename)
                }
                Spacer(minLength: 4)
                if let value = job.fraction {
                    Text("\(Int(value * 100))%").font(.headline).monospacedDigit()
                }
            }
            ProgressView(value: job.fraction).progressViewStyle(.linear)
            HStack {
                Text(job.status)
                Spacer()
                Text(String(format: L("File %d of %d"), job.completed + 1, job.total)).monospacedDigit()
            }.font(.callout).foregroundStyle(.secondary)
        }.padding(20).frame(width: 400)
    }
}
