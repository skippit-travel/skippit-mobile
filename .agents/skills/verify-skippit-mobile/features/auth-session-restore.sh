# Reopen the app and still be signed in, until the session is revoked.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/auth-store.ts src/app/_layout.tsx src/app/(tabs)/profile.tsx
# covers: /profile
# expects: reopening the app restores the session from the stored refresh token, which the backend rotates (auth-store.ts: restoreSession, readStoredSession, refreshToken) -> Restore session
# expects: a backend failure at start shows the app signed out but keeps the stored token, so the next start restores the session (auth-store.ts: refreshToken) -> Survive backend failure
# expects: a refresh token the backend no longer knows signs the app out at start and is dropped (auth-store.ts: refreshToken, clearSession) -> Refuse revoked session
# expects: an unreadable secure store counts as no session (auth-store.ts: readStoredSession) -> not driven: needs the Android keystore to drop the app's key, which only a restore from backup does
# expects: signed out with nothing stored, the app starts signed out (auth-store.ts: readStoredSession) -> Refuse revoked session

user=verify-auth-session-restore-1@example.com
account.sh create "$user" user Verify Restore > /dev/null
id=$(account.sh id "$user")
newest() { db.sh "select token from skp_refresh_token where user_fk = $id order by expiration desc limit 1"; }
cleanup() { fault.sh stop; }

step "Restore session" "Log in, then reopen the app; Profile still shows Verify Restore and the login's refresh token was replaced by a new one."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Verify Restore' > /dev/null
login_token=$(newest)
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Restore' "text=$user" > /dev/null
ui.sh shot "$EVIDENCE/restored.png"
test "$(db.sh "select count(*) from skp_refresh_token where token = '$login_token'")" = 0
test "$(newest)" != "$login_token"

step "Survive backend failure" "Reopen the app while the backend answers its refresh with 500; Profile shows signed out, and the next start with the backend back shows Verify Restore."
fault.sh start POST /authentication/refresh 500
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
fault.sh log | grep -q 'POST /authentication/refresh -> 500'
fault.sh stop
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Restore' > /dev/null

step "Refuse revoked session" "Delete the account's refresh tokens on the backend and reopen the app twice; Profile shows signed out both times, and the second start sends no refresh."
db.sh "delete from skp_refresh_token where user_fk = $id" > /dev/null
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
fault.sh start
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
ui.sh shot "$EVIDENCE/revoked.png"
test -z "$(fault.sh log | grep '/authentication/refresh' || true)"
