# Keep working after the access token's 10 minutes run out: the app refreshes it before the next request.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/auth/auth-store.ts src/auth/jwt-utils.ts src/app/settings/password.tsx
# covers: /settings/password
# expects: an access token past its expiry is refreshed before the request, with no 401 (auth-store.ts: getAccessToken, jwt-utils.ts: isExpired) -> Refresh expired token

user=verify-auth-token-expiry-1@example.com
account.sh create "$user" user Verify Expiry > /dev/null
calls() { fault.sh log | grep -E '/authentication/refresh|/api/settings/personal' | paste -sd '|'; }
cleanup() { fault.sh stop; clock.sh reset; }

step "Refresh expired token" "Log in, open Change password, move the clock 11 minutes ahead and save; the app refreshes first and the save reaches the backend with no 401."
app.sh reset
maestro.sh flow refresh-expired-token <<EOF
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
- extendedWaitUntil:
    visible:
      text: 'Verify Expiry'
    timeout: 20000
- tapOn:
    text: 'Personal & Security'
- tapOn:
    text: '^Change password.*'
- extendedWaitUntil:
    visible:
      text: 'Current password'
    timeout: 20000
EOF
clock.sh ahead 660
fault.sh start
maestro.sh flow refresh-expired-token-2 <<EOF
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
calls | tee "$EVIDENCE/expired-calls.txt"
test "$(calls)" = 'POST /authentication/refresh -> 200|PUT /api/settings/personal/password -> 400'
