# Verify your email by opening the emailed link in the app, and get signed in.
# touches: src/app/auth/verify/[token].tsx src/actions/api.ts src/auth/auth-store.ts
# covers: /auth/verify/[token]
# expects: the emailed link's token opened as skippit://auth/verify/<token> confirms the account and shows Email verified ([token].tsx: VerifyEmailScreen) -> Confirm email
# expects: confirming signs the app in with the tokens it returns (api.ts: request, auth-store.ts: startSession) -> Confirm email, Continue
# expects: Continue to Skippit closes the screen on the tabs, signed in ([token].tsx: VerifyEmailScreen) -> Continue
# expects: a used token opened in a fresh app shows We could not verify your email from the 403 ([token].tsx: VerifyEmailScreen) -> Refuse used link

user=verify-auth-confirm-email-${EPOCHSECONDS: -5}@example.com
account.sh register "$user" user Verify Confirm > /dev/null
token=$(mail.sh token "$user" /auth/verify/)
id=$(account.sh id "$user")
tokens() { db.sh "select count(*) from skp_refresh_token where user_fk = $id"; }
before=$(tokens)

step "Confirm email" "Open skippit://auth/verify/<emailed token> signed out; Email verified shows, the account is active and a refresh token is stored."
app.sh reset
app.sh open "auth/verify/$token"
ui.sh wait 'text=Email verified' 'text=Thanks for confirming your email. Your account is ready.' > /dev/null
ui.sh shot "$EVIDENCE/verified.png"
test "$(db.sh "select status || ' ' || confirmed_email from skp_user where id = $id")" = "ACTIVE $user"
test "$(tokens)" = $((before + 1))

step "Continue" "Choose Continue to Skippit; the tabs show and Profile has Verify Confirm."
ui.sh tap 'desc=Continue to Skippit'
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Verify Confirm' "text=$user" > /dev/null

step "Refuse used link" "Reopen the app and open the same link again; We could not verify your email shows."
app.sh restart
app.sh open "auth/verify/$token"
ui.sh wait 'text=We could not verify your email' 'text=The link may have expired or already been used.' > /dev/null
ui.sh shot "$EVIDENCE/used-link.png"
