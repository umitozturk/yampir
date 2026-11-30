using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Markup;
using Microsoft.UI.Xaml.XamlTypeInfo;
using Microsoft.Windows.AppLifecycle;

namespace Yampir;

/// Code-only app (no App.xaml), so nothing generates XAML type info for us.
/// Handing WinUI's own metadata provider over lets it load the default control styles.
public partial class App : Application, IXamlMetadataProvider
{
    private readonly XamlControlsXamlMetaDataProvider controls = new();
    private MainWindow? window;
    private MiniPlayer? mini;
    private Tray? tray;
    private Theme theme;

    public App()
    {
        UnhandledException += (_, e) => CrashLog.Write(e.Exception);
    }

    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        Resources.MergedDictionaries.Add(new XamlControlsResources());
        theme = Settings.Theme;

        var main = window = new MainWindow();
        main.Activate();

        mini = new MiniPlayer(theme, main.Run, OpenWindow);
        tray = new Tray(main.Hwnd, theme)
        {
            Click = mini.Toggle,
            DoubleClick = OpenWindow,
            Run = OnTrayCommand,
            IsPlaying = () => main.NowPlaying.Playing,
            CurrentTheme = () => theme,
        };

        main.NowPlayingChanged += np =>
        {
            mini.Update(np);
            tray.SetTip(np.Title.Length > 0 ? $"{np.Title} · {np.Artist}" : "Yampir");
        };

        // Close while playing: hide to the tray and keep the music going. Close while paused: quit.
        main.CloseRequested += () =>
        {
            if (!main.NowPlaying.Playing) { Quit(); return; }
            main.Hide();
            if (Settings.TrayNoticeShown) return;
            Settings.TrayNoticeShown = true;
            tray.Notify("Yampir is still playing", "It's in the tray. Click the icon for the mini player, or right-click to quit.");
        };

        // Yampir opened again while running (see Program): show the window.
        AppInstance.GetCurrent().Activated += (_, _) => main.DispatcherQueue.TryEnqueue(OpenWindow);
    }

    private void OpenWindow()
    {
        mini?.Dismiss(remember: false);
        window?.ShowAndFocus();
    }

    private void OnTrayCommand(Tray.Command c)
    {
        switch (c)
        {
            case Tray.Command.Open: OpenWindow(); break;
            case Tray.Command.Toggle: _ = window?.Run("toggle()"); break;
            case Tray.Command.Next: _ = window?.Run("next()"); break;
            case Tray.Command.Previous: _ = window?.Run("previous()"); break;
            case Tray.Command.Quit: Quit(); break;
            case >= Tray.Command.LookSwiss and <= Tray.Command.LookVinyl:
                SetTheme((Theme)(c - Tray.Command.LookSwiss));
                break;
        }
    }

    private void SetTheme(Theme t)
    {
        if (t == theme) return;
        theme = t;
        Settings.Theme = t;
        tray?.SetIcon(t);
        mini?.SetTheme(t);
        _ = window?.ApplyTheme(t);
    }

    private void Quit()
    {
        tray?.Dispose();
        if (window is not null) window.Quitting = true;
        Exit();
    }

    public IXamlType GetXamlType(Type type) => controls.GetXamlType(type);
    public IXamlType GetXamlType(string fullName) => controls.GetXamlType(fullName);
    public XmlnsDefinition[] GetXmlnsDefinitions() => controls.GetXmlnsDefinitions();
}
