#!/usr/bin/env bash
# seed.sh: give the run its baseline reference data, which a fresh backend lacks and the company form, the listing wizard
# and search need: the admin account verify-fixture-admin@example.com, the Nausys stub's location 2001 linked to the seeded
# marina Alimos Marina (so the stub's yacht gets a departure point on sync), and high-season dates in the admin settings,
# without which POST /api/bookings answers 500. The backend's migrations seed Greece (market open) with its regions,
# destinations and marinas, among them Attica > Lavrio > Olympic Marina, which the helpers use. Idempotent: rows that
# exist are kept. Copied from skippit-web's verify skill. launch.sh runs it on every up; recipes may read these rows but never change or delete them.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
admin=verify-fixture-admin@example.com
"$bin/account.sh" create "$admin" admin Fixture Admin > /dev/null
api() { "$bin/api.sh" --as "$admin" "$@"; }

alimos=$(api GET /api/admin/places | jq -c 'map(select(.name == "Alimos Marina")) | .[0] // empty')
[[ -n $alimos ]] || { echo "seed: the seeded marina Alimos Marina is missing" >&2; exit 1; }
jq -e '.nausysLocationId == 2001' > /dev/null <<< "$alimos" \
  || api PUT "/api/admin/places/$(jq -r .id <<< "$alimos")" "$(jq -c '{status, kind, parent, nameTranslations, aliases, latitude, longitude, nausysLocationId: 2001}' <<< "$alimos")" > /dev/null
settings=$(api GET /api/admin/settings)
jq -e '.highSeasonDateFrom and .highSeasonDateTo' > /dev/null <<< "$settings" \
  || api PUT /api/admin/settings "$(jq -c '. + {highSeasonDateFrom: "2027-06-01T00:00:00.000Z", highSeasonDateTo: "2027-09-30T00:00:00.000Z"}' <<< "$settings")" > /dev/null
echo "seed: Alimos Marina $(jq -r .ref <<< "$alimos") linked to the Nausys stub location 2001"
