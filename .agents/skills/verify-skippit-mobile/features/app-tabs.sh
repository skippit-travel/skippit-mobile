# Move between the Explore, Trips, Messages and Profile tabs; signed out, Trips and Messages ask to log in.
# deadline: 300
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/_layout.tsx src/app/(tabs)/trips.tsx src/app/(tabs)/messages.tsx src/app/(tabs)/profile.tsx src/components/settings/legal-links.tsx src/components/settings/app-version.tsx
# covers: /trips, /messages, /profile
# expects: signed out, Trips shows its title and asks to log in to see your trips (trips.tsx: TripsScreen) -> Switch tabs
# expects: signed out, Messages shows its title and asks to log in to see your messages (messages.tsx: MessagesScreen) -> Switch tabs
# expects: Log in on Trips opens the login, and after it Trips shows your trips (trips.tsx: TripsScreen) -> Log in from Trips
# expects: the tab bar has Explore, Trips, Messages and Profile, and the chosen tab is selected (_layout.tsx: TabsLayout) -> Open Explore, Switch tabs
# expects: Profile links to the web app's privacy policy and terms, signed out and signed in (legal-links.tsx: LegalLinks) -> Legal links
# expects: Profile shows the app's version, signed out and signed in, with the update runtime only in a production bundle (a development one gets no updates) (app-version.tsx: AppVersion) -> Legal links

client=verify-app-tabs@example.com
account.sh create "$client" user Verify Tabs > /dev/null

version='Version [0-9]+[.][0-9]+[.][0-9]+'
[[ ${VERIFY_APP:-dev} == build ]] && version='Version [0-9]+[.][0-9]+[.][0-9]+ · Runtime .+'
step "Open Explore" "Open the app; Explore is selected, with its title and the tab bar."
app.sh reset
maestro.sh flow open-explore <<EOF
- extendedWaitUntil:
    visible:
      text: 'Explore'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trips'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Messages'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Explore'
      selected: true
    timeout: 20000
- takeScreenshot: explore
EOF
mv "$VERIFY_DIR/explore.png" "$EVIDENCE/explore.png"

step "Switch tabs" "Tap Trips, then Messages; both ask to log in."
maestro.sh flow switch-tabs <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Trips'
- extendedWaitUntil:
    visible:
      text: 'Trips'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in to see your trips\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trips'
      selected: true
    timeout: 20000
- takeScreenshot: trips
- tapOn:
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: 'Messages'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in to see your messages\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Messages'
      selected: true
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Explore'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Explore'
      selected: true
    timeout: 20000
- takeScreenshot: messages
EOF
mv "$VERIFY_DIR/trips.png" "$EVIDENCE/trips.png"
mv "$VERIFY_DIR/messages.png" "$EVIDENCE/messages.png"

step "Log in from Trips" "Back on Trips, tap Log in and log in; Trips shows that there are no trips yet."
maestro.sh flow log-in-from-trips <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Trips'
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$client'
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
      text: 'No trips yet\\. Your booking requests will show up here\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trips'
      selected: true
    timeout: 20000
- takeScreenshot: trips-logged-in
EOF
mv "$VERIFY_DIR/trips-logged-in.png" "$EVIDENCE/trips-logged-in.png"

step "Legal links" "On Profile, signed in and then signed out, the terms, the privacy policy and the version show; tapping each opens its web page in the browser."
opens() {
  local since
  since=$(adb shell "date '+%m-%d %H:%M:%S.000'")
  maestro.sh flow legal-links <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
$2
- tapOn:
    text: '$1'
EOF
  wait_for 15 sh -c "adb logcat -d -s ActivityTaskManager:I -T '$since' | grep -m1 'act=android.intent.action.VIEW dat=http://localhost:3000/.*com.android.chrome'" > /dev/null
}
maestro.sh flow legal-links-signed-in <<EOF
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
      text: 'Log out'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Privacy policy'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Terms & conditions'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$version'
    timeout: 20000
- takeScreenshot: legal-links
EOF
mv "$VERIFY_DIR/legal-links.png" "$EVIDENCE/legal-links.png"
app.sh reset
opens 'Privacy policy' "- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: '$version'
    timeout: 20000"
opens 'Terms & conditions' "- back
- extendedWaitUntil:
    visible:
      text: '$version'
    timeout: 20000"
