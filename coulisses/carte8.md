# Carte 08 · Une CVE zero-day vient de tomber

Mène : **Mario**, Adrien au clavier · Vote : **ni A ni B, on mesure et on mitige** · Parade ≤ 5 min · **Un seul push**

Avant tout : `$URL` → la région en cours (bloc de variables de `run.md` rechargé).

⚠ Il faut `dotnet` sur la machine.

## 1. Sommes-nous touchés ? (30 s)

```powershell
dotnet list src package --vulnerable --include-transitive     # → Newtonsoft.Json 12.0.3, High
Select-String -Path src/*.cs -Pattern "Newtonsoft"            # → Export.cs
```

## 2. Mitigation, sans déploiement

```powershell
az webapp config appsettings set -g $RG -n $APP --settings Features__Export=false -o none
```
→ En quelques secondes (l'app redémarre) : bandeau **Export : désactivé**, le bouton Export renvoie un message, le reste répond.

## 3. Le correctif (Mario : « Il vient de sortir »)

```powershell
dotnet add src package Newtonsoft.Json --version 13.0.3
```
`src/DevDayChaos.csproj`, sous `<NuGetAuditMode>all</NuGetAuditMode>` :
```xml
<WarningsAsErrors>$(WarningsAsErrors);NU1901;NU1902;NU1903;NU1904</WarningsAsErrors>
```
```powershell
git commit -am "carte 08 : correctif + build bloqué si vulnérable" && git push && gh run watch
```
→ Le Bicep repose `Features__Export=true` : l'export revient avec le package corrigé.

## Preuve

```powershell
dotnet list src package --vulnerable     # → aucun package vulnérable
```
→ Bandeau : plus de « Export : désactivé ». L'export marche.

## À dire

- **Leçon** : « Le jour d'une CVE, la seule question est : suis-je touché ? Sans inventaire de vos dépendances, personne ne sait répondre. »

## Retour à `etat-build`

```powershell
git checkout etat-build -- src/DevDayChaos.csproj
git commit -am "retour etat-build" && git push && gh run watch
```
→ `Newtonsoft.Json 12.0.3` revenu, verrou retiré.
