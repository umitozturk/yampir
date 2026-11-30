namespace Yampir;

/// Writes crashes to %LOCALAPPDATA%\Yampir\crash.log so a silent exit leaves a trace.
public static class CrashLog
{
    public static void Write(Exception? e)
    {
        try
        {
            Directory.CreateDirectory(Settings.Folder);
            File.AppendAllText(Path.Combine(Settings.Folder, "crash.log"),
                $"{DateTime.Now:u} Yampir {typeof(CrashLog).Assembly.GetName().Version}\n{e}\n\n");
        }
        catch { }
    }
}
