# Get push notifications on this device: after signing in the app asks once for permission and registers the device, and logging out removes it.
# alone: the emulator's screen and the app's data (one emulator per environment)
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
  ui.sh tap 'desc=Profile'
  ui.sh tap 'desc=Log in'
  ui.sh type 'desc=Email' "$user"
  ui.sh type 'desc=Password' "$1"
  ui.sh tap 'desc=Log in'
}

step "Ask after sign-in" "On a fresh install, log in; Android asks to allow notifications, and after Allow the backend holds the device's push token."
app.sh reset-unasked
fault.sh start
log_in "$PASSWORD"
ui.sh wait "$allow" > /dev/null
ui.sh shot "$EVIDENCE/permission.png"
ui.sh tap "$allow"
ui.sh wait 'desc=Log out' > /dev/null
wait_for 10 registered
test "$(calls)" = 'POST /api/push-devices -> 204'

step "Log out" "Log out; the device's push token is deleted from the backend before the session is revoked."
fault.sh start
ui.sh tap 'desc=Log out'
ui.sh wait 'desc=Log in' > /dev/null
wait_for 10 unregistered
test "$(calls)" = 'DELETE /api/push-devices -> 204|POST /authentication/revoke -> 200'

step "Sign in again" "Log in again; no permission dialog shows, and the device is registered again."
log_in "$PASSWORD"
ui.sh wait 'desc=Log out' > /dev/null
ui.sh gone "$allow" > /dev/null
wait_for 10 registered

step "Reopen the app" "With the backend's copy of the device gone, reopen the app; it registers the device again."
db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$user')" > /dev/null
app.sh restart
wait_for 15 registered

step "Change password" "Change the password; the backend drops the account's devices and the app registers this one again."
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Change password'
ui.sh type 'desc=Current password' "$PASSWORD"
ui.sh type 'desc=New password' "$new_password"
ui.sh type 'desc=Repeat new password' "$new_password"
fault.sh start
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your password is changed.' > /dev/null
wait_for 10 registered
test "$(calls)" = 'POST /api/push-devices -> 204'
test "$(db.sh "select password_last_changed = current_date from skp_user where email = '$user'")" = t

step "Log out after a failed registration" "Reopen the app while its registration fails, then log out; the app still deletes the device it registered before, then revokes the session."
fault.sh start POST /api/push-devices 500
app.sh restart
wait_for 15 logged 'POST /api/push-devices -> 500'
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log out'
ui.sh wait 'desc=Log in' > /dev/null
wait_for 10 unregistered
test "$(calls)" = 'POST /api/push-devices -> 500 (answered by the proxy)|DELETE /api/push-devices -> 204|POST /authentication/revoke -> 200'
