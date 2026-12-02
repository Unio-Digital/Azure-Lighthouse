// Unio Digital Azure Lighthouse offer, aligned to the Unio GDAP access model
// (vault: 40_001-unio-platform/runbooks/gdap-pim-operations-runbook.md).
//
// Deployed by an Owner of the CLIENT subscription, at subscription scope.
// Keep offerName = 'Unio Digital': the registration definition and assignment
// names are guid(offerName), so redeploying replaces the existing Unio
// delegation in place instead of adding a second one.
//
// Same groups, same tiers as GDAP. Just-in-time write access is NOT a Lighthouse
// eligible authorization: it is standing Contributor on the PIM-for-groups group
// "M365 GDAP Tier 3 Privileged", so activation runs through the existing Entra PIM
// policy (.ADM accounts, MFA, ticket, justification, 4 hours, email to Ryan and
// Aaron) and the Unio App JIT request flow (UA-2779). One mechanism, one audit trail.
//
//   GDAP group                       Azure access in the client subscription
//   M365 GDAP Tier 1                 Reader
//   M365 GDAP Tier 2                 Reader, Monitoring Contributor
//   M365 GDAP Tier 2 Scoped <client> Reader, Monitoring Contributor (this client only)
//   M365 GDAP Tier 3                 Reader, Monitoring Contributor, remove delegation
//   M365 GDAP Tier 3 Privileged      Contributor (active only while PIM-activated)
//   M365 GDAP GA <client>            none (client-tenant escape hatch, used to onboard)
//   M365 GDAP Finance                Cost Management Reader (A/P cost allocation)
//   Unio App service principal       Reader, Cost Management Reader (optional)

targetScope = 'subscription'

@description('Offer name shown to the client. Do not change: it seeds the delegation IDs.')
param offerName string = 'Unio Digital'

@description('Offer description shown to the client.')
param offerDescription string = 'Unio Digital managed IT services. Unio technicians have read and monitoring access; write access is just-in-time through Privileged Identity Management with MFA and a ticket. Unio Finance can read cost data.'

@description('Unio Digital tenant ID (managing tenant).')
param managedByTenantId string = '0631028b-02f0-425c-9072-6868e3463a07'

@description('M365 GDAP Tier 1 group object ID.')
param tier1GroupId string = 'ede663ac-df17-4527-a18f-4b445343956f'

@description('M365 GDAP Tier 2 group object ID.')
param tier2GroupId string = '88f7efa0-1f13-4ab1-b5bb-3fb25a75071b'

@description('M365 GDAP Tier 3 group object ID.')
param tier3GroupId string = 'b5fe58ad-96fc-4c9b-b54c-2c0088475cc2'

@description('M365 GDAP Tier 3 Privileged group object ID (PIM for groups, eligible members only).')
param tier3PrivilegedGroupId string = '25695eb2-b99e-400a-8663-e6d0eeefae91'

@description('M365 GDAP Finance group object ID (security group, cost data only). Lighthouse rejects Microsoft 365 groups, so the "Finance" M365 group is not used. Empty removes the Finance grant.')
param financeGroupId string = '4d801e06-4493-402d-9b4c-384249942857'

@description('Optional. This client\'s "M365 GDAP Tier 2 Scoped - <client>" group object IDs, for example Mako Mining. Empty for most clients.')
param scopedTier2GroupIds array = []

@description('Optional. Object ID of the Unio App cost-reader service principal. Leave empty until it exists.')
param unioAppServicePrincipalId string = ''

// Built-in role definition IDs (verified 2026-12-01 with az role definition list).
var roles = {
  reader: 'acdd72a7-3385-48ef-bd42-f606fba81ae7'
  contributor: 'b24988ac-6180-42a0-ab88-20f7382dd24c'
  monitoringContributor: '749f88d5-cbae-40b8-bcfc-e573ddc772fa'
  costManagementReader: '72fafb9e-0641-4937-9268-a91bfd8191a3'
  delegationDelete: '91c1777a-f3dc-4fae-b103-61d183457e46'
}

var tierAuthorizations = [
  { principalId: tier1GroupId, principalIdDisplayName: 'M365 GDAP Tier 1', roleDefinitionId: roles.reader }
  { principalId: tier2GroupId, principalIdDisplayName: 'M365 GDAP Tier 2', roleDefinitionId: roles.reader }
  { principalId: tier2GroupId, principalIdDisplayName: 'M365 GDAP Tier 2', roleDefinitionId: roles.monitoringContributor }
  { principalId: tier3GroupId, principalIdDisplayName: 'M365 GDAP Tier 3', roleDefinitionId: roles.reader }
  { principalId: tier3GroupId, principalIdDisplayName: 'M365 GDAP Tier 3', roleDefinitionId: roles.monitoringContributor }
  { principalId: tier3GroupId, principalIdDisplayName: 'M365 GDAP Tier 3', roleDefinitionId: roles.delegationDelete }
  { principalId: tier3PrivilegedGroupId, principalIdDisplayName: 'M365 GDAP Tier 3 Privileged (PIM)', roleDefinitionId: roles.contributor }
]

var financeAuthorizations = empty(financeGroupId) ? [] : [
  { principalId: financeGroupId, principalIdDisplayName: 'M365 GDAP Finance', roleDefinitionId: roles.costManagementReader }
]

var scopedAuthorizations = flatten(map(scopedTier2GroupIds, g => [
  { principalId: g, principalIdDisplayName: 'M365 GDAP Tier 2 Scoped', roleDefinitionId: roles.reader }
  { principalId: g, principalIdDisplayName: 'M365 GDAP Tier 2 Scoped', roleDefinitionId: roles.monitoringContributor }
]))

var appAuthorizations = empty(unioAppServicePrincipalId) ? [] : [
  { principalId: unioAppServicePrincipalId, principalIdDisplayName: 'Unio App (cost reader)', roleDefinitionId: roles.reader }
  { principalId: unioAppServicePrincipalId, principalIdDisplayName: 'Unio App (cost reader)', roleDefinitionId: roles.costManagementReader }
]

resource definition 'Microsoft.ManagedServices/registrationDefinitions@2022-10-01' = {
  name: guid(offerName)
  properties: {
    registrationDefinitionName: offerName
    description: offerDescription
    managedByTenantId: managedByTenantId
    authorizations: concat(tierAuthorizations, financeAuthorizations, scopedAuthorizations, appAuthorizations)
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
