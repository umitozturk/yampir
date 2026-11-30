using Microsoft.UI;
using Microsoft.UI.Text;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Controls.Primitives;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using Windows.UI.Text;

namespace Yampir;

/// The tray flyout: cover, title, artist, progress and transport, in the current look.
/// Same layout as the Mac mini player (one 22px column). Hides when it loses focus.
internal sealed partial class MiniPlayer : Window
{
    private const double Width = 300, Height = 500, Inset = 22, Cover = 256;
    private const string Icons = "Segoe Fluent Icons,Segoe MDL2 Assets";

    private readonly Func<string, Task> run;
    private readonly Action openApp;
    private readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromMilliseconds(500) };
    private Theme theme;
    private NowPlaying now = NowPlaying.Empty;
    private DateTime hiddenAt;
    private bool updating;

    private readonly Image art = new() { Stretch = Stretch.UniformToFill };
    private readonly Border cover = new() { Width = Cover, Height = Cover };
    private readonly TextBlock title = new() { TextTrimming = TextTrimming.CharacterEllipsis, MaxLines = 1 };
    private readonly TextBlock artist = new() { FontSize = 15, TextTrimming = TextTrimming.CharacterEllipsis, MaxLines = 1 };
    private readonly Slider progress = new() { Minimum = 0, Maximum = 1, IsThumbToolTipEnabled = false, Margin = new Thickness(0, -4, 0, -6) };
    private readonly TextBlock elapsed = new() { FontSize = 12 };
    private readonly TextBlock remaining = new() { FontSize = 12, HorizontalAlignment = HorizontalAlignment.Right };
    private readonly FontIcon playIcon = new() { FontFamily = new FontFamily(Icons), FontSize = 20 };
    private readonly Button previous = new(), play = new(), next = new();
    private readonly List<Panel> panels = [];

    private nint Hwnd => Win32Interop.GetWindowFromWindowId(AppWindow.Id);
    public bool IsOpen => AppWindow.IsVisible;

    public MiniPlayer(Theme theme, Func<string, Task> run, Action openApp)
    {
        this.theme = theme;
        this.run = run;
        this.openApp = openApp;
        Title = "Yampir";

        var presenter = OverlappedPresenter.Create();
        presenter.IsResizable = false;
        presenter.IsMaximizable = false;
        presenter.IsMinimizable = false;
        presenter.IsAlwaysOnTop = true;
        presenter.SetBorderAndTitleBar(false, false);
        AppWindow.SetPresenter(presenter);
        AppWindow.IsShownInSwitchers = false;

        cover.Child = art;
        cover.Tapped += (_, _) => openApp();
        previous.Content = Glyph("");
        next.Content = Glyph("");
        play.Content = playIcon;
        previous.Click += (_, _) => _ = run("previous()");
        next.Click += (_, _) => _ = run("next()");
        play.Click += (_, _) => _ = run("toggle()");
        progress.ValueChanged += (_, e) =>
        {
            // Only the user's drags seek; our own updates are ignored.
            if (!updating && Math.Abs(e.NewValue - now.PositionNow) > 1.5)
                _ = run($"seek({e.NewValue.ToString(System.Globalization.CultureInfo.InvariantCulture)})");
        };

        Activated += (_, e) =>
        {
            if (e.WindowActivationState == WindowActivationState.Deactivated && IsOpen) Dismiss(remember: true);
        };
        timer.Tick += (_, _) => Refresh();

        Build();
    }

    /// Tray click: open above the icon, or close if it's open. A click that just closed it
    /// (by taking focus away) doesn't reopen it straight away.
    public void Toggle(Native.RECT icon)
    {
        if (IsOpen) { Dismiss(remember: false); return; }
        if ((DateTime.UtcNow - hiddenAt).TotalMilliseconds < 300) return;
        Open(icon);
    }

    public void Dismiss(bool remember)
    {
        timer.Stop();
        AppWindow.Hide();
        if (remember) hiddenAt = DateTime.UtcNow;
    }

    public void Update(NowPlaying np)
    {
        now = np;
        if (IsOpen) Refresh();
    }

    public void SetTheme(Theme t)
    {
        theme = t;
        Build();
    }

    private void Open(Native.RECT icon)
    {
        var scale = Native.GetDpiForWindow(Hwnd) / 96.0;
        int w = (int)(Width * scale), h = (int)(Height * scale), gap = (int)(12 * scale);
        if (icon.IsEmpty)
        {
            Native.GetCursorPos(out var p);
            icon = new Native.RECT { Left = p.X, Top = p.Y, Right = p.X + 1, Bottom = p.Y + 1 };
        }
        var area = DisplayArea.GetFromPoint(new Windows.Graphics.PointInt32(icon.Left, icon.Top), DisplayAreaFallback.Primary).WorkArea;
        int right = area.X + area.Width, bottom = area.Y + area.Height;
        int cx = (icon.Left + icon.Right) / 2, cy = (icon.Top + icon.Bottom) / 2;

        // Next to the taskbar, wherever it is.
        int x = Math.Clamp(cx - w / 2, area.X + gap, right - w - gap);
        int y = icon.Top >= bottom ? bottom - h - gap
              : icon.Bottom <= area.Y ? area.Y + gap
              : Math.Clamp(cy - h / 2, area.Y + gap, bottom - h - gap);
        if (icon.Left >= right) x = right - w - gap;
        else if (icon.Right <= area.X) x = area.X + gap;

        AppWindow.MoveAndResize(new Windows.Graphics.RectInt32(x, y, w, h));
        Refresh();
        AppWindow.Show();
        Activate();
        Native.SetForegroundWindow(Hwnd);
        timer.Start();
    }

    private void Refresh()
    {
        var np = now;
        var hasSong = np.Title.Length > 0;
        title.Text = hasSong ? np.Title : "Nothing playing";
        artist.Text = hasSong ? np.Artist : "Play something in Yampir";
        if (art.Tag as string != np.Artwork)
        {
            art.Tag = np.Artwork;
            art.Source = Uri.TryCreate(np.Artwork, UriKind.Absolute, out var u) ? new BitmapImage(u) : null;
        }
        playIcon.Glyph = np.Playing ? "" : "";
        var pos = np.PositionNow;
        updating = true;
        progress.Maximum = Math.Max(1, np.Duration);
        progress.Value = Math.Min(pos, progress.Maximum);
        updating = false;
        progress.IsEnabled = np.Duration > 0;
        elapsed.Text = Time(pos);
        remaining.Text = np.Duration > 0 ? "-" + Time(np.Duration - pos) : "";
    }

    private void Build()
    {
        foreach (var p in panels) p.Children.Clear();
        panels.Clear();
        var t = theme;
        var ink = new SolidColorBrush(ThemeInfo.Color(t.Ink()));
        var secondary = new SolidColorBrush(ThemeInfo.Color(t.Ink(), t.SecondaryOpacity()));
        var accent = new SolidColorBrush(ThemeInfo.Color(t.Accent()));

        // Corners: Windows rounds borderless windows only when asked; Swiss stays square.
        var corner = t == Theme.Swiss ? 1 /* DWMWCP_DONOTROUND */ : 2 /* DWMWCP_ROUND */;
        Native.DwmSetWindowAttribute(Hwnd, 33 /* DWMWA_WINDOW_CORNER_PREFERENCE */, ref corner, sizeof(int));

        cover.CornerRadius = new CornerRadius(t switch { Theme.Vinyl => Cover / 2, Theme.Night => 6, _ => 0 });
        cover.Background = new SolidColorBrush(ThemeInfo.Color(t.Ink(), 0.06));

        title.Foreground = ink;
        (title.FontFamily, title.FontSize, title.FontWeight, title.FontStyle) = t switch
        {
            Theme.Night => (new FontFamily("Georgia"), 22.0, FontWeights.SemiBold, FontStyle.Italic),
            Theme.Vinyl => (new FontFamily("Segoe UI Variable Display"), 20.0, FontWeights.Black, FontStyle.Normal),
            _ => (new FontFamily("Segoe UI Variable Display"), 19.0, FontWeights.Black, FontStyle.Normal),
        };
        artist.Foreground = secondary;
        elapsed.Foreground = remaining.Foreground = secondary;

        StyleSlider(progress, accent, new SolidColorBrush(ThemeInfo.Color(t.Ink(), 0.18)));
        var round = t == Theme.Swiss ? 0 : 26;
        StyleButton(play, ThemeInfo.Color(t.PlayFill()), ThemeInfo.Color(t.PlayGlyph()), 52, round);
        StyleButton(previous, Colors.Transparent, ThemeInfo.Color(t.Ink()), 44, round);
        StyleButton(next, Colors.Transparent, ThemeInfo.Color(t.Ink()), 44, round);

        // The controls live across theme changes; only the panels around them are new.
        var times = Stack(new Grid(), elapsed, remaining);
        var transport = Stack(new StackPanel { Orientation = Orientation.Horizontal, Spacing = 28, HorizontalAlignment = HorizontalAlignment.Center },
            previous, play, next);
        var titles = Stack(new StackPanel { Spacing = 2 }, title, artist);
        var bar = Stack(new StackPanel(), progress, times);
        var column = Stack(new StackPanel { Spacing = t == Theme.Swiss ? 16 : 18, Padding = new Thickness(Inset) },
            cover, titles, bar, transport);

        Content = new Border
        {
            Background = new SolidColorBrush(ThemeInfo.Color(t.Surface())),
            BorderBrush = new SolidColorBrush(t.IsDark() ? ThemeInfo.Color("#FFFFFF", 0.08) : ThemeInfo.Color("#000000", 0.12)),
            BorderThickness = new Thickness(1),
            Child = column,
            RequestedTheme = t.IsDark() ? ElementTheme.Dark : ElementTheme.Light,
        };
        Refresh();
    }

    /// A panel for this build; the next build empties it so its controls can move to new panels.
    private T Stack<T>(T panel, params UIElement[] children) where T : Panel
    {
        foreach (var c in children) panel.Children.Add(c);
        panels.Add(panel);
        return panel;
    }

    private static FontIcon Glyph(string g) => new() { FontFamily = new FontFamily(Icons), FontSize = 18, Glyph = g };

    private static void StyleButton(Button b, Windows.UI.Color fill, Windows.UI.Color glyph, double size, double radius)
    {
        var hover = fill.A == 0 ? Windows.UI.Color.FromArgb(0x1F, glyph.R, glyph.G, glyph.B) : fill;
        var r = b.Resources;
        foreach (var state in new[] { "", "PointerOver", "Pressed" })
        {
            r["ButtonBackground" + state] = new SolidColorBrush(state == "" ? fill : hover);
            r["ButtonForeground" + state] = new SolidColorBrush(glyph);
            r["ButtonBorderBrush" + state] = new SolidColorBrush(Colors.Transparent);
        }
        b.Width = b.Height = size;
        b.Padding = default;
        b.CornerRadius = new CornerRadius(Math.Min(radius, size / 2));
        b.Background = new SolidColorBrush(fill);
        b.Foreground = new SolidColorBrush(glyph);
        b.BorderThickness = default;
        b.VerticalAlignment = VerticalAlignment.Center;
    }

    private static void StyleSlider(Slider s, Brush value, Brush track)
    {
        var r = s.Resources;
        foreach (var state in new[] { "", "PointerOver", "Pressed" })
        {
            r["SliderTrackValueFill" + state] = value;
            r["SliderThumbBackground" + state] = value;
            r["SliderTrackFill" + state] = track;
        }
        s.Foreground = value;
        s.Background = track;
    }

    private static string Time(double seconds)
    {
        var s = (int)Math.Max(0, seconds);
        return $"{s / 60}:{s % 60:00}";
    }
}
