# Ask for a password reset link by email from the log-in screen.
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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh tap 'text=Forgot password?'
ui.sh wait 'text=Reset your password' 'text=Enter your email and we will send you a link to choose a new password.' > /dev/null

step "Refuse empty email" "Choose Send reset link with no email; Enter your email shows."
ui.sh tap 'desc=Send reset link'
ui.sh wait 'text=Enter your email' > /dev/null

step "Show failure" "Send the link while the backend answers 500; We could not send the reset link shows and the form stays."
fault.sh start POST /authentication/forgot 500
ui.sh type 'desc=Email' "$user"
ui.sh tap 'desc=Send reset link'
ui.sh wait 'text=We could not send the reset link. Please try again.' 'desc=Send reset link' > /dev/null
ui.sh shot "$EVIDENCE/send-failed.png"
fault.sh log | grep -q 'POST /authentication/forgot -> 500'
fault.sh stop

step "Too many attempts" "Send the link while the backend answers 429; Too many attempts shows in place of the earlier message and the form stays."
fault.sh start POST /authentication/forgot 429
ui.sh tap 'desc=Send reset link'
ui.sh wait 'text=Too many attempts. Please try again later.' 'desc=Send reset link' > /dev/null
ui.sh gone 'text=We could not send the reset link. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/too-many-attempts.png"
fault.sh stop

step "Send link" "Send the link again; Check your inbox shows, the form is gone, and Mailpit has a change-password link with the stored token."
before=$(mail.sh count "$user")
ui.sh tap 'desc=Send reset link'
ui.sh wait 'text=Check your inbox. We sent you a link to change your password.' > /dev/null
ui.sh gone 'desc=Send reset link' > /dev/null
ui.sh shot "$EVIDENCE/sent.png"
wait_for 30 sh -c "test \"\$(mail.sh count '$user')\" -gt $before"
token=$(mail.sh token "$user" /auth/forgot/change)
test "$(db.sh "select forgot_password_token from skp_user where email = '$user'")" = "$token"
mail.sh link "$user" /auth/forgot/change > "$EVIDENCE/reset-link.txt"

step "Back to log in" "Choose Back to log in; the log-in form shows again."
ui.sh tap 'text=Back to log in'
ui.sh wait 'text=Welcome back' > /dev/null
