# Open a guest's booking request from the business side's Dashboard, read it, and write to the guest.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/bookings/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/components/business/business-booking-card.tsx src/components/booking/product-summary.tsx src/components/general/avatar.tsx
# covers: /business/bookings/[id], /messages/[id]
# expects: a card opens its request, with the number, the statuses, the client with their initial, the listing, the dates, the guests, the refund deadlines, partial refund percentage and price (business-booking-card.tsx: BusinessBookingCard, business/bookings/[id].tsx: BusinessBookingScreen, booking-screen.tsx: BookingScreen) -> Open the request
# expects: a request that waits for an answer offers Approve and Reject, and no Cancel booking (booking-actions.tsx: BookingActions) -> Open the request
# expects: Message opens the conversation with the guest, and Back returns to the request (booking-screen.tsx: BookingScreen) -> Message the guest
# expects: when the request fails to load, Try again shows it (booking-screen.tsx: BookingScreen) -> Load fails
# expects: a request for another owner's listing shows We could not find this booking (business/bookings/[id].tsx: BusinessBookingScreen) -> Not yours

s=verify-business-request
owner=$s-owner@example.com
client=$s-client@example.com
other=$s-2-client@example.com
export LC_ALL=C
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk in (select id from skp_user where email in ('$client', '$other'))" > /dev/null || true
  for prefix in "$s" "$s-2"; do skipper.sh delete "$prefix" > /dev/null || true; done
}
for prefix in "$s" "$s-2"; do skipper.sh create "$prefix" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null; done
id=$(booking.sh create "$s" --message "Is there a dinghy?" | jq -er .bookingId)
foreign=$(booking.sh create "$s-2" | jq -er .bookingId)
request=$(api.sh --as "$owner" GET "/api/business/bookings/$id" | tee "$EVIDENCE/request.json")
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$request")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$request")" '+%-d %B')
percent=$(jq -er .cancellation.partialRefundPercent <<< "$request")
long() { date -d "$(jq -er "$1" <<< "$request")" '+%a, %-d %b %Y'; }
total=$(jq -r '.offer.total' <<< "$request" | awk '{ printf "€%.2f", $1 / 100 }')

step "Open the request" "Log in and tap the booking on the Dashboard; its request shows the client, the listing, the dates, the guests, the price, and Approve and Reject."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
ui.sh tap 'desc=Dashboard'
ui.sh tap "desc~=^Verify C.* #$id$"
ui.sh wait "text=Booking #$id" 'text=Pending approval' 'text=Verify C.' 'text=V' 'text=Client' "desc=$(jq -er .product.name <<< "$request")" 'desc=Approve' 'desc=Reject' 'desc=Message' > /dev/null
test "$(ui.sh has 'desc=Cancel booking' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/request.png"
ui.sh scroll "text=$total" > /dev/null
ui.sh wait "text=$(long .from)" "text=$(long .to)" 'text=2' 'text=Low season' "text=Full refund until $full" "text=$percent% refund until $partial" "text=No refund after $partial" 'text=Price details' > /dev/null
ui.sh shot "$EVIDENCE/price.png"

step "Message the guest" "Tap Message; the conversation shows the guest's message, and Back returns to the request."
ui.sh scroll 'desc=Message' 8 up > /dev/null
ui.sh tap 'desc=Message'
ui.sh wait 'text=Is there a dinghy?' 'desc=Write a message' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh scroll "text=Booking #$id" 8 up > /dev/null

step "Load fails" "Reopen the request while the backend fails; it says so, and Try again shows it."
app.sh restart
fault.sh start GET "/api/business/bookings/$id" 500
app.sh open "business/bookings/$id"
ui.sh wait 'text=Something went wrong. Please try again.' > /dev/null
ui.sh tap 'text=Try again'
ui.sh wait "text=Booking #$id" > /dev/null

step "Not yours" "Open a request for another owner's listing; it says it could not find this booking."
app.sh open "business/bookings/$foreign"
ui.sh wait 'text=We could not find this booking.' > /dev/null
ui.sh shot "$EVIDENCE/not-found.png"
