# Verify your email by opening the emailed link in the app, and get signed in.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/verify/[token].tsx src/app/+native-intent.tsx src/actions/api.ts src/auth/auth-store.ts
# covers: /auth/verify/[token]
# expects: the emailed link confirms the account and shows Email verified ([token].tsx: VerifyEmailScreen, +native-intent.tsx: redirectSystemPath) -> Confirm email
# expects: a server error while confirming says something went wrong, and Try again confirms the account ([token].tsx: VerifyEmailScreen) -> Confirm email
# expects: confirming signs the app in with the tokens it returns (api.ts: request, auth-store.ts: startSession) -> Confirm email, Continue
# expects: Continue to Skippit closes the screen on the tabs, signed in ([token].tsx: VerifyEmailScreen) -> Continue
# expects: a used token opened in a fresh app shows We could not verify your email from the 403 ([token].tsx: VerifyEmailScreen) -> Refuse used link

user=verify-auth-confirm-email-${EPOCHSECONDS: -5}@example.com
account.sh register "$user" user Verify Confirm > /dev/null
link=$(mail.sh link "$user" /auth/verify/)
id=$(account.sh id "$user")
tokens() { db.sh "select count(*) from skp_refresh_token where user_fk = $id"; }
before=$(tokens)
cleanup() { fault.sh stop; }

step "Confirm email" "Open the link in the email signed out while the first confirmation fails with 500; Try again shows Email verified, the account is active and a refresh token is stored."
app.sh reset
fault.sh start PUT /authentication/confirm 500
app.sh link "$link"
maestro.sh flow confirm-email <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not verify your email'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: confirm-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Email verified'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Thanks for confirming your email\\. Your account is ready\\.'
    timeout: 20000
- takeScreenshot: verified
EOF
mv "$VERIFY_DIR/confirm-failed.png" "$EVIDENCE/confirm-failed.png"
mv "$VERIFY_DIR/verified.png" "$EVIDENCE/verified.png"
test "$(db.sh "select status || ' ' || confirmed_email from skp_user where id = $id")" = "ACTIVE $user"
test "$(tokens)" = $((before + 1))

step "Continue" "Choose Continue to Skippit; the tabs show and Profile has Verify Confirm."
maestro.sh flow continue <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Continue to Skippit'
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Verify Confirm'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
EOF

step "Refuse used link" "Reopen the app and open the same link again; We could not verify your email shows."
app.sh restart
app.sh link "$link"
maestro.sh flow refuse-used-link <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not verify your email'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'The link may have expired or already been used\\.'
    timeout: 20000
- takeScreenshot: used-link
EOF
mv "$VERIFY_DIR/used-link.png" "$EVIDENCE/used-link.png"
