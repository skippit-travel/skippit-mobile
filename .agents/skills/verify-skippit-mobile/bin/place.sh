#!/usr/bin/env bash
# place.sh ref <name>: print the ref (place:<id> or country:<id>) of the open place or country with that exact English
#   name, found through the public place search in setup mode. The backend seeds Greece with its regions, destinations
#   and marinas, such as Attica > Lavrio > Olympic Marina.
# Example: place.sh ref 'Olympic Marina'
#   place:4751
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: place.sh ref <name>'
command=${1:?$usage} name=${2:?$usage}
case $command in
  ref)
    "$VERIFY_SKILL/bin/api.sh" GET "/api/places?q=$(jq -rn --arg q "$name" '$q | @uri')&setup=true" \
      | jq -er --arg n "$name" 'map(select(.name == $n))[0].ref // error("place.sh: no open place named " + $n)'
    ;;
  *) echo "place.sh: unknown command $command; $usage" >&2; exit 2 ;;
esac
