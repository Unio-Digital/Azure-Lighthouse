// Unio Digital Azure Lighthouse offer: least-privilege subscription delegation.
//
// Deployed by an Owner of the CLIENT subscription, at subscription scope.
// Keep offerName = 'Unio Digital': the registration definition and assignment
// names are guid(offerName), so redeploying updates an existing Unio
// delegation in place instead of adding a second one.
//
// Access model (all principals are groups or a service principal in Unio's tenant):
//   Standing      Tier 1, 2, 3        Reader
//                 Tier 3              Managed Services Registration assignment Delete Role
//                 Finance             Cost Management Reader
//                 Unio App SP         Reader, Cost Management Reader (optional)
//   Just-in-time  Tier 2              Monitoring Contributor (approved by Tier 3), MFA, max 4h
//   (PIM)         Tier 3              Contributor, MFA, max 8h
//
// Lighthouse rule: eligible authorizations that share a role must share an
// identical justInTimeAccessPolicy, so each tier is eligible for a different role.
// Diagnostic settings that target Event Hubs or storage need listKeys: Tier 3 only.

targetScope = 'subscription'

@description('Offer name shown to the client. Do not change: it seeds the delegation IDs.')
param offerName string = 'Unio Digital'

@description('Offer description shown to the client.')
param offerDescription string = 'Unio Digital managed IT services. Unio technicians get read access and request time-limited write access through PIM. Unio Finance gets read access to cost data. Invoices are not visible through this offer.'

@description('Unio Digital tenant ID (managing tenant).')
param managedByTenantId string = '0631028b-02f0-425c-9072-6868e3463a07'

@description('Object ID of the M365 GDAP Tier 1 group in the Unio tenant.')
param tier1GroupId string = 'ede663ac-df17-4527-a18f-4b445343956f'

@description('Object ID of the M365 GDAP Tier 2 group in the Unio tenant.')
param tier2GroupId string = '88f7efa0-1f13-4ab1-b5bb-3fb25a75071b'

@description('Object ID of the M365 GDAP Tier 3 group in the Unio tenant.')
param tier3GroupId string = 'b5fe58ad-96fc-4c9b-b54c-2c0088475cc2'

@description('Object ID of the Finance group in the Unio tenant.')
param financeGroupId string = 'e49e301d-26c8-4d3e-b344-7aada583b7d5'

@description('Optional. Object ID of the Unio App cost-reader service principal. Leave empty until it exists.')
param unioAppServicePrincipalId string = ''

@description('Longest a Tier 2 Monitoring Contributor activation may last (ISO 8601, PT30M to PT8H).')
param tier2MaxActivation string = 'PT4H'

@description('Longest a Tier 3 Contributor activation may last (ISO 8601, PT30M to PT8H).')
param tier3MaxActivation string = 'PT8H'

// Built-in role definition IDs (verified 2026-12-01 with az role definition list).
// Each eligible principal also holds standing Reader, which PIM elevation requires.
var roles = {
  reader: 'acdd72a7-3385-48ef-bd42-f606fba81ae7'
  contributor: 'b24988ac-6180-42a0-ab88-20f7382dd24c'
  costManagementReader: '72fafb9e-0641-4937-9268-a91bfd8191a3'
  monitoringContributor: '749f88d5-cbae-40b8-bcfc-e573ddc772fa'
  delegationDelete: '91c1777a-f3dc-4fae-b103-61d183457e46'
}

var standingAuthorizations = [
  {
    principalId: tier1GroupId
    principalIdDisplayName: 'Unio Tier 1 Technicians'
    roleDefinitionId: roles.reader
  }
  {
    principalId: tier2GroupId
    principalIdDisplayName: 'Unio Tier 2 Technicians'
    roleDefinitionId: roles.reader
  }
  {
    principalId: tier3GroupId
    principalIdDisplayName: 'Unio Tier 3 Engineers'
    roleDefinitionId: roles.reader
  }
  {
    principalId: tier3GroupId
    principalIdDisplayName: 'Unio Tier 3 Engineers'
    roleDefinitionId: roles.delegationDelete
  }
  {
    principalId: financeGroupId
    principalIdDisplayName: 'Unio Finance'
    roleDefinitionId: roles.costManagementReader
  }
]

var appAuthorizations = empty(unioAppServicePrincipalId) ? [] : [
  {
    principalId: unioAppServicePrincipalId
    principalIdDisplayName: 'Unio App (cost reader)'
    roleDefinitionId: roles.reader
  }
  {
    principalId: unioAppServicePrincipalId
    principalIdDisplayName: 'Unio App (cost reader)'
    roleDefinitionId: roles.costManagementReader
  }
]

var eligibleAuthorizations = [
  {
    principalId: tier2GroupId
    principalIdDisplayName: 'Unio Tier 2 Technicians'
    roleDefinitionId: roles.monitoringContributor
    justInTimeAccessPolicy: {
      multiFactorAuthProvider: 'Azure'
      maximumActivationDuration: tier2MaxActivation
      managedByTenantApprovers: [
        {
          principalId: tier3GroupId
          principalIdDisplayName: 'Unio Tier 3 Engineers'
        }
      ]
    }
  }
  {
    principalId: tier3GroupId
    principalIdDisplayName: 'Unio Tier 3 Engineers'
    roleDefinitionId: roles.contributor
    justInTimeAccessPolicy: {
      multiFactorAuthProvider: 'Azure'
      maximumActivationDuration: tier3MaxActivation
    }
  }
]

resource definition 'Microsoft.ManagedServices/registrationDefinitions@2022-10-01' = {
  name: guid(offerName)
  properties: {
    registrationDefinitionName: offerName
    description: offerDescription
    managedByTenantId: managedByTenantId
    authorizations: concat(standingAuthorizations, appAuthorizations)
    eligibleAuthorizations: eligibleAuthorizations
  }
}

resource assignment 'Microsoft.ManagedServices/registrationAssignments@2022-10-01' = {
  name: guid(offerName)
  properties: {
    registrationDefinitionId: definition.id
  }
}

output offer string = 'Managed by ${offerName}'
output registrationDefinitionName string = definition.name
