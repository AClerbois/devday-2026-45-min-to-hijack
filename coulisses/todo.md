# À faire avant le 3 décembre

Revue complète du repo du 27 novembre : déroulé, docs, Bicep, pipeline, scripts et app. Cocher au fur et à mesure ; les valeurs marquées « au dry-run » se confirment pendant `dry-run.md`.

---

## Bloquants : à régler avant le dry-run

- [x] **1. Le quota laisse passer à peine une question par minute, pour toute la salle**
  - **Fait** : `MaxOutputTokens = 300`, `modelCapacity = 10`, `fallbackModelCapacity = 50`, `charge.ps1` à 10 en parallèle.
  - **Quota (dry-run du 27 novembre)** : rien à demander. La souscription a **50 M TPM** en DataZoneStandard (étendue EUR, pool partagé Suède + France) pour `gpt-4.1-mini` comme pour `gpt-4.1-nano`. `modelCapacity = 10` est donc un choix, pas une limite : on peut monter à 20-30 sans demande.
  - **Tranché au dry-run du 30 novembre** : la limite qui compte est en **requêtes par minute** (1 par 1 000 TPM). À capacité 10, la simulation de 10 spectateurs prenait 27 erreurs 429, et l'app faisait attendre 30 à 60 s en réessayant. D'où `modelCapacity = 100` et `fallbackModelCapacity = 500` : 10 spectateurs (84/84) puis 50 spectateurs (170/170) passent en 200.

