# See the backend's reasons when it refuses a sign-up: an email it does not accept, one that has an account, or too many attempts.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/auth/register-form.tsx src/components/general/checkbox-field.tsx src/components/general/alert.tsx
# covers: /auth/register/user
# expects: an email the backend's validation refuses shows its message from the 400 errors (register-form.tsx: errorsOf) -> Show server validation
# expects: an email that has an account shows There is already an account with this email from the 409 (register-form.tsx: errorsOf) -> Refuse taken email
# expects: a 429 from the backend shows Too many attempts. Please try again later. (register-form.tsx: errorsOf) -> Too many attempts

cleanup() { fault.sh stop; }

taken=verify-auth-register-errors-taken@example.com
account.sh create "$taken" user Verify Taken > /dev/null
terms='desc=I accept the terms and conditions'

step "Show server validation" "Register verify..dots@example.com, which the form accepts and the backend refuses; its message shows."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Sign up'
ui.sh type 'desc=Email' verify..dots@example.com
ui.sh type 'desc=First name' Verify
ui.sh type 'desc=Last name' Guest
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh type 'desc=Repeat password' "$PASSWORD"
ui.sh scroll "$terms" > /dev/null
ui.sh tap "$terms"
test "$(ui.sh checked "$terms")" = true
ui.sh scroll 'desc=Create account' > /dev/null
ui.sh tap 'desc=Create account'
ui.sh wait 'text=Email does not have proper format' > /dev/null
ui.sh shot "$EVIDENCE/server-validation.png"

step "Refuse taken email" "Change the email to one that has an account; There is already an account with this email shows in place of the earlier message."
ui.sh scroll 'desc=Email' 8 up > /dev/null
ui.sh type 'desc=Email' "$taken"
ui.sh scroll 'desc=Create account' > /dev/null
ui.sh tap 'desc=Create account'
ui.sh wait 'text=There is already an account with this email' > /dev/null
ui.sh gone 'text=Email does not have proper format' > /dev/null
ui.sh shot "$EVIDENCE/taken-email.png"

step "Too many attempts" "Choose Create account again while the backend answers 429; Too many attempts shows in place of the earlier message."
fault.sh start POST /authentication/register 429
ui.sh tap 'desc=Create account'
ui.sh wait 'text=Too many attempts. Please try again later.' > /dev/null
ui.sh gone 'text=There is already an account with this email' > /dev/null
ui.sh shot "$EVIDENCE/too-many-attempts.png"
fault.sh stop
