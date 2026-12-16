# Read a conversation's booking beside the chat, open its listing and its trip, and get from a trip back to its conversation.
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
owner=$(jq -er .ownerEmail <<< "$booked")
status_of() { db.sh "select status from msg_message where conversation_fk = $conversation and content = '$1'"; }
notified() { adb shell dumpsys notification --noredact | grep -qF "android.text=String ($1)"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e --arg b "$1" 'last.body == $b' > /dev/null; }
is_read() { test "$(status_of "$1")" = READ; }

step "Open details" "Log in, open the conversation and tap Booking; the booking shows its number, Pending approval, the listing, the dates, the guests and the total, and no owner actions."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "messages/$conversation"
ui.sh tap 'desc=Booking'
ui.sh wait "text=Booking #$booking" 'text=Pending approval' "desc=$name" 'text=Check-in' "text=$(long "$(jq -er .from <<< "$trip")")" \
  'text=Check-out' "text=$(long "$(jq -er .to <<< "$trip")")" 'text=Guests' "text=$(jq -er .guests <<< "$trip")" > /dev/null
ui.sh shot "$EVIDENCE/details.png"
ui.sh scroll 'desc=View booking' 4 > /dev/null
ui.sh wait 'text=Price details' 'text=Total' "text=$total" > /dev/null
ui.sh gone 'desc~=^(Approve|Reject|Cancel booking)$' > /dev/null
ui.sh shot "$EVIDENCE/details-price.png"

step "Open the listing" "Tap the listing in the booking; the skipper's profile opens, and going back shows the chat without the booking."
ui.sh scroll "desc=$name" 4 up > /dev/null
ui.sh tap "desc=$name"
ui.sh wait "text=$name" 'desc=Request to book' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Hello about the booking' 'desc=Write a message' > /dev/null
ui.sh gone "text=Booking #$booking" > /dev/null

step "View booking" "Open the booking again and tap View booking; the trip opens and the booking is closed."
ui.sh tap 'desc=Booking'
ui.sh scroll 'desc=View booking' 4 > /dev/null
ui.sh tap 'desc=View booking'
ui.sh wait "text=Booking #$booking" 'desc=Message' > /dev/null
ui.sh gone 'desc=View booking' > /dev/null
ui.sh shot "$EVIDENCE/trip.png"

step "Covered chat" "With the trip over the chat, the owner writes; the message stays unread and its push shows a notification, and going back to the chat marks it read."
push.sh reset
chat.mjs "$owner" "$conversation" "Written while you read the trip" > /dev/null
wait_for 10 pushed "Written while you read the trip"
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Written while you read the trip"
test "$(status_of 'Written while you read the trip')" = SENT
ui.sh gone 'text=Written while you read the trip' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Written while you read the trip' 'desc=Write a message' > /dev/null
wait_for 10 is_read 'Written while you read the trip'
ui.sh shot "$EVIDENCE/back-to-chat.png"

step "Message from the trip" "Open the trip again from the booking and tap Message on it; its conversation opens."
ui.sh tap 'desc=Booking'
ui.sh scroll 'desc=View booking' 4 > /dev/null
ui.sh tap 'desc=View booking'
ui.sh tap 'desc=Message'
ui.sh wait 'text=Hello about the booking' 'desc=Write a message' 'desc=Booking' > /dev/null
ui.sh shot "$EVIDENCE/chat-from-trip.png"
