import AppKit

/// Help menu links: GitHub Issues with the app and system details filled in, and the website.
@MainActor
enum Support {
    private static let repo = "https://github.com/umitozturk/yampir"

    static func reportProblem() {
        open(issue: "", body: """
        **What happened?**


        **What did you expect?**


        **Steps to reproduce**
        1.

        ---
        \(details)
        """)
    }

    static func requestFeature() {
        open(issue: "Idea: ", body: """
        **What would you like Yampir to do?**


        **Why would it help you?**


        ---
        \(details)
        """)
    }

    static func openWebsite() {
        NSWorkspace.shared.open(URL(string: "https://umitozturk.github.io/yampir")!)
    }

    /// Only the app version, macOS version, chip and look: nothing personal.
    private static var details: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        let build = info["CFBundleVersion"] as? String ?? "?"
        let os = ProcessInfo.processInfo.operatingSystemVersion
        #if arch(arm64)
        let chip = "Apple silicon"
        #else
        let chip = "Intel"
        #endif
        return "Yampir \(version) (\(build)) · macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion) · \(chip) · \(ThemeStore.shared.current.title) look"
    }

    private static func open(issue title: String, body: String) {
        if let url = issueURL(title: title, body: body) { NSWorkspace.shared.open(url) }
    }

    static func issueURL(title: String, body: String) -> URL? {
        var c = URLComponents(string: "\(repo)/issues/new")!
        c.queryItems = [URLQueryItem(name: "title", value: title), URLQueryItem(name: "body", value: body)]
        return c.url
    }
}
