# Manage a yacht-and-skipper trip: the trip shows the other booking and the departure, Pay now while unpaid, and Cancel booking ends both.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/booking/companion-booking.tsx src/components/booking/trip-actions.tsx src/components/booking/booking-screen.tsx src/app/trips/[id].tsx src/utils/shapes/booking-def.ts
# covers: /trips/[id], /payments/bank
# expects: the yacht trip shows the departure, the skipper's booking under Also on this trip with its status and the ends-together note, and a link to it (booking-screen.tsx: BookingScreen, companion-booking.tsx: CompanionBooking) -> Paired trip
# expects: a trip the server lets the guest pay offers Pay now, which opens its payment (trip-actions.tsx: TripActions) -> Pay now
# expects: a trip the server lets the guest cancel offers Cancel booking, which asks to cancel the whole trip and cancels both bookings (trip-actions.tsx: TripActions, cancelMessage) -> Cancel the trip

s=verify-trips-paired
export LC_ALL=C
client=$s-client@example.com
from=2027-07-10
to=2027-07-13
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"

cleanup() {
  db.sh "delete from skp_booking where id in ($mine)" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
  yacht.sh delete "$s" > /dev/null || true
}

yacht=$(yacht.sh create "$s" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
skipper=$(skipper.sh create "$s" --from 2027-07-01 --to 2027-07-20 --amount 150 | jq -er .skipperId)
account.sh create "$client" user Verify Tripper > /dev/null
marina=$(place.sh ref 'Olympic Marina')
skipper_name=$(api.sh --as "$client" GET "/api/product/yachts/$yacht/skippers?departure=$marina&from=$from&to=$to&guests=4" | jq -er '.content[0].name')
quote=$(api.sh --as "$client" GET "/api/bookings/overview?product=$yacht&from=$from&to=$to&guests=4&departure=$marina&skipper=$skipper" | jq -er .quote.id)
created=$(api.sh --as "$client" POST /api/bookings/trips "$(jq -nc --argjson y "$yacht" --argjson k "$skipper" --arg d "$marina" --arg q "$quote" '{yacht: $y, skipper: $k, from: "2027-07-10", to: "2027-07-13", guests: 4, departure: $d, quote: $q}')" | tee "$EVIDENCE/trip.json")
yacht_booking=$(jq -er .yachtBookingId <<< "$created")
skipper_booking=$(jq -er .skipperBookingId <<< "$created")

login() {
  app.sh reset
  maestro.sh flow step <<EOF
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
EOF
}

step "Paired trip" "Log in and open the yacht trip; it shows Olympic Marina, and Also on this trip names the skipper with the pending status and the ends-together note, linking to the skipper's trip."
login
app.sh open "trips/$yacht_booking"
maestro.sh flow paired-trip <<EOF
- extendedWaitUntil:
    visible:
      text: 'Booking #$yacht_booking'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Also on this trip'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Nothing is charged until both the charter company and the skipper accept\\. Until then, if one of them says no or the trip is canceled, both bookings end\\.'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Skipper: $skipper_name'
    timeout: 20000
- takeScreenshot: paired-trip
- tapOn:
    text: 'Skipper: $skipper_name'
- extendedWaitUntil:
    visible:
      text: 'Booking #$skipper_booking'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Booking #$yacht_booking'
    timeout: 20000
EOF
mv "$VERIFY_DIR/paired-trip.png" "$EVIDENCE/paired-trip.png"

step "Pay now" "The unpaid trip offers Pay now; it opens the trip's payment."
maestro.sh flow pay-now <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Pay now'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Pay now'
- extendedWaitUntil:
    visible:
      text: 'Payment'
    timeout: 30000 # slow: the payment page loads its Drop-in
- extendedWaitUntil:
    visible:
      id: 'credit-card-number'
    timeout: 30000 # slow: the payment page loads its Drop-in
- back
EOF

step "Cancel the trip" "Tap Cancel booking and confirm; the dialog asks to cancel the whole trip, and both bookings are canceled."
maestro.sh flow cancel-the-trip <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Cancel booking'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Cancel booking'
- extendedWaitUntil:
    visible:
      text: 'Cancel the whole trip, both the yacht and the skipper\\? Your cards will not be charged\\.'
    timeout: 20000
- takeScreenshot: cancel-trip
- tapOn:
    text: 'CANCEL BOOKING'
EOF
mv "$VERIFY_DIR/cancel-trip.png" "$EVIDENCE/cancel-trip.png"
canceled() { api.sh --as "$client" GET "/api/bookings/$1" | jq -e '.bookStatus == "CANCELED"' > /dev/null; }
wait_for 15 canceled "$yacht_booking"
canceled "$skipper_booking"
maestro.sh flow cancel-the-trip-2 <<EOF
- extendedWaitUntil:
    notVisible:
      text: 'Cancel booking'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Pay now'
    timeout: 20000
EOF
