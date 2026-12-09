#!/bin/sh

##### variables
env="test"
location="centralus"

# load base_name (git-ignored) and export it for readEnvironmentVariable() in the .bicepparam file
set -a; . "./$env.env"; set +a

##### execute
clear
# az login

# create the resource group and its resources (subscription-scope deployment); values are in <env>.bicepparam
az deployment sub create \
  --name "$base_name-app" \
  --location "$location" \
  --parameters "./$env.bicepparam" \
  --query "properties.outputs" \
  --output jsonc

# alternative: one row per output (name, value) with jq; replace the last two lines above with these
#   --query "properties.outputs" \
#   --output json |
#   jq -r 'to_entries[] | "\(.key)\t\(.value.value)"' |
#   column -t -s "$(printf '\t')"
