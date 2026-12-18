# A listing's owner reads and answers a guest's booking conversation on the same Messages screens.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/messages.tsx src/components/messages/conversation-card.tsx src/app/messages/[id].tsx src/components/general/avatar.tsx src/hooks/use-chat.ts
# covers: /messages, /messages/[id]
# expects: an owner's card shows the guest's initial in place of a photo, the guest's name, the guest's message and the booked dates (conversation-card.tsx: ConversationCard, avatar.tsx: Avatar) -> Owner's list
# expects: the owner's chat names the guest and shows the guest's messages on the left with their initial (messages/[id].tsx: Conversation; avatar.tsx: Avatar) -> Owner's chat
# expects: the owner's reply is stored as the owner's message (messages/[id].tsx: onSend) -> Owner's chat
# expects: a chat scrolled back, covered by another screen and shown again keeps its place, and a message that arrives then shows New messages (messages/[id].tsx: ChatBox) -> Back to a scrolled-back chat

s=verify-messages-owner
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
  skipper.sh delete "$s" > /dev/null || true
}

skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Guest > /dev/null
booked=$(booking.sh create "$s" --offset 9 --message "Do you have life jackets?")
booking=$(jq -er .bookingId <<< "$booked")
conversation=$(jq -er .conversationId <<< "$booked")
conversation.sh messages "$conversation" "$client" 12 "Earlier question"
guest=$(db.sh "select id from skp_user where email = '$client'")
name=$(api.sh --as "$owner" GET "/api/conversations/$conversation" | jq -er --argjson g "$guest" '[.participant1, .participant2][] | select(.id == $g) | .name')

reply_from_owner() {
  test "$(db.sh "select u.email from msg_message m join skp_user u on u.id = m.sender_fk
    where m.conversation_fk = $conversation and m.content = 'Yes, for everyone'")" = "$owner"
}

step "Owner's list" "Log in as the owner and open Messages; the card shows the guest's initial, name and message, marked Unread."
app.sh reset
maestro.sh flow owner-s-list <<EOF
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
- inputText: '$owner'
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
- tapOn:
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: '$name, Unread'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '${name:0:1}'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Do you have life jackets\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^[0-9]{2} - [0-9]{2} [A-Z][a-z]{2}, [0-9]{4}\$'
    timeout: 20000
- takeScreenshot: owner-list
EOF
mv "$VERIFY_DIR/owner-list.png" "$EVIDENCE/owner-list.png"

step "Owner's chat" "Open the conversation and reply; the header names the guest, the guest's message shows with their initial, and the reply is stored as the owner's."
maestro.sh flow owner-s-chat <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$name, Unread'
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Do you have life jackets\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '${name:0:1}'
    timeout: 20000
- tapOn:
    text: 'Write a message'
- eraseText: 50
- inputText: 'Yes, for everyone'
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
      text: 'Yes, for everyone'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sent'
    timeout: 20000
EOF
wait_for 10 reply_from_owner
maestro.sh flow owner-s-chat-2 <<EOF
- takeScreenshot: owner-chat
EOF
mv "$VERIFY_DIR/owner-chat.png" "$EVIDENCE/owner-chat.png"

step "Back to a scrolled-back chat" "Scroll back, open another screen over the chat and come back, then the guest writes; the chat is still scrolled back and New messages shows."
maestro.sh flow back-to-a-scrolled-back-chat <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Earlier question 1'
    direction: UP
    timeout: 20000
EOF
app.sh open settings/password
maestro.sh flow back-to-a-scrolled-back-chat-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Current password'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Earlier question 1'
    timeout: 20000
EOF
chat.mjs "$client" "$conversation" "One more question" > /dev/null
maestro.sh flow back-to-a-scrolled-back-chat-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'New messages'
    timeout: 20000
- takeScreenshot: new-messages-after-return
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
      text: 'One more question'
    timeout: 20000
EOF
mv "$VERIFY_DIR/new-messages-after-return.png" "$EVIDENCE/new-messages-after-return.png"
