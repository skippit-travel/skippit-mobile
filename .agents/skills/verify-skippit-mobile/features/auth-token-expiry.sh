# Keep working after the access token's 10 minutes run out: the app refreshes it before the next request.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/auth-store.ts src/auth/jwt-utils.ts src/app/settings/password.tsx
# covers: /settings/password
# expects: an access token past its expiry is refreshed before the request, with no 401 (auth-store.ts: getAccessToken, jwt-utils.ts: isExpired) -> Refresh expired token

user=verify-auth-token-expiry-1@example.com
account.sh create "$user" user Verify Expiry > /dev/null
calls() { fault.sh log | grep -E '/authentication/refresh|/api/settings/personal' | paste -sd '|'; }
cleanup() { fault.sh stop; clock.sh reset; }

step "Refresh expired token" "Log in, open Change password, move the clock 11 minutes ahead and save; the app refreshes first and the save reaches the backend with no 401."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Verify Expiry' > /dev/null
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Change password'
ui.sh wait 'desc=Current password' > /dev/null
clock.sh ahead 660
fault.sh start
ui.sh type 'desc=Current password' Wrong-Pass-999
ui.sh type 'desc=New password' Verify-Pass-5678
ui.sh type 'desc=Repeat new password' Verify-Pass-5678
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your current password is not correct' > /dev/null
calls | tee "$EVIDENCE/expired-calls.txt"
test "$(calls)" = 'POST /authentication/refresh -> 200|PUT /api/settings/personal/password -> 400'
