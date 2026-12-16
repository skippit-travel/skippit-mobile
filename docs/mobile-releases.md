# Mobile releases

People install the app from Expo, not from the stores. A person starts every release, with a command or
on GitHub: nothing is released when a pull request merges. The stores have their own guide,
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

On your computer, on `main`, up to date and with nothing uncommitted:

```bash
pnpm mobile:release                                     # next patch version (1.4.2 -> 1.4.3), preview, Android
pnpm mobile:release --bump minor                        # 1.4.2 -> 1.5.0
pnpm mobile:release --platform both                     # Android and iPhone
pnpm mobile:release --delivery runtime                  # always a new app to install
pnpm mobile:release --bump minor --channel production   # straight to production, without a preview
```

| Option | Meaning |
| --- | --- |
| `--bump` | which part of the version goes up: `patch` (default), `minor` or `major` |
| `--delivery` | `auto` (default) sends an update when the native part is unchanged since the last release of that channel, and builds otherwise. `runtime` always builds, with a new runtime |
| `--channel` | `preview` (default) or `production` |
| `--platform` | `android` (default), `ios` or `both` |

With npm, put `--` before the options: `npm run mobile:release -- --bump minor`. Without it npm drops them.

The command:

1. Reads the latest tags and releases from GitHub, and works out the version and whether each platform gets an
   update or a build.
2. Commits the new version and runtimes to `main` as `chore(release): v1.5.0`, in `mobile-release.json` and
   `package.json`, and pushes it. If GitHub refuses the push, it stops before anything starts on Expo.
3. Builds or updates on Expo, and waits.
4. Tags that commit `v1.5.0` and makes the GitHub Release, with the changes, channel, delivery, runtime and links
   to Expo.

You can edit the notes of a GitHub Release, but keep the hidden comments that start with `<!-- mobile-release:` and the
table between them: the next release reads them. Never delete a GitHub Release.

To install a build, open its link in the GitHub Release, sign in to Expo and choose **Install**. An update is
downloaded when the app opens, and shows the next time it opens. The Profile tab shows the version and the runtime.

The first release of a channel and platform is always a build. Use `--delivery runtime` after you change
`GOOGLE_SERVICES_JSON` on Expo: the command cannot read that file, so it does not see the change.

Do not make a preview or production build with `eas build`. It takes the runtime of the last release, so after a
native change it would receive updates it cannot run. `--delivery runtime` makes a build with a runtime of its own.

## Promote a preview

```bash
pnpm mobile:promote v1.5.0
pnpm mobile:promote v1.5.0 --delivery runtime    # always a new app to install
```

It takes the code and packages of that tag, not of `main`, in a temporary folder, and makes it again for production
with the production values from Expo. The version stays the same, and the same GitHub Release gets the production
rows. It covers the platforms of the preview, and refuses a tag that production already has or that is older than
production.

## On GitHub instead

**Actions > Mobile release** or **Mobile promote to production**, then **Run workflow** on branch `main`. They run
the same commands with the same options, so use whichever suits you. Neither runs on its own.

| | On your computer | On GitHub |
| --- | --- | --- |
| Sign in to GitHub | `gh auth login`, with permission to push to `main` | nothing: the run gets its own token |
| Sign in to Expo | `pnpm dlx eas-cli@28.3.1 login` | the `EXPO_TOKEN` secret (below) |

## When something goes wrong

- **A release or promotion fails or is stopped:** fix the cause, such as a missing sign-in, and run the same command
  again. It finishes the same version from the same code, even if `main` has moved on, and does not repeat the
  builds and updates that already worked. Do not install a build that has no GitHub Release.
- **"... is unfinished and was started with ...":** an earlier release did not finish. `pnpm mobile:release` without
  options finishes it. On GitHub, use **Re-run jobs** on the failed run, or run the workflow with the options that the
  message names.
- **The unfinished version can never work**, for example because its code does not build: a retry uses the same
  code, so a fix on `main` does not reach it. Remove the `release` part from `mobile-release.json`, commit that with
  the fix, push and release again. That version number is skipped.
- **"... lost its hidden mobile-release comment":** someone replaced the notes of that GitHub Release. Nothing was sent
  to Expo. Put the comments and the table back from a copy of the old notes. Without a copy:
  1. Check on Expo that the builds and updates of that version are there. Keep its tag and GitHub Release.
  2. On `main`, remove the `release` part from `mobile-release.json`, commit and push.
  3. Add `--delivery runtime` to the next release of the same channel and platforms: the command no longer knows which
     build those phones have.

  That version can no longer be promoted: promote the next one. If it was already in production, add
  `--delivery runtime` to that promotion too.
- **"Another release is running":** wait for it. Only a killed run leaves its lock behind. Make sure that the run is
  over, then `git push origin --delete refs/mobile-release/lock` and run your command again.
- **"GitHub refused the push to main":** either someone pushed meanwhile, so `git pull` and try again, or a rule
  protects `main` and someone who may push to it has to release. Nothing was built or released.
- **A bad update:** `pnpm dlx eas-cli@28.3.1 update:rollback <group ID>`, where the ID is the last part of the Update
  link in the release. Phones go back to the update before it, or to the code in their build. Only the newest update
  of a runtime can be rolled back. The Git tag and the GitHub Release stay as they are.
- **A bad build:** people who have it must install another one. Fix the code and release again.
- **Phones do not get an update:** compare the runtime on the Profile tab with the one in the release. If
  they differ, the phone needs the newer build.

## One-time setup

1. **Close the build pages to strangers. Do this before the first release.** On expo.dev, in the project's
   **Project settings**, turn off unauthenticated access to internal builds. This repository is public and each
   GitHub Release links to the build pages: with that access on, anyone who follows a link can install the app.
   Check it: the link of a build, opened in a private browser window, must ask you to sign in.
2. **Expo token**, only for releases started on GitHub. On expo.dev, create an access token, best for a robot user
   with the Developer role. On GitHub: **Settings > Secrets and variables > Actions > New repository secret**, name `EXPO_TOKEN`.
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
5. **iPhone**, only when you want iOS releases. It needs a paid Apple Developer account, and a release cannot sign
   in to Apple for you.
   1. `eas device:create` registers each iPhone.
   2. `eas credentials:configure-build --platform ios --profile preview`, then the same for `production`: sign in to
      Apple and choose the phones.
   3. For another iPhone later, do both again and run `pnpm mobile:release --platform ios --delivery runtime`: older
      builds do not install on it.

Never put a direct download link, a token or a key in a release, an issue or a commit.
