using System.Runtime.InteropServices;

namespace Yampir;

/// The tray icon: click for the mini player, double-click for the window, right-click for the menu.
/// Plain Shell_NotifyIcon on the main window; its messages arrive through WindowHook.
internal sealed unsafe partial class Tray : IDisposable
{
    public enum Command { Open = 1, Toggle, Next, Previous, Quit, LookSwiss = 10, LookNight, LookVinyl }

    private const uint WM_TRAY = 0x8000 + 1; // WM_APP + 1
    private const uint WM_CONTEXTMENU = 0x007B, WM_LBUTTONDBLCLK = 0x0203, NIN_SELECT = 0x0400, NIN_KEYSELECT = 0x0401;
    private const uint NIM_ADD = 0, NIM_MODIFY = 1, NIM_DELETE = 2, NIM_SETVERSION = 4;
    private const uint NIF_MESSAGE = 0x1, NIF_ICON = 0x2, NIF_TIP = 0x4, NIF_INFO = 0x10, NIF_SHOWTIP = 0x80;
    private const uint NIIF_INFO = 0x1, NIIF_RESPECT_QUIET_TIME = 0x80;

    private readonly nint hwnd;
    private readonly uint taskbarCreated;
    private nint icon;
    private string tip = "Yampir";
    private bool disposed;

    /// Left click, with the icon's rectangle on screen (for placing the mini player).
    public Action<Native.RECT>? Click;
    public Action? DoubleClick;
    public Action<Command>? Run;
    public Func<bool>? IsPlaying;
    public Func<Theme>? CurrentTheme;

    public Tray(nint hwnd, Theme theme)
    {
        this.hwnd = hwnd;
        taskbarCreated = RegisterWindowMessageW("TaskbarCreated");
        SetIcon(theme);
        Add();
        WindowHook.Add(hwnd, OnMessage);
    }

    public void SetIcon(Theme theme)
    {
        var dpi = Native.GetDpiForWindow(hwnd);
        var size = GetSystemMetricsForDpi(49 /* SM_CXSMICON */, dpi);
        var next = LoadImageW(0, theme.IconPath(), 1 /* IMAGE_ICON */, size, size, 0x10 /* LR_LOADFROMFILE */);
        var old = icon;
        icon = next;
        if (old != 0) { Modify(NIF_ICON); DestroyIcon(old); }
    }

    public void SetTip(string text)
    {
        tip = text.Length > 127 ? text[..127] : text;
        Modify(NIF_TIP | NIF_SHOWTIP);
    }

    /// A Windows notification from the tray icon (used once, when closing keeps the music going).
    public void Notify(string title, string text)
    {
        var d = Data(NIF_INFO);
        Copy(title, d.szInfoTitle, 64);
        Copy(text, d.szInfo, 256);
        d.dwInfoFlags = NIIF_INFO | NIIF_RESPECT_QUIET_TIME;
        Shell_NotifyIconW(NIM_MODIFY, ref d);
    }

    /// Where the icon is on screen; empty when Windows can't say (e.g. it's in the overflow).
    public Native.RECT IconRect()
    {
        var id = new NOTIFYICONIDENTIFIER { cbSize = (uint)sizeof(NOTIFYICONIDENTIFIER), hWnd = hwnd, uID = 1 };
        return Shell_NotifyIconGetRect(ref id, out var r) == 0 ? r : default;
    }

    private void Add()
    {
        var d = Data(NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP);
        Shell_NotifyIconW(NIM_ADD, ref d);
        d.uVersion = 4; // NOTIFYICON_VERSION_4: NIN_SELECT, WM_CONTEXTMENU
        Shell_NotifyIconW(NIM_SETVERSION, ref d);
    }

    private void Modify(uint flags)
    {
        if (disposed) return;
        var d = Data(flags);
        Shell_NotifyIconW(NIM_MODIFY, ref d);
    }

    private NOTIFYICONDATAW Data(uint flags)
    {
        var d = new NOTIFYICONDATAW
        {
            cbSize = (uint)sizeof(NOTIFYICONDATAW), hWnd = hwnd, uID = 1, uFlags = flags,
            uCallbackMessage = WM_TRAY, hIcon = icon,
        };
        Copy(tip, d.szTip, 128);
        return d;
    }

    private bool OnMessage(uint msg, nint wParam, nint lParam)
    {
        // Explorer restarted: the icon is gone, put it back.
        if (msg == taskbarCreated) { Add(); return false; }
        if (msg != WM_TRAY) return false;
        switch ((uint)(lParam & 0xFFFF))
        {
            case NIN_SELECT or NIN_KEYSELECT:
                Click?.Invoke(IconRect());
                break;
            case WM_LBUTTONDBLCLK:
                DoubleClick?.Invoke();
                break;
            case WM_CONTEXTMENU:
                ShowMenu();
                break;
        }
        return true;
    }

