# Unio Digital Azure Lighthouse

The Azure Lighthouse offer that delegates a client Azure subscription to Unio Digital.

Everything is in [`unio-offer/`](unio-offer/): the template source (`main.bicep`), the deployable file (`azuredeploy.json`), the access each Unio group gets, and deploy instructions.

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FUnio-Digital%2FAzure-Lighthouse%2Fmaster%2Funio-offer%2Fazuredeploy.json)

Run it as an Owner of the client subscription, signed in to the client tenant. Redeploying over an existing Unio delegation replaces it in place.

This repository started as a fork of [Azure/Azure-Lighthouse-samples](https://github.com/Azure/Azure-Lighthouse-samples). The Microsoft samples and the earlier Unio template were removed in favor of the offer above.
