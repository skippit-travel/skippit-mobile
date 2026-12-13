#!/usr/bin/env bash
# seed.sh: give the run its baseline reference data, which a fresh backend lacks and the company form, the listing wizard
# and search need: the admin account verify-fixture-admin@example.com and high-season dates in the admin settings,
# without which POST /api/bookings answers 500. The backend's migrations seed Greece (market open) with its regions,
# destinations and marinas, among them Attica > Lavrio > Olympic Marina, which the helpers use, and Alimos Marina, to
# which the Nausys import resolves the stub's marina by name. Idempotent: rows that
# exist are kept. Copied from skippit-web's verify skill. launch.sh runs it on every up; recipes may read these rows but never change or delete them.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
admin=verify-fixture-admin@example.com
"$bin/account.sh" create "$admin" admin Fixture Admin > /dev/null
api() { "$bin/api.sh" --as "$admin" "$@"; }

settings=$(api GET /api/admin/settings)
jq -e '.highSeasonDateFrom and .highSeasonDateTo' > /dev/null <<< "$settings" \
  || api PUT /api/admin/settings "$(jq -c '. + {highSeasonDateFrom: "2027-06-01T00:00:00.000Z", highSeasonDateTo: "2027-09-30T00:00:00.000Z"}' <<< "$settings")" > /dev/null
echo "seed: fixture admin and high season ready"
