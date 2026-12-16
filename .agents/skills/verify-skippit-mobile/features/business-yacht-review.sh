# Send your yacht for review with a proof of ownership, answer a rejection, then hide, show and rename it once approved, and delete a draft.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/yachts/[id]/index.tsx src/app/business/yachts/[id]/details.tsx src/app/business/yachts/[id]/identity.tsx src/components/business/yachts/owner-review-panel.tsx src/components/business/yachts/yacht-screen.tsx src/components/business/yachts/owner-yachts.tsx src/hooks/use-owner-action.ts src/hooks/use-create-yacht.ts src/components/general/photo-buttons.tsx src/utils/photo.ts
# covers: /business/yachts/[id], /business/yachts/[id]/details, /business/yachts/[id]/identity, /business/listings
# expects: Submit for review without a proof shows the backend's reason (owner-review-panel.tsx: OwnerReviewPanel, change; use-owner-action.ts: useOwnerAction) -> Submit without a proof
# expects: a photo of the proof and a note submit the listing, which then waits for staff with its details read-only (owner-review-panel.tsx: OwnerReviewPanel; yacht-screen.tsx: YachtScreen; details.tsx: Details) -> Submit with a proof
# expects: Withdraw takes the listing back to a draft the owner can change (owner-review-panel.tsx: OwnerReviewPanel) -> Withdraw
# expects: a rejection shows the staff's reason and who rejected it, and the owner submits again (owner-review-panel.tsx: OwnerReviewPanel) -> Answer a rejection
# expects: once approved the listing is on sale, and Shown in search hides and shows it again (index.tsx: Overview, onVisible) -> Hide and show
# expects: a published listing is renamed only through a proposal with a proof that staff approve (identity.tsx: Identity, onPropose; owner-review-panel.tsx: OwnerReviewPanel) -> Rename
# expects: Add a yacht on Listings opens a new draft, and Delete draft removes it after a confirmation (owner-yachts.tsx: OwnerYachts; index.tsx: onDelete) -> Delete a draft
# deadline: 480

s=verify-business-yacht-review
owner=$s-owner@example.com
admin=verify-fixture-admin@example.com
files=$VERIFY_DIR/files
mkdir -p "$files"
yacht() { api.sh --as "$owner" GET "/api/business/listings/yachts/$yid"; }
revision() { api.sh --as "$admin" GET "/api/admin/yacht-reviews/$1" | jq -er .revision; }
reopen() { app.sh restart; app.sh open "$1"; }
cleanup() {
  photo.sh remove
  db.sh "update skp_product set status = 'DELETED' where user_fk = (select id from skp_user where email = '$owner')" > /dev/null || true
}
account.sh create "$owner" business Verify Owner > /dev/null
db.sh "update skp_product set status = 'DELETED' where user_fk = (select id from skp_user where email = '$owner')" > /dev/null
yid=$(api.sh --as "$owner" POST /api/business/listings/yachts | jq -er .id)
category=$(api.sh --as "$owner" GET /api/business/listings/yachts/options | jq -er '.categories[] | select(.name == "Sailing yacht") | .id')
api.sh --as "$owner" PUT "/api/business/listings/yachts/$yid" "$(jq -nc --argjson c "$category" '{name: "Verify Sirocco", category: $c, builder: "Verify Yards", model: "Verify 41", maxPersons: 8, cabins: 4, charterType: "BAREBOAT", descriptionEn: "A roomy boat for families."}')" > /dev/null
marina=$(place.sh ref 'Olympic Marina')
api.sh --as "$owner" PUT "/api/business/listings/yachts/$yid/schedules" "$(jq -nc --arg d "$marina" '[{departure: $d, checkInDays: ["SATURDAY"], checkOutDays: ["SATURDAY"], checkInTime: "17:00", checkOutTime: "09:00", minNights: 7}]')" > /dev/null
api.sh --as "$owner" PUT "/api/business/listings/yachts/$yid/rates" '{"from":"2027-06-05","to":"2027-06-26","amount":30000}' > /dev/null
convert -size 800x600 xc:'#2f6f9f' "$files/sirocco.png"
curl -fsS --max-time 30 -H "Authorization: Bearer $(account.sh token "$owner")" -H 'X-Skippit-Client: native' \
  -F "file=@$files/sirocco.png;type=image/png" "$API/api/business/listings/yachts/$yid/photos" > /dev/null
yacht | jq -e '.missing == [] and .status == "DRAFT"' > /dev/null
review=$(yacht | jq -er .review.id)

step "Submit without a proof" "Log in, open the draft and choose Submit for review with no proof; the backend's reason shows and the listing stays a draft."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
reopen "business/yachts/$yid"
ui.sh wait 'text=Verify Sirocco' > /dev/null
ui.sh scroll 'text=Not submitted' > /dev/null
ui.sh wait 'text=Listing review' 'text=Not submitted' > /dev/null
ui.sh scroll 'desc=Submit for review' > /dev/null
ui.sh tap 'desc=Submit for review'
ui.sh scroll 'text=Add proof that you own the yacht before submitting' > /dev/null
yacht | jq -e '.status == "DRAFT"' > /dev/null

