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
maestro.sh flow sign-up-as-a-skipper <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Become a skipper'
- extendedWaitUntil:
    visible:
      text: 'Email'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Become a skipper'
    timeout: 20000
EOF
social.sh google "$(claims "verify-social-up-s$seconds" Skipper)"
maestro.sh flow sign-up-as-a-skipper-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Continue with Google'
    direction: DOWN
    timeout: 20000
- takeScreenshot: skipper
- tapOn:
    text: 'Continue with Google'
- extendedWaitUntil:
    visible:
      text: 'Gerda Skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
EOF
mv "$VERIFY_DIR/skipper.png" "$EVIDENCE/skipper.png"
test "$(roles "verify-social-up-s$seconds")" = 2,3

step "Sign up as a guest" "Log out, open Sign up and choose Google; Profile shows Gerda Guest, whose account is a guest one."
maestro.sh flow sign-up-as-a-guest <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log out'
- tapOn:
    text: 'Sign up'
- extendedWaitUntil:
    visible:
      text: 'Create your account'
    timeout: 20000
EOF
social.sh google "$(claims "verify-social-up-g$seconds" Guest)"
maestro.sh flow sign-up-as-a-guest-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Continue with Google'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Continue with Google'
- extendedWaitUntil:
    visible:
      text: 'Gerda Guest'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log out'
    timeout: 20000
EOF
test "$(roles "verify-social-up-g$seconds")" = 3
maestro.sh flow sign-up-as-a-guest-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log out'
EOF

step "Go back to a trip" "Signed out, open a trip's link, go through Log in to Create an account and choose Google; the trip's screen answers, saying the guest has no such trip."
app.sh open trips/999999999
maestro.sh flow go-back-to-a-trip <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips\\.'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Create an account'
- extendedWaitUntil:
    visible:
      text: 'Create your account'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Continue with Google'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Continue with Google'
- extendedWaitUntil:
    visible:
      text: 'We could not find this trip\\.'
    timeout: 20000
- takeScreenshot: back-to-trip
EOF
mv "$VERIFY_DIR/back-to-trip.png" "$EVIDENCE/back-to-trip.png"
