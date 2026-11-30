namespace Yampir;

/// The three looks. Same values as the Mac app's Theme.swift; keep them in step.
public enum Theme { Swiss, Night, Vinyl }

public static class ThemeInfo
{
    public static string Id(this Theme t) => t.ToString().ToLowerInvariant();

    public static string Title(this Theme t) => t switch
    {
        Theme.Swiss => "Swiss",
        Theme.Night => "Night Shift",
        _ => "Vinyl",
    };

    public static string Accent(this Theme t) => t switch { Theme.Swiss => "#E30613", Theme.Night => "#F4E6D6", _ => "#FF5FAE" };
    public static string OnAccent(this Theme t) => t switch { Theme.Swiss => "#FFFFFF", Theme.Night => "#2A0910", _ => "#10155C" };
    public static string Selection(this Theme t) => t switch { Theme.Swiss => "#E30613", Theme.Night => "#3A0D16", _ => "#1F2FD0" };
    /// Background of what we fully own: mini player, loading screen, icon.
    public static string Surface(this Theme t) => t switch { Theme.Swiss => "#FFFFFF", Theme.Night => "#2A0910", _ => "#1F2FD0" };
    public static string Ink(this Theme t) => t switch { Theme.Swiss => "#111111", Theme.Night => "#F6E9E2", _ => "#FFF1E0" };
    /// Opacity of secondary text (artist, times) on the surface.
    public static double SecondaryOpacity(this Theme t) => t switch { Theme.Swiss => 0.72, Theme.Night => 0.7, _ => 0.78 };
    /// Mini player play button: fill and glyph.
    public static string PlayFill(this Theme t) => t == Theme.Vinyl ? t.Ink() : t.Accent();
    public static string PlayGlyph(this Theme t) => t == Theme.Vinyl ? t.Surface() : t.OnAccent();
    public static bool IsDark(this Theme t) => t != Theme.Swiss;
    public static string IconPath(this Theme t) => Path.Combine(AppContext.BaseDirectory, "Assets", $"icon-{t.Id()}.ico");

    /// null means round.
    public static int? ControlRadius(this Theme t) => t == Theme.Swiss ? 0 : null;

    public static Windows.UI.Color Color(string hex, double opacity = 1)
    {
        var v = Convert.ToUInt32(hex.TrimStart('#'), 16);
        return Windows.UI.Color.FromArgb((byte)Math.Round(opacity * 255), (byte)(v >> 16), (byte)(v >> 8), (byte)v);
    }

    public static Theme Parse(string? id) => id switch { "night" => Theme.Night, "vinyl" => Theme.Vinyl, _ => Theme.Swiss };
}
