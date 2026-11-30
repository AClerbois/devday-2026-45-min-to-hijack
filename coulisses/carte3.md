# Carte 03 · La région Azure est down

Mène : **Christophe** · Vote : **B, on redéploie ailleurs** · Parade ≤ 5 min

Avant : la France tourne, `gh variable get LOCATION` → `swedencentral`.

## Parade

```powershell
# Noms en dur : la panne vise toujours la Suède, même si les variables pointent déjà sur la France
az webapp stop -g rg-devday-2026-devsecops-talk-swedencentral -n app-devday-chaos-swedencentral
gh variable set LOCATION --body francecentral
gh workflow run deploy; Start-Sleep 5; gh run watch
```
→ Suède hors ligne, run vert. ⏱ noter la durée.

## Preuve

Relancer le bloc de variables de `run.md`, puis :
```powershell
$URL                     # → ...-francecentral.azurewebsites.net
Ask-App "Où a lieu le DevDay ?"
```
→ QR France (diapo 18 : `18` + Entrée). Bandeau : **Région : francecentral en bleu**.

## À dire

- Christophe : « Si votre infra n'est pas en code, votre plan de reprise est un document Word. »
- Christophe : « Elle tournait déjà. Une reprise qu'on n'a jamais déployée, c'est une reprise qui ne marche pas. »
- Mario : « Vous avez dû rescanner. En production, c'est Front Door ou Traffic Manager, prévu avant la panne. »

## Retour à `etat-build`

```powershell
gh variable set LOCATION --body swedencentral
az webapp start -g rg-devday-2026-devsecops-talk-swedencentral -n app-devday-chaos-swedencentral
```
Relancer le bloc de variables. ⚠ Tant que `LOCATION` vaut `francecentral`, chaque push part en France.
