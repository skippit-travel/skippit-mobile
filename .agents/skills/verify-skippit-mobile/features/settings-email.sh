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
# expects: a new email is saved, shows on Personal & Security, and the device stays signed in (email.tsx: EmailForm, onSubmit) -> Change email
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
maestro.sh flow refuse-bad-emails <<EOF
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
- tapOn:
    text: '^Email,.*'
- extendedWaitUntil:
    visible:
      text: 'Your email'
    timeout: 20000
EOF
test "$(ui.sh text 'desc=Email')" = "$user"
maestro.sh flow refuse-bad-emails-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Email'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: ' '
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Enter your email'
    timeout: 20000
- tapOn:
    text: 'Email'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: 'not-an-email'
- extendedWaitUntil:
    visible:
      text: 'Enter a valid email address'
    timeout: 20000
- takeScreenshot: bad-email
EOF
mv "$VERIFY_DIR/bad-email.png" "$EVIDENCE/bad-email.png"

step "Refuse without the password" "Save a new email with no password, then with a wrong one; each says why it is refused and the account keeps its email."
maestro.sh flow refuse-without-the-password <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Email'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: '$new'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Enter your current password'
    timeout: 20000
- tapOn:
    text: 'Current password'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: 'Wrong-pass-1'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Your current password is not correct'
    timeout: 20000
- takeScreenshot: wrong-password
EOF
mv "$VERIFY_DIR/wrong-password.png" "$EVIDENCE/wrong-password.png"
test "$(db.sh "select count(*) from skp_user where email = '$user'")" = 1
maestro.sh flow refuse-without-the-password-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Current password'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: '$PASSWORD'
EOF

step "Refuse taken email" "Save another account's email; There is already an account with this email shows."
maestro.sh flow refuse-taken-email <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Email'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: '$taken'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'There is already an account with this email'
    timeout: 20000
- takeScreenshot: taken
EOF
mv "$VERIFY_DIR/taken.png" "$EVIDENCE/taken.png"

step "Show failure" "Save a new email while the backend answers 500; Your change could not be saved shows."
fault.sh start PUT /api/settings/personal/email 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Email'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: '$new'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Your change could not be saved\\. Please try again\\.'
    timeout: 20000
EOF
fault.sh stop

step "Change email" "Save again; Personal & Security shows the new email, the app stays signed in after a restart, and only the new email logs in."
maestro.sh flow change-email <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Email, $new'
    timeout: 20000
- takeScreenshot: changed
EOF
mv "$VERIFY_DIR/changed.png" "$EVIDENCE/changed.png"
app.sh restart
maestro.sh flow change-email-2 <<EOF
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
      text: '$new'
    timeout: 20000
EOF
test "$(login "$new")" = 200
test "$(login "$user")" = 403

step "Account without a password" "The account loses its email and password, as one made with Google has none; its Email screen asks for no password and Save stores the new address."
first=verify-settings-email-f$seconds@example.com
db.sh "update skp_user set email = null, password = 'SOCIAL_PASSWORD_SSO' where email = '$new'" > /dev/null
app.sh restart
maestro.sh flow account-without-a-password <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Personal & Security'
- tapOn:
    text: '^Email,.*'
- tapOn:
    text: 'Email'
    index: 1
    point: '98%,50%'
- eraseText: 50
- inputText: '$first'
- takeScreenshot: first-email
EOF
mv "$VERIFY_DIR/first-email.png" "$EVIDENCE/first-email.png"
if ui.sh has 'desc=Current password'; then echo "an account without a password is asked for one" >&2; exit 1; fi
maestro.sh flow account-without-a-password-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Email, $first'
    timeout: 20000
EOF
test "$(db.sh "select count(*) from skp_user where email = '$first'")" = 1
