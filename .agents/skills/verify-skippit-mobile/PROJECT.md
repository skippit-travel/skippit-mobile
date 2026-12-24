# skippit-mobile: project facts for verify-skippit-mobile

Read this once before the first command. Paths are relative to
`.agents/skills/verify-skippit-mobile/` unless they start with `src/`.

## Drivers

- The app: an Android 33 emulator from the skill's own AVD under `.cache/avd/`, driven with Maestro through the shipped
  `bin/maestro.sh` (`maestro-version`), which recipes call as `maestro.sh flow <name> <<EOF` with a step's taps and
  checks in one flow. `bin/ui.sh` runs a single command as a flow and reads values from Maestro's screen
  tree (`has`, `text`, `enabled`, `selected`, `checked`, `bounds`, `dump`); `bin/app.sh` starts and resets the app; plain `adb`
  does the rest (clock, permissions, logcat, broadcasts). Maestro needs Java 17+, `socat` and unprivileged user
  namespaces; `doctor.sh` checks the three.
- The backend: `curl` through `bin/api.sh`, `bin/account.sh`, `bin/mail.sh` and `bin/db.sh`.
- No iOS: the box has no macOS. iOS stays a manual check on a real device.

## Isolation

Isolation level: full. The run owns everything it uses and removes it on `verify down`. It has the main
environment, `<run>` (`VERIFY_RUN_ID`), and up to two lanes (the `lanes` file), `<run>-l1` and `<run>-l2`. Each has
an emulator on the first free port from 5554, recorded in `.cache/runs/<run id>/device-port`, so another session's
emulator is left alone. Lanes run the production bundle.
They share the checkout, the APK and the backend worktree; the rest each has of its own:

- The backend: a detached git worktree of the skippit-backend clone at `origin/main` (or
  `origin/$VERIFY_BACKEND_REF` when the first `verify up` has it set) in
  `.cache/backend/<run>`, never the clone's own checkout, and a local stack per environment,
  started from that worktree with `local-stack/stack up --app --stubs --name <run id>` (Docker
  project `skippit-<run id>`). The developer's default stack is never touched.
- The ADB server: `adb -P <spare port> server nodaemon`, one per environment, marked with the run id, its port in
  `.cache/runs/<run id>/adb-port`. The default server on 5037 is never used, so a phone someone connects is never
  touched. `env.sh` exports `ANDROID_ADB_SERVER_PORT`, `ANDROID_SERIAL` (`emulator-<port>`) and `MAESTRO_APP_ID`
  (`gr.skippit.app`), which `adb` and `maestro.sh` read.
- The emulator: started by `verify up` against the run's ADB server with the android-emulator skill's flags
  from `.cache/avd/`, which `launch.sh` creates once from the SDK's `google_apis` Android 33 image (it must allow
  `adb root`), with `-read-only` so environments share it, plus a port, 4 cores
  and 4 GB. `verify down` stops it with `adb emu kill`, then the ADB server.
- Metro: `expo start` on a spare port, marked with `VERIFY_SKIPPIT_MOBILE_RUN=<run id>` in its
  environment, so cleanup finds it and nothing else.
- The fault proxy: `bin/fault-proxy.py` on a spare port, marked the same way.
- adb reverse rules for the API and Metro ports live in the run's emulator only.
- `.cache/run-id` names the run. Helpers run by hand use the main environment;
  `VERIFY_RUN_ID=<run>-l1` picks a lane: sourcing `bin/env.sh` with it exports that lane's ADB port and serial for a plain `adb`.

## Environment

The other repo the app needs is `skippit-travel/skippit-backend`. `launch.sh` takes the clone of it that sits next to
this repo's main clone, whose `origin` ends in that path (a worktree never counts), and stops when there is none or
more than one: `SKIPPIT_BACKEND` names the clone to use then. The run records it in `.cache/runs/<run id>/`.

The two app modes: `VERIFY_APP=dev` (the default) runs Metro as developers do (`expo start`, development
bundle); `VERIFY_APP=build` at the first `up`, and in lanes, serves the production bundle (`--no-dev --minify`) to
the same dev client APK, as a release bundles it. A native release build (R8) is not part of verification: see
`AGENTS.md`'s gotchas.

`verify up` runs `bin/launch.sh`:

