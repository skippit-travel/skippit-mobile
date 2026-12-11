# Release guide

How to take the app from this repository to the App Store and Google Play, for a person who has
done none of it before. Do the steps in this order. Checked against the consoles' own help pages
in December 2026; a menu may have moved since.

The texts to paste are in [listing.md](listing.md), [privacy.md](privacy.md) and
[review.md](review.md).

| Word | What it means |
| --- | --- |
| EAS | Expo's service that builds, signs and uploads the app in the cloud. No Mac is needed |
| Signing key | the key that proves a build is yours. EAS makes and keeps it |
| Fingerprint (SHA-1, SHA-256) | a short code of a signing key, safe to share |
| TestFlight | Apple's app for testers |
| Internal testing | Google Play's list of testers |

## Two decisions before you start

Both are open today, and each can stop the app at review.

1. **What "Delete account" deletes.** Today the account is marked as deleted: the person cannot log
   in, but their personal data stays in the database, and their email cannot sign up again. Apple
   requires that the app really deletes the account and its data (guideline 5.1.1(v)), except
   data the law makes you keep, such as invoices. With Apple login on, Apple also wants the
   backend to revoke the person's Apple token. Google Play requires the same deletion, and a **web
   page** where a person asks for it without the app. None of these three exists.
   *Recommended:* build them in the backend and the web app before the store review (Part 8).
   Parts 1 to 7 do not need them.
2. **The staging address.** The `preview` build talks to `https://stg.skippit.gr`. That address is
   assumed, not confirmed. If staging lives elsewhere, change `staging` in `app.config.ts`. If
   there is no staging, skip every step marked *(preview)*.

## Other things to fix before the store review

- **The terms page** (`https://skippit.gr/legal/terms`) still has blanks: "[X] days" and "[Your
  Company Name]". The app links to it.
- **The privacy policy** does not mention the app, push notifications, chat messages or log-in with
  Google, Facebook and Apple. It must cover what [privacy.md](privacy.md) lists.
- **Report and block.** Apple (guideline 1.2) and Google ask an app where people write to each
  other for a way to report a message or profile, to block a person, and for someone to act on it. The
  app has none. The reviewer may refuse the app for it.
- **Links of the site in Greek** open the browser on an iPhone until the web app's
  `.well-known/apple-app-site-association` lists its paths under `/el` too. On Android they open the app.
- **A support page.** Apple wants a Support URL with a way to contact you. Today only the privacy
  policy has an address.

## Part 1. Accounts

1. **Apple Developer Program**, 99 USD a year: <https://developer.apple.com/programs/enroll/>.
   Enroll as an **Organization**. Apple asks for the company's D-U-N-S number (a free company
   number; the page helps you find or request it). It can take days, so start here.
2. **Google Play Console**, 25 USD once: <https://play.google.com/console/signup>. Choose
   **Organization**. A personal account would first have to run a test with 12 people for 14 days.
3. **Expo**, free to start: <https://expo.dev/signup>. Then click your name > **Create
   organization**, so that the app does not belong to one person. Below, `<expo-organization>` is
   the name you chose.
4. You also need access to the **Google Cloud project** and the **Meta app** that the website's
   log-in uses.

## Part 2. Your computer and the Expo project

