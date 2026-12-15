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

## More

- [docs/mobile-releases.md](docs/mobile-releases.md): releases that people install from Expo, and their setup
- [docs/release/guide.md](docs/release/guide.md): the App Store and Google Play
- [AGENTS.md](AGENTS.md): the code layout, conventions and every configuration value
