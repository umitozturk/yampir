using System.Runtime.InteropServices;
using Microsoft.UI.Dispatching;
using Microsoft.UI.Xaml;
using Microsoft.Windows.AppLifecycle;

namespace Yampir;

public static partial class Program
{
    public const string AppUserModelId = "Yampir.Yampir";

    [STAThread]
    public static void Main()
    {
        // Same ID as the Start menu shortcut (installer), so Windows shows "Yampir" in the media flyout.
        SetCurrentProcessExplicitAppUserModelID(AppUserModelId);
        AppDomain.CurrentDomain.UnhandledException += (_, e) => CrashLog.Write(e.ExceptionObject as Exception);
        try
        {
            WinRT.ComWrappersSupport.InitializeComWrappers();
            if (RedirectToRunningInstance()) return;
            Application.Start(p =>
            {
                SynchronizationContext.SetSynchronizationContext(
                    new DispatcherQueueSynchronizationContext(DispatcherQueue.GetForCurrentThread()));
                _ = new App();
            });
        }
        catch (Exception e)
        {
            CrashLog.Write(e);
            throw;
        }
    }

    /// One Yampir at a time: a second launch hands over to the running one (which shows its
    /// window) and exits. Waits the way Microsoft's sample does, pumping COM while it waits.
    private static bool RedirectToRunningInstance()
    {
        var main = AppInstance.FindOrRegisterForKey("yampir-main");
        if (main.IsCurrent) return false;

        var args = AppInstance.GetCurrent().GetActivatedEventArgs();
        using var done = new ManualResetEvent(false);
        Task.Run(() =>
        {
            main.RedirectActivationToAsync(args).AsTask().Wait();
            done.Set();
        });
        var handle = done.SafeWaitHandle.DangerousGetHandle();
        CoWaitForMultipleObjects(0, uint.MaxValue, 1, [handle], out _);
        return true;
    }

    [LibraryImport("shell32.dll", StringMarshalling = StringMarshalling.Utf16)]
    private static partial int SetCurrentProcessExplicitAppUserModelID(string id);

    [LibraryImport("ole32.dll")]
    private static partial int CoWaitForMultipleObjects(uint flags, uint timeout, uint count, nint[] handles, out uint index);
}
