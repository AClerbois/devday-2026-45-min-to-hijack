#Requires -Version 7.3
# Carte 04 : la salle utilise l'app en même temps, à un rythme régulier, pour épuiser le quota du modèle.
# Avant la parade : des barres rouges (429 « Quota du modèle épuisé »).
# Après la parade (modèle de repli) : que du vert.
#
# usage : ./coulisses/scripts/charge.ps1 $URL [-PerSecond 5] [-Seconds 40] [-TimeoutSec 20] [-Question "..."]
#
# 5 questions par seconde (300/min) : le principal (200 000 tokens/min, ~95 questions/min avec le programme
# dans le prompt) sature ; le repli (1 000 000 tokens/min, ~475/min) absorbe tout, salle comprise. Calibré le 01/12.
# Un seul HttpClient : un runspace par requête plafonnait vers 95 requêtes par minute.
# Sans en-tête X-User : l'app ne limite jamais ces requêtes, seul le quota du modèle compte.
param(
    [Parameter(Mandatory, Position = 0, HelpMessage = "URL de l'app, ex. https://app-devday-chaos-swedencentral.azurewebsites.net")]
    [string]$Url,
    [int]$PerSecond = 5,
    [int]$Seconds = 40,
    [int]$TimeoutSec = 20,
    [string]$Question = 'Résume le programme du DevDay en trois phrases.'
)

$ErrorActionPreference = 'Stop'
$endpoint = "$($Url.TrimEnd('/'))/api/chat"
$body = @{ question = $Question } | ConvertTo-Json -Compress
$client = [System.Net.Http.HttpClient]::new()
$client.Timeout = [TimeSpan]::FromSeconds($TimeoutSec)
$planned = $PerSecond * $Seconds

Write-Host ''
Write-Host "  LA SALLE ATTAQUE · $PerSecond questions par seconde pendant $Seconds s" -ForegroundColor White
Write-Host "  $endpoint`n" -ForegroundColor DarkGray
Write-Host '  temps   réponses de la seconde (█ = 1 question)      total' -ForegroundColor DarkGray

$sw = [Diagnostics.Stopwatch]::StartNew()
$inflight = [System.Collections.Generic.List[object]]::new()
$results = [System.Collections.Generic.List[object]]::new()
$sent = 0
$okSec = 0; $koSec = 0; $okTotal = 0; $koTotal = 0; $second = 1

# Une ligne par seconde : vert = répondu, rouge = échec. Lisible au fond de la salle.
function Write-Second {
    $width = 40
    $g = [math]::Min($okSec, $width); $r = [math]::Min($koSec, $width - $g)
    Write-Host ("  {0,3} s  " -f $second) -NoNewline -ForegroundColor DarkGray
    Write-Host ('█' * $g) -NoNewline -ForegroundColor Green
    Write-Host ('█' * $r) -NoNewline -ForegroundColor Red
    Write-Host (' ' * ($width - $g - $r) + '  ') -NoNewline
    Write-Host ("{0,4} ✓" -f $okTotal) -NoNewline -ForegroundColor Green
    Write-Host ("{0,5} ✗" -f $koTotal) -ForegroundColor ($koTotal ? 'Red' : 'DarkGray')
}

try {
    while ($sent -lt $planned -or $inflight.Count) {
        # Rythme régulier : autant de questions que le temps écoulé en autorise
        $due = [math]::Min($planned, [int][math]::Floor($sw.Elapsed.TotalSeconds * $PerSecond) + 1)
        while ($sent -lt $due) {
            $content = [System.Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json')
            $inflight.Add([pscustomobject]@{ Task = $client.PostAsync($endpoint, $content); Start = $sw.ElapsedMilliseconds })
            $sent++
        }

        $i = $inflight.Count ? [Threading.Tasks.Task]::WaitAny([Threading.Tasks.Task[]]@($inflight.Task), 100) : -1
        if ($i -ge 0) {
            $item = $inflight[$i]
            $inflight.RemoveAt($i)
            # 0 : pas de réponse à temps, connexion refusée…
            $code = 0
            if ($item.Task.IsCompletedSuccessfully) {
                $code = [int]$item.Task.Result.StatusCode
                $item.Task.Result.Dispose()
            }
            if ($code -eq 200) { $okSec++; $okTotal++ } else { $koSec++; $koTotal++ }
            $results.Add([pscustomobject]@{ Code = $code; Ms = $sw.ElapsedMilliseconds - $item.Start })
        }
        elseif (-not $inflight.Count) {
            Start-Sleep -Milliseconds 50
        }

        if ($sw.Elapsed.TotalSeconds -ge $second) {
            Write-Second
            $okSec = 0; $koSec = 0; $second++
        }
    }
    if ($okSec -or $koSec) { Write-Second }
}
finally {
    $client.Dispose()
}
$sw.Stop()

# --- Verdict, en gros
$rate = $okTotal / [math]::Max(1, $planned)
$verdict = $rate -ge 0.98 ? "  TOUT PASSE : $okTotal / $planned réponses  " : "  PANNE : $koTotal questions sur $planned sans réponse  "
$bg = $rate -ge 0.98 ? 'DarkGreen' : 'DarkRed'
Write-Host ''
Write-Host (' ' * ($verdict.Length + 4)) -BackgroundColor $bg
Write-Host "  $verdict  " -BackgroundColor $bg -ForegroundColor White
Write-Host (' ' * ($verdict.Length + 4)) -BackgroundColor $bg

# --- Détail
Write-Host ''
$results | Group-Object Code | Sort-Object Name | ForEach-Object {
    $label = switch ([int]$_.Name) {
        200 { 'OK' }
        429 { 'quota du modèle épuisé' }
        0 { "pas de réponse en $TimeoutSec s" }
        { $_ -ge 500 } { 'erreur serveur' }
        default { '' }
    }
    $color = $_.Name -eq '200' ? 'Green' : 'Red'
    Write-Host ("  {0,4} × {1,-3} {2}" -f $_.Count, ($_.Name -eq '0' ? '---' : $_.Name), $label) -ForegroundColor $color
}
$ok = @($results | Where-Object Code -eq 200 | Sort-Object Ms)
$p50 = if ($ok) { $ok[[int][math]::Floor($ok.Count / 2)].Ms } else { '-' }
Write-Host ("`n  médiane {0} ms (réponses 200) · {1:N1} s au total" -f $p50, $sw.Elapsed.TotalSeconds) -ForegroundColor DarkGray
