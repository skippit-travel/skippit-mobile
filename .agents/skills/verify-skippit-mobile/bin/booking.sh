#!/usr/bin/env bash
# booking.sh create <prefix> [--offset DAYS] [--message TEXT] [--client EMAIL]: give the skipper listing of <prefix> (skipper.sh) a booking
#   request from the account <prefix>-client@example.com (or --client) for one night, DAYS after the listing's first bookable day (default 0),
#   through POST /api/bookings from the listing's first departure point, with a first chat message. Every booking opens its own conversation between the client and the listing's owner.
#   Prints one JSON line: {"bookingId":..,"conversationId":..,"clientEmail":..,"ownerEmail":..,"skipperId":..,"firstName":..,"from":..,"to":..}
# Example: booking.sh create verify-x --offset 3 --message "Hello"
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
usage='usage: booking.sh create <prefix> [--offset DAYS] [--message TEXT] [--client EMAIL]'
command=${1:?$usage}
shift
case $command in
  create)
    prefix=${1:?$usage}
    shift
    offset=0 message="Hello from $prefix" client=$prefix-client@example.com
    while (($#)); do
      case $1 in
        --offset) offset=${2:?--offset needs days} ;;
        --message) message=${2:?--message needs text} ;;
        --client) client=${2:?--client needs an email} ;;
        *) echo "booking.sh: unknown option $1; $usage" >&2; exit 2 ;;
      esac
      shift 2
    done
    admin=verify-fixture-admin@example.com
    settings=$("$bin/api.sh" --as "$admin" GET /api/admin/settings)
    if ! jq -e '.highSeasonDateFrom and .highSeasonDateTo' > /dev/null <<< "$settings"; then
      "$bin/api.sh" --as "$admin" PUT /api/admin/settings "$(jq -c '. + {highSeasonDateFrom: "2027-06-01T00:00:00.000Z", highSeasonDateTo: "2027-09-30T00:00:00.000Z"}' <<< "$settings")" > /dev/null
    fi
    skipper=$("$bin/skipper.sh" create "$prefix")
    "$bin/account.sh" create "$client" user Verify Client > /dev/null
    from=$(date -d "$(jq -r .from <<< "$skipper") + $offset days" +%F)
    to=$(date -d "$from + 1 day" +%F)
    departure=$("$bin/api.sh" GET "/api/product/crew/$(jq .skipperId <<< "$skipper")/departures" | jq -er '.[0].ref')
    body=$(jq -nc --argjson p "$(jq .skipperId <<< "$skipper")" --arg f "$from" --arg t "$to" --arg m "$message" --arg d "$departure" \
      '{product: $p, from: $f, to: $t, guests: 2, departure: $d, message: $m}')
    booking=$("$bin/api.sh" --as "$client" POST /api/bookings "$body" | jq -er .bookingId)
    conversation=$("$bin/db.sh" "select conversation_fk from skp_booking where id = $booking")
    jq -nc --argjson b "$booking" --argjson c "$conversation" --arg ce "$client" --argjson s "$skipper" --arg f "$from" --arg t "$to" \
      '{bookingId: $b, conversationId: $c, clientEmail: $ce, ownerEmail: $s.ownerEmail, skipperId: $s.skipperId, firstName: $s.firstName, from: $f, to: $t}'
    ;;
  *) echo "booking.sh: unknown command $command; $usage" >&2; exit 2 ;;
esac
