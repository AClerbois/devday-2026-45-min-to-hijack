// DevDay 2026 · « 60 minutes chrono » · infra de démo
// Une Web App (App Service Linux, .NET) + une ressource Azure AI Foundry (projet + modèles).
// Chaque carte chaos se joue dans main.bicepparam, où sa parade est déjà écrite et commentée :
// on décommente son bloc (ou on commente la ligne « build » et décommente celle de la carte), puis push.
// Les défauts ci-dessous portent ce qui ne bouge jamais (modèle, capacités, rôle de démo).

targetScope = 'resourceGroup'

// ---------------------------------------------------------------- général
@description('Région. Carte 03 : « var region » dans main.bicepparam (le pipeline la lit, et peut la forcer via AZ_LOCATION).')
param location string = resourceGroup().location

@description('Préfixe des noms de ressources.')
param baseName string = 'devday'

// ---------------------------------------------------------------- carte 01 · clé API fuitée
@description('Carte 01, 1er push : true = l\'app appelle Foundry avec son identité managée au lieu de la clé (app setting Ai__Auth).')
param useManagedIdentity bool = false

@description('Carte 01, 2e push : true = authentification par clé désactivée, seule l\'identité managée passe.')
param disableLocalAuth bool = false

// ---------------------------------------------------------------- carte 02 · le RSSI refuse l'accès public
@description('Carte 02 : true = Foundry en accès privé (private endpoint + DNS privé), Web App intégrée au VNet.')
param enablePrivate bool = false

// ---------------------------------------------------------------- modèles · cartes 04 et 05
@description('Modèle principal. Carte 05 : on passe à un modèle plus petit.')
param modelName string = 'gpt-4.1-mini'
param modelVersion string = '2025-04-14'

@description('Carte 04 : quota volontairement serré au build (en milliers de tokens par minute). Assez pour l\'usage normal de la salle, pas pour scripts/charge.ps1. À confirmer au dry-run.')
param modelCapacity int = 200   // ~95 questions/min avec le programme complet dans le prompt (~2 100 tokens par question)

@description('Carte 04 : modèle de repli. Un AUTRE modèle, car le quota est compté par modèle. Vide = pas de repli.')
param fallbackModelName string = ''
param fallbackModelVersion string = ''
@description('Carte 04 : capacité du repli, assez large pour absorber charge.ps1 (5/s) en plus de la salle. ~475 questions/min avec le programme complet.')
param fallbackModelCapacity int = 1000

@description('DataZoneStandard : les données restent dans la zone UE.')
param deploymentSku string = 'DataZoneStandard'

// ---------------------------------------------------------------- carte 05 · budget divisé par deux
@description('Carte 05 : P0v3 au build, B1 après la carte.')
param appSku string = 'P0v3'

@description('Carte 05 : rétention des logs en jours.')
@minValue(30)
param logRetentionDays int = 90

@description('Carte 05 : montant du budget mensuel en euros. 0 = pas de budget.')
param budgetAmount int = 0
param budgetStartDate string = '2026-12-01'
param budgetEmails array = []

// ---------------------------------------------------------------- carte 06 · injection de prompt
@description('Carte 06 : true = politique de filtrage stricte (Prompt Shields, attaques indirectes, seuils bas).')
param enablePromptShields bool = false

// ---------------------------------------------------------------- carte 07 · audit des accès
@description('Carte 07, PIÈGE du build : object id d\'un humain qui reçoit Owner sur le groupe de ressources. Vide = rien.')
param devOwnerPrincipalId string = ''
@description('Carte 07, la parade (sans PIM : tenant Entra ID Free) : object id qui reçoit Reader sur le groupe de ressources. Lecture pour les humains, écriture par le pipeline. Vide = rien.')
param devReaderPrincipalId string = ''

// ---------------------------------------------------------------- carte 02 · la preuve
@description('Carte 02 : object id d\'un présentateur autorisé à interroger le modèle depuis son portable (jeton Entra). Foundry vérifie l\'identité avant le réseau : sans ce rôle, on ne voit jamais le 403 « public access is disabled ». Vide = rien.')
param demoUserPrincipalId string = 'd384d044-1103-44af-a665-4fb28fc2a03a'   // Christophe

// ---------------------------------------------------------------- carte 08 · CVE zero-day
@description('Carte 08 : interrupteurs de fonctionnalités, injectés en app settings Features__<nom>.')
param featureFlags object = {
  Export: true
}

// ---------------------------------------------------------------- code de l'app : tout est livré au build, la carte l'active
// Les parades « code » des cartes 04 et 06 sont déjà dans l'app, éteintes. Elles s'allument avec le
// paramètre infra de leur carte : une seule ligne à changer, aucun merge en direct.
// featureFlags passe en dernier : il peut forcer un interrupteur à la main.
var appFeatures = union({
  RateLimit: !empty(fallbackModelName)    // carte 04 : limite par spectateur, en même temps que le modèle de repli
  PromptGuard: enablePromptShields        // carte 06 : prompt cadré et filtre de sortie, en même temps que Prompt Shields
}, featureFlags)

