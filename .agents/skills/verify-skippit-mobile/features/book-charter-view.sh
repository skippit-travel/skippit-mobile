# See the booking step of an imported Nausys charter yacht: the stay times, the price breakdown with a supplier discount, and the alert when the terms changed.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 270
# touches: src/app/book/[product]/[id].tsx src/components/product/offer-breakdown.tsx src/utils/date.ts
# covers: /book/[product]/[id]
# expects: the booking step of a supplier yacht shows check-in and check-out with the times of the quote (book/[product]/[id].tsx: BookScreen, date.ts: formatStayDay) -> Charter breakdown
# expects: the price lists the trip's list price, the pay-now extras, the Skippit fees, the VAT and the total, then Included and Paid at the marina with the base extras and the refundable deposit (offer-breakdown.tsx: OfferBreakdown) -> Charter breakdown
# expects: a supplier discount shows as a negative Discount row after the list price (offer-breakdown.tsx: OfferBreakdown) -> Discount row
# expects: when the server answers 409 quote.changed and the total is the same, the alert says the terms of this trip were updated (book/[product]/[id].tsx: failureMessage, onRequest) -> Terms changed

s=verify-book-charter-view
client=$s-client@example.com
admin=verify-fixture-admin@example.com
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"
export LC_ALL=C

money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }
overview() { api.sh --as "$client" GET "/api/bookings/overview?product=$breeze&from=2027-06-05&to=2027-06-12&guests=4"; }

cleanup() {
  fault.sh stop
  nausys-stub.sh post reset > /dev/null || true
  db.sh "delete from skp_supplier_operation where booking_fk in ($mine); delete from skp_nausys_reservation where booking_id in ($mine); delete from skp_booking where id in ($mine)" > /dev/null || true
}

cleanup
account.sh create "$client" user Verify Charterer > /dev/null
breeze=$(yacht.sh id 'Stub Breeze')
if [[ -z $breeze ]]; then
  account.sh create "$admin" admin > /dev/null
  nausys=$(api.sh --as "$admin" GET /api/admin/yacht-connections | jq -er 'first(.[] | select(.provider == "NAUSYS")) | .id')
  api.sh --as "$admin" POST "/api/admin/yacht-connections/$nausys/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
  breeze=$(yacht.sh id 'Stub Breeze')
fi
test -n "$breeze"
overview > "$EVIDENCE/overview.json"
link="book/yachts/$breeze?from=2027-06-05&to=2027-06-12&guests=4"

step "Charter breakdown" "Log in and open the booking step of Stub Breeze for 5-12 June 2027 with four guests; it shows check-in Sat, 5 Jun 2027, 17:00 and check-out Sat, 12 Jun 2027, 09:00, the 7 days' list price, Transit log, the Skippit fees, VAT and the total of the overview, Included: Skipper insurance, and under Paid at the marina the Final cleaning and the Refundable security deposit."
app.sh reset
maestro.sh flow charter-breakdown <<EOF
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
- inputText: '$client'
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
      text: 'Log out'
    timeout: 20000
EOF
app.sh open "$link"
maestro.sh flow charter-breakdown-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Sat, 5 Jun 2027, 17:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sat, 12 Jun 2027, 09:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Alimos Marina, Athens'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Skippit fees'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '7 days trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .quote.breakdown.listPrice "$EVIDENCE/overview.json")")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Transit log'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money 15000)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .offer.commission "$EVIDENCE/overview.json")")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .offer.vat "$EVIDENCE/overview.json")")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .offer.total "$EVIDENCE/overview.json")")'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Discount'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Refundable security deposit'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Included: Skipper insurance'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Paid at the marina'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Not part of the total: you pay these to the charter company when you board\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Final cleaning'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money 12000)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Refundable security deposit'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money 200000)'
    timeout: 20000
- takeScreenshot: charter-breakdown
EOF
mv "$VERIFY_DIR/charter-breakdown.png" "$EVIDENCE/charter-breakdown.png"

step "Discount row" "With a 10% discount at Nausys, open the booking step again; a Discount row shows the discount after the list price and the total follows the new overview."
nausys-stub.sh post discount/10 > /dev/null
overview > "$EVIDENCE/discounted.json"
app.sh restart
app.sh open "$link"
maestro.sh flow discount-row <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Skippit fees'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '7 days trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Discount'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '-$(money "$(jq .quote.breakdown.discount "$EVIDENCE/discounted.json")")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .offer.total "$EVIDENCE/discounted.json")")'
    timeout: 20000
- takeScreenshot: discount
EOF
mv "$VERIFY_DIR/discount.png" "$EVIDENCE/discount.png"
nausys-stub.sh post discount/0 > /dev/null

step "Terms changed" "The yacht's terms change after the booking step loaded, at the same price. Request to book answers 409 quote.changed; the alert says the terms of this trip were updated, the total stays the same, and no booking is stored."
app.sh restart
app.sh open "$link"
maestro.sh flow terms-changed <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Skippit fees'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '7 days trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .offer.total "$EVIDENCE/overview.json")")'
    timeout: 20000
EOF
db.sh "update skp_yacht set terms_version = terms_version + 1 where id = $breeze" > /dev/null
maestro.sh flow terms-changed-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'The terms of this trip were updated\\. Check the details and book again to accept them\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq .offer.total "$EVIDENCE/overview.json")")'
    timeout: 20000
- takeScreenshot: terms-changed
EOF
mv "$VERIFY_DIR/terms-changed.png" "$EVIDENCE/terms-changed.png"
test "$(db.sh "select count(*) from skp_booking where id in ($mine)")" = 0

