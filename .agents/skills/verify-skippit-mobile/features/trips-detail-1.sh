# Open a skipper trip from Trips: its status, listing, trip details, season and refund dates and price, and the host's approval on refresh.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/booking-badges.tsx src/components/booking/product-summary.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/utils/date.ts
# covers: /trips/[id]
# expects: tapping a trip card on Trips opens that trip (trip-card.tsx: openTrip) -> Skipper trip
# expects: a trip shows Booking #, the booking and payment status, the skipper as Skipper, check-in, check-out, guests and the request date (booking-screen.tsx: BookingScreen, product-summary.tsx: ProductSummary) -> Skipper trip
# expects: a low-season trip shows Low season with inclusive refund deadlines, the booking's partial refund percentage and the price details (booking-screen.tsx: BookingScreen, cancellation-policy.tsx: CancellationPolicy) -> Skipper trip
# expects: after the host approves, pulling the trip down shows Approved and Payment confirmed, Braintree charged the authorized payment, and Trips shows the same without a pull (booking-screen.tsx: onRefresh, booking-badges.tsx: BookingBadges) -> Host approves
# expects: tapping the listing opens the skipper's profile with the trip's dates, which the trip itself holds, so Not available, and its guests (product-summary.tsx: ProductSummary) -> Open listing
# deadline: 190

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
maestro.sh flow skipper-trip <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$client'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Password'
- eraseText: 50
- inputText: '$PASSWORD'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
- tapOn:
    text: 'Trips'
- tapOn:
    text: '$name #$booking'
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending payment'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Skipper'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$(long "$(date -u +%F)")'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trip details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(long "$from")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(long "$to")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Requested on'
    timeout: 20000
- takeScreenshot: trip
- scrollUntilVisible:
    element:
      text: '$(euros .offer.total)'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Low season'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Full refund until $full'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$percent% refund until $partial'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'No refund after $partial'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Price details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 day trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.amount)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.commission)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.vat)'
    timeout: 20000
- takeScreenshot: trip-policy
EOF
mv "$VERIFY_DIR/trip.png" "$EVIDENCE/trip.png"
mv "$VERIFY_DIR/trip-policy.png" "$EVIDENCE/trip-policy.png"

step "Host approves" "The host approves the request; pulling the trip down shows Approved and Payment confirmed, Braintree settled the payment, and back on Trips the card shows the same without a pull."
settles=$(curl -fsS "$stub/settles" | jq length)
api.sh --as "$(jq -r .ownerEmail <<< "$skipper")" PUT "/api/bookings/$booking/approve" > /dev/null
maestro.sh flow host-approves <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Booking #$booking'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- swipe:
    from:
      text: 'Booking #$booking'
    direction: DOWN
    duration: 400
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Payment confirmed'
    timeout: 20000
- takeScreenshot: approved
EOF
mv "$VERIFY_DIR/approved.png" "$EVIDENCE/approved.png"
transaction=$(db.sh "select braintree_id from skp_booking where id = $booking")
curl -fsS "$stub/settles" | jq -e --argjson n "$settles" --arg t "$transaction" 'length == $n + 1 and last == $t' > /dev/null
maestro.sh flow host-approves-2 <<EOF
- back
- extendedWaitUntil:
    notVisible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Payment confirmed'
    timeout: 20000
- takeScreenshot: trips-approved
- tapOn:
    text: '$name #$booking'
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
EOF
mv "$VERIFY_DIR/trips-approved.png" "$EVIDENCE/trips-approved.png"

step "Open listing" "Tap the skipper on the trip; the skipper's profile opens for the trip's dates (Not available, as the trip holds them) and two guests."
maestro.sh flow open-listing <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$name'
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Not available'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Booking #$booking'
    timeout: 20000
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- scrollUntilVisible:
    element:
      text: '2 guests'
    direction: DOWN
    timeout: 20000
EOF
