using System.Runtime.InteropServices;
using System.Text.Json;
using Microsoft.UI;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Animation;
using Microsoft.UI.Xaml.Media.Imaging;
using Microsoft.Web.WebView2.Core;

namespace Yampir;

/// Edge-to-edge window: YouTube Music fills it, the system buttons float over the top right.
public sealed partial class MainWindow : Window
{
    private static readonly string[] InternalHosts =
        ["music.youtube.com", "youtube.com", "google.com", "gstatic.com", "googleusercontent.com", "youtube-nocookie.com"];

    private readonly WebView2 web = new();
    private readonly Image loading = new() { Stretch = Stretch.UniformToFill };
    private Theme theme;
    private string? scriptId;
    private bool loadingHidden;

    /// Set by App before it exits, so Closing lets the window go.
    public bool Quitting { get; set; }
    public NowPlaying NowPlaying { get; private set; } = NowPlaying.Empty;
    public event Action<NowPlaying>? NowPlayingChanged;
    /// The close button was pressed; App decides between hiding to the tray and quitting.
    public event Action? CloseRequested;

    public nint Hwnd => Win32Interop.GetWindowFromWindowId(AppWindow.Id);

    public MainWindow()
    {
        theme = Settings.Theme;
        Title = "Yampir";

        // Content under the title bar; an empty title bar element means no drag strip covers the page.
        // Dragging comes from the page instead (see OnMessage).
        ExtendsContentIntoTitleBar = true;
        var noDragStrip = new Border { Width = 0, Height = 0 };
        var bar = AppWindow.TitleBar;
        bar.PreferredHeightOption = TitleBarHeightOption.Tall;
        bar.ButtonBackgroundColor = Colors.Transparent;
        bar.ButtonInactiveBackgroundColor = Colors.Transparent;
        bar.ButtonForegroundColor = Colors.White;
        bar.ButtonInactiveForegroundColor = ColorHelper.FromArgb(0x99, 0xFF, 0xFF, 0xFF);
        bar.ButtonHoverBackgroundColor = ColorHelper.FromArgb(0x26, 0xFF, 0xFF, 0xFF);
        bar.ButtonPressedBackgroundColor = ColorHelper.FromArgb(0x40, 0xFF, 0xFF, 0xFF);

        AppWindow.SetIcon(theme.IconPath());
        PlaceOnScreen();

        loading.Source = new BitmapImage(new Uri(Path.Combine(AppContext.BaseDirectory, "Assets", $"loading-{theme.Id()}.png")));
        var root = new Grid { Background = new SolidColorBrush(Colors.Black) };
        root.Children.Add(noDragStrip);
        root.Children.Add(web);
        root.Children.Add(loading);
        Content = root;
        SetTitleBar(noDragStrip);

        AppWindow.Closing += (_, e) =>
        {
            if (Quitting) return;
            e.Cancel = true;
            CloseRequested?.Invoke();
        };

        HotKeys.Register(Hwnd, key => _ = Run(key switch
        {
            HotKeys.Key.Next => "next()",
            HotKeys.Key.Previous => "previous()",
            _ => "toggle()",
        }));

        _ = InitAsync();
    }

    /// 16:10 like the loading screen, as big as 1280x800 but never more than 80% of the screen, centred.
    private void PlaceOnScreen()
    {
        var area = DisplayArea.GetFromWindowId(AppWindow.Id, DisplayAreaFallback.Primary).WorkArea;
        var scale = Native.GetDpiForWindow(Hwnd) / 96.0;
        var width = Math.Min(1280 * scale, area.Width * 0.8);
        var height = Math.Min(width * 10 / 16, area.Height * 0.8);
        width = height * 16 / 10;
        AppWindow.MoveAndResize(new Windows.Graphics.RectInt32(
            area.X + (area.Width - (int)width) / 2, area.Y + (area.Height - (int)height) / 2, (int)width, (int)height));
    }

    /// Brings the window back, e.g. when Yampir is opened again while it's already running.
    public void ShowAndFocus()
    {
        AppWindow.Show();
        if (AppWindow.Presenter is OverlappedPresenter { State: OverlappedPresenterState.Minimized } p) p.Restore();
        Activate();
    }

    public void Hide() => AppWindow.Hide();

    /// Calls one of the page's player controls (window.__yampir in Injected), e.g. "toggle()" or "seek(42)".
    public async Task Run(string call)
    {
        if (web.CoreWebView2 is { } core) await core.ExecuteScriptAsync($"window.__yampir && window.__yampir.{call}");
    }

    /// Switches the look live: page colours (now and after reloads), window icon, loading screen.
    public async Task ApplyTheme(Theme t)
    {
        theme = t;
        AppWindow.SetIcon(t.IconPath());
        loading.Source = new BitmapImage(new Uri(Path.Combine(AppContext.BaseDirectory, "Assets", $"loading-{t.Id()}.png")));
        if (web.CoreWebView2 is not { } core) return;
        if (scriptId is not null) core.RemoveScriptToExecuteOnDocumentCreated(scriptId);
        scriptId = await core.AddScriptToExecuteOnDocumentCreatedAsync(Injected.Script(t));
        await Run($"setTheme({Injected.Literal(Injected.ThemeCss(t))})");
    }

