# A yacht that rents only whole weeks from Saturday: its calendar offers only Saturday arrivals and returns a whole number of weeks later.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/hooks/use-yacht-trip.ts src/components/general/date-range-calendar.tsx src/components/general/dates-sheet.tsx src/components/product/product-screen.tsx
# covers: /yachts/[id]
# expects: the calendar of a weekly-only yacht with Saturday check-ins refuses every other arrival day and offers its Saturdays (use-yacht-trip.ts: useYachtTrip, isDayDisabled; date-range-calendar.tsx: DateRangeCalendar) -> Saturday arrivals
# expects: after a Saturday arrival the calendar refuses returns that are not a whole number of weeks later and offers those that are, and the chosen week is priced (use-yacht-trip.ts: isDayDisabled; dates-sheet.tsx: DatesPicker; product-screen.tsx: ProductScreen) -> Whole weeks

y=verify-profiles-yacht-weekly
export LC_ALL=C
money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }

cleanup() {
  yacht.sh delete "$y" > /dev/null || true
}

id=$(yacht.sh create "$y" --from 2027-07-01 --to 2027-07-31 | jq -er .yachtId)
schedule=$(db.sh "select id from skp_yacht_schedule where yacht_fk = $id")
db.sh "update skp_yacht_schedule set weekly_rates = true where id = $schedule;
       delete from skp_yacht_schedule_check_in_day where schedule_fk = $schedule;
       delete from skp_yacht_schedule_check_out_day where schedule_fk = $schedule;
       insert into skp_yacht_schedule_check_in_day (schedule_fk, day) values ($schedule, 'SATURDAY');
       insert into skp_yacht_schedule_check_out_day (schedule_fk, day) values ($schedule, 'SATURDAY')" > /dev/null
marina=$(place.sh ref 'Olympic Marina')
api.sh GET "/api/product/yachts/$id/calendar?departure=$marina" | tee "$EVIDENCE/arrivals.json" | jq -e '.arrivals == ["2027-07-03", "2027-07-10", "2027-07-17", "2027-07-24"]' > /dev/null
api.sh GET "/api/product/yachts/$id/calendar?departure=$marina&from=2027-07-03" | tee "$EVIDENCE/returns.json" | jq -e '.returns == ["2027-07-10", "2027-07-17", "2027-07-24", "2027-07-31"]' > /dev/null
week=$(api.sh GET "/api/product/yachts/$id?from=2027-07-03&to=2027-07-10&guests=2" | tee "$EVIDENCE/week.json" | jq -er '.trips[0].offer.total')
day() { echo "desc=$(date -d "$1" '+%A, %B %-d, %Y')"; }

step "Saturday arrivals" "Open the yacht without dates and tap Add dates; in July 2027 the calendar refuses Friday 2, Sunday 4 and Wednesday 7 as arrivals and offers Saturday 3 and Saturday 10."
app.sh open "yachts/$id"
maestro.sh flow saturday-arrivals <<EOF
- extendedWaitUntil:
    visible:
      text: 'Add dates'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Add dates'
- extendedWaitUntil:
    visible:
      text: 'Choose your dates'
    timeout: 20000
EOF
for _ in $(seq 1 12); do
  ui.sh has "$(day 2027-07-03)" && break
  maestro.sh flow saturday-arrivals-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Next month'
EOF
done
wait_for 20 test "$(ui.sh enabled "$(day 2027-07-03)")" = true
for refused in 2027-07-02 2027-07-04 2027-07-07; do test "$(ui.sh enabled "$(day $refused)")" = false; done
test "$(ui.sh enabled "$(day 2027-07-10)")" = true
maestro.sh flow saturday-arrivals-3 <<EOF
- takeScreenshot: saturday-arrivals
EOF
mv "$VERIFY_DIR/saturday-arrivals.png" "$EVIDENCE/saturday-arrivals.png"

step "Whole weeks" "Tap Saturday 3 July; the calendar refuses Tuesday 6, Friday 9 and Monday 12 as returns and offers Saturday 10 and Saturday 17. Choosing Saturday 10 and Done shows the week with its price."
ui.sh tap "$(day 2027-07-03)"
wait_for 20 test "$(ui.sh enabled "$(day 2027-07-17)")" = true
for refused in 2027-07-06 2027-07-09 2027-07-12; do test "$(ui.sh enabled "$(day $refused)")" = false; done
test "$(ui.sh enabled "$(day 2027-07-10)")" = true
maestro.sh flow whole-weeks <<EOF
- takeScreenshot: whole-weeks
EOF
mv "$VERIFY_DIR/whole-weeks.png" "$EVIDENCE/whole-weeks.png"
ui.sh tap "$(day 2027-07-10)"
maestro.sh flow whole-weeks-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: '3 Jul – 10 Jul'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: '$(money "$week")'
    timeout: 30000
- takeScreenshot: week-priced
EOF
mv "$VERIFY_DIR/week-priced.png" "$EVIDENCE/week-priced.png"
