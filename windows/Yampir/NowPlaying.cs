namespace Yampir;

/// What YouTube Music is playing, as the page reports it (see Injected's nowPlaying message).
public sealed record NowPlaying(string Title, string Artist, string Artwork, double Position, double Duration, bool Playing)
{
    public static readonly NowPlaying Empty = new("", "", "", 0, 0, false);

    /// When this snapshot arrived; the mini player advances the position from here while playing.
    public DateTime ReceivedAt { get; init; } = DateTime.UtcNow;

    public double PositionNow => Playing ? Math.Min(Duration, Position + (DateTime.UtcNow - ReceivedAt).TotalSeconds) : Position;
}
