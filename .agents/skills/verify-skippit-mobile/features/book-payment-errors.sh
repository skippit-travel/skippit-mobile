# Pay when signed out, when the backend fails the payment, and for a booking that was paid meanwhile.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 390
# touches: src/app/payments/bank.tsx src/components/auth/log-in-prompt.tsx
# covers: /payments/bank
# expects: signed out, the payment step asks to log in, and logging in shows the card form (bank.tsx: PaymentScreen, log-in-prompt.tsx: LogInPrompt) -> Signed out
# expects: a payment the backend fails shows We couldn't confirm the payment, clears the card form and keeps the screen (bank.tsx: failureOf, onMessage) -> Checkout fails
# expects: paying for a booking that already has a payment shows that it can no longer be paid, and Braintree gets no second sale (bank.tsx: failureOf) -> Already paid

s=verify-book-payment-errors
client=$s-client@example.com
stub=http://localhost:$BRAINTREE_STUB_PORT

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$(date -d '+135 days' +%F)" --arg t "$(date -d '+136 days' +%F)" \
  '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" | jq -er .bookingId)
sales() { curl -fsS "$stub/sales" | jq --arg b "$booking" '[.[] | select(.orderId == $b)] | length'; }

step "Signed out" "Open the payment step signed out; it asks to log in, and logging in shows the card form."
app.sh reset
app.sh open "payments/bank?bookingId=$booking"
maestro.sh flow signed-out <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log in to pay for your booking\\.'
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
      id: 'credit-card-number'
    timeout: 30000
EOF
mv "$VERIFY_DIR/signed-out.png" "$EVIDENCE/signed-out.png"

step "Checkout fails" "Pay while the backend fails the payment once; the failure shows, the card form is empty again and nothing was sold."
card.sh 4111111111111111
fault.sh start POST /api/payments/braintree/checkout 500
maestro.sh flow checkout-fails <<EOF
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
      text: 'We couldn’t confirm the payment\\. Check your trips before you try again\\.'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
      enabled: true
    timeout: 10000
- extendedWaitUntil:
    notVisible:
      text: 'Ann Lee'
    timeout: 20000
- takeScreenshot: checkout-failed
EOF
mv "$VERIFY_DIR/checkout-failed.png" "$EVIDENCE/checkout-failed.png"
test "$(sales)" = 0

step "Already paid" "Pay the booking through the API, then pay it again in the app; the screen says it can no longer be paid and Braintree has one sale for it."
app.sh restart
app.sh open "payments/bank?bookingId=$booking"
api.sh --as "$client" POST "/api/payments/braintree/checkout?bookingId=$booking&nonce=fake-valid-nonce" > /dev/null
card.sh 4111111111111111
maestro.sh flow already-paid <<EOF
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
- takeScreenshot: already-paid
EOF
mv "$VERIFY_DIR/already-paid.png" "$EVIDENCE/already-paid.png"
test "$(sales)" = 1
