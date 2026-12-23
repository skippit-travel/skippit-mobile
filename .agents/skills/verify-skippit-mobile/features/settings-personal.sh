# Open Personal & Security from Profile and see your account's name, email and password date.
# deadline: 210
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
maestro.sh flow ask-to-log-in <<EOF
- extendedWaitUntil:
    visible:
      text: 'Log in to see your account\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
- takeScreenshot: signed-out
EOF
mv "$VERIFY_DIR/signed-out.png" "$EVIDENCE/signed-out.png"

step "Log in from it" "Log in from that screen; Personal & Security opens and lists the name, the email and the password's date."
maestro.sh flow log-in-from-it <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$user'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Password'
- eraseText: 50
- inputText: '$PASSWORD'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- extendedWaitUntil:
    visible:
      text: 'Name, Verify Personal'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Email, $user'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Change password, Last changed [0-9]{1,2} [A-Z][a-z]{2} 20[0-9]{2}\$'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete account'
    timeout: 20000
- takeScreenshot: personal
EOF
mv "$VERIFY_DIR/personal.png" "$EVIDENCE/personal.png"

step "Open it from Profile" "Go back and open Profile; it shows the initial, name and email, and Personal & Security opens from it."
maestro.sh flow open-it-from-profile <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'V'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Verify Personal'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
- takeScreenshot: profile
- tapOn:
    text: 'Personal & Security'
- extendedWaitUntil:
    visible:
      text: 'Name, Verify Personal'
    timeout: 20000
EOF
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"

step "Show missing values" "With no name and no email on the account, reopen the screen; both rows say Not set."
named null null null
app.sh restart
app.sh open settings/personal
maestro.sh flow show-missing-values <<EOF
- extendedWaitUntil:
    visible:
      text: 'Name, Not set'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Email, Not set'
    timeout: 20000
- takeScreenshot: missing
EOF
mv "$VERIFY_DIR/missing.png" "$EVIDENCE/missing.png"
named "'Verify'" "'Personal'" "'$user'"

step "Recover from a failure" "Open the screen while the account fails to load; it says something went wrong, and Try again shows the account."
fault.sh start GET /api/settings/personal 500
app.sh restart
app.sh open settings/personal
maestro.sh flow recover-from-a-failure <<EOF
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Name, Verify Personal'
    timeout: 20000
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
