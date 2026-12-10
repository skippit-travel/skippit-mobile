# Move between the Explore, Trips, Messages and Profile tabs; the first three are placeholders for now.
# touches: src/app/(tabs)/_layout.tsx src/app/(tabs)/index.tsx src/app/(tabs)/trips.tsx src/app/(tabs)/messages.tsx src/components/layout/placeholder-screen.tsx
# covers: /, /trips, /messages
# expects: the app opens on Explore with the Skippit logo and the coming-soon text (index.tsx: ExploreScreen) -> Open Explore
# expects: Trips and Messages show their title and the coming-soon text (trips.tsx: TripsScreen, messages.tsx: MessagesScreen, placeholder-screen.tsx: PlaceholderScreen) -> Switch tabs
# expects: the tab bar has Explore, Trips, Messages and Profile, and the chosen tab is selected (_layout.tsx: TabsLayout) -> Open Explore, Switch tabs

placeholder='text=This part of Skippit is coming to the app soon.'

step "Open Explore" "Open the app; Explore is selected, with its title, the logo and the coming-soon text."
app.sh reset
ui.sh wait 'text=Explore@2' 'desc=Skippit' "$placeholder" 'desc=Trips' 'desc=Messages' 'desc=Profile' > /dev/null
test "$(ui.sh selected 'desc=Explore')" = true
ui.sh shot "$EVIDENCE/explore.png"

step "Switch tabs" "Tap Trips, then Messages; each shows its title and the coming-soon text."
ui.sh tap 'desc=Trips'
ui.sh wait 'text=Trips@2' "$placeholder" > /dev/null
test "$(ui.sh selected 'desc=Trips')" = true
ui.sh shot "$EVIDENCE/trips.png"
ui.sh tap 'desc=Messages'
ui.sh wait 'text=Messages@2' "$placeholder" > /dev/null
test "$(ui.sh selected 'desc=Messages')" = true
test "$(ui.sh selected 'desc=Explore')" = false
ui.sh shot "$EVIDENCE/messages.png"
