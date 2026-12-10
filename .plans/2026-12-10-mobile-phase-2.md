# Mobile app, Phase 2: skeleton, login, search and profiles

Status: part A in progress.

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
- **Native mode:** the backend's token flow for the app (Phase 1): every `/authentication/**` call
  sends `X-Skippit-Client: native` and `X-Skippit-Request: 1`, no `Origin` and no cookies, and the
  refresh token travels in the JSON body.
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
| `staging` | `https://stg.skippit.gr` |
| `production` | `https://api.skippit.gr` |

### App

- Theme tokens copied from the web app's brand colors (by job: `primary`, `ink`, `tint`, `body`,
  `muted`, `line`, `focus`, `danger` and their shades), radii, spacing; Montserrat for headings and
  Nunito Sans for text, embedded at build time.
- Translations: node-polyglot and `useI18n` like the web app, with the English strings the app
  uses copied under the same keys. Text that only the app shows gets keys under `app.`.
- API client: `fetch` wrapper that takes only relative paths, adds the native headers to
  `/authentication` writes and the bearer token to `/api`, and sends no cookies. SWR uses its
  fetcher.
- Auth store: refresh token in `expo-secure-store`, access token in memory, single-flight refresh
  before an expired token is used and once after a 401, session restore at start, logout revokes.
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
the emulator with `adb reverse`.

## Part B

- Search: location, dates and filters for skippers and yachts, matching the web app's search and
  its API (`/api/search/crew`, `/api/search/yachts`).
- Yacht and skipper profiles with photo galleries and maps.
- Recipes for each, the review loop, and the pull request marked ready.

## Decisions

## Verification

## Needs from a person
