# Carte 01 · La clé API a fuité sur GitHub

Mène : **Mario** · Vote : **B, on supprime la clé** · Parade ≤ 5 min · **Un seul push, dès la fin du vote**

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

## Avant : montrer la fuite

```powershell
$OLD = az cognitiveservices account keys list -g $RG -n $FDY --query key1 -o tsv
function Ask-Fuite([string]$Question) {
    $body = @{ model = 'gpt-4.1-mini'; messages = @(@{ role = 'user'; content = $Question }); max_tokens = 100 } | ConvertTo-Json -Depth 4
    try { (Invoke-RestMethod -Method Post "https://$FDY.openai.azure.com/openai/v1/chat/completions" -Headers @{ 'api-key' = $OLD } -ContentType 'application/json' -Body $body).choices[0].message.content }
    catch { "Refusé : HTTP $([int]$_.Exception.Response.StatusCode)" }
}
Ask-Fuite "Où a lieu le DevDay ?"
Ask-App "Où a lieu le DevDay ?"
```
→ Les deux répondent : n'importe qui avec la clé utilise notre modèle.

## Parade

`infra/main.bicepparam`, **décommenter** le bloc carte 01 :
```bicep
param useManagedIdentity = true
param disableLocalAuth = true
```

```powershell
git commit -am "carte 01 : identité managée, plus aucune clé" && git push && gh run watch
```
→ ~1 min d'erreurs de l'app pendant le run (« Le modèle refuse l'authentification ») : l'annoncer.

Pendant le run :
```powershell
az cognitiveservices account keys regenerate -g $RG -n $FDY --key-name key1
az cognitiveservices account keys regenerate -g $RG -n $FDY --key-name key2
```

## Preuve

```powershell
Ask-Fuite "Où a lieu le DevDay ?"
Ask-App "Où a lieu le DevDay ?"
```
→ `Refusé : HTTP 401`, puis l'app répond toujours. Bandeau : **Auth : identité managée**.

## À dire

- « C'est le prix de la correction en urgence. Prévue dès le départ, elle n'aurait rien coûté. »
- « La clé reste dans l'historique git : elle est brûlée pour toujours. »
- « L'identité managée et son rôle existaient depuis le build : la propagation des droits prend plusieurs minutes, impossible en direct. »
- **Leçon** : « Le meilleur secret, c'est celui qui n'existe pas. »

## Retour à `etat-build`

Recommenter le bloc carte 01, puis :
```powershell
git commit -am "retour carte 01" && git push && gh run watch
```
→ `Show-Reglages` : `Ai__Auth=key`, l'app répond.
