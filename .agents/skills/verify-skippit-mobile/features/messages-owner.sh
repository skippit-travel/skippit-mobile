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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
ui.sh tap 'desc=Messages'
ui.sh wait "desc=$name, Unread" "text=${name:0:1}" 'text=Do you have life jackets?' 'text~=^[0-9]{2} - [0-9]{2} [A-Z][a-z]{2}, [0-9]{4}$' > /dev/null
ui.sh shot "$EVIDENCE/owner-list.png"

step "Owner's chat" "Open the conversation and reply; the header names the guest, the guest's message shows with their initial, and the reply is stored as the owner's."
ui.sh tap "desc=$name, Unread"
ui.sh wait "text=$name" 'text=Do you have life jackets?' "text=${name:0:1}" > /dev/null
ui.sh type 'desc=Write a message' 'Yes, for everyone'
ui.sh tap 'desc=Send'
ui.sh wait 'text=Yes, for everyone' 'text=Sent' > /dev/null
wait_for 10 reply_from_owner
ui.sh shot "$EVIDENCE/owner-chat.png"

step "Back to a scrolled-back chat" "Scroll back, open another screen over the chat and come back, then the guest writes; the chat is still scrolled back and New messages shows."
ui.sh scroll 'text=Earlier question 1' 8 up
app.sh open settings/password
ui.sh wait 'desc=Current password' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Earlier question 1' > /dev/null
chat.mjs "$client" "$conversation" "One more question" > /dev/null
ui.sh wait 'desc=New messages' > /dev/null
ui.sh shot "$EVIDENCE/new-messages-after-return.png"
ui.sh tap 'desc=New messages'
ui.sh wait 'text=One more question' > /dev/null
