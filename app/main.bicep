// deployed at subscription scope so it can create the resource group;
// resources inside the group are modules with `scope: rg`
targetScope = 'subscription'

@description('Azure region for all resources (defaults to the deployment location passed with --location)')
param location string = deployment().location

@description('Name of the resource group to create')
param resource_group_name string

@description('Name of the App Service plan')
param app_service_plan_name string

@description('App Service plan pricing tier: B1 (Basic) or S1 (Standard)')
@allowed(['B1', 'S1'])
param app_service_plan_sku string = 'B1'

@description('Name of the web app; must be globally unique, it becomes <name>.azurewebsites.net')
param notification_name string

@description('Name of the document web app; must be globally unique, it becomes <name>.azurewebsites.net')
param document_name string

@description('Name of the storage account; globally unique, 3-24 lowercase letters and digits only')
param storage_name string

@description('ASPNETCORE_ENVIRONMENT app setting for the web app (e.g. Test, Production)')
param aspnetcore_environment string = 'Production'

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resource_group_name
  location: location
}

module app_service_plan 'modules/app-service-plan.bicep' = {
  name: 'app-service-plan'
  scope: rg
  params: {
    name: app_service_plan_name
    location: location
    sku_name: app_service_plan_sku
  }
}

module notification 'modules/notification.bicep' = {
  name: 'notification'
  scope: rg
  params: {
    name: notification_name
    location: location
    app_service_plan_id: app_service_plan.outputs.id
    aspnetcore_environment: aspnetcore_environment
  }
}

module document 'modules/document.bicep' = {
  name: 'document'
  scope: rg
  params: {
    name: document_name
    location: location
    app_service_plan_id: app_service_plan.outputs.id
    aspnetcore_environment: aspnetcore_environment
    storage_name: storage.outputs.storage_name // the output (not the param) makes this wait for the storage account
  }
}

module storage 'modules/storage.bicep' = {
  name: 'storage'
  scope: rg
  params: {
    name: storage_name
    location: location
  }
}

output resource_group_name string = rg.name
output app_service_plan_id string = app_service_plan.outputs.id
output notification_url string = notification.outputs.notification_url
output document_url string = document.outputs.document_url
output storage_name string = storage.outputs.storage_name