1. `bin/build.sh`: a debug dev client APK (expo-dev-client), built once per fingerprint of
   `package.json`, `pnpm-lock.yaml`, `app.config.ts`, `plugins/`, `assets/` and
   `google-services.stub.json`, and cached as `.cache/apk/app-<fingerprint>.apk`. A JavaScript
   change needs no build: Metro serves it. The build sets `GOOGLE_SERVICES_JSON` to
   `google-services.stub.json`, a placeholder Firebase config (no real project), so the APK has
   Firebase's push receiver for `bin/push.sh deliver`.
   The build is `expo prebuild --clean --platform android`, then Gradle `assembleDebug` with
   `--no-daemon`, Kotlin in-process, x86_64 only, `-Xmx2g`, and `taskset -c 0-5`.
2. The backend worktree and stack, then `stack env` saved to `.cache/runs/<run id>/stack.env`.
3. The run's ADB server and the emulator, with autofill off.
4. Metro with `SKIPPIT_ENV=local`, `SKIPPIT_API_URL` set to the stack's API,
   `SKIPPIT_STUB_PUSH_TOKEN` set to `$PUSH_TOKEN` and `SKIPPIT_STUB_SOCIAL_PATH` set to
   `/__proxy/social`, 4 workers: the app registers that token for push in place of an Expo token,
   which needs a real EAS project and Firebase, and asks the fault proxy in place of the Google,
   Facebook and Apple SDKs, which need real client IDs.
5. The fault proxy in front of the backend, `adb root`, then `adb reverse` of the API port to
   the proxy, of the Metro port, of the media store port (photo URLs point at
   `localhost:<STORAGE_PORT>`) and of the Braintree stub's client API port, the WebView's
   command-line flags (see Stubs), and the APK installed.
6. `bin/seed.sh`: the reference data search and booking need on top of the backend's own seed
   (Greece with its regions, destinations and marinas, such as Attica > Lavrio > Olympic
   Marina): the fixture admin and high-season settings. A Nausys import (`bin/yacht.sh` starts
   one through the admin connection API) resolves the stub's Alimos Marina to the seeded one by
   name, so its Greek yachts depart from there without any mapping.
7. `bin/app.sh launch`: the app opened on Metro through the dev client's deep link, until the
   tab bar shows.

Measured on this box:

| Step | Time |
| --- | --- |
| APK build after `prebuild --clean`, Gradle cache warm | 170 s |
| APK build, incremental | 103 s |
| `expo prebuild --clean` | 3 s |
| First `verify up` (backend images built, APK built) | about 6 min |
| `verify up` with the APK built, or one more environment | 90 s |
| `verify up` reusing the run (main environment and 2 lanes) | about 40 s |
| `verify up` reusing the run when every changed file is under `reloads` (no Metro restart) | 15 to 25 s |
| Metro's first bundle (3716 modules) | 3 s |

The APK is 98 MB. The app reaches the backend at `http://localhost:<API_PORT>` inside the
emulator, the same address as on the host, through adb reverse.

A second `verify up` reuses the run and recreates nothing that did not change: the backend stack (`stack up` keeps
its containers), the emulator, the fault proxy and the APK (named by the hash of the files the native build reads;
a native change builds and installs a new one). It stops Metro and starts it again, because Metro reads
`app.config.ts`'s output once, and `bin/app.sh launch` reopens the app on it. When every file changed since the last
`up` is a recipe or under a folder of `reloads`, `bin/verify` sets `VERIFY_KEEP_APP=1` and Metro keeps running:
it reloads those files itself, and the reopened app bundles them. `reloads` lists `src/`, the app's source, which Metro
serves with fast refresh. `app.config.ts`, `plugins/`, `assets/`, `package.json` and the lockfile are not in it: each
restarts Metro, and a native input builds a new APK.

## Sign-in and data

- `bin/account.sh create <email> [user|business|admin] [first] [last]` registers an account in
  native mode (admin: a user that also gets `role.admin` in the database), confirms it with the token from its email and prints its id. The password is
  `$PASSWORD` (`Verify-Pass-1234`). Registering and confirming each store a refresh token, so
  compare refresh token counts with a count taken after `account.sh create`.
- `bin/account.sh register` registers without confirming (status `PENDING`).
- The app has no test sign-in shortcut: recipes log in through the log-in form, which takes
  about 15 s.
