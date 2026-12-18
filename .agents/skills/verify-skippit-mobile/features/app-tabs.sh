# Move between the Explore, Trips, Messages and Profile tabs; signed out, Trips and Messages ask to log in.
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

version='text~=^Version [0-9]+[.][0-9]+[.][0-9]+$'
[[ ${VERIFY_APP:-dev} == build ]] && version='text~=^Version [0-9]+[.][0-9]+[.][0-9]+ · Runtime .+$'
step "Open Explore" "Open the app; Explore is selected, with its title and the tab bar."
app.sh reset
ui.sh wait 'text=Explore@2' 'desc=Trips' 'desc=Messages' 'desc=Profile' > /dev/null
test "$(ui.sh selected 'desc=Explore')" = true
ui.sh shot "$EVIDENCE/explore.png"

step "Switch tabs" "Tap Trips, then Messages; both ask to log in."
ui.sh tap 'desc=Trips'
ui.sh wait 'text=Trips@2' 'text=Log in to see your trips.' 'desc=Log in' > /dev/null
test "$(ui.sh selected 'desc=Trips')" = true
ui.sh shot "$EVIDENCE/trips.png"
ui.sh tap 'desc=Messages'
ui.sh wait 'text=Messages@2' 'text=Log in to see your messages.' > /dev/null
test "$(ui.sh selected 'desc=Messages')" = true
test "$(ui.sh selected 'desc=Explore')" = false
ui.sh shot "$EVIDENCE/messages.png"

step "Log in from Trips" "Back on Trips, tap Log in and log in; Trips shows that there are no trips yet."
ui.sh tap 'desc=Trips'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=No trips yet. Your booking requests will show up here.' > /dev/null
test "$(ui.sh selected 'desc=Trips')" = true
ui.sh shot "$EVIDENCE/trips-logged-in.png"

step "Legal links" "On Profile, signed in and then signed out, the terms, the privacy policy and the version show; tapping each opens its web page in the browser."
opens() {
  local since
  since=$(adb shell "date '+%m-%d %H:%M:%S.000'")
  ui.sh tap "text=$1"
  wait_for 15 sh -c "adb logcat -d -s ActivityTaskManager:I -T '$since' | grep -m1 'act=android.intent.action.VIEW dat=http://localhost:3000/.*com.android.chrome'" > /dev/null
}
ui.sh tap 'desc=Profile'
ui.sh wait 'desc=Log out' 'text=Privacy policy' 'text=Terms & conditions' "$version" > /dev/null
ui.sh shot "$EVIDENCE/legal-links.png"
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh wait "$version" > /dev/null
opens 'Privacy policy'
adb shell input keyevent KEYCODE_BACK
opens 'Terms & conditions'
