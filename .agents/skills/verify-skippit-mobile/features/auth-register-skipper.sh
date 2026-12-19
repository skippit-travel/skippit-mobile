# Sign up as a skipper: a guest account that is also a business account.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 240
# touches: src/app/auth/register/skipper.tsx src/components/auth/register-form.tsx src/app/auth/registered.tsx
# covers: /auth/register/skipper, /auth/registered
# expects: Become a skipper on Profile opens the skipper sign-up form (skipper.tsx: SkipperRegisterScreen) -> Register skipper
# expects: a valid form creates a pending account with role.user and role.business and sends the verify email (skipper.tsx: SkipperRegisterScreen, register-form.tsx: RegisterForm) -> Register skipper
# expects: Log in under the title replaces the form with the log-in form (skipper.tsx: SkipperRegisterScreen) -> Switch to log in

user=verify-auth-register-skipper-${EPOCHSECONDS: -5}@example.com

step "Register skipper" "Open Become a skipper, fill the form and submit; Check your email shows and the pending account has role.user and role.business."
app.sh reset
maestro.sh flow register-skipper <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Become a skipper'
- extendedWaitUntil:
    visible:
      text: 'Become a skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Already have an account\\? Log in'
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
- inputText: 'Skipper'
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
test "$(db.sh "select string_agg(role_fk::text, ',' order by role_fk) from skp_user_role_assoc a join skp_user u on u.id = a.user_fk where u.email = '$user'")" = 2,3
mail.sh link "$user" /auth/verify/ | grep -q '/auth/verify/'

step "Switch to log in" "Signed out, open Become a skipper and choose Log in under the title; the log-in form replaces it."
app.sh reset
maestro.sh flow switch-to-log-in <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Become a skipper'
- tapOn:
    text: 'Log in'
- extendedWaitUntil:
    visible:
      text: 'Welcome back'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Become a skipper'
    timeout: 20000
EOF
