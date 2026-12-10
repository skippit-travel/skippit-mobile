# Keep a chat live through a lost connection, the app going to the background, an expired session and a refused token.
# touches: src/hooks/use-chat.ts src/auth/auth-store.ts
# covers: /messages/[id]
# expects: a lost chat connection reconnects on its own, also after a refused attempt, and reloads the newest messages, so a message sent meanwhile shows (use-chat.ts: connect, onConnect, loadNewest) -> Lost connection
# expects: a message sent while disconnected shows Sending, is sent once the chat reconnects and then shows Sent (use-chat.ts: send, onConnect, publish) -> Send while disconnected
# expects: the chat closes its connection in the background and reconnects in the foreground, with messages from meanwhile (use-chat.ts: pause, resume) -> Background and back
# expects: a reconnect after the access token expired refreshes it first (use-chat.ts: connect; auth-store.ts: getAccessToken) -> Expired session
# expects: a chat connection refused for its token refreshes the token and reconnects (use-chat.ts: connect; auth-store.ts: refreshRejectedToken) -> Refused token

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

step "Send while disconnected" "Type a message, cut the connection while three reconnects are refused and send it; it shows Sending, then Sent once the chat is back, and is stored once."
ui.sh type 'desc=Write a message' 'Sent from a tunnel'
fault.sh start GET /chat/native 503 GET /chat/native 503 GET /chat/native 503
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Sent from a tunnel' 'text=Sending' > /dev/null
ui.sh shot "$EVIDENCE/sending.png"
ui.sh wait 'text=Sent' > /dev/null
wait_for 10 newest_is "Sent from a tunnel|$client"
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Sent from a tunnel'")" = 1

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
