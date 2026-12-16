# Refuse notifications when the app asks after signing in: the device is not registered for push, and the app does not ask again.
# alone: the emulator's screen and the app's data (one emulator per environment)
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
  ui.sh tap 'desc=Profile'
  ui.sh tap 'desc=Log in'
  ui.sh type 'desc=Email' "$user"
  ui.sh type 'desc=Password' "$PASSWORD"
  ui.sh tap 'desc=Log in'
}

step "Refuse" "On a fresh install, log in and refuse notifications; the backend holds no push token for the account."
app.sh reset-unasked
fault.sh start
log_in
ui.sh wait "$deny" > /dev/null
ui.sh tap "$deny"
ui.sh wait 'desc=Log out' > /dev/null
ui.sh gone "$allow" > /dev/null
test -z "$(push.sh devices "$user")"
test "$(calls)" = 0
ui.sh shot "$EVIDENCE/refused.png"

step "Sign in again" "Log out and log in again; no permission dialog shows and still no push token is registered."
ui.sh tap 'desc=Log out'
log_in
ui.sh wait 'desc=Log out' > /dev/null
ui.sh gone "$deny" > /dev/null
test -z "$(push.sh devices "$user")"
test "$(calls)" = 0
