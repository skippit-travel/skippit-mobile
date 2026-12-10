# Keep a chat live through a lost connection, the app going to the background, an expired session, a refused token and a dead connection.
# touches: src/hooks/use-chat.ts src/auth/auth-store.ts
# covers: /messages/[id]
# expects: a lost chat connection reconnects on its own, also after a refused attempt, and reloads the newest messages, so a message sent meanwhile shows (use-chat.ts: connect, onConnect, loadNewest) -> Lost connection
# expects: the chat closes its connection in the background and reconnects in the foreground, with messages from meanwhile (use-chat.ts: pause, resume) -> Background and back
# expects: a reconnect after the access token expired refreshes it first (use-chat.ts: connect; auth-store.ts: getAccessToken) -> Expired session
# expects: a chat connection refused for its token refreshes the token and reconnects (use-chat.ts: connect; auth-store.ts: refreshRejectedToken) -> Refused token
# expects: a message sent on a dead connection the app has not noticed goes out again, once, after the reconnect (use-chat.ts: loadNewest, queue) -> Dead connection
# expects: a reconnect keeps the older messages scrolled back to without loading them again, and a message from meanwhile shows New messages (use-chat.ts: loadNewest) -> Older pages stay

s=verify-messages-chat-reconnect
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  fault.sh stop
  clock.sh reset
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 13 "Earlier"
conversation.sh messages "$conversation" "$owner" 1 "Welcome aboard"
logged() { fault.sh log | grep -q "$1"; }
chat_events() { fault.sh log | grep -E '^GET /chat/native|/authentication/refresh' | sed 's/ (answered by the proxy)//' | paste -sd '|'; }
newest_is() {
  test "$(db.sh "select m.content || '|' || u.email from msg_message m join skp_user u on u.id = m.sender_fk
    where m.conversation_fk = $conversation order by m.inserted_at desc limit 1")" = "$1"
}

step "Lost connection" "In the open chat, cut the connection while the first reconnect is refused, and let the owner write meanwhile; the chat reconnects on its own and shows the owner's message."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "messages/$conversation"
ui.sh wait 'text=Welcome aboard 1' 'desc=Write a message' > /dev/null
wait_for 10 newest_is "Welcome aboard 1|$owner"
fault.sh start GET /chat/native 503
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
chat.mjs "$owner" "$conversation" "Written while you were away" > /dev/null
ui.sh wait 'text=Written while you were away' > /dev/null
test "$(chat_events)" = 'GET /chat/native -> websocket closed|GET /chat/native -> 503|GET /chat/native -> websocket opened'
ui.sh shot "$EVIDENCE/reconnected.png"

step "Background and back" "Send the app to the background, let the owner write, and bring it back; the chat closed its connection meanwhile and shows the owner's message."
fault.sh start
adb shell input keyevent KEYCODE_HOME
wait_for 10 logged 'GET /chat/native -> websocket closed'
chat.mjs "$owner" "$conversation" "Written while in the background" > /dev/null
adb shell monkey -p gr.skippit.app -c android.intent.category.LAUNCHER 1 > /dev/null
ui.sh wait 'text=Written while in the background' > /dev/null
test "$(chat_events)" = 'GET /chat/native -> websocket closed|GET /chat/native -> websocket opened'

step "Expired session" "Move the clock past the access token's expiry and cut the connection; the chat refreshes the token before it reconnects."
clock.sh ahead 660
fault.sh start
fault.sh cut
wait_for 20 logged 'GET /chat/native -> websocket opened'
test "$(chat_events | cut -d '|' -f 1-3)" = 'GET /chat/native -> websocket closed|POST /authentication/refresh -> 200|GET /chat/native -> websocket opened'
chat.mjs "$owner" "$conversation" "After the refresh" > /dev/null
ui.sh wait 'text=After the refresh' > /dev/null
clock.sh reset

step "Refused token" "Cut the connection while the next connect is refused for its token; the chat refreshes the token and reconnects."
fault.sh start GET /chat/native stomp-error
fault.sh cut
wait_for 20 logged 'GET /chat/native -> websocket opened'
test "$(chat_events)" = 'GET /chat/native -> websocket closed|GET /chat/native -> STOMP ERROR|POST /authentication/refresh -> 200|GET /chat/native -> websocket opened'
chat.mjs "$owner" "$conversation" "After the refused token" > /dev/null
ui.sh wait 'text=After the refused token' > /dev/null
ui.sh shot "$EVIDENCE/after-refused.png"

step "Dead connection" "While the connection silently drops what the app sends, write a message; it stays Sending, and after the connection is cut and back it goes out once."
fault.sh start
fault.sh mute
ui.sh type 'desc=Write a message' 'Lost on the way'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Lost on the way' 'text=Sending' > /dev/null
fault.sh cut
ui.sh wait 'text=Sent' > /dev/null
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