- Account rows stay for the run, and a deleted account keeps its email. Names start with `verify-<feature>-`, and features that need a
  fresh account add `${EPOCHSECONDS: -5}` to the email.
- Tables: `skp_user` (`status`, `confirmed_email`, `confirmation_token`,
  `forgot_password_token`, `forgot_password_token_expires_at`, `password_last_changed`),
  `skp_refresh_token` (`token`, `user_fk`, `expiration`), `skp_user_role_assoc` (`user_fk`,
  `role_fk`; 1 is `role.admin`, 2 is `role.business`, 3 is `role.user`).
- `bin/place.sh ref <name>`: the ref (`place:<id>` or `country:<id>`) of an open place by its
  English name. Recipes pass refs to the app's links (`departure=`, URL-encoded) and compare
  them with the `place=` of the search requests.
- `bin/skipper.sh create <prefix> [--from --to --amount --area <place>]`: an ACTIVE skipper listing of
  `<prefix>-owner@example.com` through the REST API, with a user photo, one gallery photo, the
  ICC qualification, English and Greek, both licences, bookable dates, departing from `--area`
  (default Olympic Marina, so its only departure point; `--area Attica` gives Alimos and Olympic
  Marina) and cruising around the Cyclades.
  `skipper.sh delete` marks it DELETED. `skipper.sh draft <prefix>` leaves a DRAFT listing with every
  setup field filled, ready to submit. A listing's state is `skp_product.status`; a deleted listing
  leaves its owner's approved company behind. `bin/booking.sh create <prefix>` adds a booking request.
- `bin/yacht.sh create <prefix> [--from --to] [--images N] [--departure <marina>] [--bare]`: a yacht
  copied by SQL from the Nausys stub's yacht (the backend has no yacht listing API), 200 EUR a
  day, departing from `--departure` (default Olympic Marina; search hides a yacht without one). Photos are squares of distinct colors. `yacht.sh delete` removes its rows.
- Booking and trip fixtures use skipper windows 120 to 160 days ahead, outside the search
  window, and yachts in July 2027, in the high season `seed.sh` sets.
- Search fixtures use bookable windows 39 to 55 days ahead, so the calendar pages at most two
  months, and recipes delete their listings in `cleanup()`: a leftover listing in the window
  changes another recipe's result count.
- Fixtures through `db.sh`: deleting an account's `skp_refresh_token` rows revokes its
  sessions (auth-session-restore); a booking set to `APPROVED`/`PAYMENT_CONFIRMED` in the past
  counts as a completed trip;
  deleting one `skp_availability_date` row makes that day unavailable; `skp_yacht.main_image`
  sets a yacht's search photo (search returns only `{uploadType}` without it); an account with
  `email` null and `password` `SOCIAL_PASSWORD_SSO` is one made with Google.

## Timers

- Access token, 600 s: drive an expired one with `bin/clock.sh ahead 660` (the device clock;
  adbd runs as root) and `clock.sh reset` in `cleanup()`.
- Refresh token, 7 days: drive a refused one by deleting its row with `db.sh`, or with a
  fault proxy rule; never by waiting.
- Password reset token, 1 hour: the backend answers 404 for an expired token and for a used
  one alike, and the recipe drives the used one. Backdate
  `forgot_password_token_expires_at` with `db.sh` if a feature ever needs the expiry itself.

## Stubs

- Mailpit receives every email (`$MAIL`). `bin/mail.sh link|token|text|count`.
- Email links point at the web app (`http://localhost:3000/auth/verify/<token>` and
  `/auth/forgot/change?token=<token>`), and the app opens them itself: recipes take the link from
  the email and hand it to the app with `bin/app.sh link`. Android does not choose the app for
  such a link by itself here, as a local build claims none.
- The fault proxy (`bin/fault.sh start <METHOD> <path prefix> <status>...`) answers chosen
  requests with an error, once each, in order, and logs every request the app sends. A status
  `+<seconds>` holds the request that long and then forwards it, for a late answer. It is
  always in the app's path, so rules apply to the app's open connections too.
