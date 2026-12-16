# Log in with Google, as a new person or again, and see why when it does not work.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/social-login.ts src/components/auth/social-login.tsx src/components/auth/social-button.tsx src/app/auth/login.tsx
# covers: /auth/login
# expects: the log-in screen lists Google, Facebook and Apple under the form (login.tsx: LoginScreen, social-login.tsx: SocialLogin) -> Cancel
# expects: closing Google's dialog keeps the log-in screen without an error (social-login.ts: socialLogin, social-login.tsx: SocialLogin) -> Cancel
# expects: a failing SDK and an ID token the backend refuses show We could not log you in with Google (social-login.tsx: SocialLogin) -> Show failures
# expects: a Google account the backend does not know gets an account with its name, starts a session and registers the device for push (social-login.ts: socialLogin, social-login.tsx: SocialLogin) -> Log in the first time
# expects: the same Google account gets the same account the next time (social-login.ts: socialLogin) -> Log in again
# expects: an account that is deleted or disabled says it is no longer active (social-login.tsx: SocialLogin) -> Refuse an inactive account

sub=verify-social-google-${EPOCHSECONDS: -7}
claims="{\"sub\": \"$sub\", \"email\": \"$sub@example.com\", \"given_name\": \"Gerda\", \"family_name\": \"Google\"}"
users() { db.sh "select count(*) from skp_user where google_id = '$sub'"; }
token() { db.sh "select d.token from skp_push_device d join skp_user u on u.id = d.user_fk where u.google_id = '$sub'"; }
registered() { test "$(token)" = "$PUSH_TOKEN"; }
called() { fault.sh log | grep -q "$1"; }
cleanup() { fault.sh stop; social.sh stop; }

step "Cancel" "Open Log in; it lists the three providers. Choose Google and close its dialog: the screen stays, with no error."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Continue with Google' 'desc=Continue with Facebook' 'desc=Continue with Apple' > /dev/null
ui.sh shot "$EVIDENCE/log-in.png"
social.sh google cancel
fault.sh start
ui.sh tap 'desc=Continue with Google'
wait_for 10 called '/__proxy/social/google -> 204'
ui.sh wait 'text=Welcome back' 'desc=Continue with Google' > /dev/null
test "$(ui.sh has 'text~=^We could not log you in' && echo shown || echo absent)" = absent

step "Show failures" "Choose Google while its SDK fails, then with an ID token the backend refuses (404); both say the login failed, and nobody is signed in."
social.sh google fail
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=We could not log you in with Google. Please try again.' > /dev/null
social.sh google "{\"sub\": \"$sub\", \"aud\": \"some-other-app\"}"
fault.sh start
ui.sh tap 'desc=Continue with Google'
wait_for 10 called 'POST /authentication/google/id-token -> 404'
ui.sh wait 'text=We could not log you in with Google. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/refused-token.png"
test "$(users)" = 0

step "Log in the first time" "Choose Google with a valid ID token; Profile shows Gerda Google, and the device is registered for push."
social.sh google "$claims"
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=Gerda Google' 'desc=Log out' > /dev/null
ui.sh shot "$EVIDENCE/signed-in.png"
test "$(users)" = 1
wait_for 10 registered
id=$(db.sh "select id from skp_user where google_id = '$sub'")
test "$(db.sh "select string_agg(role_fk::text, ',' order by role_fk) from skp_user_role_assoc where user_fk = $id")" = 3

step "Log in again" "Log out and choose Google again; it is the same account."
ui.sh tap 'desc=Log out'
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=Gerda Google' > /dev/null
test "$(users)" = 1

step "Refuse an inactive account" "Log out, delete the account and choose Google; the app says the account is no longer active."
ui.sh tap 'desc=Log out'
ui.sh wait 'desc=Log in' > /dev/null
db.sh "update skp_user set status = 'DELETED' where id = $id" > /dev/null
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Continue with Google'
ui.sh wait 'text=The account you use with Google is no longer active.' > /dev/null
ui.sh shot "$EVIDENCE/inactive.png"
