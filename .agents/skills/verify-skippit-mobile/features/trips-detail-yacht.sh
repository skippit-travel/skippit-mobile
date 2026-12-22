# Open a yacht trip in high season, and a trip of another guest.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/components/booking/product-summary.tsx src/app/auth/login.tsx
# covers: /trips/[id]
# expects: signed out, a trip link asks to log in, and logging in opens the trip (trips/[id].tsx: TripScreen) -> Yacht trip
# expects: a yacht trip names the listing a Yacht, and a trip in the high season shows High season with its refund dates and partial refund percentage (booking-screen.tsx: BookingScreen, product-summary.tsx: ProductSummary) -> Yacht trip
# expects: another guest's trip shows We could not find this trip (trips/[id].tsx: TripScreen) -> Not yours

s=verify-trips-detail-yacht
client=$s-client@example.com
other=$s-other@example.com
export LC_ALL=C

cleanup() {
  db.sh "delete from skp_booking where product_fk = (select y.id from skp_yacht y join skp_vessel v on v.id = y.vessel_fk where v.name = '$s' and y.is_current)" > /dev/null || true
  yacht.sh delete "$s" > /dev/null || true
}

yacht=$(yacht.sh create "$s" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
account.sh create "$client" user Verify Client > /dev/null
account.sh create "$other" user Verify Other > /dev/null
book() { api.sh --as "$1" POST /api/bookings "$(jq -nc --argjson p "$yacht" --arg f "$2" --arg t "$3" --arg q "$(yacht.sh quote "$1" "$yacht" "$2" "$3" 4)" '{product: $p, from: $f, to: $t, guests: 4, quote: $q}')" | jq -er .bookingId; }
booking=$(book "$client" 2027-07-10 2027-07-13)
foreign=$(book "$other" 2027-07-14 2027-07-16)
trip=$(api.sh --as "$client" GET "/api/bookings/$booking" | tee "$EVIDENCE/booking.json")
jq -e '.isHighSeason' > /dev/null <<< "$trip"
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$trip")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$trip")" '+%-d %B')
percent=$(jq -er .cancellation.partialRefundPercent <<< "$trip")

step "Yacht trip" "Open the yacht trip in July signed out and log in from it; it names the yacht a Yacht, shows the dates and four guests, then High season with its refund dates and partial refund percentage."
app.sh reset
app.sh open "trips/$booking"
maestro.sh flow yacht-trip <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips\\.'
    timeout: 20000
- takeScreenshot: signed-out
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$s'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Yacht'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sat, 10 Jul 2027, 17:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Tue, 13 Jul 2027, 09:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '4'
    timeout: 20000
- takeScreenshot: yacht-trip
- scrollUntilVisible:
    element:
      text: 'No refund after $partial'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'High season'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Full refund until $full'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$percent% refund until $partial'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '3 days trip'
    direction: DOWN
    timeout: 20000
- takeScreenshot: high-season
EOF
mv "$VERIFY_DIR/signed-out.png" "$EVIDENCE/signed-out.png"
mv "$VERIFY_DIR/yacht-trip.png" "$EVIDENCE/yacht-trip.png"
mv "$VERIFY_DIR/high-season.png" "$EVIDENCE/high-season.png"

step "Not yours" "Open another guest's trip; We could not find this trip shows."
app.sh restart
app.sh open "trips/$foreign"
maestro.sh flow not-yours <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not find this trip\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Booking #$foreign'
    timeout: 20000
- takeScreenshot: not-found
EOF
mv "$VERIFY_DIR/not-found.png" "$EVIDENCE/not-found.png"
