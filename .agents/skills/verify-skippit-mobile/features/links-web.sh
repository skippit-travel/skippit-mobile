# Open Skippit's web links in the app: trips, messages, booking requests and profiles, and no other site's.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/+native-intent.tsx src/app/+not-found.tsx src/app/business/_layout.tsx app.config.ts src/utils/config.ts
# covers: /trips, /trips/[id], /messages, /messages/[id], /business/messages, /business/bookings/[id], /profiles/[id]
# expects: a link with a query keeps it, so a profile opens with the link's dates and their price (+native-intent.tsx: redirectSystemPath) -> Profile with dates
# expects: the trips and messages links open the app's tabs, and a trip's link that trip (+native-intent.tsx: redirectSystemPath) -> Trips, Messages
# expects: a conversation's link opens it, and the web's business address of a conversation opens the same one (+native-intent.tsx: redirectSystemPath) -> Messages, Business messages
# expects: a business link opens the log-in form when signed out, and its screen after the log-in (_layout.tsx: BusinessLayout) -> Signed-out owner
# expects: the business messages and booking links open the business side (+native-intent.tsx: redirectSystemPath) -> Signed-out owner, Business messages
# expects: a link to another site, or to another port of the same site, changes nothing (+native-intent.tsx: redirectSystemPath) -> Other sites
# expects: a link of the site's Greek pages opens the same screen (+native-intent.tsx: redirectSystemPath) -> Greek site
# expects: an address the app has no screen for opens Explore (+not-found.tsx: NotFoundScreen) -> No screen
# expects: a link opens the app on its screen when the app is closed (+native-intent.tsx: redirectSystemPath) -> not driven: needs a release build, as a dev build starts at its launcher, which drops the link
# expects: Android and iOS open the site's links in the app by themselves (app.config.ts: linkedPaths) -> not driven: needs a staging or production build, as the local site is not one a phone can check

s=verify-links-web
owner=$s-owner@example.com
client=$s-client@example.com
site=http://localhost:3000
export LC_ALL=C
cleanup() {
  db.sh "delete from skp_booking where user_fk in (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
fixture=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)")
skipper=$(jq -er .skipperId <<< "$fixture")
created=$(booking.sh create "$s" --message "Meet at the fuel dock")
booking=$(jq -er .bookingId <<< "$created")
conversation=$(jq -er .conversationId <<< "$created")
from=$(date -d '+130 days' +%F)
to=$(date -d '+132 days' +%F)
total=$(api.sh GET "/api/availability/check/$skipper?from=$from&to=$to" | jq -er .offer.total | awk '{ printf "€%.2f", $1 / 100 }')

fill_log_in() {
  ui.sh type 'desc=Email' "$1"
  ui.sh type 'desc=Password' "$PASSWORD"
  ui.sh tap 'desc=Log in'
}

log_in() {
  app.sh reset
  ui.sh tap 'desc=Profile'
  ui.sh tap 'desc=Log in'
  fill_log_in "$1"
  ui.sh wait 'desc=Log out' > /dev/null
}

step "Profile with dates" "Signed out, open the web link of a skipper's profile with two nights; the profile shows their dates and price."
app.sh reset
app.sh link "$site/profiles/$skipper?from=$from&to=$to&guests=2"
ui.sh wait "text=$total" "text=$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')" > /dev/null
ui.sh shot "$EVIDENCE/profile.png"

step "Trips" "Log in as the guest and open the web links of the trips and of one trip; the tab and the trip show."
log_in "$client"
app.sh link "$site/trips"
ui.sh wait "desc~=#$booking$" > /dev/null
app.sh link "$site/trips/$booking"
ui.sh wait "text=Booking #$booking" > /dev/null
ui.sh shot "$EVIDENCE/trip.png"

step "Messages" "Open the web links of the messages and of the conversation; the tab and the conversation show."
app.sh link "$site/messages"
ui.sh wait 'text=Meet at the fuel dock' > /dev/null
app.sh link "$site/messages/$conversation"
ui.sh wait 'text=Meet at the fuel dock' 'desc=Write a message' > /dev/null

step "Other sites" "Hand the app links to another site and to another port; the conversation stays."
app.sh link "https://example.com/trips/$booking"
app.sh link "$site.example.com/trips"
app.sh link "${site}1/trips"
for link in 1 2 3; do ui.sh wait 'text=Meet at the fuel dock' 'desc=Write a message' > /dev/null; done

step "Greek site" "Open the Greek site's link of the trip; the trip shows."
app.sh link "$site/el/trips/$booking"
ui.sh wait "text=Booking #$booking" > /dev/null

step "No screen" "Open a web address the app has no screen for; Explore shows."
app.sh link "$site/legal/terms"
ui.sh wait 'text=Explore' 'desc=Edit search' > /dev/null

step "Signed-out owner" "Signed out, open the web link of the booking request and log in as the owner; the request offers Approve and Reject."
app.sh reset
app.sh link "$site/business/bookings/$booking"
ui.sh wait 'text=Welcome back' > /dev/null
fill_log_in "$owner"
ui.sh wait "text=Booking #$booking" 'desc=Approve' 'desc=Reject' > /dev/null
ui.sh shot "$EVIDENCE/request.png"

step "Business messages" "Open the web's business links of the messages and of the conversation; both show."
app.sh link "$site/business/messages"
ui.sh wait 'text=Meet at the fuel dock' 'desc=Dashboard' 'desc=Listings' > /dev/null
app.sh link "$site/business/messages/$conversation"
ui.sh wait 'text=Meet at the fuel dock' 'desc=Write a message' > /dev/null
