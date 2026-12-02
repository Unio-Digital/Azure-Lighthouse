# Unio Digital Azure Lighthouse offer

Delegates a client Azure subscription to Unio Digital with least-privilege access.

It uses the same Unio groups and tiers as GDAP (vault: `gdap-pim-operations-runbook`).

| Unio group | Access in the client subscription |
|---|---|
| M365 GDAP Tier 1 | Reader |
| M365 GDAP Tier 2 | Reader, Monitoring Contributor |
| M365 GDAP Tier 2 Scoped - <client> | Reader, Monitoring Contributor, that client only (`scopedTier2GroupIds`) |
| M365 GDAP Tier 3 | Reader, Monitoring Contributor, remove the delegation |
| M365 GDAP Tier 3 Privileged | Contributor, only while a member has activated it in PIM (MFA, ticket, justification, 4 hours) |
| M365 GDAP GA - <client> | none |
| M365 GDAP Finance | Cost Management Reader (cost data for A/P, no other access) |
| Unio App (optional) | Reader, Cost Management Reader |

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
- **Diagnostic settings that send to Event Hubs or storage.** They need storage or Event Hub keys, so they require a Tier 3 Privileged activation.

## Requirements in the Unio tenant

- All groups are security groups. Lighthouse rejects Microsoft 365 groups, which is why the `Finance` M365 group is not used and `M365 GDAP Finance` exists instead.
- Tier 3 Privileged has eligible members only, under the GDAP PIM policy. Everyone eligible has an Entra ID P2 or Entra ID Governance license.

## Updating an existing client

Keep `offerName` as `Unio Digital`. The delegation IDs are `guid(offerName)`, so the redeploy targets the existing Unio delegation instead of creating a second one.

## Editing

`main.bicep` is the source. Rebuild the deployable file after any change:

```bash
bicep build main.bicep --outfile azuredeploy.json
```

The group object IDs are in Unio's tenant. Client admins see them, with the display names, under **Service providers** in their portal. They are not secrets.
