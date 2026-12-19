# Get push notifications on this device: after signing in the app asks once for permission and registers the device, and logging out removes it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 360
# touches: src/push/push-device.ts src/auth/auth-store.ts
# covers: /auth/login, /profile, /settings/password
# expects: the first sign-in on a device asks for the notification permission (push-device.ts: notificationsAllowed) -> Ask after sign-in
# expects: with permission, signing in registers the device's push token with the backend (push-device.ts: registerPushDevice; auth-store.ts: startSession, registerDevice) -> Ask after sign-in
# expects: logging out deletes the device's push token before it revokes the session (auth-store.ts: logout; push-device.ts: unregisterPushDevice) -> Log out
# expects: a later sign-in does not ask again and registers the device again (push-device.ts: notificationsAllowed, registerPushDevice) -> Sign in again
# expects: reopening the app signed in registers the device again (auth-store.ts: readStoredSession, registerDevice) -> Reopen the app
# expects: a password change, which makes the backend drop the account's devices, registers the device again (auth-store.ts: startSession, registerDevice) -> Change password
# expects: logging out deletes the device registered by an earlier launch even when this launch's registration failed (push-device.ts: hasPushDevice, unregisterPushDevice) -> Log out after a failed registration

user=verify-push-register-${EPOCHSECONDS: -5}@example.com
new_password=Verify-Pass-5678
allow='id=com.android.permissioncontroller:id/permission_allow_button'

cleanup() {
  fault.sh stop
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$user')" > /dev/null || true
}

account.sh create "$user" user Verify Push > /dev/null
registered() { test "$(push.sh devices "$user")" = "$PUSH_TOKEN"; }
unregistered() { test -z "$(push.sh devices "$user")"; }
logged() { fault.sh log | grep -q "$1"; }
calls() { fault.sh log | grep -E '/api/push-devices|/authentication/revoke' | paste -sd '|'; }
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
- inputText: '$1'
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

step "Ask after sign-in" "On a fresh install, log in; Android asks to allow notifications, and after Allow the backend holds the device's push token."
app.sh reset-unasked
fault.sh start
log_in "$PASSWORD"
maestro.sh flow ask-after-sign-in <<EOF
- extendedWaitUntil:
    visible:
      id: '${allow#id=}'
    timeout: 20000
- takeScreenshot: permission
- tapOn:
    id: '${allow#id=}'
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
EOF
mv "$VERIFY_DIR/permission.png" "$EVIDENCE/permission.png"
wait_for 10 registered
test "$(calls)" = 'POST /api/push-devices -> 204'

step "Log out" "Log out; the device's push token is deleted from the backend before the session is revoked."
fault.sh start
maestro.sh flow log-out <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log out'
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
EOF
wait_for 10 unregistered
test "$(calls)" = 'DELETE /api/push-devices -> 204|POST /authentication/revoke -> 200'

step "Sign in again" "Log in again; no permission dialog shows, and the device is registered again."
log_in "$PASSWORD"
maestro.sh flow sign-in-again <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      id: '${allow#id=}'
    timeout: 20000
EOF
wait_for 10 registered

step "Reopen the app" "With the backend's copy of the device gone, reopen the app; it registers the device again."
db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$user')" > /dev/null
app.sh restart
wait_for 15 registered

step "Change password" "Change the password; the backend drops the account's devices and the app registers this one again."
fault.sh start
maestro.sh flow change-password <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Personal & Security'
- tapOn:
    text: '^Change password.*'
- tapOn:
    text: 'Current password'
- eraseText: 50
- inputText: '$PASSWORD'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'New password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Your password is changed\\.'
    timeout: 20000
EOF
wait_for 10 registered
test "$(calls)" = 'POST /api/push-devices -> 204'
test "$(db.sh "select password_last_changed = current_date from skp_user where email = '$user'")" = t

step "Log out after a failed registration" "Reopen the app while its registration fails, then log out; the app still deletes the device it registered before, then revokes the session."
fault.sh start POST /api/push-devices 500
app.sh restart
wait_for 15 logged 'POST /api/push-devices -> 500'
maestro.sh flow log-out-after-a-failed-registr <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Log out'
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
EOF
wait_for 10 unregistered
test "$(calls)" = 'POST /api/push-devices -> 500 (answered by the proxy)|DELETE /api/push-devices -> 204|POST /authentication/revoke -> 200'
