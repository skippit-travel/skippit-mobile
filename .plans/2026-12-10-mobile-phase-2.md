# Mobile app, Phase 2: skeleton, login, search and profiles

Status: parts A and B done, reviewed and verified.

Phase 2 of the mobile app plan (`2026-12-10-mobile-app.md`). It is one pull request built in two
parts by two agents, one after the other:

- **Part A:** the Expo project, environments, theme, translations, API client, auth store, the
  email auth screens, a tab layout with placeholders, and the verify skill.
- **Part B:** search with location, dates and filters; yacht and skipper profiles with photo
  galleries and maps. Part B reuses part A's client, theme, translations and verify skill, and
  runs the review loop and marks the pull request ready.

## Terms

- **Development build (dev client):** a debug build of this app with `expo-dev-client`. It loads
  its JavaScript from Metro (the bundler) at run time, so changing JavaScript needs no new build.
- **CNG (Continuous Native Generation):** `android/` and `ios/` are generated from `app.config.ts`
  by `expo prebuild` and never committed.
- **Native mode:** the backend's token flow for the app (Phase 1): every request sends
  `X-Skippit-Client: native`, no `Origin` and no cookies; `/authentication/**` writes also send
  `X-Skippit-Request: 1`. Every response that issues tokens carries the refresh token in its JSON
  body.
- **Single-flight refresh:** at most one refresh request at a time; every caller that needs a fresh
  access token meanwhile waits for that same request.

## Part A

### Project

- Expo SDK 58 (React Native 0.88, React 19.3), TypeScript strict, expo-router with routes in
  `src/app/`, SWR for reads, pnpm, `expo-dev-client`, CNG. React Compiler on.
