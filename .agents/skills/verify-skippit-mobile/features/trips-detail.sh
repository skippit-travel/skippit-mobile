# Open a skipper trip: its status, listing, trip details, season and refund dates and price; the host's approval on refresh, and a failed load.
# touches: src/app/trips/[id].tsx src/components/booking/booking-badges.tsx src/components/booking/product-summary.tsx src/components/booking/cancellation-policy.tsx src/utils/date.ts
# covers: /trips/[id]
# expects: a trip shows Booking #, the booking and payment status, the skipper as Skipper, check-in, check-out, guests and the request date (trips/[id].tsx: TripScreen, product-summary.tsx: ProductSummary) -> Skipper trip
# expects: a low-season trip shows Low season with the full, partial and no refund dates, and the price details of the booking (trips/[id].tsx: TripScreen, cancellation-policy.tsx: CancellationPolicy) -> Skipper trip
# expects: after the host approves, pulling the trip down shows Approved and Payment confirmed, and Braintree charged the authorized payment (trips/[id].tsx: onRefresh, booking-badges.tsx: BookingBadges) -> Host approves
# expects: tapping the listing opens the skipper's profile with the trip's dates, which the trip itself holds, so Not available, and its guests (product-summary.tsx: ProductSummary) -> Open listing
# expects: when the trip fails to load, Try again shows it (trips/[id].tsx: TripScreen) -> Load fails

s=verify-trips-detail
client=$s-client@example.com
export LC_ALL=C
stub=http://localhost:$BRAINTREE_STUB_PORT
from=$(date -d '+140 days' +%F)
to=$(date -d '+141 days' +%F)

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}

skipper=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)")
account.sh create "$client" user Verify Client > /dev/null
booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --argjson p "$(jq .skipperId <<< "$skipper")" --arg f "$from" --arg t "$to" \
  '{product: $p, from: $f, to: $t, guests: 2, departure: 1}')" | jq -er .bookingId)
api.sh --as "$client" POST "/api/payments/braintree/checkout?bookingId=$booking&nonce=fake-valid-nonce" > /dev/null
trip=$(api.sh --as "$client" GET "/api/bookings/$booking" | tee "$EVIDENCE/booking.json")
name=$(jq -er .product.name <<< "$trip")
euros() { jq -r "$1" <<< "$trip" | awk '{ printf "€%.2f", $1 / 100 }'; }
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$trip")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$trip")" '+%-d %B')
long() { date -d "$1" '+%a, %-d %b %Y'; }

step "Skipper trip" "Log in and open the trip; it shows the number, statuses, skipper, dates, guests and request date, then Low season, the refund dates and the price."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "trips/$booking"
ui.sh wait "text=Booking #$booking" 'text=Pending approval' 'text=Pending payment' "text=$name" 'text=Skipper' > /dev/null
ui.sh scroll "text=$(long "$(date -u +%F)")" > /dev/null
ui.sh wait 'text=Trip details' "text=$(long "$from")" "text=$(long "$to")" 'text=2' 'text=Requested on' > /dev/null
ui.sh shot "$EVIDENCE/trip.png"
ui.sh scroll "text=$(euros .offer.total)" > /dev/null
ui.sh wait 'text=Low season' "text=Full refund before $full" "text=Partial refund after $full and before $partial" "text=No refund after $partial" > /dev/null
ui.sh wait 'text=Price details' 'text=1 day trip' "text=$(euros .offer.amount)" "text=$(euros .offer.commission)" "text=$(euros .offer.vat)" > /dev/null
ui.sh shot "$EVIDENCE/trip-policy.png"

step "Host approves" "The host approves the request; pulling the trip down shows Approved and Payment confirmed, and Braintree settled the payment."
settles=$(curl -fsS "$stub/settles" | jq length)
api.sh --as "$(jq -r .ownerEmail <<< "$skipper")" PUT "/api/bookings/$booking/approve" > /dev/null
ui.sh scroll "text=Booking #$booking" 8 up > /dev/null
ui.sh swipe "text=Booking #$booking" down
ui.sh wait 'text=Approved' 'text=Payment confirmed' > /dev/null
ui.sh shot "$EVIDENCE/approved.png"
transaction=$(db.sh "select braintree_id from skp_booking where id = $booking")
curl -fsS "$stub/settles" | jq -e --argjson n "$settles" --arg t "$transaction" 'length == $n + 1 and last == $t' > /dev/null

step "Open listing" "Tap the skipper on the trip; the skipper's profile opens for the trip's dates (Not available, as the trip holds them) and two guests."
ui.sh tap "desc=$name"
ui.sh wait "text=$name" 'desc=Request to book' 'text=Not available' > /dev/null
ui.sh gone "text=Booking #$booking" > /dev/null
ui.sh fling 3
ui.sh scroll 'desc=2 guests' 6 > /dev/null

step "Load fails" "Restart the app and open the trip while it fails to load once; the failure shows, and Try again shows the trip."
fault.sh start GET "/api/bookings/$booking" 500
app.sh restart
app.sh open "trips/$booking"
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/load-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait "text=Booking #$booking" 'text=Approved' > /dev/null
