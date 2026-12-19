# Reopen the app and still be signed in, until the session is revoked.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 270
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
maestro.sh flow restore-session <<EOF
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
- extendedWaitUntil:
    visible:
      text: 'Verify Restore'
    timeout: 20000
EOF
login_token=$(newest)
app.sh restart
maestro.sh flow restore-session-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Verify Restore'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
- takeScreenshot: restored
EOF
mv "$VERIFY_DIR/restored.png" "$EVIDENCE/restored.png"
test "$(db.sh "select count(*) from skp_refresh_token where token = '$login_token'")" = 0
test "$(newest)" != "$login_token"

step "Survive backend failure" "Reopen the app while the backend answers its refresh with 500; Profile shows signed out, and the next start with the backend back shows Verify Restore."
fault.sh start POST /authentication/refresh 500
app.sh restart
maestro.sh flow survive-backend-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
EOF
fault.sh log | grep -q 'POST /authentication/refresh -> 500'
fault.sh stop
app.sh restart
maestro.sh flow survive-backend-failure-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Verify Restore'
    timeout: 20000
EOF

step "Refuse revoked session" "Delete the account's refresh tokens on the backend and reopen the app twice; Profile shows signed out both times, and the second start sends no refresh."
db.sh "delete from skp_refresh_token where user_fk = $id" > /dev/null
app.sh restart
maestro.sh flow refuse-revoked-session <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
EOF
fault.sh start
app.sh restart
maestro.sh flow refuse-revoked-session-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
- takeScreenshot: revoked
EOF
mv "$VERIFY_DIR/revoked.png" "$EVIDENCE/revoked.png"
test -z "$(fault.sh log | grep '/authentication/refresh' || true)"
