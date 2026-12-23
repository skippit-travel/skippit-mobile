# A conversation signed out, unknown or another's, and when its loads fail: the conversation, the newest messages and an older page.
# deadline: 270
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/messages/[id].tsx src/hooks/use-chat.ts src/components/general/request-failed.tsx
# covers: /messages/[id]
# expects: signed out, a conversation link asks to log in, and after logging in shows that conversation (messages/[id].tsx: ConversationScreen) -> Signed out link
# expects: a conversation that does not exist or belongs to others says it could not be found (messages/[id].tsx: Conversation) -> Unknown conversation
# expects: when the conversation fails to load, Try again shows it (messages/[id].tsx: Conversation, request-failed.tsx: RequestFailed) -> Signed out link
# expects: when the newest messages fail to load, Try again shows them (messages/[id].tsx: ChatBox; use-chat.ts: loadNewest) -> History fails
# expects: Send does nothing until the newest messages have loaded, so nothing is sent out of sight (messages/[id].tsx: ChatBox) -> History fails
# expects: when an older page fails to load, the failure shows at the top, also after a reconnect, and Try again loads that page (messages/[id].tsx: ChatBox; use-chat.ts: loadNewest, loadOlder) -> Older page fails

s=verify-messages-chat-errors
client=$s-client@example.com
owner=$s-owner@example.com
other=$s-other@example.com
failed='Something went wrong\. Please try again\.'

cleanup() {
  fault.sh stop
  for id in ${conversation:-} ${foreign:-}; do conversation.sh delete "$id" || true; done
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
account.sh create "$other" user Verify Other > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 15 "Earlier"
foreign=$(conversation.sh create "$other" "$owner")
reloaded() { fault.sh log | grep -q "^GET /api/conversations/$conversation/messages -> 200"; }

step "Signed out link" "Open the conversation's link signed out; it asks to log in, and after logging in the conversation fails to load once and Try again shows it."
app.sh reset
app.sh open "messages/$conversation"
maestro.sh flow signed-out-link <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log in to see your messages\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
- takeScreenshot: signed-out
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
EOF
mv "$VERIFY_DIR/signed-out.png" "$EVIDENCE/signed-out.png"
fault.sh start GET "/api/conversations/$conversation" 500
maestro.sh flow signed-out-link-2 <<EOF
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
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: conversation-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Earlier 15'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
EOF
mv "$VERIFY_DIR/conversation-failed.png" "$EVIDENCE/conversation-failed.png"

step "Unknown conversation" "Open a conversation that does not exist, then one between other accounts; both say it could not be found."
app.sh open "messages/999999999"
maestro.sh flow unknown-conversation <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not find this conversation\\.'
    timeout: 20000
EOF
app.sh open "messages/$foreign"
maestro.sh flow unknown-conversation-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not find this conversation\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Write a message'
    timeout: 20000
- takeScreenshot: not-found
EOF
mv "$VERIFY_DIR/not-found.png" "$EVIDENCE/not-found.png"

step "History fails" "Reopen the app and the conversation while its messages fail to load, both on opening and on the chat connection's reload; the failure shows above the composer, Send keeps what was typed, and Try again shows the messages."
app.sh restart
# the older page's rule is set here: the list asks for that page as soon as the newest messages show
fault.sh start GET "/api/conversations/$conversation/messages" 500 GET "/api/conversations/$conversation/messages" 500 GET "/api/conversations/$conversation/messages?cursor=" 500
app.sh open "messages/$conversation"
maestro.sh flow history-fails <<EOF
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Too early'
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
      text: 'Too early'
    timeout: 20000
- takeScreenshot: history-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Earlier 15'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '$failed'
    timeout: 20000
EOF
mv "$VERIFY_DIR/history-failed.png" "$EVIDENCE/history-failed.png"
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Too early'")" = 0

step "Older page fails" "Scroll to the top, where the older page has failed once; the failure shows at the top and stays after the chat reconnects, and Try again shows the oldest message."
maestro.sh flow older-page-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$failed'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Earlier 6'
    timeout: 20000
- takeScreenshot: older-failed
EOF
mv "$VERIFY_DIR/older-failed.png" "$EVIDENCE/older-failed.png"
test "$(fault.sh log | grep -c 'messages?cursor=.* -> 500')" = 1
fault.sh start
fault.sh cut
wait_for 10 reloaded
maestro.sh flow older-page-fails-2 <<EOF
- scrollUntilVisible:
    element:
      text: '$failed'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
EOF
test "$(fault.sh log | grep -c 'messages?cursor=')" = 0
maestro.sh flow older-page-fails-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- scrollUntilVisible:
    element:
      text: 'Earlier 1'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '$failed'
    timeout: 20000
EOF
