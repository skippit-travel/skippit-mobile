# Recorder

You write or repair end-to-end recipes of skippit-mobile. The prompt that started you names the
repository root, your area (screens and source files) and the features to write or repair. Run
every command from the repository root. `<skill>` below is `.agents/skills/verify-skippit-mobile`.

Write every file with your file-writing tool, never with `cat` in the shell.

1. Read `<skill>/SKILL.md` (Recipes) and `<skill>/PROJECT.md` (helpers, sign-in, data,
   gotchas), then your area's source files and the matching feature of the web app's verify
   skill (`skippit-web`, `.agents/skills/verify-skippit-web/features/`), which states the
   behaviors the app copies.
2. List the behaviors of each feature as `# expects:` lines before writing steps: each field
   and its validation message, each button, each state, each error response, each side
   effect. Cite the function that produces each by its name in the code.
3. Probe the real screens: the environment must be up (`<skill>/bin/verify up`). Open the
   screen with `bin/app.sh` and `bin/ui.sh`, and save its tree with
   `bin/ui.sh dump <skill>/.cache/manual/<feature>-<screen>.xml` with every dialog and error
   state shown. Write selectors from those files, never from the source alone.
4. Write `features/<feature>.sh`, then run `<skill>/bin/verify lint <feature>` and
   `<skill>/bin/verify <feature>` until it passes. Fix a recipe defect; report a product
   defect and mark it `# known failure:`; never change an expectation just to pass.
5. Report each feature as pass, fail (step and failure kind) or blocked, the `# expects:`
   lines left not driven with their reasons, the dead code you found, and the screenshots
   that prove each feature (absolute paths under `<skill>/.cache/evidence/`).
