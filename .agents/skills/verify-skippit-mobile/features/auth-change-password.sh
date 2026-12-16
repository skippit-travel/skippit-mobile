# Change your password from Personal & Security while signed in, and stay signed in on this device.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/password.tsx src/app/settings/personal.tsx src/actions/backend-client.ts src/actions/api.ts src/auth/auth-store.ts
# covers: /settings/password, /settings/personal
# expects: Change password on Personal & Security opens the change-password form (personal.tsx: PersonalSettingsScreen) -> Open form
# expects: empty fields, a new password under 8 characters and a different repeat are refused (password.tsx: validate) -> Refuse bad values
# expects: a wrong current password shows Your current password is not correct from the 400 (password.tsx: ChangePasswordScreen) -> Refuse wrong password
# expects: a backend failure shows Your change could not be saved (password.tsx: ChangePasswordScreen) -> Show failure
# expects: a valid change shows Your password is changed and clears the form (password.tsx: ChangePasswordScreen) -> Change password
# expects: the backend deletes the old refresh tokens and returns a new one in the body, which the app stores (backend-client.ts: backendFetch, api.ts: request, auth-store.ts: startSession) -> Change password, Stay signed in

user=verify-auth-change-password-${EPOCHSECONDS: -5}@example.com
new_password=Verify-Pass-5678
account.sh create "$user" user Verify Change > /dev/null
id=$(account.sh id "$user")
tokens() { db.sh "select count(*) from skp_refresh_token where user_fk = $id"; }
cleanup() { fault.sh stop; }

step "Open form" "Log in, open Personal & Security and choose Change password; the form shows."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Change password'
ui.sh wait 'desc=Current password' 'desc=Save' > /dev/null

step "Refuse bad values" "Save empty, then a 6-character new password with a different repeat; each field says why."
ui.sh tap 'desc=Save'
ui.sh wait 'text=Enter your current password' 'text=Enter a new password' 'text=Enter the new password again' > /dev/null
ui.sh type 'desc=New password' short1
ui.sh type 'desc=Repeat new password' short2
ui.sh wait 'text=Use at least 8 characters' 'text=The passwords don’t match' > /dev/null
ui.sh shot "$EVIDENCE/bad-values.png"

step "Refuse wrong password" "Save with a wrong current password; Your current password is not correct shows."
ui.sh type 'desc=Current password' Wrong-Pass-999
ui.sh type 'desc=New password' "$new_password"
ui.sh type 'desc=Repeat new password' "$new_password"
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your current password is not correct' > /dev/null

step "Show failure" "Save with the right current password while the backend answers 500; Your change could not be saved shows."
fault.sh start PUT /api/settings/personal/password 500
ui.sh type 'desc=Current password' "$PASSWORD"
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your change could not be saved. Please try again.' > /dev/null
fault.sh log | grep -q 'PUT /api/settings/personal/password -> 500'
fault.sh stop

step "Change password" "Save again; Your password is changed shows, the fields are empty, and the account has exactly one refresh token."
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your password is changed.' > /dev/null
ui.sh shot "$EVIDENCE/changed.png"
test -z "$(ui.sh text 'desc=Current password')"
test "$(tokens)" = 1
test "$(db.sh "select password_last_changed = current_date from skp_user where id = $id")" = t

step "Stay signed in" "Reopen the app; Profile still shows Verify Change, so the stored refresh token is the new one."
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Change' "text=$user" > /dev/null
ui.sh shot "$EVIDENCE/restarted.png"
test "$(tokens)" = 1
