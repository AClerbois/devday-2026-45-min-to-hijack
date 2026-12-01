# Le conducteur de la session

Le fil de la session, du terminal ouvert à la remise à zéro. Le détail de chaque carte est dans sa fiche (`carte1.md` à `carte10.md`). Pour la mise en place, voir `setup.md`.

---

## Avant d'entrer en scène

```powershell
cd devday-2026-45-min-to-hijack
git switch main
git pull
gh run list -w deploy -L 1
az account show -o table
```
→ Le dernier run est vert, la bonne souscription est active.

Ouvrir dans des onglets : l'app, le repo GitHub (onglet Actions), le portail Foundry, un terminal. Ouvrir l'app une fois pour la réveiller.

## Les variables et les raccourcis

Utilisés par toutes les fiches. **À recharger après la carte 03** (la région change).

```powershell
$LOCATION = (Select-String -Path infra/main.bicepparam -Pattern "^var region = '([a-z0-9]+)'").Matches.Groups[1].Value
$RG  = "rg-devday-2026-devsecops-talk-$LOCATION"
$APP = az webapp list -g $RG --query "[0].name" -o tsv
$FDY = az cognitiveservices account list -g $RG --query "[0].name" -o tsv
if ($APP) { $URL = "https://$(az webapp show -g $RG -n $APP --query defaultHostName -o tsv)" } else { Write-Warning "Aucune Web App dans $RG : le dernier déploiement est-il allé au bout ?" }

function Ask-App([string]$Question) {
    Invoke-RestMethod -Method Post "$URL/api/chat" -ContentType 'application/json; charset=utf-8' -Body (@{ question = $Question } | ConvertTo-Json)
}
function Show-Reglages {
    $settings = az webapp config appsettings list -g $RG -n $APP -o json | ConvertFrom-Json
    $settings | Where-Object { $_.name -like 'Ai__*' -or $_.name -like 'Features__*' -or $_.name -like 'Demo__*' } | ForEach-Object {
        [pscustomobject]@{ nom = $_.name; valeur = $_.name -eq 'Ai__Key' ? '(présente)' : $_.value }
    } | Format-Table -AutoSize
}
$URL
```
→ `$URL` se termine par la région en cours (`-swedencentral` au départ).

---

## L'app et le build (2'–8')

La plateforme a été déployée **la veille**, clé piège comprise. On montre :
- le repo et `infra/main.bicepparam` : chaque parade est déjà écrite, commentée ;
- le dernier run vert ;
- l'app en ligne : le bandeau (`Auth : clé API`, `Accès : Adrien Owner permanent` en rouge, `Dépendances` en rouge) et la jauge de trafic.

Adrien assume la clé : « Hier soir, l'identité managée me renvoyait des 401. Pas le temps d'attendre, j'ai mis la clé. »

Afficher **le QR code de la Suède** (diapo 7 du deck) : la salle commence à utiliser l'app.

---

## La boucle de chaque carte (8 min)

1. **Tirage** (1 min) : un spectateur tire et lit la carte. Projeter sa fiche (diapo masquée).
2. **Négociation et vote** (1 min 30) : à trois, puis main levée « Qui a raison ? ». Pendant la négociation, décommenter le bloc de la carte dans `infra/main.bicepparam` (ou commenter la ligne « build » et décommenter celle de la carte).
3. **Parade** (5 min) : **le push part dès la fin du vote** (un déploiement prend 3 à 6 min) :
   ```powershell
   git commit -am "carte 0X" && git push && gh run watch
   ```
   Pendant le déploiement, celui qui n'a pas le clavier explique ce qui se passe dans Azure.
4. **Preuve et leçon** (30 s) : la preuve de la fiche, le bandeau de l'app, la phrase de la carte.

---

## Les cartes

| Carte | Fiche | Mène | En une ligne |
|---|---|---|---|
| 01 · La clé API a fuité | [carte1.md](carte1.md) | Mario | Identité managée, clés interdites et régénérées |
| 02 · Le RSSI refuse l'accès public | [carte2.md](carte2.md) | Mario contre Adrien | Foundry en privé, le front reste public |
| 03 · La région est down | [carte3.md](carte3.md) | Christophe | Bascule en France par un commit d'une ligne |
| 04 · Quota du modèle épuisé | [carte4.md](carte4.md) | Adrien | Modèle de repli et limite par spectateur, jauge en direct |
| 05 · Le budget est divisé par deux | [carte5.md](carte5.md) | Christophe | B1, logs à 30 jours, budget ; coût affiché au bandeau |
| 06 · Injection de prompt | [carte6.md](carte6.md) | Mario | Filtrage strict, prompt cadré, filtre de sortie |
| 07 · Audit des accès | [carte7.md](carte7.md) | Christophe, Mario en auditeur | Owner retiré, lecture seule, écriture par le pipeline |
| 08 · Une CVE zero-day | [carte8.md](carte8.md) | Mario, Adrien au clavier | Inventaire, mitigation en CLI, correctif et verrou NuGet Audit |
| **10 · WTF-Carte (finale, 32')** | [carte10.md](carte10.md) | Adrien | Sentry → issue → reproduction → `fixable` → PR |
| 09 · On-prem | [carte9.md](carte9.md) | — | Non jouée à cette session |

---

## Après la session, ou entre deux répétitions

En répétition : empiler les cartes sans retour entre elles, et faire cette remise à zéro **une seule fois à la fin**. Elle supprime aussi ce que le mode incrémental laisse en place (private endpoint et CNAME `privatelink`, déploiement nano, politique stricte, budget, rôle Reader).

```powershell
az group delete -n rg-devday-2026-devsecops-talk-swedencentral --yes
az group delete -n rg-devday-2026-devsecops-talk-francecentral --yes
az cognitiveservices account list-deleted -o table
```
→ Les deux Foundry apparaissent en suppression douce (leur nom reste réservé 48 h). Les purger :

```powershell
az cognitiveservices account purge -g <rg> -n <nom-foundry> -l <région>
```

Revenir à l'infra et au code du build, sans toucher à la doc ni réécrire l'historique :
```powershell
git switch main
git checkout etat-build -- :/infra :/src
git commit -m "remise à zéro : infra et code de etat-build"
git push
gh run watch
```
→ Le pipeline recrée la Suède (~5 min).

La région de reprise, avec le même état du build (carte 03) :
```powershell
gh workflow run deploy -f location=francecentral; Start-Sleep 5; gh run watch
```
→ La France répond avec la clé de son propre Foundry (le Bicep pose `Ai__Key` par région).

> Pas de `git reset --hard` ni de push forcé : ils effaceraient les commits faits après le tag (fiches, doc, correctifs).
>
> **Crédit Azure** : les deux régions coûtent deux fois le build. Entre deux répétitions, supprimer au moins la France, et ne la redéployer que pour tester la carte 03 et à J-1.
>
> **Carte 10** : la remise à zéro ne touche ni Sentry ni GitHub. Résoudre l'incident Sentry et fermer l'issue et la PR de démonstration entre deux essais (voir `carte10.md`).
