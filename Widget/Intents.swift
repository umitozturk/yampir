import AppIntents

// Widget buttons. Each runs in the widget extension and tells the app what to do.

struct TogglePlayIntent: AppIntent {
    static let title: LocalizedStringResource = "Play or Pause"
    func perform() async throws -> some IntentResult {
        PlayerCommand.toggle.send()
        return .result()
    }
}

struct NextTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Next Track"
    func perform() async throws -> some IntentResult {
        PlayerCommand.next.send()
        return .result()
    }
}

struct PreviousTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Previous Track"
    func perform() async throws -> some IntentResult {
        PlayerCommand.previous.send()
        return .result()
    }
}
