# Mobile app, Phase 7: release

Status: merged.

The last phase of the mobile app plan (`2026-12-10-mobile-app.md`): everything the app needs to be
built for the stores, except what only a person with the store accounts can do.

## Terms

- **EAS:** Expo's build service. It builds, signs and uploads the app. `eas.json` holds its build
  profiles.
- **Universal link (iOS), app link (Android):** an `https://` link to the Skippit site that opens
  the app in place of the browser. The site proves that it owns the app through two files under
  `/.well-known/`, which the web app already serves (skippit-web#109).
- **Privacy manifest:** a file in the iOS app that lists the data it collects and the system
  functions it uses that Apple wants explained.

## Plan

### 1. Faster verification

`verify` drives several recipes at once, each on an emulator, backend stack, Metro and fault proxy
of its own, and all from one checkout. `verify up` still starts one environment; a drive with more
recipes starts up to two more, as far as the machine's free memory allows. The emulators get 4
cores and 4 GB.

### 2. Builds

`eas.json` with three build profiles:

| Profile | Backend | For |
| --- | --- | --- |
| `development` | local | a development build on a developer's device |
| `preview` | staging | testers, installed from a link |
| `production` | production | TestFlight, Google Play and the stores |

EAS keeps the signing keys and counts the build numbers. Keys and ids are EAS environment
variables, never in the repository. The version becomes 1.0.0.

### 3. Links that open the app

The staging and production builds claim the paths that the site's `.well-known` files list, on
their own site's host, and no other:

`/auth/verify/*`, `/auth/forgot/change`, `/trips`, `/trips/*`, `/messages`, `/messages/*`,
`/business/bookings/*`, `/business/messages`, `/business/messages/*`, `/profiles/*`, `/yachts/*`,
and the same under `/el`, the site in Greek

`src/app/+native-intent.tsx` turns a link into the app's route, keeps its query (tokens, dates),
and ignores a link to any other host. A path the app has no screen for opens Explore.

### 4. Store rules in the config

Export compliance, the privacy manifest, permission texts that say what the app does today, only
the Android permissions it needs, no advertising ID, and backups that leave out the stored session.

### 5. Release build check

A release variant built on this machine, run on the emulator without Metro against a local stack.

### 6. Store material

`docs/release/`: the listing texts, the privacy and age rating answers, the review notes, and one
guide that takes a person from no account to the two stores. Screenshots are made on the emulator
and are not committed.

## Out of scope

- Anything that logs in to or uploads to Expo, Apple, Google or Meta.
- The features the web app gained meanwhile: instant booking (but for the texts that told a guest
  they would not be charged yet), rejection reasons, guest
  cancellation and refunds, reviews, yacht and skipper trips, unread badges.
- iOS builds and iOS screenshots, which need a Mac or EAS.

## Verification

The recipes `verify affected` picks, a new recipe for the links, a staging or production build
whose links Android itself opens, and the release build's main flows.

## Verification results

- **Release build.** It crashed as it started: the Android build's strict shrinking mode removes a
  constructor that WorkManager calls by name. `app.config.ts` turns that mode off. The release
  build then passed search, log-in, profiles, trips, chat, a card payment, a photo upload and the
  owner's dashboard, without Metro.
- **Links.** On a staging build, Android opened the app for the claimed paths and the browser for
  the others, with the app closed and open.
- **Not driven:** iOS, the stores, the real social logins and the real push services, which need
  accounts.
