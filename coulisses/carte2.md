# Carte 02 · Le RSSI refuse l'accès public

Mène : **Mario contre Adrien** · Vote : **ni A ni B, Foundry privé, front public** · Parade ≤ 5 min · **Push dès la fin du vote**

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

## Avant : Foundry est ouvert sur Internet

```powershell
function Ask-Foundry([string]$Question) {   # le modèle, depuis le portable, avec le jeton Entra du présentateur
    $token = az account get-access-token --resource https://cognitiveservices.azure.com --query accessToken -o tsv
    $body = @{ model = 'gpt-4.1-mini'; messages = @(@{ role = 'user'; content = $Question }); max_tokens = 100 } | ConvertTo-Json -Depth 4
    try { (Invoke-RestMethod -Method Post "https://$FDY.openai.azure.com/openai/v1/chat/completions" -Headers @{ Authorization = "Bearer $token" } -ContentType 'application/json' -Body $body).choices[0].message.content }
    catch { "Refusé : HTTP $([int]$_.Exception.Response.StatusCode) $(($_.ErrorDetails.Message | ConvertFrom-Json).error.message)" }
}
Ask-Foundry "Où a lieu le DevDay ?"     # → répond, depuis le Wi-Fi de la salle
```

## Parade

`infra/main.bicepparam`, ajouter :
```bicep
param enablePrivate = true
```
```powershell
git commit -am "carte 02 : Foundry en privé" && git push && gh run watch
```
⏱ noter la durée du run (dry-run : 5 min 40 s).

## Preuve

```powershell
Ask-Foundry "Où a lieu le DevDay ?"     # → Refusé : HTTP 403, public access is disabled
Ask-App     "Où a lieu le DevDay ?"     # → l'app répond, via le VNet
```
→ Bandeau : **Réseau : privé (private endpoint)**.

## À dire

- « Le portable est dehors, l'app est dedans. »
- « Le pipeline déploie toujours : le plan de contrôle reste joignable, seul le plan de données passe en privé. »
- **Leçon** : « Le réseau privé, c'est un paramètre si on l'a prévu, un projet sinon. »

## Retour à `etat-build`

```powershell
git checkout etat-build -- :/infra/main.bicepparam
git commit -am "retour etat-build" && git push && gh run watch
```
→ `Ask-Foundry` répond de nouveau. Le VNet et le private endpoint restent en place (mode incrémental) : sans effet sur les autres cartes.

> Le rôle « Cognitive Services OpenAI User » du présentateur (`demoUserPrincipalId`) fait partie du build : sa propagation prend plusieurs minutes, impossible en direct. Sans lui, Foundry répond 401 avant même de regarder le réseau.
