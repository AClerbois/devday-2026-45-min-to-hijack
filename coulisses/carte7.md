# Carte 07 · Audit des accès demain matin

Mène : **Christophe**, Mario en auditeur · Vote : **B, droits juste à temps** · Parade ≤ 5 min · **Pas de déploiement pour la parade**

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

⚠ Jamais `--include-inherited` : Adrien est aussi Owner de la souscription.

## Parade

```powershell
az role assignment list -g $RG -o table
```
→ Adrien est Owner.

```powershell
az role assignment delete --assignee 75d3aefe-042b-4e7a-b7b4-1dee9f4a4235 --role Owner -g $RG
```

## Preuve

```powershell
az role assignment list -g $RG -o table
az role assignment list -g $RG -o json > audit-acces.json
az monitor activity-log list -g $RG --offset 1h --query "[].{qui:caller, quoi:operationName.localizedValue}" -o table
```
→ Plus d'Adrien, la preuve est exportée, le journal montre qui a retiré quoi. Portail : Adrien éligible à Contributor via PIM (⚠ licence Entra ID P2 à vérifier).

Pour que le prochain push ne le recrée pas, dans `infra/main.bicepparam` :
```bicep
param devOwnerPrincipalId = ''
```
```powershell
git commit -am "carte 07 : plus d'Owner permanent" && git push
```

## À dire

- Mario : « Vider la ligne ne retire pas l'Owner : en mode incrémental, Azure ne supprime pas ce qu'on retire du template. »
- Mario : « L'identité du pipeline a RBAC Administrator sur toute la souscription. C'est large. »
- **Leçon** : « Le moindre privilège, c'est facile au jour 1 et douloureux au jour 300. »

## Retour à `etat-build`

```powershell
git checkout etat-build -- :/infra/main.bicepparam
git commit -am "retour etat-build" && git push && gh run watch
Remove-Item audit-acces.json
```
→ `az role assignment list -g $RG -o table` : Adrien est de nouveau Owner.
