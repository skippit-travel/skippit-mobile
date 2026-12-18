# The Messages tab when the backend fails: a failed first load, a failed refresh of the empty and the full list, and a failed next page.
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
failed='text=Something went wrong. Please try again.'
empty='text=No messages yet. Conversations start when a booking is requested.'

cleanup() {
  fault.sh stop
  for id in ${conversations:-}; do conversation.sh delete "$id" || true; done
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null

step "List load fails" "Log in and open Messages while the conversations fail to load once; the failure shows, and Try again shows the empty list."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
fault.sh start GET /api/conversations 500
ui.sh tap 'desc=Messages'
ui.sh wait "$failed" 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/load-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait "$empty" > /dev/null
ui.sh gone "$failed" > /dev/null

step "Empty refresh fails" "Pull the empty list down while the conversations fail to load once; the failure shows above the empty text, and Try again removes it."
fault.sh start GET /api/conversations 500
ui.sh swipe "$empty" down
ui.sh wait "$failed" 'text=Try again' "$empty" > /dev/null
ui.sh shot "$EVIDENCE/empty-refresh-failed.png"
ui.sh tap 'text=Try again'
ui.sh gone "$failed" > /dev/null

conversations=$(for n in $(seq 1 11); do
  id=$(conversation.sh create "$client" "$owner")
  conversation.sh messages "$id" "$owner" 1 "Conversation $n, message"
  echo "$id"
done)

step "Next page fails" "With eleven conversations started, pull the list down while the second page fails once; the failure shows at the end of the list, and Try again shows the oldest conversation."
fault.sh start GET '/api/conversations?page=1' 500
ui.sh swipe "$empty" down
ui.sh wait 'text=Conversation 11, message 1' > /dev/null
ui.sh fling 4
ui.sh scroll 'text=Try again' 4
ui.sh wait "$failed" > /dev/null
ui.sh shot "$EVIDENCE/page-failed.png"
ui.sh tap 'text=Try again'
ui.sh scroll 'text=Conversation 1, message 1' 4
ui.sh gone "$failed" > /dev/null

step "List refresh fails" "Back at the top, pull down while the first page fails once; the conversations stay with the failure above them, and Try again removes it."
ui.sh scroll 'text=Conversation 11, message 1' 6 up
fault.sh start GET '/api/conversations?page=0' 500
ui.sh swipe 'text=Conversation 11, message 1' down
ui.sh wait "$failed" 'text=Try again' 'text=Conversation 11, message 1' > /dev/null
ui.sh shot "$EVIDENCE/refresh-failed.png"
ui.sh tap 'text=Try again'
ui.sh gone "$failed" > /dev/null
ui.sh wait 'text=Conversation 11, message 1' > /dev/null
