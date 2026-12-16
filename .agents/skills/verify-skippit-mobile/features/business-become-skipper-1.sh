# Become a skipper from Profile, and move between the guest side and the business side.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/profile.tsx src/app/business/_layout.tsx src/app/business/(tabs)/_layout.tsx src/hooks/use-create-listing.ts src/hooks/use-saving.ts src/actions/refresh.ts
# covers: /profile, /business, /business/listings, /business/listings/[id]/setup
# expects: an account without the business role sees Become a skipper, and a business account Dashboard (profile.tsx: ProfileScreen) -> Become a skipper, Cross sides
# expects: a link into the business side takes an account without the business role to Profile (_layout.tsx: BusinessLayout) -> Keep guests out
# expects: when the listing cannot be created, Profile says so and the account stays a guest (use-create-listing.ts: useCreateListing) -> Show failure
# expects: Become a skipper creates a draft listing, gives the account the business role and opens the setup (use-create-listing.ts: useCreateListing, auth-store.ts: refreshToken) -> Become a skipper
# expects: the business side has Dashboard, Messages, Listings and Settings, and its back button returns to Profile (_layout.tsx: BusinessTabsLayout) -> Cross sides

user=verify-business-become-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Become > /dev/null
id=$(account.sh id "$user")
roles() { db.sh "select string_agg(role_fk::text, ',' order by role_fk) from skp_user_role_assoc where user_fk = $id"; }
cleanup() { fault.sh stop; }

step "Keep guests out" "Log in as a guest and open a link to the business side; Profile shows, with Become a skipper and no Dashboard."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Become a skipper' > /dev/null
app.sh open business
ui.sh wait 'desc=Become a skipper' 'desc=Profile' > /dev/null
test "$(ui.sh has 'desc=Dashboard' && echo shown || echo absent)" = absent
test "$(roles)" = 3

step "Show failure" "Choose Become a skipper while the backend fails; Profile says the listing could not be created."
fault.sh start POST /api/business/listings/skippers 500
ui.sh tap 'desc=Become a skipper'
ui.sh wait 'text=Your listing could not be created. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
fault.sh stop
test "$(roles)" = 3

step "Become a skipper" "Choose it again; the setup opens with the account's name, and the account has the business role and a draft listing."
ui.sh tap 'desc=Become a skipper'
ui.sh wait 'text=Personal Details' 'desc=First name' > /dev/null
test "$(ui.sh text 'desc=First name')|$(ui.sh text 'desc=Last name')" = 'Verify|Become'
ui.sh shot "$EVIDENCE/setup.png"
test "$(roles)" = 2,3
api.sh --as "$user" GET /api/business/listings/skippers | jq -e '[.content[].status] == ["DRAFT"]' > /dev/null

step "Cross sides" "Go back; Profile shows Dashboard in place of Become a skipper. Open it, then Listings, which shows the draft, and leave the business side for Profile."
ui.sh tap 'desc=Navigate up'
ui.sh wait 'desc=Dashboard' 'desc=Personal & Security' > /dev/null
test "$(ui.sh has 'desc=Become a skipper' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/profile.png"
ui.sh tap 'desc=Dashboard'
ui.sh wait 'text=Bookings' 'desc=Pending approval' 'desc=Messages' 'desc=Listings' 'desc=Settings' > /dev/null
test "$(ui.sh selected 'desc=Dashboard')" = true
ui.sh shot "$EVIDENCE/dashboard.png"
ui.sh tap 'desc=Listings'
ui.sh wait 'text=Verify Become' 'text=Draft' > /dev/null
ui.sh shot "$EVIDENCE/listings.png"
ui.sh tap 'desc=Leave the business side'
ui.sh wait 'desc=Personal & Security' 'desc=Explore' > /dev/null
