# Carte 07 · Audit des accès demain matin

Mène : **Christophe**, Mario en auditeur · Vote : **B, droits minimaux, écriture par le pipeline** · Parade ≤ 5 min · **Push dès la fin du vote**

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

⚠ Jamais `--include-inherited` : Adrien est aussi Owner de la souscription.

## Avant : qui a la main ?

```powershell
az role assignment list -g $RG -o table
```
→ Adrien est **Owner** permanent. Bandeau : **Accès : Adrien Owner permanent**, en rouge.

## Parade

Retirer l'Owner tout de suite (vider la ligne du Bicep ne suffit pas : le mode incrémental ne supprime rien) :
```powershell
az role assignment delete --assignee 75d3aefe-042b-4e7a-b7b4-1dee9f4a4235 --role Owner -g $RG
```

`infra/main.bicepparam`, bloc carte 07 : **commenter** la ligne `build` (le piège), **décommenter** les deux lignes de la carte :
```bicep
// param devOwnerPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'       // build : le piège, Adrien Owner
param devOwnerPrincipalId = ''                                              // carte 07
param devReaderPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'         // carte 07
```
```powershell
git commit -am "carte 07 : lecture seule, écriture par le pipeline" && git push && gh run watch
```

## Preuve

```powershell
az role assignment list -g $RG -o table
az role assignment list -g $RG -o json > audit-acces.json
az monitor activity-log list -g $RG --offset 1h --query "[].{qui:caller, quoi:operationName.localizedValue}" -o table
```
→ Adrien est **Reader**, la preuve est exportée, le journal montre qui a retiré quoi. Bandeau : **Accès : lecture seule · écriture par le pipeline**.

## À dire

- « Lire tout le temps, écrire seulement par le pipeline. Le juste-à-temps sans licence, c'est la PR : un changement demandé, relu, appliqué, tracé. »
- Mario : « Vider la ligne ne retire pas l'Owner : en mode incrémental, Azure ne supprime pas ce qu'on retire du template. »
- Mario : « L'identité du pipeline a RBAC Administrator sur toute la souscription. C'est large. »
- **Leçon** : « Le moindre privilège, c'est facile au jour 1 et douloureux au jour 300. »

## Retour à `etat-build`

Remettre la ligne `build`, recommenter celles de la carte, puis :
```powershell
git commit -am "retour carte 07" && git push && gh run watch
Remove-Item audit-acces.json
```
→ Adrien est de nouveau Owner. Le rôle Reader reste en place (mode incrémental) : sans effet.

> Pas de PIM : le tenant est en Entra ID Free, sans licence P2 possible.
