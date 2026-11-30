#Requires -Version 7.3
# Carte 04 : simule la salle qui utilise l'app en même temps, pour épuiser le quota du modèle.
# Avant la parade : des erreurs en cascade (pas de réponse à temps, 429 ou 5xx).
# Après la parade (modèle de repli) : que des 200.
#
# usage : ./coulisses/scripts/charge.ps1 $URL [-Requests 300] [-Concurrency 100] [-TimeoutSec 20] [-Question "..."]
#
# Un seul HttpClient et une fenêtre glissante de requêtes en vol : un runspace par requête
# (ForEach-Object -Parallel) plafonnait vers 95 requêtes par minute, sous la limite du modèle (dry-run du 30/11).
# Sans en-tête X-User : l'app ne limite jamais ces requêtes, seul le quota du modèle compte.
param(
    [Parameter(Mandatory, Position = 0, HelpMessage = "URL de l'app, ex. https://app-devday-chaos-swedencentral.azurewebsites.net")]
    [string]$Url,
    [int]$Requests = 300,
    # 100 en parallèle : sature le modèle principal (capacité 100) sans saturer le repli (capacité 500). Dry-run du 30/11.
    [int]$Concurrency = 100,
    # Un spectateur n'attend pas 60 s : au-delà, la requête compte comme un échec, et la panne se voit plus vite
    [int]$TimeoutSec = 20,
    [string]$Question = 'Résume le programme du DevDay en trois phrases.'
)

$ErrorActionPreference = 'Stop'
$endpoint = "$($Url.TrimEnd('/'))/api/chat"
$body = @{ question = $Question } | ConvertTo-Json -Compress
$client = [System.Net.Http.HttpClient]::new()
$client.Timeout = [TimeSpan]::FromSeconds($TimeoutSec)

Write-Host "$Requests requêtes vers $endpoint, $Concurrency en parallèle…`n"
$sw = [Diagnostics.Stopwatch]::StartNew()
$inflight = [System.Collections.Generic.List[object]]::new()
$results = [System.Collections.Generic.List[object]]::new()
$sent = 0

try {
    while ($sent -lt $Requests -or $inflight.Count) {
        while ($inflight.Count -lt $Concurrency -and $sent -lt $Requests) {
            $content = [System.Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json')
            $inflight.Add([pscustomobject]@{ Task = $client.PostAsync($endpoint, $content); Start = $sw.ElapsedMilliseconds })
            $sent++
        }
        $i = [Threading.Tasks.Task]::WaitAny([Threading.Tasks.Task[]]@($inflight.Task))
        $item = $inflight[$i]
        $inflight.RemoveAt($i)

        # 0 : pas de réponse à temps, connexion refusée…
        $code = 0
        if ($item.Task.IsCompletedSuccessfully) {
            $code = [int]$item.Task.Result.StatusCode
            $item.Task.Result.Dispose()
        }
        $ok = $code -eq 200
        Write-Host -NoNewline ($ok ? '.' : 'x') -ForegroundColor ($ok ? 'Green' : 'Red')
        $results.Add([pscustomobject]@{ Code = $code; Ms = $sw.ElapsedMilliseconds - $item.Start })
    }
}
finally {
    $client.Dispose()
}
$sw.Stop()

# --- Bilan
Write-Host "`n"
$results | Group-Object Code | Sort-Object Name | ForEach-Object {
    $label = switch ([int]$_.Name) {
        200 { 'OK' }
        429 { 'trop de requêtes (quota du modèle)' }
        0 { "pas de réponse en $TimeoutSec s (l'app attend le quota)" }
        { $_ -ge 500 } { 'erreur serveur' }
        default { '' }
    }
    $color = $_.Name -eq '200' ? 'Green' : 'Red'
    Write-Host ("  {0,4} × {1,-3} {2}" -f $_.Count, ($_.Name -eq '0' ? '---' : $_.Name), $label) -ForegroundColor $color
}
$ok = @($results | Where-Object Code -eq 200 | Sort-Object Ms)
$p50 = if ($ok) { $ok[[int][math]::Floor($ok.Count / 2)].Ms } else { '-' }
Write-Host ("`n  {0:P0} de succès · médiane {1} ms (réponses 200) · {2:N1} s au total · {3:N0} requêtes/min" -f `
    ($ok.Count / $Requests), $p50, $sw.Elapsed.TotalSeconds, ($Requests / $sw.Elapsed.TotalMinutes))