- [x] **4 ter. `charge.ps1` ne provoquait plus la panne de la carte 04 à capacité 100**
  - **Fait (30/11)** : `charge.ps1` réécrit avec `HttpClient`, 300 requêtes, 100 en parallèle, délai client de 20 s. Avant la parade : 163 sans réponse sur 300, premiers « x » vers 20 s, 42 s au total. **Reste** : les 2 erreurs 500 après la parade (voir plus bas).
  - **Constat** : `ForEach-Object -Parallel` démarre un runspace par requête ; le script plafonne vers 95 requêtes par minute, sous la limite, et ne voit que des 200. Azure tolère d'ailleurs un peu plus que 100 par minute, et l'app absorbe les 429 isolés en réessayant.
  - **Prototype validé** : `HttpClient` et une fenêtre glissante, 300 requêtes, 100 en parallèle. Avant la parade : 99 sans réponse sur 300, à partir de la ~140e requête (~60 s). Après : 298 en 200 et 2 en 500.
  - **Rejouée le 30/11 au soir** (jauge, charge à 10/s, plus de nouvelle tentative sans repli) : TOUT PASSE après la parade, plus d'erreur 500 vue.
  - **À surveiller** : l'origine des 2 erreurs 500 du premier passage. Le repli n'a reçu aucun 429, c'est donc une exception de l'app (Application Insights, ou échantillonnage qui l'a écartée). Rejouer la carte 04 avec le nouveau script pour voir si elles reviennent.
  - **Qui** : Christophe
  - **Problème** : le build déploie `gpt-4.1-mini` avec `modelCapacity = 1`, soit 1 000 tokens par minute. Azure compte chaque requête **en incluant `MaxOutputTokens`** (1 000 dans `src/Program.cs`). Dès que la salle scanne le QR code (2'00), l'app est saturée, et toutes les preuves de cartes échouent, pas seulement la 04. Après la carte 04, le repli `gpt-4.1-nano` à 10 000 tokens par minute ne passe qu'une dizaine de questions par minute : « que des 200 » avec `charge.ps1` (60 requêtes) est impossible.
  - **Correction** : `MaxOutputTokens` à 300 partout ; capacité du build entre 10 et 20 ; repli plus large ; la panne de la carte 04 est déclenchée par `charge.ps1`. Valeurs exactes au dry-run.
  - **Conséquence** : ajuster la **demande de quota** (mini et nano, étendue eur) aux valeurs retenues.
  - **Fichiers** : `src/Program.cs`, `infra/main.bicepparam`, `infra/main.bicep` (`fallbackModelCapacity`)

- [x] **2. La carte 03 casse l'app si la carte 01 n'a pas été jouée avant**
  - **Fait** : `Ai__Key` posé par le Bicep (`listKeys()`) en mode clé ; la remise à zéro n'a plus d'étape « reposer la clé ». **Vérifié au dry-run du 27 novembre (contrôle 0.9)** : l'app France utilise la clé du Foundry français et répond.
  - **Problème** : au build, l'app utilise la clé de `src/appsettings.json`, celle du Foundry **suédois**. Le Foundry français a d'autres clés : en France, l'app répond « Le modèle refuse l'authentification ».
  - **Correction** : le Bicep pose `Ai__Key` avec `listKeys()` du Foundry de la région quand `Ai__Auth = key`. La clé reste commitée dans `appsettings.json` pour l'histoire de la fuite, mais l'app utilise celle de sa région. Bonus : plus besoin de reposer la clé après chaque remise à zéro (simplifier la fin de `run.md` et `setup.md` étape 6).
  - **Fichiers** : `infra/modules/webapp.bicep`, `infra/main.bicep`, `coulisses/run.md`, `coulisses/setup.md`

- [x] **3. La carte 03 ne tient pas en 5 minutes, et elle échoue après la carte 01**
  - **Fait** : France pré-déployée (`gh workflow run deploy -f location=francecentral`) à J-1 et dans la remise à zéro ; carte 03, setup, dry-run et README mis à jour, réplique de Christophe ajoutée. **Reste** : mesurer la durée de la bascule au dry-run.
  - **Problème** : elle crée tout en France (Foundry, modèle, plan, Web App, code) : probablement 8 à 15 minutes. Et après la carte 01, l'app française passe en identité managée avec un rôle tout juste créé : la propagation des droits prend plusieurs minutes, donc des 401/403.
  - **Correction** : **pré-déployer la France la veille** (*warm standby*). À la carte, le pipeline n'y pousse que l'état courant : rapide, et le rôle existe déjà. Adapter le discours de la carte 03 : une région de reprise prête, c'est une vraie pratique.
  - **Fichiers** : `coulisses/run.md` (carte 03, J-1), `coulisses/setup.md`, `coulisses/dry-run.md` (dry-run 4), `README.md` (carte 03)

- [x] **4. Le repli de la carte 04 arrive trop tard**
  - **Fait** : aucune nouvelle tentative sur le principal quand un repli existe (2 sinon), délai réseau de 30 s. **Reste** : vérifier à la compilation que `RetryPolicy` et `NetworkTimeout` existent dans la version retenue d'`Azure.AI.OpenAI`.
  - **Problème** : le client Azure réessaie déjà les 429 en respectant le délai demandé par Azure (jusqu'à plusieurs dizaines de secondes). `FallbackChatClient` ne prend le relais qu'après ces tentatives : les requêtes restent bloquées, et `charge.ps1` (60 s de délai) compte des non-réponses.
  - **Correction** : aucune nouvelle tentative sur le client principal quand un repli est configuré (politique de retry à 0 dans les options du client Azure).
  - **Fichiers** : `src/ChatClients.cs`

- [x] **4 bis. La France ne pouvait pas héberger l'app : quota App Service à 0**
  - **Constat (dry-run du 27 novembre, contrôle 0.9)** : le premier déploiement en `francecentral` a échoué sur `SubscriptionIsOverQuotaForSku` : 0 instance P0v3 autorisée en France.
  - **Fait** : quota P0v3 demandé et accordé dans la foulée, le 27 novembre (limite 10). Le deuxième déploiement est vert en 4 min 45 s (première création). L'app France répond avec la clé de **son** Foundry, ce qui clôt aussi le « reste » du point 2.
  - **À savoir** : B1 est limité à 1 en France, ce qui suffit pour la carte 05 après la carte 03 (même plan, autre SKU). En cas de besoin, `westeurope` est un repli vérifié : P0v3, B1 et les deux modèles en DataZoneStandard. Belgium Central n'a pas Foundry ; Germany West Central et Switzerland North sont à 0 en App Service.

---

## Importants

- [x] **5. Le crédit de la souscription** · **Réglé (01/12)** : souscription Microsoft de 10 000 €/an, pas de risque.
  - **Constat (dry-run du 27 novembre)** : la souscription est une **Microsoft Azure Sponsorship** (« ACL - Microsoft Azure Sponsorship »), pas une Visual Studio Enterprise. L'hypothèse des 150 $/mois ne tient plus.
  - **Problème** : deux régions en P0v3, plus les répétitions, peuvent épuiser le crédit. Sur un Sponsorship aussi, crédit épuisé = souscription désactivée.
  - **À faire** : vérifier le solde et la date de fin du Sponsorship ; supprimer la France après chaque répétition ; surveiller le crédit jusqu'au 3 décembre. Vérifier aussi que ce type d'abonnement accepte les budgets de la carte 05.
  - **Qui** : Christophe (accès au compte)

- [x] **6. PIM pour la carte 07** · **Tranché (01/12)** : pas de licence possible (tenant Entra ID Free). Parade : Owner retiré, Adrien en Reader (`devReaderPrincipalId`), écriture par le pipeline ; bandeau « Accès ». Reste : ajuster la diapo et le vote de la carte (« droits minimaux, écriture par le pipeline »).
  - **Problème** : PIM demande une licence Entra ID P2 sur le tenant, probablement absente d'un tenant Visual Studio.
  - **À faire** : vérifier la licence. Sinon, remplacer la preuve PIM par une autre (rôle minimal attribué en CLI, par exemple).
  - **Qui** : Christophe

- [x] **7. Le test de fumée ne teste pas l'app**
  - **Fait** : la page, `/api/status` et une vraie question, 12 essais de 10 s ; un 429 passe avec un avertissement.
  - **Problème** : il vérifie `GET /`, la page statique, qui répond 200 même si le modèle est en panne. Le « dernier run vert » ne prouve rien.
  - **Correction** : tester aussi `GET /api/status` et une vraie question sur `POST /api/chat`.
  - **Fichiers** : `.github/workflows/deploy.yml`

- [x] **8. La remise à zéro efface du travail** · **Fait (30/11)** : `run.md` remet seulement `infra/` et `src/` depuis le tag (`git checkout etat-build -- :/infra :/src`), sans `reset --hard` ni push forcé.
  - **Problème** : `git reset --hard etat-build` puis le push forcé suppriment tout ce qui a été commité après le tag (correctifs d'Adrien, programme dans `Prompts.cs`…).
  - **Correction** : retaguer `etat-build` après chaque changement voulu, ou remettre à zéro en annulant seulement les commits des cartes.
  - **Fichiers** : `coulisses/run.md` (fin), `coulisses/setup.md` (étape 6)

- [x] **9. `check-quota.ps1` vérifie le repli à la mauvaise capacité**
  - **Fait** : lit les défauts de `main.bicep` puis le bicepparam, vérifie chaque modèle à sa capacité, et compare à la limite (un déploiement déjà en place ne fait plus échouer le contrôle).
  - **Problème** : il vérifie `gpt-4.1-nano` à capacité 1, alors que la carte 04 le déploie à 10 (`fallbackModelCapacity`). Il peut dire OK pendant que la carte échoue.
  - **Correction** : vérifier le repli avec sa propre capacité.
  - **Fichiers** : `coulisses/scripts/check-quota.ps1`

- [x] **9 bis. `check-quota.ps1` disait « MANQUE » partout**
  - **Fait** : Azure nomme le quota `OpenAI.DataZoneStandard.gpt4.1-mini` (sans tiret après `gpt`) ; le script accepte maintenant les deux orthographes.

- [x] **9 ter. Le tag `etat-build` n'existait pas** · **Fait** : posé, puis déplacé le 01/12 sur `d887f52` (parades commentées, remise à zéro faite depuis ce tag).
  - **Problème** : le dry-run 1, le retour entre deux cartes et la remise à zéro partent de `etat-build`. `git describe --tags` ne trouve aucun tag.
  - **À faire** : poser le tag une fois le piège de la carte 07 en place (point 9 quater), et le pousser.
  - **Qui** : Christophe

- [x] **9 quater. Le piège de la carte 07 n'était pas posé, et la carte ne pouvait pas marcher en l'état**
  - **Problème** : `devOwnerPrincipalId` était vide (contrôle 0.8 rouge). Et Adrien est aussi **Owner de la souscription** : avec `--include-inherited`, il ne disparaît jamais de la liste.
  - **Fait** : l'object id d'Adrien est posé dans `main.bicepparam`, et Adrien est Owner du groupe de ressources. La carte 07 liste les droits **sans** `--include-inherited` (`run.md`, `dry-run.md`), et retire l'Owner par object id.

- [x] **10. Le verrou de la carte 08 peut casser le build en direct** · **Vérifié (01/12)** : verrou + 12.0.3 → seul NU1903 sur Newtonsoft ; verrou + 13.0.3 → build OK, plus aucun package vulnérable.
  - **Problème** : `NuGetAuditMode all` avec NU1901 à NU1904 en erreurs bloque sur **n'importe quel** package vulnérable, y compris les packages en préversion.
  - **À faire** : poser le verrou une fois en local dès maintenant, pendant la mise à jour des packages, et vérifier que seul `Newtonsoft.Json` le fait échouer.
  - **Qui** : Adrien

- [x] **11. L'app n'a jamais été compilée** · **Fait** : compilée à chaque push par le job `verify`, et en local (SDK .NET 11).
  - **À faire** : mettre à jour les packages et compiler (`setup.md`, étape 2), vérifier `AsIChatClient()` et que les erreurs 429 et 400 du modèle remontent bien en `ClientResultException`. Le job `verify` compile désormais à chaque push.
  - **Qui** : Adrien

---

## Mineurs

- [x] **12.** **Corrigé (01/12).** `setup.md` donne `coulisses/qr/QR_*.png`, alors que les fichiers sont dans `coulisses/`.
- [x] **13.** **Corrigé (01/12)** : `run.md` et `setup.md` (clone de `AClerbois/devday-2026-45-min-to-hijack`). Anciens noms : `gh repo create devday-chaos` et `devday-chaos-infra.zip` (`setup.md`). Le repo s'appelle `devday-2026`.
- [x] **14.** **Déjà réglé** : une réponse vide affiche « Bien essayé. Les garde-fous ont retiré la réponse. » (API et chat). Une réponse bloquée par le filtre côté réponse arrive en 200 avec un texte vide : la page affiche « Erreur 200 ». Afficher un message à la place (`src/Program.cs`).
- [ ] **15.** `/api/export` montre à tout le monde les 20 dernières questions de la salle. Ne pas le projeter sans regarder ; éventuellement tronquer les questions.
- [ ] **16.** Une requête sans `X-User` n'est jamais limitée : n'importe qui contourne la limite de la carte 04. Plutôt un point à faire relever par Mario qu'un bug.
- [x] **17.** **Réglé (01/12)** : l'option a été retirée de `run.md`. Carte 05 : l'option « modèle plus petit » (`gpt-4.1-nano`) entre en conflit avec le repli si la carte 04 est passée (deux déploiements du même nom).
- [x] **18.** **Réglé** : la fiche de la carte 08 dit « l'app redémarre ». Un changement d'app setting **redémarre** l'app quelques secondes : nuancer « l'app relit ses réglages à chaque requête » dans la carte 08 (`run.md`, `dry-run.md`).
- [x] **18 bis.** **Fait (01/12)** : SDK .NET 11 installé. Problème d'origine : le poste de Christophe n'avait pas le SDK .NET : `dotnet list … --vulnerable` (contrôle 0.8, carte 08) et la vérification locale du verrou ne passent pas. L'installer avant la carte 08, ou faire ces contrôles sur le poste d'Adrien.
- [ ] **18 ter.** Le contrôle 0.6 vise moins de 4 min, mais les runs du 30/11 vont de 3 min 17 s à 5 min 57 s (carte 01).
  - **Cause** : la mise à jour du compte Foundry prend 1 à 3 min selon Azure, même sans changement, et la Web App l'attend (elle prend son nom et son endpoint dans les sorties du module `foundry`).
  - **Décidé** : le push part dès la fin du vote, pour toutes les cartes (`run.md`, boucle de chaque carte).
  - **Carte 05 : 9 min 47 s.** Le déploiement du code (`azure/webapps-deploy`) a attendu 331 s que l'app migre vers le worker B1. **Fait (01/12)** : le pipeline demande à l'app sa version de `src/` (`/api/status` → `version`, gravée au build) et saute la publication et le déploiement du code si elle n'a pas changé. La France reçoit le code courant à la carte 03 si une carte 08 est passée avant, puisque sa version diffère.
  - **Si ça ne suffit pas** : déployer la Web App en parallèle de Foundry (~40 s de gain), à tester à cause des « RequestConflict » du 27/11. Remesurer le matin de J-1.
- [x] **19.** **Fait (30/11)** : `paths` sur `src/**`, `infra/**` et `.github/workflows/**`. Problème d'origine : le pipeline redéployait tout à chaque push, même pour la doc : ajouter un `paths-ignore` sur `coulisses/**` et `**.md` (`.github/workflows/deploy.yml`).

---

- [ ] **26. Le repo est public** : ne jamais recoller une vraie clé dans src/appsettings.json (ancienne étape 6 de setup.md, retirée le 01/12).

## Ouverts par le dry-run du 30/11 et du 01/12

- [ ] **20. Le programme du DevDay dans `src/Prompts.cs`** · **Rempli (01/12)** depuis devday.be/agenda, **pas encore déployé** : ~1 700 tokens par requête, capacités à revoir avant. : « [À COMPLÉTER » s'affiche à l'écran dès que la carte 06 dévoile le prompt système.
- [ ] **21. L'abstract soumis promet la finale on-prem** (carte 09, non jouée) · **Décidé (01/12)** : on joue la carte 10 et on prévient l'organisation.
- [ ] **22. Le deck** : diapo de la finale et du débrief pour la carte 10 (WTF) ; diapo et vote de la carte 07 (« droits minimaux, écriture par le pipeline »).
- [ ] **23. Carte 10 jamais jouée** · **Adrien gère.** : rejouer la chaîne Sentry → issue → `fixable` → PR la veille, chronométrer l'ouverture des artefacts (< 5 min). Vérifier qu'un incident Sentry déjà ouvert ne bloque pas un nouvel essai. **Qui** : Adrien
- [ ] **24. Sentry en `Debug: true`** · **Laissé tel quel : responsabilité d'Adrien.** dans `src/appsettings.json` : logs très bavards en production. **Qui** : Adrien
- [ ] **25. Cartes à rejouer** : la 03 (région dans le code), la 05 (durée après l'optimisation du pipeline), la 07 (jamais jouée) ; les 5 attaques extérieures de la carte 06.

## Déjà suivi ailleurs

- Les décisions ouvertes du `README.md` : le tirage, le baromètre, le chrono à l'écran, la projection du repo, le programme du DevDay dans `src/Prompts.cs`.
- Le deck : conducteur à caler sur le déroulé de 45 minutes.
