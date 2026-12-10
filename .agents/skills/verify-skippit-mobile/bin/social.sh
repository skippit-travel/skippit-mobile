#!/usr/bin/env bash
# social.sh <google|facebook|apple> [claims JSON] [extra JSON]: the next sign-ins with that provider give the app an ID token
#   minted by the provider's stub in the run's backend stack, its default claims overridden by the claims, plus the extra
#   fields, such as Apple's {"firstName","lastName"}.
# social.sh <provider> raw <credential JSON>: they give the app this credential, such as {"idToken":"not-a-token"} or
#   Facebook's {"fbAccessToken":"..."}.
# social.sh <provider> cancel: the person closes the provider's dialog.
# social.sh <provider> fail: the provider's SDK fails.
# social.sh stop: forget every answer, so every sign-in fails. Recipes call it from cleanup().
# The app asks the fault proxy instead of the SDK (SKIPPIT_STUB_SOCIAL_PATH), which reads the answer this writes.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/common.sh"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: social.sh <google|facebook|apple> [claims JSON [extra JSON] | raw <JSON> | cancel | fail] | stop'
provider=${1:?$usage}
[[ $provider != stop ]] || { rm -f "$RUN"/social-*; exit 0; }
stub_port=${provider^^}_STUB_PORT
[[ -n ${!stub_port:-} ]] || { echo "$usage" >&2; exit 2; }

answer() {
  printf '%s\n%s\n' "$1" "${2:-}" > "$RUN/.social-$provider"
  mv "$RUN/.social-$provider" "$RUN/social-$provider"
}

case ${2:-} in
  cancel) answer 204 ;;
  fail) answer 500 ;;
  raw) answer 200 "$(jq -ec . <<< "${3:?$usage}")" ;;
  *)
    empty='{}'
    minted=$(curl -fsS --max-time 10 -X POST "http://127.0.0.1:${!stub_port}/stub/id-token" -d "${2:-$empty}")
    answer 200 "$(jq -ec --argjson extra "${3:-$empty}" '. + $extra' <<< "$minted")"
    ;;
esac
