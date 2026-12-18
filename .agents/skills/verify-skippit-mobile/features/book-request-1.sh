# Request to book a skipper: review the trip and the backend's price, write to the skipper and send the request.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 400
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
maestro.sh flow review-request <<EOF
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
- tapOn:
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    timeout: 20000
EOF
app.sh open "$link"
maestro.sh flow review-request-2 <<EOF
- extendedWaitUntil:
    visible:
      text: '$(date -d "$from" ''+%a, %-d %b %Y'')'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(date -d "$to" ''+%a, %-d %b %Y'')'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trip total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Your booking is confirmed once the host accepts your request, within 24 hours\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'You won’t be charged until then\\.'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Skippit fees'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '3 days trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.amount)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.commission)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.vat)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(euros .offer.total)'
    timeout: 20000
- takeScreenshot: review
- scrollUntilVisible:
    element:
      text: 'No refund after $partial'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Message your skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Say hello, share why you are travelling and anything special about your trip\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Full refund until $full'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$percent% refund until $partial'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: true
      index: 1
    timeout: 20000
- takeScreenshot: review-policy
EOF
mv "$VERIFY_DIR/review.png" "$EVIDENCE/review.png"
mv "$VERIFY_DIR/review-policy.png" "$EVIDENCE/review-policy.png"

step "Request fails" "Write a message and send the request while the backend refuses it once; the failure shows and the screen stays."
maestro.sh flow request-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Message your skipper'
- eraseText: 50
- inputText: '$message'
- takeScreenshot: message-keyboard
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
EOF
mv "$VERIFY_DIR/message-keyboard.png" "$EVIDENCE/message-keyboard.png"
fault.sh start POST /api/bookings 400
maestro.sh flow request-fails-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'We could not send your booking request\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Message your skipper'
    timeout: 20000
- takeScreenshot: request-failed
EOF
mv "$VERIFY_DIR/request-failed.png" "$EVIDENCE/request-failed.png"
test "$(db.sh "select count(*) from skp_booking where product_fk = $id")" = 0

step "Request unconfirmed" "Send the request while the backend fails it once with a server error; the screen says the request could not be confirmed and stays."
fault.sh start POST /api/bookings 500
maestro.sh flow request-unconfirmed <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'We couldn’t confirm your booking request\\. Check your trips before you try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Message your skipper'
    timeout: 20000
- takeScreenshot: request-unconfirmed
EOF
mv "$VERIFY_DIR/request-unconfirmed.png" "$EVIDENCE/request-unconfirmed.png"
test "$(db.sh "select count(*) from skp_booking where product_fk = $id")" = 0

step "Send request" "Send the request again while the backend answers late and press Back meanwhile; the booking step stays until the payment step shows, the booking has the dates, guests and Lavrio, the message starts the conversation, back leaves the payment step for Explore, and the Messages tab lists the conversation without a pull."
maestro.sh flow send-request <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$name'
    direction: UP
    timeout: 20000
EOF
fault.sh start POST /api/bookings +12
maestro.sh flow send-request-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- tapOn:
    text: '$name'
- back
- scrollUntilVisible:
    element:
      text: 'Your trip'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Payment'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
    timeout: 30000
- takeScreenshot: payment
EOF
mv "$VERIFY_DIR/payment.png" "$EVIDENCE/payment.png"
booking=$(db.sh "select date_from::date || ' ' || date_to::date || ' ' || guests || ' ' || departure_fk || ' ' || book_status || ' ' || payment_status || ' ' || conversation_fk from skp_booking where product_fk = $id" | tee "$EVIDENCE/booking.txt")
test "$(cut -d' ' -f1-6 <<< "$booking")" = "$from $to 2 ${marina#place:} APPROVAL_PENDING PAYMENT_PENDING"
test "$(db.sh "select content from msg_message where conversation_fk = $(cut -d' ' -f7 <<< "$booking")")" = "$message"
maestro.sh flow send-request-3 <<EOF
- back
- extendedWaitUntil:
    visible:
      text: 'Explore'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Your trip'
    timeout: 20000
- tapOn:
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: '$message'
    timeout: 20000
EOF
