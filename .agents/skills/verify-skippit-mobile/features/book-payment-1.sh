# Pay for a booking request in the Braintree Drop-in: the card form, an incomplete card, and a payment that is only authorized until the host approves.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 330
# touches: src/app/payments/bank.tsx src/components/payment/drop-in.tsx src/app/book/success.tsx src/actions/refresh.ts
# covers: /payments/bank, /book/success
# expects: when the client token fails to load, Payments are unavailable shows, without the card form or Pay now, and Try again loads the card form (bank.tsx: PaymentScreen, onRetry) -> Token fails, Open payment
# expects: the Drop-in shows the card form with the cardholder name, and Pay now with the secure note (drop-in.tsx: DropIn, bank.tsx: PaymentScreen) -> Open payment
# expects: Pay now with an empty card form sends nothing and can be tapped again (bank.tsx: onMessage) -> Incomplete card
# expects: Pay now stays disabled and Back does nothing while the payment is sent, so one tap sends one payment (bank.tsx: onPay, PaymentScreen) -> Pay
# expects: a good card is authorized for the booking's total and not charged, and Request sent shows the booking number and amount (bank.tsx: onMessage, success.tsx: BookSuccessScreen) -> Pay
# expects: View your trip opens the trip, and back leads to the Trips tab with the trip (success.tsx: onView) -> View trip

s=verify-book-payment-1
client=$s-client@example.com
stub=http://localhost:$BRAINTREE_STUB_PORT

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
body=$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$(date -d '+125 days' +%F)" --arg t "$(date -d '+126 days' +%F)" '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')
booking=$(api.sh --as "$client" POST /api/bookings "$body" | jq -er .bookingId)
detail=$(api.sh --as "$client" GET "/api/bookings/$booking")
total=$(jq -er '.offer.total' <<< "$detail" | awk '{ printf "%.2f", $1 / 100 }')
name=$(jq -er .product.name <<< "$detail")
sales() { curl -fsS "$stub/sales" | jq --arg b "$booking" '[.[] | select(.orderId == $b)]'; }

step "Token fails" "Log in and open the payment step while the client token fails once; Payments are unavailable shows, with no card form and no Pay now."
app.sh reset
maestro.sh flow token-fails <<EOF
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
fault.sh start GET /api/payments/braintree/client_token 500
app.sh open "payments/bank?bookingId=$booking"
maestro.sh flow token-fails-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Payment'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Payments are unavailable right now\\. Please try again later\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Pay now'
    timeout: 20000
- takeScreenshot: unavailable
EOF
mv "$VERIFY_DIR/unavailable.png" "$EVIDENCE/unavailable.png"

step "Open payment" "Tap Try again; the Drop-in shows the card form with Cardholder Name, and Pay now with the secure note."
maestro.sh flow open-payment <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      id: 'cardholder-name'
    timeout: 30000
- extendedWaitUntil:
    visible:
      id: 'credit-card-number'
    timeout: 30000
- extendedWaitUntil:
    visible:
      id: 'expiration'
    timeout: 30000
- extendedWaitUntil:
    visible:
      id: 'cvv'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Cardholder Name'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Payments are processed securely by Braintree\\.'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
      enabled: true
    timeout: 20000
- takeScreenshot: drop-in
EOF
mv "$VERIFY_DIR/drop-in.png" "$EVIDENCE/drop-in.png"

step "Incomplete card" "Tap Pay now with the card form empty; the Drop-in marks the fields, nothing reaches the backend or Braintree, and Pay now works again."
fault.sh start
cards=$(curl -fsS "$stub/cards" | jq length)
maestro.sh flow incomplete-card <<EOF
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
      text: 'Please fill out a card number\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
      enabled: true
    timeout: 10000
EOF
test "$(curl -fsS "$stub/cards" | jq length)" = "$cards"
test "$(fault.sh log | grep -c checkout || true)" = 0
maestro.sh flow incomplete-card-2 <<EOF
- takeScreenshot: incomplete
EOF
mv "$VERIFY_DIR/incomplete.png" "$EVIDENCE/incomplete.png"

step "Pay" "Pay with a good card while the backend answers late; Pay now is disabled and Back does nothing meanwhile, Request sent shows the booking and amount, and Braintree authorized the total once without charging it."
card.sh 4111111111111111
settles=$(curl -fsS "$stub/settles" | jq length)
fault.sh start POST /api/payments/braintree/checkout +5
maestro.sh flow pay <<EOF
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
      text: 'Pay now'
      enabled: false
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Pay now'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request sent'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: '#$booking'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: '€$total'
    timeout: 30000
- takeScreenshot: request-sent
EOF
mv "$VERIFY_DIR/request-sent.png" "$EVIDENCE/request-sent.png"
sales | tee "$EVIDENCE/sales.json" | jq -e --arg t "$total" 'length == 1 and .[0].amount == $t' > /dev/null
test "$(curl -fsS "$stub/settles" | jq length)" = "$settles"
test "$(db.sh "select payment_status || ' ' || (braintree_id is not null) from skp_booking where id = $booking")" = 'PAYMENT_PENDING true'

step "View trip" "Tap View your trip; the trip opens, and back shows the Trips tab with the trip."
maestro.sh flow view-trip <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'View your trip'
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
- back
- extendedWaitUntil:
    visible:
      text: '$name #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trips'
      selected: true
    timeout: 20000
EOF
