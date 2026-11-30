using System.Collections.Concurrent;

namespace DevDayChaos;

// La jauge de trafic du bandeau : ce qu'ont vécu toutes les questions de la salle sur les 30 dernières secondes.
// Carte 04 : la saturation puis la bascule vers le modèle de secours se voient en direct.
// Aussi utile pour la fenêtre d'erreurs de la carte 01 et la coupure du changement de plan de la carte 05.
sealed class Traffic
{
    public enum Outcome { Primary, Fallback, Failed }

    public static readonly TimeSpan Window = TimeSpan.FromSeconds(30);

    readonly ConcurrentQueue<(DateTimeOffset At, Outcome What)> _events = new();

    public void Record(Outcome what)
    {
        _events.Enqueue((DateTimeOffset.UtcNow, what));
        Trim();
    }

    // Quel modèle a vraiment répondu : l'API renvoie son nom (ex. gpt-4.1-nano-2025-04-14)
    public void RecordAnswer(string? modelId, string? fallbackModel) =>
        Record(!string.IsNullOrEmpty(fallbackModel) && modelId?.StartsWith(fallbackModel, StringComparison.OrdinalIgnoreCase) == true
            ? Outcome.Fallback
            : Outcome.Primary);

    public Snapshot Read()
    {
        Trim();
        int primary = 0, fallback = 0, failed = 0;
        foreach (var (_, what) in _events)
        {
            switch (what)
            {
                case Outcome.Primary: primary++; break;
                case Outcome.Fallback: fallback++; break;
                default: failed++; break;
            }
        }
        return new Snapshot(primary, fallback, failed);
    }

    void Trim()
    {
        var limit = DateTimeOffset.UtcNow - Window;
        while (_events.TryPeek(out var e) && e.At < limit && _events.TryDequeue(out _)) { }
    }

    public sealed record Snapshot(int Primary, int Fallback, int Failed)
    {
        public int Total => Primary + Fallback + Failed;
        public int Percent(int part) => Total == 0 ? 0 : (int)Math.Round(100.0 * part / Total);
    }
}
