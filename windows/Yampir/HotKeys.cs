namespace Yampir;

/// System-wide shortcuts: Ctrl+Alt+P play/pause, Ctrl+Alt+→ next, Ctrl+Alt+← previous.
/// RegisterHotKey delivers WM_HOTKEY to the main window (read through WindowHook).
internal static class HotKeys
{
    public enum Key { Toggle = 1, Next = 2, Previous = 3 }

    private const uint MOD_ALT = 0x1, MOD_CONTROL = 0x2, MOD_NOREPEAT = 0x4000;
    private const uint WM_HOTKEY = 0x0312;
    private const uint VK_P = 0x50, VK_LEFT = 0x25, VK_RIGHT = 0x27;

    public static void Register(nint hwnd, Action<Key> fire)
    {
        WindowHook.Add(hwnd, (msg, wParam, _) =>
        {
            if (msg != WM_HOTKEY || !Enum.IsDefined((Key)(int)wParam)) return false;
            fire((Key)(int)wParam);
            return true;
        });
        // A shortcut another app already owns is skipped; the rest still work.
        Native.RegisterHotKey(hwnd, (int)Key.Toggle, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_P);
        Native.RegisterHotKey(hwnd, (int)Key.Next, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_RIGHT);
        Native.RegisterHotKey(hwnd, (int)Key.Previous, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_LEFT);
    }
}