    private async Task InitAsync()
    {
        // Unpackaged apps must choose where WebView2 keeps its profile (cookies, sign-in).
        var env = await CoreWebView2Environment.CreateWithOptionsAsync(
            null, Path.Combine(Settings.Folder, "WebView2"), new CoreWebView2EnvironmentOptions());
        await web.EnsureCoreWebView2Async(env);
        var core = web.CoreWebView2;

        core.Settings.IsStatusBarEnabled = false;
        core.Settings.AreDevToolsEnabled = false;
        core.Settings.IsZoomControlEnabled = false;
        scriptId = await core.AddScriptToExecuteOnDocumentCreatedAsync(Injected.Script(theme));

        core.WebMessageReceived += OnMessage;
        core.NewWindowRequested += (_, e) => { e.Handled = true; OpenExternal(e.Uri); };
        core.NavigationStarting += (_, e) =>
        {
            if (!IsInternal(e.Uri)) { e.Cancel = true; OpenExternal(e.Uri); }
        };
        core.NavigationCompleted += async (_, _) => { await Task.Delay(1500); HideLoading(); };
        core.Navigate("https://music.youtube.com");
    }

    private void OnMessage(CoreWebView2 sender, CoreWebView2WebMessageReceivedEventArgs e)
    {
        using var doc = JsonDocument.Parse(e.WebMessageAsJson);
        var root = doc.RootElement;
        switch (root.GetProperty("type").GetString())
        {
            case "ready":
                HideLoading();
                break;
            case "nowPlaying":
                var b = root.GetProperty("body");
                NowPlaying = new NowPlaying(
                    b.GetProperty("title").GetString() ?? "", b.GetProperty("artist").GetString() ?? "",
                    b.GetProperty("artwork").GetString() ?? "", b.GetProperty("position").GetDouble(),
                    b.GetProperty("duration").GetDouble(), b.GetProperty("playing").GetBoolean());
                NowPlayingChanged?.Invoke(NowPlaying);
                break;
            case "drag":
                if (root.GetProperty("body").GetString() == "double") ToggleMaximize();
                else Native.StartWindowDrag(Hwnd);
                break;
        }
    }

    private void ToggleMaximize()
    {
        if (AppWindow.Presenter is OverlappedPresenter p)
        {
            if (p.State == OverlappedPresenterState.Maximized) p.Restore(); else p.Maximize();
        }
    }

    private void HideLoading()
    {
        if (loadingHidden) return;
        loadingHidden = true;
        var fade = new DoubleAnimation { To = 0, Duration = TimeSpan.FromMilliseconds(350) };
        Storyboard.SetTarget(fade, loading);
        Storyboard.SetTargetProperty(fade, "Opacity");
        var board = new Storyboard();
        board.Children.Add(fade);
        board.Completed += (_, _) => loading.Visibility = Visibility.Collapsed;
        board.Begin();
    }

    private static bool IsInternal(string uri) =>
        Uri.TryCreate(uri, UriKind.Absolute, out var u) &&
        (u.Scheme is "about" or "data" or "blob" ||
         InternalHosts.Any(h => u.Host == h || u.Host.EndsWith("." + h, StringComparison.OrdinalIgnoreCase)));

    private static void OpenExternal(string uri)
    {
        if (Uri.TryCreate(uri, UriKind.Absolute, out var u) && u.Scheme is "http" or "https" or "mailto")
            _ = Windows.System.Launcher.LaunchUriAsync(u);
    }
}

/// The few Win32 calls WinUI doesn't cover.
internal static unsafe partial class Native
{
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool RegisterHotKey(nint hWnd, int id, uint modifiers, uint vk);

    [LibraryImport("comctl32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SetWindowSubclass(nint hWnd,
        delegate* unmanaged[Stdcall]<nint, uint, nint, nint, nuint, nuint, nint> proc, nuint id, nuint refData);

    [LibraryImport("user32.dll")]
    public static partial uint GetDpiForWindow(nint hWnd);

    [LibraryImport("comctl32.dll")]
    public static partial nint DefSubclassProc(nint hWnd, uint msg, nint wParam, nint lParam);

    private const uint WM_NCLBUTTONDOWN = 0x00A1;
    private const nint HTCAPTION = 2;

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT
    {
        public int Left, Top, Right, Bottom;
        public readonly bool IsEmpty => Right <= Left || Bottom <= Top;
    }

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SetForegroundWindow(nint hwnd);

    [LibraryImport("dwmapi.dll")]
    public static partial int DwmSetWindowAttribute(nint hwnd, uint attribute, ref int value, uint size);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool ReleaseCapture();

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetCursorPos(out POINT p);

    [LibraryImport("user32.dll", EntryPoint = "PostMessageW")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool PostMessage(nint hWnd, uint msg, nint wParam, nint lParam);

    /// Same trick other WebView2 apps use: let go of the mouse and tell Windows the press
    /// was on the caption, so it runs its own move loop (with snapping).
    public static void StartWindowDrag(nint hwnd)
    {
        GetCursorPos(out var p);
        ReleaseCapture();
        PostMessage(hwnd, WM_NCLBUTTONDOWN, HTCAPTION, (nint)((p.Y << 16) | (p.X & 0xFFFF)));
    }
}
