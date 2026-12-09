@description('Name of the App Service plan')
param name string

@description('Azure region for the plan')
param location string = resourceGroup().location

@description('Pricing tier: B1 (Basic) or S1 (Standard)')
@allowed(['B1', 'S1'])
param sku_name string = 'B1'

@description('Number of instances')
param capacity int = 1

resource plan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: name
  location: location
  kind: 'linux'
  sku: {
    name: sku_name
    capacity: capacity
  }
  properties: {
    // reserved: true is what makes the plan Linux; kind alone is cosmetic
    reserved: true
  }
}

output id string = plan.id
output name string = plan.name
