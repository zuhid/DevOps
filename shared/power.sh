#!/bin/sh
# usage: ./power.sh off   stop the Mailpit container group, so it stops costing money
#        ./power.sh on    start it again
#
# Azure Container Instances bills only while the container group runs, so stopping
# it is enough; every setting is kept. Stopping releases the public IP, so the IP
# may change on start, but the DNS label (and so smtp_host and web_url) stays the same.
# Mailpit keeps its mail in memory, so stopping it deletes every stored message.

##### variables
env="test"

# load base_name (git-ignored); the name matches <env>.bicepparam
. "./$env.env"
resource_group="$base_name-rg"
mailpit="$base_name-mailpit"

##### execute
case "$1" in
  off)
    az container stop --name "$mailpit" --resource-group "$resource_group"
    ;;
  on)
    az container start --name "$mailpit" --resource-group "$resource_group"
    ;;
  *)
    echo "usage: $0 on|off" >&2
    exit 1
    ;;
esac
