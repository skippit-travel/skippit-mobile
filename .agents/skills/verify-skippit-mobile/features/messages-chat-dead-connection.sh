# Recover a chat whose connection died without closing, keep the older pages scrolled back to across a reconnect, and show a message the connection missed when its push arrives.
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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
wait_for 10 registered
app.sh open "messages/$conversation"
ui.sh wait 'text=Earlier 17' 'desc=Write a message' > /dev/null
wait_for 10 logged 'GET /chat/native -> websocket opened'

step "Dead connection" "While the connection silently drops what the app sends, write a message; it stays Sending, the missing echo makes the chat drop the connection and reconnect, and the message goes out once."
fault.sh start
fault.sh mute
ui.sh type 'desc=Write a message' 'Lost on the way'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Lost on the way' 'text=Sending' > /dev/null
ui.sh wait 'text=Sent' 25 > /dev/null
logged 'GET /chat/native -> websocket opened'
wait_for 10 newest_is "Lost on the way|$client"
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Lost on the way'")" = 1

step "Older pages stay" "Scroll back to the oldest message, then lose the connection while the owner writes; after the reconnect the oldest message stays, New messages shows, and no older page is loaded again."
ui.sh scroll 'text=Earlier 1' 10 up
fault.sh start GET /chat/native 503
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
chat.mjs "$owner" "$conversation" "Written while scrolled back" > /dev/null
ui.sh wait 'desc=New messages' 'text=Earlier 1' > /dev/null
logged 'GET /chat/native -> websocket opened'
test "$(fault.sh log | grep -c 'messages?cursor=')" = 0
ui.sh shot "$EVIDENCE/older-pages-stay.png"
ui.sh tap 'desc=New messages'
ui.sh wait 'text=Written while scrolled back' > /dev/null

step "Push for the open chat" "While the connection silently drops what the backend sends, the owner writes; delivering the backend's push shows no notification, and the chat shows the message and marks it read."
fault.sh start
fault.sh deafen
push.sh reset
chat.mjs "$owner" "$conversation" "Heard through the push" > /dev/null
wait_for 10 pushed "Heard through the push"
push.sh deliver "$PUSH_TOKEN" > /dev/null
ui.sh wait 'text=Heard through the push' > /dev/null
wait_for 10 read_in_chat 'Heard through the push'
test "$(adb shell dumpsys notification --noredact | grep -cF 'Heard through the push')" = 0
ui.sh shot "$EVIDENCE/push-for-open-chat.png"
