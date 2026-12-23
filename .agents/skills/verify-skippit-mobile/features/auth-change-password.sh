# Change your password from Personal & Security while signed in, and stay signed in on this device.
# deadline: 450
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/password.tsx src/app/settings/personal.tsx src/actions/backend-client.ts src/actions/api.ts src/auth/auth-store.ts
# covers: /settings/password, /settings/personal
# expects: Change password on Personal & Security opens the change-password form (personal.tsx: PersonalSettingsScreen) -> Open form
# expects: empty fields, a new password under 8 characters and a different repeat are refused (password.tsx: validate) -> Refuse bad values
# expects: a wrong current password shows Your current password is not correct from the 400 (password.tsx: ChangePasswordScreen) -> Refuse wrong password
# expects: a backend failure shows Your change could not be saved (password.tsx: ChangePasswordScreen) -> Show failure
# expects: a valid change shows Your password is changed and clears the form (password.tsx: ChangePasswordScreen, onSubmit) -> Change password
# expects: the backend deletes the old refresh tokens and returns a new one in the body, which the app stores (backend-client.ts: backendFetch, api.ts: request, auth-store.ts: startSession) -> Change password, Stay signed in

user=verify-auth-change-password-${EPOCHSECONDS: -5}@example.com
new_password=Verify-Pass-5678
account.sh create "$user" user Verify Change > /dev/null
id=$(account.sh id "$user")
tokens() { db.sh "select count(*) from skp_refresh_token where user_fk = $id"; }
cleanup() { fault.sh stop; }

step "Open form" "Log in, open Personal & Security and choose Change password; the form shows."
app.sh reset
maestro.sh flow open-form <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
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
- tapOn:
    text: 'Personal & Security'
- tapOn:
    text: '^Change password.*'
- extendedWaitUntil:
    visible:
      text: 'Current password'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Save'
    timeout: 20000
EOF

step "Refuse bad values" "Save empty, then a 6-character new password with a different repeat; each field says why."
maestro.sh flow refuse-bad-values <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Enter your current password'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter a new password'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter the new password again'
    timeout: 20000
- tapOn:
    text: 'New password'
- eraseText: 50
- inputText: 'short1'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: 'short2'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Use at least 8 characters'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'The passwords don’t match'
    timeout: 20000
- takeScreenshot: bad-values
EOF
mv "$VERIFY_DIR/bad-values.png" "$EVIDENCE/bad-values.png"

step "Refuse wrong password" "Save with a wrong current password; Your current password is not correct shows."
maestro.sh flow refuse-wrong-password <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Current password'
- eraseText: 50
- inputText: 'Wrong-Pass-999'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'New password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: '$new_password'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Your current password is not correct'
    timeout: 20000
EOF

step "Show failure" "Save with the right current password while the backend answers 500; Your change could not be saved shows."
fault.sh start PUT /api/settings/personal/password 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Current password'
- eraseText: 50
- inputText: '$PASSWORD'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Your change could not be saved\\. Please try again\\.'
    timeout: 20000
EOF
fault.sh log | grep -q 'PUT /api/settings/personal/password -> 500'
fault.sh stop

step "Change password" "Save again; Your password is changed shows, the fields are empty, and the account has exactly one refresh token."
maestro.sh flow change-password <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Your password is changed\\.'
    timeout: 20000
- takeScreenshot: changed
EOF
mv "$VERIFY_DIR/changed.png" "$EVIDENCE/changed.png"
test -z "$(ui.sh text 'desc=Current password')"
test "$(tokens)" = 1
test "$(db.sh "select password_last_changed = current_date from skp_user where id = $id")" = t

step "Stay signed in" "Reopen the app; Profile still shows Verify Change, so the stored refresh token is the new one."
app.sh restart
maestro.sh flow stay-signed-in <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Verify Change'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$user'
    timeout: 20000
- takeScreenshot: restarted
EOF
mv "$VERIFY_DIR/restarted.png" "$EVIDENCE/restarted.png"
test "$(tokens)" = 1
