#!/usr/bin/env bash
# db.sh "<sql>": run SQL in the run's backend PostgreSQL (database skippit) and print rows as tab-separated values.
# Read-only checks of what a step stored, and the fixtures PROJECT.md names.
# Example: db.sh "select status from skp_user where email = 'verify-x-1@example.com'"
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/common.sh"
project=$(recorded backend-project)
container=$(running "$project" postgres)
[[ -n $container ]] || { echo "db.sh: no running postgres in backend stack ${project:-?} of run $VERIFY_RUN_ID" >&2; exit 1; }
docker exec -i "$container" psql -U skippit -d skippit -v ON_ERROR_STOP=1 -AtF $'\t' -c "$1"
