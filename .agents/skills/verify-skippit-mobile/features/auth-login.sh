# Log in with email and password and see your account on the Profile tab.
# deadline: 300
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/login.tsx src/app/(tabs)/profile.tsx src/auth/auth-store.ts src/actions/api.ts src/actions/backend-client.ts
# covers: /auth/login, /profile
# expects: signed out, Profile offers Log in, Sign up and Become a skipper (profile.tsx: ProfileScreen) -> Open log in
# expects: an empty form shows Enter your email and Enter your password (login.tsx: validate) -> Refuse empty form
# expects: a wrong password shows Wrong email or password from the 403 (login.tsx: LoginScreen) -> Refuse wrong password
# expects: a refused login after too many failures shows Too many attempts. Please try again later. from the 429 (login.tsx: LoginScreen) -> Too many attempts
# expects: a correct login closes the form and Profile shows the name and email (login.tsx: LoginScreen, profile.tsx: ProfileScreen) -> Log in
# expects: an email typed with a trailing space logs in, as the field drops spaces (login.tsx: LoginScreen) -> Log in
# expects: when the account fails to load, Profile says so and Try again loads it (profile.tsx: ProfileScreen) -> Show profile failure
# expects: a login stores a refresh token for the device (auth-store.ts: startSession, api.ts: request) -> Log in
# expects: Create an account opens the sign-up form in place of the log-in form (login.tsx: LoginScreen) -> Switch to sign up

user=verify-auth-login-1@example.com
account.sh create "$user" user Verify Login > /dev/null
id=$(account.sh id "$user")
tokens() { db.sh "select count(*) from skp_refresh_token where user_fk = $id"; }
before=$(tokens)
cleanup() { fault.sh stop; }

step "Open log in" "Open Profile signed out; it offers Log in, Sign up and Become a skipper, and Log in opens the form."
app.sh reset
maestro.sh flow open-log-in <<EOF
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
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sign up'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Become a skipper'
    timeout: 20000
- takeScreenshot: profile-signed-out
- tapOn:
    text: 'Log in'
- extendedWaitUntil:
    visible:
      text: 'Welcome back'
    timeout: 20000
EOF
mv "$VERIFY_DIR/profile-signed-out.png" "$EVIDENCE/profile-signed-out.png"

step "Refuse empty form" "Choose Log in with both fields empty; Enter your email and Enter your password show."
maestro.sh flow refuse-empty-form <<EOF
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
      text: 'Enter your email'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter your password'
    timeout: 20000
- takeScreenshot: empty-form
EOF
mv "$VERIFY_DIR/empty-form.png" "$EVIDENCE/empty-form.png"

step "Refuse wrong password" "Log in with a wrong password; Wrong email or password shows and the form stays."
maestro.sh flow refuse-wrong-password <<EOF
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
    text: 'Password'
- eraseText: 50
- inputText: 'Wrong-Pass-999'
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
      text: 'Wrong email or password'
    timeout: 20000
- takeScreenshot: wrong-password
EOF
mv "$VERIFY_DIR/wrong-password.png" "$EVIDENCE/wrong-password.png"
test "$(tokens)" = "$before"

step "Too many attempts" "Log in while the backend answers 429; Too many attempts shows in place of the earlier message and the form stays."
fault.sh start POST /authentication/token 429
maestro.sh flow too-many-attempts <<EOF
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
      text: 'Too many attempts\\. Please try again later\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Wrong email or password'
    timeout: 20000
- takeScreenshot: too-many-attempts
EOF
mv "$VERIFY_DIR/too-many-attempts.png" "$EVIDENCE/too-many-attempts.png"
fault.sh stop

step "Log in" "Type the email again with a trailing space and log in with the right password; the form closes, Profile shows Verify Login and the email, and one more refresh token row exists."
maestro.sh flow log-in <<EOF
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
- inputText: '$user '
EOF
test "$(ui.sh text 'desc=Email')" = "$user"
maestro.sh flow log-in-2 <<EOF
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
- extendedWaitUntil:
    visible:
      text: 'Verify Login'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Welcome back'
    timeout: 20000
- takeScreenshot: signed-in
EOF
mv "$VERIFY_DIR/signed-in.png" "$EVIDENCE/signed-in.png"
test "$(tokens)" = $((before + 1))

step "Show profile failure" "Reopen the app while the account request fails once; Profile says something went wrong, and Try again shows Verify Login."
fault.sh start GET /api/settings/personal 500
app.sh restart
maestro.sh flow show-profile-failure <<EOF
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
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
- takeScreenshot: profile-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Verify Login'
    timeout: 20000
EOF
mv "$VERIFY_DIR/profile-failed.png" "$EVIDENCE/profile-failed.png"
fault.sh stop

step "Switch to sign up" "Signed out, open Log in and choose Create an account; the sign-up form replaces it."
app.sh reset
maestro.sh flow switch-to-sign-up <<EOF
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
    text: 'Create an account'
- extendedWaitUntil:
    visible:
      text: 'Create your account'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Welcome back'
    timeout: 20000
EOF
