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
# deadline: 600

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
python3 -I "$VERIFY_SKILL/bin/png.py" "$files/sirocco.png" 800 600 2f6f9f
curl -fsS --max-time 30 -H "Authorization: Bearer $(account.sh token "$owner")" -H 'X-Skippit-Client: native' \
  -F "file=@$files/sirocco.png;type=image/png" "$API/api/business/listings/yachts/$yid/photos" > /dev/null
yacht | jq -e '.missing == [] and .status == "DRAFT"' > /dev/null
review=$(yacht | jq -er .review.id)

step "Submit without a proof" "Log in, open the draft and choose Submit for review with no proof; the backend's reason shows and the listing stays a draft."
photo.sh add
app.sh reset
maestro.sh flow submit-without-a-proof <<EOF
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
reopen "business/yachts/$yid"
maestro.sh flow submit-without-a-proof-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Verify Sirocco'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Not submitted'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Listing review'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Not submitted'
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
      text: 'Add proof that you own the yacht before submitting'
    direction: DOWN
    timeout: 20000
EOF
yacht | jq -e '.status == "DRAFT"' > /dev/null

step "Submit with a proof" "Add a photo of the proof and a note and submit; the review waits for staff, the listing waits for review and its details offer no Save."
maestro.sh flow submit-with-a-proof <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
- tapOn:
    text: 'Note for staff'
- eraseText: 50
- inputText: 'The registration names me.'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
- extendedWaitUntil:
    visible:
      text: 'Waiting for staff'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Withdraw'
    timeout: 20000
EOF
api.sh --as "$owner" GET "/api/business/yacht-reviews/$review" | jq -e '.state == "PENDING" and .note == "The registration names me." and (.proofs | length) == 1' > /dev/null
yacht | jq -e '.status == "PENDING"' > /dev/null
maestro.sh flow submit-with-a-proof-2 <<EOF
- takeScreenshot: submitted
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '^Details.*'
    direction: UP
    timeout: 20000
- tapOn:
    text: '^Details.*'
- extendedWaitUntil:
    visible:
      text: 'The listing waits for review\\. Withdraw the review to make changes\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Save'
    timeout: 20000
- tapOn:
    text: 'Navigate up'
EOF
mv "$VERIFY_DIR/submitted.png" "$EVIDENCE/submitted.png"

step "Withdraw" "Choose Withdraw; the review is not submitted any more and the listing is a draft again."
maestro.sh flow withdraw <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Withdraw'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Withdraw'
- scrollUntilVisible:
    element:
      text: 'Submit for review'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Not submitted'
    timeout: 20000
EOF
yacht | jq -e '.status == "DRAFT" and .review.state == "DRAFT"' > /dev/null

step "Answer a rejection" "Submit again; staff reject it with a reason, which the reopened listing shows with who rejected it; the owner submits once more and it waits for staff."
maestro.sh flow answer-a-rejection <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Submit for review'
- scrollUntilVisible:
    element:
      text: 'Staff are checking your proof\\.'
    direction: DOWN
    timeout: 20000
EOF
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$review/reject" '{"reason":"The photo is too dark to read"}' > /dev/null
reopen "business/yachts/$yid"
maestro.sh flow answer-a-rejection-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Staff rejected it: The photo is too dark to read'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '^Rejected by Fixture Admin on .*'
    direction: DOWN
    timeout: 20000
- takeScreenshot: rejected
- scrollUntilVisible:
    element:
      text: 'Submit for review'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Submit for review'
- scrollUntilVisible:
    element:
      text: 'Staff are checking your proof\\.'
    direction: DOWN
    timeout: 20000
EOF
mv "$VERIFY_DIR/rejected.png" "$EVIDENCE/rejected.png"
yacht | jq -e '.status == "PENDING"' > /dev/null

step "Hide and show" "Staff approve the listing; the reopened listing is On sale with Shown in search on, and the switch hides it and shows it again."
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$review/approve" "{\"revision\":$(revision "$review")}" > /dev/null
reopen "business/yachts/$yid"
maestro.sh flow hide-and-show <<EOF
- extendedWaitUntil:
    visible:
      text: 'On sale'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Shown in search'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Shown in search'
      checked: true
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Shown in search'
- extendedWaitUntil:
    visible:
      text: 'Hidden'
    timeout: 20000
EOF
yacht | jq -e '.status == "HIDDEN"' > /dev/null
maestro.sh flow hide-and-show-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Shown in search'
- extendedWaitUntil:
    visible:
      text: 'On sale'
    timeout: 20000
EOF
yacht | jq -e '.status == "ACTIVE"' > /dev/null
maestro.sh flow hide-and-show-3 <<EOF
- takeScreenshot: on-sale
EOF
mv "$VERIFY_DIR/on-sale.png" "$EVIDENCE/on-sale.png"

step "Rename" "Open Rename, propose the name Verify Sirocco Two, add a proof and submit; the listing keeps its name until staff approve, then shows the new one."
maestro.sh flow rename <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '^Rename.*'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: '^Rename.*'
- tapOn:
    text: 'Name'
- eraseText: 50
- inputText: 'Verify Sirocco Two'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Propose'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Propose'
- scrollUntilVisible:
    element:
      text: 'Name change'
    direction: DOWN
    timeout: 20000
EOF
rename=$(yacht | jq -er 'select(.identityReview.proposal.name == "Verify Sirocco Two") | .identityReview.id')
maestro.sh flow rename-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
yacht | jq -e '.name == "Verify Sirocco" and .status == "ACTIVE"' > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-reviews/$rename/approve" "{\"revision\":$(revision "$rename")}" > /dev/null
reopen "business/yachts/$yid"
maestro.sh flow rename-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Verify Sirocco Two'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'On sale'
    timeout: 20000
EOF
yacht | jq -e '.name == "Verify Sirocco Two"' > /dev/null

step "Delete a draft" "On Listings choose Add a yacht; a new draft opens, and Delete draft with a confirmation removes it and returns to Listings, which lists Verify Sirocco Two alone."
reopen business/listings
maestro.sh flow delete-a-draft <<EOF
- extendedWaitUntil:
    visible:
      text: 'Verify Sirocco Two'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Add a yacht'
- extendedWaitUntil:
    visible:
      text: 'Unnamed yacht'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Delete draft'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Delete draft'
- tapOn:
    text: 'DELETE DRAFT'
- extendedWaitUntil:
    visible:
      text: 'Verify Sirocco Two'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Unnamed yacht'
    timeout: 20000
EOF
api.sh --as "$owner" GET /api/business/listings/yachts | jq -e --argjson y "$yid" '[.[].id] == [$y]' > /dev/null
