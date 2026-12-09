@description('Name of the storage account; globally unique, 3-24 lowercase letters and digits only')
@minLength(3)
@maxLength(24)
param name string

@description('Azure region for the storage account')
param location string = resourceGroup().location

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: name
  location: location
  kind: 'StorageV2'
  sku: {
    name: 'Standard_LRS'
  }
  properties: {
    accessTier: 'Hot'
    allowBlobPublicAccess: false // documents are served through the API, never by direct blob URL
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
  }
}

output storage_name string = storage.name
output blob_endpoint string = storage.properties.primaryEndpoints.blob