// Carte 01 : clés interdites sans identité managée = app en panne. disableLocalAuth force donc l'identité.
var aiAuth = useManagedIdentity || disableLocalAuth ? 'identity' : 'key'

// ---------------------------------------------------------------- noms
var suffix = take(uniqueString(resourceGroup().id), 6)
var foundryName = toLower('fdy-${baseName}-${suffix}')
// Nom lisible et prévisible (pas de suffixe aléatoire) : l'URL de chaque région est connue d'avance,
// et la région affichée dans l'adresse sert de preuve à la carte 03. Le lien court du QR code pointe dessus.
var appName = toLower('app-${baseName}-chaos-${location}')

// ---------------------------------------------------------------- modules
module monitoring 'modules/monitoring.bicep' = {
  name: 'monitoring'
  params: {
    location: location
    name: '${baseName}-${suffix}'
    retentionDays: logRetentionDays
  }
}

module network 'modules/network.bicep' = if (enablePrivate) {
  name: 'network'
  params: {
    location: location
    name: '${baseName}-${suffix}'
  }
}

module foundry 'modules/foundry.bicep' = {
  name: 'foundry'
  params: {
    location: location
    name: foundryName
    publicAccess: !enablePrivate
    disableLocalAuth: disableLocalAuth
    deploymentSku: deploymentSku
    modelName: modelName
    modelVersion: modelVersion
    modelCapacity: modelCapacity
    fallbackModelName: fallbackModelName
    fallbackModelVersion: fallbackModelVersion
    fallbackModelCapacity: fallbackModelCapacity
    enablePromptShields: enablePromptShields
    logAnalyticsId: monitoring.outputs.workspaceId
  }
}

module privateEndpoint 'modules/private-endpoint.bicep' = if (enablePrivate) {
  name: 'private-endpoint'
  params: {
    location: location
    name: 'pe-${foundryName}'
    subnetId: network!.outputs.peSubnetId
    targetId: foundry.outputs.id
    dnsZoneIds: network!.outputs.dnsZoneIds
  }
}

module webapp 'modules/webapp.bicep' = {
  name: 'webapp'
  params: {
    location: location
    name: appName
    sku: appSku
    appSubnetId: enablePrivate ? network!.outputs.appSubnetId : ''
    foundryName: foundry.outputs.name
    aiEndpoint: foundry.outputs.openAiEndpoint
    modelName: modelName
    fallbackModelName: fallbackModelName
    aiAuth: aiAuth
    appInsightsConnectionString: monitoring.outputs.appInsightsConnectionString
    featureFlags: appFeatures
    logRetentionDays: logRetentionDays
    budgetAmount: budgetAmount
    teamAccess: !empty(devOwnerPrincipalId) ? 'owner' : !empty(devReaderPrincipalId) ? 'reader' : 'none'
  }
}

// ---------------------------------------------------------------- carte 07 · le piège
var ownerRoleId = '8e3af657-a8ff-443c-a75c-2fe8c4bcb635'

resource devOwner 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(devOwnerPrincipalId)) {
  name: guid(resourceGroup().id, devOwnerPrincipalId, ownerRoleId)
  properties: {
    principalId: devOwnerPrincipalId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', ownerRoleId)
  }
}

// Carte 07, la parade : lecture seule pour l'humain, les changements passent par le pipeline (PR, OIDC)
var readerRoleId = 'acdd72a7-3385-48ef-bd42-f606fba81ae7'

resource devReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(devReaderPrincipalId)) {
  name: guid(resourceGroup().id, devReaderPrincipalId, readerRoleId)
  properties: {
    principalId: devReaderPrincipalId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', readerRoleId)
  }
}

// ---------------------------------------------------------------- carte 02 · la preuve depuis le portable
var openAiUserRoleId = '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd'   // Cognitive Services OpenAI User

resource foundryAccount 'Microsoft.CognitiveServices/accounts@2025-06-01' existing = {
  name: foundryName
}

resource demoUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (!empty(demoUserPrincipalId)) {
  name: guid(foundryName, demoUserPrincipalId, openAiUserRoleId)
  scope: foundryAccount
  dependsOn: [
    foundry
  ]
  properties: {
    principalId: demoUserPrincipalId
    principalType: 'User'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', openAiUserRoleId)
  }
}

// ---------------------------------------------------------------- carte 05 · budget
resource budget 'Microsoft.Consumption/budgets@2023-11-01' = if (budgetAmount > 0) {
  name: 'budget-${baseName}-${suffix}'
  properties: {
    category: 'Cost'
    amount: budgetAmount
    timeGrain: 'Monthly'
    timePeriod: {
      startDate: budgetStartDate
    }
    notifications: {
      reel80: {
        enabled: true
        operator: 'GreaterThan'
        threshold: 80
        thresholdType: 'Actual'
        contactEmails: budgetEmails
      }
      prevu100: {
        enabled: true
        operator: 'GreaterThan'
        threshold: 100
        thresholdType: 'Forecasted'
        contactEmails: budgetEmails
      }
    }
  }
}

// ---------------------------------------------------------------- sorties
output appName string = webapp.outputs.name
output appUrl string = webapp.outputs.url
output foundryName string = foundry.outputs.name
output aiEndpoint string = foundry.outputs.openAiEndpoint
