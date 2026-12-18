# Sign up with a provider from the sign-up screens, as a guest or as a skipper.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/social-login.ts src/components/auth/social-login.tsx src/app/auth/register/skipper.tsx src/app/auth/register/user.tsx src/utils/leave-auth.ts
# covers: /auth/register/user, /auth/register/skipper, /trips/[id]
# expects: Become a skipper lists the providers, and signing up with one gives a business account (skipper.tsx: SkipperRegisterScreen, social-login.ts: socialLogin) -> Sign up as a skipper
# expects: Create your account lists the providers, and signing up with one gives a guest account (user.tsx: UserRegisterScreen, social-login.ts: socialLogin) -> Sign up as a guest
# expects: a login or a sign-up that a link to a trip asked for goes back to that trip (social-login.tsx: SocialLogin, leave-auth.ts: leaveAuth, login.tsx: LoginScreen) -> Go back to a trip

seconds=${EPOCHSECONDS: -7}
roles() { db.sh "select string_agg(a.role_fk::text, ',' order by a.role_fk) from skp_user_role_assoc a join skp_user u on u.id = a.user_fk where u.google_id = '$1'"; }
claims() { echo "{\"sub\": \"$1\", \"email\": \"$1@example.com\", \"given_name\": \"Gerda\", \"family_name\": \"$2\"}"; }
cleanup() { social.sh stop; }

step "Sign up as a skipper" "Open Become a skipper and choose Google; Profile shows Gerda Skipper, whose account is a guest and a business one."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Become a skipper'
ui.sh wait 'text=Become a skipper' > /dev/null
social.sh google "$(claims "verify-social-up-s$seconds" Skipper)"
ui.sh scroll 'desc=Continue with Google' > /dev/null
ui.sh shot "$EVIDENCE/skipper.png"
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=Gerda Skipper' 'desc=Log out' > /dev/null
test "$(roles "verify-social-up-s$seconds")" = 2,3

step "Sign up as a guest" "Log out, open Sign up and choose Google; Profile shows Gerda Guest, whose account is a guest one."
ui.sh tap 'desc=Log out'
ui.sh tap 'desc=Sign up'
ui.sh wait 'text=Create your account' > /dev/null
social.sh google "$(claims "verify-social-up-g$seconds" Guest)"
ui.sh scroll 'desc=Continue with Google' > /dev/null
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=Gerda Guest' 'desc=Log out' > /dev/null
test "$(roles "verify-social-up-g$seconds")" = 3
ui.sh tap 'desc=Log out'

step "Go back to a trip" "Signed out, open a trip's link, go through Log in to Create an account and choose Google; the trip's screen answers, saying the guest has no such trip."
app.sh open trips/999999999
ui.sh wait 'text=Log in to see your trips.' > /dev/null
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Create an account'
ui.sh wait 'text=Create your account' > /dev/null
ui.sh scroll 'desc=Continue with Google' > /dev/null
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=We could not find this trip.' > /dev/null
ui.sh shot "$EVIDENCE/back-to-trip.png"
