using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;

namespace Yampir;

/// System-wide shortcuts: Ctrl+Alt+P play/pause, Ctrl+Alt+→ next, Ctrl+Alt+← previous.
/// RegisterHotKey delivers WM_HOTKEY to our window, which we read through a window subclass.
internal sealed unsafe class HotKeys
{
    public enum Key { Toggle = 1, Next = 2, Previous = 3 }

    private const uint MOD_ALT = 0x1, MOD_CONTROL = 0x2, MOD_NOREPEAT = 0x4000;
    private const uint WM_HOTKEY = 0x0312;
    private const uint VK_P = 0x50, VK_LEFT = 0x25, VK_RIGHT = 0x27;

    /// The subclass callback is static (no captures in unmanaged callbacks); it reaches us through this.
    private static HotKeys? current;
    private readonly Action<Key> fire;

    public HotKeys(nint hwnd, Action<Key> fire)
    {
        current = this;
        this.fire = fire;
        Native.SetWindowSubclass(hwnd, &WindowProc, 1, 0);
        // A shortcut another app already owns is skipped; the rest still work.
        Native.RegisterHotKey(hwnd, (int)Key.Toggle, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_P);
        Native.RegisterHotKey(hwnd, (int)Key.Next, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_RIGHT);
        Native.RegisterHotKey(hwnd, (int)Key.Previous, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_LEFT);
    }

    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static nint WindowProc(nint hwnd, uint msg, nint wParam, nint lParam, nuint id, nuint data)
    {
        if (msg == WM_HOTKEY && current is not null && Enum.IsDefined((Key)(int)wParam))
        {
            current.fire((Key)(int)wParam);
            return 0;
        }
        return Native.DefSubclassProc(hwnd, msg, wParam, lParam);
    }
}
