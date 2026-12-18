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
# deadline: 480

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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
reopen business/listings
ui.sh tap 'desc=Import from a provider'
ui.sh wait 'text=Provider access' 'desc~=^Provider' > /dev/null
ui.sh scroll 'text=No requests yet.' > /dev/null
ui.sh scroll 'desc=Account or company at the provider' '' up > /dev/null
ui.sh type 'desc=Account or company at the provider' 'Stub Fleet, Charter Company 1002'
ui.sh type 'desc=Note' 'Stub Harbour, Stub Lagoon and Stub Cove are mine'
ui.sh hide-keyboard
ui.sh tap 'desc=Send request'
ui.sh scroll 'text=NAUSYS · Stub Fleet, Charter Company 1002' > /dev/null
ui.sh wait 'text=Requested' > /dev/null
grant=$(api.sh --as "$owner" GET /api/business/yacht-connections | jq -er '.[] | select(.state == "REQUESTED" and .note == "Stub Harbour, Stub Lagoon and Stub Cove are mine") | .id')

step "Accept and preview" "Staff grant Stub Harbour, Stub Lagoon and Stub Cove with every right and Nausys starts offering the last two; reopened, the request shows Granted with three boats, Accept this access makes it ready, and Choose boats lists Stub Harbour as listed by Skippit and the other two as new."
api.sh --as "$admin" PUT "/api/admin/yacht-grants/$grant" "$(jq -nc --argjson c "$connection" '{connection: $c, vessels: [{scope: "1002", key: "4008"}, {scope: "1002", key: "4009"}, {scope: "1002", key: "4010"}], canImport: true, canSync: true, canBook: true, presentation: true, calendar: true}')" > /dev/null
nausys-stub.sh post show/4009 > /dev/null
nausys-stub.sh post show/4010 > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-connections/$connection/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
test -z "$(listing_of 4009)$(listing_of 4010)"
reopen business/connections
ui.sh scroll 'desc=Accept this access' > /dev/null
ui.sh wait 'text=Granted' 'text=3 boats: one-time import, continuous sync, sell through the provider, description and photos, calendar' > /dev/null
ui.sh tap 'desc=Accept this access'
ui.sh wait 'text=Ready to use' 'desc=Choose boats' > /dev/null
ui.sh tap 'desc=Choose boats'
ui.sh wait 'text~=^Stub Harbour' 'text~=^Listed by Skippit' 'text~=^Stub Lagoon' > /dev/null
ui.sh scroll 'text~=^Stub Cove' > /dev/null
ui.sh shot "$EVIDENCE/preview.png"

step "Import" "Keep Stub Lagoon in sync as a new listing and claim Stub Harbour; then copy Stub Cove once. The results say each was imported or claimed, and the backend has an owner draft of each new boat and an open claim of Skippit's listing."
ui.sh scroll 'desc=Choose Stub Lagoon' '' up > /dev/null
ui.sh tap 'desc=Choose Stub Lagoon'
ui.sh tap 'desc=Choose Stub Harbour'
ui.sh scroll 'desc=Import chosen boats' > /dev/null
ui.sh tap 'desc=Import chosen boats'
ui.sh scroll 'text~=^4009: imported as a draft' > /dev/null
ui.sh scroll 'text~=^4008: claim started, add a proof below' '' up > /dev/null
ui.sh scroll 'desc~=^Import, ' '' up > /dev/null
ui.sh tap 'desc~=^Import, '
ui.sh tap 'desc=Copy once'
ui.sh scroll 'desc=Choose Stub Cove' > /dev/null
ui.sh tap 'desc=Choose Stub Cove'
ui.sh scroll 'desc=Import chosen boats' > /dev/null
ui.sh tap 'desc=Import chosen boats'
ui.sh scroll 'text~=^4010: imported as a draft' > /dev/null
ui.sh shot "$EVIDENCE/imported.png"
lagoon=$(listing_of 4009)
cove=$(listing_of 4010)
test "$(state "$lagoon")" = "DRAFT OWNER $owner -"
test "$(state "$cove")" = "DRAFT OWNER $owner SOURCE_SWITCH"
test "$(state "$harbour")" = "ACTIVE SKIPPIT - -"
api.sh --as "$owner" GET /api/business/yacht-reviews | jq -e --argjson h "$harbour" 'any(.[]; .kind == "CLAIM" and .listing == $h and .state == "DRAFT")' > /dev/null

