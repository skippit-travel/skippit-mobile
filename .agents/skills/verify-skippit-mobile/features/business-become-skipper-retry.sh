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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Become a skipper' > /dev/null
fault.sh start POST /authentication/refresh 500
ui.sh tap 'desc=Become a skipper'
wait_for 20 logged 'POST /authentication/refresh -> 500'
ui.sh wait 'desc=Become a skipper' 'text=Your listing could not be created. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
fault.sh stop

step "Try again" "Choose it again; Dashboard takes its place, and its Listings tab shows the draft."
ui.sh tap 'desc=Become a skipper'
ui.sh wait 'desc=Dashboard' > /dev/null
ui.sh shot "$EVIDENCE/profile.png"
ui.sh tap 'desc=Dashboard'
ui.sh tap 'desc=Listings'
ui.sh wait 'text=Verify Retry' 'text=Draft' > /dev/null
ui.sh shot "$EVIDENCE/listings.png"
