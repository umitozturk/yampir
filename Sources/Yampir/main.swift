import AppKit

let args = CommandLine.arguments
if let i = args.firstIndex(of: "--render-assets"), i + 1 < args.count {
    MainActor.assumeIsolated {
        do {
            try AssetRenderer.run(into: URL(fileURLWithPath: args[i + 1]))
        } catch {
            FileHandle.standardError.write(Data("render failed: \(error)\n".utf8))
            exit(1)
        }
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
