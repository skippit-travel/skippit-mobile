# See the backend's reasons when it refuses a sign-up: an email it does not accept, one that has an account, or too many attempts.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 450
# touches: src/components/auth/register-form.tsx src/components/general/checkbox-field.tsx src/components/general/alert.tsx
# covers: /auth/register/user
# expects: an email the backend's validation refuses shows its message from the 400 errors (register-form.tsx: errorsOf) -> Show server validation
# expects: an email that has an account shows There is already an account with this email from the 409 (register-form.tsx: errorsOf) -> Refuse taken email
# expects: a 429 from the backend shows Too many attempts. Please try again later. (register-form.tsx: errorsOf) -> Too many attempts

cleanup() { fault.sh stop; }

taken=verify-auth-register-errors-taken@example.com
account.sh create "$taken" user Verify Taken > /dev/null
terms='desc=I accept the terms and conditions'

step "Show server validation" "Register verify..dots@example.com, which the form accepts and the backend refuses; its message shows."
app.sh reset
maestro.sh flow show-server-validation <<EOF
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
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: 'verify..dots@example.com'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'First name'
- eraseText: 50
- inputText: 'Verify'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Last name'
- eraseText: 50
- inputText: 'Guest'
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
    text: 'Repeat password'
- eraseText: 50
- inputText: '$PASSWORD'
EOF
ui.sh scroll "$terms" > /dev/null
ui.sh tap "$terms"
test "$(ui.sh checked "$terms")" = true
maestro.sh flow show-server-validation-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Create account'
    direction: DOWN
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Create account'
- extendedWaitUntil:
    visible:
      text: 'Email does not have proper format'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- takeScreenshot: server-validation
EOF
mv "$VERIFY_DIR/server-validation.png" "$EVIDENCE/server-validation.png"

step "Refuse taken email" "Change the email to one that has an account; There is already an account with this email shows in place of the earlier message."
maestro.sh flow refuse-taken-email <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Email'
    direction: UP
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Email'
    point: '98%,50%'
- eraseText: 50
- inputText: '$taken'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Create account'
    direction: DOWN
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Create account'
- extendedWaitUntil:
    visible:
      text: 'There is already an account with this email'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- extendedWaitUntil:
    notVisible:
      text: 'Email does not have proper format'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- takeScreenshot: taken-email
EOF
mv "$VERIFY_DIR/taken-email.png" "$EVIDENCE/taken-email.png"

step "Too many attempts" "Choose Create account again while the backend answers 429; Too many attempts shows in place of the earlier message."
fault.sh start POST /authentication/register 429
maestro.sh flow too-many-attempts <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Create account'
- extendedWaitUntil:
    visible:
      text: 'Too many attempts\\. Please try again later\\.'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- extendedWaitUntil:
    notVisible:
      text: 'There is already an account with this email'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- takeScreenshot: too-many-attempts
EOF
mv "$VERIFY_DIR/too-many-attempts.png" "$EVIDENCE/too-many-attempts.png"
fault.sh stop
