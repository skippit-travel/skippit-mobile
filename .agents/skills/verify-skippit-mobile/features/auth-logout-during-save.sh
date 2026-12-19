# Log out while a password change is still saving: the device stays signed out when the answer arrives.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 270
# touches: src/actions/api.ts src/auth/auth-store.ts src/app/settings/password.tsx
# covers: /settings/password
# expects: the new tokens in the answer to a request sent before logging out do not sign the device in again (api.ts: request, auth-store.ts: currentSession) -> Stay signed out after a late answer

user=verify-auth-logout-during-save-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Late > /dev/null
cleanup() { fault.sh stop; }

step "Stay signed out after a late answer" "Log in, save a new password while the proxy holds the request for 8 s, go back and log out; after the answer arrives Profile stays signed out, also after a restart."
app.sh reset
maestro.sh flow stay-signed-out-after-a-late-a <<EOF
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
    text: 'New password'
- eraseText: 50
- inputText: 'Verify-Pass-5678'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat new password'
- eraseText: 50
- inputText: 'Verify-Pass-5678'
EOF
fault.sh start PUT /api/settings/personal/password +8
maestro.sh flow stay-signed-out-after-a-late-a-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- tapOn:
    text: 'Navigate up'
- tapOn:
    text: 'Navigate up'
- tapOn:
    text: 'Log out'
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
EOF
wait_for 20 sh -c "fault.sh log | grep -q 'PUT /api/settings/personal/password -> 200 (delayed 8 s by the proxy)'"
if ui.sh wait 'text=Verify Late' 5 > /dev/null 2>&1; then echo "Profile signed in again after the late answer"; exit 1; fi
maestro.sh flow stay-signed-out-after-a-late-a-3 <<EOF
- takeScreenshot: after-answer
EOF
mv "$VERIFY_DIR/after-answer.png" "$EVIDENCE/after-answer.png"
app.sh restart
maestro.sh flow stay-signed-out-after-a-late-a-4 <<EOF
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
      text: 'Log in to see your trips, messages and account\\.'
    timeout: 20000
EOF
test "$(ui.sh has 'text=Verify Late' && echo shown || echo absent)" = absent