- The fault proxy also tunnels the chat's WebSocket (`GET /chat/native`) and logs
  `websocket opened` and `websocket closed`. `fault.sh cut` closes every open tunnel, as a lost
  network does; `fault.sh mute` keeps the open tunnels open but drops what the app sends on them,
  as a dead connection the app has not noticed does, and `fault.sh deafen` drops what the
  backend sends on them; a rule status `stomp-error` answers the next chat handshake itself and refuses
  its STOMP CONNECT with an ERROR frame, as the backend does for a refused bearer token.
- The Expo push stub of the backend's local stack (`EXPO_STUB_PORT`) receives every push the
  backend sends: `bin/push.sh sent [token]` lists them, `push.sh reset` empties the list, and
  `push.sh devices <email>` lists the tokens the backend holds. `push.sh deliver [token] [type]` hands
  the newest one (of that push type) to the app as the FCM notification message Expo's push service sends (a root
  broadcast to the app's Firebase receiver), so Firebase shows it in the background and
  expo-notifications handles it in the foreground; `--data-only` sends it without the
  notification part, which expo-notifications shows itself and whose tap it keeps for a cold
  start. No real Expo or Firebase service is reached.
- Google, Facebook and Apple: the app's sign-in asks the fault proxy
  (`GET /__proxy/social/<provider>`) in place of the SDK, and `bin/social.sh` sets the answer: an ID
  token minted by the provider's stub in the backend's local stack with any claims, a raw
  credential, a cancellation or an SDK failure. Give `sub` and `email` claims of the feature's own,
  so the login gets an account of its own. Facebook's access tokens all sign in the one stub
  profile Fiona Facebook; `stub-facebook-no-email` gives it without an email, and
  `stub-facebook-no-profile` is refused. The SDKs themselves are not driven.
- The Braintree stub of the backend's local stack takes the backend's server calls (sale,
  settle, void) and the payment screen's Drop-in. The Drop-in script and its assets come from
  Braintree's CDN, so the run needs the internet. The Drop-in accepts only Braintree domains,
  so the stub's client token names `https://stub.braintreegateway.com:<BRAINTREE_STUB_CLIENT_API_PORT>`;
  the WebView's flags in `/data/local/tmp/webview-command-line` map that host to the emulator's
  `127.0.0.1` (adb reverse forwards the port), accept the stub's self-signed certificate and
  keep PayPal's analytics unreached. `bin/card.sh 4111111111111111` fills an authorized card,
  `4000111111111115` a declined one. `curl localhost:$BRAINTREE_STUB_PORT/cards`, `/sales`,
  `/settles` and `/voids` list what the stub received; every sale's transaction id is
  `stubtx01`.

## Helpers

- `bin/app.sh launch|restart|reset|reset-unasked|stop|connect|open <path>|link <url>`: `reset` clears the
  app's data (signed out, nothing stored), grants the notification permission and launches it;
  `reset-unasked` leaves the permission unanswered, so the app asks after a sign-in; `restart`
  keeps the data, like a person reopening the app; `connect` opens the run's Metro without
  stopping the app, as picking the server on the dev launcher does; `open` opens the app's own
  `skippit://` link, and `link` a web link.
- `bin/conversation.sh create|messages|delete`: a conversation without a booking between two
  accounts, and messages in it, by SQL. A booking's own conversation comes from `booking.sh`.
- `bin/chat.mjs <email> <conversation id> <text>`: sends a chat message as that account over
  STOMP, the way the app does, and prints the saved message.
- `bin/push.sh`, `bin/social.sh`: see Stubs.
- `bin/photo.sh add|remove`: one photo in the emulator's photo library, which Android's photo
  picker shows as `desc~=^Photo taken on`. The crop screen's button is `desc=Crop`; the camera's
  are `desc=Shutter` and `desc=Done`.
- `bin/maestro.sh flow <name> <<EOF`: a step's commands in one flow (unquoted heredoc, so `$var` expands in bash; a literal
  `$` or backslash in the YAML is escaped). The first flow starts Maestro for this emulator. Later flows and hierarchy reads reuse it until the
  emulator disconnects or a caller stops during a flow. Wait for a control unique to the destination screen after navigation. Commands in use: `tapOn`, `inputText`,
  `eraseText`, `extendedWaitUntil` with `visible:` or `notVisible:` and `timeout:` (in milliseconds; a flow that waits over 30 s
  needs `# slow: <reason>` on that line), `scrollUntilVisible`, `swipe`, `back`, `takeScreenshot: <name>` (written
  to `$VERIFY_DIR/<name>.png`; the recipe then `mv`s it to `$EVIDENCE`) and `runFlow: when:`.
  Selectors: `text: '<regex>'` matches a node's text, hint AND content-desc, as a case-insensitive regex over the whole
  value, so escape `.()?+[]` in literals; `id:` matches a resource-id; `index: n` (from 0) takes the n-th match in tree
  order; `enabled:`, `selected:` and `checked:` filter by state.
