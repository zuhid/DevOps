#!/bin/sh

##### variables
env="test"
location="centralus"

# load base_name and passwords (git-ignored) and export them for readEnvironmentVariable() in the .bicepparam file
set -a; . "./$env.env"; set +a
resource_group="$base_name-rg"

##### execute
clear
# az login
# az group delete --name $resource_group --yes >/dev/null 2>&1 || true
# az group create --name $resource_group --location $location --output table

# create mailpit in Azure Container Instances; values are in bicep/<env>.bicepparam
az deployment group create \
  --resource-group "$resource_group" \
  --parameters "./$env.bicepparam" \
  --output table

