# Log in with email and password and see your account on the Profile tab.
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
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Log in to see your trips, messages and account.' > /dev/null
ui.sh wait 'desc=Sign up' > /dev/null
ui.sh wait 'desc=Become a skipper' > /dev/null
ui.sh shot "$EVIDENCE/profile-signed-out.png"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Welcome back' > /dev/null

step "Refuse empty form" "Choose Log in with both fields empty; Enter your email and Enter your password show."
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Enter your email' > /dev/null
ui.sh wait 'text=Enter your password' > /dev/null
ui.sh shot "$EVIDENCE/empty-form.png"

step "Refuse wrong password" "Log in with a wrong password; Wrong email or password shows and the form stays."
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' 'Wrong-Pass-999'
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Wrong email or password' > /dev/null
ui.sh shot "$EVIDENCE/wrong-password.png"
test "$(tokens)" = "$before"

step "Too many attempts" "Log in while the backend answers 429; Too many attempts shows in place of the earlier message and the form stays."
fault.sh start POST /authentication/token 429
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Too many attempts. Please try again later.' > /dev/null
ui.sh gone 'text=Wrong email or password' > /dev/null
ui.sh shot "$EVIDENCE/too-many-attempts.png"
fault.sh stop

step "Log in" "Type the email again with a trailing space and log in with the right password; the form closes, Profile shows Verify Login and the email, and one more refresh token row exists."
ui.sh type 'desc=Email' "$user "
test "$(ui.sh text 'desc=Email')" = "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Verify Login' > /dev/null
ui.sh wait "text=$user" > /dev/null
ui.sh gone 'text=Welcome back' > /dev/null
ui.sh shot "$EVIDENCE/signed-in.png"
test "$(tokens)" = $((before + 1))

step "Show profile failure" "Reopen the app while the account request fails once; Profile says something went wrong, and Try again shows Verify Login."
fault.sh start GET /api/settings/personal 500
app.sh restart
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' 'desc=Log out' > /dev/null
ui.sh shot "$EVIDENCE/profile-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=Verify Login' > /dev/null
fault.sh stop

step "Switch to sign up" "Signed out, open Log in and choose Create an account; the sign-up form replaces it."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Create an account'
ui.sh wait 'text=Create your account' > /dev/null
ui.sh gone 'text=Welcome back' > /dev/null
