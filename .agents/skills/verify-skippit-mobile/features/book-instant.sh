# Book a skipper who needs no approval: the booking step says that paying confirms it, and it does.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/book/[product]/[id].tsx src/app/book/success.tsx
# covers: /book/[product]/[id], /payments/bank, /book/success
# expects: a listing that takes instant bookings offers Book now, says paying confirms the booking, and never says the card is charged later ([id].tsx: BookScreen) -> Open the booking step
# expects: after the payment Booking confirmed shows, and the booking is approved and paid (success.tsx: BookSuccessScreen) -> Pay
# expects: a booking the backend refuses says it could not be made ([id].tsx: BookScreen) -> Refused

s=verify-book-instant
client=$s-client@example.com
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk in (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
db.sh "update skp_availability set require_approval = false where product_fk = $id" > /dev/null
account.sh create "$client" user Verify Client > /dev/null
day=$((125 + EPOCHSECONDS % 30))
marina=$(place.sh ref 'Olympic Marina')
trip="from=$(date -d "+$day days" +%F)&to=$(date -d "+$((day + 1)) days" +%F)&guests=2&departure=${marina/:/%3A}"

step "Open the booking step" "Log in and open the booking step; it says Book your trip, that paying confirms it, and nothing about a later charge."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "book/skippers/$id?$trip"
ui.sh wait 'text=Book your trip' 'desc=Book now' > /dev/null
ui.sh scroll 'text=Your booking is confirmed as soon as you pay.' > /dev/null
ui.sh gone 'text=You won’t be charged until then.' > /dev/null
ui.sh shot "$EVIDENCE/book-now.png"

step "Refused" "Tap Book now while the backend refuses once; it says the booking could not be made."
fault.sh start POST /api/bookings 400
ui.sh tap 'desc=Book now'
ui.sh wait 'text=We could not make your booking. Please try again.' > /dev/null

step "Pay" "Tap Book now and pay with a good card; Booking confirmed shows, and the booking is approved and paid."
ui.sh tap 'desc=Book now'
card.sh 4111111111111111
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Booking confirmed' 'text=Your dates are booked. You’ll find the details in your trips.' 30 > /dev/null
ui.sh shot "$EVIDENCE/confirmed.png"
test "$(db.sh "select book_status || ' ' || payment_status from skp_booking where user_fk = (select id from skp_user where email = '$client')")" = 'APPROVED PAYMENT_CONFIRMED'