- App name Skippit, scheme `skippit`, Android package and iOS bundle id `gr.skippit.app`.
- ESLint (Expo's flat config) with the web app's rules: no `any`, no `useEffect` /
  `useLayoutEffect`, no `useMemo` / `useCallback`. Prettier with the web app's settings.
- `AGENTS.md` (and `CLAUDE.md` pointing to it) for agents, modelled on the web repo's.

### Environments

`app.config.ts` picks one of three environments from `SKIPPIT_ENV` and puts it in
`expo-constants` `extra`:

| Environment | API address |
| --- | --- |
| `local` | `SKIPPIT_API_URL`, default `http://localhost:8080` (the backend's local stack) |
| `staging` | the staging API address in `app.config.ts` |
| `production` | the production API address in `app.config.ts` |

### App

- Theme tokens copied from the web app's brand colors (by job: `primary`, `ink`, `tint`, `body`,
  `muted`, `line`, `focus`, `danger` and their shades), radii, spacing; Montserrat for headings and
  Nunito Sans for text, loaded at start from the `@expo-google-fonts` packages.
- Translations: node-polyglot and `useI18n` like the web app, with the English strings the app
  uses copied under the same keys. Text that only the app shows gets keys under `app.`.
- API client: `fetch` wrapper that takes only relative paths, sends the native client header on
  every request, the request marker on `/authentication` writes and the bearer token to `/api`, and
  sends no cookies. SWR uses its fetcher.
- Auth store: refresh token in `expo-secure-store`, access token in memory, single-flight refresh
  before an expired token is used and once after a refused token (401 or 403), session restore at start, logout revokes.
- Screens: log in, register as guest or skipper, check-your-email notice, email confirmation,
  forgot password and choose a new one, change password; tabs Explore, Trips, Messages and
  Profile, with placeholders in the first three until later phases fill them.

### Verify skill

`.agents/skills/verify-skippit-mobile/`, modelled on the web repo's verify skill: the same words,
modes and isolation rules, `bin/verify up|down|list|lint|affected|all|<feature>`, recipes in
`features/*.sh` with `# expects:` lines. Drivers: the Android emulator through `adb` and
`uiautomator`, and `curl` for backend setup and checks. Isolation level: full. `verify up` starts a
named backend local stack from a throwaway worktree of the backend at its default branch, builds
the dev client once, starts the emulator and Metro, and forwards the stack's and Metro's ports into
the emulator with `adb reverse`, the API through a fault proxy that recipes use to fail chosen
requests. `PROJECT.md` in the skill holds the build approach, timings and gotchas.

## Part B

- Search: location, dates and filters for skippers and yachts, matching the web app's search and
  its API (`/api/search/crew`, `/api/search/yachts`).
- Yacht and skipper profiles with photo galleries and maps.
- Recipes for each, the review loop, and the pull request marked ready.

### Search (Explore)

- A Skippers / Yachts switch, then Where (the marinas of `/api/commons/locations`, searchable,
  with Any marina), Check-in and Check-out (one calendar sheet that picks a range), Guests and a
  Filters button with a badge counting the filters in use.
- Filters, as on the web: Sort by (Default, Price cheap first, Price expensive first), Type of
  boat and Languages (skippers only), Price per day (Min and Max in euros, sent in cents).
- Results: cards with the photo (or a placeholder), the name, for skippers the completed trips
  or New member and the member-since month, and the total for the dates. The list loads the next
  page when it nears the end and refreshes on pull. Empty, loading and error states as on the web.
- A card opens the profile with the search's dates and guests, and for skippers the chosen marina
  as departure.

### Profiles

- Skipper (`/profiles/[id]`): photo, name, facts line, About me, a photo gallery, Speaks,
  Licences, Travels to, Qualifications and Download CV.
- Yacht (`/yachts/[id]`): a photo gallery header, name, marina, capacity, equipment grouped by
  category, check-in and check-out times and days, a map of the marina and the specifications.
- Gallery: swipes photo by photo with a counter, Show all N photos, and a full-screen viewer that
  swipes and closes with Close photos or the back button.
- Both end with the price for the dates (days, Skippit fees, VAT, total from the availability
  check), a calendar that disables the days the listing is not free, Not available, and a bottom
  bar with the total and Request to book. A skipper booking needs a departure marina first.
  Request to book opens a placeholder booking step (`/book/[product]/[id]`) for Phase 3.

What part B builds on:

- Reads go through `useSWR(paths.x)` or `useSWR([paths.x, query])` with the shared fetcher; add
  endpoints to `src/actions/paths.ts`. Writes use `api.post/put/del`. With nobody signed in, an
  `/api` request goes out without a token.
- Strings go in `src/i18n/lang/i18n.en.ts` under the web app's keys; app-only text under `app.`.
- The Explore tab (`src/app/(tabs)/index.tsx`) is the placeholder that search replaces.
- Recipes: copy the shape of `features/auth-login.sh`, write selectors from `bin/ui.sh dump`, and
  give buttons and fields an accessibility label. `bin/fault.sh` fails chosen requests. A
  `uiautomator` dump takes 2 s, so wait for several selectors in one `ui.sh wait`.
- Maps need a Google Maps API key for Android (`react-native-maps`), which is a native change:
  the next `verify up` builds a new APK (about 3 minutes).

## Decisions

- **Expo SDK 58 with pnpm's default isolated installs.** SDK 54 and later support isolated
  `node_modules`, so no hoisting setting is needed.
- **`@/` import alias through `paths` alone.** TypeScript 6 deprecates `baseUrl`.
- **Fonts load at start with `useFonts`** from the `@expo-google-fonts` packages, while the splash
  screen stays up. Changing fonts stays a JavaScript change, with no native build.
- **`fetch` instead of axios.** The web app uses axios; `fetch` covers what the app needs with one
  dependency fewer. `ApiError` keeps the status and body, as axios errors do.
- **expo-router's JavaScript tabs with lucide icons**, the icon set the web app uses. Native tabs
  are still experimental in this SDK.
- **`SKIPPIT_ENV` defaults to `local`**, and an unknown value fails the config. The staging API is
  assumed to sit behind the same edge as the staging web app: a person
  should confirm it.
- **After sign-up, a "Check your email" screen.** The app stays signed in (registration returns
  tokens). The web app's next steps (profile photo, the skipper wizard) come in later phases; the
  skipper wizard is Phase 6.
- **Deep links mirror the web paths:** `skippit://auth/verify/<token>` and
  `skippit://auth/forgot/change?token=<token>`. Emails keep linking to the web app, whose pages
  keep working. Opening those `https` links in the app (Android App Links, iOS universal links)
  needs files on the web domain and comes later.
- **No guards on the auth screens.** A signed-in person who opens one sees the form; Profile
  decides what to offer. Nothing needs more yet.
- **The native client header goes on every request.** The backend also returns a refresh token in
  the body from the personal settings name, email and password changes, but only in native mode.
  Sending it only to `/authentication` lost the session after a password change, because the
  backend deletes the user's refresh tokens then.
- **Session changes clear only the signed-in person's entries of SWR's cache**: every `/api/`
  entry except the backend's public reads (`/api/commons`, `/api/search`, `/api/product`,
  `/api/availability`), which screens such as Explore keep using. Signing out drops them without
  fetching again; a new session fetches them again with its token.
