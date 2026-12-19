# Recover a chat whose connection died without closing, keep the older pages scrolled back to across a reconnect, and show a message the connection missed when its push arrives.
# deadline: 240
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/hooks/use-chat.ts src/app/messages/[id].tsx src/push/notifications.ts
# covers: /messages/[id]
# expects: a message sent on a dead connection the app has not noticed brings the chat back once its echo is missing, and goes out once (use-chat.ts: publish, loadNewest, queue) -> Dead connection
# expects: a reconnect keeps the older messages scrolled back to without loading them again, and a message from meanwhile shows New messages (use-chat.ts: loadNewest; messages/[id].tsx: ChatBox) -> Older pages stay
# expects: a message push for the open chat shows no notification and reloads the chat, so a message the connection missed shows and is marked read (notifications.ts: setNotificationHandler, refreshFor; use-chat.ts: reloadOpenChat) -> Push for the open chat

s=verify-chat-dead
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  fault.sh stop
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 17 "Earlier"
logged() { fault.sh log | grep -q "$1"; }
registered() { test "$(push.sh devices "$client")" = "$PUSH_TOKEN"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e --arg c "$1" 'last.body == $c' > /dev/null; }
read_in_chat() { test "$(db.sh "select status from msg_message where conversation_fk = $conversation and content = '$1'")" = READ; }
newest_is() {
  test "$(db.sh "select m.content || '|' || u.email from msg_message m join skp_user u on u.id = m.sender_fk
    where m.conversation_fk = $conversation order by m.inserted_at desc limit 1")" = "$1"
}

step "Open" "Log in and open the conversation."
app.sh reset
maestro.sh flow open <<EOF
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
wait_for 10 registered
app.sh open "messages/$conversation"
maestro.sh flow open-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Earlier 17'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
EOF
wait_for 10 logged 'GET /chat/native -> websocket opened'

step "Dead connection" "While the connection silently drops what the app sends, write a message; it stays Sending, the missing echo makes the chat drop the connection and reconnect, and the message goes out once."
fault.sh start
fault.sh mute
maestro.sh flow dead-connection <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Lost on the way'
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
      text: 'Lost on the way'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sending'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 25000
EOF
logged 'GET /chat/native -> websocket opened'
wait_for 10 newest_is "Lost on the way|$client"
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Lost on the way'")" = 1

step "Older pages stay" "Scroll back to the oldest message, then lose the connection while the owner writes; after the reconnect the oldest message stays, New messages shows, and no older page is loaded again."
maestro.sh flow older-pages-stay <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Earlier 1'
    direction: UP
    timeout: 20000
EOF
fault.sh start GET /chat/native 503
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
chat.mjs "$owner" "$conversation" "Written while scrolled back" > /dev/null
maestro.sh flow older-pages-stay-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'New messages'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Earlier 1'
    timeout: 20000
EOF
logged 'GET /chat/native -> websocket opened'
test "$(fault.sh log | grep -c 'messages?cursor=')" = 0
maestro.sh flow older-pages-stay-3 <<EOF
- takeScreenshot: older-pages-stay
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'New messages'
- extendedWaitUntil:
    visible:
      text: 'Written while scrolled back'
    timeout: 20000
EOF
mv "$VERIFY_DIR/older-pages-stay.png" "$EVIDENCE/older-pages-stay.png"

step "Push for the open chat" "While the connection silently drops what the backend sends, the owner writes; delivering the backend's push shows no notification, and the chat shows the message and marks it read."
fault.sh start
fault.sh deafen
push.sh reset
chat.mjs "$owner" "$conversation" "Heard through the push" > /dev/null
wait_for 10 pushed "Heard through the push"
push.sh deliver "$PUSH_TOKEN" > /dev/null
maestro.sh flow push-for-the-open-chat <<EOF
- extendedWaitUntil:
    visible:
      text: 'Heard through the push'
    timeout: 20000
EOF
wait_for 10 read_in_chat 'Heard through the push'
test "$(adb shell dumpsys notification --noredact | grep -cF 'Heard through the push')" = 0
maestro.sh flow push-for-the-open-chat-2 <<EOF
- takeScreenshot: push-for-open-chat
EOF
mv "$VERIFY_DIR/push-for-open-chat.png" "$EVIDENCE/push-for-open-chat.png"
