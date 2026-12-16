# Log out while a password change is still saving: the device stays signed out when the answer arrives.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/actions/api.ts src/auth/auth-store.ts src/app/settings/password.tsx
# covers: /settings/password
# expects: the new tokens in the answer to a request sent before logging out do not sign the device in again (api.ts: request, auth-store.ts: currentSession) -> Stay signed out after a late answer

user=verify-auth-logout-during-save-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Late > /dev/null
cleanup() { fault.sh stop; }

step "Stay signed out after a late answer" "Log in, save a new password while the proxy holds the request for 8 s, go back and log out; after the answer arrives Profile stays signed out, also after a restart."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Change password'
ui.sh type 'desc=Current password' "$PASSWORD"
ui.sh type 'desc=New password' Verify-Pass-5678
ui.sh type 'desc=Repeat new password' Verify-Pass-5678
fault.sh start PUT /api/settings/personal/password +8
ui.sh tap 'desc=Save'
ui.sh tap 'desc=Navigate up'
ui.sh tap 'desc=Navigate up'
ui.sh tap 'desc=Log out'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
wait_for 20 sh -c "fault.sh log | grep -q 'PUT /api/settings/personal/password -> 200 (delayed 8 s by the proxy)'"
if ui.sh wait 'text=Verify Late' 5 > /dev/null 2>&1; then echo "Profile signed in again after the late answer"; exit 1; fi
ui.sh shot "$EVIDENCE/after-answer.png"
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
test "$(ui.sh has 'text=Verify Late' && echo shown || echo absent)" = absent
