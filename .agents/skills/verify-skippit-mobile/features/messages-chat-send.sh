# Open a conversation, send messages and receive the other participant's messages live over the chat connection.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/messages/[id].tsx src/components/messages/message-bubble.tsx src/hooks/use-chat.ts
# covers: /messages, /messages/[id]
# expects: the chat header shows the other participant's name (messages/[id].tsx: Conversation) -> Open conversation
# expects: opening a conversation loads its history from both participants, newest at the bottom (use-chat.ts: useChat, start, loadNewest) -> Open conversation
# expects: my messages show their time and text on the right, and only my newest shows its status (message-bubble.tsx: MessageBubble; messages/[id].tsx: ChatBox) -> Open conversation
# expects: the other participant's messages show their time and text on the left (message-bubble.tsx: MessageBubble) -> Open conversation
# expects: opening a conversation marks the other participant's messages read (use-chat.ts: start, markRead) -> Open conversation
# expects: Send stays disabled while the message is blank (messages/[id].tsx: ChatBox) -> Blank message
# expects: Send sends the typed text, empties the field and disables Send again (messages/[id].tsx: onSend; use-chat.ts: send) -> Send a message
# expects: a sent message is stored for the conversation with me as sender and status SENT, and shows once with its status (use-chat.ts: send, publish, onMessage) -> Send a message
# expects: a read receipt updates my message's status to Read without a reload (use-chat.ts: onUpdate) -> Read receipt
# expects: a message from the other participant appears live and is marked read, with no New messages button at the bottom (use-chat.ts: onMessage, markRead) -> Receive live
# expects: opening a conversation opens a chat connection, and leaving it closes it (use-chat.ts: connect, stop) -> Open conversation, Leave and reopen
# expects: reopening a conversation reloads its history, with messages that arrived meanwhile and no duplicates (use-chat.ts: start, loadNewest) -> Leave and reopen

s=verify-messages-chat-send
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
  skipper.sh delete "$s" > /dev/null || true
}

skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Client > /dev/null
conversation=$(booking.sh create "$s" --offset 5 --message "Hello from the client" | jq -er .conversationId)
chat.mjs "$client" "$conversation" "Can we sail at nine?" > /dev/null
chat.mjs "$owner" "$conversation" "See you on board" > /dev/null
owner_id=$(db.sh "select id from skp_user where email = '$owner'")
name=$(api.sh --as "$client" GET "/api/conversations/$conversation" | jq -er --argjson o "$owner_id" '[.participant1, .participant2][] | select(.id == $o) | .name')
newest_is() {
  test "$(db.sh "select m.content || '|' || u.email || '|' || m.status from msg_message m join skp_user u on u.id = m.sender_fk
    where m.conversation_fk = $conversation order by m.inserted_at desc limit 1")" = "$1"
}
top() { ui.sh wait "$1" | grep -o 'bounds=\[[0-9]*,[0-9]*' | cut -d, -f2; }
chat_logged() { fault.sh log | grep -q "GET /chat/native -> websocket $1"; }

step "Open conversation" "Log in and open the conversation from Messages; the header names the owner, both sides' messages show, only my newest says Sent, and the owner's reply is stored as READ."
app.sh reset
maestro.sh flow open-conversation <<EOF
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
fault.sh start
maestro.sh flow open-conversation-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Messages'
- tapOn:
    text: '$name, Unread'
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Hello from the client'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Can we sail at nine\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'See you on board'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 20000
EOF
ui.sh dump "$EVIDENCE/opened.xml"
test "$(grep -c 'text="Sent"' "$EVIDENCE/opened.xml")" = 1
test "$(top 'text=Hello from the client')" -lt "$(top 'text=See you on board')"
wait_for 10 newest_is "See you on board|$owner|READ"
chat_logged opened
maestro.sh flow open-conversation-3 <<EOF
- takeScreenshot: opened
EOF
mv "$VERIFY_DIR/opened.png" "$EVIDENCE/opened.png"

step "Blank message" "With nothing typed, Send is disabled."
maestro.sh flow blank-message <<EOF
- extendedWaitUntil:
    visible:
      text: 'Send'
      enabled: false
    timeout: 20000
EOF

step "Send a message" "Type a message and tap Send; it shows once with Sent, the field empties, Send is disabled again, and the message is stored as mine with status SENT."
maestro.sh flow send-a-message <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Is there parking at the marina?'
- extendedWaitUntil:
    visible:
      text: 'Send'
      enabled: true
    timeout: 20000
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
      text: 'Is there parking at the marina\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Send'
      enabled: false
    timeout: 20000
EOF
test "$(ui.sh text 'desc=Write a message')" = 'Write a message'
wait_for 10 newest_is "Is there parking at the marina?|$client|SENT"
ui.sh dump "$EVIDENCE/sent.xml"
test "$(grep -c 'text="Is there parking at the marina?"' "$EVIDENCE/sent.xml")" = 1
maestro.sh flow send-a-message-2 <<EOF
- takeScreenshot: sent
EOF
mv "$VERIFY_DIR/sent.png" "$EVIDENCE/sent.png"

step "Read receipt" "The owner opens the conversation; my message's status turns to Read without a reload."
api.sh --as "$owner" PUT "/api/conversations/$conversation/read" > /dev/null
maestro.sh flow read-receipt <<EOF
- extendedWaitUntil:
    visible:
      text: 'Read'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Sent'
    timeout: 20000
- takeScreenshot: read
EOF
mv "$VERIFY_DIR/read.png" "$EVIDENCE/read.png"

step "Receive live" "The owner sends a message; it appears at the bottom without a reload, with no New messages button, and is stored as READ."
chat.mjs "$owner" "$conversation" "Yes, right by the pier" > /dev/null
maestro.sh flow receive-live <<EOF
- extendedWaitUntil:
    visible:
      text: 'Yes, right by the pier'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'New messages'
    timeout: 20000
EOF
wait_for 10 newest_is "Yes, right by the pier|$owner|READ"
maestro.sh flow receive-live-2 <<EOF
- takeScreenshot: received
EOF
mv "$VERIFY_DIR/received.png" "$EVIDENCE/received.png"

step "Leave and reopen" "Go back, let the owner send a message meanwhile, and open the conversation again; the chat connection closed on leaving, and the new message shows once."
maestro.sh flow leave-and-reopen <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- back
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
EOF
wait_for 10 chat_logged closed
chat.mjs "$owner" "$conversation" "Parking is free" > /dev/null
maestro.sh flow leave-and-reopen-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^$name.*'
- extendedWaitUntil:
    visible:
      text: 'Parking is free'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Yes, right by the pier'
    timeout: 20000
EOF
ui.sh dump "$EVIDENCE/reopened.xml"
test "$(grep -c 'text="Yes, right by the pier"' "$EVIDENCE/reopened.xml")" = 1
test "$(grep -c 'text="Parking is free"' "$EVIDENCE/reopened.xml")" = 1
maestro.sh flow leave-and-reopen-3 <<EOF
- takeScreenshot: reopened
EOF
mv "$VERIFY_DIR/reopened.png" "$EVIDENCE/reopened.png"
