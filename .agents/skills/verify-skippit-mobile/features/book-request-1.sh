# Request to book a skipper: review the trip and the backend's price, write to the skipper and send the request.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/book/[product]/[id].tsx src/components/booking/product-summary.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/components/general/text-field.tsx src/actions/refresh.ts src/utils/date.ts src/utils/shapes/booking-def.ts
# covers: /book/[product]/[id]
# expects: Your trip shows check-in and check-out as weekday dates, the departure marina and the guests (book/[product]/[id].tsx: BookScreen) -> Review request
# expects: Price details shows the skipper as Skipper (the booking overview has no trip count) and the days, Skippit fees, VAT and total of the backend's overview (product-summary.tsx: ProductSummary, book/[product]/[id].tsx: BookScreen) -> Review request
# expects: the message field has its description, and the cancellation policy lists the inclusive refund deadlines and partial refund percentage (text-field.tsx: TextField, cancellation-policy.tsx: CancellationPolicy) -> Review request
# expects: the note says the booking is confirmed when the host accepts and nothing is charged until then (book/[product]/[id].tsx: BookScreen) -> Review request
# expects: a request the backend refuses shows We could not send your booking request and keeps the screen (book/[product]/[id].tsx: onRequest) -> Request fails
# expects: a request the backend fails with a server error shows We couldn't confirm your booking request and keeps the screen (book/[product]/[id].tsx: onRequest) -> Request unconfirmed
# expects: Back and the listing link do nothing while the request is sent, so the payment step follows the request (book/[product]/[id].tsx: BookScreen) -> Send request
# expects: the keyboard keeps the message field and Request to book in view while typing (book/[product]/[id].tsx: BookScreen) -> Request fails
# expects: Request to book sends the dates, guests, departure and message; the message opens the conversation with the skipper, and the payment step replaces the booking step (book/[product]/[id].tsx: onRequest) -> Send request
# expects: a sent request refreshes the Messages tab, so it lists the new conversation without a pull (book/[product]/[id].tsx: onRequest) -> Send request

s=verify-book-request-1
client=$s-client@example.com
export LC_ALL=C
from=$(date -d '+125 days' +%F)
to=$(date -d '+128 days' +%F)
message="Hello from $s, two of us want to see Kea."

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
  for conversation in $(db.sh "select id from msg_conversation where (select id from skp_user where email = '$client') in (participant1_fk, participant2_fk)"); do
    db.sh "delete from skp_booking where conversation_fk = $conversation" > /dev/null || true
    conversation.sh delete "$conversation" || true
  done
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
overview=$(api.sh --as "$client" GET "/api/bookings/overview?product=$id&from=$from&to=$to&guests=2&departure=${marina/:/%3A}" | tee "$EVIDENCE/overview.json")
euros() { jq -r "$1" <<< "$overview" | awk '{ printf "€%.2f", $1 / 100 }'; }
name=$(jq -er .product.name <<< "$overview")
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$overview")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$overview")" '+%-d %B')
percent=$(jq -er .cancellation.partialRefundPercent <<< "$overview")
link="book/skippers/$id?from=$from&to=$to&guests=2&departure=${marina/:/%3A}"

step "Review request" "Log in as a guest and open the booking step; it shows the trip, the skipper with the overview's price, the message field, the refund dates, percentage and note."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
ui.sh tap 'desc=Messages'
ui.sh wait 'text=No messages yet. Conversations start when a booking is requested.' > /dev/null
app.sh open "$link"
ui.sh wait "text=$(date -d "$from" '+%a, %-d %b %Y')" "text=$(date -d "$to" '+%a, %-d %b %Y')" 'text=Olympic Marina, Lavrio' 'text=2' > /dev/null
ui.sh wait "text=$name" 'text=Skipper' 'text=Trip total' > /dev/null
ui.sh wait 'text=Your booking is confirmed once the host accepts your request, within 24 hours.' 'text=You won’t be charged until then.' > /dev/null
ui.sh scroll 'text=Skippit fees' > /dev/null
ui.sh wait 'text=3 days trip' "text=$(euros .offer.amount)" "text=$(euros .offer.commission)" "text=$(euros .offer.vat)" "text=$(euros .offer.total)" > /dev/null
ui.sh shot "$EVIDENCE/review.png"
ui.sh scroll 'text=No refund after '"$partial" > /dev/null
ui.sh wait 'desc=Message your skipper' 'text=Say hello, share why you are travelling and anything special about your trip.' "text=Full refund until $full" "text=$percent% refund until $partial" > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = true
ui.sh shot "$EVIDENCE/review-policy.png"

step "Request fails" "Write a message and send the request while the backend refuses it once; the failure shows and the screen stays."
ui.sh type 'desc=Message your skipper' "$message"
ui.sh shot "$EVIDENCE/message-keyboard.png"
ui.sh hide-keyboard
fault.sh start POST /api/bookings 400
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=We could not send your booking request. Please try again.' 'desc=Message your skipper' > /dev/null
ui.sh shot "$EVIDENCE/request-failed.png"
test "$(db.sh "select count(*) from skp_booking where product_fk = $id")" = 0

step "Request unconfirmed" "Send the request while the backend fails it once with a server error; the screen says the request could not be confirmed and stays."
fault.sh start POST /api/bookings 500
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=We couldn’t confirm your booking request. Check your trips before you try again.' 'desc=Message your skipper' > /dev/null
ui.sh shot "$EVIDENCE/request-unconfirmed.png"
test "$(db.sh "select count(*) from skp_booking where product_fk = $id")" = 0

step "Send request" "Send the request again while the backend answers late and press Back meanwhile; the booking step stays until the payment step shows, the booking has the dates, guests and Lavrio, the message starts the conversation, back leaves the payment step for Explore, and the Messages tab lists the conversation without a pull."
ui.sh scroll "desc=$name" 8 up > /dev/null
fault.sh start POST /api/bookings +12
ui.sh tap 'desc=Request to book'
ui.sh tap "desc=$name"
adb shell input keyevent KEYCODE_BACK
ui.sh scroll 'text=Your trip' 4 up > /dev/null
ui.sh wait 'text=Payment' 'desc=Pay now' 30 > /dev/null
ui.sh shot "$EVIDENCE/payment.png"
booking=$(db.sh "select date_from::date || ' ' || date_to::date || ' ' || guests || ' ' || departure_fk || ' ' || book_status || ' ' || payment_status || ' ' || conversation_fk from skp_booking where product_fk = $id" | tee "$EVIDENCE/booking.txt")
test "$(cut -d' ' -f1-6 <<< "$booking")" = "$from $to 2 ${marina#place:} APPROVAL_PENDING PAYMENT_PENDING"
test "$(db.sh "select content from msg_message where conversation_fk = $(cut -d' ' -f7 <<< "$booking")")" = "$message"
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'desc=Explore' > /dev/null
ui.sh gone 'text=Your trip' > /dev/null
ui.sh tap 'desc=Messages'
ui.sh wait "text=$message" > /dev/null
