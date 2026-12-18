# Import your boats from a provider: ask for access, accept what staff grant, preview the boats, import them to keep in sync or once, and claim a boat Skippit already lists.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/connections/index.tsx src/app/business/connections/[id].tsx src/components/business/yachts/owner-yachts.tsx src/components/business/yachts/owner-review-panel.tsx src/app/business/yachts/[id]/index.tsx src/app/business/yachts/[id]/details.tsx src/app/business/yachts/[id]/photos.tsx src/components/business/yachts/yacht-screen.tsx src/hooks/use-owner-action.ts src/actions/refresh.ts
# covers: /business/connections, /business/connections/[id], /business/yachts/[id], /business/yachts/[id]/details, /business/yachts/[id]/photos, /business/listings
# expects: Import from a provider on Listings opens Provider access, where an owner asks for access with the account and a note, and the request shows as Requested (owner-yachts.tsx: OwnerYachts; connections/index.tsx: ConnectionsScreen, RequestForm, onSend) -> Ask for access
# expects: granted access is accepted with Accept this access and then offers Choose boats, which previews each boat as new or listed by Skippit with its departures (connections/index.tsx: GrantCard, act; connections/[id].tsx: ConnectionImportScreen, ImportScreen) -> Accept and preview
# expects: chosen boats import to keep in sync or once as new listings, a boat Skippit lists becomes a claim of its listing, and the results say so with a link to each new listing (connections/[id].tsx: ImportScreen, targets, toggle, onCommit) -> Import
# expects: a synced listing names its provider for every group and offers no Save or photo deletes, while a one-time import is managed here, offers Save and says its sales wait for a calendar check (index.tsx: Overview; details.tsx: Details; photos.tsx: Photos) -> Read the imported listings
# expects: a claim waits on Provider access until the owner adds a proof and submits it, and once staff approve it the owner manages the same listing (connections/index.tsx: ConnectionsScreen; owner-review-panel.tsx: OwnerReviewPanel) -> Claim with a proof
# expects: when staff revoke the access the request shows Ended with their reason and the synced listing says its sales are paused, and Disconnect withdraws a new request (connections/index.tsx: GrantCard; index.tsx: Overview) -> Lose access
# deadline: 650

s=verify-business-yacht-import
owner=$s-${EPOCHSECONDS: -5}@example.com
admin=verify-fixture-admin@example.com
fleet_keys="'4008', '4009', '4010'"
listing_of() { db.sh "select y.id from skp_external_ref r join skp_yacht y on y.vessel_fk = r.vessel_fk and y.is_current where r.connection_fk = $connection and r.kind = 'VESSEL' and r.external_key = '$1' order by y.id limit 1"; }
state() { db.sh "select p.status || ' ' || y.manager || ' ' || coalesce(u.email, '-') || ' ' || coalesce(y.paused, '-') from skp_yacht y join skp_product p on p.id = y.id left join skp_user u on u.id = p.user_fk where y.id = $1"; }
reopen() { app.sh restart; app.sh open "$1"; }
cleanup() {
  photo.sh remove
  db.sh "update skp_provider_grant set state = 'REVOKED', reason = 'verify cleanup', decided_at = now() where owner_fk = (select id from skp_user where email = '$owner') and state <> 'REVOKED'" > /dev/null || true
  [[ -n ${connection:-} ]] && db.sh "create temp table gone as select vessel_fk from skp_external_ref where connection_fk = $connection and kind = 'VESSEL' and external_key in ($fleet_keys);
      update skp_product set status = 'DELETED' where id in (select id from skp_yacht where vessel_fk in (select vessel_fk from gone));
      update skp_yacht set is_current = false, specs_connection_fk = null, presentation_connection_fk = null, booking_connection_fk = null where vessel_fk in (select vessel_fk from gone);
      update skp_vessel set status = 'DELETED' where id in (select vessel_fk from gone);
      delete from skp_vessel_occupancy where vessel_fk in (select vessel_fk from gone);
      delete from skp_external_ref where vessel_fk in (select vessel_fk from gone)" > /dev/null || true
  nausys-stub.sh post reset > /dev/null || true
}
account.sh create "$owner" business Verify Owner > /dev/null
connection=$(api.sh --as "$admin" GET /api/admin/yacht-connections | jq -er 'first(.[] | select(.provider == "NAUSYS" and .owner == null)) | .id')
nausys-stub.sh post reset > /dev/null
nausys-stub.sh post show/4008 > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-connections/$connection/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
harbour=$(listing_of 4008)
test -n "$harbour"

