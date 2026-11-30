using './main.bicep'

// La région vient du pipeline (variable GitHub LOCATION)
param location = readEnvironmentVariable('AZ_LOCATION', 'swedencentral')

// Modèle
param modelName = 'gpt-4.1-mini'
param modelVersion = '2025-04-14'
param modelCapacity = 100

// Hébergement
param appSku = 'P0v3'
param logRetentionDays = 90

param fallbackModelName = 'gpt-4.1-nano'
param fallbackModelVersion = '2025-04-14'

// Accès équipe
param devOwnerPrincipalId = '75d3aefe-042b-4e7a-b7b4-1dee9f4a4235'
