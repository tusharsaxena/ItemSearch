# Summary: LibKa0s v1.129.0 -> v1.130.0

- **Tag:** v1.129.0 -> v1.130.0. The base is the CLAUDE.md provenance line (3a), agreeing with the last payload
  commit `71210c6`. Eleven files moved a minor (`01_DELTA.md`, 3c): Options 41 with OptionsWidgets 48,
  OptionsFlow 4, OptionsHeader 2, OptionsCompose 22 and OptionsComposeMaster 2; WaypointArrow 4; Callout 8;
  Sim 8, SimPanel 13, SimPanelRender 6. None is behind the tag after the copy. Kit revision 72 -> 73, moved
  in the same commit.
- **Step 0 and span:** all 21 roster addons `ok`; no correction owed here. No unrecorded vendored tag (3h), so
  no span bundle.
- **Delivered on the copy (class A):** Reset all settings now ends test mode (OptionsComposeMaster 2, LG-03;
  through v1.129.0 it left it on, against options-ui-§15); the stray-row report (OptionsFlow 4, 0 strays
  here); the prose gate skipping `docs/seed-research/`, `docs/test-sim/` and `docs/settings-rework/` (kit
  73, one new kit self-test case); the kit's exposed secret helpers.
- **Contract blockers (3g), both fixed in the copy commit `ffcc7e9`:**
  1. OptionsComposeMaster 2's `default = false` on the composed Test mode row (Options document v41, *Reset
     all settings ends test mode (`LG-03`)*, against v40's `testModePath` bullet): the bound set at
     `settings/General.lua` takes a value, so the host was right; the case at `tests/test_test_mode.lua`
     that expected the re-armed picker's close to hand test mode back on was re-stated to expect off.
  2. Options 41's `O.RefuseInCombat` (Options document v41, *The instance surface*, O41): the kit's
     surface-parity case went red on the library-absent stub; `settings/OptionsSetup.lua`'s stub gains
     `H.RefuseInCombat = function() return false end`.
- **Icons:** the `LibKa0s icons:` line kept (28 names); no provenance split. The prune kept 33 files and
  removed the rest of the whole-catalog copy: 209 Open Iconic, 1423 Phosphor and 4177 Game-icons TGAs, with
  the undeclared sound packs (no `LibKa0s sounds:` line). `media/` did not change in this range, so the
  committed tree's icons are unchanged. README credits unchanged; no dead stub mirror.
- **Refresh files:** none.
- **Adopted:**
  - C3, `O.RefuseInCombat` on the Reset all settings press and `OnAccept` (options-ui-§2, anti-pattern #132):
    `579023e`.
  - C1, a *Reset all settings ends test mode* case (G-11): `87d693d`.
  - C2, `docs/settings-rework/` named in the Documentation map's frozen-store sentence (G-23): the commit
    carrying this summary.
- **Declined (no GitHub writes in this run; none tracked as a side finding, each a surface this addon does not
  reach):** C4 WaypointArrow `sampleStrip` (no `ShowSample` call; G-20 says no follow-up), C5 OptionsCompose
  `needs` (no composed group), C6 `PageHeader{ layout }` and `Section{ parent }` (no band, no bespoke editor),
  C7 `T.installSecretValue` (optional cleanup, nothing to restore). G-14 and G-34 are standard rulings this
  addon already meets.
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`; `KA0S_KIT_CLIENT=forever
  ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`, the Forever profile being this addon's only one):
  - copy commit: luacheck 0/0 in 105 files; 547 passed, 0 failed, 1 skipped (the kit's declared diagnostics
    opt-out case).
  - C3: 0/0; 548 passed, 0 failed, 1 skipped. The new case was red with the two refusals removed.
  - C1: 0/0; 549 passed, 0 failed, 1 skipped. The new case, and the re-stated reset case, are red with
    v1.129.0's `OptionsComposeMaster.lua` in a scratch copy.
  - C2: 0/0; 549 passed, 0 failed, 1 skipped.
  `docs/test-cases.md` regenerated and the README badge moved at each count change (546 -> 547 -> 548 -> 549).
  No file outside `libs/` and `tests/_kit/` is over the 1500-line cap.
