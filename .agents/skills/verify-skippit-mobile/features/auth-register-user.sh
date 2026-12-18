# Create a guest account, land on the check-your-email screen and stay signed in.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/register/user.tsx src/components/auth/register-form.tsx src/app/auth/registered.tsx src/auth/auth-store.ts
# covers: /auth/register/user, /auth/registered
# expects: a valid form creates a pending role.user account and sends the verify email (register-form.tsx: RegisterForm, user.tsx: UserRegisterScreen) -> Register
# expects: after registering, Check your email names the address and the app is signed in (registered.tsx: RegisteredScreen, auth-store.ts: startSession) -> Register
# expects: Continue to Skippit closes the flow on Profile with the new account (registered.tsx: RegisteredScreen) -> Continue

user=verify-auth-register-user-${EPOCHSECONDS: -5}@example.com
terms='desc=I accept the terms and conditions'

step "Register" "Register a new email; Check your email names it, the account is pending with role.user, the verify email is sent and a refresh token is stored."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Sign up'
ui.sh wait 'text=Create your account' > /dev/null
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=First name' Verify
ui.sh type 'desc=Last name' Guest
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh type 'desc=Repeat password' "$PASSWORD"
ui.sh scroll "$terms" > /dev/null
ui.sh tap "$terms"
ui.sh scroll 'desc=Create account' > /dev/null
ui.sh tap 'desc=Create account'
ui.sh wait 'text=Check your email' "text=We sent a confirmation link to $user. Open it to verify your email." > /dev/null
ui.sh shot "$EVIDENCE/registered.png"
test "$(db.sh "select status from skp_user where email = '$user'")" = PENDING
test "$(db.sh "select string_agg(role_fk::text, ',') from skp_user_role_assoc a join skp_user u on u.id = a.user_fk where u.email = '$user'")" = 3
mail.sh link "$user" /auth/verify/ | tee "$EVIDENCE/verify-link.txt" | grep -q '/auth/verify/'
test "$(db.sh "select count(*) from skp_refresh_token t join skp_user u on u.id = t.user_fk where u.email = '$user'")" = 1

step "Continue" "Choose Continue to Skippit; the flow closes on Profile, which shows Verify Guest and the email."
ui.sh tap 'desc=Continue to Skippit'
ui.sh wait 'text=Verify Guest' "text=$user" > /dev/null
ui.sh shot "$EVIDENCE/profile.png"
