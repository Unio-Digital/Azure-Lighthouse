# Unio Digital Azure Lighthouse offer

Delegates a client Azure subscription to Unio Digital with least-privilege access.

| Who (Unio tenant) | Standing access | Just-in-time access (PIM) |
|---|---|---|
| Tier 1 Technicians | Reader | none |
| Tier 2 Technicians | Reader | Monitoring Contributor, MFA, up to 4 hours, approved by Tier 3 |
| Tier 3 Engineers | Reader, remove-delegation | Contributor, MFA, up to 8 hours |
| Finance | Cost Management Reader | none |
| Unio App (optional) | Reader, Cost Management Reader | none |

No individual user is named in the offer. Access changes are made by changing group membership in the Unio tenant, not by redeploying.

## Deploy (client subscription Owner)

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FUnio-Digital%2FAzure-Lighthouse%2Fmaster%2Funio-offer%2Fazuredeploy.json)

Or from Cloud Shell, signed in to the client tenant:

```bash
az account set --subscription <client-subscription-id>
az deployment sub create --location westus3 --name unio-lighthouse \
  --template-uri https://raw.githubusercontent.com/Unio-Digital/Azure-Lighthouse/master/unio-offer/azuredeploy.json
```

The deployment must be run by someone in the **client** tenant with Owner on the subscription. Unio cannot deploy it through an existing delegation.

## What this offer does not cover

- **Invoices.** Lighthouse delegates a subscription, not the client's billing account. Finance sees cost data per resource and service, not the Microsoft invoice.
- **Client Conditional Access.** It does not apply to Unio users. MFA and Conditional Access on these groups are enforced in the Unio tenant.
- **Diagnostic settings that send to Event Hubs or storage.** They need storage or Event Hub keys, so they require Tier 3 Contributor activation.

## Requirements in the Unio tenant

- All four groups are security groups.
- Everyone who activates a just-in-time role has an Entra ID P2 or Entra ID Governance license.

## Updating an existing client

Keep `offerName` as `Unio Digital`. The delegation IDs are `guid(offerName)`, so the redeploy targets the existing Unio delegation instead of creating a second one.

## Editing

`main.bicep` is the source. Rebuild the deployable file after any change:

```bash
bicep build main.bicep --outfile azuredeploy.json
```

The group object IDs are in Unio's tenant. Client admins see them, with the display names, under **Service providers** in their portal. They are not secrets.
