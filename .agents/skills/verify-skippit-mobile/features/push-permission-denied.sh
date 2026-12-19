# Refuse notifications when the app asks after signing in: the device is not registered for push, and the app does not ask again.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 240
# touches: src/push/push-device.ts
# covers: /auth/login, /profile
# expects: refusing the notification permission registers no push token (push-device.ts: notificationsAllowed, registerPushDevice) -> Refuse
# expects: after a refusal, a later sign-in neither asks again nor registers (push-device.ts: notificationsAllowed) -> Sign in again

user=verify-push-permission-denied@example.com
allow='id=com.android.permissioncontroller:id/permission_allow_button'
deny='id=com.android.permissioncontroller:id/permission_deny_button'

cleanup() { fault.sh stop; }

account.sh create "$user" user Verify Denied > /dev/null
calls() { fault.sh log | grep -c '/api/push-devices' || true; }
log_in() {
  maestro.sh flow step <<EOF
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
- inputText: '$user'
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
EOF
}

step "Refuse" "On a fresh install, log in and refuse notifications; the backend holds no push token for the account."
app.sh reset-unasked
fault.sh start
log_in
maestro.sh flow refuse <<EOF
- extendedWaitUntil:
    visible:
      id: '${deny#id=}'
    timeout: 20000
- tapOn:
    id: '${deny#id=}'
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      id: '${allow#id=}'
    timeout: 20000
- takeScreenshot: refused
EOF
test -z "$(push.sh devices "$user")"
test "$(calls)" = 0
mv "$VERIFY_DIR/refused.png" "$EVIDENCE/refused.png"

step "Sign in again" "Log out and log in again; no permission dialog shows and still no push token is registered."
maestro.sh flow sign-in-again <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log out'
EOF
log_in
maestro.sh flow sign-in-again-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      id: '${deny#id=}'
    timeout: 20000
EOF
test -z "$(push.sh devices "$user")"
test "$(calls)" = 0
