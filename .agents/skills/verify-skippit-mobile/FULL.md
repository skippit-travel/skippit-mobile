# Full mode and recorders

Read this file for `/verify-skippit-mobile full`, and before you start a recorder. It builds on
`SKILL.md` in this folder: `verify`, the paths, and the Header and Done rules are the ones that
file gives.

## Full

1. Run `verify up`, then `verify all`. Then run `verify uncovered`, and check each
   not-driven reason in the recipes against the Header rules.
2. Group the failing features and the uncovered screens into areas: a screen or a few that
   share setup (for example the auth screens, the profile and settings screens, search).
   Start one recorder per area ([Recorders](#recorders)), at most three features each. In
   each area:
   - a failing recipe is repaired, or its product defect marked `# known failure:`;
   - an uncovered screen gets a feature, or a step in the feature it belongs to;
   - an `# expects:` line whose not-driven reason does not hold gets a step.
3. Recorders share the run's first environment, so they never drive at the same time: they
   write and probe one after the other, or you drive their recipes for them. Give each recorder the
   environment only while it records.
4. When every recorder is back, run `verify all` once more as the final proof: a new or
   repaired recipe is done only when it passes there. Send a failure back to its recorder.
   Then run `verify uncovered`: nothing is left uncovered.
5. Run `verify down`, commit, and report the features added, the features repaired, the
   expectations that now have a step, each product defect, and the dead code the recorders
   found.

## Recorders

A recorder is a subagent of type `verify-recorder` (or a general-purpose one) that writes or
repairs the recipes of one area. Its prompt names the repository root, this skill's folder,
the area's screens and source files, the features to write or repair, and whether the
environment is up for it. `RECORDERS.md` holds its steps.
