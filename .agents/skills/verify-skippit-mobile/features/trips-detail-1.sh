# Open a skipper trip from Trips: its status, listing, trip details, season and refund dates and price, and the host's approval on refresh.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/booking-badges.tsx src/components/booking/product-summary.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/utils/date.ts
# covers: /trips/[id]
# expects: a trip shows Booking #, the booking and payment status, the skipper as Skipper, check-in, check-out, guests and the request date (booking-screen.tsx: BookingScreen, product-summary.tsx: ProductSummary) -> Skipper trip
# expects: a low-season trip shows Low season with inclusive refund deadlines, the booking's partial refund percentage and the price details (booking-screen.tsx: BookingScreen, cancellation-policy.tsx: CancellationPolicy) -> Skipper trip
# expects: after the host approves, pulling the trip down shows Approved and Payment confirmed, Braintree charged the authorized payment, and Trips shows the same without a pull (booking-screen.tsx: onRefresh, booking-badges.tsx: BookingBadges) -> Host approves
# expects: tapping the listing opens the skipper's profile with the trip's dates, which the trip itself holds, so Not available, and its guests (product-summary.tsx: ProductSummary) -> Open listing

s=verify-trips-detail-1
client=$s-client@example.com
export LC_ALL=C
stub=http://localhost:$BRAINTREE_STUB_PORT
from=$(date -d '+140 days' +%F)
to=$(date -d '+141 days' +%F)

cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}

skipper=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)")
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$(jq .skipperId <<< "$skipper")" --arg f "$from" --arg t "$to" \
  '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" | jq -er .bookingId)
api.sh --as "$client" POST "/api/payments/braintree/checkout?bookingId=$booking&nonce=fake-valid-nonce" > /dev/null
db.sh "update skp_booking set partial_refund_percent = 25 where id = $booking" > /dev/null
trip=$(api.sh --as "$client" GET "/api/bookings/$booking" | tee "$EVIDENCE/booking.json")
name=$(jq -er .product.name <<< "$trip")
euros() { jq -r "$1" <<< "$trip" | awk '{ printf "€%.2f", $1 / 100 }'; }
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$trip")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$trip")" '+%-d %B')
percent=$(jq -er .cancellation.partialRefundPercent <<< "$trip")
long() { date -d "$1" '+%a, %-d %b %Y'; }

step "Skipper trip" "Log in, open Trips and tap the trip; it shows the number, statuses, skipper, dates, guests and request date, then Low season, the refund dates, the 25% refund and the price."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
ui.sh tap 'desc=Trips'
ui.sh tap "desc=$name #$booking"
ui.sh wait "text=Booking #$booking" 'text=Pending approval' 'text=Pending payment' "text=$name" 'text=Skipper' > /dev/null
ui.sh scroll "text=$(long "$(date -u +%F)")" > /dev/null
ui.sh wait 'text=Trip details' "text=$(long "$from")" "text=$(long "$to")" 'text=2' 'text=Requested on' > /dev/null
ui.sh shot "$EVIDENCE/trip.png"
ui.sh scroll "text=$(euros .offer.total)" > /dev/null
ui.sh wait 'text=Low season' "text=Full refund until $full" "text=$percent% refund until $partial" "text=No refund after $partial" > /dev/null
ui.sh wait 'text=Price details' 'text=1 day trip' "text=$(euros .offer.amount)" "text=$(euros .offer.commission)" "text=$(euros .offer.vat)" > /dev/null
ui.sh shot "$EVIDENCE/trip-policy.png"

step "Host approves" "The host approves the request; pulling the trip down shows Approved and Payment confirmed, Braintree settled the payment, and back on Trips the card shows the same without a pull."
settles=$(curl -fsS "$stub/settles" | jq length)
api.sh --as "$(jq -r .ownerEmail <<< "$skipper")" PUT "/api/bookings/$booking/approve" > /dev/null
ui.sh scroll "text=Booking #$booking" 8 up > /dev/null
ui.sh swipe "text=Booking #$booking" down
ui.sh wait 'text=Approved' 'text=Payment confirmed' > /dev/null
ui.sh shot "$EVIDENCE/approved.png"
transaction=$(db.sh "select braintree_id from skp_booking where id = $booking")
curl -fsS "$stub/settles" | jq -e --argjson n "$settles" --arg t "$transaction" 'length == $n + 1 and last == $t' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh gone "text=Booking #$booking" > /dev/null
ui.sh wait "desc=$name #$booking" 'text=Approved' 'text=Payment confirmed' > /dev/null
ui.sh shot "$EVIDENCE/trips-approved.png"
ui.sh tap "desc=$name #$booking"
ui.sh wait "text=Booking #$booking" > /dev/null

step "Open listing" "Tap the skipper on the trip; the skipper's profile opens for the trip's dates (Not available, as the trip holds them) and two guests."
ui.sh tap "desc=$name"
ui.sh wait "text=$name" 'desc=Request to book' 'text=Not available' > /dev/null
ui.sh gone "text=Booking #$booking" > /dev/null
ui.sh fling 3
ui.sh scroll 'desc=2 guests' 6 > /dev/null
