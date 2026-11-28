using System.Text.Json.Nodes;

namespace Yampir;

/// Small settings file in %LOCALAPPDATA%\Yampir (the app has no package identity, so no ApplicationData).
public static class Settings
{
    public static string Folder { get; } =
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Yampir");

    private static string FilePath => Path.Combine(Folder, "settings.json");

    public static Theme Theme
    {
        get => ThemeInfo.Parse(Read()?["theme"]?.GetValue<string>());
        set => Write("theme", value.Id());
    }

    private static JsonObject? Read()
    {
        try { return JsonNode.Parse(File.ReadAllText(FilePath)) as JsonObject; }
        catch { return null; }
    }

    private static void Write(string key, string value)
    {
        var o = Read() ?? new JsonObject();
        o[key] = value;
        Directory.CreateDirectory(Folder);
        File.WriteAllText(FilePath, o.ToJsonString());
    }
}
