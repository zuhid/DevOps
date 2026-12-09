#!/bin/sh
# usage: ./power.sh off   stop the shared Mailpit and the app (see shared/power.sh and app/power.sh)
#        ./power.sh on    start them again
#
# Each folder's power.sh uses paths relative to its folder and the env set at its top,
# so they are run from inside their own folders, in subshells.

case "$1" in
  on|off) ;;
  *)
    echo "usage: $0 on|off" >&2
    exit 1
    ;;
esac

# work from the folder this script is in, wherever it is called from
cd "$(dirname "$0")" || exit 1

(cd shared && ./power.sh "$1")
(cd app && ./power.sh "$1")
