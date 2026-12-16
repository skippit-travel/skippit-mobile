# Choose a new password from the emailed reset link and log in with it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/forgot/change.tsx src/app/+native-intent.tsx
# covers: /auth/forgot/change
# expects: the emailed link opens Choose a new password in the app (change.tsx: ForgotPasswordChangeScreen, +native-intent.tsx: redirectSystemPath) -> Open link
# expects: empty fields, a password under 8 characters and a different repeat are refused (change.tsx: validate) -> Refuse bad values
# expects: a backend failure shows We could not change your password (change.tsx: ForgotPasswordChangeScreen) -> Show failure
# expects: a valid new password shows the success message and the old password stops working (change.tsx: ForgotPasswordChangeScreen) -> Change password
# expects: the Log in link opens the log-in form, where the new password signs in (change.tsx: ForgotPasswordChangeScreen) -> Log in with new password
# expects: a used link shows This link has expired or was already used from the 404 (change.tsx: ForgotPasswordChangeScreen) -> Refuse used link

user=verify-auth-reset-password-${EPOCHSECONDS: -5}@example.com
new_password=Verify-Pass-5678
account.sh create "$user" user Verify Reset > /dev/null
api.sh POST /authentication/forgot "$user" > /dev/null
link=$(mail.sh link "$user" /auth/forgot/change)
cleanup() { fault.sh stop; }
login() { API_STATUS_OK="200 403" api.sh POST /authentication/token "{\"grant_type\":\"password\",\"scope\":\"token\",\"username\":\"$user\",\"password\":\"$1\"}" > /dev/null; sed -n '1s/.* -> //p' "$VERIFY_DIR/api-last.txt"; }

step "Open link" "Open the link in the email; Choose a new password shows."
app.sh reset
app.sh link "$link"
ui.sh wait 'text=Choose a new password' 'desc=New password' > /dev/null

step "Refuse bad values" "Submit empty, then a 6-character password with a different repeat; each field says why."
ui.sh tap 'desc=Change password'
ui.sh wait 'text=Choose a password' 'text=Enter your password again' > /dev/null
ui.sh type 'desc=New password' short1
ui.sh type 'desc=Repeat new password' short2
ui.sh wait 'text=Use at least 8 characters' 'text=Passwords do not match' > /dev/null
ui.sh shot "$EVIDENCE/bad-values.png"

step "Show failure" "Submit a valid password while the backend answers 500; We could not change your password shows."
fault.sh start PUT /authentication/forgot 500
ui.sh type 'desc=New password' "$new_password"
ui.sh type 'desc=Repeat new password' "$new_password"
ui.sh tap 'desc=Change password'
ui.sh wait 'text=We could not change your password. Please try again.' > /dev/null
fault.sh log | grep -q 'PUT /authentication/forgot -> 500'
fault.sh stop

step "Change password" "Submit again; the success message shows, the old password is refused and the new one accepted."
ui.sh tap 'desc=Change password'
ui.sh wait 'text=Your password is changed. You can now log in with your new password.' > /dev/null
ui.sh shot "$EVIDENCE/changed.png"
test "$(login "$PASSWORD")" = 403
test "$(login "$new_password")" = 200

step "Log in with new password" "Choose Log in and sign in with the new password; Profile shows Verify Reset."
ui.sh tap 'text=Log in'
ui.sh wait 'text=Welcome back' > /dev/null
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$new_password"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Reset' "text=$user" > /dev/null

step "Refuse used link" "Open the same link again and submit; This link has expired or was already used shows."
app.sh link "$link"
ui.sh type 'desc=New password' "$new_password"
ui.sh type 'desc=Repeat new password' "$new_password"
ui.sh tap 'desc=Change password'
ui.sh wait 'text=This link has expired or was already used. Ask for a new reset link.' > /dev/null
ui.sh shot "$EVIDENCE/used-link.png"