- `bin/ui.sh wait|gone|has|tap|type|keys|text|checked|selected|enabled|bounds|scroll|swipe|fling|shot|dump|hide-keyboard`:
  one command per call (see the header of `bin/ui.py`), for what a flow cannot give bash: `has` (exit status),
  `text` and `bounds` (values), `enabled`, `selected` and `checked` (printed state). Selectors there are `text=`, `text~=`,
  `desc=`, `desc~=` and `id=`, optionally ending in `@<n>`, and keep the difference between a node's text and its
  content-desc. `dump <file>` saves Maestro's hierarchy as JSON (`attributes.text`, `accessibilityText`, `bounds`,
  `resource-id`, `selected`, `enabled`, `checked`). Run it with `LC_ALL=C.UTF-8` when a recipe sets `LC_ALL=C`, or every
  non-ASCII character reads as `?`.
- `bin/card.sh <number>`: fills the Drop-in's card form in one flow, a key at a time, in about 35 s. The CVV field sits under the
  Pay now bar until the form is swiped up, and a tap there lands in the expiry field, so the flow swipes first.
- `bin/dates.sh <check-in> <check-out>`: in the open "Choose your dates" sheet, reads the month it shows, pages to
  each day's month and taps the day in one flow. A day's label is `Monday, June 7, 2027`, followed by `, <price>` once a
  rate is set; a disabled day is found with `enabled: false`.
