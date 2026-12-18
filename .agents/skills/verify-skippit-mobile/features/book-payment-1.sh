# Pay for a booking request in the Braintree Drop-in: the card form, an incomplete card, and a payment that is only authorized until the host approves.
# alone: the emulator's screen and the app's data (one emulator per environment)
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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
fault.sh start GET /api/payments/braintree/client_token 500
app.sh open "payments/bank?bookingId=$booking"
ui.sh wait 'text=Payment' 'text=Payments are unavailable right now. Please try again later.' > /dev/null
ui.sh gone 'desc=Pay now' > /dev/null
ui.sh shot "$EVIDENCE/unavailable.png"

step "Open payment" "Tap Try again; the Drop-in shows the card form with Cardholder Name, and Pay now with the secure note."
ui.sh tap 'text=Try again'
ui.sh wait 'id=cardholder-name' 'id=credit-card-number' 'id=expiration' 'id=cvv' 'text=Cardholder Name' 'desc=Pay now' 'text=Payments are processed securely by Braintree.' 30 > /dev/null
test "$(ui.sh enabled 'desc=Pay now')" = true
ui.sh shot "$EVIDENCE/drop-in.png"

step "Incomplete card" "Tap Pay now with the card form empty; the Drop-in marks the fields, nothing reaches the backend or Braintree, and Pay now works again."
fault.sh start
cards=$(curl -fsS "$stub/cards" | jq length)
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Please fill out a card number.' > /dev/null
wait_for 10 test "$(ui.sh enabled 'desc=Pay now')" = true
test "$(curl -fsS "$stub/cards" | jq length)" = "$cards"
test "$(fault.sh log | grep -c checkout || true)" = 0
ui.sh shot "$EVIDENCE/incomplete.png"

step "Pay" "Pay with a good card while the backend answers late; Pay now is disabled and Back does nothing meanwhile, Request sent shows the booking and amount, and Braintree authorized the total once without charging it."
card.sh 4111111111111111
settles=$(curl -fsS "$stub/settles" | jq length)
fault.sh start POST /api/payments/braintree/checkout +5
ui.sh tap 'desc=Pay now'
test "$(ui.sh enabled 'desc=Pay now')" = false
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'desc=Pay now' > /dev/null
ui.sh wait 'text=Request sent' "text=#$booking" "text=€$total" 30 > /dev/null
ui.sh shot "$EVIDENCE/request-sent.png"
sales | tee "$EVIDENCE/sales.json" | jq -e --arg t "$total" 'length == 1 and .[0].amount == $t' > /dev/null
test "$(curl -fsS "$stub/settles" | jq length)" = "$settles"
test "$(db.sh "select payment_status || ' ' || (braintree_id is not null) from skp_booking where id = $booking")" = 'PAYMENT_PENDING true'

step "View trip" "Tap View your trip; the trip opens, and back shows the Trips tab with the trip."
ui.sh tap 'desc=View your trip'
ui.sh wait "text=Booking #$booking" 'text=Pending approval' 'text=Pending payment' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait "desc=$name #$booking" > /dev/null
test "$(ui.sh selected 'desc=Trips')" = true
