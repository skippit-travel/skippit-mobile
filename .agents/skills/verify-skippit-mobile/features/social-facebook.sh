# Log in with Facebook, also when Facebook gives no email, and give the account an email in settings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/social-login.ts src/components/auth/social-login.tsx src/app/settings/personal.tsx src/app/settings/email.tsx
# covers: /auth/login, /settings/email
# expects: Facebook's access token logs the person in through the backend's Facebook login (social-login.ts: socialLogin) -> Log in without an email
# expects: an account whose provider gives no email works, and Personal & Security says Not set (social-login.ts: socialLogin, personal.tsx: PersonalSettingsScreen) -> Log in without an email
# expects: its owner can give it an email (email.tsx: EmailForm) -> Give it an email
# expects: a Facebook token the backend refuses shows We could not log you in with Facebook (social-login.tsx: SocialLogin) -> Refuse a bad token

new=verify-social-facebook-${EPOCHSECONDS: -5}@example.com
FIONA=200000000000001
forget_fiona() { db.sh "update skp_user set facebook_id = 'gone-' || id, status = 'DELETED' where facebook_id = '$FIONA'" > /dev/null; }
cleanup() { social.sh stop; forget_fiona; }

step "Refuse a bad token" "Choose Facebook with a token the backend refuses; the app says the login failed."
forget_fiona
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
social.sh facebook raw '{"fbAccessToken": "stub-facebook-no-profile"}'
ui.sh tap 'desc=Continue with Facebook'
ui.sh wait 'text=We could not log you in with Facebook. Please try again.' > /dev/null

step "Log in without an email" "Choose Facebook as a person whose profile has no email; Profile shows Fiona Facebook, and Personal & Security says the email is not set."
social.sh facebook raw '{"fbAccessToken": "stub-facebook-no-email"}'
fault.sh start
ui.sh tap 'desc=Continue with Facebook'
ui.sh wait 'text=Fiona Facebook' 'desc=Log out' > /dev/null
fault.sh log | grep -q 'POST /authentication/facebook/login -> 200'
ui.sh tap 'desc=Personal & Security'
ui.sh wait 'desc=Name, Fiona Facebook' 'desc=Email, Not set' > /dev/null
ui.sh shot "$EVIDENCE/no-email.png"

step "Give it an email" "Open Email, type one and save; Personal & Security shows it."
ui.sh tap 'desc~=^Email,'
ui.sh type 'desc=Email' "$new"
ui.sh tap 'desc=Save'
ui.sh wait "desc=Email, $new" > /dev/null
test "$(db.sh "select email from skp_user where facebook_id = '$FIONA'")" = "$new"
ui.sh shot "$EVIDENCE/email.png"
