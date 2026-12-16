# Page back through a long chat history and use the scroll-to-latest arrow and the New messages button.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/messages/[id].tsx src/hooks/use-chat.ts
# covers: /messages/[id]
# expects: opening a conversation shows its newest ten messages at the bottom, with no arrow (use-chat.ts: loadNewest; messages/[id].tsx: ChatBox) -> Open at the bottom
# expects: a conversation without a booking has no Booking button (messages/[id].tsx: Conversation) -> Open at the bottom
# expects: scrolling up shows the arrow (messages/[id].tsx: ChatBox) -> Scroll up
# expects: the arrow scrolls the chat to the latest message and hides again (messages/[id].tsx: scrollToBottom) -> Use the arrow
# expects: reaching the top loads the older pages one after another and puts them above in order, and no page is asked for after the last (use-chat.ts: loadOlder) -> Load older pages
# expects: a message that arrives while the chat is scrolled up shows New messages in place of the arrow and leaves the messages being read in place (use-chat.ts: onMessage; messages/[id].tsx: ChatBox) -> New message above
# expects: New messages scrolls to the latest message and hides (messages/[id].tsx: scrollToBottom) -> Use the indicator
# expects: a message that arrives at the bottom shows no button (use-chat.ts: onMessage) -> Message at the bottom
# expects: scrolling back to the bottom by hand hides New messages (messages/[id].tsx: ChatBox) -> Scroll back by hand

s=verify-messages-chat-history
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  fault.sh stop
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 21 "History"
top() { ui.sh wait "$1" | grep -o 'bounds=\[[0-9]*,[0-9]*' | cut -d, -f2; }
older_pages() { fault.sh log | grep -c "GET /api/conversations/$conversation/messages?cursor=" || true; }

step "Open at the bottom" "Log in and open the conversation; the newest messages show at the bottom, older ones are not loaded, and there is no arrow and no Booking button."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
fault.sh start
app.sh open "messages/$conversation"
ui.sh wait 'text=History 21' 'text=History 20' 'desc=Write a message' > /dev/null
test "$(top 'text=History 20')" -lt "$(top 'text=History 21')"
ui.sh gone 'desc~=^(Scroll to the latest message|Booking)$' > /dev/null
ui.sh shot "$EVIDENCE/bottom.png"

step "Scroll up" "Scroll up a few messages; the arrow shows."
ui.sh scroll 'text=History 13' 4 up
ui.sh wait 'desc=Scroll to the latest message' > /dev/null
ui.sh shot "$EVIDENCE/arrow.png"

step "Use the arrow" "Tap the arrow; the chat is back at the newest message and the arrow hides."
ui.sh tap 'desc=Scroll to the latest message'
ui.sh gone 'desc=Scroll to the latest message' > /dev/null
ui.sh wait 'text=History 21' > /dev/null

step "Load older pages" "Scroll to the top; the two older pages load in order, and no further page is asked for."
for _ in 1 2 3; do adb shell input swipe 540 300 540 1500 100; done
ui.sh scroll 'text=History 1' 8 up
ui.sh wait 'text=History 2' > /dev/null
test "$(top 'text=History 1')" -lt "$(top 'text=History 2')"
test "$(older_pages)" = 2
ui.sh shot "$EVIDENCE/top.png"

step "New message above" "While at the top, the owner sends a message; New messages shows in place of the arrow and the oldest messages stay where they were."
before=$(top 'text=History 2')
chat.mjs "$owner" "$conversation" "Fresh news" > /dev/null
ui.sh wait 'desc=New messages' > /dev/null
test "$(top 'text=History 2')" = "$before"
ui.sh gone 'desc=Scroll to the latest message' > /dev/null
test "$(older_pages)" = 2
ui.sh shot "$EVIDENCE/new-messages.png"

step "Use the indicator" "Tap New messages; the chat shows the new message at the bottom and the button hides."
ui.sh tap 'desc=New messages'
ui.sh wait 'text=Fresh news' > /dev/null
ui.sh gone 'desc~=^(New messages|Scroll to the latest message)$' > /dev/null

step "Message at the bottom" "At the bottom, the owner sends another message; it shows with no button."
chat.mjs "$owner" "$conversation" "Another one" > /dev/null
ui.sh wait 'text=Another one' > /dev/null
ui.sh gone 'desc~=^(New messages|Scroll to the latest message)$' > /dev/null

step "Scroll back by hand" "Scroll up, let a message arrive, then fling back down by hand; New messages hides at the bottom."
ui.sh scroll 'text=History 14' 4 up
chat.mjs "$owner" "$conversation" "Last one" > /dev/null
ui.sh wait 'desc=New messages' > /dev/null
ui.sh fling 4
ui.sh wait 'text=Last one' > /dev/null
ui.sh gone 'desc~=^(New messages|Scroll to the latest message)$' > /dev/null
ui.sh shot "$EVIDENCE/back-by-hand.png"
