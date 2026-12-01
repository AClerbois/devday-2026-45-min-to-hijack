# Carte 09 · Le client veut du on-prem

> **Non jouée à cette session** : la finale est la carte 10 (WTF). Fiche gardée pour une prochaine session.

Les trois · Vote : **les deux, c'est le même code** · Rien dans Azure · Sur **la machine de scène**

## La veille

Le téléchargement du modèle est long :
```powershell
winget install Microsoft.FoundryLocal
foundry model run phi-4-mini
```

## En direct

```powershell
foundry service status
foundry model list
```
→ L'URL du service (ex. `http://127.0.0.1:5273`) et l'identifiant exact du modèle chargé.

```powershell
$env:Ai__Mode     = "local"
$env:Ai__Endpoint = "http://127.0.0.1:5273/v1"
$env:Ai__Model    = "<identifiant du modèle>"
dotnet run --project src
```

## Preuve

1. La même question à l'app cloud et à l'app locale, côte à côte. Commenter honnêtement l'écart de qualité.
2. **Couper le Wi-Fi** : l'app locale répond toujours.

→ Bandeau local : **Région : local en orange** · **Mode : local**.

## À dire

- « Même code, même config. »
- **Leçon** : « La portabilité se décide à la première ligne de code. »
- Débrief : « Souverain ne veut pas dire on-prem, et on-prem ne veut pas dire sûr. »

## Retour

`Ctrl+C`, puis :
```powershell
Remove-Item Env:Ai__Mode, Env:Ai__Endpoint, Env:Ai__Model
```
Rallumer le Wi-Fi.
