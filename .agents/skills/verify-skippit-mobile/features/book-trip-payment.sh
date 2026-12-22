# Pay a yacht-and-skipper trip with one card for both, and Request sent with both bookings and the trip's total.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/payments/bank.tsx src/app/book/success.tsx
# covers: /payments/bank, /book/success
# deadline: 600
# expects: the payment of a trip shows the trip's total and says that it covers both and is held until both accept (bank.tsx: PaymentForm; money.ts: paysForTrip) -> Card declined
# expects: a declined card says so and leaves both bookings unpaid (bank.tsx: PaymentForm, onMessage) -> Card declined
# expects: a good card then pays both with one payment, and Request sent shows both bookings, the paired reply text and the trip's total (bank.tsx: PaymentForm; success.tsx: BookSuccessScreen) -> Pay the trip
# expects: a payment that can no longer be made offers View your trip, which opens the trip (bank.tsx: PaymentForm) -> Pay a canceled trip

s=verify-book-trip-payment
export LC_ALL=C
money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }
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
total=$(money "$(db.sh "select sum(total) from skp_booking where id in ($yacht_booking, $skipper_booking)")")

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

step "Card declined" "Log in and open the trip's payment: it shows the trip's total and says that one payment covers both. Pay with the card Braintree declines; the decline shows, the payment stays open and both bookings stay unpaid."
login
app.sh open "payments/bank?bookingId=$yacht_booking"
maestro.sh flow card-declined <<EOF
- extendedWaitUntil:
    visible:
      text: 'One payment covers the yacht and the skipper\\. We hold it on your card now and charge it only when both accept\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$total'
    timeout: 20000
- takeScreenshot: payment-trip
EOF
mv "$VERIFY_DIR/payment-trip.png" "$EVIDENCE/payment-trip.png"
card.sh 4000111111111115
maestro.sh flow card-declined-2 <<EOF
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
      text: 'The payment didn’t go through\\. Check your card details and try again\\.'
    timeout: 30000
- takeScreenshot: trip-declined
EOF
mv "$VERIFY_DIR/trip-declined.png" "$EVIDENCE/trip-declined.png"
test "$(db.sh "select count(braintree_id) from skp_booking where id in ($yacht_booking, $skipper_booking)")" = 0
api.sh --as "$client" GET "/api/bookings/$skipper_booking" | jq -e '.bookStatus == "APPROVAL_PENDING" and (.actions | index("PAY"))' > /dev/null
maestro.sh flow card-declined-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Pay now'
      enabled: true
    timeout: 10000
EOF

step "Pay the trip" "Pay with a good card; Request sent shows both bookings and the trip's total and says the charter company and the skipper both reply. One payment is stored for both, and nothing is left to pay."
card.sh 4111111111111111
maestro.sh flow pay-the-trip <<EOF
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
      text: '#$yacht_booking, #$skipper_booking'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'The charter company and the skipper will reply within 24 hours\\. We’ll email you as soon as both have accepted\\.'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: '$total'
    timeout: 20000
- takeScreenshot: trip-sent
EOF
mv "$VERIFY_DIR/trip-sent.png" "$EVIDENCE/trip-sent.png"
test "$(db.sh "select count(distinct braintree_id) || ' ' || count(braintree_id) from skp_booking where id in ($yacht_booking, $skipper_booking)")" = "1 2"
for id in "$yacht_booking" "$skipper_booking"; do
  api.sh --as "$client" GET "/api/bookings/$id" | tee "$EVIDENCE/booking-$id.json" | jq -e '.bookStatus == "APPROVAL_PENDING" and (.actions | index("PAY") | not)' > /dev/null
done

step "Pay a canceled trip" "The trip is canceled elsewhere and its payment is opened again; paying says the booking can no longer be paid, and View your trip opens it."
api.sh --as "$client" PUT "/api/bookings/$yacht_booking/cancel" > /dev/null
app.sh open "payments/bank?bookingId=$skipper_booking"
card.sh 4111111111111111
maestro.sh flow pay-canceled <<EOF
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
      text: 'This booking already has a payment or can no longer be paid\\. Check it in your trips\\.'
    timeout: 30000
- tapOn:
    text: 'View your trip'
- extendedWaitUntil:
    visible:
      text: 'Booking #$skipper_booking'
    timeout: 20000
- takeScreenshot: not-payable-trip
EOF
mv "$VERIFY_DIR/not-payable-trip.png" "$EVIDENCE/not-payable-trip.png"
