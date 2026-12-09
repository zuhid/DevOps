using './main.bicep'

// prod environment; base_name comes from prod.env (git-ignored), exported by create.sh
var base_name = readEnvironmentVariable('base_name')

// location is left out: main.bicep defaults it to the --location passed by create.sh
param resource_group_name = '${base_name}-rg'
param app_service_plan_name = '${base_name}-plan'
param app_service_plan_sku = 'B1'
param notification_name = '${base_name}-notification'
param document_name = '${base_name}-document'
// storage account names allow only lowercase letters and digits, so hyphens are stripped
param storage_name = '${toLower(replace(base_name, '-', ''))}storage'
param aspnetcore_environment = 'Production'
