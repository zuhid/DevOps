#!/bin/sh
# usage: ./power.sh off   stop the web apps, scale the plan down to F1 (Free) and move storage to Cool
#        ./power.sh on    move storage back to Hot, scale the plan up to $sku and start the web apps
#
# Stopping a web app alone does not save anything: the App Service plan is billed
# for as long as it exists at a paid tier, whether its apps run or not.
# So "off" moves the plan to the Free tier (F1) instead, keeping every setting.
#
# The storage account cannot be stopped, so "off" moves its default access tier to Cool
# (cheaper to store, dearer to read) and "on" moves it back to Hot. Blobs without their
# own tier follow the account tier; each switch adds a small one-off per-blob charge.

##### variables
env="test"
sku="B1" # tier for "on"; keep it in step with app_service_plan_sku in <env>.bicepparam

# load base_name (git-ignored); the names match <env>.bicepparam
. "./$env.env"
resource_group="$base_name-rg"
plan="$base_name-plan"
notification="$base_name-notification"
document="$base_name-document"
# storage account names allow only lowercase letters and digits, as in <env>.bicepparam
storage="$(printf '%s' "$base_name" | tr -d '-' | tr 'A-Z' 'a-z')storage"

##### execute
case "$1" in
  off)
    az webapp stop --name "$notification" --resource-group "$resource_group"
    az webapp stop --name "$document" --resource-group "$resource_group"
    az appservice plan update --name "$plan" --resource-group "$resource_group" --sku F1 --query "sku.name" --output tsv
    az storage account update --name "$storage" --resource-group "$resource_group" --access-tier Cool --query "accessTier" --output tsv
    ;;
  on)
    az storage account update --name "$storage" --resource-group "$resource_group" --access-tier Hot --query "accessTier" --output tsv
    az appservice plan update --name "$plan" --resource-group "$resource_group" --sku "$sku" --query "sku.name" --output tsv
    az webapp start --name "$notification" --resource-group "$resource_group"
    az webapp start --name "$document" --resource-group "$resource_group"
    ;;
  *)
    echo "usage: $0 on|off" >&2
    exit 1
    ;;
esac
