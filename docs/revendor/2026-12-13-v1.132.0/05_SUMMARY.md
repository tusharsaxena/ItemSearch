# Summary: LibKa0s v1.131.1 -> v1.132.0

- **Tag:** v1.131.1 -> v1.132.0 (a local tag, pushed at the run's finalize). The base is the CLAUDE.md
  provenance line (3a), agreeing with the last payload commit `01af857`. Minors moved: OptionsTabs
  18 -> 19, OptionsComposeMaster 2 -> 3, WidgetsHeader 4 -> 5, WidgetsFramePick new at 1, SkinEUI 4 -> 5,
  Sim 8 -> 9, Perf 18 -> 19; kit revision 74 -> 75 (`real_name.lua` new). No skew after the whole-folder
  copy.
- **Step 0 and span:** this addon `ok`. v1.131.1 was vendored (`01af857`) with no bundle, so the span
  bundle `docs/revendor/2026-12-13-v1.131.1-v1.131.1/` (one tag) is written beside this one.
- **Delivered on the copy (class A):** Perf 19's `client:` line and the Forever `who:` identity in every
  capture (smoke DIAG-4); OptionsComposeMaster 3 and SkinEUI 5 are inert here.
- **Contract blockers (3g):** none. Nothing to re-pin: the loader reads `LibKa0s.xml`, and no suite pins a
  minor, the kit revision, the Lock frame sentence or a Perf context line.
- **Icons:** the `LibKa0s icons:` line kept (28 names); no provenance split. The prune removed the
  undeclared catalog art and the 362 files of the undeclared `media/sounds/callout` pack; the committed
  tree under `libs/LibKa0s/media` is unchanged. README credits unchanged; no README provenance line; no
  dead stub mirror.
- **Refresh files:** none.
- **Adopted:** B1, kit 75's real-name check over test mode (RV-IS, commit 2). Nothing in test mode draws
  the player (no `UnitName`, `UnitFullName`, `GetRealmName`, `GetNormalizedRealmName`, `CharacterKey` or
  `RealmKey` read anywhere in the addon's own code, and the canned set has no player row), so there is no
  label to swap for `Sim.SampleYouAs`; the guarded case keeps it that way (smoke WINDOW-9).
- **LibKa0s#135 rows:** IS-SD-1, IS-SD-2 and IS-SD-3 finished (RV-IS, commit 3); each was partly done by
  SD-FIN-07 (`be8ab92`), see `03_DECISIONS.md`.
- **Declined:** B3, the minimize mark and `W.Fold` (not now: the window has no minimized state); C1,
  LibKa0s-Sim-1.0 (settled). No issue filed: the run makes no GitHub writes.
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`;
  `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`): after the copy,
  luacheck 0/0 in 105 files and 552 passed, 0 failed, 1 skipped (553 total); after the adoption and the
  #135 rows, luacheck 0/0 and 553 passed, 0 failed, 1 skipped (554 total), the count `docs/test-cases.md`
  states. No file outside `libs/`, `tests/_kit/` and the frozen stores is over the 1500-line cap.
