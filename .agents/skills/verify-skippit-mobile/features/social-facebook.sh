# Log in with Facebook, also when Facebook gives no email, and give the account an email in settings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/social-login.ts src/components/auth/social-login.tsx src/app/settings/personal.tsx src/app/settings/email.tsx
# covers: /auth/login, /settings/email
# expects: Facebook's access token logs the person in through the backend's Facebook login (social-login.ts: socialLogin) -> Log in without an email
# expects: an account whose provider gives no email works, and Personal & Security says Not set (social-login.ts: socialLogin, personal.tsx: PersonalSettingsScreen) -> Log in without an email
# expects: its owner can give it an email (email.tsx: EmailForm) -> Give it an email
# expects: a Facebook token the backend refuses shows We could not log you in with Facebook (social-login.tsx: SocialLogin) -> Refuse a bad token

new=verify-social-facebook-${EPOCHSECONDS: -5}@example.com
FIONA=200000000000001
forget_fiona() { db.sh "update skp_user set facebook_id = 'gone-' || id, status = 'DELETED' where facebook_id = '$FIONA'" > /dev/null; }
cleanup() { social.sh stop; forget_fiona; }

step "Refuse a bad token" "Choose Facebook with a token the backend refuses; the app says the login failed."
forget_fiona
app.sh reset
maestro.sh flow refuse-a-bad-token <<EOF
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
EOF
social.sh facebook raw '{"fbAccessToken": "stub-facebook-no-profile"}'
maestro.sh flow refuse-a-bad-token-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Continue with Facebook'
- extendedWaitUntil:
    visible:
      text: 'We could not log you in with Facebook\\. Please try again\\.'
    timeout: 20000
EOF

step "Log in without an email" "Choose Facebook as a person whose profile has no email; Profile shows Fiona Facebook, and Personal & Security says the email is not set."
social.sh facebook raw '{"fbAccessToken": "stub-facebook-no-email"}'
fault.sh start
maestro.sh flow log-in-without-an-email <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Continue with Facebook'
- extendedWaitUntil:
    visible:
      text: 'Fiona Facebook'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
EOF
fault.sh log | grep -q 'POST /authentication/facebook/login -> 200'
maestro.sh flow log-in-without-an-email-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Personal & Security'
- extendedWaitUntil:
    visible:
      text: 'Name, Fiona Facebook'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Email, Not set'
    timeout: 20000
- takeScreenshot: no-email
EOF
mv "$VERIFY_DIR/no-email.png" "$EVIDENCE/no-email.png"

step "Give it an email" "Open Email, type one and save; Personal & Security shows it."
maestro.sh flow give-it-an-email <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Email,.*'
- tapOn:
    text: 'Email'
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
      text: 'Email, $new'
    timeout: 20000
EOF
test "$(db.sh "select email from skp_user where facebook_id = '$FIONA'")" = "$new"
maestro.sh flow give-it-an-email-2 <<EOF
- takeScreenshot: email
EOF
mv "$VERIFY_DIR/email.png" "$EVIDENCE/email.png"
