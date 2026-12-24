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
# deadline: 500

owner=verify-payouts-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Payouts > /dev/null
cleanup() { fault.sh stop; }
accounts() { api.sh --as "$owner" GET /api/settings/payouts; }
says() { ui.sh scroll "text=$1" > /dev/null; }

step "Open the list" "Log in and open Payout from the business side's Settings while the backend fails, then choose Try again; there are no bank accounts yet."
app.sh reset
maestro.sh flow open-the-list <<EOF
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
      text: 'Dashboard'
    timeout: 20000
- tapOn:
    text: 'Dashboard'
- tapOn:
    text: 'Settings'
- extendedWaitUntil:
    visible:
      text: '^Companies,.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Payout,.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Personal & Security,.*'
    timeout: 20000
- takeScreenshot: settings
EOF
mv "$VERIFY_DIR/settings.png" "$EVIDENCE/settings.png"
fault.sh start GET /api/settings/payouts 500
maestro.sh flow open-the-list-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Payout,.*'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: load-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'No bank accounts yet\\.'
    timeout: 20000
- takeScreenshot: empty
EOF
mv "$VERIFY_DIR/load-failed.png" "$EVIDENCE/load-failed.png"
mv "$VERIFY_DIR/empty.png" "$EVIDENCE/empty.png"

step "Refuse bad values" "Add an empty bank account, then one with a wrong IBAN, SWIFT code and confirmation, then right ones; the fields say what is wrong until it is right."
maestro.sh flow refuse-bad-values <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Add bank account'
- extendedWaitUntil:
    visible:
      text: 'Add a bank account'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Account holder name'
    timeout: 20000
- tapOn:
    text: 'Add bank account'
- extendedWaitUntil:
    visible:
      text: 'Enter the account holder’s name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter the bank name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter the IBAN'
    timeout: 20000
EOF
says 'Enter the SWIFT / BIC code'
test "$(ui.sh has 'text=The IBANs don’t match' && echo shown || echo absent)" = absent
maestro.sh flow refuse-bad-values-2 <<EOF
- takeScreenshot: empty-form
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Account holder name'
- eraseText: 50
- inputText: 'Verify Payouts'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Bank name'
- eraseText: 50
- inputText: 'Aegean Bank'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'IBAN'
- eraseText: 50
- inputText: 'GR1601101250000000012300696'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Confirm IBAN'
- eraseText: 50
- inputText: 'GR1601101250000000012300695'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'SWIFT / BIC ID'
- eraseText: 50
- inputText: 'ETHN'
EOF
mv "$VERIFY_DIR/empty-form.png" "$EVIDENCE/empty-form.png"
says 'This SWIFT / BIC code isn’t valid'
maestro.sh flow refuse-bad-values-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'This IBAN isn’t valid'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'The IBANs don’t match'
    timeout: 20000
- takeScreenshot: invalid
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'SWIFT / BIC ID'
- eraseText: 50
- inputText: 'ethngraa'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'IBAN'
    point: '98%,50%'
- eraseText: 50
- inputText: 'gr16 0110 1250 0000 0001 2300 695'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    notVisible:
      text: 'This IBAN isn’t valid'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'This SWIFT / BIC code isn’t valid'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'The IBANs don’t match'
    timeout: 20000
EOF
mv "$VERIFY_DIR/invalid.png" "$EVIDENCE/invalid.png"
test "$(ui.sh text 'desc=IBAN')|$(ui.sh text 'desc=SWIFT / BIC ID')" = 'GR1601101250000000012300695|ETHNGRAA'
test "$(accounts | jq length)" = 0

step "Add a bank account" "Save it while the backend fails, then again; the list shows the bank, and the account is stored."
fault.sh start POST /api/settings/payouts 500
maestro.sh flow add-a-bank-account <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Add bank account'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Add bank account'
EOF
says 'Your change could not be saved. Please try again.'
maestro.sh flow add-a-bank-account-2 <<EOF
- takeScreenshot: failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Add bank account'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Add bank account'
- extendedWaitUntil:
    visible:
      text: 'Payout'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete Aegean Bank'
    timeout: 20000
- takeScreenshot: added
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
mv "$VERIFY_DIR/added.png" "$EVIDENCE/added.png"
accounts | tee "$EVIDENCE/accounts.json" | jq -e '.[0] | [.type, .holderName, .bankName, .iban, .swift] == ["BANK_ACCOUNT", "Verify Payouts", "Aegean Bank", "GR1601101250000000012300695", "ETHNGRAA"]' > /dev/null

step "Delete a bank account" "With a second account, delete the first: choose Cancel, then delete it while the backend fails, then delete it; the second one stays."
api.sh --as "$owner" POST /api/settings/payouts '{"type":"BANK_ACCOUNT","holderName":"Verify Payouts","bankName":"Second Bank","iban":"GR1601101250000000012300695","swift":"ETHNGRAA"}' > /dev/null
app.sh restart
app.sh open business/payouts
maestro.sh flow delete-a-bank-account <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete Aegean Bank'
- extendedWaitUntil:
    visible:
      text: 'DELETE'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete Aegean Bank'
    timeout: 20000
- takeScreenshot: confirm-delete
- tapOn:
    text: 'CANCEL'
EOF
mv "$VERIFY_DIR/confirm-delete.png" "$EVIDENCE/confirm-delete.png"
fault.sh start DELETE /api/settings/payouts 500
maestro.sh flow delete-a-bank-account-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete Aegean Bank'
- tapOn:
    text: 'DELETE'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete Second Bank'
    timeout: 20000
- tapOn:
    text: 'Delete Aegean Bank'
- tapOn:
    text: 'DELETE'
- extendedWaitUntil:
    notVisible:
      text: 'Delete Aegean Bank'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete Second Bank'
    timeout: 20000
EOF
test "$(accounts | jq -r '[.[].bankName] | join(",")')" = 'Second Bank'
