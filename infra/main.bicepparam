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

// Accès équipe
param devOwnerPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'

// carte 01
param useManagedIdentity = true
param disableLocalAuth = true

// carte 02
param enablePrivate = true

