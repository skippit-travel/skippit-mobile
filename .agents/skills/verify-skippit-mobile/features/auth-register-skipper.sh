# Sign up as a skipper: a guest account that is also a business account.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/auth/register/skipper.tsx src/components/auth/register-form.tsx src/app/auth/registered.tsx
# covers: /auth/register/skipper, /auth/registered
# expects: Become a skipper on Profile opens the skipper sign-up form (skipper.tsx: SkipperRegisterScreen) -> Register skipper
# expects: a valid form creates a pending account with role.user and role.business and sends the verify email (skipper.tsx: SkipperRegisterScreen, register-form.tsx: RegisterForm) -> Register skipper
# expects: Log in under the title replaces the form with the log-in form (skipper.tsx: SkipperRegisterScreen) -> Switch to log in

user=verify-auth-register-skipper-${EPOCHSECONDS: -5}@example.com
terms='desc=I accept the terms and conditions'

step "Register skipper" "Open Become a skipper, fill the form and submit; Check your email shows and the pending account has role.user and role.business."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Become a skipper'
ui.sh wait 'text=Become a skipper' 'text=Already have an account? Log in' > /dev/null
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=First name' Verify
ui.sh type 'desc=Last name' Skipper
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh type 'desc=Repeat password' "$PASSWORD"
ui.sh scroll "$terms" > /dev/null
ui.sh tap "$terms"
ui.sh scroll 'desc=Create account' > /dev/null
ui.sh tap 'desc=Create account'
ui.sh wait 'text=Check your email' "text=We sent a confirmation link to $user. Open it to verify your email." > /dev/null
ui.sh shot "$EVIDENCE/registered.png"
test "$(db.sh "select status from skp_user where email = '$user'")" = PENDING
test "$(db.sh "select string_agg(role_fk::text, ',' order by role_fk) from skp_user_role_assoc a join skp_user u on u.id = a.user_fk where u.email = '$user'")" = 2,3
mail.sh link "$user" /auth/verify/ | grep -q '/auth/verify/'

step "Switch to log in" "Signed out, open Become a skipper and choose Log in under the title; the log-in form replaces it."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Become a skipper'
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Welcome back' > /dev/null
ui.sh gone 'text=Become a skipper' > /dev/null