- **Token handling:** an access token past its expiry is refreshed before the request; a refused token (401 or 403: the backend answers 403
  for a token it does not accept) leads to one refresh and one retry; a refresh the backend refuses (4xx) ends the session; a network
  error or 5xx keeps it, and a first restore then shows the app signed out until the next start.
- **Sign-up server errors read the backend's `errors[].code`.** The web app reads
  `validationErrors`, which the backend does not send, so it shows nothing for those errors; the
  web app needs the same fix.
- **One generic error message** (`app.request.failed`) for network and unexpected errors.
- **ESLint 9**: ESLint 10 crashes the React plugin that `eslint-config-expo` uses.
- **Icon and splash** from the web app's logo mark, with Android adaptive and monochrome layers.
- **Verify builds a debug dev client and serves JavaScript from Metro.** The APK is cached by a
  fingerprint of the native inputs, so most changes need no build. No cloud builds (EAS) yet.
- **The fault proxy stays in the app's path for the whole run**, so a rule applies to connections
  the app already has open. Token expiry is driven with the device clock (adbd runs as root).

- **No ratings or reviews.** Neither the backend's search and profile responses nor the web app
  have them.
- **Guests are not sent to search.** The backend has no guests filter, as on the web; the count
  goes to the profile and the booking step.
- **Type of boat and Languages are skipper-only**, as on the web; the yacht search ignores them,
  so the sheet hides them for yachts. A languages list that fails to load leaves out its group.
- **Infinite scroll and pull to refresh** in place of the web's Show more button.
- **The map only on the yacht profile.** Skippers have regions, not a point. Android draws Google
  Maps when the build has `GOOGLE_MAPS_ANDROID_API_KEY` (read in `app.config.ts`); without it,
  the marina name shows in place of the map. iOS uses Apple Maps with no key.
- **A hand-built range calendar** in place of a calendar dependency: one month at a time, with
  the web's rules (past days and days the listing is not free are disabled).
- **No yacht extra services or options.** The web app shows them, but the backend no longer sends
  them (their tables were dropped).
- **No owner check on profiles** (the web's Edit profile for the owner): the app has no listing
  editing yet.
- **`swr/infinite` gets the fetcher passed in.** It does not read the app's `SWRConfig` provider
  in the app's bundle, so the first build of the list fetched nothing.
- **Verify fixtures:** `seed.sh` adds the reference data a fresh backend lacks (Greece, Cyclades,
  Lavrio with coordinates, high-season settings); `skipper.sh`, `yacht.sh` and `booking.sh` come
  from the web's verify skill, with yacht date windows near today and photos of distinct colors.
  The media store's port is forwarded into the emulator so photos load.
- **CI** runs install, lint and typecheck on pull requests, like the web's `ci.yml` without its
  tests and build.

## Verification

- `pnpm lint` and `pnpm typecheck`: clean, locally and in CI. `expo-doctor`: 20 of 20 checks
  passed (part A).
- `verify all`, 24 features, on the Android emulator against the backend's local stack: all
  pass on the final code (25 min 13 s; 24 to 89 s each): `app-tabs`, the 15 `auth-*` features,
  `profiles-yacht`, `profiles-skipper`, `profiles-gallery`, `search-dates`, `search-marina`,
  `search-filters`, `search-filters-options`, `search-yacht-results`, `search-skipper-results`.
  `verify uncovered`: none.
- Steps that failed before their fix: `auth-change-password` at "Stay signed in" (native
  header), `auth-logout-during-save` ("Profile signed in again after the late answer").
- Review loop: 3 rounds by a Claude reviewer against `origin/main`; fixes cover the token
  statuses, failed loads with Try again, the keyboard over forms, late token answers and
  `verify affected`. Declined or left out: the check-out and range rules of the calendar (same
  as the web app; a product decision), a request timeout (none on the web either), messages
  for passwords over 256 characters.
- Not driven: the Google map with a real key, iOS (no macOS on the box), and an unreadable
  secure store (only a restore from backup makes the Android keystore drop the app's key).

## Needs from a person

- A Google Maps Android API key (`GOOGLE_MAPS_ANDROID_API_KEY`), then a new build, for the yacht
  map on Android.

- An Expo account and project, for cloud builds and, from Phase 4, push notifications.
- An Apple Developer account and an iPhone (TestFlight) to check iOS.
- The staging API address in `app.config.ts`, to confirm it.
- For Android App Links and iOS universal links later: the signing certificate fingerprints and
  the association files on the web domain.
