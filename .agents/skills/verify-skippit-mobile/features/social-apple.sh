# Log in with Apple, and add your name when Apple does not give it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/social-login.ts src/components/auth/social-login.tsx src/app/settings/name.tsx
# covers: /auth/login, /settings/name
# expects: the name Apple gives the first time becomes the account's name (social-login.ts: socialLogin) -> Log in with a name
# expects: an account without a name gets the name screen right after the login (social-login.tsx: SocialLogin, isNameMissing) -> Add a missing name
# expects: saving the name goes back to where the login started, and Profile shows it (name.tsx: NameForm) -> Add a missing name
# expects: an account that has a name does not get the name screen (social-login.tsx: isNameMissing) -> Log in with a name
# expects: when the name cannot be checked, the login goes on (social-login.tsx: isNameMissing) -> Log in when the name check fails
# expects: the native Apple button and dialog, and the name Apple sends (social-button.tsx: SocialButton, social-login.ts: signInWithApple) -> not driven: they exist on iOS only, which needs macOS or an Apple device

named=verify-social-apple-a${EPOCHSECONDS: -7}
nameless=verify-social-apple-b${EPOCHSECONDS: -7}
names() { db.sh "select coalesce(d.first_name, '') || '|' || coalesce(d.last_name, '') from skp_user u join skp_user_details d on d.id = u.user_details_fk where u.apple_id = '$1'"; }
sub() { echo "{\"sub\": \"$1\", \"email\": \"$1@privaterelay.appleid.com\"}"; }
cleanup() { fault.sh stop; social.sh stop; }

step "Log in with a name" "Choose Apple, which gives the name Ada Apple; Profile shows it at once."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
social.sh apple "$(sub "$named")" '{"firstName": "Ada", "lastName": "Apple"}'
ui.sh tap 'desc=Continue with Apple'
ui.sh wait 'text=Ada Apple' 'desc=Log out' > /dev/null
test "$(names "$named")" = 'Ada|Apple'
ui.sh shot "$EVIDENCE/named.png"

step "Add a missing name" "Log out and choose Apple as a person whose name Apple does not give; the name screen shows, and after saving Nina Newname, Profile shows it."
ui.sh tap 'desc=Log out'
ui.sh tap 'desc=Log in'
social.sh apple "$(sub "$nameless")"
ui.sh tap 'desc=Continue with Apple'
ui.sh wait 'text=Your name' 'desc=First name' > /dev/null
ui.sh shot "$EVIDENCE/missing-name.png"
test "$(names "$nameless")" = '|'
ui.sh type 'desc=First name' Nina
ui.sh type 'desc=Last name' Newname
ui.sh tap 'desc=Save'
ui.sh wait 'text=Nina Newname' 'desc=Log out' > /dev/null
test "$(names "$nameless")" = 'Nina|Newname'
ui.sh shot "$EVIDENCE/name-added.png"

step "Log in when the name check fails" "Log out and choose Apple again while the account's details fail to load once; the login goes on to Profile without the name screen."
ui.sh tap 'desc=Log out'
ui.sh tap 'desc=Log in'
fault.sh start GET /api/settings/personal 500
ui.sh tap 'desc=Continue with Apple'
ui.sh wait 'desc=Log out' > /dev/null
test "$(ui.sh has 'text=Your name' && echo shown || echo absent)" = absent
