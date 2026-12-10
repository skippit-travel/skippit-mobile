# Pay when signed out, after the card form's web process died, when the backend fails the payment, and for a booking that was paid meanwhile.
# touches: src/app/payments/bank.tsx src/components/payment/drop-in.tsx src/components/auth/log-in-prompt.tsx
# covers: /payments/bank
# expects: signed out, the payment step asks to log in, and logging in shows the card form (bank.tsx: PaymentScreen, log-in-prompt.tsx: LogInPrompt) -> Signed out
# expects: when the card form's web process dies, Payments are unavailable shows, and Try again loads the card form again (drop-in.tsx: DropIn, bank.tsx: onMessage, onRetry) -> Web process dies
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
booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --argjson p "$id" --arg f "$(date -d '+135 days' +%F)" --arg t "$(date -d '+136 days' +%F)" \
  '{product: $p, from: $f, to: $t, guests: 2, departure: 1}')" | jq -er .bookingId)
sales() { curl -fsS "$stub/sales" | jq --arg b "$booking" '[.[] | select(.orderId == $b)] | length'; }

step "Signed out" "Open the payment step signed out; it asks to log in, and logging in shows the card form."
app.sh reset
app.sh open "payments/bank?bookingId=$booking"
ui.sh wait 'text=Log in to pay for your booking.' > /dev/null
ui.sh shot "$EVIDENCE/signed-out.png"
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'id=credit-card-number' 30 > /dev/null

step "Web process dies" "Stop the WebView's web processes; Payments are unavailable shows, and Try again shows the card form with Pay now."
adb shell pkill -9 -f sandboxed_process
ui.sh wait 'text=Payments are unavailable right now. Please try again later.' 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/web-process-gone.png"
ui.sh tap 'text=Try again'
ui.sh wait 'id=credit-card-number' 30 > /dev/null
wait_for 10 test "$(ui.sh enabled 'desc=Pay now')" = true

step "Checkout fails" "Pay while the backend fails the payment once; the failure shows, the card form is empty again and nothing was sold."
card.sh 4111111111111111
fault.sh start POST /api/payments/braintree/checkout 500
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=We couldn’t confirm the payment. Check your trips before you try again.' 30 > /dev/null
wait_for 10 test "$(ui.sh enabled 'desc=Pay now')" = true
ui.sh gone 'text=Ann Lee' > /dev/null
ui.sh shot "$EVIDENCE/checkout-failed.png"
test "$(sales)" = 0

step "Already paid" "Pay the booking through the API, then pay it again in the app; the screen says it can no longer be paid and Braintree has one sale for it."
api.sh --as "$client" POST "/api/payments/braintree/checkout?bookingId=$booking&nonce=fake-valid-nonce" > /dev/null
card.sh 4111111111111111
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=This booking already has a payment or can no longer be paid. Check it in your trips.' 30 > /dev/null
ui.sh shot "$EVIDENCE/already-paid.png"
test "$(sales)" = 1
