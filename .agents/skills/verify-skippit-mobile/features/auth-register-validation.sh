# See why the sign-up form refuses what you left out or entered wrong, and open its terms.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/auth/register-form.tsx src/components/general/text-field.tsx
# covers: /auth/register/user
# expects: an empty form shows a message under every field and the terms box (register-form.tsx: validate) -> Refuse empty form
# expects: a malformed email, a password under 8 characters and a different repeat are refused (register-form.tsx: validate) -> Refuse bad values
# expects: the terms link opens the web app's terms in the browser (register-form.tsx: RegisterForm) -> Open terms

step "Refuse empty form" "Choose Create account with nothing filled in; every field and the terms box show their message."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Sign up'
ui.sh scroll 'desc=Create account' > /dev/null
ui.sh tap 'desc=Create account'
ui.sh wait 'text=Enter your first name' 'text=Enter your last name' 'text=Choose a password' 'text=Enter your password again' > /dev/null
ui.sh scroll 'text=Accept the terms and conditions to continue' > /dev/null
ui.sh shot "$EVIDENCE/empty-form.png"
ui.sh scroll 'text=Enter your email' 8 up > /dev/null

step "Refuse bad values" "Enter a malformed email, a 6-character password and a different repeat; each field says why."
ui.sh type 'desc=Email' not-an-email
ui.sh type 'desc=Password' short1
ui.sh type 'desc=Repeat password' short2
ui.sh wait 'text=Use at least 8 characters' > /dev/null
ui.sh scroll 'text=Passwords do not match' > /dev/null
ui.sh shot "$EVIDENCE/bad-values.png"
ui.sh scroll 'text=Enter a valid email address' 8 up > /dev/null

step "Open terms" "Tap terms and conditions; the browser opens the web app."
ui.sh scroll 'desc=terms and conditions' > /dev/null
since=$(adb shell "date '+%m-%d %H:%M:%S.000'")
ui.sh tap 'desc=terms and conditions'
wait_for 15 sh -c "adb logcat -d -s ActivityTaskManager:I -T '$since' | grep -m1 'act=android.intent.action.VIEW dat=http://localhost:3000/.*com.android.chrome'" > "$EVIDENCE/terms-intent.txt"
cat "$EVIDENCE/terms-intent.txt"
