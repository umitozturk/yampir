// Renders a local HTML page to PNG with WebKit.
// usage: swift scripts/snapshot.swift page.html out.png [width] [look]
import AppKit
import WebKit

let a = CommandLine.arguments
let page = URL(fileURLWithPath: a[1]), out = URL(fileURLWithPath: a[2])
let width = a.count > 3 ? Double(a[3])! : 1280
let look = a.count > 4 ? a[4] : "swiss"

final class Shot: NSObject, WKNavigationDelegate {
    let web = WKWebView(frame: NSRect(x: 0, y: 0, width: width, height: 900))
    let window = NSWindow(contentRect: NSRect(x: -10000, y: 0, width: width, height: 900), styleMask: [.borderless], backing: .buffered, defer: false)
    func start() {
        window.contentView = web
        window.orderFrontRegardless()
        web.navigationDelegate = self
        web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
    }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        w.evaluateJavaScript("document.head.insertAdjacentHTML('beforeend', '<style>*{transition:none!important}</style>'); setLook('\(look)'); document.querySelectorAll('.record').forEach(r => r.style.animation = 'none'); document.documentElement.scrollHeight") { h, _ in
            let full = (h as? Double) ?? 900
            let height = a.count > 5 ? min(full, Double(a[5])!) : full
            self.window.setContentSize(NSSize(width: width, height: height))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                let cfg = WKSnapshotConfiguration()
                cfg.rect = NSRect(x: 0, y: 0, width: width, height: height)
                w.takeSnapshot(with: cfg) { img, _ in
                    let rep = NSBitmapImageRep(data: img!.tiffRepresentation!)!
                    try! rep.representation(using: .png, properties: [:])!.write(to: out)
                    exit(0)
                }
            }
        }
    }
}
let app = NSApplication.shared
let shot = Shot()
shot.start()
app.run()
