# Change the first and last name of your account.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/name.tsx src/components/settings/settings-screen.tsx
# covers: /settings/name
# deadline: 250
# expects: the form shows the account's current name (name.tsx: NameForm) -> Refuse bad names
# expects: an empty name and a name of one letter or of spaces are refused (name.tsx: validate) -> Refuse bad names
# expects: a backend failure shows Your change could not be saved and keeps the form (name.tsx: NameForm) -> Show failure
# expects: a valid name is saved without the spaces around it, and Personal & Security and Profile show it (name.tsx: NameForm) -> Change name
# expects: the session goes on with the tokens the change returned (api.ts: request, auth-store.ts: startSession) -> Change name

user=verify-settings-name-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Before > /dev/null
id=$(account.sh id "$user")
stored() { db.sh "select first_name || '|' || last_name from skp_user_details where id = (select user_details_fk from skp_user where id = $id)"; }
cleanup() { fault.sh stop; }

step "Refuse bad names" "Log in and open Name; it shows Verify Before. An empty first name and a one-letter last name say why they are refused."
app.sh reset
maestro.sh flow refuse-bad-names <<EOF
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
    text: '^Name,.*'
- extendedWaitUntil:
    visible:
      text: 'First name'
    timeout: 20000
EOF
test "$(ui.sh text 'desc=First name')|$(ui.sh text 'desc=Last name')" = 'Verify|Before'
maestro.sh flow refuse-bad-names-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'First name'
- eraseText: 50
- inputText: ' '
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Last name'
- eraseText: 50
- inputText: 'B'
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
      text: 'Enter your first name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Use at least 2 characters'
    timeout: 20000
- takeScreenshot: bad-names
EOF
mv "$VERIFY_DIR/bad-names.png" "$EVIDENCE/bad-names.png"
test "$(stored)" = 'Verify|Before'

step "Show failure" "Save a valid name while the backend answers 500; Your change could not be saved shows."
fault.sh start PUT /api/settings/personal/name 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'First name'
- eraseText: 50
- inputText: ' Changed '
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Last name'
- eraseText: 50
- inputText: 'After'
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
- takeScreenshot: failed
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
fault.sh stop

step "Change name" "Save again; Personal & Security and Profile show Changed After."
maestro.sh flow change-name <<EOF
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
      text: 'Name, Changed After'
    timeout: 20000
EOF
test "$(stored)" = 'Changed|After'
maestro.sh flow change-name-2 <<EOF
- takeScreenshot: changed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
- extendedWaitUntil:
    visible:
      text: 'Changed After'
    timeout: 20000
EOF
mv "$VERIFY_DIR/changed.png" "$EVIDENCE/changed.png"
