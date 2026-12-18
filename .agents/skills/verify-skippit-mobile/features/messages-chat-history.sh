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
maestro.sh flow open-at-the-bottom <<EOF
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
app.sh open "messages/$conversation"
maestro.sh flow open-at-the-bottom-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'History 21'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'History 20'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
EOF
test "$(top 'text=History 20')" -lt "$(top 'text=History 21')"
maestro.sh flow open-at-the-bottom-3 <<EOF
- extendedWaitUntil:
    notVisible:
      text: '^(Scroll to the latest message|Booking)\$'
    timeout: 20000
- takeScreenshot: bottom
EOF
mv "$VERIFY_DIR/bottom.png" "$EVIDENCE/bottom.png"

step "Scroll up" "Scroll up a few messages; the arrow shows."
maestro.sh flow scroll-up <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'History 13'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Scroll to the latest message'
    timeout: 20000
- takeScreenshot: arrow
EOF
mv "$VERIFY_DIR/arrow.png" "$EVIDENCE/arrow.png"

step "Use the arrow" "Tap the arrow; the chat is back at the newest message and the arrow hides."
maestro.sh flow use-the-arrow <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Scroll to the latest message'
- extendedWaitUntil:
    notVisible:
      text: 'Scroll to the latest message'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'History 21'
    timeout: 20000
EOF

step "Load older pages" "Scroll to the top; the two older pages load in order, and no further page is asked for."
for _ in 1 2 3; do adb shell input swipe 540 300 540 1500 100; done
maestro.sh flow load-older-pages <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'History 1'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'History 2'
    timeout: 20000
EOF
test "$(top 'text=History 1')" -lt "$(top 'text=History 2')"
test "$(older_pages)" = 2
maestro.sh flow load-older-pages-2 <<EOF
- takeScreenshot: top
EOF
mv "$VERIFY_DIR/top.png" "$EVIDENCE/top.png"

step "New message above" "While at the top, the owner sends a message; New messages shows in place of the arrow and the oldest messages stay where they were."
before=$(top 'text=History 2')
chat.mjs "$owner" "$conversation" "Fresh news" > /dev/null
maestro.sh flow new-message-above <<EOF
- extendedWaitUntil:
    visible:
      text: 'New messages'
    timeout: 20000
EOF
test "$(top 'text=History 2')" = "$before"
maestro.sh flow new-message-above-2 <<EOF
- extendedWaitUntil:
    notVisible:
      text: 'Scroll to the latest message'
    timeout: 20000
EOF
test "$(older_pages)" = 2
maestro.sh flow new-message-above-3 <<EOF
- takeScreenshot: new-messages
EOF
mv "$VERIFY_DIR/new-messages.png" "$EVIDENCE/new-messages.png"

step "Use the indicator" "Tap New messages; the chat shows the new message at the bottom and the button hides."
maestro.sh flow use-the-indicator <<EOF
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
      text: 'Fresh news'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '^(New messages|Scroll to the latest message)\$'
    timeout: 20000
EOF

step "Message at the bottom" "At the bottom, the owner sends another message; it shows with no button."
chat.mjs "$owner" "$conversation" "Another one" > /dev/null
maestro.sh flow message-at-the-bottom <<EOF
- extendedWaitUntil:
    visible:
      text: 'Another one'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '^(New messages|Scroll to the latest message)\$'
    timeout: 20000
EOF

step "Scroll back by hand" "Scroll up, let a message arrive, then fling back down by hand; New messages hides at the bottom."
maestro.sh flow scroll-back-by-hand <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'History 14'
    direction: UP
    timeout: 20000
EOF
chat.mjs "$owner" "$conversation" "Last one" > /dev/null
maestro.sh flow scroll-back-by-hand-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'New messages'
    timeout: 20000
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- extendedWaitUntil:
    visible:
      text: 'Last one'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '^(New messages|Scroll to the latest message)\$'
    timeout: 20000
- takeScreenshot: back-by-hand
EOF
mv "$VERIFY_DIR/back-by-hand.png" "$EVIDENCE/back-by-hand.png"