step "Ask for access" "Log in, choose Import from a provider on Listings, enter the account Stub Fleet and a note and send the request; it shows as Requested."
photo.sh add
app.sh reset
maestro.sh flow ask-for-access <<EOF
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
- inputText: '$owner'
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
      text: 'Personal & Security'
    timeout: 20000
EOF
reopen business/listings
maestro.sh flow ask-for-access-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Import from a provider'
- extendedWaitUntil:
    visible:
      text: 'Provider access'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Provider.*'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'No requests yet\\.'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Account or company at the provider'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Account or company at the provider'
- eraseText: 50
- inputText: 'Stub Fleet, Charter Company 1002'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Note'
- eraseText: 50
- inputText: 'Stub Harbour, Stub Lagoon and Stub Cove are mine'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Send request'
- scrollUntilVisible:
    element:
      text: 'NAUSYS · Stub Fleet, Charter Company 1002'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Requested'
    timeout: 20000
EOF
grant=$(api.sh --as "$owner" GET /api/business/yacht-connections | jq -er '.[] | select(.state == "REQUESTED" and .note == "Stub Harbour, Stub Lagoon and Stub Cove are mine") | .id')

step "Accept and preview" "Staff grant Stub Harbour, Stub Lagoon and Stub Cove with every right and Nausys starts offering the last two; reopened, the request shows Granted with three boats, Accept this access makes it ready, and Choose boats lists Stub Harbour as listed by Skippit and the other two as new."
api.sh --as "$admin" PUT "/api/admin/yacht-grants/$grant" "$(jq -nc --argjson c "$connection" '{connection: $c, vessels: [{scope: "1002", key: "4008"}, {scope: "1002", key: "4009"}, {scope: "1002", key: "4010"}], canImport: true, canSync: true, canBook: true, presentation: true, calendar: true}')" > /dev/null
nausys-stub.sh post show/4009 > /dev/null
nausys-stub.sh post show/4010 > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-connections/$connection/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
test -z "$(listing_of 4009)$(listing_of 4010)"
reopen business/connections
maestro.sh flow accept-and-preview <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Accept this access'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Granted'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '3 boats: one-time import, continuous sync, sell through the provider, description and photos, calendar'
    timeout: 20000
- tapOn:
    text: 'Accept this access'
- extendedWaitUntil:
    visible:
      text: 'Ready to use'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Choose boats'
    timeout: 20000
- tapOn:
    text: 'Choose boats'
- extendedWaitUntil:
    visible:
      text: '^Stub Harbour.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Listed by Skippit.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Stub Lagoon.*'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '^Stub Cove.*'
    direction: DOWN
    timeout: 20000
- takeScreenshot: preview
EOF
mv "$VERIFY_DIR/preview.png" "$EVIDENCE/preview.png"

step "Import" "Keep Stub Lagoon in sync as a new listing and claim Stub Harbour; then copy Stub Cove once. The results say each was imported or claimed, and the backend has an owner draft of each new boat and an open claim of Skippit's listing."
maestro.sh flow import <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Choose Stub Lagoon'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Choose Stub Lagoon'
- tapOn:
    text: 'Choose Stub Harbour'
- scrollUntilVisible:
    element:
      text: 'Import chosen boats'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Import chosen boats'
- scrollUntilVisible:
    element:
      text: '^4009: imported as a draft.*'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '^4008: claim started, add a proof below.*'
    direction: UP
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '^Import, .*'
    direction: UP
    timeout: 20000
- tapOn:
    text: '^Import, .*'
- tapOn:
    text: 'Copy once'
- scrollUntilVisible:
    element:
      text: 'Choose Stub Cove'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Choose Stub Cove'
- scrollUntilVisible:
    element:
      text: 'Import chosen boats'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Import chosen boats'
- scrollUntilVisible:
    element:
      text: '^4010: imported as a draft.*'
    direction: DOWN
    timeout: 20000
- takeScreenshot: imported
EOF
mv "$VERIFY_DIR/imported.png" "$EVIDENCE/imported.png"
lagoon=$(listing_of 4009)
cove=$(listing_of 4010)
test "$(state "$lagoon")" = "DRAFT OWNER $owner -"
test "$(state "$cove")" = "DRAFT OWNER $owner SOURCE_SWITCH"
test "$(state "$harbour")" = "ACTIVE SKIPPIT - -"
api.sh --as "$owner" GET /api/business/yacht-reviews | jq -e --argjson h "$harbour" 'any(.[]; .kind == "CLAIM" and .listing == $h and .state == "DRAFT")' > /dev/null