    private void ShowMenu()
    {
        const uint MF_STRING = 0, MF_CHECKED = 0x8, MF_POPUP = 0x10, MF_SEPARATOR = 0x800;
        var playing = IsPlaying?.Invoke() ?? false;
        var theme = CurrentTheme?.Invoke() ?? Theme.Swiss;

        var looks = CreatePopupMenu();
        foreach (var t in Enum.GetValues<Theme>())
            AppendMenuW(looks, MF_STRING | (t == theme ? MF_CHECKED : 0), (nuint)(Command.LookSwiss + (int)t), t.Title());

        var menu = CreatePopupMenu();
        AppendMenuW(menu, MF_STRING, (nuint)Command.Open, "Open Yampir");
        AppendMenuW(menu, MF_SEPARATOR, 0, null);
        AppendMenuW(menu, MF_STRING, (nuint)Command.Toggle, playing ? "Pause\tCtrl+Alt+P" : "Play\tCtrl+Alt+P");
        AppendMenuW(menu, MF_STRING, (nuint)Command.Next, "Next\tCtrl+Alt+→");
        AppendMenuW(menu, MF_STRING, (nuint)Command.Previous, "Previous\tCtrl+Alt+←");
        AppendMenuW(menu, MF_SEPARATOR, 0, null);
        AppendMenuW(menu, MF_POPUP, (nuint)looks, "Look");
        AppendMenuW(menu, MF_SEPARATOR, 0, null);
        AppendMenuW(menu, MF_STRING, (nuint)Command.Quit, "Quit Yampir");
        SetMenuDefaultItem(menu, (uint)Command.Open, 0);

        // The menu only closes on an outside click when our window is in front (documented quirk).
        Native.GetCursorPos(out var p);
        Native.SetForegroundWindow(hwnd);
        var chosen = TrackPopupMenuEx(menu, 0x100 /* TPM_RETURNCMD */ | 0x2 /* TPM_RIGHTBUTTON */, p.X, p.Y, hwnd, 0);
        Native.PostMessage(hwnd, 0 /* WM_NULL */, 0, 0);
        DestroyMenu(menu); // also destroys the Look submenu
        if (chosen != 0) Run?.Invoke((Command)chosen);
    }

    public void Dispose()
    {
        if (disposed) return;
        var d = Data(0);
        Shell_NotifyIconW(NIM_DELETE, ref d);
        disposed = true;
        if (icon != 0) DestroyIcon(icon);
    }

    private static void Copy(string s, char* dest, int capacity)
    {
        var n = Math.Min(s.Length, capacity - 1);
        for (var i = 0; i < n; i++) dest[i] = s[i];
        dest[n] = '\0';
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct NOTIFYICONDATAW
    {
        public uint cbSize;
        public nint hWnd;
        public uint uID, uFlags, uCallbackMessage;
        public nint hIcon;
        public fixed char szTip[128];
        public uint dwState, dwStateMask;
        public fixed char szInfo[256];
        public uint uVersion; // union with uTimeout
        public fixed char szInfoTitle[64];
        public uint dwInfoFlags;
        public Guid guidItem;
        public nint hBalloonIcon;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct NOTIFYICONIDENTIFIER
    {
        public uint cbSize;
        public nint hWnd;
        public uint uID;
        public Guid guidItem;
    }

    [LibraryImport("shell32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool Shell_NotifyIconW(uint message, ref NOTIFYICONDATAW data);

    [LibraryImport("shell32.dll")]
    private static partial int Shell_NotifyIconGetRect(ref NOTIFYICONIDENTIFIER id, out Native.RECT rect);

    [LibraryImport("user32.dll", StringMarshalling = StringMarshalling.Utf16)]
    private static partial uint RegisterWindowMessageW(string name);

    [LibraryImport("user32.dll")]
    private static partial int GetSystemMetricsForDpi(int index, uint dpi);

    [LibraryImport("user32.dll", StringMarshalling = StringMarshalling.Utf16)]
    private static partial nint LoadImageW(nint instance, string name, uint type, int cx, int cy, uint flags);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool DestroyIcon(nint icon);

    [LibraryImport("user32.dll")]
    private static partial nint CreatePopupMenu();

    [LibraryImport("user32.dll", StringMarshalling = StringMarshalling.Utf16)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool AppendMenuW(nint menu, uint flags, nuint id, string? text);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool SetMenuDefaultItem(nint menu, uint item, uint byPosition);

    [LibraryImport("user32.dll")]
    private static partial int TrackPopupMenuEx(nint menu, uint flags, int x, int y, nint hwnd, nint tpm);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool DestroyMenu(nint menu);
}
