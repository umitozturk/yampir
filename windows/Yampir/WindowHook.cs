using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;

namespace Yampir;

/// Lets several parts of the app (hotkeys, tray) read the main window's messages.
/// One window subclass; each handler returns true when it handled the message.
internal static unsafe class WindowHook
{
    public delegate bool Handler(uint msg, nint wParam, nint lParam);

    private static readonly List<Handler> handlers = [];
    private static bool installed;

    public static void Add(nint hwnd, Handler handler)
    {
        handlers.Add(handler);
        if (installed) return;
        installed = true;
        Native.SetWindowSubclass(hwnd, &WindowProc, 1, 0);
    }

    [UnmanagedCallersOnly(CallConvs = [typeof(CallConvStdcall)])]
    private static nint WindowProc(nint hwnd, uint msg, nint wParam, nint lParam, nuint id, nuint data)
    {
        foreach (var h in handlers)
        {
            try { if (h(msg, wParam, lParam)) return 0; }
            catch (Exception e) { CrashLog.Write(e); }
        }
        return Native.DefSubclassProc(hwnd, msg, wParam, lParam);
    }
}
