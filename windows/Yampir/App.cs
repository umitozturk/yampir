using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace Yampir;

public partial class App : Application
{
    private MainWindow? window;

    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        Resources.MergedDictionaries.Add(new XamlControlsResources());
        window = new MainWindow();
        window.Activate();
    }
}
