# See your conversations on the Messages tab, newest first, with who they are with, the booking, the last message and its unread state.
# touches: src/app/(tabs)/messages.tsx src/components/messages/conversation-card.tsx src/hooks/use-conversations-page.ts
# covers: /messages, /messages/[id]
# expects: signed out, Messages asks to log in to see your messages (messages.tsx: MessagesScreen) -> Signed out
# expects: Log in on Messages opens the login, and after it Messages shows your conversations (messages.tsx: MessagesScreen) -> Log in from Messages
# expects: an account with no conversation sees that conversations start when a booking is requested (messages.tsx: ConversationsList) -> Log in from Messages
# expects: a pull to refresh loads conversations that started meanwhile (messages.tsx: ConversationsList, use-conversations-page.ts: refreshConversations) -> Pull to refresh
# expects: a card shows the other participant's name, the last message, its time and the booked dates (conversation-card.tsx: ConversationCard) -> Pull to refresh
# expects: a card whose last message came from the other participant and is not read yet is marked Unread (conversation-card.tsx: ConversationCard) -> Pull to refresh
# expects: the newest conversation comes first (messages.tsx: ConversationsPage) -> Pull to refresh
# expects: a card opens its conversation, and coming back shows it read, as the backend stored it (conversation-card.tsx: ConversationCard, use-conversations-page.ts: refreshConversations) -> Open and come back
# expects: a card whose last message is mine is not marked Unread (conversation-card.tsx: ConversationCard) -> Last message mine
# expects: the list loads ten conversations first and the next ten once its end is within half a screen, and stops after the last page (messages.tsx: ConversationsList, ConversationsPage) -> Next page

s=verify-messages-list
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  for id in ${older:-} ${conversation:-}; do conversation.sh delete "$id" || true; done
  skipper.sh delete "$s" > /dev/null || true
}

skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Client > /dev/null

step "Signed out" "Open Messages signed out; it asks to log in to see your messages."
app.sh reset
ui.sh tap 'desc=Messages'
ui.sh wait 'text=Log in to see your messages.' 'desc=Log in' > /dev/null
ui.sh shot "$EVIDENCE/signed-out.png"

step "Log in from Messages" "Tap Log in and log in with an account that has no conversation; Messages says conversations start with a booking request."
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=No messages yet. Conversations start when a booking is requested.' > /dev/null
test "$(ui.sh selected 'desc=Messages')" = true
ui.sh shot "$EVIDENCE/empty.png"

older=$(for n in $(seq 1 10); do
  id=$(conversation.sh create "$client" "$owner")
  conversation.sh messages "$id" "$owner" 1 "Conversation $n, message"
  echo "$id"
done)
booked=$(booking.sh create "$s" --offset 3 --message "Hello from the client")
conversation=$(jq -er .conversationId <<< "$booked")
chat.mjs "$owner" "$conversation" "See you on board" > /dev/null
owner_id=$(db.sh "select id from skp_user where email = '$owner'")
teaser=$(api.sh --as "$client" GET "/api/conversations/$conversation")
name=$(jq -er --argjson o "$owner_id" '[.participant1, .participant2][] | select(.id == $o) | .name' <<< "$teaser")
from=$(jq -er .booking.from <<< "$teaser") to=$(jq -er .booking.to <<< "$teaser")
dates="$(date -d "$from" +%d) - $(date -d "$to" '+%d %b'), ${to:0:4}"
[[ ${from:0:7} == "${to:0:7}" ]] || dates="$(date -d "$from" '+%d %b') - $(date -d "$to" '+%d %b'), ${to:0:4}"
time=$(adb shell "date -d @$(date -d "$(jq -er .lastMessage.insertedAt <<< "$teaser")" +%s) +%H:%M" | tr -d '\r')

step "Pull to refresh" "Pull Messages down after a booking started a conversation; it comes first, marked Unread, with the owner's name, the reply, its time and the booked dates."
fault.sh start
ui.sh swipe 'text=No messages yet. Conversations start when a booking is requested.' down
ui.sh wait "desc=$name, Unread" 'text=See you on board' "text=$time" "text=$dates" > /dev/null
ui.sh shot "$EVIDENCE/unread.png"
ui.sh dump "$EVIDENCE/list.xml"
test "$(grep -o 'text="See you on board"\|text="Conversation 10, message 1"' "$EVIDENCE/list.xml" | head -1)" = 'text="See you on board"'
api.sh --as "$client" GET '/api/conversations?page=0' | jq -e --argjson id "$conversation" '.content[0].id == $id and .content[0].lastMessage.status == "SENT"' > /dev/null

step "Open and come back" "Open the unread card and go back; the card is no longer Unread and the owner's reply is stored as READ."
ui.sh tap "desc=$name, Unread"
ui.sh wait 'text=See you on board' 'text=Hello from the client' 'desc=Write a message' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait "desc=$name" 'text=See you on board' > /dev/null
test "$(db.sh "select status from msg_message where conversation_fk = $conversation order by inserted_at desc limit 1")" = READ
ui.sh shot "$EVIDENCE/read.png"

step "Last message mine" "Send a reply from the chat and go back; the card shows the reply and is not marked Unread."
ui.sh tap "desc=$name"
ui.sh type 'desc=Write a message' 'Thanks, see you'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Sent' > /dev/null
ui.sh hide-keyboard
adb shell input keyevent KEYCODE_BACK
ui.sh wait "desc=$name" 'text=Thanks, see you' > /dev/null
ui.sh shot "$EVIDENCE/mine.png"

step "Next page" "Fling to the end of the list; the eleventh, oldest conversation came with the second page and no third page was asked for."
ui.sh fling 4
ui.sh scroll 'text=Conversation 1, message 1' 4
fault.sh log > "$EVIDENCE/requests.txt"
grep -q 'GET /api/conversations?page=1' "$EVIDENCE/requests.txt"
test "$(grep -c 'GET /api/conversations?page=2' "$EVIDENCE/requests.txt")" = 0
ui.sh shot "$EVIDENCE/next-page.png"
