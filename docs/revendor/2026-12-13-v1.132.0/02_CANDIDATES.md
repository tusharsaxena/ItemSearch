# Candidates: LibKa0s v1.131.1 -> v1.132.0

Sources, in the command's order: `git -C ../LibKa0s log --oneline v1.131.1..v1.132.0` (ten commits), the
`## v1.132.0 — 2026-12-13` block of the tag's `CHANGELOG.md`, and the API documents of the majors whose
minor moved: `docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.8.13.3.1.2.5.2-docs.md`,
`docs/api/Widgets/version-32.4.7.19.3.8.8.8.5.2.3.1-docs.md`,
`docs/api/Skin/version-19.1.28.11.20.19.2.1.21.1.5.10-docs.md`, `docs/api/Perf/version-19.1.1.14-docs.md`,
`docs/api/Sim/version-9.3.13.7-docs.md` and `docs/api/testkit/version-75-docs.md`. 3g found no blocker
(`01_DELTA.md`).

## A. Delivered on the copy (no host change)

- **Perf 19, the capture's client** (CHANGELOG `### A perf capture names its client, and on WoW Forever
  its whole player (LK-136)`): every capture records `context.client` and the report leads with a
  `client:` line; on WoW Forever the `who:` line names the full regional name and the realm's ruleset.
  Item Search has a Perf probe (`core/PerfSetup.lua`), so this reaches it with no change. Smoke DIAG-4.
- **OptionsComposeMaster 3, the Lock frame sentence** (LK-135): inert here, no `lockIsPreview` row.
- **SkinEUI 5** (LK-EUI): inert here, no `S.Checkbox(cb, { borderInset })` call.

## B. Host change required

- **Kit revision 75, `T.assertNoRealName`** (CHANGELOG `### The sample "you"` (LK-138); kit document
  `docs/api/testkit/version-75-docs.md`). The run's brief (item RV-IS, step 4) asks every addon to grep its
  test and sim paths for the player's name readers. Item Search's own code calls none of `UnitName`,
  `UnitFullName`, `GetRealmName`, `GetNormalizedRealmName`, `CharacterKey` or `RealmKey`
  (`grep -rn` over `core/ modules/ settings/ defaults/` prints only `Compat.UnitGUID` for the merchant's npc
  id), and test mode's canned set (`modules/TestMode.lua`) has no player row. Nothing draws the player, so
  there is no label to swap for `Sim.SampleYouAs`. Files: `tests/test_test_mode.lua`. Recommendation:
  adopt the check alone, as one guarded case over test mode turning on, so a later canned row that names
  the player goes red. Blast radius: additive (one test).
- **OptionsTabs 19 `muted`**: no tab here has a switched-off section. Not a candidate for this addon.
- **WidgetsHeader 5 `spec.minimize` / `W.Fold`**: the Item Search window is a search window the player
  opens and closes; it has no minimized state today. The standalone-windows rule and per-addon HUD rollout
  are separate follow-up issues upstream (m1-adoption-notes.md). Not adopted in this run.
- **WidgetsFramePick 1**: Item Search anchors nothing to another addon's frame. Not a candidate.

## C. Whole-module adoption

- **LibKa0s-Sim-1.0** (moved to minor 9, not consumed): settled. Item Search has no simulator; its
  `settings/General.lua:48` records that the window is opened by the player and never shown by a combat
  state, so there is nothing to simulate. Minor 9's sample people change no premise behind that.
