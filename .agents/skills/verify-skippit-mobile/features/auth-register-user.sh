# Create a guest account, land on the check-your-email screen and stay signed in.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/register/user.tsx src/components/auth/register-form.tsx src/app/auth/registered.tsx src/auth/auth-store.ts
# covers: /auth/register/user, /auth/registered
# expects: a valid form creates a pending role.user account and sends the verify email (register-form.tsx: RegisterForm, user.tsx: UserRegisterScreen) -> Register
# expects: after registering, Check your email names the address and the app is signed in (registered.tsx: RegisteredScreen, auth-store.ts: startSession) -> Register
# expects: Continue to Skippit closes the flow on Profile with the new account (registered.tsx: RegisteredScreen) -> Continue

user=verify-auth-register-user-${EPOCHSECONDS: -5}@example.com

step "Register" "Register a new email; Check your email names it, the account is pending with role.user, the verify email is sent and a refresh token is stored."
app.sh reset
maestro.sh flow register <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Sign up'
- extendedWaitUntil:
    visible:
      text: 'Create your account'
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
    text: 'First name'
- eraseText: 50
- inputText: 'Verify'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Last name'
- eraseText: 50
- inputText: 'Guest'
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
    text: 'Repeat password'
- eraseText: 50
- inputText: '$PASSWORD'
- scrollUntilVisible:
    element:
      text: 'I accept the terms and conditions'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'I accept the terms and conditions'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Create account'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Create account'
- extendedWaitUntil:
    visible:
      text: 'Check your email'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'We sent a confirmation link to $user\\. Open it to verify your email\\.'
    timeout: 20000
- takeScreenshot: registered
EOF
mv "$VERIFY_DIR/registered.png" "$EVIDENCE/registered.png"
test "$(db.sh "select status from skp_user where email = '$user'")" = PENDING
test "$(db.sh "select string_agg(role_fk::text, ',') from skp_user_role_assoc a join skp_user u on u.id = a.user_fk where u.email = '$user'")" = 3
mail.sh link "$user" /auth/verify/ | tee "$EVIDENCE/verify-link.txt" | grep -q '/auth/verify/'
test "$(db.sh "select count(*) from skp_refresh_token t join skp_user u on u.id = t.user_fk where u.email = '$user'")" = 1

step "Continue" "Choose Continue to Skippit; the flow closes on Profile, which shows Verify Guest and the email."
maestro.sh flow continue <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Continue to Skippit'
- extendedWaitUntil:
    visible:
      text: 'Verify Guest'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
- takeScreenshot: profile
EOF
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"
