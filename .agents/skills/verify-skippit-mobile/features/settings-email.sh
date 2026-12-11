# Change the email you log in with.
# touches: src/app/settings/email.tsx src/components/settings/settings-screen.tsx src/utils/validation.ts
# covers: /settings/email
# expects: the form shows the account's current email (email.tsx: EmailForm) -> Refuse bad emails
# expects: an empty and a malformed email are refused (email.tsx: validate, validation.ts: isEmail) -> Refuse bad emails
# expects: an email another account has is refused with There is already an account with this email (email.tsx: EmailForm) -> Refuse taken email
# expects: any other failure shows Your change could not be saved (email.tsx: EmailForm) -> Show failure
# expects: a new email is saved, shows on Personal & Security, and the device stays signed in (email.tsx: EmailForm) -> Change email
# expects: the new email logs in and the old one does not (email.tsx: EmailForm) -> Change email

seconds=${EPOCHSECONDS: -5}
user=verify-settings-email-$seconds@example.com
new=verify-settings-email-n$seconds@example.com
taken=verify-settings-email-taken@example.com
account.sh create "$user" user Verify Email > /dev/null
account.sh create "$taken" user Verify Taken > /dev/null
login() { API_STATUS_OK="200 403" api.sh POST /authentication/token "{\"grant_type\":\"password\",\"scope\":\"token\",\"username\":\"$1\",\"password\":\"$PASSWORD\"}" > /dev/null; sed -n '1s/.* -> //p' "$VERIFY_DIR/api-last.txt"; }
cleanup() { fault.sh stop; }

step "Refuse bad emails" "Log in and open Email; it shows the current one. An empty and a malformed email say why they are refused."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Email,'
ui.sh wait 'text=Your email' > /dev/null
test "$(ui.sh text 'desc=Email')" = "$user"
ui.sh type 'desc=Email' ' '
ui.sh tap 'desc=Save'
ui.sh wait 'text=Enter your email' > /dev/null
ui.sh type 'desc=Email' not-an-email
ui.sh wait 'text=Enter a valid email address' > /dev/null
ui.sh shot "$EVIDENCE/bad-email.png"

step "Refuse taken email" "Save another account's email; There is already an account with this email shows."
ui.sh type 'desc=Email' "$taken"
ui.sh tap 'desc=Save'
ui.sh wait 'text=There is already an account with this email' > /dev/null
ui.sh shot "$EVIDENCE/taken.png"

step "Show failure" "Save a new email while the backend answers 500; Your change could not be saved shows."
fault.sh start PUT /api/settings/personal/email 500
ui.sh type 'desc=Email' "$new"
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your change could not be saved. Please try again.' > /dev/null
fault.sh stop

step "Change email" "Save again; Personal & Security shows the new email, the app stays signed in after a restart, and only the new email logs in."
ui.sh tap 'desc=Save'
ui.sh wait "desc=Email, $new" > /dev/null
ui.sh shot "$EVIDENCE/changed.png"
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait "text=$new" > /dev/null
test "$(login "$new")" = 200
test "$(login "$user")" = 403
