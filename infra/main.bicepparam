using './main.bicep'

// Les cartes se jouent ICI : chaque parade est déjà écrite, commentée.
//   Carte qui ajoute : décommenter son bloc.
//   Carte qui change une valeur : commenter la ligne « build », décommenter la ligne de la carte.
// Puis : git commit -am "carte 0X" && git push && gh run watch
// Les valeurs qui ne bougent jamais (modèle, capacités, rôle de démo) sont les défauts de main.bicep.

// ---------------------------------------------------------------- carte 01 · la clé API a fuité
// param useManagedIdentity = true
// param disableLocalAuth = true

// ---------------------------------------------------------------- carte 02 · le RSSI refuse l'accès public
// param enablePrivate = true

// ---------------------------------------------------------------- carte 03 · la région est down
var region = 'swedencentral'               // build
// var region = 'francecentral'            // carte 03
param location = readEnvironmentVariable('AZ_LOCATION', region)

// ---------------------------------------------------------------- carte 04 · quota du modèle épuisé
// param fallbackModelName = 'gpt-4.1-nano'
// param fallbackModelVersion = '2025-04-14'

// ---------------------------------------------------------------- carte 05 · le budget est divisé par deux
param appSku = 'P0v3'                      // build
param logRetentionDays = 90                // build
// param appSku = 'B1'                     // carte 05
// param logRetentionDays = 30             // carte 05
// param budgetAmount = 50                 // carte 05
// param budgetEmails = [ 'christophe@sparkx.tech' ]   // carte 05

// ---------------------------------------------------------------- carte 06 · injection de prompt
// param enablePromptShields = true

// ---------------------------------------------------------------- carte 07 · audit des accès
param devOwnerPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'          // build : le piège, Adrien Owner
// param devOwnerPrincipalId = ''                                           // carte 07
// param devReaderPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'      // carte 07

// Carte 08 : dans src/DevDayChaos.csproj (version de Newtonsoft.Json et verrou NuGet Audit).
