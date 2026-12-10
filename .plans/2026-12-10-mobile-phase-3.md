# Mobile app, Phase 3: booking, payment and trips

Status: in review.

Phase 3 of the mobile app plan (`2026-12-10-mobile-app.md`): a guest requests a yacht or a skipper,
pays by card through Braintree, and follows the request in Trips. It builds on Phase 2's profiles,
which already price the dates and open the booking step with Request to book.

## Terms

- **Booking request:** what a guest sends. It starts as `APPROVAL_PENDING` (book status) and
  `PAYMENT_PENDING` (payment status). The host approves or rejects it.
- **Drop-in:** Braintree's ready-made card form for the web (`braintree-web-drop-in`). It turns
  the card into a **nonce**, a one-time reference the backend charges. The card number never
  reaches Skippit.
- **Client token:** what the Drop-in needs to start. The backend gets one from Braintree
  (`GET /api/payments/braintree/client_token`).
- **Authorize, then capture:** checkout reserves the amount on the card (authorize). The backend
  takes the money (capture, "submit for settlement") only when the host approves. Rejecting or
  cancelling releases the reservation (void).

## What the web app does (the rules this phase copies)

1. The profile picks dates, guests and, for skippers, the departure marina (Phase 2).
2. **Request to book** (`/book/skippers/[id]`, `/book/yachts/[id]`): signed-in only. Read-only trip
   summary (check-in, check-out, departure, guests), the listing with its price breakdown from
   `GET /api/bookings/overview`, an optional message to the host, the cancellation policy, and
   "You won't be charged until then." Request to book sends `POST /api/bookings` and is disabled
   without a price or for the listing's owner.
3. **Payment** (`/payments/bank?bookingId=`): the Drop-in, card only, cardholder name required,
   and Pay now, which sends the nonce to `POST /api/payments/braintree/checkout`. Errors: declined
   (402), not payable (404, 409), unconfirmed (anything else), unavailable (no client token). The
   admin setting `skipPayment` skips this step.
4. **Request sent** (`/book/success?bookingId=`): booking number, amount, View your trip.
5. **Trips** (`/trips`): one list, newest request first, ten per page, each card with photo, name,
   dates, guests, status badges, total and number. **Trip** (`/trips/[id]`): status badges, the
   listing, check-in, check-out, guests, requested on, the cancellation policy with its season and
   refund dates, and the price breakdown.

The web app has no extras or options to choose (the backend dropped them), no terms checkbox, no
bank transfer, and no way for a guest to cancel: the backend lets only the host or an admin
cancel. This phase copies that.

## Plan

### App

- `book/[product]/[id]`: the Request to book screen, replacing the placeholder. Signed out, it
  offers Log in, which comes back to the screen.
- `payments/bank`: the payment screen with the Drop-in in a WebView and a native Pay now button.
- `book/success`: Request sent.
- Trips tab: the list, which loads the next ten trips at the end of the list, with pull to
  refresh and empty, loading, error and signed-out states. `trips/[id]`: the trip.
- Routes mirror the web paths, so later app links can open them.

### Payment in a WebView

The WebView loads a local HTML page that loads the pinned Drop-in script from Braintree's CDN,
starts it with the client token the app fetched, and posts messages back to the app: ready, the
nonce, an invalid form or a failed start. The app's Pay now asks the page for a nonce, then calls
checkout itself, so every backend call stays in the app's API client.

### Backend stub (skippit-backend)

The local stack's Braintree stub returns a placeholder client token, which the Drop-in cannot
use, so a payment could not run end to end. The stub learns the Drop-in's side:

- a client token in Braintree's format that points the Drop-in at the stub;
- the Drop-in's configuration and card tokenization calls, returning a nonce that the stub's
  sale accepts; Braintree's declined test card gives the declined nonce;
- served over TLS under a `braintreegateway.com` host name, because the Drop-in refuses other
  domains. A verification browser maps that name to the stub (`--host-resolver-rules`) and accepts
  its certificate (`--ignore-certificate-errors`); the Android emulator's WebView reads the same
  flags from its command-line file. Desktop Chrome 142 and later also need
  `--disable-features=LocalNetworkAccessChecks`, or they block the card call to the local stub.

The stub change is its own pull request in skippit-backend.

### Verification

New recipes: `book-request`, `book-request-rules`, `book-request-timeout`, `book-payment`,
`book-payment-declined`, `book-payment-errors`, `book-payment-web-process`, `trips-list`,
`trips-errors`, `trips-detail` and `trips-detail-yacht`; `app-tabs`, `profiles-skipper` and
`profiles-yacht` follow the new Trips tab and booking step. `verify up` writes
the WebView flags on the run's emulator and forwards the stub's TLS port. Until the backend pull
request merges, the run uses its branch through `VERIFY_BACKEND_REF`. `bin/card.sh` types a card
into the Drop-in one key at a time, because its fields reformat while typing.

Each payment recipe drives the real Drop-in against the stub: the card becomes a stub nonce, the
backend authorizes the booking's total at the stub, and the host's approval captures it.

## Decisions

- **Braintree's web Drop-in in `react-native-webview`, not a native SDK.** The one maintained React
  Native binding, `react-native-expo-braintree` 4.0, calls itself alpha, lists Expo SDK 53 to 55
  only, and has no Drop-in UI: the app would collect the card number itself, which widens the
  card-data (PCI) scope. The Drop-in in a WebView keeps the card inside Braintree's own fields,
  matches the web app's form, and needs one native module the app may use elsewhere later.
- **The script is pinned** (`braintree-web-drop-in` 1.48.0) and loaded from Braintree's CDN with
  its integrity hash, as Braintree asks (it is not allowed to be bundled for card compliance).
- **The payment screen replaces the Request to book screen**, so going back cannot send the
  request twice. Back waits while a request or payment is sent, so the next screen follows the
  right one.
- **Backend requests give up after 30 seconds.** React Native's Android client has no timeout, so
  a stalled connection would hold Back forever. A request or payment that times out or fails with a
  server error says it could not be confirmed and points to Trips, since it may have gone through.
- **A fresh client token each time the payment screen opens**, as the web page does; Braintree
  client tokens expire after a day.
- **No message box for yachts.** The web app shows one, but the backend drops a yacht booking's
  message (only skipper bookings get a conversation). The web app needs the same fix.
- **The owner check only for skippers.** The backend's owner check (`me-info`) exists for skippers;
  for any listing it refuses the owner's own request (403), which shows the request failure.
- **No guest cancellation, no bank transfer, no Pay later.** The web app and the backend have none.
  The trip shows the cancellation policy as information. A later Pay now on a trip needs the
  backend to say whether a card is already authorized.
- **No Message button on a trip** until Messages (Phase 4).
- **Trips list:** one list newest first that loads the next page at its end, instead of the
  web's Show more. Each page is its own SWR key, so a booking or a payment refreshes every loaded
  page through one key filter (`swr/infinite` keys do not match a filter). No `Timezone` header:
  the backend ignores it.

## Needs from a person

- For a real payment: the backend's Braintree sandbox or production keys (backend configuration,
  nothing in the app). The app needs no Braintree key of its own.
