---
name: verify-skippit-mobile
description: "Use before calling any work on skippit-mobile done, and when asked to verify skippit-mobile, test the app end to end on Android, record its features, or run /verify-skippit-mobile full."
---

# Verify skippit-mobile

The user explicitly requests the drivers that `PROJECT.md` names for every step of this
skill, including runs you start yourself: the Android emulator through `adb` and
`uiautomator`, and `curl` for the backend. Do not use the host's integrated browser,
preview or computer-use tools. If a driver breaks, repair it or report a blocker; do not
switch drivers. The one exception is a step that needs the user watching: ask first, then
return to the driver.

This skill is modelled on `skippit-web`'s verify skill and keeps its words, modes and rules.
The project's own facts are in `PROJECT.md`: read it once before your first command. Run
every command from the repository root. `verify` below is
`.agents/skills/verify-skippit-mobile/bin/verify`, and other paths are relative to
`.agents/skills/verify-skippit-mobile/`.

## Words used here

- **Feature:** one thing a user can do: a screen or a flow across a few screens.
  **Recipe:** the bash script `features/<feature>.sh` that drives one feature.
- **Drive:** run recipes against the live app. `verify all` drives every feature.
- **Run's environment:** the backend stack, emulator, Metro and app this skill starts for
  itself, from `verify up` to `verify down`. A drive of several features adds more, so that it
  drives several features at once.
- **Summary line:** the one line `verify` prints per feature: a pass with its time, or the
  step, command and error where it failed.
- **Feature of the change:** the feature whose steps fail before a change and pass after
  it.
- **Recorder:** a subagent that writes the recipes of one area of the app (`RECORDERS.md`).

## Modes

