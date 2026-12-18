# See why the sign-up form refuses what you left out or entered wrong, and open its terms.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/auth/register-form.tsx src/components/general/text-field.tsx
# covers: /auth/register/user
# deadline: 240
# expects: an empty form shows a message under every field and the terms box (register-form.tsx: validate) -> Refuse empty form
# expects: a malformed email, a password under 8 characters and a different repeat are refused (register-form.tsx: validate) -> Refuse bad values
# expects: the terms link opens the web app's terms in the browser (register-form.tsx: RegisterForm) -> Open terms

step "Refuse empty form" "Choose Create account with nothing filled in; every field and the terms box show their message."
app.sh reset
maestro.sh flow refuse-empty-form <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Sign up'
- scrollUntilVisible:
    element:
      text: 'Create account'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Create account'
- extendedWaitUntil:
    visible:
      text: 'Enter your first name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter your last name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Choose a password'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Enter your password again'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Accept the terms and conditions to continue'
    direction: DOWN
    timeout: 20000
- takeScreenshot: empty-form
- scrollUntilVisible:
    element:
      text: 'Enter your email'
    direction: UP
    timeout: 20000
EOF
mv "$VERIFY_DIR/empty-form.png" "$EVIDENCE/empty-form.png"

step "Refuse bad values" "Enter a malformed email, a 6-character password and a different repeat; each field says why."
maestro.sh flow refuse-bad-values <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: 'not-an-email'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Password'
- eraseText: 50
- inputText: 'short1'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Repeat password'
- eraseText: 50
- inputText: 'short2'
- extendedWaitUntil:
    visible:
      text: 'Use at least 8 characters'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Passwords do not match'
    direction: DOWN
    timeout: 20000
- takeScreenshot: bad-values
- scrollUntilVisible:
    element:
      text: 'Enter a valid email address'
    direction: UP
    timeout: 20000
EOF
mv "$VERIFY_DIR/bad-values.png" "$EVIDENCE/bad-values.png"

step "Open terms" "Tap terms and conditions; the browser opens the web app."
maestro.sh flow open-terms <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'terms and conditions'
    direction: DOWN
    timeout: 20000
EOF
since=$(adb shell "date '+%m-%d %H:%M:%S.000'")
maestro.sh flow open-terms-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'terms and conditions'
EOF
wait_for 15 sh -c "adb logcat -d -s ActivityTaskManager:I -T '$since' | grep -m1 'act=android.intent.action.VIEW dat=http://localhost:3000/.*com.android.chrome'" > "$EVIDENCE/terms-intent.txt"
cat "$EVIDENCE/terms-intent.txt"
