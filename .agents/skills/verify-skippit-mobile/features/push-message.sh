# Get a push notification for a new message: shown unless that chat is open, and a tap opens the conversation, also when the app was closed.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/push/notifications.ts src/app/+native-intent.tsx src/hooks/use-chat.ts
# covers: /messages, /messages/[id]
# expects: a message from the other participant makes the backend push to my device with type message and the conversation id (notifications.ts: pushPath) -> Push sent
# expects: a message push in the foreground shows a notification and refreshes the conversation list (notifications.ts: setNotificationHandler, addNotificationReceivedListener) -> Shown in the foreground
# expects: tapping a message notification while the app is open opens the conversation (+native-intent.tsx: legacy_subscribe) -> Shown in the foreground
# expects: a message push for the open chat shows no notification (notifications.ts: setNotificationHandler; use-chat.ts: isChatOpen) -> Hidden in the open chat
# expects: tapping a message notification with the app in the background opens the conversation (+native-intent.tsx: legacy_subscribe; notifications.ts: pushPath) -> Tap in the background
# expects: tapping a message notification when the app was closed opens the conversation once the app starts (+native-intent.tsx: redirectSystemPath) -> Tap when closed
# expects: a skippit://messages/<id> link opens the conversation (+native-intent.tsx: redirectSystemPath) -> Open a link

s=verify-push-message
client=$s-client@example.com
owner=$s-owner@example.com

cleanup() {
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
}

account.sh create "$client" user Verify Client > /dev/null
account.sh create "$owner" business Verify Owner > /dev/null
conversation=$(conversation.sh create "$client" "$owner")
conversation.sh messages "$conversation" "$owner" 1 "First note"
notified() { adb shell dumpsys notification --noredact | grep -qF "android.text=String ($1)"; }
send() {
  push.sh reset
  chat.mjs "$owner" "$conversation" "$1" > /dev/null
  wait_for 10 pushed "$1"
}
registered() { test "$(push.sh devices "$client")" = "$PUSH_TOKEN"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e --arg b "$1" 'last.body == $b' > /dev/null; }
past_dev_client() {
  local shown
  shown=$(ui.sh wait "text~=^(Go home|DEVELOPMENT SERVERS|${1#text=})$" 60) # slow: a cold start loads the dev build's bundle
  case $shown in
    *"Go home"*) ui.sh tap 'desc=Close' ;;
    *"DEVELOPMENT SERVERS"*) app.sh connect ;;
  esac
}
tap_notification() {
  adb shell cmd statusbar expand-notifications
  ui.sh tap "text=$1"
}

step "Push sent" "Log in, then the owner writes; the backend pushes to this device with type message, the conversation id, the owner's first name and the text."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
wait_for 10 registered
ui.sh tap 'desc=Messages'
ui.sh wait 'text=First note 1' > /dev/null
send "Are you on your way?"
push.sh sent "$PUSH_TOKEN" | tee "$EVIDENCE/push.json" |
  jq -e --argjson id "$conversation" 'last | .data == {type: "message", conversationId: $id} and .title == "Verify" and .body == "Are you on your way?"' > /dev/null

step "Shown in the foreground" "Deliver the push while Messages is open; a notification shows, the card shows the new message without a pull, and tapping the notification opens the conversation."
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Are you on your way?"
ui.sh wait 'text=Are you on your way?' > /dev/null
ui.sh shot "$EVIDENCE/foreground.png"
tap_notification "Are you on your way?"
ui.sh wait 'text=Are you on your way?' 'desc=Write a message' > /dev/null

step "Hidden in the open chat" "In the open conversation, deliver the owner's next message; it shows in the chat, and no notification is posted."
send "Nearly there"
push.sh deliver "$PUSH_TOKEN" > /dev/null
ui.sh wait 'text=Nearly there' > /dev/null
if notified "Nearly there"; then echo "a notification showed for the open chat" >&2; exit 1; fi

step "Tap in the background" "From Explore, send the app to the background and deliver a new message; tapping its notification opens the conversation."
adb shell input keyevent KEYCODE_BACK
ui.sh tap 'desc=Explore'
adb shell input keyevent KEYCODE_HOME
send "Docked at pier 3"
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Docked at pier 3"
tap_notification "Docked at pier 3"
ui.sh wait 'text=Docked at pier 3' 'desc=Write a message' > /dev/null
ui.sh shot "$EVIDENCE/background-tap.png"

step "Tap when closed" "Close the app the way Android ends a background app and deliver a new message; tapping the notification starts the app on the conversation."
adb shell input keyevent KEYCODE_HOME
adb shell "kill -9 \$(pidof gr.skippit.app)"
send "Walking up now"
push.sh deliver --data-only "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Walking up now"
tap_notification "Walking up now"
past_dev_client 'text=Walking up now'
ui.sh wait 'text=Walking up now' 'desc=Write a message' > /dev/null
ui.sh shot "$EVIDENCE/cold-tap.png"

step "Open a link" "From the Messages tab, open the conversation's skippit:// link; the conversation opens."
adb shell input keyevent KEYCODE_BACK
ui.sh tap 'desc=Messages'
app.sh open "messages/$conversation"
ui.sh wait 'text=Walking up now' 'desc=Write a message' > /dev/null
