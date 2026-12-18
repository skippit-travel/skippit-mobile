# Open Personal & Security from Profile and see your account's name, email and password date.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/personal.tsx src/components/settings/settings-screen.tsx src/components/settings/settings-row.tsx src/app/(tabs)/profile.tsx
# covers: /profile, /settings/personal
# expects: Profile shows the account's initial, name and email, and opens Personal & Security (profile.tsx: ProfileScreen) -> Open it from Profile
# expects: Personal & Security lists the name, the email and when the password last changed (personal.tsx: PersonalSettingsScreen, settings-row.tsx: SettingsRow) -> Log in from it
# expects: an account without a name or an email shows Not set for both (personal.tsx: PersonalSettingsScreen) -> Show missing values
# expects: when the account does not load, the screen says so and Try again loads it (settings-screen.tsx: Settings) -> Recover from a failure
# expects: signed out, the screen asks to log in and comes back after it (settings-screen.tsx: SettingsScreen) -> Ask to log in, Log in from it

user=verify-settings-personal-1@example.com
account.sh create "$user" user Verify Personal > /dev/null
id=$(account.sh id "$user")
named() { db.sh "with d as (update skp_user_details set first_name = $1, last_name = $2 where id = (select user_details_fk from skp_user where id = $id)) update skp_user set email = $3 where id = $id" > /dev/null; }
cleanup() { fault.sh stop; named "'Verify'" "'Personal'" "'$user'"; }

step "Ask to log in" "Signed out, open skippit://settings/personal; the screen asks to log in."
app.sh reset
app.sh open settings/personal
ui.sh wait 'text=Log in to see your account.' 'desc=Log in' > /dev/null
ui.sh shot "$EVIDENCE/signed-out.png"

step "Log in from it" "Log in from that screen; Personal & Security opens and lists the name, the email and the password's date."
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Name, Verify Personal' "desc=Email, $user" 'desc~=^Change password, Last changed [0-9]{1,2} [A-Z][a-z]{2} 20[0-9]{2}$' 'desc=Delete account' > /dev/null
ui.sh shot "$EVIDENCE/personal.png"

step "Open it from Profile" "Go back and open Profile; it shows the initial, name and email, and Personal & Security opens from it."
ui.sh tap 'desc=Navigate up'
ui.sh tap 'desc=Profile'
ui.sh wait 'text=V' 'text=Verify Personal' "text=$user" > /dev/null
ui.sh shot "$EVIDENCE/profile.png"
ui.sh tap 'desc=Personal & Security'
ui.sh wait 'desc=Name, Verify Personal' > /dev/null

step "Show missing values" "With no name and no email on the account, reopen the screen; both rows say Not set."
named null null null
app.sh restart
app.sh open settings/personal
ui.sh wait 'desc=Name, Not set' 'desc=Email, Not set' > /dev/null
ui.sh shot "$EVIDENCE/missing.png"
named "'Verify'" "'Personal'" "'$user'"

step "Recover from a failure" "Open the screen while the account fails to load; it says something went wrong, and Try again shows the account."
fault.sh start GET /api/settings/personal 500
app.sh restart
app.sh open settings/personal
ui.sh wait 'text=Something went wrong. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'desc=Name, Verify Personal' > /dev/null