- Buttons, fields, checkboxes and result cards carry their label as content-desc
  (`Log in`; a card's is the listing name). Texts,
  headings, error messages and standalone text links are text nodes. Tabs are
  `Explore`, `Trips`, `Messages`, `Profile`.
- `bin/api.sh [--as <email>] <METHOD> <path> [body]`: the backend the way the app calls it
  (native mode). `API_STATUS_OK="200 403"` accepts error statuses.
- `bin/db.sh "<sql>"`, `bin/mail.sh`, `bin/account.sh`, `bin/fault.sh`, `bin/clock.sh`.
- `bin/observe.sh` and `bin/server-errors.sh` run on a failure: screenshot, screen tree (`failure.txt.json`), last API
  response, the app's JavaScript log, backend errors and Metro's log.

## Quick look

From the repository root after `verify up`, open Profile with the current session and capture
the legal links. This took 1 s on the warm emulator. To check another screen, replace
`profile` in `app.sh open` with its path (for example `trips`) and match a label unique to that screen.

```bash
.agents/skills/verify-skippit-mobile/bin/verify look <<'EOF'
app.sh open profile
maestro.sh flow profile <<'FLOW'
- extendedWaitUntil:
    visible: 'Privacy policy'
    timeout: 20000
- takeScreenshot: profile
FLOW
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"
EOF
```

## Focused checks

- `pnpm lint` and `pnpm typecheck` from the repository root.
- `pnpm dlx expo-doctor@latest` after dependency or config changes.

## Gotchas

- Memory: the box kills a command over its memory limit. Metro with one worker per CPU and
  Gradle with one native compiler per CPU each crossed it, hence 4 Metro workers, `taskset`
  and `--no-daemon` for Gradle. One environment takes about 7 GB, 4 to 5 of them the emulator.
- The dev client's launch link must carry `__expo_disable_onboarding=1`,
  `__expo_disable_fab=1` and `__expo_disable_auto_launch=1`; without the last, the dev menu
  opens over the app after `pm clear`.
- `adb root` restarts adbd, which drops every adb reverse rule: `launch.sh` runs it before
  the reverses.
- Maestro sees only what is on screen: text below the fold or under the soft keyboard is not found. The
  register form is taller than the screen once its errors show, and auth screens and sheets shrink above the
  keyboard: hide the keyboard and `scrollUntilVisible` to a message or button before waiting for it, tapping it or taking a
  screenshot that must show it.
- `hideKeyboard` presses Back when no keyboard shows, which leaves the screen. Guard it with
  `runFlow: when: visible: id: '.*keyboard_holder'` (the keyboard's own window is in the tree).
- A field's validation error that fires on blur shows only once the keyboard is hidden; a sheet's Done can hit the
  keyboard's own Done key while it shows.
- `text:` matches text and content-desc, so a title and a button with the same label ("Request to book", "Log in") both
  match, in tree order, title first: take the button with `index: 1`. A native dialog hides the screen behind it from the
  tree, so its buttons need no index.
- `eraseText` deletes backwards from the cursor: a tap in the middle of a long value leaves its tail. Tap with
  `point: '98%,50%'` first.
- SWR keeps an email confirmation's result for the life of the app process:
  reopening the same link in the same process shows the earlier result. Restart the app to
  open a used link fresh.
- The emulator once shut down on its own during a drive, with no memory kill recorded;
  `verify up` starts a new one.
- A deep link to the route that is already open (`app.sh open "yachts/<id>?from=..."` on a
  yacht profile) updates that screen's params and keeps its scroll position: wait for texts
  that are on screen there, not the name at the top.
- A new user photo deletes the account's previous one, so `yacht.sh` uploads each photo from
  its own owner account (`<prefix>-owner-N@example.com`).
- `bin/server-errors.sh` reports the last 200 lines of Metro's log whenever it changed during
  the drive, so an app crash from an earlier drive can show again in a later failure. Check
  the Metro log's order before chasing it.
- `bin/db.sh` reads its standard input: in `curl ... | jq --arg x "$(db.sh ...)"` it swallows
  the piped JSON. Read the value into a variable first.
- The Drop-in's WebView is not reachable through Playwright's `connectOverCDP`. To see a
  Drop-in error, post it from the page and read `adb logcat`.
- The chat is an inverted list: the screen tree lists its messages newest first. Compare
  `bounds` (`ui.sh bounds <selector>`) to check what shows above what.
- A deep link to a conversation that is already open lower in the stack goes back to that
  screen, with its chat state, instead of opening a fresh one: `app.sh restart` first when a
  step needs a fresh open.
- Android groups an app's notifications once two are showing, and a tap on a grouped row
  expands the group instead of opening the app: tap or clear each notification before the next.
- A notification shown in the foreground drops down as a heads-up over the app's header for a
  few seconds and takes taps there: `extendedWaitUntil` with `notVisible:` on its text waits until it is put away.
- A dev build's cold start from a notification tap shows the dev client's launcher or its dev
  menu before the app; `push-message` steps past both. A release build opens the app at once.
- Lists that load more pages ask for the next page as soon as the end is within half a screen:
  ten conversations end that close on this screen, so page two loads with page one.
- Typing a text with two r's close together ("Reef diver") into a sheet's field reloads the app: a dev
  build reads them as its reload shortcut. Use texts with one r at most in sheets.
- A native confirmation's buttons are uppercase texts (`CANCEL`, `DELETE LISTING`).
- The setup's and editors' screens are taller than the device: `scrollUntilVisible` to a field or button
  before tapping it.
- `! command` never fails a recipe under `set -e`: assert absence with `notVisible:` or
  `test "$(grep -c ...)" = 0`.
- The yacht map: Android draws Google Maps only when the app was built with
  `GOOGLE_MAPS_ANDROID_API_KEY`; the run has none, so the location shows the marina name in its
  place. Setting the key changes `app.config.ts`'s output, which needs a new APK build.
- The search results load more pages through `swr/infinite`, which does not read the
  `SWRConfig` provider in the app's bundle: `useSearchResults` passes the fetcher itself.
- The backend sends chat heartbeats, so after `fault.sh deafen` the app drops the connection within 20 s:
  type first, then deafen and tap Send.
- A swipe that must turn a page covers more than half the screen (`adb shell input swipe`): Maestro's
  starts at the element's centre and can snap back.
- A booking can cross a month end, so a date check accepts both "DD - DD Mon, YYYY" and
  "DD Mon - DD Mon, YYYY".
- A result card below the fold can still be in the screen tree: check the order by the cards' tops, not
  with `notVisible`.
- The backend hides the fake Nausys yachts from dated searches once its occupancy reading is over 2 h 5 min
  old, so `launch.sh` has it read every minute.
