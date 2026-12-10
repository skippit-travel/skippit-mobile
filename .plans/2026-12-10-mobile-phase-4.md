# Mobile app, Phase 4: messages and push notifications

Status: in progress.

Phase 4 of the mobile app plan (`2026-12-10-mobile-app.md`): a guest reads and answers the
conversations of their bookings, and gets a push notification for a new message or a booking
status change. Tapping it opens the conversation or the trip. It builds on Phase 3's trips.

## Terms

- **STOMP:** the small text protocol the backend's chat speaks over a WebSocket: the app sends
  `CONNECT` (with the bearer token), `SUBSCRIBE` to a topic and `SEND` to a destination, and gets
  `MESSAGE` frames back.
- **Optimistic message:** a message shown in the chat as soon as it is sent, with a random `uuid`.
  The backend echoes the saved message with the same `uuid`, which replaces it.
- **Expo push token:** the device address (`ExponentPushToken[...]`) Expo gives the app. The
  backend sends pushes to it through Expo's push service.
- **Notification response:** what the app receives when a person taps a notification, with the
  push's `data`.

## What the web app does (the rules this phase copies)

1. **Messages** (`/messages`): the conversations, most recently updated first, ten per page, each
   with the other party's photo or initial and name, the last message and its time (`HH:mm`
   today, `dd/MM/yyyy` before), and the booking's dates. Empty: "No messages yet. Conversations
   start when a booking is requested."
2. **Chat** (`/messages/<id>`): the other party in the header; messages newest at the bottom, mine
   on the right with the time and, under the last one, its status (Sent, Read); theirs on the left
   with their photo. Scrolling up loads older messages (`cursor` = the oldest loaded message's
   time). Away from the bottom, a button scrolls back down, and says "New messages" when one
   arrived meanwhile. Opening the chat and every received message mark the conversation read
   (`PUT /api/conversations/<id>/read`), which the backend announces on the conversation's
   `/messages/updates` topic, so the sender's status turns to Read.
3. **Booking** (the chat's side panel or Booking dialog): booking number and badges, the listing,
   check-in, check-out, guests, the price breakdown and View booking. Approve, reject and cancel
   are business-only; a guest has no actions in the chat.
4. **Trip** (`/trips/<id>`): a Message link to the booking's conversation.

## Plan

### App

- Messages tab (`(tabs)/messages`): the list with pull to refresh, loading the next page at its
  end, with signed-out, loading, empty and error states. A conversation whose last message came
  from the other party and is not read shows as unread (a dot, the name and message in bold).
- Chat (`messages/[id]`): the web's chat, an inverted list for scroll-back, a message box that
  grows, and a Booking button that opens the booking details in a sheet. Routes mirror the web.
- Trip: a Message button when the booking has a conversation.
- The screens take the other party from the conversation, not from the role, so Phase 6's business
  messages reuse them.

### Chat connection

- `@stomp/stompjs` (the web's client) over React Native's WebSocket to `/chat/native`, one
  connection per open chat, held in an external store read with `useSyncExternalStore`, like the
  web's `use-chat`.
- Each connect reads a valid access token (refreshing an expired one). A refused `CONNECT` forces
  one refresh before the next try. The client reconnects after a lost connection, and after each
  reconnect reloads the newest page, so messages sent meanwhile appear.
- The app going to the background closes the open chat's connection; coming back reopens it.
- A message written while disconnected stays "Sending" and goes out when the connection is back.

### Push

- `expo-notifications`. After every sign-in (log in, register, email confirmation, password
  change, session restore at start) the app registers its token with `POST /api/push-devices`;
  logging out deletes it (`DELETE`) before revoking the refresh token.
- The permission (Android 13+ `POST_NOTIFICATIONS`, iOS) is asked right after the first sign-in on
  the device, the moment the account starts getting pushes; it is never asked again once answered.
- In the foreground a notification shows as a banner, except a message for the chat that is open,
  which the chat already shows. Any message push refreshes the conversations list; a booking push
  refreshes that booking and the trips.
- A tap opens the conversation (`/messages/<id>`) or the trip (`/trips/<id>`), also when the tap
  starts the app. Notification taps and `skippit://` links go through expo-router's linking in
  `+native-intent.tsx`: one function turns a push's data into the same path a link opens.

### Configuration a person provides

| Name | Where | What it does |
| --- | --- | --- |
| `EAS_PROJECT_ID` | environment of the build | the Expo project id (`extra.eas.projectId`) Expo push tokens belong to |
| `GOOGLE_SERVICES_JSON` | environment of the build | path to the Firebase `google-services.json`, needed for Android push |

Without them the app skips push registration (and asks no permission). iOS also needs the Apple
push key in the Expo project.

`SKIPPIT_STUB_PUSH_TOKEN` (local environment only; the config refuses it for staging and
production) makes the app register that fixed token instead of asking Expo, so verification can
drive registration without Firebase.

### Backend (skippit-backend)

The conversation list has no unread information (the web shows none). The last message teaser
gains `senderId` and `status`, so a client can tell an unread conversation without a request per
conversation. Its own pull request.

### Verification

New recipes for the list, the chat (history, scroll-back, send and receive, reconnect, booking
details), the trip's Message button, push registration, the push sent for a message and for a
booking status change, logout, and tap routing. Helpers: the fault proxy carries WebSockets and can
cut open ones (a lost connection); `bin/push.sh` reads the Expo stub; `bin/notify.sh` shows a
notification through the app's own `expo-notifications` with the title, body and data the backend
sent to the stub, through Metro's debugger connection to the app.

## Decisions

## Needs from a person

- An Expo project (`EAS_PROJECT_ID`), a Firebase project for Android (`GOOGLE_SERVICES_JSON`) and
  an Apple push key in the Expo project, then a new build. Until then a real push and a tap on a
  real push are unchecked.
