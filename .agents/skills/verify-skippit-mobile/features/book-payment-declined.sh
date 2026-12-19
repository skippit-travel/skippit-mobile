# Pay with a card Braintree declines and then a good one, while the paid booking fails to load once.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 450
# touches: src/app/payments/bank.tsx src/components/payment/drop-in.tsx src/app/book/success.tsx
# covers: /payments/bank, /book/success
# expects: a declined card shows The payment didn't go through, clears the card form and leaves the booking unpaid (bank.tsx: onMessage, drop-in.tsx: clearCard) -> Declined
# expects: after a decline, a good card pays the same booking and Request sent shows (bank.tsx: onMessage) -> Pay after decline
# expects: when the paid booking fails to load, Request sent offers Try again, which shows it (success.tsx: BookSuccessScreen) -> Pay after decline

s=verify-book-payment-declined
client=$s-client@example.com

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$(date -d '+130 days' +%F)" --arg t "$(date -d '+131 days' +%F)" \
  '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" | jq -er .bookingId)
paid() { db.sh "select payment_status || ' ' || (braintree_id is not null) from skp_booking where id = $booking"; }

step "Declined" "Log in, open the payment step and pay with the card Braintree declines; the decline shows, the card form is empty again and the booking stays unpaid."
app.sh reset
maestro.sh flow declined <<EOF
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
card.sh 4000111111111115
maestro.sh flow declined-2 <<EOF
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
      text: 'Pay now'
      enabled: true
    timeout: 10000
- extendedWaitUntil:
    notVisible:
      text: 'Ann Lee'
    timeout: 20000
- takeScreenshot: declined
EOF
mv "$VERIFY_DIR/declined.png" "$EVIDENCE/declined.png"
test "$(paid)" = 'PAYMENT_PENDING false'

step "Pay after decline" "Pay the same booking with a good card while the booking fails to load once; Request sent offers Try again, which shows the booking, and Braintree authorized it."
app.sh restart
app.sh open "payments/bank?bookingId=$booking"
card.sh 4111111111111111
fault.sh start GET "/api/bookings/$booking" 500
maestro.sh flow pay-after-decline <<EOF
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
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 30000
EOF
test "$(paid)" = 'PAYMENT_PENDING true'
maestro.sh flow pay-after-decline-2 <<EOF
- takeScreenshot: success-failed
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
      text: 'Request sent'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '#$booking'
    timeout: 20000
- takeScreenshot: paid
EOF
mv "$VERIFY_DIR/success-failed.png" "$EVIDENCE/success-failed.png"
mv "$VERIFY_DIR/paid.png" "$EVIDENCE/paid.png"