- `/verify-skippit-mobile` (default): [Check a change](#check-a-change).
- `/verify-skippit-mobile full`: drive every feature, repair the failing ones, and record
  what no recipe covers. Follow `FULL.md`.

A request with the same meaning, such as "update the verification map" for `full`, picks the
same mode.

## Check a change

1. Find the feature of the change before you write code. Its steps fail before the change
   and pass after it.
   - **A bug.** Find the one feature that shows it most directly, with `verify list` or by
     searching the recipes for the screen, route or message of the report. Run `verify up`
     and drive that feature by name. It must fail at the step that shows the bug. When it
     passes, no step sees the bug: add that step, to this feature or a new one, and drive it
     until it fails for the reason the report gives.
   - **New or altered behavior.** Write or edit `features/<feature>.sh` for it as
     [Recipes](#recipes) says, as part of the change, like tests. A whole new area can go to
     a recorder: `FULL.md` says how to start one.
   - **A change meant to alter no behavior**, such as a refactor. Make the change, run
     `verify up`, and go on with step 3.
2. Make the change, and loop on the feature of the change alone: after every code change
   run `verify up`, then `verify <feature>` with that feature, and nothing else.
   - `verify up` reuses the run's environment when it is up. JavaScript changes reach the
     app through Metro, and every recipe restarts the app, so they need no rebuild. A change
     to `package.json`, `pnpm-lock.yaml`, `app.config.ts`, `plugins/` or `assets/` makes `verify up`
     build and install a new dev client. Keep the environment up for the whole task.
   - The backend runs from a worktree at the backend's `origin/main` made by the first
     `up`, or at `origin/<branch>` when `VERIFY_BACKEND_REF=<branch>` is set for it. To test
     against a newer backend, run `verify down`, then `verify up`.
   - Make sure the feature of the change saves proof of the new or fixed state to
     `$EVIDENCE/`: a `.png` screenshot of the app, or the backend response or log excerpt.
3. When the feature of the change passes, run `verify affected` once. It drives:
   - the features whose recipe the change edited or added;
   - the features whose `# touches:` line names a file the change edited, or whose
     `# expects:` lines cite such a file.

   It never drives a feature again that passed on this exact code, so the feature of the
   change is not repeated. It also lists the changed files no feature names: when such a
   file changes behavior a feature checks, drive that feature by name and add the file to
   its `# touches:` line.
4. On a failure, open the log only when the summary line is not enough. Classify the
   failure ([When a drive fails](#when-a-drive-fails)), fix it, and loop as in step 2. When
   the failed features pass, run `verify affected` once more.
5. At the end of the task, also after a failure, run `verify down`.

Never run `verify all` to check a change unless the user asks for it.

## Commands

A drive can outlast your command timeout. Run `verify` the way your harness runs
long commands (in the background, or with a long timeout). Wait until it finishes, then read
its output once.

- `verify up` / `verify down`: start the run's first environment or refresh every one it has,
  and remove them all. A failed
  `verify up` prints the end of the launch log and the errors the backend logged meanwhile.
- `verify affected [--dry] [--base <ref>]`: drive the features a change against `origin/main`
  affects (see [Check a change](#check-a-change)); `--dry` only lists them.
- `verify <feature>...`: drive those features on the run's environment.
- `verify all`: drive every feature.
- `verify list`: every feature with its one-line summary.
- `verify lint [feature...]`: check the recipe rules the runner enforces.
- `verify uncovered`: screens (`bin/entrypoints.sh`) that no feature's `# covers:` line names.
- `--deadline SECONDS` per feature (default 180) goes anywhere.
- `--envs N` goes anywhere: a drive uses at most N environments (default 3), each driving the
  next feature of one shared queue. It starts those the run lacks, while 8 GB of memory is
  free for each. A drive of one feature always uses the first environment.
- Every recipe starts from a known app state (`app.sh reset` or `app.sh launch`), never from
  the previous feature's, and drives `adb` without naming a device.

## Recipes

`verify` runs each recipe under `set -euo pipefail` from the repository root, with `bin/` on
`PATH`, after sourcing `bin/env.sh` for the run's values (`API`, `MAIL`, `METRO`,
`PASSWORD`, `PUSH_TOKEN`):

```bash
# Log in with email and password and see your account on the Profile tab.
# touches: src/app/auth/login.tsx src/auth/auth-store.ts
# covers: /auth/login
# expects: an empty form is refused with "Enter your email" (login.tsx: validate) -> Refuse empty form
# expects: a correct login shows the account on Profile (login.tsx: LoginScreen) -> Log in

user=verify-auth-login-1@example.com
account.sh create "$user" user Verify Login > /dev/null

step "Refuse empty form" "Choose Log in with both fields empty; Enter your email shows and no session starts."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Enter your email' > /dev/null
```

`verify lint` checks the format. The rules below are about what goes in it.

### Header

- Line 1 says what the feature lets a user do.
- `# touches:` lists the source files the feature's behavior lives in: screens, components,
  hooks, the API client and auth store when the feature checks them. Write them as
  repository paths. Name files, never folders. Leave out files every feature only passes
  through, such as the root layout.
- `# covers:` lists the screens the recipe drives, comma-separated, written exactly as
  `bin/entrypoints.sh` prints them (such as `/auth/login, /profile`).
- `# expects: <behavior> (<source>) -> <step label>` comes once for every behavior the
  docs, the web app's matching feature or the request state for this feature: what it does,
  its errors, limits and side effects. Join several labels with `, `.
  - A behavior taken from the source code cites its file and function, as
    `<file name>: <function>` (`login.tsx: validate`). `verify affected` drives the feature
    when a change edits a file its lines cite.
  - A behavior that several functions produce cites each, joined with `, `.
- Each behavior gets one line, in the recipe whose step drives it. A recipe that only
  passes through a behavior another recipe drives writes no line for it.
- Write no line for a branch no input can reach. It is dead code, not a behavior. Report it
  as dead code, with what reaches first.
- A behavior no step drives gets `-> not driven: <reason>`. Only two reasons hold:
  - Nothing the run owns could make it happen, even after you extend its stubs, helpers and
    fixtures. The reason names what it would take.
  - It waits on a timer that `PROJECT.md`'s Timers section lists as left undriven. The
    reason names the timer.

  A stub or helper that does not yet return the data, or cannot yet fail on demand, is not
  a reason: it is the project's own tooling, so extend it, or start a listener of the
  feature's own, as `bin/fault-proxy.py` does.
- Take the behaviors from the source, one per line, for every branch some input can reach:
  each field and its validation message, each button and what it does, each state (empty,
  loading, error), each error response, and each side effect (row, mail, stored token).
- Optional lines:
  - `# deadline: <seconds>` when the whole feature needs longer than 180 s.
  - `# known failure: <step label>` for a product defect already reported. Its failure then
    reads `known failure at "<step label>"`.

### Steps

- Write each selector from a dump of the real screen (`ui.sh dump <file>`), and each check
  from one real API response. Never write them from the source alone.
- `step "<label>" "<what it proves>"` comes before each user action. The second argument is
  one sentence with the action and its expected result.
- Every step ends with a check that exits non-zero when the result is wrong: `ui.sh wait`,
  `ui.sh gone`, `test`, `jq -e`, `grep -q` on a saved file. A command that only prints
  proves nothing. Under `set -e`, `! command` never fails: use `test` or `if`.
- Exercise the real user path: tap and type in the app. Check side effects (rows, emails,
  tokens) with `api.sh`, `db.sh` and `mail.sh` next to what the screen shows.
  Administrative setup through the API is fine, but never in place of the user action being
  proved.
- Use stable handles: accessibility labels (`desc=`), visible texts (`text=`). Never raw
  coordinates.
- Save proof to `$EVIDENCE/`: `ui.sh shot "$EVIDENCE/<name>.png"` for the app, or the
  response or log excerpt for the backend. On a failure, `bin/observe.sh` saves the screen,
  its tree and the app's JavaScript log, and `bin/server-errors.sh` saves the backend's and
  Metro's errors since the failing step began to `server-errors.txt`.

### Waits and errors

- Size every wait for a busy machine. Wait for state with `ui.sh wait <selector> <seconds>`
  or `wait_for <seconds> <command...>`, 30 s at most.
- A simple action, such as a save, that takes over 10 s is a finding to report, not a reason
  for a longer wait.
- Only a step that waits for slow work by design waits longer. Put `# slow: <reason>` on
  that line.
- Never wait for a fixed time, and never wait for real time: a timer longer than a few
  seconds is shortened or worked around as `PROJECT.md`'s Timers section says.
- A failure names its cause: the helpers print what they waited for on stderr, and nothing
  discards stderr.

### Data

- Every account or name a recipe creates starts with `verify-<feature>-` (emails at most 50
  characters), so runs never collide. The recipe creates its own data and never relies on
  another feature.
- Accounts stay for the run. A feature that needs a fresh account (registration, password
  changes) adds `${EPOCHSECONDS: -5}` to its email, so it can run again in the same run.
- `cleanup()` removes what the recipe created and restores what it changed (an adb reverse,
  a listener, the device clock). It always runs, after a failure too.

### Size

At most about 15 steps, and a pass in 90 s or less: the runner marks a slower pass `slow`.
Split a bigger or slower feature in two.

## When a drive fails

Record the action, the expected result and its basis (the request, the web app's behavior,
a documented contract), and the actual result. Diagnose before fixing. In the log, each
step's line ends with the time since the recipe began, such as `(at 21s)`. The failure is
one of:

- **Recipe or helper defect:** a command, selector or wait is wrong. Fix it, keep the
  expected behavior, and rerun the feature.
- **Environment defect or missing prerequisite:** create what is missing with the project's
  own APIs or setup, inside the run's environment.
- **Product defect:** the app contradicts supported expected behavior. Fix the code when it
  is part of the task. Otherwise report it, leave the recipe failing, and add
  `# known failure: <step label>` to its header.
- **Uncertain expectation:** report what you saw and the decision that is missing. Never
  rewrite an expectation just to pass.

A summary line with `server errors:` means the backend or Metro failed while the step ran.
Read that file before the recipe.

If the app works and the recipe fails, the recipe is broken. A feature that fails in one
drive and passes in another on the same code has a wait sized for an idle machine or
depends on state another feature leaves: find it and fix it.

When `doctor.sh` fails after a feature, its environment takes no other feature. When none is
left, the runner names the features it did not drive. Fix the environment, or run `verify down` and `verify up`, then rerun what did not run.

## Isolation

Follow `PROJECT.md`'s Isolation section. Verification never touches what the developer uses:
their running services, data, checkouts, devices and configuration. Never attach to, change,
reset or stop anything the run did not create. An occupied resource the run needs is a
blocker.

## Report

Start from the summary lines.

- Name each drive by its command and its number of features, such as "`verify affected`,
  5 features". Only `verify all` drives every feature, so call no other drive full.
- Give one line per driven feature: **pass**, **fail** (with the step and the failure kind),
  or **blocked** (with what was tried). For the feature of the change, name the step that
  failed before the change.
- List every `# expects:` line the change left marked not driven, with its reason.
- List the dead code you found, and what you left because it existed before the change.
- For the feature of the change, embed the `.png` screenshot(s) showing the new or fixed
  state (`![caption](/abs/path/to/file.png)`), or quote a short backend response or log
  excerpt. Check that every embedded or linked evidence file exists after `verify down`.
- Report a failed `verify down` separately: a passing feature does not mean cleanup
  succeeded.