step "Read the imported listings" "Stub Lagoon names Nausys as the source of its specs, description and calendar, and its details and photos offer no Save or delete; Stub Cove is managed here, offers Save and says its sales wait for a calendar check."
reopen "business/yachts/$lagoon"
ui.sh wait 'text=Stub Lagoon' 'desc=Specs' 'desc=Description and photos' 'desc=Calendar and booking' > /dev/null
test "$(ui.sh dump /dev/stdout | grep -o 'Synced from NAUSYS' | wc -l)" = 3
ui.sh shot "$EVIDENCE/synced.png"
ui.sh tap 'desc~=^Details'
ui.sh wait 'desc~=^Name' > /dev/null
ui.sh gone 'desc=Save' > /dev/null
ui.sh tap 'desc=Navigate up'
ui.sh tap 'desc~=^Photos'
ui.sh wait 'desc=Photo 1' 'text=From the provider' > /dev/null
ui.sh gone 'desc~=^Delete photo' > /dev/null
reopen "business/yachts/$cove"
ui.sh wait 'text=Stub Cove' 'text=Sales are paused until staff reconcile the calendar.' > /dev/null
test "$(ui.sh dump /dev/stdout | grep -o 'Managed here' | wc -l)" = 3
ui.sh tap 'desc~=^Details'
ui.sh scroll 'desc=Save' > /dev/null

step "Claim with a proof" "On Provider access the claim of Stub Harbour waits for a proof; add a photo of the proof and submit: it waits for staff, and once they approve, the owner manages the same Stub Harbour listing."
reopen business/connections
ui.sh scroll 'text=Stub Harbour (provider boat 4008)' > /dev/null
ui.sh scroll 'desc=Choose a photo: Add proof' > /dev/null
ui.sh tap 'desc=Choose a photo: Add proof'
ui.sh tap 'desc~=^Photo taken on'
ui.sh scroll 'desc~=^Remove ' > /dev/null
ui.sh scroll 'desc=Submit for review' > /dev/null
ui.sh tap 'desc=Submit for review'
ui.sh scroll 'text=Staff are checking your proof.' > /dev/null
claim=$(api.sh --as "$owner" GET /api/business/yacht-reviews | jq -er --argjson h "$harbour" '.[] | select(.kind == "CLAIM" and .listing == $h and .state == "PENDING") | .id')
test "$(state "$harbour")" = "ACTIVE SKIPPIT - -"
revision=$(api.sh --as "$admin" GET "/api/admin/yacht-reviews/$claim" | jq -er .revision)
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$claim/approve" "{\"revision\":$revision}" > /dev/null
test "$(state "$harbour")" = "ACTIVE OWNER $owner -"
reopen business/listings
ui.sh wait 'desc=Stub Harbour' 'desc=Stub Lagoon' > /dev/null
ui.sh shot "$EVIDENCE/claimed.png"

step "Lose access" "Staff revoke the access with a reason; Provider access shows it Ended with the reason and Stub Lagoon says its sales are paused; a new request is withdrawn with Disconnect."
api.sh --as "$admin" POST "/api/admin/yacht-grants/$grant/revoke" '{"reason":"The charter contract ended"}' > /dev/null
test "$(state "$lagoon")" = "DRAFT OWNER $owner ACCESS_LOST"
reopen business/connections
ui.sh scroll 'text=The charter contract ended' > /dev/null
ui.sh wait 'text=Ended' > /dev/null
ui.sh scroll 'desc=Account or company at the provider' '' up > /dev/null
ui.sh type 'desc=Account or company at the provider' 'Stub Fleet, New Mandate'
ui.sh hide-keyboard
ui.sh tap 'desc=Send request'
ui.sh scroll 'desc=Disconnect' > /dev/null
ui.sh tap 'desc=Disconnect'
ui.sh scroll 'text=Disconnected by the owner' > /dev/null
api.sh --as "$owner" GET /api/business/yacht-connections | jq -e '.[] | select(.account == "Stub Fleet, New Mandate") | .state == "REJECTED"' > /dev/null
reopen "business/yachts/$lagoon"
ui.sh wait 'text=Sales are paused: your booking access through the provider ended. Ask for access again.' > /dev/null
ui.sh shot "$EVIDENCE/access-lost.png"
