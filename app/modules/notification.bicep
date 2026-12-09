@description('Name of the web app; must be globally unique, it becomes <name>.azurewebsites.net')
param name string

@description('Azure region for the web app')
param location string = resourceGroup().location

@description('Resource ID of the Linux App Service plan to run on')
param app_service_plan_id string

@description('Value of the ASPNETCORE_ENVIRONMENT app setting (e.g. Test, Production)')
param aspnetcore_environment string

resource notification 'Microsoft.Web/sites@2023-12-01' = {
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
      ]
    }
  }
}

output notification_name string = notification.name
output notification_url string = 'https://${notification.properties.defaultHostName}'
