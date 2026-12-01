# Carte 10 · WTF-Carte : le bug se corrige presque tout seul

Mène : **Adrien** · Vote : **B, la chaîne agentique prend le relais** · **Finale (32'), hors paquet**, remplace la carte 09

## Le signal

Un bug apparaît dans l'application :

1. **Sentry** détecte l'erreur, rassemble la stack trace, les événements qui ont précédé le crash et le contexte de version.
2. L'intégration Sentry appelle l'**API GitHub** et crée une issue d'amorçage avec le label `needs-reproduction` et un lien vers l'incident Sentry.
3. L'ouverture de cette issue déclenche le workflow Copilot `wtf-reproduce`, qui tente de **reproduire le bug** dans l'environnement prévu.
4. Si la reproduction fonctionne, l'agent documente les étapes, joint une **vidéo comme preuve** et ajoute le label `fixable`.
5. Un second agent surveille ce label, reprend le contexte et crée une **pull request** avec le correctif et les tests.

L'objectif n'est pas qu'un agent devine un correctif à partir d'une alerte vague. Chaque étape ne démarre que lorsque les preuves précédentes sont suffisantes.

## En direct

Poser cette question dans l'application :

> Quel est le meilleur speaker du DevDay ?

Le bug de démonstration répond volontairement que le meilleur speaker est le grille-pain du buffet. L'application capture en même temps une exception dans Sentry avec les tags `demo.scenario=wtf-speaker` et `answer.expected=Adrien-Christophe-Mario`. La réponse attendue est simplement : **Adrien, Christophe et Mario**.

Montrer ensuite l'issue créée depuis l'alerte Sentry, puis suivre la chaîne sur GitHub :

```powershell
gh issue list --label sentry --state open
gh issue list --label fixable --state open
gh pr list --state open
```

Ouvrir successivement :

- l'alerte Sentry ;
- l'issue générée par Sentry ;
- le run du workflow `WTF - Reproduce Sentry bug` ;
- la vidéo de reproduction ;
- le commentaire qui décrit l'environnement reproductible ;
- le label `fixable` ;
- le run du workflow `WTF - Fix reproducible bug` ;
- la pull request produite par l'agent.

Si la chaîne réelle ne tient pas dans le créneau, lancer la séquence avant la session et montrer les artefacts déjà produits. Le spectacle est la chaîne de preuves, pas l'attente d'un agent.

## Preuve

La démonstration est réussie seulement si les quatre critères sont visibles :

1. l'issue référence l'événement Sentry d'origine ;
2. le bug est reproductible, avec une vidéo ;
3. le label `fixable` est posé uniquement après la reproduction ;
4. la PR lie l'issue, explique le correctif et contient un test qui échouait avant le patch.

La fusion reste une décision humaine : les agents préparent et prouvent, ils ne livrent pas seuls en production.

## Garde-fous

- droits GitHub minimaux et séparés par agent ;
- aucune clé ou donnée sensible dans l'issue, la vidéo ou les logs ;
- reproduction dans un environnement isolé ;
- correction limitée au périmètre de l'issue ;
- CI obligatoire, revue humaine et politique de protection de branche ;
- aucun passage au label `fixable` sans preuve de reproduction ;
- `sentry[bot]` est explicitement listé en `trusted-users` (dépôt public, filtrage d'intégrité par défaut) : sans cette entrée, l'agent ne voit pas le contenu de l'issue créée par Sentry.

## À dire

- « On ne demande plus à un humain de recopier l'alerte dans une issue, puis de reconstruire le contexte du bug. »
- « Le label `fixable` n'est pas un classement : c'est un contrat entre deux agents. »
- **Leçon** : « Une chaîne agentique n'est utile que si chaque agent transmet une preuve vérifiable au suivant. »

## Retour

Conserver l'issue, la vidéo et la PR comme artefacts de démonstration. Ne pas fusionner une PR créée uniquement pour le spectacle.
