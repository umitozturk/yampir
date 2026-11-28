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
    /// null means round.
    public static int? ControlRadius(this Theme t) => t == Theme.Swiss ? 0 : null;

    public static Theme Parse(string? id) => id switch { "night" => Theme.Night, "vinyl" => Theme.Vinyl, _ => Theme.Swiss };
}
