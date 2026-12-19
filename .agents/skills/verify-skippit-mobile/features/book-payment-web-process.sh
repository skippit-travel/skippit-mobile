# Reopen the payment step, and pay after the card form's web process dies, while and before a payment is sent.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 250
# touches: src/app/payments/bank.tsx src/components/payment/drop-in.tsx
# covers: /payments/bank
# expects: each time the payment step opens it fetches a new client token for the card form (bank.tsx: PaymentForm) -> Reopen payment
# expects: when the web process dies while a payment is sent, Back stays on the payment step and Request sent follows the payment (bank.tsx: onMessage) -> Web process dies while paying
# expects: when the card form's web process dies, Payments are unavailable shows, and Try again fetches a new client token and loads the card form again (drop-in.tsx: DropIn, bank.tsx: onMessage, onRetry) -> Web process dies

s=verify-book-payment-web-process
client=$s-client@example.com
stub=http://localhost:$BRAINTREE_STUB_PORT

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
book() {
  api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$(date -d "+$1 days" +%F)" --arg t "$(date -d "+$(($1 + 1)) days" +%F)" \
    '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" | jq -er .bookingId
}
booking=$(book 140)
second=$(book 143)

step "Reopen payment" "Log in, open the payment step, go back and open it again; it fetches a new client token and shows the card form."
app.sh reset
maestro.sh flow reopen-payment <<EOF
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
app.sh open "payments/bank?bookingId=$booking"
maestro.sh flow reopen-payment-2 <<EOF
- extendedWaitUntil:
    visible:
      id: 'credit-card-number'
    timeout: 30000
- back
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
EOF
fault.sh start
app.sh open "payments/bank?bookingId=$booking"
maestro.sh flow reopen-payment-3 <<EOF
- extendedWaitUntil:
    visible:
      id: 'credit-card-number'
    timeout: 30000
EOF
test "$(fault.sh log | grep -c '^GET /api/payments/braintree/client_token ')" = 1

step "Web process dies while paying" "Pay while the backend answers late, stop the web processes once the card is sent, then press Back; the payment step stays until Request sent shows, and Braintree has one sale for the booking."
cards=$(curl -fsS "$stub/cards" | jq length)
card.sh 4111111111111111
fault.sh start POST /api/payments/braintree/checkout +8
maestro.sh flow web-process-dies-while-paying <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Pay now'
EOF
wait_for 10 sh -c "test \$(curl -fsS $stub/cards | jq length) -gt $cards"
adb shell pkill -9 -f sandboxed_process
maestro.sh flow web-process-dies-while-paying-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Payments are unavailable right now\\. Please try again later\\.'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Request sent'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: '#$booking'
    timeout: 30000
- takeScreenshot: web-process-gone-paying
EOF
mv "$VERIFY_DIR/web-process-gone-paying.png" "$EVIDENCE/web-process-gone-paying.png"
fault.sh log | grep -q '^POST /api/payments/braintree/checkout?.* -> 200 (delayed 8 s'
test "$(curl -fsS "$stub/sales" | jq --arg b "$booking" '[.[] | select(.orderId == $b)] | length')" = 1

step "Web process dies" "Open the payment step of another booking and stop the WebView's web processes; Payments are unavailable shows, and Try again fetches a new client token and shows the card form with Pay now."
app.sh open "payments/bank?bookingId=$second"
maestro.sh flow web-process-dies <<EOF
- extendedWaitUntil:
    visible:
      text: 'Card Number'
    timeout: 30000
EOF
adb shell pkill -9 -f sandboxed_process
maestro.sh flow web-process-dies-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Payments are unavailable right now\\. Please try again later\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: web-process-gone
EOF
mv "$VERIFY_DIR/web-process-gone.png" "$EVIDENCE/web-process-gone.png"
fault.sh start
maestro.sh flow web-process-dies-3 <<EOF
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
      text: 'Pay with card'
    timeout: 30000
EOF
wait_for 15 sh -c "ui.sh enabled 'desc=Pay now' | grep -qx true"
test "$(fault.sh log | grep -c '^GET /api/payments/braintree/client_token ')" = 1
maestro.sh flow web-process-dies-4 <<EOF
- takeScreenshot: web-process-retried
EOF
mv "$VERIFY_DIR/web-process-retried.png" "$EVIDENCE/web-process-retried.png"
