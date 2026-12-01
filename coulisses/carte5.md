# Carte 05 · Le budget est divisé par deux

Mène : **Christophe** · Vote : **B, on réduit le modèle** · Parade ≤ 5 min

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

Avant : montrer le bandeau, **Plan : P0v3 · ≈ 58 €/mois**, **Logs : 90 j**, et la jauge, **⏱ médiane** du temps de réponse.

## Parade

`infra/main.bicepparam`, bloc carte 05 : **commenter** les deux lignes `build`, **décommenter** les quatre lignes de la carte :
```bicep
// param appSku = 'P0v3'                   // build
// param logRetentionDays = 90             // build
param appSku = 'B1'                        // carte 05
param logRetentionDays = 30                // carte 05
param budgetAmount = 50                    // carte 05
param budgetEmails = [ 'christophe@sparkx.tech' ]   // carte 05
```
```powershell
git commit -am "carte 05 : moitié prix" && git push && gh run watch
```
⏱ noter la durée du run, et la coupure de l'app au changement de plan.

## Preuve

```powershell
az appservice plan list -g $RG --query "[].sku.name" -o tsv
Ask-App "Où a lieu le DevDay ?"
```
→ `B1`, l'app répond. Bandeau : **Plan : B1 · ≈ 12 €/mois**, **Économie : ÷ 4,9 (avant ≈ 58 €/mois)**, **Logs : 30 j**, **Budget : 50 €/mois, alertes**. Jauge : la **⏱ médiane** ne bouge presque pas, le temps passe dans le modèle, pas dans la Web App.

Prix publics App Service Linux, Suède Centrale, sans remise (prices.azure.com, relevés le 30/11/2026).

## À dire

- « B1 garde l'intégration VNet : la carte 02 reste valable. On réduit là où la valeur est faible, jamais la sécurité. »
- **Leçon** : « Le coût est une exigence non fonctionnelle, au même titre que la sécurité. »

## Retour à `etat-build`

Remettre les lignes `build`, recommenter celles de la carte, puis :
```powershell
git commit -am "retour carte 05" && git push && gh run watch
```
→ Plan revenu en P0v3. Le budget reste en place (mode incrémental) : sans effet.
