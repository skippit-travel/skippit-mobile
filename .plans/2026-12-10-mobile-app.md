# Skippit mobile app

## Goal

Native iOS and Android apps for Skippit, built with React Native and Expo, so guests and business
owners can search, book, pay, chat and manage their listings from their phones. AI agents write
and verify the code. A person only provides accounts and keys, reviews pull requests and submits
to the stores.

## Decisions

- **Separate repository.** `skippit-mobile` sits next to `skippit-web` and `skippit-backend`. The
  web app stays untouched. Types, API paths and English strings are copied from `skippit-web` and
  kept in sync by hand until that becomes a burden.
- **Stack.** Expo (current SDK) with a development build (`expo-dev-client`) because payments, social
  login and push need native modules. TypeScript, expo-router, SWR for reads, pnpm. The same rules as
  the web app: no `any`, no `useMemo`/`useCallback` (React Compiler), no `useEffect` in app code, all
  text through translations, colors and fonts from the brand guide as theme tokens.
- **Keep Skippit's own authentication.** The backend issues its own access tokens and stores refresh
  tokens. The app needs only a small change to that flow (Phase 1). Moving to a hosted provider is
  a separate decision and is not part of this plan.
- **Version 1 covers guests and business owners** (Phases 1 to 7). Admin stays web-only.

## Verification

Every phase is one pull request and is checked end to end before it is called done:

- Android: the app runs in an Android emulator against the backend's local stack (Spring,
  PostgreSQL, MinIO, Mailpit and fakes of outside services). An agent drives each feature and
  attaches screenshots.
- Phase 2 adds a verify skill to this repository, modelled on `skippit-web`'s, so later phases
  reuse the same commands.
- iOS: checked on a real phone through TestFlight once an Apple Developer account exists. Getting
  the account early (by Phase 2) lets every later phase be checked on iOS too.

## Status

| Phase | Status | Pull requests |
| --- | --- | --- |
| Plan | merged | [skippit-mobile#1](https://github.com/skippit-travel/skippit-mobile/pull/1) |
| 1. Backend support | merged | [skippit-backend#64](https://github.com/skippit-travel/skippit-backend/pull/64) |
| 2. Skeleton, login, search, profiles | merged | [skippit-mobile#2](https://github.com/skippit-travel/skippit-mobile/pull/2) |
| 3. Booking, payment, trips | merged | [skippit-mobile#3](https://github.com/skippit-travel/skippit-mobile/pull/3), [skippit-backend#67](https://github.com/skippit-travel/skippit-backend/pull/67) |
| 4. Messages and push | merged | [skippit-mobile#4](https://github.com/skippit-travel/skippit-mobile/pull/4), [skippit-backend#68](https://github.com/skippit-travel/skippit-backend/pull/68) |
| 5. Settings and social login | merged | [skippit-mobile#5](https://github.com/skippit-travel/skippit-mobile/pull/5), [skippit-backend#69](https://github.com/skippit-travel/skippit-backend/pull/69) |
| 6. Business side | merged | [skippit-mobile#8](https://github.com/skippit-travel/skippit-mobile/pull/8), [skippit-backend#76](https://github.com/skippit-travel/skippit-backend/pull/76) |
| 7. Release | merged | [skippit-mobile#11](https://github.com/skippit-travel/skippit-mobile/pull/11), [skippit-web#109](https://github.com/skippit-travel/skippit-web/pull/109), [skippit-web#127](https://github.com/skippit-travel/skippit-web/pull/127) |

Phase 1 details: the backend's `.plans/2026-12-10-mobile-backend-support.md`. Native clients send
`X-Skippit-Client: native` and no `Origin`; chat for native clients is the raw STOMP endpoint
`/chat/native`.

## Phases

### Phase 1: Backend support for mobile (`skippit-backend`)

- **Token flow for native clients.** Today the refresh token travels only in an HttpOnly cookie, and
  every `/authentication/**` write needs an allowed `Origin`. Native apps send no `Origin`, and
  cookies are a poor fit. Add a mobile client mode: login and refresh return the refresh token in
  the response body, and refresh accepts it in the request body. The `Origin` check protects
  cookie-based requests from cross-site forgery, so requests that carry the token in the body and
  use no cookie skip it. Web behavior does not change.
- **Push devices.** `POST` and `DELETE` endpoints to register and remove a device's Expo push token
  for the logged-in user. Send pushes through the Expo push service (one API for Apple and Google)
  on new chat messages and booking status changes. Add a fake of the Expo push service to the local
  stack so verification can see what was sent.
- **Native social login.** Google login today uses a server-side redirect (`/authentication/google/url`).
  Add a login that accepts a Google ID token from the native SDK, with the iOS and Android client IDs as
  allowed audiences. Check that Facebook login accepts tokens from the native Facebook SDK. Add
  Sign in with Apple, which Apple requires when an app offers other social logins.
- **Chat.** Chat uses STOMP over SockJS. Confirm the raw WebSocket transport that SockJS exposes
  works for native clients with the bearer token in the CONNECT frame.

Needs from a person: nothing.

### Phase 2: App skeleton, login, search and profiles

- Expo project, environments (local stack, staging, production) through app config, theme tokens,
  fonts, translations copied from the web app.
- Auth store: tokens in `expo-secure-store`, single-flight token refresh like the web app.
- Email login, registration (guest and skipper), email verification, forgot and change password.
- Search with location, dates and filters; yacht and skipper profiles with photo galleries and maps.
- Verify skill for this repository.

Needs from a person: an Expo account (for cloud builds) and, ideally, an Apple Developer account.

### Phase 3: Booking, payment and trips

- Booking flow for yachts and skippers, matching the web app's rules, including that the card is
  charged only after the host approves.
- Braintree payment through its native SDK. If no maintained React Native binding fits, use
  Braintree's web drop-in inside a WebView instead.
- Trips list and detail. Guest cancellation and bank transfer are dropped: neither the web app nor
  the backend has them (the web's "bank" page is the card payment page).

Needs from a person: Braintree sandbox keys for the app, unless the local stack's fake covers it.

### Phase 4: Messages and push notifications

- Conversations list and chat screen over STOMP, for guests.
- Register for push on login, remove on logout. Tapping a notification opens the conversation or
  booking.

Needs from a person: a Firebase project (Android push) and an Apple push key.

### Phase 5: Settings and social login

- Personal details, profile photo (camera or library), notification preferences, logout, account
  deletion (Apple requires it in the app; the backend already has a delete endpoint).
- Google, Facebook and Apple login with the native SDKs.

Needs from a person: Google and Facebook mobile app IDs, Sign in with Apple setup.

### Phase 6: Business side

- Dashboard, skipper listings and their setup steps, availability calendar.
- Booking requests: approve and decline. Business messages.
- Payout accounts and companies.

Needs from a person: nothing new.

### Phase 7: Release

- EAS Build profiles and signing for both stores.
- Universal links (iOS) and app links (Android): `skippit-web` serves the two `.well-known` files so
  links in emails open the app.
- Drafts of store listings, screenshots, privacy answers and review notes.
- TestFlight and Google Play internal testing, then store review.

Needs from a person: Apple Developer and Google Play accounts, final review of the listings, the
submission itself and replies to store reviewers.

## Open questions

- Minimum OS versions: Expo's defaults unless there is a reason to support older phones.
