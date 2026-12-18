# A conversation signed out, unknown or another's, and when its loads fail: the conversation, the newest messages and an older page.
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
failed='text=Something went wrong. Please try again.'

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
ui.sh wait 'text=Log in to see your messages.' 'desc=Log in' > /dev/null
ui.sh shot "$EVIDENCE/signed-out.png"
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
fault.sh start GET "/api/conversations/$conversation" 500
ui.sh tap 'desc=Log in'
ui.sh wait "$failed" 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/conversation-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=Earlier 15' 'desc=Write a message' > /dev/null

step "Unknown conversation" "Open a conversation that does not exist, then one between other accounts; both say it could not be found."
app.sh open "messages/999999999"
ui.sh wait 'text=We could not find this conversation.' > /dev/null
app.sh open "messages/$foreign"
ui.sh wait 'text=We could not find this conversation.' > /dev/null
ui.sh gone 'desc=Write a message' > /dev/null
ui.sh shot "$EVIDENCE/not-found.png"

step "History fails" "Reopen the app and the conversation while its messages fail to load, both on opening and on the chat connection's reload; the failure shows above the composer, Send keeps what was typed, and Try again shows the messages."
app.sh restart
fault.sh start GET "/api/conversations/$conversation/messages" 500 GET "/api/conversations/$conversation/messages" 500
app.sh open "messages/$conversation"
ui.sh wait "$failed" 'text=Try again' 'desc=Write a message' > /dev/null
ui.sh type 'desc=Write a message' 'Too early'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Too early' > /dev/null
ui.sh shot "$EVIDENCE/history-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=Earlier 15' > /dev/null
ui.sh gone "$failed" > /dev/null
test "$(db.sh "select count(*) from msg_message where conversation_fk = $conversation and content = 'Too early'")" = 0

step "Older page fails" "Scroll to the top while the older page fails once; the failure shows at the top and stays after the chat reconnects, and Try again shows the oldest message."
fault.sh start GET "/api/conversations/$conversation/messages?cursor=" 500
ui.sh scroll 'text=Try again' 8 up
ui.sh wait "$failed" 'text=Earlier 6' > /dev/null
ui.sh shot "$EVIDENCE/older-failed.png"
fault.sh start
fault.sh cut
wait_for 10 reloaded
ui.sh wait "$failed" 'text=Try again' > /dev/null
test "$(fault.sh log | grep -c 'messages?cursor=')" = 0
ui.sh tap 'text=Try again'
ui.sh scroll 'text=Earlier 1' 6 up
ui.sh gone "$failed" > /dev/null
