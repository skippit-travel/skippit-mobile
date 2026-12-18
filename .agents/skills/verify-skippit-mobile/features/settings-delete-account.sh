# Delete your account from Personal & Security.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/delete.tsx src/auth/auth-store.ts src/components/general/button.tsx
# covers: /settings/delete
# expects: the screen says the sign-out everywhere, the listings and the bookings left, and asks once more before it deletes (delete.tsx: DeleteAccount) -> Ask before deleting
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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
wait_for 10 registered
ui.sh tap 'desc=Delete account'
ui.sh wait 'text=You will be logged out on all your devices. You can’t log in to this account again, or use its email for a new one.' \
  'text=Your listings come down, and no one can book them.' 'text=Bookings you made or accepted are not cancelled.' > /dev/null
ui.sh shot "$EVIDENCE/delete.png"
ui.sh tap 'desc=Delete account'
ui.sh wait 'text=Delete your account?' 'text=This cannot be undone.' > /dev/null
ui.sh shot "$EVIDENCE/confirm.png"
ui.sh tap 'text=CANCEL'
test "$(db.sh "select status from skp_user where id = $id")" = ACTIVE

step "Show failure" "Confirm while the backend answers 500; the app says the account could not be deleted, and it stays active."
fault.sh start DELETE /api/users 500
ui.sh tap 'desc=Delete account'
ui.sh tap 'text=DELETE ACCOUNT'
ui.sh wait 'text=Your account could not be deleted. Please try again.' > /dev/null
test "$(db.sh "select status from skp_user where id = $id")" = ACTIVE
fault.sh stop

step "Delete the account" "Confirm again; the app says the account is deleted and shows Profile signed out, also after a restart, and the backend has no session and no push device of it."
state > "$EVIDENCE/state.txt"
ui.sh tap 'desc=Delete account'
ui.sh tap 'text=DELETE ACCOUNT'
ui.sh wait 'text=Your account is deleted' > /dev/null
ui.sh shot "$EVIDENCE/deleted.png"
ui.sh tap 'text=OK'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
state | tee -a "$EVIDENCE/state.txt"
test "$(state)" = 'DELETED account, 0 sessions, 0 push devices'
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null

step "Refuse the deleted account" "Logging in with the deleted account is refused."
API_STATUS_OK=403 api.sh POST /authentication/token "{\"grant_type\":\"password\",\"scope\":\"token\",\"username\":\"$user\",\"password\":\"$PASSWORD\"}" > /dev/null
grep -q -- '-> 403' "$VERIFY_DIR/api-last.txt"
