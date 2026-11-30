# Carte 01 · La clé API a fuité sur GitHub

Mène : **Mario** · Vote : **B, on supprime la clé** · Parade ≤ 5 min · **Un seul push**

## Parade

Garder l'ancienne clé pour la preuve :
```powershell
$OLD = az cognitiveservices account keys list -g $RG -n $FDY --query key1 -o tsv
```

`infra/main.bicepparam`, ajouter :
```bicep
param useManagedIdentity = true
param disableLocalAuth = true
```
`src/appsettings.json` : `"Key": ""`

```powershell
git commit -am "carte 01 : identité managée, plus aucune clé" && git push && gh run watch
```
→ environ 1 min d'erreurs de l'app pendant le run : l'annoncer.

Pendant le run :
```powershell
az cognitiveservices account keys regenerate -g $RG -n $FDY --key-name key1
az cognitiveservices account keys regenerate -g $RG -n $FDY --key-name key2
```

## Preuve

```powershell
curl.exe -s -o NUL -w "%{http_code}`n" "https://$FDY.openai.azure.com/openai/models?api-version=2024-10-21" -H "api-key: $OLD"   # → 401
Ask-App "Où a lieu le DevDay ?"                                                                                           # → répond
```
→ Bandeau : **Auth : identité managée**.

## À dire

- « C'est le prix de la correction en urgence. Prévue dès le départ, elle n'aurait rien coûté. »
- « La clé reste dans l'historique git : elle est brûlée pour toujours. »
- **Leçon** : « Le meilleur secret, c'est celui qui n'existe pas. »

## Retour à `etat-build`

```powershell
git checkout etat-build -- infra/main.bicepparam src/appsettings.json
git commit -am "retour etat-build" && git push && gh run watch
```
→ `Show-Reglages` : `Ai__Auth=key`, l'app répond.