step "Read the imported listings" "Stub Lagoon names Nausys as the source of its specs, description and calendar, and its details and photos offer no Save or delete; Stub Cove is managed here, offers Save and says its sales wait for a calendar check."
reopen "business/yachts/$lagoon"
maestro.sh flow read-the-imported-listings <<EOF
- extendedWaitUntil:
    visible:
      text: 'Stub Lagoon'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Specs'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Description and photos'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Calendar and booking'
    timeout: 20000
EOF
test "$(ui.sh dump /dev/stdout | grep -o 'Synced from NAUSYS' | wc -l)" = 3
maestro.sh flow read-the-imported-listings-2 <<EOF
- takeScreenshot: synced
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Details.*'
- extendedWaitUntil:
    visible:
      text: '^Name.*'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Save'
    timeout: 20000
- tapOn:
    text: 'Navigate up'
- tapOn:
    text: '^Photos.*'
- extendedWaitUntil:
    visible:
      text: 'Photo 1'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'From the provider'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '^Delete photo.*'
    timeout: 20000
EOF
mv "$VERIFY_DIR/synced.png" "$EVIDENCE/synced.png"
reopen "business/yachts/$cove"
maestro.sh flow read-the-imported-listings-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Stub Cove'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sales are paused until staff reconcile the calendar\\.'
    timeout: 20000
EOF
test "$(ui.sh dump /dev/stdout | grep -o 'Managed here' | wc -l)" = 3
maestro.sh flow read-the-imported-listings-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Details.*'
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
EOF

step "Claim with a proof" "On Provider access the claim of Stub Harbour waits for a proof; add a photo of the proof and submit: it waits for staff, and once they approve, the owner manages the same Stub Harbour listing."
reopen business/connections
maestro.sh flow claim-with-a-proof <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Stub Harbour \\(provider boat 4008\\)'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Choose a photo: Add proof'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Choose a photo: Add proof'
- tapOn:
    text: '^Photo taken on.*'
- scrollUntilVisible:
    element:
      text: '^Remove .*'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Submit for review'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Submit for review'
- scrollUntilVisible:
    element:
      text: 'Staff are checking your proof\\.'
    direction: DOWN
    timeout: 20000
EOF
claim=$(api.sh --as "$owner" GET /api/business/yacht-reviews | jq -er --argjson h "$harbour" '.[] | select(.kind == "CLAIM" and .listing == $h and .state == "PENDING") | .id')
test "$(state "$harbour")" = "ACTIVE SKIPPIT - -"
revision=$(api.sh --as "$admin" GET "/api/admin/yacht-reviews/$claim" | jq -er .revision)
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$claim/approve" "{\"revision\":$revision}" > /dev/null
test "$(state "$harbour")" = "ACTIVE OWNER $owner -"
reopen business/listings
maestro.sh flow claim-with-a-proof-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Stub Harbour'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Stub Lagoon'
    timeout: 20000
- takeScreenshot: claimed
EOF
mv "$VERIFY_DIR/claimed.png" "$EVIDENCE/claimed.png"

step "Lose access" "Staff revoke the access with a reason; Provider access shows it Ended with the reason and Stub Lagoon says its sales are paused; a new request is withdrawn with Disconnect."
api.sh --as "$admin" POST "/api/admin/yacht-grants/$grant/revoke" '{"reason":"The charter contract ended"}' > /dev/null
test "$(state "$lagoon")" = "DRAFT OWNER $owner ACCESS_LOST"
reopen business/connections
maestro.sh flow lose-access <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'The charter contract ended'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Ended'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Account or company at the provider'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Account or company at the provider'
- eraseText: 50
- inputText: 'Stub Fleet, New Mandate'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Send request'
- scrollUntilVisible:
    element:
      text: 'Disconnect'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Disconnect'
- scrollUntilVisible:
    element:
      text: 'Disconnected by the owner'
    direction: DOWN
    timeout: 20000
EOF
api.sh --as "$owner" GET /api/business/yacht-connections | jq -e '.[] | select(.account == "Stub Fleet, New Mandate") | .state == "REJECTED"' > /dev/null
reopen "business/yachts/$lagoon"
maestro.sh flow lose-access-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Sales are paused: your booking access through the provider ended\\. Ask for access again\\.'
    timeout: 20000
- takeScreenshot: access-lost
EOF
mv "$VERIFY_DIR/access-lost.png" "$EVIDENCE/access-lost.png"
