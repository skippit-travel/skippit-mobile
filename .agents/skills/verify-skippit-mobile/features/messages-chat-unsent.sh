# Keep messages when the chat cannot connect: a failed first connect, a message sent offline, leaving the chat before it reconnects, a failed reload and a lost echo.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/hooks/use-chat.ts src/app/messages/[id].tsx
# covers: /messages/[id]
# expects: when the first connect fails, the chat reloads the newest messages once it connects, so a message sent meanwhile shows (use-chat.ts: onConnect, loadNewest) -> First connect fails
# expects: a message sent while disconnected shows Sending, is sent once the chat reconnects and then shows Sent, stored once (use-chat.ts: send, onConnect, publish) -> Send while disconnected
# expects: a message still Sending when I leave the chat stays, and is sent when I open the chat again (use-chat.ts: stop, start, onConnect) -> Leave before it is sent
# expects: when the reload after a reconnect fails, the failure shows above the composer and Try again reloads (messages/[id].tsx: ChatBox; use-chat.ts: loadNewest) -> Reload fails
# expects: a message saved without an echo is not sent again after a reconnect, also when newer messages push it out of the newest page (use-chat.ts: loadNewest) -> Echo lost

s=verify-messages-chat-unsent
client=$s-client@example.com
owner=$s-owner@example.com
failed='text=Something went wrong. Please try again.'

cleanup() {
  fault.sh stop
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 1 "Welcome aboard"
logged() { fault.sh log | grep -q "$1"; }
stored_once() { test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = '$1'")" = 1; }

step "First connect fails" "Open the chat while its first two connects are refused, and let the owner write meanwhile; once the chat connects, the owner's message shows."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
fault.sh start GET /chat/native 503 GET /chat/native 503
app.sh open "messages/$conversation"
ui.sh wait 'text=Welcome aboard 1' > /dev/null
chat.mjs "$owner" "$conversation" "Written before you connected" > /dev/null
ui.sh wait 'text=Written before you connected' > /dev/null
logged 'GET /chat/native -> websocket opened'

step "Send while disconnected" "Type a message, cut the connection while three reconnects are refused and send it; it shows Sending, then Sent once the chat is back, and is stored once."
ui.sh type 'desc=Write a message' 'Sent from a tunnel'
fault.sh start GET /chat/native 503 GET /chat/native 503 GET /chat/native 503
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Sent from a tunnel' 'text=Sending' > /dev/null
ui.sh shot "$EVIDENCE/sending.png"
ui.sh wait 'text=Sent' > /dev/null
wait_for 10 stored_once 'Sent from a tunnel'

step "Leave before it is sent" "Send a message while every reconnect is refused and leave the chat; reopening it once the network is back sends the message, stored once."
fault.sh start GET /chat/native 503 GET /chat/native 503 GET /chat/native 503 GET /chat/native 503 GET /chat/native 503 GET /chat/native 503
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
ui.sh type 'desc=Write a message' 'Sent after leaving'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Sending' > /dev/null
ui.sh hide-keyboard
adb shell input keyevent KEYCODE_BACK
ui.sh gone 'desc=Write a message' > /dev/null
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Sent after leaving'")" = 0
fault.sh stop
app.sh open "messages/$conversation"
ui.sh wait 'text=Sent after leaving' 'text=Sent' > /dev/null
wait_for 10 stored_once 'Sent after leaving'
ui.sh shot "$EVIDENCE/sent-after-leaving.png"

step "Reload fails" "Cut the connection while the reload after the reconnect fails once; the failure shows above the composer, and Try again removes it."
fault.sh start GET "/api/conversations/$conversation/messages" 500
fault.sh cut
ui.sh wait "$failed" 'text=Try again' 'desc=Write a message' 'text=Sent after leaving' > /dev/null
test "$(ui.sh wait 'text=Try again' | grep -o 'bounds=\[[0-9]*,[0-9]*' | cut -d, -f2)" -gt 1000
ui.sh shot "$EVIDENCE/reload-failed.png"
ui.sh tap 'text=Try again'
ui.sh gone "$failed" > /dev/null

step "Echo lost" "Send a message whose echo never arrives, let the owner's next ten messages push it out of the newest page, and cut the connection; after the reconnect it is not sent again."
fault.sh start
fault.sh deafen
ui.sh type 'desc=Write a message' 'Saved without an echo'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Saved without an echo' 'text=Sending' > /dev/null
wait_for 10 stored_once 'Saved without an echo'
db.sh "insert into msg_message (id, conversation_fk, sender_fk, content, status, inserted_at)
  select nextval('msg_message_seq'), $conversation, (select id from skp_user where email = '$owner'), 'Later ' || n, 'SENT', m.inserted_at + n * interval '1 millisecond'
  from generate_series(1, 10) n, msg_message m where m.conversation_fk = $conversation and m.content = 'Saved without an echo'" > /dev/null
fault.sh cut
ui.sh wait 'text=Later 10' > /dev/null
ui.sh gone 'text=Sending' > /dev/null
stored_once 'Saved without an echo'
ui.sh shot "$EVIDENCE/echo-lost.png"
