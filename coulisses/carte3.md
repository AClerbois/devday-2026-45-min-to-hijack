# Carte 03 · La région Azure est down

Mène : **Christophe** · Vote : **B, on redéploie ailleurs** · Parade ≤ 5 min

Avant : la France tourne. Dans `infra/main.bicepparam` : `var region = 'swedencentral'`.

## Parade

La panne vise la Suède en dur, quelles que soient les variables chargées :
```powershell
az webapp stop -g rg-devday-2026-devsecops-talk-swedencentral -n app-devday-chaos-swedencentral
```
→ Suède hors ligne.

`infra/main.bicepparam`, bloc carte 03 : **commenter** la ligne `build`, **décommenter** la ligne de la carte (projeter le diff) :
```bicep
// var region = 'swedencentral'            // build
var region = 'francecentral'               // carte 03
```
```powershell
git commit -am "carte 03 : bascule en France" && git push && gh run watch
```
→ Run vert, étape « Région : francecentral ». ⏱ noter la durée. Pendant le run : la France tourne depuis la veille (*warm standby*), le pipeline n'y pousse que ce qui a changé, parades déjà jouées comprises. C'est ce qui tient dans les 5 minutes, sans attente de propagation des droits si la carte 01 est passée.

## Preuve

Relancer le bloc de variables de `run.md`, puis :
```powershell
$URL
Ask-App "Où a lieu le DevDay ?"
```
→ `...-francecentral.azurewebsites.net`, l'app répond. QR France (diapo 18 : `18` + Entrée). Bandeau : **Région : francecentral en bleu**.

## À dire

- Christophe : « Si votre infra n'est pas en code, votre plan de reprise est un document Word. »
- Christophe : « Elle tournait déjà. Une reprise qu'on n'a jamais déployée, c'est une reprise qui ne marche pas. »
- Mario : « Vous avez dû rescanner. En production, c'est Front Door ou Traffic Manager, prévu avant la panne. »

## Retour à `etat-build`

```powershell
az webapp start -g rg-devday-2026-devsecops-talk-swedencentral -n app-devday-chaos-swedencentral
```
Remettre la ligne `build` et recommenter celle de la carte, puis :
```powershell
git commit -am "retour carte 03" && git push && gh run watch
```
Relancer le bloc de variables. ⚠ Tant que la région vaut `francecentral`, chaque push part en France.
