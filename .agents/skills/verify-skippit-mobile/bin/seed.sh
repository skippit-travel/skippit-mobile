#!/usr/bin/env bash
# seed.sh: give the run its baseline reference data, which a fresh backend lacks and search, the skipper listing and the
# yacht fixtures need: the admin account verify-fixture-admin@example.com, country Greece (GR), region Cyclades and
# location Lavrio (LAV, with its coordinates), created through the admin API (/api/admin/countries, /regions,
# /locations), and high-season dates in the admin settings. Copied from skippit-web's verify skill. Idempotent: rows that
# exist are kept. launch.sh runs it on every up; recipes may read these rows but never change or delete them.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
admin=verify-fixture-admin@example.com
"$bin/account.sh" create "$admin" admin Fixture Admin > /dev/null
api() { "$bin/api.sh" --as "$admin" "$@"; }
names() { jq -nc --arg en "$1" --arg el "$2" '{textEN: $en, textEL: $el}'; }
id_named() { jq -r --arg n "$1" '(if type == "array" then . else .content end) | map(select(.nameTranslations.textEN == $n or .name == $n)) | .[0].id // empty'; }

country=$(api GET /api/admin/countries | id_named Greece)
[[ -n $country ]] || country=$(api POST /api/admin/countries "$(jq -nc --argjson n "$(names Greece Ελλάδα)" '{iso: "GR", code: "GR", status: "ACTIVE", nameTranslations: $n}')" | jq -er .id)
region=$(api GET /api/admin/regions | id_named Cyclades)
[[ -n $region ]] || region=$(api POST /api/admin/regions "$(jq -nc --argjson n "$(names Cyclades Κυκλάδες)" --argjson c "$country" '{code: "CYC", status: "ACTIVE", country: {id: $c}, nameTranslations: $n}')" | jq -er .id)
location=$(api GET /api/admin/locations | id_named Lavrio)
[[ -n $location ]] || location=$(api POST /api/admin/locations "$(jq -nc --argjson n "$(names Lavrio Λαύριο)" --argjson r "$region" '{code: "LAV", status: "ACTIVE", latitude: 37.7139, longitude: 24.0569, region: {id: $r}, nameTranslations: $n}')" | jq -er .id)
settings=$(api GET /api/admin/settings)
jq -e '.highSeasonDateFrom and .highSeasonDateTo' > /dev/null <<< "$settings" \
  || api PUT /api/admin/settings "$(jq -c '. + {highSeasonDateFrom: "2027-06-01T00:00:00.000Z", highSeasonDateTo: "2027-09-30T00:00:00.000Z"}' <<< "$settings")" > /dev/null
echo "seed: country $country, region $region, location $location"
