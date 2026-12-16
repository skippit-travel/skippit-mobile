# Skippit mobile

The Skippit app for Android and iOS: guests search and book yachts and skippers, and business owners
manage their listings. It is an [Expo](https://docs.expo.dev) app and talks to the Skippit backend.

## Run it

You need [Node 24](https://nodejs.org), [pnpm](https://pnpm.io/installation), Android Studio with an
emulator (or a phone with USB debugging), and the backend on `http://localhost:8080`.

```bash
pnpm install
pnpm android    # builds the development app, installs it and starts Metro
```

When the app is already installed, `pnpm start` is enough. To use the live backend in place of a local one:

```bash
SKIPPIT_ENV=production pnpm start --dev-client
```

Before you open a pull request: `pnpm lint` and `pnpm typecheck`.

## Release it

These commands release the app that people install from Expo, not from the stores. Run them on an up-to-date
`main` with nothing uncommitted. They publish for real: preview and production both use the live backend.

```bash
pnpm mobile:release                                     # next patch version (1.4.2 -> 1.4.3), preview, Android
pnpm mobile:release --bump minor                        # 1.4.2 -> 1.5.0
pnpm mobile:release --platform both                     # Android and iPhone
pnpm mobile:release --delivery runtime                  # always a new app to install, never an update
pnpm mobile:release --bump minor --channel production   # straight to production, without a preview
pnpm mobile:promote v1.5.0                              # the preview you tested, to production
```

| Option       | Values                                                                                     | Default   |
| ------------ | ------------------------------------------------------------------------------------------ | --------- |
| `--bump`     | `patch`, `minor`, `major`                                                                  | `patch`   |
| `--delivery` | `auto` (an over-the-air update when the native part is unchanged, else a build), `runtime` | `auto`    |
| `--channel`  | `preview`, `production`                                                                    | `preview` |
| `--platform` | `android`, `ios`, `both`                                                                   | `android` |

With npm, always put `--` before the options, or npm drops them: `npm run mobile:release -- --bump minor`.

The first time on a computer, sign in to GitHub and Expo:

```bash
gh auth login
pnpm dlx eas-cli@28.3.1 login
```

The same commands run on GitHub, under **Actions > Mobile release** and **Mobile promote to production**.
[docs/mobile-releases.md](docs/mobile-releases.md) has the one-time setup, installing, and what to do when
something fails.

## More

- [docs/mobile-releases.md](docs/mobile-releases.md): releases that people install from Expo, and their setup
- [docs/release/guide.md](docs/release/guide.md): the App Store and Google Play
- [AGENTS.md](AGENTS.md): the code layout, conventions and every configuration value
