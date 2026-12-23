# Delete your account from Personal & Security.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/delete.tsx src/auth/auth-store.ts src/components/general/button.tsx
# covers: /settings/delete
# deadline: 300
# expects: the screen says the sign-out everywhere, the listings and the bookings left, and asks once more before it deletes (delete.tsx: DeleteAccount, onPress) -> Ask before deleting
# expects: Cancel deletes nothing (delete.tsx: DeleteAccount) -> Ask before deleting
# expects: when the backend fails, the app says the account could not be deleted and stays signed in (delete.tsx: DeleteAccount) -> Show failure
# expects: after the confirmation the account is deleted with its sessions and push devices, and the app goes back to the tabs signed out, also after a restart (delete.tsx: DeleteAccount, auth-store.ts: logout) -> Delete the account
# expects: the deleted account cannot log in (delete.tsx: DeleteAccount) -> Refuse the deleted account

user=verify-settings-delete-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Leaver > /dev/null
id=$(account.sh id "$user")
state() { db.sh "select status || ' account, ' || (select count(*) from skp_refresh_token where user_fk = $id) || ' sessions, ' || (select count(*) from skp_push_device where user_fk = $id) || ' push devices' from skp_user where id = $id"; }
registered() { test "$(push.sh devices "$user")" = "$PUSH_TOKEN"; }
cleanup() { fault.sh stop; }

step "Ask before deleting" "Log in and open Delete account; it says what happens, and Cancel on the confirmation keeps the account."
app.sh reset
maestro.sh flow ask-before-deleting <<EOF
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
- tapOn:
    text: 'Personal & Security'
EOF
wait_for 10 registered
maestro.sh flow ask-before-deleting-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete account'
- extendedWaitUntil:
    visible:
      text: 'You will be logged out on all your devices\\. You can’t log in to this account again, or use its email for a new one\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Your listings come down, and no one can book them\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Bookings you made or accepted are not cancelled\\.'
    timeout: 20000
- takeScreenshot: delete
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete account'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'Delete your account\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'This cannot be undone\\.'
    timeout: 20000
- takeScreenshot: confirm
- tapOn:
    text: 'CANCEL'
EOF
mv "$VERIFY_DIR/delete.png" "$EVIDENCE/delete.png"
mv "$VERIFY_DIR/confirm.png" "$EVIDENCE/confirm.png"
test "$(db.sh "select status from skp_user where id = $id")" = ACTIVE

step "Show failure" "Confirm while the backend answers 500; the app says the account could not be deleted, and it stays active."
fault.sh start DELETE /api/users 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete account'
    index: 1
- tapOn:
    text: 'DELETE ACCOUNT'
- extendedWaitUntil:
    visible:
      text: 'Your account could not be deleted\\. Please try again\\.'
    timeout: 20000
EOF
test "$(db.sh "select status from skp_user where id = $id")" = ACTIVE
fault.sh stop

step "Delete the account" "Confirm again; the app says the account is deleted and shows Profile signed out, also after a restart, and the backend has no session and no push device of it."
state > "$EVIDENCE/state.txt"
maestro.sh flow delete-the-account <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete account'
    index: 1
- tapOn:
    text: 'DELETE ACCOUNT'
- extendedWaitUntil:
    visible:
      text: 'Your account is deleted'
    timeout: 20000
- takeScreenshot: deleted
- tapOn:
    text: 'OK'
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
EOF
mv "$VERIFY_DIR/deleted.png" "$EVIDENCE/deleted.png"
state | tee -a "$EVIDENCE/state.txt"
test "$(state)" = 'DELETED account, 0 sessions, 0 push devices'
app.sh restart
maestro.sh flow delete-the-account-2 <<EOF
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

step "Refuse the deleted account" "Logging in with the deleted account is refused."
API_STATUS_OK=403 api.sh POST /authentication/token "{\"grant_type\":\"password\",\"scope\":\"token\",\"username\":\"$user\",\"password\":\"$PASSWORD\"}" > /dev/null
grep -q -- '-> 403' "$VERIFY_DIR/api-last.txt"
