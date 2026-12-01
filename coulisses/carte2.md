# Carte 02 · Le RSSI refuse l'accès public

Mène : **Mario contre Adrien** · Vote : **ni A ni B, Foundry privé, front public** · Parade ≤ 5 min · **Push dès la fin du vote**

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

## Avant : Foundry est ouvert sur Internet

```powershell
Resolve-DnsName "$FDY.openai.azure.com" -DnsOnly | Select-Object -First 2 Name, NameHost
az cognitiveservices account show -g $RG -n $FDY --query properties.publicNetworkAccess -o tsv
Ask-App "Où a lieu le DevDay ?"
```
→ Pas de « privatelink », `Enabled`, l'app répond.

Bonus, le modèle interrogé depuis le portable (jeton Entra du présentateur) :
```powershell
function Ask-Foundry([string]$Question) {
    $token = az account get-access-token --resource 'https://cognitiveservices.azure.com/' --query accessToken -o tsv
    $body = @{ model = 'gpt-4.1-mini'; messages = @(@{ role = 'user'; content = $Question }); max_tokens = 100 } | ConvertTo-Json -Depth 4
    try { (Invoke-RestMethod -Method Post "https://$FDY.openai.azure.com/openai/v1/chat/completions" -Headers @{ Authorization = "Bearer $token" } -ContentType 'application/json' -Body $body).choices[0].message.content }
    catch { "Refusé : HTTP $([int]$_.Exception.Response.StatusCode) $(($_.ErrorDetails.Message | ConvertFrom-Json).error.message)" }
}
Ask-Foundry "Où a lieu le DevDay ?"
```
→ Le modèle répond, depuis le Wi-Fi de la salle.

## Parade

`infra/main.bicepparam`, **décommenter** le bloc carte 02 :
```bicep
param enablePrivate = true
```
```powershell
git commit -am "carte 02 : Foundry en privé" && git push && gh run watch
```
⏱ noter la durée du run (dry-run : 5 min 40 s). Pendant le run : le Bicep crée le VNet, le private endpoint et les 3 zones DNS privées, intègre la Web App au VNet et coupe l'accès public de Foundry.

## Preuve

```powershell
Resolve-DnsName "$FDY.openai.azure.com" -DnsOnly | Select-Object -First 2 Name, NameHost
az cognitiveservices account show -g $RG -n $FDY --query properties.publicNetworkAccess -o tsv
Ask-App "Où a lieu le DevDay ?"
Ask-Foundry "Où a lieu le DevDay ?"
```
→ `...privatelink.openai.azure.com`, `Disabled`, l'app répond (via le VNet), `Refusé : HTTP 403`. Bandeau : **Réseau : privé (private endpoint)**.

## À dire

- « Le portable est dehors, l'app est dedans. »
- « Le pipeline déploie toujours : le plan de contrôle reste joignable, seul le plan de données passe en privé. »
- **Leçon** : « Le réseau privé, c'est un paramètre si on l'a prévu, un projet sinon. »

## Retour à `etat-build`

Recommenter le bloc carte 02, puis :
```powershell
git commit -am "retour carte 02" && git push && gh run watch
```
→ `Enabled`, `Ask-Foundry` répond de nouveau. Le VNet, le private endpoint et le CNAME `privatelink` restent en place (mode incrémental) : la preuve DNS ne marche qu'une fois, sur un Foundry neuf.

> `Ask-Foundry` demande le rôle « Cognitive Services OpenAI User » du présentateur (`demoUserPrincipalId`), posé au build : sa propagation prend jusqu'à ~20 min. Sans lui, Foundry répond 401 avant même de regarder le réseau.
