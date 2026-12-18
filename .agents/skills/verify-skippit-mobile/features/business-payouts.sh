# Keep the bank accounts Skippit pays you on: add one and delete one, from the business side's Settings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/payouts/index.tsx src/app/business/payouts/add.tsx src/components/business/settings-list.tsx src/app/business/(tabs)/settings.tsx src/components/settings/settings-row.tsx src/hooks/use-form.ts src/utils/confirm.ts
# covers: /business/settings, /business/payouts, /business/payouts/add
# expects: the business side's Settings leads to Companies, Payout and Personal & Security (business/(tabs)/settings.tsx: BusinessSettingsScreen) -> Open the list
# expects: an owner without bank accounts sees No bank accounts yet (payouts/index.tsx: PayoutsScreen, settings-list.tsx: SettingsList) -> Open the list
# expects: when the list cannot load it says so, and Try again loads it (settings-list.tsx: SettingsList) -> Open the list
# expects: an empty form says what each field needs, and shows no mismatch for two empty IBANs (payouts/add.tsx: validate) -> Refuse bad values
# expects: an IBAN, a SWIFT / BIC code or a confirmation that is wrong is refused, and the message goes once it is right (payouts/add.tsx: validate) -> Refuse bad values
# expects: spaces and small letters in an IBAN or a SWIFT / BIC code are put right as they are typed (payouts/add.tsx: codeOf) -> Refuse bad values
# expects: when the account cannot be saved, the form says so; saving it returns to the list, which shows its bank (payouts/add.tsx: onSubmit) -> Add a bank account
# expects: deleting an account asks first and keeps the others; a failed delete says so (settings-list.tsx: onDelete) -> Delete a bank account
# deadline: 240

owner=verify-payouts-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Payouts > /dev/null
cleanup() { fault.sh stop; }
accounts() { api.sh --as "$owner" GET /api/settings/payouts; }
says() { ui.sh scroll "text=$1" > /dev/null; }

step "Open the list" "Log in and open Payout from the business side's Settings while the backend fails, then choose Try again; there are no bank accounts yet."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
ui.sh tap 'desc=Dashboard'
ui.sh tap 'desc=Settings'
ui.sh wait 'desc~=^Companies,' 'desc~=^Payout,' 'desc~=^Personal & Security,' > /dev/null
ui.sh shot "$EVIDENCE/settings.png"
fault.sh start GET /api/settings/payouts 500
ui.sh tap 'desc~=^Payout,'
ui.sh wait 'text=Something went wrong. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/load-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=No bank accounts yet.' > /dev/null
ui.sh shot "$EVIDENCE/empty.png"

step "Refuse bad values" "Add an empty bank account, then one with a wrong IBAN, SWIFT code and confirmation, then right ones; the fields say what is wrong until it is right."
ui.sh tap 'desc=Add bank account'
ui.sh wait 'text=Add a bank account' 'desc=Account holder name' > /dev/null
ui.sh tap 'desc=Add bank account'
ui.sh wait 'text=Enter the account holder’s name' 'text=Enter the bank name' 'text=Enter the IBAN' > /dev/null
says 'Enter the SWIFT / BIC code'
test "$(ui.sh has 'text=The IBANs don’t match' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/empty-form.png"
ui.sh type 'desc=Account holder name' 'Verify Payouts'
ui.sh type 'desc=Bank name' 'Aegean Bank'
ui.sh type 'desc=IBAN' 'GR1601101250000000012300696'
ui.sh type 'desc=Confirm IBAN' 'GR1601101250000000012300695'
ui.sh type 'desc=SWIFT / BIC ID' 'ETHN'
says 'This SWIFT / BIC code isn’t valid'
ui.sh wait 'text=This IBAN isn’t valid' 'text=The IBANs don’t match' > /dev/null
ui.sh shot "$EVIDENCE/invalid.png"
ui.sh type 'desc=SWIFT / BIC ID' 'ethngraa'
ui.sh type 'desc=IBAN' 'gr16 0110 1250 0000 0001 2300 695'
ui.sh gone 'text=This IBAN isn’t valid' > /dev/null
ui.sh gone 'text=This SWIFT / BIC code isn’t valid' > /dev/null
ui.sh gone 'text=The IBANs don’t match' > /dev/null
test "$(ui.sh text 'desc=IBAN')|$(ui.sh text 'desc=SWIFT / BIC ID')" = 'GR1601101250000000012300695|ETHNGRAA'
test "$(accounts | jq length)" = 0

step "Add a bank account" "Save it while the backend fails, then again; the list shows the bank, and the account is stored."
fault.sh start POST /api/settings/payouts 500
ui.sh scroll 'desc=Add bank account' > /dev/null
ui.sh tap 'desc=Add bank account'
says 'Your change could not be saved. Please try again.'
ui.sh shot "$EVIDENCE/failed.png"
ui.sh scroll 'desc=Add bank account' > /dev/null
ui.sh tap 'desc=Add bank account'
ui.sh wait 'text=Payout' 'desc=Delete Aegean Bank' > /dev/null
ui.sh shot "$EVIDENCE/added.png"
accounts | tee "$EVIDENCE/accounts.json" | jq -e '.[0] | [.type, .holderName, .bankName, .iban, .swift] == ["BANK_ACCOUNT", "Verify Payouts", "Aegean Bank", "GR1601101250000000012300695", "ETHNGRAA"]' > /dev/null

step "Delete a bank account" "With a second account, delete the first: choose Cancel, then delete it while the backend fails, then delete it; the second one stays."
api.sh --as "$owner" POST /api/settings/payouts '{"type":"BANK_ACCOUNT","holderName":"Verify Payouts","bankName":"Second Bank","iban":"GR1601101250000000012300695","swift":"ETHNGRAA"}' > /dev/null
app.sh restart
app.sh open business/payouts
ui.sh tap 'desc=Delete Aegean Bank'
ui.sh wait 'text=Delete Aegean Bank' > /dev/null
ui.sh shot "$EVIDENCE/confirm-delete.png"
ui.sh tap 'text=CANCEL'
fault.sh start DELETE /api/settings/payouts 500
ui.sh tap 'desc=Delete Aegean Bank'
ui.sh tap 'text=DELETE'
ui.sh wait 'text=Something went wrong. Please try again.' 'desc=Delete Second Bank' > /dev/null
ui.sh tap 'desc=Delete Aegean Bank'
ui.sh tap 'text=DELETE'
ui.sh gone 'desc=Delete Aegean Bank' > /dev/null
ui.sh wait 'desc=Delete Second Bank' > /dev/null
test "$(accounts | jq -r '[.[].bankName] | join(",")')" = 'Second Bank'
