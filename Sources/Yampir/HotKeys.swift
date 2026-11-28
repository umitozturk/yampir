import AppKit
import Carbon.HIToolbox

/// System-wide shortcuts: ⌃⌥⌘P play/pause, ⌃⌥⌘→ next, ⌃⌥⌘← previous.
/// Uses Carbon's RegisterEventHotKey, which needs no Accessibility permission.
@MainActor
final class HotKeys {
    static let modifiers: NSEvent.ModifierFlags = [.control, .option, .command]
    private static let enabledKey = "GlobalShortcutsEnabled"

    private enum Key: UInt32, CaseIterable {
        case toggle = 1, next, previous
        var code: Int {
            switch self {
            case .toggle: kVK_ANSI_P
            case .next: kVK_RightArrow
            case .previous: kVK_LeftArrow
            }
        }
    }

    private weak var controls: PlayerControls?
    private var refs: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    /// The C callback can't capture; it reaches the instance through this.
    private static weak var shared: HotKeys?

    var isEnabled: Bool {
        get { UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.enabledKey)
            newValue ? register() : unregister()
        }
    }

    init(controls: PlayerControls) {
        self.controls = controls
        Self.shared = self
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            MainActor.assumeIsolated { HotKeys.shared?.fire(id.id) }
            return noErr
        }, 1, &spec, nil, &handler)
        if isEnabled { register() }
    }

    private func register() {
        unregister()
        let mods = UInt32(controlKey | optionKey | cmdKey)
        for key in Key.allCases {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x5941_4D50), id: key.rawValue) // "YAMP"
            if RegisterEventHotKey(UInt32(key.code), mods, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref {
                refs.append(ref)
            }
        }
    }

    private func unregister() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs.removeAll()
    }

    private func fire(_ id: UInt32) {
        switch Key(rawValue: id) {
        case .toggle: controls?.togglePlay()
        case .next: controls?.next()
        case .previous: controls?.previous()
        case nil: break
        }
    }
}
