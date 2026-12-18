# Become a skipper when the new listing is made but the account's new access does not arrive.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/hooks/use-create-listing.ts src/auth/auth-store.ts src/app/(tabs)/profile.tsx
# covers: /profile, /business
# expects: the listing is made but the refresh fails, so Profile says the listing could not be created (use-create-listing.ts: useCreateListing) -> Lose the new access
# expects: choosing it again brings the business side instead of failing for ever (use-create-listing.ts: useCreateListing) -> Try again

user=verify-business-retry-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Retry > /dev/null
logged() { fault.sh log | grep -q "$1"; }
cleanup() { fault.sh stop; }

step "Lose the new access" "Log in and choose Become a skipper while the token refresh fails; the listing is made, but Profile says it could not be created and still offers it."
app.sh reset
maestro.sh flow lose-the-new-access <<EOF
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
fault.sh start POST /authentication/refresh 500
maestro.sh flow lose-the-new-access-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Become a skipper'
EOF
wait_for 20 logged 'POST /authentication/refresh -> 500'
maestro.sh flow lose-the-new-access-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Become a skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Your listing could not be created\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: failed
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
fault.sh stop

step "Try again" "Choose it again; Dashboard takes its place, and its Listings tab shows the draft."
maestro.sh flow try-again <<EOF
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
      text: 'Dashboard'
    timeout: 20000
- takeScreenshot: profile
- tapOn:
    text: 'Dashboard'
- tapOn:
    text: 'Listings'
- extendedWaitUntil:
    visible:
      text: 'Verify Retry'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
- takeScreenshot: listings
EOF
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"
mv "$VERIFY_DIR/listings.png" "$EVIDENCE/listings.png"
