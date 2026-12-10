# Move between the Explore, Trips, Messages and Profile tabs; Trips asks to log in, and Messages is a placeholder for now.
# touches: src/app/(tabs)/_layout.tsx src/app/(tabs)/trips.tsx src/app/(tabs)/messages.tsx src/components/layout/placeholder-screen.tsx
# covers: /trips, /messages
# expects: signed out, Trips shows its title and asks to log in to see your trips (trips.tsx: TripsScreen) -> Switch tabs
# expects: Messages shows its title and the coming-soon text (messages.tsx: MessagesScreen, placeholder-screen.tsx: PlaceholderScreen) -> Switch tabs
# expects: Log in on Trips opens the login, and after it Trips shows your trips (trips.tsx: TripsScreen) -> Log in from Trips
# expects: the tab bar has Explore, Trips, Messages and Profile, and the chosen tab is selected (_layout.tsx: TabsLayout) -> Open Explore, Switch tabs

placeholder='text=This part of Skippit is coming to the app soon.'
client=verify-app-tabs@example.com
account.sh create "$client" user Verify Tabs > /dev/null

step "Open Explore" "Open the app; Explore is selected, with its title and the tab bar."
app.sh reset
ui.sh wait 'text=Explore@2' 'desc=Trips' 'desc=Messages' 'desc=Profile' > /dev/null
test "$(ui.sh selected 'desc=Explore')" = true
ui.sh shot "$EVIDENCE/explore.png"

step "Switch tabs" "Tap Trips, then Messages; Trips asks to log in, and Messages shows the coming-soon text."
ui.sh tap 'desc=Trips'
ui.sh wait 'text=Trips@2' 'text=Log in to see your trips.' 'desc=Log in' > /dev/null
test "$(ui.sh selected 'desc=Trips')" = true
ui.sh shot "$EVIDENCE/trips.png"
ui.sh tap 'desc=Messages'
ui.sh wait 'text=Messages@2' "$placeholder" > /dev/null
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
