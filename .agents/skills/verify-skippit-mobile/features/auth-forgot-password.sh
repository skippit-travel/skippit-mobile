# Ask for a password reset link by email from the log-in screen.
# deadline: 240
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/forgot/index.tsx src/app/auth/login.tsx src/actions/backend-client.ts
# covers: /auth/forgot
# expects: Forgot password? on the log-in form opens Reset your password (login.tsx: LoginScreen) -> Open reset
# expects: an empty email shows Enter your email (index.tsx: validate) -> Refuse empty email
# expects: a backend failure shows We could not send the reset link and keeps the form (index.tsx: ForgotPasswordScreen) -> Show failure
# expects: a 429 from the backend shows Too many attempts. Please try again later. and keeps the form (index.tsx: ForgotPasswordScreen) -> Too many attempts
# expects: sending shows Check your inbox and the backend emails a change-password link (index.tsx: ForgotPasswordScreen, backend-client.ts: backendFetch) -> Send link
# expects: Back to log in returns to the log-in form (index.tsx: ForgotPasswordScreen) -> Back to log in

user=verify-auth-forgot-password-1@example.com
account.sh create "$user" user Verify Forgot > /dev/null
cleanup() { fault.sh stop; }

step "Open reset" "Open Log in from Profile and choose Forgot password?; Reset your password opens."
app.sh reset
maestro.sh flow open-reset <<EOF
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
    text: 'Forgot password\\?'
- extendedWaitUntil:
    visible:
      text: 'Reset your password'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter your email and we will send you a link to choose a new password\\.'
    timeout: 20000
EOF

step "Refuse empty email" "Choose Send reset link with no email; Enter your email shows."
maestro.sh flow refuse-empty-email <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Send reset link'
- extendedWaitUntil:
    visible:
      text: 'Enter your email'
    timeout: 20000
EOF

step "Show failure" "Send the link while the backend answers 500; We could not send the reset link shows and the form stays."
fault.sh start POST /authentication/forgot 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
    text: 'Send reset link'
- extendedWaitUntil:
    visible:
      text: 'We could not send the reset link\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Send reset link'
    timeout: 20000
- takeScreenshot: send-failed
EOF
mv "$VERIFY_DIR/send-failed.png" "$EVIDENCE/send-failed.png"
fault.sh log | grep -q 'POST /authentication/forgot -> 500'
fault.sh stop

step "Too many attempts" "Send the link while the backend answers 429; Too many attempts shows in place of the earlier message and the form stays."
fault.sh start POST /authentication/forgot 429
maestro.sh flow too-many-attempts <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Send reset link'
- extendedWaitUntil:
    visible:
      text: 'Too many attempts\\. Please try again later\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Send reset link'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'We could not send the reset link\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: too-many-attempts
EOF
mv "$VERIFY_DIR/too-many-attempts.png" "$EVIDENCE/too-many-attempts.png"
fault.sh stop

step "Send link" "Send the link again; Check your inbox shows, the form is gone, and Mailpit has a change-password link with the stored token."
before=$(mail.sh count "$user")
maestro.sh flow send-link <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Send reset link'
- extendedWaitUntil:
    visible:
      text: 'Check your inbox\\. We sent you a link to change your password\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Send reset link'
    timeout: 20000
- takeScreenshot: sent
EOF
mv "$VERIFY_DIR/sent.png" "$EVIDENCE/sent.png"
wait_for 30 sh -c "test \"\$(mail.sh count '$user')\" -gt $before"
token=$(mail.sh token "$user" /auth/forgot/change)
test "$(db.sh "select forgot_password_token from skp_user where email = '$user'")" = "$token"
mail.sh link "$user" /auth/forgot/change > "$EVIDENCE/reset-link.txt"

step "Back to log in" "Choose Back to log in; the log-in form shows again."
maestro.sh flow back-to-log-in <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Back to log in'
- extendedWaitUntil:
    visible:
      text: 'Welcome back'
    timeout: 20000
EOF
