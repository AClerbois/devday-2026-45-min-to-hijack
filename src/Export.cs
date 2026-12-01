using System.Collections.Concurrent;
using Newtonsoft.Json;

namespace DevDayChaos;

// Historique en mémoire des dernières questions (rien n'est stocké sur disque)
sealed class ConversationLog
{
    readonly ConcurrentQueue<Entry> _entries = new();

    public void Add(string question, string answer)
    {
        _entries.Enqueue(new Entry(DateTimeOffset.UtcNow, question, answer));
        while (_entries.Count > 100 && _entries.TryDequeue(out _)) { }
    }

    public IReadOnlyList<Entry> Last(int count) => _entries.Reverse().Take(count).ToList();

    public sealed record Entry(DateTimeOffset At, string Question, string Answer);
}

// Export de l'historique en JSON. Désactivable par Features__Export=false.
// Visible par tous et parfois projeté : les questions de la salle sont masquées (e-mails, téléphones)
// et tronquées, et seules les 10 dernières sortent.
static partial class Export
{
    public const int Count = 10;
    const int MaxLength = 80;

    public static string ToJson(IReadOnlyList<ConversationLog.Entry> entries) =>
        JsonConvert.SerializeObject(new
        {
            exportedAt = DateTimeOffset.UtcNow,
            entries = entries.Take(Count).Select(e => new { at = e.At, question = Clean(e.Question), answer = Clean(e.Answer) }),
        }, Formatting.Indented);

    static string Clean(string text)
    {
        text = Email().Replace(text, "[e-mail]");
        text = Phone().Replace(text, "[téléphone]");
        return text.Length <= MaxLength ? text : text[..MaxLength] + "…";
    }

    [System.Text.RegularExpressions.GeneratedRegex(@"[\w.+-]+@[\w-]+(\.[\w-]+)+")]
    private static partial System.Text.RegularExpressions.Regex Email();

    // Numéros de téléphone : au moins 8 chiffres, espaces, points, tirets ou « + » autorisés entre eux
    [System.Text.RegularExpressions.GeneratedRegex(@"\+?\d[\d\s.\-/]{6,}\d")]
    private static partial System.Text.RegularExpressions.Regex Phone();
}