step "Submit with a proof" "Add a photo of the proof and a note and submit; the review waits for staff, the listing waits for review and its details offer no Save."
ui.sh scroll 'desc=Choose a photo: Add proof' > /dev/null
ui.sh tap 'desc=Choose a photo: Add proof'
ui.sh tap 'desc~=^Photo taken on'
ui.sh scroll 'desc~=^Remove ' > /dev/null
ui.sh type 'desc=Note for staff' 'The registration names me.'
ui.sh hide-keyboard
ui.sh scroll 'desc=Submit for review' > /dev/null
ui.sh tap 'desc=Submit for review'
ui.sh scroll 'text=Staff are checking your proof.' > /dev/null
ui.sh wait 'text=Waiting for staff' 'desc=Withdraw' > /dev/null
api.sh --as "$owner" GET "/api/business/yacht-reviews/$review" | jq -e '.state == "PENDING" and .note == "The registration names me." and (.proofs | length) == 1' > /dev/null
yacht | jq -e '.status == "PENDING"' > /dev/null
ui.sh shot "$EVIDENCE/submitted.png"
ui.sh scroll 'desc~=^Details' '' up > /dev/null
ui.sh tap 'desc~=^Details'
ui.sh wait 'text=The listing waits for review. Withdraw the review to make changes.' > /dev/null
ui.sh gone 'desc=Save' > /dev/null
ui.sh tap 'desc=Navigate up'

step "Withdraw" "Choose Withdraw; the review is not submitted any more and the listing is a draft again."
ui.sh scroll 'desc=Withdraw' > /dev/null
ui.sh tap 'desc=Withdraw'
ui.sh scroll 'desc=Submit for review' > /dev/null
ui.sh wait 'text=Not submitted' > /dev/null
yacht | jq -e '.status == "DRAFT" and .review.state == "DRAFT"' > /dev/null

step "Answer a rejection" "Submit again; staff reject it with a reason, which the reopened listing shows with who rejected it; the owner submits once more and it waits for staff."
ui.sh tap 'desc=Submit for review'
ui.sh scroll 'text=Staff are checking your proof.' > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$review/reject" '{"reason":"The photo is too dark to read"}' > /dev/null
reopen "business/yachts/$yid"
ui.sh scroll 'text=Staff rejected it: The photo is too dark to read' > /dev/null
ui.sh scroll 'text~=^Rejected by Fixture Admin on ' > /dev/null
ui.sh shot "$EVIDENCE/rejected.png"
ui.sh scroll 'desc=Submit for review' '' up > /dev/null
ui.sh tap 'desc=Submit for review'
ui.sh scroll 'text=Staff are checking your proof.' > /dev/null
yacht | jq -e '.status == "PENDING"' > /dev/null

step "Hide and show" "Staff approve the listing; the reopened listing is On sale with Shown in search on, and the switch hides it and shows it again."
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$review/approve" "{\"revision\":$(revision "$review")}" > /dev/null
reopen "business/yachts/$yid"
ui.sh wait 'text=On sale' 'desc=Shown in search' > /dev/null
test "$(ui.sh checked 'desc=Shown in search')" = true
ui.sh tap 'desc=Shown in search'
ui.sh wait 'text=Hidden' > /dev/null
yacht | jq -e '.status == "HIDDEN"' > /dev/null
ui.sh tap 'desc=Shown in search'
ui.sh wait 'text=On sale' > /dev/null
yacht | jq -e '.status == "ACTIVE"' > /dev/null
ui.sh shot "$EVIDENCE/on-sale.png"

step "Rename" "Open Rename, propose the name Verify Sirocco Two, add a proof and submit; the listing keeps its name until staff approve, then shows the new one."
ui.sh scroll 'desc~=^Rename' > /dev/null
ui.sh tap 'desc~=^Rename'
ui.sh type 'desc=Name' 'Verify Sirocco Two'
ui.sh hide-keyboard
ui.sh scroll 'desc=Propose' > /dev/null
ui.sh tap 'desc=Propose'
ui.sh scroll 'text=Name change' > /dev/null
rename=$(yacht | jq -er 'select(.identityReview.proposal.name == "Verify Sirocco Two") | .identityReview.id')
ui.sh scroll 'desc=Choose a photo: Add proof' > /dev/null
ui.sh tap 'desc=Choose a photo: Add proof'
ui.sh tap 'desc~=^Photo taken on'
ui.sh scroll 'desc~=^Remove ' > /dev/null
ui.sh scroll 'desc=Submit for review' > /dev/null
ui.sh tap 'desc=Submit for review'
ui.sh scroll 'text=Staff are checking your proof.' > /dev/null
yacht | jq -e '.name == "Verify Sirocco" and .status == "ACTIVE"' > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$rename/approve" "{\"revision\":$(revision "$rename")}" > /dev/null
reopen "business/yachts/$yid"
ui.sh wait 'text=Verify Sirocco Two' 'text=On sale' > /dev/null
yacht | jq -e '.name == "Verify Sirocco Two"' > /dev/null

step "Delete a draft" "On Listings choose Add a yacht; a new draft opens, and Delete draft with a confirmation removes it and returns to Listings, which lists Verify Sirocco Two alone."
reopen business/listings
ui.sh wait 'desc=Verify Sirocco Two' > /dev/null
ui.sh tap 'desc=Add a yacht'
ui.sh wait 'text=Unnamed yacht' > /dev/null
ui.sh scroll 'desc=Delete draft' > /dev/null
ui.sh tap 'desc=Delete draft'
ui.sh tap 'text=DELETE DRAFT'
ui.sh wait 'desc=Verify Sirocco Two' > /dev/null
ui.sh gone 'desc=Unnamed yacht' > /dev/null
api.sh --as "$owner" GET /api/business/listings/yachts | jq -e --argjson y "$yid" '[.[].id] == [$y]' > /dev/null
