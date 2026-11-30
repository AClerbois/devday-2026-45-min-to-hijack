# Carte 02 · Le RSSI refuse l'accès public

Mène : **Mario contre Adrien** · Vote : **ni A ni B, Foundry privé, front public** · Parade ≤ 5 min

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

⚠ Déploiement lent (private endpoint, DNS) : lancer le push **dès la fin du vote**.

## Parade

`infra/main.bicepparam`, ajouter :
```bicep
param enablePrivate = true
```
```powershell
git commit -am "carte 02 : Foundry en privé" && git push && gh run watch
```
⏱ noter la durée du run.

## Preuve

```powershell
curl.exe -s -w "`n%{http_code}`n" "https://$FDY.openai.azure.com/openai/models?api-version=2024-10-21"   # → 403, public access is disabled
Ask-App "Où a lieu le DevDay ?"                                                                          # → répond, via le VNet
```

## À dire

- « Le pipeline déploie toujours : le plan de contrôle reste joignable, seul le plan de données passe en privé. »
- **Leçon** : « Le réseau privé, c'est un paramètre si on l'a prévu, un projet sinon. »

## Retour à `etat-build`

```powershell
git checkout etat-build -- infra/main.bicepparam
git commit -am "retour etat-build" && git push && gh run watch
```
→ Accès public rouvert. Le VNet et le private endpoint restent en place (mode incrémental) : sans effet sur les autres cartes.
