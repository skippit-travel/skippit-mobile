# Book an imported Nausys charter yacht: a changed price is shown before booking again, and the approved booking shows the charter company's confirmation.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 360
# touches: src/app/book/[product]/[id].tsx src/components/product/offer-breakdown.tsx src/components/booking/booking-badges.tsx src/components/booking/booking-screen.tsx src/components/trips/trip-card.tsx src/utils/date.ts
# covers: /book/[product]/[id], /payments/bank, /trips, /trips/[id]
# expects: when the server answers 409 and the price changed, the alert says The price changed from the old total to the new one, and the screen shows the new price (book/[product]/[id].tsx: failureMessage, onRequest) -> Price changed
# expects: booking again on the new price stores a pending booking at the new boat price and opens the payment step (book/[product]/[id].tsx: onRequest) -> Book again
# expects: an approved and paid booking shows the confirmation badge on its trip card and on the trip, with the times and the breakdown of the booking (booking-badges.tsx: BookingBadges, trip-card.tsx: TripCard, booking-screen.tsx: BookingScreen) -> Confirmation badge

s=verify-book-charter-1
client=$s-client@example.com
admin=verify-fixture-admin@example.com
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"
export LC_ALL=C

money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }
overview() { api.sh --as "$client" GET "/api/bookings/overview?product=$breeze&from=2027-06-05&to=2027-06-12&guests=4"; }

cleanup() {
  fault.sh stop
  nausys-stub.sh post reset > /dev/null || true
  db.sh "delete from skp_supplier_operation where booking_fk in ($mine); delete from skp_nausys_reservation where booking_id in ($mine); delete from skp_booking where id in ($mine)" > /dev/null || true
}

cleanup
account.sh create "$client" user Verify Charterer > /dev/null
breeze=$(yacht.sh id 'Stub Breeze')
if [[ -z $breeze ]]; then
  account.sh create "$admin" admin > /dev/null
  nausys=$(api.sh --as "$admin" GET /api/admin/yacht-connections | jq -er 'first(.[] | select(.provider == "NAUSYS")) | .id')
  api.sh --as "$admin" POST "/api/admin/yacht-connections/$nausys/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
  breeze=$(yacht.sh id 'Stub Breeze')
fi
test -n "$breeze"
overview > "$EVIDENCE/overview.json"
link="book/yachts/$breeze?from=2027-06-05&to=2027-06-12&guests=4"

step "Price changed" "Nausys asks 1,500 EUR for the week; send the request on the page loaded with the old price. The server answers 409, the alert says The price changed from the old total to the new one, the new total shows, and no booking is stored."
app.sh reset
maestro.sh flow price-changed <<EOF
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
before=$(jq .offer.total "$EVIDENCE/overview.json")
app.sh open "$link"
maestro.sh flow price-changed-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Skippit fees'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '7 days trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$before")'
    timeout: 20000
EOF
nausys-stub.sh post price/1500 > /dev/null
overview > "$EVIDENCE/repriced.json"
after=$(jq .offer.total "$EVIDENCE/repriced.json")
test "$after" -gt "$before"
maestro.sh flow price-changed-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'The price changed from $(money "$before") to $(money "$after")\\. Check the updated details and book again to accept them\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$after")'
    timeout: 20000
- takeScreenshot: price-changed
EOF
mv "$VERIFY_DIR/price-changed.png" "$EVIDENCE/price-changed.png"
test "$(db.sh "select count(*) from skp_booking where id in ($mine)")" = 0

step "Book again" "Tap Request to book again; a pending booking is stored with the 1,500 EUR boat price, the payment step opens, and a good card is authorized for the new total."
maestro.sh flow book-again <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'Payment'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
    timeout: 30000
EOF
booking=$(db.sh "$mine")
test -n "$booking"
api.sh --as "$client" GET "/api/bookings/$booking" | tee "$EVIDENCE/booking.json" | jq -e --argjson y "$breeze" --argjson t "$after" '.product.id == $y and .from == "2027-06-05" and .guests == 4 and .bookStatus == "APPROVAL_PENDING" and .breakdown.boatPrice == 150000 and .offer.total == $t' > /dev/null
card.sh 4111111111111111
maestro.sh flow book-again-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Pay now'
- extendedWaitUntil:
    visible:
      text: 'Request sent'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: '#$booking'
    timeout: 30000
EOF

step "Confirmation badge" "Approve the paid request as the admin; Nausys holds, the card is captured and the booking is confirmed. The Trips tab card and the trip show Confirmed by the charter company, and the trip shows the times and the breakdown."
api.sh --as "$admin" PUT "/api/bookings/$booking/approve" > /dev/null
confirmed() { api.sh --as "$client" GET "/api/bookings/$booking" | jq -e '.bookStatus == "APPROVED" and .paymentStatus == "PAYMENT_CONFIRMED" and .confirmation == "CONFIRMED"' > /dev/null; }
wait_for 20 confirmed
api.sh --as "$client" GET "/api/bookings/$booking" > "$EVIDENCE/confirmed.json"
app.sh restart
maestro.sh flow confirmation-badge <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Trips'
- extendedWaitUntil:
    visible:
      text: 'Stub Breeze #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Confirmed by the charter company'
    timeout: 20000
- tapOn:
    text: 'Stub Breeze #$booking'
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Confirmed by the charter company'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sat, 5 Jun 2027, 17:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sat, 12 Jun 2027, 09:00'
    timeout: 20000
- takeScreenshot: trip-confirmation
- scrollUntilVisible:
    element:
      text: 'Refundable security deposit'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Transit log'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Included: Skipper insurance'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Paid at the marina'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Final cleaning'
    timeout: 20000
EOF
mv "$VERIFY_DIR/trip-confirmation.png" "$EVIDENCE/trip-confirmation.png"
