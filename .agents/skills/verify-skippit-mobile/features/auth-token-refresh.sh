# Stay signed in when the backend refuses an access token: the app refreshes it once and retries, or signs out.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/actions/api.ts src/auth/auth-store.ts
# covers: /profile
# expects: a 403 (the backend's answer to a token it does not accept) on an API request refreshes the session once and retries the request with the new token (api.ts: request, auth-store.ts: refreshRejectedToken) -> Retry after 403
# expects: a refresh answered with 429, or with a body that holds no tokens, keeps the stored session for the next start (auth-store.ts: refreshToken, keepForRetry) -> Keep session after a busy refresh
# expects: a 403 whose refresh the backend refuses signs the app out (api.ts: request, auth-store.ts: refreshToken, clearSession) -> Sign out after refused refresh

user=verify-auth-token-refresh-1@example.com
account.sh create "$user" user Verify Refresh > /dev/null
calls() { fault.sh log | grep -E '/authentication/refresh|/api/settings/personal' | sed 's/ (answered by the proxy)//' | paste -sd '|'; }
cleanup() { fault.sh stop; }

log_in() {
  app.sh reset
  ui.sh tap 'desc=Profile'
  ui.sh tap 'desc=Log in'
  ui.sh type 'desc=Email' "$user"
  ui.sh type 'desc=Password' "$PASSWORD"
  ui.sh tap 'desc=Log in'
  ui.sh wait 'text=Verify Refresh' > /dev/null
}

step "Retry after 403" "Log in and reopen the app while the backend refuses the first profile request with 403; the app refreshes, retries, and Profile shows Verify Refresh."
log_in
fault.sh start GET /api/settings/personal 403
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Refresh' "text=$user" > /dev/null
calls | tee "$EVIDENCE/retry-calls.txt"
test "$(calls)" = 'POST /authentication/refresh -> 200|GET /api/settings/personal -> 403|POST /authentication/refresh -> 200|GET /api/settings/personal -> 200'

step "Keep session after a busy refresh" "Reopen the app while the refresh gets 429, then while it gets an empty 200; each start shows Profile signed out, and the next start signs in again with the stored session."
fault.sh start POST /authentication/refresh 429
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
fault.sh start POST /authentication/refresh 200
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
test "$(calls)" = 'POST /authentication/refresh -> 200'
fault.sh start
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Refresh' > /dev/null

step "Sign out after refused refresh" "Reopen the app while the backend refuses the profile request with 403 and then the refresh with 404; Profile shows signed out."
fault.sh start GET /api/settings/personal 403 POST /authentication/refresh 404
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
ui.sh shot "$EVIDENCE/refused-refresh.png"
test "$(calls)" = 'POST /authentication/refresh -> 200|GET /api/settings/personal -> 403|POST /authentication/refresh -> 404'
