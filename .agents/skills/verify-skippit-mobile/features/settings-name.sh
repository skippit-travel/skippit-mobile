# Change the first and last name of your account.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/settings/name.tsx src/components/settings/settings-screen.tsx
# covers: /settings/name
# expects: the form shows the account's current name (name.tsx: NameForm) -> Refuse bad names
# expects: an empty name and a name of one letter or of spaces are refused (name.tsx: validate) -> Refuse bad names
# expects: a backend failure shows Your change could not be saved and keeps the form (name.tsx: NameForm) -> Show failure
# expects: a valid name is saved without the spaces around it, and Personal & Security and Profile show it (name.tsx: NameForm) -> Change name
# expects: the session goes on with the tokens the change returned (api.ts: request, auth-store.ts: startSession) -> Change name

user=verify-settings-name-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Before > /dev/null
id=$(account.sh id "$user")
stored() { db.sh "select first_name || '|' || last_name from skp_user_details where id = (select user_details_fk from skp_user where id = $id)"; }
cleanup() { fault.sh stop; }

step "Refuse bad names" "Log in and open Name; it shows Verify Before. An empty first name and a one-letter last name say why they are refused."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc~=^Name,'
ui.sh wait 'desc=First name' > /dev/null
test "$(ui.sh text 'desc=First name')|$(ui.sh text 'desc=Last name')" = 'Verify|Before'
ui.sh type 'desc=First name' ' '
ui.sh type 'desc=Last name' B
ui.sh tap 'desc=Save'
ui.sh wait 'text=Enter your first name' 'text=Use at least 2 characters' > /dev/null
ui.sh shot "$EVIDENCE/bad-names.png"
test "$(stored)" = 'Verify|Before'

step "Show failure" "Save a valid name while the backend answers 500; Your change could not be saved shows."
fault.sh start PUT /api/settings/personal/name 500
ui.sh type 'desc=First name' ' Changed '
ui.sh type 'desc=Last name' After
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your change could not be saved. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
fault.sh stop

step "Change name" "Save again; Personal & Security and Profile show Changed After."
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Name, Changed After' > /dev/null
test "$(stored)" = 'Changed|After'
ui.sh shot "$EVIDENCE/changed.png"
ui.sh tap 'desc=Navigate up'
ui.sh wait 'text=Changed After' > /dev/null
