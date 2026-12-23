# Keep messages when the chat cannot connect: a failed first connect, a message sent offline, leaving the chat before it reconnects, a failed reload and a lost echo.
# deadline: 400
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

cleanup() {
  fault.sh stop
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 1 "Welcome aboard"
logged() { fault.sh log | grep -q "$1"; }
refuse_chat() {
  local rules=()
  for _ in {1..60}; do rules+=(GET /chat/native 503); done
  fault.sh start "${rules[@]}"
}
stored_once() { test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = '$1'")" = 1; }

step "First connect fails" "Open the chat while its first two connects are refused, and let the owner write meanwhile; once the chat connects, the owner's message shows."
app.sh reset
maestro.sh flow first-connect-fails <<EOF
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
fault.sh start GET /chat/native 503 GET /chat/native 503
app.sh open "messages/$conversation"
maestro.sh flow first-connect-fails-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Welcome aboard 1'
    timeout: 20000
EOF
chat.mjs "$owner" "$conversation" "Written before you connected" > /dev/null
maestro.sh flow first-connect-fails-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Written before you connected'
    timeout: 20000
EOF
logged 'GET /chat/native -> websocket opened'

step "Send while disconnected" "Type a message, cut the connection while reconnects are refused and send it; it shows Sending, then Sent once the chat is back, and is stored once."
maestro.sh flow send-while-disconnected <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Sent from a tunnel'
EOF
refuse_chat
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
maestro.sh flow send-while-disconnected-2 <<EOF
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
      text: 'Sent from a tunnel'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sending'
    timeout: 20000
- takeScreenshot: sending
EOF
fault.sh stop
maestro.sh flow send-while-disconnected-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 20000
EOF
mv "$VERIFY_DIR/sending.png" "$EVIDENCE/sending.png"
wait_for 10 stored_once 'Sent from a tunnel'

step "Leave before it is sent" "Send a message while every reconnect is refused and leave the chat; reopening it once the network is back sends the message, stored once."
maestro.sh flow leave-before-it-is-sent <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Sent after leaving'
EOF
refuse_chat
fault.sh cut
wait_for 10 logged 'GET /chat/native -> 503'
maestro.sh flow leave-before-it-is-sent-4 <<EOF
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
      text: 'Sending'
    timeout: 20000
- back
- extendedWaitUntil:
    notVisible:
      text: 'Write a message'
    timeout: 20000
EOF
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Sent after leaving'")" = 0
fault.sh stop
app.sh open "messages/$conversation"
maestro.sh flow leave-before-it-is-sent-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Sent after leaving'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 20000
- takeScreenshot: sent-after-leaving
EOF
wait_for 10 stored_once 'Sent after leaving'
mv "$VERIFY_DIR/sent-after-leaving.png" "$EVIDENCE/sent-after-leaving.png"

step "Reload fails" "Cut the connection while the reload after the reconnect fails once; the failure shows above the composer, and Try again removes it."
fault.sh start GET "/api/conversations/$conversation/messages" 500
fault.sh cut
maestro.sh flow reload-fails <<EOF
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sent after leaving'
    timeout: 20000
EOF
test "$(ui.sh bounds 'text=Try again' | cut -d, -f2)" -gt 1000
maestro.sh flow reload-fails-2 <<EOF
- takeScreenshot: reload-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    notVisible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
EOF
mv "$VERIFY_DIR/reload-failed.png" "$EVIDENCE/reload-failed.png"

step "Echo lost" "Send a message whose echo never arrives, let the owner's next ten messages push it out of the newest page, and cut the connection; after the reconnect it is not sent again."
fault.sh start
fault.sh cut
# not "websocket opened": the proxy logs it before the backend's answer reaches the app, and the app reloads only once connected
wait_for 20 logged "GET /api/conversations/$conversation/messages -> 200"
maestro.sh flow echo-lost <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Saved without an echo'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
EOF
# typed first: the app drops a connection that has been silent for 20 s, the backend's heartbeats included
fault.sh deafen
# refused from before the send: the missing echo makes the chat reconnect, which must not load the message before the later ones exist
refuse_chat
maestro.sh flow echo-lost-send <<EOF
- tapOn:
    text: 'Send'
- extendedWaitUntil:
    visible:
      text: 'Sending'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Saved without an echo'
    timeout: 20000
EOF
wait_for 10 stored_once 'Saved without an echo'
db.sh "insert into msg_message (id, conversation_fk, sender_fk, content, status, inserted_at)
  select nextval('msg_message_seq'), $conversation, (select id from skp_user where email = '$owner'), 'Later ' || n, 'SENT', m.inserted_at + n * interval '1 millisecond'
  from generate_series(1, 10) n, msg_message m where m.conversation_fk = $conversation and m.content = 'Saved without an echo'" > /dev/null
fault.sh cut
fault.sh stop
maestro.sh flow echo-lost-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Later 10'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Sending'
    timeout: 20000
- takeScreenshot: echo-lost
EOF
stored_once 'Saved without an echo'
mv "$VERIFY_DIR/echo-lost.png" "$EVIDENCE/echo-lost.png"
