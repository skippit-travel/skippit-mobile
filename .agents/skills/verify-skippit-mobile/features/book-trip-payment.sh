# Pay a yacht-and-skipper trip: the yacht's payment first, then the skipper's, and Request sent with both bookings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/payments/bank.tsx src/app/book/success.tsx
# covers: /payments/bank, /book/success
# deadline: 600
# expects: paying the yacht of a trip opens the skipper's payment, each titled with its place in the two (bank.tsx: PaymentForm, PaymentScreen) -> Pay the yacht
# expects: a declined card for the skipper after the yacht was paid says so, keeps the yacht's payment and leaves the skipper's booking unpaid, and a good card then completes the trip (bank.tsx: PaymentForm, onMessage) -> Skipper card declined
# expects: paying the skipper shows Request sent with both bookings, the paired reply text and no single amount, and both payments are authorized (bank.tsx: PaymentForm, success.tsx: BookSuccessScreen) -> Pay the skipper
# expects: a payment that can no longer be made offers View your trip, which opens the yacht's trip (bank.tsx: PaymentForm) -> Pay again

s=verify-book-trip-payment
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

step "Pay the yacht" "Log in and open the trip's payment; Payment 1 of 2 is the yacht, and paying it with a good card opens Payment 2 of 2 for the skipper."
login
app.sh open "payments/bank?bookingId=$yacht_booking&skipperBookingId=$skipper_booking"
maestro.sh flow pay-the-yacht <<EOF
- extendedWaitUntil:
    visible:
      text: 'Payment 1 of 2: the yacht'
    timeout: 20000
EOF
card.sh 4111111111111111
maestro.sh flow pay-the-yacht-2 <<EOF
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
      text: 'Payment 2 of 2: the skipper'
    timeout: 30000
EOF
api.sh --as "$client" GET "/api/bookings/$yacht_booking" | jq -e '.actions | index("PAY") | not' > /dev/null
maestro.sh flow pay-the-yacht-3 <<EOF
- takeScreenshot: payment-skipper
EOF
mv "$VERIFY_DIR/payment-skipper.png" "$EVIDENCE/payment-skipper.png"

step "Skipper card declined" "Pay the skipper with the card Braintree declines; the decline shows, Payment 2 of 2 stays open, the yacht keeps its authorized card and the skipper's booking stays unpaid."
card.sh 4000111111111115
maestro.sh flow skipper-card-declined <<EOF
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
- extendedWaitUntil:
    visible:
      text: 'Payment 2 of 2: the skipper'
    timeout: 20000
- takeScreenshot: skipper-declined
EOF
mv "$VERIFY_DIR/skipper-declined.png" "$EVIDENCE/skipper-declined.png"
db.sh "select id || ' ' || book_status || ' ' || payment_status || ' ' || (braintree_id is not null) from skp_booking where id in ($yacht_booking, $skipper_booking) order by id" | tee "$EVIDENCE/after-decline.txt"
test "$(db.sh "select (braintree_id is not null) from skp_booking where id = $yacht_booking")" = t
test "$(db.sh "select (braintree_id is not null) from skp_booking where id = $skipper_booking")" = f
api.sh --as "$client" GET "/api/bookings/$skipper_booking" | jq -e '.bookStatus == "APPROVAL_PENDING" and (.actions | index("PAY"))' > /dev/null
maestro.sh flow skipper-card-declined-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Pay now'
      enabled: true
    timeout: 10000
EOF

step "Pay the skipper" "Pay the skipper with a good card; Request sent shows both bookings, says the charter company and the skipper both reply, and both bookings await approval with nothing left to pay."
card.sh 4111111111111111
maestro.sh flow pay-the-skipper <<EOF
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
    notVisible:
      text: 'Amount'
    timeout: 20000
- takeScreenshot: trip-sent
EOF
mv "$VERIFY_DIR/trip-sent.png" "$EVIDENCE/trip-sent.png"
for id in "$yacht_booking" "$skipper_booking"; do
  api.sh --as "$client" GET "/api/bookings/$id" | tee "$EVIDENCE/booking-$id.json" | jq -e '.bookStatus == "APPROVAL_PENDING" and (.actions | index("PAY") | not)' > /dev/null
done

step "Pay again" "Open the skipper's payment again once it is paid and pay; the screen says the booking can no longer be paid, and View your trip opens the yacht's booking."
app.sh open "payments/bank?bookingId=$skipper_booking&yachtBookingId=$yacht_booking"
maestro.sh flow pay-again <<EOF
- extendedWaitUntil:
    visible:
      text: 'Payment 2 of 2: the skipper'
    timeout: 20000
EOF
card.sh 4111111111111111
maestro.sh flow pay-again-2 <<EOF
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
      text: 'Booking #$yacht_booking'
    timeout: 20000
- takeScreenshot: not-payable-trip
EOF
mv "$VERIFY_DIR/not-payable-trip.png" "$EVIDENCE/not-payable-trip.png"
