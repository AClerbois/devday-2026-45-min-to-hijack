using './main.bicep'

// Région de l'app. Carte 03 : la changer ici, commit, push.
var region = 'swedencentral'
// Le pipeline peut la forcer pour un run (J-1 : gh workflow run deploy -f location=francecentral)
param location = readEnvironmentVariable('AZ_LOCATION', region)

// Modèle
param modelName = 'gpt-4.1-mini'
param modelVersion = '2025-04-14'
param modelCapacity = 100

// Hébergement
param appSku = 'P0v3'
param logRetentionDays = 90

// Hébergement carte 05
//param appSku = 'B1'
//param logRetentionDays = 30
//param budgetAmount = 50
//param budgetEmails = [ 'christophe@sparkx.tech' ]


// Accès équipe
param devOwnerPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'
// Carte 02 : Christophe interroge le modèle depuis son portable (avant : il répond ; après : 403)
param demoUserPrincipalId = 'd384d044-1103-44af-a665-4fb28fc2a03a'

// carte 04
param fallbackModelName = 'gpt-4.1-nano'
param fallbackModelVersion = '2025-04-14'

// carte 06
param enablePromptShields = true
