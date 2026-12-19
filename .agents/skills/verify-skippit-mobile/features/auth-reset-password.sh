# Choose a new password from the emailed reset link and log in with it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 270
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
maestro.sh flow open-link <<EOF
- extendedWaitUntil:
    visible:
      text: 'Choose a new password'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'New password'
    timeout: 20000
EOF

step "Refuse bad values" "Submit empty, then a 6-character password with a different repeat; each field says why."
maestro.sh flow refuse-bad-values <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Change password'
- extendedWaitUntil:
    visible:
      text: 'Choose a password'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter your password again'
    timeout: 20000
- tapOn:
    text: 'New password'
- eraseText: 50
- inputText: 'short1'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: 'short2'
- extendedWaitUntil:
    visible:
      text: 'Use at least 8 characters'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Passwords do not match'
    timeout: 20000
- takeScreenshot: bad-values
EOF
mv "$VERIFY_DIR/bad-values.png" "$EVIDENCE/bad-values.png"

step "Show failure" "Submit a valid password while the backend answers 500; We could not change your password shows."
fault.sh start PUT /authentication/forgot 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'New password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Change password'
- extendedWaitUntil:
    visible:
      text: 'We could not change your password\\. Please try again\\.'
    timeout: 20000
EOF
fault.sh log | grep -q 'PUT /authentication/forgot -> 500'
fault.sh stop

step "Change password" "Submit again; the success message shows, the old password is refused and the new one accepted."
maestro.sh flow change-password <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Change password'
- extendedWaitUntil:
    visible:
      text: 'Your password is changed\\. You can now log in with your new password\\.'
    timeout: 20000
- takeScreenshot: changed
EOF
mv "$VERIFY_DIR/changed.png" "$EVIDENCE/changed.png"
test "$(login "$PASSWORD")" = 403
test "$(login "$new_password")" = 200

step "Log in with new password" "Choose Log in and sign in with the new password; Profile shows Verify Reset."
maestro.sh flow log-in-with-new-password <<EOF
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
      text: 'Welcome back'
    timeout: 20000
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
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Verify Reset'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
EOF

step "Refuse used link" "Open the same link again and submit; This link has expired or was already used shows."
app.sh link "$link"
maestro.sh flow refuse-used-link <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'New password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Change password'
- extendedWaitUntil:
    visible:
      text: 'This link has expired or was already used\\. Ask for a new reset link\\.'
    timeout: 20000
- takeScreenshot: used-link
EOF
mv "$VERIFY_DIR/used-link.png" "$EVIDENCE/used-link.png"
