@description('Name of the web app; must be globally unique, it becomes <name>.azurewebsites.net')
param name string

@description('Azure region for the web app')
param location string = resourceGroup().location

@description('Resource ID of the Linux App Service plan to run on')
param app_service_plan_id string

@description('Value of the ASPNETCORE_ENVIRONMENT app setting (e.g. Test, Production)')
param aspnetcore_environment string

@description('Name of the existing storage account (in the same resource group) the API reads and writes')
param storage_name string

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' existing = {
  name: storage_name
}

// built here from listKeys() so the key never passes through a module output
var storage_connection_string = 'DefaultEndpointsProtocol=https;AccountName=${storage.name};AccountKey=${storage.listKeys().keys[0].value};EndpointSuffix=${environment().suffixes.storage}'

resource document 'Microsoft.Web/sites@2023-12-01' = {
  name: name
  location: location
  kind: 'app,linux'
  properties: {
    serverFarmId: app_service_plan_id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'DOTNETCORE|10.0' // list the options with "az webapp list-runtimes --os linux"
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      appSettings: [
        {
          name: 'ASPNETCORE_ENVIRONMENT'
          value: aspnetcore_environment
        }
        {
          // '__' stands in for ':' (not allowed in Linux env var names), so this is Storage:ConnectionString
          name: 'Storage__ConnectionString'
          value: storage_connection_string
        }
      ]
    }
  }
}

output document_name string = document.name
output document_url string = 'https://${document.properties.defaultHostName}'
