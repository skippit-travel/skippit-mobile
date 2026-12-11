# Mobile app, Phase 5: settings and social login

Status: built, in review.

Phase 5 of the mobile app plan (`2026-12-10-mobile-app.md`): a person changes their name, email,
password and profile photo, deletes their account, and logs in with Google, Facebook or Apple. It
builds on Phase 2's login and Phase 4's push registration.

## Terms

- **Native SDK:** the provider's own sign-in library inside the app. It shows the provider's
  account chooser and gives the app a token.
- **ID token:** a signed statement from the provider of who signed in. The backend checks it and
  answers with Skippit's own tokens.
- **Limited Login:** Facebook's login for iOS without tracking. It gives an ID token instead of a
  Facebook access token.
- **Config plugin:** code a package runs during `expo prebuild` to change the generated native
  project, for example to register a URL scheme.

## What the web app does (the rules this phase copies)

1. **Personal & Security** (`/settings/personal`): the profile photo with Upload photo and Delete,
   then Name, Email and Change password, each shown with Edit.
   - Photo: `POST /api/media` (multipart, `uploadType=USER`), JPEG or PNG up to 10 MB;
     `DELETE /api/media/<id>` removes it.
   - Name: `PUT /api/settings/personal/name`. The backend refuses a name under two characters.
   - Email: `PUT /api/settings/personal/email`. 409 means another account has it.
   - Password: the app has this screen since Phase 2.
2. **Social login**: the login and sign-up pages list the providers under the form. A cancelled
   login keeps the page. A failed one says so. The skipper sign-up asks for the business role.
   An account whose provider gives no email has none, and its owner can add one in settings.
3. The web app has no notification or newsletter preferences, no linked accounts page (only an
   unreachable callback) and no account deletion.

## Plan

### Settings

- **Profile tab:** the account card gets the photo, and the buttons become Personal & Security
  and Log out.
- **Personal & Security** (`settings/personal`): the photo (Choose a photo, Take a photo, Delete),
  rows for Name, Email and Change password, and Delete account. Each row opens its own screen
  (`settings/name`, `settings/email`, `settings/password`).
- **Photo:** `expo-image-picker` from the library or the camera, cropped to a square; the app
  scales it down to 1440 px, the largest size the backend keeps, and saves it as JPEG before the
  upload.
- **Delete account** (`settings/delete`): says what happens, then asks once more. The app deletes
  the account (`DELETE /api/users`), then logs out: it forgets the session and the push device.

### Social login

- **Screens:** under the forms of Log in, Create your account and Become a skipper, one button per
  provider that is configured. Without any, neither the buttons nor the "or" line shows.
- **Providers**, behind one function that returns the request to send to the backend, or nothing
  when the person cancelled:

| Provider | Package | Gives | Backend call |
| --- | --- | --- | --- |
| Google | `@react-native-google-signin/google-signin` | ID token | `POST /authentication/google/id-token` |
| Facebook, Android | `react-native-fbsdk-next` | access token | `POST /authentication/facebook/login` |
| Facebook, iOS | `react-native-fbsdk-next`, Limited Login | ID token | `POST /authentication/facebook/id-token` |
| Apple, iOS only | `expo-apple-authentication` | ID token, and the name the first time | `POST /authentication/apple/id-token` |

- **After a login**, the response's tokens start the session like any login, which registers the
  device for push. An account without a first name then gets the name screen; everyone else goes
  where they came from.
- **Errors:** "We could not log you in with Google. Please try again.", or, for an account that
  was deleted or disabled (403), that it is no longer active.

### Configuration a person provides

Read by `app.config.ts` from the build environment. A provider without its values has no button
and no config plugin.

| Name | What it is |
| --- | --- |
| `GOOGLE_WEB_CLIENT_ID` | the OAuth client ID of type Web; the app asks Google for ID tokens for it |
| `GOOGLE_IOS_CLIENT_ID` | the OAuth client ID of type iOS for `gr.skippit.app`; its URL scheme is derived from it |
| `FACEBOOK_APP_ID`, `FACEBOOK_CLIENT_TOKEN` | the Facebook app's ID and client token |
| `APPLE_SIGN_IN_ENABLED` | `true` once Sign in with Apple is on for the app ID |

`SKIPPIT_STUB_SOCIAL_PATH` (local environment only; the config refuses it elsewhere) replaces the
native SDKs with a GET to that path of the API address, so verification can hand the app any
provider answer.

