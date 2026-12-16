# Open a yacht trip in high season, and a trip of another guest.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/components/booking/product-summary.tsx src/app/auth/login.tsx
# covers: /trips/[id]
# expects: signed out, a trip link asks to log in, and logging in opens the trip (trips/[id].tsx: TripScreen) -> Yacht trip
# expects: a yacht trip names the listing a Yacht, and a trip in the high season shows High season with its refund dates and partial refund percentage (booking-screen.tsx: BookingScreen, product-summary.tsx: ProductSummary) -> Yacht trip
# expects: another guest's trip shows We could not find this trip (trips/[id].tsx: TripScreen) -> Not yours

s=verify-trips-detail-yacht
client=$s-client@example.com
other=$s-other@example.com
export LC_ALL=C

cleanup() {
  db.sh "delete from skp_booking where product_fk = (select y.id from skp_yacht y join skp_vessel v on v.id = y.vessel_fk where v.name = '$s' and y.is_current)" > /dev/null || true
  yacht.sh delete "$s" > /dev/null || true
}

yacht=$(yacht.sh create "$s" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
account.sh create "$client" user Verify Client > /dev/null
account.sh create "$other" user Verify Other > /dev/null
book() { api.sh --as "$1" POST /api/bookings "$(jq -nc --argjson p "$yacht" --arg f "$2" --arg t "$3" --arg q "$(yacht.sh quote "$1" "$yacht" "$2" "$3" 4)" '{product: $p, from: $f, to: $t, guests: 4, quote: $q}')" | jq -er .bookingId; }
booking=$(book "$client" 2027-07-10 2027-07-13)
foreign=$(book "$other" 2027-07-14 2027-07-16)
trip=$(api.sh --as "$client" GET "/api/bookings/$booking" | tee "$EVIDENCE/booking.json")
jq -e '.isHighSeason' > /dev/null <<< "$trip"
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$trip")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$trip")" '+%-d %B')
percent=$(jq -er .cancellation.partialRefundPercent <<< "$trip")

step "Yacht trip" "Open the yacht trip in July signed out and log in from it; it names the yacht a Yacht, shows the dates and four guests, then High season with its refund dates and partial refund percentage."
app.sh reset
app.sh open "trips/$booking"
ui.sh wait 'text=Log in to see your trips.' > /dev/null
ui.sh shot "$EVIDENCE/signed-out.png"
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait "text=Booking #$booking" "text=$s" 'text=Yacht' 'text=Sat, 10 Jul 2027, 17:00' 'text=Tue, 13 Jul 2027, 09:00' 'text=4' > /dev/null
ui.sh shot "$EVIDENCE/yacht-trip.png"
ui.sh scroll "text=No refund after $partial" > /dev/null
ui.sh wait 'text=High season' "text=Full refund until $full" "text=$percent% refund until $partial" 'text=3 days trip' > /dev/null
ui.sh shot "$EVIDENCE/high-season.png"

step "Not yours" "Open another guest's trip; We could not find this trip shows."
app.sh restart
app.sh open "trips/$foreign"
ui.sh wait 'text=We could not find this trip.' > /dev/null
ui.sh gone "text=Booking #$foreign" > /dev/null
ui.sh shot "$EVIDENCE/not-found.png"
