#!/bin/sh

##### variables
env="test"

# load base_name (git-ignored); the resource group name matches <env>.bicepparam
. "./$env.env"
resource_group="$base_name-rg"

##### execute
clear
az group delete --name "$resource_group" --yes # delete the whole resource group and everything in it

