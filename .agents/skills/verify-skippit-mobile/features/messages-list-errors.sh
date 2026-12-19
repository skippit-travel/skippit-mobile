# The Messages tab when the backend fails: a failed first load, a failed refresh of the empty and the full list, and a failed next page.
# deadline: 400
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/messages.tsx src/components/general/request-failed.tsx src/components/general/paged-list.tsx
# covers: /messages
# expects: when the conversations fail to load, Try again loads them (paged-list.tsx: PagedList, request-failed.tsx: RequestFailed) -> List load fails
# expects: a pull to refresh of the empty list that fails says so above the empty text, and Try again removes the failure (paged-list.tsx: PagedList) -> Empty refresh fails
# expects: a pull to refresh that fails keeps the conversations and says so above them, and Try again loads them (paged-list.tsx: PagedList) -> List refresh fails
# expects: when the next page fails to load, the failure shows at the end of the list and Try again loads that page (paged-list.tsx: PageItems) -> Next page fails

s=verify-messages-list-errors
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  fault.sh stop
  for id in ${conversations:-}; do conversation.sh delete "$id" || true; done
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null

step "List load fails" "Log in and open Messages while the conversations fail to load once; the failure shows, and Try again shows the empty list."
app.sh reset
maestro.sh flow list-load-fails <<EOF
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
fault.sh start GET /api/conversations 500
maestro.sh flow list-load-fails-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: load-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
EOF
mv "$VERIFY_DIR/load-failed.png" "$EVIDENCE/load-failed.png"

step "Empty refresh fails" "Pull the empty list down while the conversations fail to load once; the failure shows above the empty text, and Try again removes it."
fault.sh start GET /api/conversations 500
maestro.sh flow empty-refresh-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- swipe:
    from:
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    direction: DOWN
    duration: 400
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
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    timeout: 20000
- takeScreenshot: empty-refresh-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    notVisible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
EOF
mv "$VERIFY_DIR/empty-refresh-failed.png" "$EVIDENCE/empty-refresh-failed.png"

conversations=$(for n in $(seq 1 11); do
  id=$(conversation.sh create "$client" "$owner")
  conversation.sh messages "$id" "$owner" 1 "Conversation $n, message"
  echo "$id"
done)

step "Next page fails" "With eleven conversations started, pull the list down while the second page fails once; the failure shows at the end of the list, and Try again shows the oldest conversation."
fault.sh start GET '/api/conversations?page=1' 500
maestro.sh flow next-page-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- swipe:
    from:
      text: 'No messages yet\\. Conversations start when a booking is requested\\.'
    direction: DOWN
    duration: 400
- extendedWaitUntil:
    visible:
      text: 'Conversation 11, message 1'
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
- scrollUntilVisible:
    element:
      text: 'Try again'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: page-failed
- tapOn:
    text: 'Try again'
- scrollUntilVisible:
    element:
      text: 'Conversation 1, message 1'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
EOF
mv "$VERIFY_DIR/page-failed.png" "$EVIDENCE/page-failed.png"

step "List refresh fails" "Back at the top, pull down while the first page fails once; the conversations stay with the failure above them, and Try again removes it."
maestro.sh flow list-refresh-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Conversation 11, message 1'
    direction: UP
    timeout: 20000
EOF
fault.sh start GET '/api/conversations?page=0' 500
maestro.sh flow list-refresh-fails-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Conversation 11, message 1'
    timeout: 20000
- swipe:
    from:
      text: 'Conversation 11, message 1'
    direction: DOWN
    duration: 400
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
      text: 'Conversation 11, message 1'
    timeout: 20000
- takeScreenshot: refresh-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    notVisible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Conversation 11, message 1'
    timeout: 20000
EOF
mv "$VERIFY_DIR/refresh-failed.png" "$EVIDENCE/refresh-failed.png"
