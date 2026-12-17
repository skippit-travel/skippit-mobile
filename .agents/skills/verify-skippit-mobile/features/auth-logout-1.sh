# Log out from Profile: the device forgets the session and the backend ends it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/profile.tsx src/auth/auth-store.ts
# covers: /profile
# expects: Log out shows Profile signed out and the backend deletes the device's refresh token (profile.tsx: ProfileScreen, auth-store.ts: logout) -> Log out
# expects: logging out keeps the public data Explore already loaded, such as the skipper results, without fetching it again, and Where still searches the places (auth-store.ts: endSession, isUserData) -> Log out
# expects: after logging out, reopening the app stays signed out and sends no refresh (auth-store.ts: logout, readStoredSession) -> Stay signed out
# expects: a failed revoke still signs the device out and says the server could not end the session (profile.tsx: ProfileScreen, auth-store.ts: logout) -> Show revoke failure

user=verify-auth-logout-1-1@example.com
account.sh create "$user" user Verify Logout > /dev/null
skipper.sh create verify-auth-logout-1 > /dev/null
id=$(account.sh id "$user")
newest() { db.sh "select token from skp_refresh_token where user_fk = $id order by expiration desc limit 1"; }
cleanup() {
  fault.sh stop
  skipper.sh delete verify-auth-logout-1 > /dev/null || true
}

log_in() {
  app.sh reset
  ui.sh tap 'desc=Profile'
  ui.sh tap 'desc=Log in'
  ui.sh type 'desc=Email' "$user"
  ui.sh type 'desc=Password' "$PASSWORD"
  ui.sh tap 'desc=Log in'
  ui.sh wait 'text=Verify Logout' > /dev/null
}

step "Log out" "Log in and choose Log out; Profile shows signed out, the device's refresh token is gone from the backend, and Explore keeps its skipper results without fetching them again while Where still offers the places."
log_in
token=$(newest)
fault.sh start
ui.sh tap 'desc=Log out'
ui.sh wait 'text=Log in to see your trips, messages and account.' 'desc=Log in' > /dev/null
ui.sh shot "$EVIDENCE/logged-out.png"
wait_for 10 test "$(db.sh "select count(*) from skp_refresh_token where token = '$token'")" = 0
ui.sh tap 'desc=Explore'
ui.sh tap 'desc=Edit search'
ui.sh tap 'desc=Where'
ui.sh wait 'desc=Attica, Greece' > /dev/null
test "$(fault.sh log | grep -c 'GET /api/search/crew')" = 0
ui.sh tap 'desc=Close'
fault.sh stop

step "Stay signed out" "Reopen the app; Profile is still signed out and no refresh request is sent."
fault.sh start
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
test -z "$(fault.sh log | grep '/authentication/refresh' || true)"
fault.sh stop

step "Show revoke failure" "Log in and log out while the backend answers the revoke with 500; the device is signed out and an alert says the server could not end the session."
log_in
token=$(newest)
fault.sh start POST /authentication/revoke 500
ui.sh tap 'desc=Log out'
ui.sh wait 'text=You are logged out on this device, but the server could not end your session. Please try again later.' > /dev/null
ui.sh shot "$EVIDENCE/revoke-failed.png"
ui.sh tap 'text=OK'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
fault.sh log | grep -q 'POST /authentication/revoke -> 500'
test "$(db.sh "select count(*) from skp_refresh_token where token = '$token'")" = 1
