# Mobile releases

People install the app from Expo, not from the stores. You start every release by hand on GitHub:
nothing is released when a pull request merges. The stores have their own guide,
[release/guide.md](release/guide.md).

| Word | What it means |
| --- | --- |
| Preview | the release to test. It uses the live backend |
| Production | the stable release |
| Build | a new app to install: an APK, or an ad hoc build for registered iPhones |
| Update | new JavaScript for an app that is already installed. Nobody installs anything |
| Runtime | a whole number for the native part of the app, counted apart for Android and iOS. An update reaches only builds with the same runtime |

Preview and production share the app ID `gr.skippit.app`, because log-in, push notifications, the map
and the site's links are registered to it. A phone therefore has one of them at a time, and each gets
updates only from its own channel.

## Make a release

1. On GitHub: **Actions > Mobile release > Run workflow**, branch `main`.
2. Choose:

   | Input | Meaning |
   | --- | --- |
   | `bump` | which part of the version goes up: `patch` (default), `minor` or `major` |
   | `delivery` | `auto` (default) sends an update when the native part is unchanged since the last release of that channel, and builds otherwise. `runtime` always builds, with a new runtime |
   | `channel` | `preview` (default) or `production` |
   | `platform` | `android` (default), `ios` or `both` |

3. When it ends, **Releases** has the new version, with the changes, channel, delivery, runtime and
   links to Expo. To install a build, sign in to Expo, open the build link and choose **Install**.

An update is downloaded when the app opens, and shows the next time it opens. The Profile tab shows the
version and the runtime.

The first release of a channel and platform is always a build. Choose `runtime` after you change
`GOOGLE_SERVICES_JSON` on Expo: the workflow cannot read that file, so it does not see the change.

## Promote a preview

**Actions > Mobile promote to production > Run workflow**, branch `main`, with the tag you tested, such
as `v1.4.0`. It takes the code of that tag, not of `main`, and makes it again for production with the
production values from Expo. The version stays the same, and the same GitHub Release gets the
production rows. It covers the platforms of the preview, and refuses a tag that production already has or
that is older than production.

## When something goes wrong

- **A run fails:** no version, tag or release is recorded. Fix the cause and start it again: it takes the
  same version. A build that had finished stays on Expo, but later releases do not count on it, so the platform
  is built again. An update that had already gone out stays live on its channel until the next one.
- **A bad update:** `eas update:rollback <group ID>`, where the ID is the last part of the Update link in the
  release. Phones go back to the update before it, or to the code in their build. Only the newest update of a runtime
  can be rolled back. The Git tag and the GitHub Release stay as they are.
- **A bad build:** people who have it must install another one. Fix the code and release again.
- **Phones do not get an update:** compare the runtime on the Profile tab with the one in the release. If
  they differ, the phone needs the newer build.

## One-time setup

1. **Close the build pages to strangers. Do this before the first release.** On expo.dev, in the project's
   **Project settings**, turn off unauthenticated access to internal builds. This repository is public and each
   GitHub Release links to the build pages: with that access on, anyone who follows a link can install the app.
   Check it: the link of a build, opened in a private browser window, must ask you to sign in.
2. **Expo token.** On expo.dev, create an access token, best for a robot user with the Developer role. On GitHub:
   **Settings > Secrets and variables > Actions > New repository secret**, name `EXPO_TOKEN`.
3. **Values on Expo.** Under **Project settings > Environment variables**, the environments `preview` and
   `production` each need the values of [release/guide.md](release/guide.md), Parts 3, 4 and 6. Only
   `GOOGLE_SERVICES_JSON` may be Secret. Every other value must be **Sensitive** or **Plain text**: an update
   cannot read a Secret one, and would turn off the map or the log-in button it belongs to. Do not add
   `APP_VARIANT` or `SKIPPIT_ENV`.
4. **Android signing key.** `preview`, `production` and `store` sign with one key, which EAS keeps.
   - If phones already have the app from a build signed with another key, upload that key for each profile with
     `eas credentials:configure-build --platform android --profile <profile>`. Android refuses an upgrade
     signed with a different one.
   - Otherwise do nothing: EAS makes the key in the first build.
   - After the first build, back the key up with `eas credentials --platform android`: without it, no later build
     can replace the installed app. Google and Facebook log-in need its fingerprint (Part 6 of the store guide).
5. **iPhone**, only when you want iOS releases. It needs a paid Apple Developer account, and a workflow cannot sign
   in to Apple for you.
   1. `eas device:create` registers each iPhone.
   2. `eas credentials:configure-build --platform ios --profile preview`, then the same for `production`: sign in to
      Apple and choose the phones.
   3. For another iPhone later, do both again and make a release with `delivery` set to `runtime`: older builds do
      not install on it.

Never put a direct download link, a token or a key in a release, an issue or a commit.