Any Mac, Linux or Windows computer, with [Node 24](https://nodejs.org) and
[git](https://git-scm.com). In a terminal:

```bash
npm install -g pnpm eas-cli
git clone https://github.com/skippit-travel/skippit-mobile.git
cd skippit-mobile
pnpm install
eas login
```

1. On <https://expo.dev>, open the organization > **Projects > Create a project**. Name `Skippit`,
   slug `skippit`.
2. Open the project and copy its **ID** from the overview page. It looks like
   `1a2b3c4d-0000-0000-0000-000000000000` and is not secret.
3. In `app.config.ts`, replace

   ```ts
   const easProjectId = process.env.EAS_PROJECT_ID || undefined;
   ```

   with

   ```ts
   const easProjectId = process.env.EAS_PROJECT_ID || '<the project ID>';
   ```

   and under `slug: 'skippit',` add `owner: '<expo-organization>',`.
4. Commit and push the change, and merge it through a pull request. EAS builds only committed code.
5. Check: `eas project:info` prints the project's name and ID.

## Part 3. Push notifications and the map (Android)

1. **Firebase.** On <https://console.firebase.google.com>, click **Create a project** and choose to
   add Firebase to the Google Cloud project that the website's log-in uses. Analytics is not needed.
2. On the project's overview, click **Add app > Android**. Package name `gr.skippit.app`, then
   **Register app**. Click **Download google-services.json** and keep the file. Skip the other steps.
3. **Settings > Service accounts > Generate new private key > Generate key** saves a second file,
   the *push key*. It is secret: keep it out of the repository and out of email.
4. Back in the terminal: `eas credentials --platform android`. Choose **production**, then **Google
   Service Account > Manage your Google Service Account Key for Push Notifications (FCM V1) > Set
   up a Google Service Account Key for Push Notifications (FCM V1) > Upload a new service account
   key**, and give it the push key file.
5. **Map.** On <https://console.cloud.google.com>, in the same project: **APIs & Services > Library**,
   find **Maps SDK for Android**, click **Enable** (Google asks for a billing account). Then **Google
   Maps Platform > Keys & Credentials > Create credentials > API key**, keep only **Maps SDK for Android** under
   **API restrictions**, and click **Create**. Copy the key. Without a key, Android shows the
   marina's name in place of the map.

## Part 4. The values EAS needs

On <https://expo.dev>: the project > **Project settings > Environment variables > Add Variables**.
Add each row for the environments **production** and **preview**, with the visibility given here.

| Name | Value | Visibility |
| --- | --- | --- |
| `GOOGLE_SERVICES_JSON` | the file from Part 3, step 2 (type **File**) | Secret |
| `GOOGLE_MAPS_ANDROID_API_KEY` | the key from Part 3, step 5 | Sensitive |

The log-in buttons come in Part 6. Never add `SKIPPIT_ENV` (it is in `eas.json`),
`SKIPPIT_STUB_PUSH_TOKEN` or `SKIPPIT_STUB_SOCIAL_PATH` (local tests only).

## Part 5. First builds

1. **Android:** `eas build --profile production --platform android`. To **Generate a new Android
   Keystore?** answer **yes**. It takes 15 to 30 minutes in the cloud; the terminal shows a link.
2. **iPhone:** `eas build --profile production --platform ios`. Answer **yes** to log in to your Apple
   account, to create the distribution certificate and provisioning profile, and to **set up Push
   Notifications**. EAS registers `gr.skippit.app` with Apple by itself.
3. *(preview)* **An Android build on staging**, to try before the stores: `eas build --profile
   preview --platform android`. Open the link on an Android phone and install it.
4. Note the Android fingerprints: `eas credentials --platform android`, choose **production**. Copy
   the keystore's **SHA-1** and **SHA-256**. This is the *upload key*.
5. Note the Apple **Team ID**: <https://developer.apple.com/account>, **Membership details**.

Open the app on a phone from each new build before you send it on. A store build can fail where a
development build works.

## Part 6. Google, Facebook and Apple log-in

Apple accepts Google or Facebook log-in in an iPhone app only next to Apple log-in (guideline
4.8). Set up all three, or none: without these values the app shows only email and password.

1. **Google**, on <https://console.cloud.google.com> > **APIs & Services > Credentials**, in the
   website's project:
   1. **Create credentials > OAuth client ID**, type **Android**, package name `gr.skippit.app`, the
      SHA-1 from Part 5. Make a second one in Part 7, with Google Play's SHA-1.
   2. **Create credentials > OAuth client ID**, type **iOS**, bundle ID `gr.skippit.app`. Its client ID is
      `GOOGLE_IOS_CLIENT_ID`.
   3. The client of type **Web application** that the website uses: its client ID is
      `GOOGLE_WEB_CLIENT_ID`.
2. **Facebook**, on <https://developers.facebook.com/apps> > the website's app:
   1. **App settings > Basic**: the App ID is `FACEBOOK_APP_ID`. **App settings > Advanced >
      Security > Client token** is `FACEBOOK_CLIENT_TOKEN`.
   2. **App settings > Basic > Add platform > Android**: package name `gr.skippit.app`, class name
      `gr.skippit.app.MainActivity`, and a key hash for the upload key. To get it, put your SHA-1
      into `echo "<SHA-1>" | tr -d ':' | xxd -r -p | openssl base64` (Mac, Linux, or Git Bash on
      Windows). Add a second hash in Part 7, with Google Play's SHA-1.
   3. **Add platform > iOS**: bundle ID `gr.skippit.app`.
   4. The app is **Live**, and the `email` permission is on.
3. **Apple**: nothing to click. EAS turns Sign in with Apple on at the next build.
4. Add to EAS as in Part 4, for **production** and **preview**, visibility **Sensitive**:
   `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`, `FACEBOOK_APP_ID`, `FACEBOOK_CLIENT_TOKEN`, and
   `APPLE_SIGN_IN_ENABLED` with the value `true`.
5. Ask whoever runs the **backend** to set, and restart it:
   - `SKIPPIT_SECURITY_PROVIDER_GOOGLE_AUDIENCES` to the web and the iOS client ID, with a comma between
   - `SKIPPIT_SECURITY_PROVIDER_APPLE_AUDIENCES` to `gr.skippit.app`
6. Build again, so that the apps have the buttons: `eas build --profile production --platform all`.

## Part 7. The two test tracks

### The site and the backend first

Ask whoever runs them for these three things:

1. The live site and backend run the current `main` of their repositories.
2. The proxy in front of the backend lets through the request header `X-Skippit-Client` and
   WebSocket connections to `/chat/native`.
3. The **web app** has `SKIPPIT_APPLE_TEAM_ID` (the Team ID from Part 5) and
   `SKIPPIT_ANDROID_CERT_SHA256` (the upload key's SHA-256; after the next section it becomes
   Google Play's SHA-256, a comma, and the upload key's). They tell phones that the app may open the
   site's links. Set them on staging too if you use it.

Check: <https://skippit.gr/.well-known/apple-app-site-association> shows the Team ID and
<https://skippit.gr/.well-known/assetlinks.json> shows the fingerprints.

### Google Play: internal testing

1. <https://play.google.com/console> > **Create app**: the name from [listing.md](listing.md), package
   `gr.skippit.app`, English (United States), **App**, **Free**, accept the declarations, **Create app**.
2. A key that lets EAS upload. On <https://console.cloud.google.com>, in the same project as before:
   1. **IAM & Admin > Service Accounts > Create service account**, name `eas-google-play`, **Create
      and close**. Copy its email.
   2. Its menu (three dots) > **Manage keys > Add key > Create new key > JSON > Create** saves a
      file. It is secret.
   3. **APIs & Services > Library > Google Play Android Developer API > Enable**.
   4. In Play Console: **Users and permissions > Invite new users**, paste the email. Under **App
      permissions** add Skippit and tick: View app information (read-only); Edit and delete draft
      apps; Release to production, exclude devices, and use Play App Signing; Release apps to
      testing tracks; Manage testing tracks and edit tester lists; Manage store presence. **Invite
      user**.
   5. In the terminal: `eas credentials --platform android` > **production** > **Google Service
      Account > Manage your Google Service Account Key for Play Store Submissions > Set up a Google Service
      Account Key for Play Store Submissions**, and give it the file.
3. Upload: `eas submit --profile production --platform android`, and choose the newest build.
4. In Play Console: **Test and release > Testing > Internal testing > Testers > Create email list**,
   add the testers' Google addresses, tick the list, **Save changes**.
5. On the same page, **Releases**: open the draft release, **Next**, **Start rollout**.
6. Back on **Testers**, copy the **link** and send it. Each tester opens it on an Android phone, accepts, and
   installs from Google Play.
7. Google Play signs the app again with its own key. Find its fingerprints in **Protected with
   Play > Play Store protection > Manage Play app signing**, section **App signing key**. Then:
   - give the **SHA-256** to whoever runs the web app, for `SKIPPIT_ANDROID_CERT_SHA256` (above)
   - add the **SHA-1** to Google and Facebook log-in (Part 6, steps 1.1 and 2.2)

### App Store: TestFlight

1. <https://appstoreconnect.apple.com> > **Business**: the Account Holder accepts the agreement.
2. **Apps > + > New App**: platform **iOS**, the name from [listing.md](listing.md), English (U.S.),
   bundle ID `gr.skippit.app` (there since Part 5), SKU `skippit`, **Full Access**, **Create**.
3. **App Information > General Information > Apple ID** is a number. In `eas.json`, under
   `"submit"` > `"production"`, add it and commit:

   ```json
   "ios": { "ascAppId": "<the number>" }
   ```

4. Upload: `eas submit --profile production --platform ios`, choose the newest build, log in to Apple when
   asked, and let EAS create the App Store Connect key. Ten to fifteen minutes later the build is in TestFlight.
5. **TestFlight > Internal Testing > +**: name the group, **Create**, **Invite Testers**, tick people,
   **Add**. Testers must first be in **Users and Access**. Then **Add Builds**, choose the build.
   Testers get an email and install through the TestFlight app.

### What to test on both phones

Use the live site, so cancel what you book.

1. Search, open a skipper and a yacht (Android: the map shows).
2. Sign up with a new email, and open the link in the email on the phone: the app opens.
3. Log in with Google, Facebook and, on the iPhone, Apple.
4. Request a trip from one phone as a guest, with a real card: the amount is only held. Approve it
   on the other phone as the skipper, which takes the money. Both phones get a notification, with
   the app closed too. Tap it: the right screen opens.
5. Chat between the two phones.
6. Cancel the booking as the skipper, and see the money come back on the card.
7. Change the profile photo, from the photos and from the camera.

## Part 8. Store review

Finish the two decisions and the list under them first.

1. **Demo accounts:** make the two accounts that [review.md](review.md#demo-accounts) describes.
2. **Screenshots:** as [listing.md](listing.md#screenshots) says.
3. **App Store Connect**, the app:
   1. **App Information**: subtitle, category Travel, and **Age Ratings** from
      [review.md](review.md#app-store-age-rating).
   2. **App Privacy**: the answers of [privacy.md](privacy.md#app-store-app-privacy), then **Publish**.
   3. **Pricing and Availability**: price 0, and the countries. To sell in the EU, Apple asks for the company's
      **trader status** under **Business**: a name, address, phone and email that the store shows.
   4. The version **1.0** in the sidebar (make it `1.0.0`): screenshots, the texts, the support URL,
      copyright; **Build > +**, choose the build you tested; **App Review Information** from
      [review.md](review.md#app-store-review-notes). **Manually release this version** lets you
      choose the day.
   5. **Add for Review**, then **Submit for Review**. Most answers come within two days. A refusal says which
      guideline; answer in **App Review**.
4. **Google Play Console**, the app:
   1. **Monitor and improve > Policy and programs > App content**: every page, from
      [review.md](review.md) and [privacy.md](privacy.md#google-play-data-safety).
   2. **Grow users > Store presence > Store listings**: the texts, icon, feature graphic, screenshots,
      contact details.
   3. **Test and release > Production > Countries / regions**: add them. Then **Create new release
      > Add from library**, choose the build you tested, **Next**, **Start rollout to production**. The
      first review can take a week.

## The next release

1. For a release that people should notice, raise `version` in `app.config.ts` and `package.json`.
   EAS raises the build number itself.
2. `eas build --profile production --platform all --auto-submit` builds both apps and uploads them to
   TestFlight and internal testing. On Google Play, open the draft release in **Internal testing**
   and click **Next > Start rollout**.
3. Test, then publish as in Part 8, steps 3.4 and 4.3.

The app has no over-the-air updates: every change goes through a build.

## When something goes wrong

| What you see | What to do |
| --- | --- |
| `Your working tree is dirty` or `Commit all changes` | commit, then run the command again |
| `eas submit` says `Package not found` (Google Play) | on <https://expo.dev>, open the build and **Download** the `.aab`; in Play Console, **Internal testing > Create new release > Upload**, then **Next > Save as draft**. The next upload goes through `eas submit` |
| The log-in button of Google says it could not log you in, Android | the SHA-1 of the key that signed that build is missing in Google (Part 6). A build from Google Play needs Google Play's SHA-1 |
| A link opens the browser | the `.well-known` pages (Part 7) must be right **before** the app is installed: fix them, delete the app and install it again |
| No notifications, Android | Part 3, steps 2 to 4, then a new build |
| The map is missing, Android | Part 3, step 5 and Part 4, then a new build |
| The app cannot reach the server | Part 7, the site and the backend |
