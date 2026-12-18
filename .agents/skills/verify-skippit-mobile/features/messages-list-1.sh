# See your conversations on the Messages tab, newest first, with who they are with, the booking, the last message and its unread state.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/messages.tsx src/components/messages/conversation-card.tsx src/actions/refresh.ts src/components/general/paged-list.tsx
# covers: /messages, /messages/[id]
# expects: Log in on Messages opens the login, and after it Messages shows your conversations (messages.tsx: MessagesScreen) -> Log in from Messages
# expects: an account with no conversation sees that conversations start when a booking is requested (paged-list.tsx: PagedList) -> Log in from Messages
# expects: a pull to refresh loads conversations that started meanwhile (paged-list.tsx: PagedList, refresh.ts: refreshConversations) -> Pull to refresh
# expects: a card shows the other participant's name, the last message, its time and the booked dates (conversation-card.tsx: ConversationCard) -> Pull to refresh
# expects: a card whose last message came from the other participant and is not read yet is marked Unread (conversation-card.tsx: ConversationCard) -> Pull to refresh
# expects: the newest conversation comes first (paged-list.tsx: PageItems) -> Pull to refresh
# expects: a card opens its conversation, and coming back shows it read, as the backend stored it (conversation-card.tsx: ConversationCard, refresh.ts: refreshConversations) -> Open and come back
# expects: a card whose last message is mine is not marked Unread (conversation-card.tsx: ConversationCard) -> Last message mine
# expects: the list loads ten conversations first and the next ten once its end is within half a screen, and stops after the last page (paged-list.tsx: PagedList, PageItems) -> Next page

s=verify-messages-list-1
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
maestro.sh flow signed-out <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: 'Log in to see your messages\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
- takeScreenshot: signed-out
EOF
mv "$VERIFY_DIR/signed-out.png" "$EVIDENCE/signed-out.png"

step "Log in from Messages" "Tap Log in and log in with an account that has no conversation; Messages says conversations start with a booking request."
maestro.sh flow log-in-from-messages <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Messages'
      selected: true
    timeout: 20000
- takeScreenshot: empty
EOF
mv "$VERIFY_DIR/empty.png" "$EVIDENCE/empty.png"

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
maestro.sh flow pull-to-refresh <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    timeout: 20000
- swipe:
    from:
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    direction: DOWN
    duration: 400
- extendedWaitUntil:
    visible:
      text: '$name, Unread'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'See you on board'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$time'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$dates'
    timeout: 20000
- takeScreenshot: unread
EOF
mv "$VERIFY_DIR/unread.png" "$EVIDENCE/unread.png"
ui.sh dump "$EVIDENCE/list.xml"
test "$(grep -o 'text="See you on board"\|text="Conversation 10, message 1"' "$EVIDENCE/list.xml" | head -1)" = 'text="See you on board"'
api.sh --as "$client" GET '/api/conversations?page=0' | jq -e --argjson id "$conversation" '.content[0].id == $id and .content[0].lastMessage.status == "SENT"' > /dev/null

step "Open and come back" "Open the unread card and go back; the card is no longer Unread and the owner's reply is stored as READ."
maestro.sh flow open-and-come-back <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$name, Unread'
- extendedWaitUntil:
    visible:
      text: 'See you on board'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Hello from the client'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'See you on board'
    timeout: 20000
EOF
test "$(db.sh "select status from msg_message where conversation_fk = $conversation order by inserted_at desc limit 1")" = READ
maestro.sh flow open-and-come-back-2 <<EOF
- takeScreenshot: read
EOF
mv "$VERIFY_DIR/read.png" "$EVIDENCE/read.png"

step "Last message mine" "Send a reply from the chat and go back; the card shows the reply and is not marked Unread."
maestro.sh flow last-message-mine <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$name'
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Thanks, see you'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Send'
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Thanks, see you'
    timeout: 20000
- takeScreenshot: mine
EOF
mv "$VERIFY_DIR/mine.png" "$EVIDENCE/mine.png"

step "Next page" "Fling to the end of the list; the eleventh, oldest conversation came with the second page and no third page was asked for."
maestro.sh flow next-page <<EOF
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Conversation 1, message 1'
    direction: DOWN
    timeout: 20000
EOF
fault.sh log > "$EVIDENCE/requests.txt"
grep -q 'GET /api/conversations?page=1' "$EVIDENCE/requests.txt"
test "$(grep -c 'GET /api/conversations?page=2' "$EVIDENCE/requests.txt")" = 0
maestro.sh flow next-page-2 <<EOF
- takeScreenshot: next-page
EOF
mv "$VERIFY_DIR/next-page.png" "$EVIDENCE/next-page.png"
