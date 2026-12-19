# Get a push notification for a new message: shown unless that chat is open, and a tap opens the conversation, also when the app was closed.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 420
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
  local text=${1//\?/\\?}
  adb shell cmd statusbar expand-notifications
  maestro.sh flow step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$text'
EOF
}

step "Push sent" "Log in, then the owner writes; the backend pushes to this device with type message, the conversation id, the owner's first name and the text."
app.sh reset
maestro.sh flow push-sent <<EOF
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
wait_for 10 registered
maestro.sh flow push-sent-2 <<EOF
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
      text: 'First note 1'
    timeout: 20000
EOF
send "Are you on your way?"
push.sh sent "$PUSH_TOKEN" | tee "$EVIDENCE/push.json" |
  jq -e --argjson id "$conversation" 'last | .data == {type: "message", conversationId: $id} and .title == "Verify" and .body == "Are you on your way?"' > /dev/null

step "Shown in the foreground" "Deliver the push while Messages is open; a notification shows, the card shows the new message without a pull, and tapping the notification opens the conversation."
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Are you on your way?"
maestro.sh flow shown-in-the-foreground <<EOF
- extendedWaitUntil:
    visible:
      text: 'Are you on your way\\?'
    timeout: 20000
- takeScreenshot: foreground
EOF
mv "$VERIFY_DIR/foreground.png" "$EVIDENCE/foreground.png"
tap_notification "Are you on your way?"
maestro.sh flow shown-in-the-foreground-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Are you on your way\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
EOF

step "Hidden in the open chat" "In the open conversation, deliver the owner's next message; it shows in the chat, and no notification is posted."
send "Nearly there"
push.sh deliver "$PUSH_TOKEN" > /dev/null
maestro.sh flow hidden-in-the-open-chat <<EOF
- extendedWaitUntil:
    visible:
      text: 'Nearly there'
    timeout: 20000
EOF
if notified "Nearly there"; then echo "a notification showed for the open chat" >&2; exit 1; fi

step "Tap in the background" "From Explore, send the app to the background and deliver a new message; tapping its notification opens the conversation."
maestro.sh flow tap-in-the-background <<EOF
- back
- tapOn:
    text: 'Explore'
EOF
adb shell input keyevent KEYCODE_HOME
send "Docked at pier 3"
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Docked at pier 3"
tap_notification "Docked at pier 3"
maestro.sh flow tap-in-the-background-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Docked at pier 3'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- takeScreenshot: background-tap
EOF
mv "$VERIFY_DIR/background-tap.png" "$EVIDENCE/background-tap.png"

step "Tap when closed" "Close the app the way Android ends a background app and deliver a new message; tapping the notification starts the app on the conversation."
adb shell input keyevent KEYCODE_HOME
adb shell "kill -9 \$(pidof gr.skippit.app)"
send "Walking up now"
push.sh deliver --data-only "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "Walking up now"
tap_notification "Walking up now"
past_dev_client 'text=Walking up now'
maestro.sh flow tap-when-closed <<EOF
- extendedWaitUntil:
    visible:
      text: 'Walking up now'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- takeScreenshot: cold-tap
EOF
mv "$VERIFY_DIR/cold-tap.png" "$EVIDENCE/cold-tap.png"

step "Open a link" "From the Messages tab, open the conversation's skippit:// link; the conversation opens."
maestro.sh flow open-a-link <<EOF
- back
- tapOn:
    text: 'Messages'
EOF
app.sh open "messages/$conversation"
maestro.sh flow open-a-link-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Walking up now'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
EOF
