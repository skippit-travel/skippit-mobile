# Change the email you log in with.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/email.tsx src/components/settings/settings-screen.tsx src/utils/validation.ts
# covers: /settings/email
# deadline: 400
# expects: the form shows the account's current email (email.tsx: EmailForm) -> Refuse bad emails
# expects: an empty and a malformed email are refused (email.tsx: validate, validation.ts: isEmail) -> Refuse bad emails
# expects: an empty current password is refused, and a wrong one says it is not correct (email.tsx: validate, errorKey) -> Refuse without the password
# expects: an account with no password, such as one made with Google, sets its email without being asked for one (email.tsx: EmailForm, validate) -> Account without a password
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

step "Refuse without the password" "Save a new email with no password, then with a wrong one; each says why it is refused and the account keeps its email."
ui.sh type 'desc=Email' "$new"
ui.sh tap 'desc=Save'
ui.sh wait 'text=Enter your current password' > /dev/null
ui.sh type 'desc=Current password' Wrong-pass-1
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your current password is not correct' > /dev/null
ui.sh shot "$EVIDENCE/wrong-password.png"
test "$(db.sh "select count(*) from skp_user where email = '$user'")" = 1
ui.sh type 'desc=Current password' "$PASSWORD"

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

step "Account without a password" "The account loses its email and password, as one made with Google has none; its Email screen asks for no password and Save stores the new address."
first=verify-settings-email-f$seconds@example.com
db.sh "update skp_user set email = null, password = 'SOCIAL_PASSWORD_SSO' where email = '$new'" > /dev/null
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Email,'
ui.sh type 'desc=Email' "$first"
ui.sh shot "$EVIDENCE/first-email.png"
if ui.sh has 'desc=Current password'; then echo "an account without a password is asked for one" >&2; exit 1; fi
ui.sh tap 'desc=Save'
ui.sh wait "desc=Email, $first" > /dev/null
test "$(db.sh "select count(*) from skp_user where email = '$first'")" = 1
