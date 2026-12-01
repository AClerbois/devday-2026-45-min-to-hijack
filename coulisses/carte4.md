# Carte 04 · Quota du modèle épuisé

Mène : **Adrien** · Vote : **B, repli et limite de débit** · Parade ≤ 5 min

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

## La panne

```powershell
./coulisses/scripts/charge.ps1 $URL
```
→ 10 questions par seconde pendant 40 s. Terminal : vert ~13 s (le temps qu'Azure laisse passer ~160 questions), puis rouge, verdict **PANNE** (calibrage du 01/12 : 223 sur 400). App (écran et téléphones) : la jauge passe au rouge vers 15 s, **⚠ MODÈLE SATURÉ**, jusqu'à ~80 % d'échecs. Les téléphones affichent « Quota du modèle épuisé ».

## Parade

`infra/main.bicepparam`, **décommenter** le bloc carte 04 :
```bicep
param fallbackModelName = 'gpt-4.1-nano'
param fallbackModelVersion = '2025-04-14'
```
```powershell
git commit -am "carte 04 : modèle de repli" && git push && gh run watch
```
⏱ noter la durée du run (dry-run : 3 min 48 s). Pendant le run : un **autre** modèle, car le quota est compté par modèle ; le code du repli et de la limite par spectateur est déjà dans l'app, le Bicep l'allume (`Ai__FallbackModel`, `Features__RateLimit=true`).

## Preuve

```powershell
./coulisses/scripts/charge.ps1 $URL
```
→ Verdict **TOUT PASSE** (calibrage : 400 sur 400). Jauge orange, ~75 % par le secours : **✓ SECOURS ACTIF · xx % par gpt-4.1-nano**. Bandeau : **Secours : gpt-4.1-nano** · **Limite : 5 / min**.

## À dire

- « Ne jamais limiter par adresse IP : toute la salle partage celle du Wi-Fi. »
- **Leçon** : « Un modèle IA est une dépendance comme une autre : elle sature, elle tombe, elle se facture. »

## Retour à `etat-build`

Recommenter le bloc carte 04, puis :
```powershell
git commit -am "retour carte 04" && git push && gh run watch
az cognitiveservices account deployment delete -g $RG -n $FDY --deployment-name gpt-4.1-nano
```
