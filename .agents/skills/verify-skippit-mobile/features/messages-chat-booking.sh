# Read a conversation's booking beside the chat, open its listing and its trip, and get from a trip back to its conversation.
# deadline: 240
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/messages/booking-details.tsx src/app/messages/[id].tsx src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/product-summary.tsx src/hooks/use-chat.ts
# covers: /messages/[id], /trips/[id]
# expects: the chat header's Booking button opens the booking with its number and the book and payment status badges (messages/[id].tsx: Conversation; booking-details.tsx: BookingDetails) -> Open details
# expects: the booking lists the check-in date, the check-out date and the guests, and the price details with the total (booking-details.tsx: BookingDetails) -> Open details
# expects: a guest sees no Approve, Reject or Cancel booking button (booking-details.tsx: BookingDetails) -> Open details
# expects: the booking's listing opens the skipper's profile and closes the booking (booking-details.tsx: BookingDetails; product-summary.tsx: ProductSummary) -> Open the listing
# expects: View booking opens the trip and closes the booking (booking-details.tsx: BookingDetails) -> View booking
# expects: while another screen covers the chat, the other participant's new message is not marked read and its push shows a notification (use-chat.ts: useChat, isChatOpen; messages/[id].tsx: ChatBox) -> Covered chat
# expects: coming back to the chat marks that message read (use-chat.ts: start, markRead) -> Covered chat
# expects: a trip's Message button opens its conversation (booking-screen.tsx: BookingScreen) -> Message from the trip

s=verify-messages-chat-booking
client=$s-client@example.com

cleanup() {
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
  skipper.sh delete "$s" > /dev/null || true
}

skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Client > /dev/null
booked=$(booking.sh create "$s" --offset 7 --message "Hello about the booking")
conversation=$(jq -er .conversationId <<< "$booked")
booking=$(jq -er .bookingId <<< "$booked")
trip=$(api.sh --as "$client" GET "/api/bookings/$booking" | tee "$EVIDENCE/booking.json")
name=$(jq -er .product.name <<< "$trip")
long() { date -d "$1" '+%a, %-d %b %Y'; }
total=$(jq -r .offer.total <<< "$trip" | awk '{ printf "€%.2f", $1 / 100 }')
check_in=$(long "$(jq -er .from <<< "$trip")")
check_out=$(long "$(jq -er .to <<< "$trip")")
guests=$(jq -er .guests <<< "$trip")
owner=$(jq -er .ownerEmail <<< "$booked")
status_of() { db.sh "select status from msg_message where conversation_fk = $conversation and content = '$1'"; }
notified() { adb shell dumpsys notification --noredact | grep -qF "android.text=String ($1)"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e --arg b "$1" 'last.body == $b' > /dev/null; }
is_read() { test "$(status_of "$1")" = READ; }

step "Open details" "Log in, open the conversation and tap Booking; the booking shows its number, Pending approval, the listing, the dates, the guests and the total, and no owner actions."
app.sh reset
maestro.sh flow open-details <<EOF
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
app.sh open "messages/$conversation"
maestro.sh flow open-details-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Booking'
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Check-in'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$check_in'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Check-out'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$check_out'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Guests'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$guests'
    timeout: 20000
- takeScreenshot: details
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'View booking'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Price details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$total'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '^(Approve|Reject|Cancel booking)\$'
    timeout: 20000
- takeScreenshot: details-price
EOF
mv "$VERIFY_DIR/details.png" "$EVIDENCE/details.png"
mv "$VERIFY_DIR/details-price.png" "$EVIDENCE/details-price.png"

step "Open the listing" "Tap the listing in the booking; the skipper's profile opens, and going back shows the chat without the booking."
maestro.sh flow open-the-listing <<EOF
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
- tapOn:
    text: '$name'
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Hello about the booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Booking #$booking'
    timeout: 20000
EOF

step "View booking" "Open the booking again and tap View booking; the trip opens and the booking is closed."
maestro.sh flow view-booking <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Booking'
- scrollUntilVisible:
    element:
      text: 'View booking'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'View booking'
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Message'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'View booking'
    timeout: 20000
- takeScreenshot: trip
EOF
mv "$VERIFY_DIR/trip.png" "$EVIDENCE/trip.png"

step "Covered chat" "With the trip over the chat, the owner writes; the message stays unread and its push shows a notification, and going back to the chat marks it read."
push.sh reset
chat.mjs "$owner" "$conversation" "Written while you read the trip" > /dev/null
wait_for 10 pushed "Written while you read the trip"
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Written while you read the trip"
test "$(status_of 'Written while you read the trip')" = SENT
maestro.sh flow covered-chat <<EOF
- extendedWaitUntil:
    notVisible:
      text: 'Written while you read the trip'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Written while you read the trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- takeScreenshot: back-to-chat
EOF
wait_for 10 is_read 'Written while you read the trip'
mv "$VERIFY_DIR/back-to-chat.png" "$EVIDENCE/back-to-chat.png"

step "Message from the trip" "Open the trip again from the booking and tap Message on it; its conversation opens."
maestro.sh flow message-from-the-trip <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Booking'
- scrollUntilVisible:
    element:
      text: 'View booking'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'View booking'
- tapOn:
    text: 'Message'
- extendedWaitUntil:
    visible:
      text: 'Hello about the booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Booking'
    timeout: 20000
- takeScreenshot: chat-from-trip
EOF
mv "$VERIFY_DIR/chat-from-trip.png" "$EVIDENCE/chat-from-trip.png"
