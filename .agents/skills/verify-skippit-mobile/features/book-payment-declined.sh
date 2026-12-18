# Pay with a card Braintree declines and then a good one, while the paid booking fails to load once.
# alone: the emulator's screen and the app's data (one emulator per environment)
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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "payments/bank?bookingId=$booking"
card.sh 4000111111111115
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=The payment didn’t go through. Check your card details and try again.' 30 > /dev/null
wait_for 10 test "$(ui.sh enabled 'desc=Pay now')" = true
ui.sh gone 'text=Ann Lee' > /dev/null
ui.sh shot "$EVIDENCE/declined.png"
test "$(paid)" = 'PAYMENT_PENDING false'

step "Pay after decline" "Pay the same booking with a good card while the booking fails to load once; Request sent offers Try again, which shows the booking, and Braintree authorized it."
card.sh 4111111111111111
fault.sh start GET "/api/bookings/$booking" 500
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Something went wrong. Please try again.' 30 > /dev/null
test "$(paid)" = 'PAYMENT_PENDING true'
ui.sh shot "$EVIDENCE/success-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=Request sent' "text=#$booking" > /dev/null
ui.sh shot "$EVIDENCE/paid.png"