### Backend (skippit-backend)

`DELETE /api/users` answers 500 for every account. skippit-backend#69 fixes it, and it also ends every session of
the account and removes its push devices, in one transaction.

### Verification

New recipes for the settings screens, the photo, account deletion and social login. The fault
proxy, already in front of the backend, serves the stubbed provider answers: an ID token minted by
the backend stack's Google, Facebook or Apple fake, a cancellation, or an SDK failure.

## Decisions

- **No Twitter.** The web app still lists it, but the backend has no native login for it.
- **No linked accounts and no notification preferences:** the web app has neither.
- **Facebook on iOS always uses Limited Login.** Since Facebook's SDK 17, the classic login on
  iOS gives a working token only to people who allowed tracking. Limited Login asks for nothing
  and always works.
- **Google and Facebook sign out of their SDK before each login,** so the person can pick an
  account every time.
- **The name screen is the settings screen.** It asks for a missing name after a social login, for
  any provider, and going back from it is allowed.
- **No edit of the password for a social account.** It has none, so the backend refuses any
  current password, as on the web.
- **The profile photo after sign-up stays out.** The web offers it as a step; the app has it in
  settings.

## Needs from a person

None of these block the merge: a provider without its values has no button. Set the values in the
environment of the build and of Metro (see
[Configuration](#configuration-a-person-provides)). The backend's values are its own settings.

### Google

In the Google Cloud console, in the project the web app's login already uses:

1. **APIs & Services > Credentials > Create credentials > OAuth client ID > Android**: package
   `gr.skippit.app` and the SHA-1 of the key that signs the build. Make one client per key: the
   development build's, the EAS build's (`eas credentials` prints it) and, once the app is on
   Google Play, Play's own app signing key. Nothing is copied from these; Google only checks them.
2. **Create credentials > OAuth client ID > iOS**: bundle ID `gr.skippit.app`. Its client ID is
   `GOOGLE_IOS_CLIENT_ID`.
3. The existing client of type Web: its client ID is `GOOGLE_WEB_CLIENT_ID`. The backend must use
   the same one.
4. Backend: `SKIPPIT_SECURITY_PROVIDER_GOOGLE_AUDIENCES` set to the web and the iOS client IDs,
   comma-separated.

### Facebook

In the Meta developer console, in the app the web app's login already uses:

1. **App settings > Basic**: the App ID is `FACEBOOK_APP_ID`. **App settings > Advanced > Security >
   Client token** is `FACEBOOK_CLIENT_TOKEN`.
2. **App settings > Basic > Add platform > Android**: package `gr.skippit.app`, class
   `gr.skippit.app.MainActivity`, and the key hash of each signing key (the base64 form of the
   SHA-1 above).
3. **Add platform > iOS**: bundle ID `gr.skippit.app`.
4. **Use cases > Authentication and account creation**: the `email` permission is on, and the app
   is in Live mode.

### Apple

1. Apple Developer > **Identifiers** > `gr.skippit.app` > tick **Sign In with Apple**, save, and let
   EAS recreate the provisioning profile. Then set `APPLE_SIGN_IN_ENABLED=true`.
2. Backend: `SKIPPIT_SECURITY_PROVIDER_APPLE_AUDIENCES=gr.skippit.app` (empty keeps Apple login
   off).

### Before the App Store review

- **Apple token revocation.** Apple asks an app that deletes accounts to revoke the person's Sign
  in with Apple token. That needs a Sign in with Apple key and the login's authorization code on
  the backend, so it waits until the Apple account exists.
- **What deletion keeps.** The backend marks the account deleted and keeps its row, so its
  personal data stays and its email cannot be used again. Whether to erase the data is a product
  and legal decision.

## Verification results

- Driven on the Android emulator with the recipes `settings-*` and `social-*`: every screen and
  error above, with ID tokens minted by the backend stack's Google and Apple fakes and Facebook
  access tokens its Facebook fake accepts.
- Driven once by hand, with placeholder Google and Facebook values in a real build: both real
  SDKs open their login (Google's account dialog, Facebook's in the browser), and going back counts
  as a cancellation. Without any value, the log-in screen has no buttons and no "or" line.
- Not driven: a login through the real SDKs, and everything on iOS, so also Sign in with Apple and
  Facebook's Limited Login.
