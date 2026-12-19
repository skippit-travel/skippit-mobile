# Become a skipper from Profile, and move between the guest side and the business side.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/profile.tsx src/app/business/_layout.tsx src/app/business/(tabs)/_layout.tsx src/hooks/use-create-listing.ts src/hooks/use-saving.ts src/actions/refresh.ts
# covers: /profile, /business, /business/listings, /business/listings/[id]/setup
# expects: an account without the business role sees Become a skipper, and a business account Dashboard (profile.tsx: ProfileScreen) -> Become a skipper, Cross sides
# expects: a link into the business side takes an account without the business role to Profile (_layout.tsx: BusinessLayout) -> Keep guests out
# expects: when the listing cannot be created, Profile says so and the account stays a guest (use-create-listing.ts: useCreateListing) -> Show failure
# expects: Become a skipper creates a draft listing, gives the account the business role and opens the setup (use-create-listing.ts: useCreateListing, auth-store.ts: refreshToken) -> Become a skipper
# expects: the business side has Dashboard, Messages, Listings and Settings, and its back button returns to Profile (_layout.tsx: BusinessTabsLayout) -> Cross sides
# deadline: 200

user=verify-business-become-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Become > /dev/null
id=$(account.sh id "$user")
roles() { db.sh "select string_agg(role_fk::text, ',' order by role_fk) from skp_user_role_assoc where user_fk = $id"; }
cleanup() { fault.sh stop; }

step "Keep guests out" "Log in as a guest and open a link to the business side; Profile shows, with Become a skipper and no Dashboard."
app.sh reset
maestro.sh flow keep-guests-out <<EOF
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
      text: 'Become a skipper'
    timeout: 20000
EOF
app.sh open business
maestro.sh flow keep-guests-out-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Become a skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile'
    timeout: 20000
- assertNotVisible:
    text: 'Dashboard'
EOF
test "$(roles)" = 3

step "Show failure" "Choose Become a skipper while the backend fails; Profile says the listing could not be created."
fault.sh start POST /api/business/listings/skippers 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Become a skipper'
- extendedWaitUntil:
    visible:
      text: 'Your listing could not be created\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: failed
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
fault.sh stop
test "$(roles)" = 3

step "Become a skipper" "Choose it again; the setup opens with the account's name, and the account has the business role and a draft listing."
maestro.sh flow become-a-skipper <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Become a skipper'
- extendedWaitUntil:
    visible:
      text: 'Personal Details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'First name'
    timeout: 20000
- takeScreenshot: setup
EOF
test "$(ui.sh text 'desc=First name')|$(ui.sh text 'desc=Last name')" = 'Verify|Become'
mv "$VERIFY_DIR/setup.png" "$EVIDENCE/setup.png"
test "$(roles)" = 2,3
api.sh --as "$user" GET /api/business/listings/skippers | jq -e '[.content[].status] == ["DRAFT"]' > /dev/null

step "Cross sides" "Go back; Profile shows Dashboard in place of Become a skipper. Open it, then Listings, which shows the draft, and leave the business side for Profile."
maestro.sh flow cross-sides <<EOF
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
      text: 'Dashboard'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Personal & Security'
    timeout: 20000
- assertNotVisible:
    text: 'Become a skipper'
- takeScreenshot: profile
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Dashboard'
- extendedWaitUntil:
    visible:
      text: 'Bookings'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Messages'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Listings'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Settings'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Dashboard'
      selected: true
    timeout: 20000
- takeScreenshot: dashboard
- tapOn:
    text: 'Listings'
- extendedWaitUntil:
    visible:
      text: 'Verify Become'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
- takeScreenshot: listings
- tapOn:
    text: 'Leave the business side'
- extendedWaitUntil:
    visible:
      text: 'Personal & Security'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Explore'
    timeout: 20000
EOF
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"
mv "$VERIFY_DIR/dashboard.png" "$EVIDENCE/dashboard.png"
mv "$VERIFY_DIR/listings.png" "$EVIDENCE/listings.png"
