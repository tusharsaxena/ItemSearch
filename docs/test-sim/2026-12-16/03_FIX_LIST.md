# Test and sim mode re-look 2026-12-16: fix list

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. Rows are ranked by priority; matrix cells refer to
`02_COVERAGE.md`. The only client is Forever. Item Search has no simulator (R7), so every fix is test-mode data, a
suite case, a smoke row or a doc line.

## Owner approval

The owner's request for this run, given in the conversation that launched it: "update test/sim mode data (we'll
be releasing changes soon) for all addons that support it". The run applies it as: every P1 row, and every P2 or
P3 row that closes a gap on a feature changed since `2.0.0-release` (test-mode data, a held state word, a scenario
or step, a characterization case, a smoke row, a doc line), is **APPROVED**. Rows only about older, unchanged
features are **DEFERRED** for the owner. No question was put to the owner in this stage; Claude's calls are
listed at the end.

| Row | Priority | Feature | Decision |
|---|---|---|---|
| TS-1 | P3 | FF-2, the window fade (test mode's edges) | APPROVED |
| TS-2 | P3 | R8B-GRIP, the locked grip (test mode's expand) | APPROVED |
| TS-3 | P3 | FF-2, R8B-GRIP (docs) | APPROVED |
| TS-4 | P2 | older (quest status `ready`), carried from 2026-12-14 TS-7 | DEFERRED |
| TS-5 | P2 | older (the verdict's gear and collectible parts), carried from 2026-12-09 TS-8 | DEFERRED |

## P1: wrong or unsafe

None. Test mode's show and hide go through the window's own fader; the off edge clears the canned set and the
strip in the call that starts the fade-out, so nothing canned shows unmarked; the folded window's marker is the
fold's own (FF-3); no data set feeds a field no renderer reads; the canned set's ids are current (WINDOW-15 read
Wanted Notice in game).

## P2: a player-visible gap

None on a feature changed since `2.0.0-release`. The 2026-12-14 run closed IS-9's and IS-7's gaps, and FF-2,
FF-3 and R8B-GRIP draw on the real window, so test mode shows each without new data.

## P3: depth

### TS-1. Test mode's edges through the live fade

- **Closes:** D-1, D-2 (pinned through test mode), D-3, D-4, D-5.
- **Gap:** test mode opens a closed window and closes the one it opened (its switch, combat start) through
  `NS.Window.Show` / `NS.Window.Hide` -> `ISW.Open` / `ISW.Close` -> the fader (`core/ItemSearch.lua:107-128`,
  `modules/Window.lua:37-47`). The kit runs fades instant (kit 76), so `tests/test_test_mode.lua:79, 122` cannot see
  a fade, and the fade suite never turns test mode on. Nothing would notice test mode's open or close bypassing
  the fader, the canned rows or the strip outliving the start of a fade-out (canned data on screen unmarked for
  the fade's length: preview-mode, *A test mode MUST say so on the display*), or `openedForTest` reading the frame
  rather than the logical state.
- **Fix kind:** suite-only case and a smoke row.
- **Files:** `tests/test_item_search_fade.lua` (it has the `live` helper).
- **Pinned by:** *fade: test mode opens the window through the fader, and its end fades out the window it opened
  with nothing canned on it*. Under `live`: with the window closed, `NS.ToggleTestMode()` -> `W.FadeIsFading(f) ==
  "in"`, the strip shown, `ISW.ShownItem() == TM.FIRST`; `NS.ToggleTestMode()` again -> `"out"`, `f:IsShown()` still
  true, the strip hidden and `ISW.ShownItem() == nil` while it fades; `W.FadeStep(1)` -> hidden. Then on again,
  `W.FadeStep(1)`, `NS.ToggleTestMode()` off, `W.FadeStep(0.05)`, `NS.ToggleTestMode()` on during the fade-out ->
  the fade reverses (`"in"`, never hidden) and the canned set shows (D-5). Then the combat edge: on, fire
  `PLAYER_REGEN_DISABLED` -> test mode off, the window fading out or hidden, no error, nothing canned (D-4).
  - `-- red under:` test mode's end hiding the window with a bare `Hide` (no fade-out: `FadeIsFading` nil), or the
    canned item still shown once the fade-out starts. It passes on today's code: the case pins behavior the
    standard now requires (testing-§13, a characterization case), and its comment says so.
- **Smoke:** new **WINDOW-24** (Result blank): General → Window, Fade-out duration 1 s. With the window closed,
  `/is test` -> the window fades in on Linen Cloth under the amber strip. `/is test` -> the strip and the sample
  items are gone at once and the empty window fades out over a second; no sample item is ever on screen without
  the strip. `/is test` twice quickly -> the fade-out reverses and the sample items come back under the strip.
  With test mode on, enter combat -> the window fades out, no error line. Put Fade-out back to 0.2 s.
- **Test churn:** none; a new case in an existing file.
- **Clients:** Forever.

### TS-2. Test mode turned on over a folded, locked window

- **Closes:** G-5.
- **Gap:** test mode expands a folded window through `ShowTestSet` -> `ShowItem` -> `expand`
  (`modules/ItemSearchWindow.lua:1134-1146, 1204`), a different route from the minimize mark that
  `tests/test_item_search_grip_lock.lua:496` covers. WidgetsHeader 7 keeps a locked grip hidden on any expand of
  a fold that passes no `gripShown`, and nothing pins that this route is one of them. The R8B ruling asked for
  every window and route to be checked.
- **Fix kind:** suite-only case and a smoke step.
- **Files:** `tests/test_item_search_grip_lock.lua`.
- **Pinned by:** *item search grip lock: test mode turned on over a folded, locked window expands it with no
  grip*. Lock, fold, `NS.ToggleTestMode()` -> not folded, the strip shown, `f.resizeGrip:IsShown()` false, a press
  refused; test mode off, unlock -> the grip back.
  - `-- red under:` an expand route that shows the grip back (a fold built with `gripShown = true`, or a
    `ShowItem` that calls `grip:Show()`). It passes on today's code, as the 2026-12-14 TS-5 case did.
- **Smoke:** WINDOW-23 (Result blank, so no sign-off is lost) gains a step (5): lock the window, fold it, `/is
  test` -> it expands on the sample items under the strip with no corner grip; `/is test`, unlock -> the grip.
- **Test churn:** none.
- **Clients:** Forever.

### TS-3. Docs that follow

- **Fix kind:** doc.
  - The header of `modules/TestMode.lua`, *THE SWITCH*: turning it on opens the window **through its fade**, and
    turning it off clears the canned set and the strip before the window it opened fades out.
  - `docs/testing.md`'s `test_item_search_fade` and `test_item_search_grip_lock` rows (lines 45, 46).
  - `docs/smoke-tests.md`: WINDOW-24, WINDOW-23's step (5), and the *Pending sign-off* table's rows for both.
  - `docs/test-cases.md` and the README Tests badge, regenerated when the case count moves (591 -> 593).
  - `docs/test-sim/` is already registered in `docs/ARCHITECTURE.md`'s Documentation map; nothing to add.

## Deferred (older, unchanged features: the owner's later call)

### TS-4. A quest ready to turn in (carried from 2026-12-14 TS-7)

- **Gap:** the `ready` state (in your log and ready to turn in, sorted first in its tier, its own mark) is never
  drawn in test mode: the canned `QUEST_STATE` holds `log`, `todo` and `done` only. `K:test_item_search_tip`.
- **Why deferred:** the quest states predate `2.0.0-release` (R4-DW-09) and did not change in this release.
- **Would be:** data, one more canned quest state on an existing item; a WINDOW row.

### TS-5. The gear and collectible parts of the verdict (carried from 2026-12-09 TS-8)

- A test-mode stand-in for the verdict engine's judge would shadow a library answer; `K`
  (`tests/test_item_search_verdict.lua`) and `M:IS-13` cover both with live items. The reason stands, and the
  verdict did not change in this release.

## Trade-offs, and the choice made

- **One data set against many states.** No data change and no state word: the three features draw on the real
  window, so the canned set already shows them. The fixes are cases and smoke steps on test mode's edges.
- **Overflow without noise.** Not in play; no fix touches the list.
- **Determinism.** The canned set is unchanged and static. The new cases step the fade with `W.FadeStep` and put
  the kit's instant mode back (`live`), so no other case sees a live fade.
- **A scenario against a suite case.** No scenario exists (R7); the edges are cases plus smoke steps.
- **Test churn.** Two new cases; no existing case or signed-off smoke row moves. WINDOW-23's Result is blank, so
  extending it loses no sign-off; WINDOW-18 to WINDOW-21 and WINDOW-14 are signed off, so the fade-through-test-mode
  check is a new row (WINDOW-24) rather than an edit to them.

## Side findings (reported, left alone)

- **The sample tooltip stays up when the window folds** (carried from 2026-12-14). `onFold` hides the grid's tip
  only (`ISG.HideTip()`, `modules/ItemSearchWindow.lua:743`), so folding in test mode leaves the sample tooltip
  beside a title bar with no body. It carries its own test-data line, so no marker is missing. A render question
  for `/dev-copilot:review` or the owner.
- **The sample tooltip does not fade.** Turning test mode on over a closed window puts the sample tooltip up at
  full strength beside a window that is still fading in, and the off edge takes it down at once while the window
  fades out. The library leaves tooltips out of the fade by design (LibKa0s v1.134.0 CHANGELOG, *Left out*), so it
  is compliant; noted so the owner is not surprised in WINDOW-24.
- **The *Pending sign-off* table in `docs/smoke-tests.md` is stale.** It still lists WINDOW-3, WINDOW-10 to
  WINDOW-22, IS-42 to IS-48, PANEL-4, DIAG-5 and DIAG-6 as owed, though each row now reads *pass (owner-marked
  2026-12-16)* (`66535e6`). A doc-sync item, not a coverage gap; TS-3 touches only its own rows.

## Upstream items

None. The fader, the fold's marker, the grip lock and the test strip are the library's, and none showed a gap in
this re-look: the strip follows its host's fade, the marker repaints on a skin switch, and the fold keeps a locked
grip hidden on every expand by contract (WidgetsHeader 7).

## Open decisions, decided by Claude (no owner question in this stage)

- **No data change.** The post-2026-12-14 features need none; the canned set stays at twelve items, `TMODE.FIRST`
  Linen Cloth.
- **Cases, not a state word,** for the edges: a held state cannot show a transition.
- **Where the cases go:** TS-1 in `tests/test_item_search_fade.lua` (its `live` helper), TS-2 in
  `tests/test_item_search_grip_lock.lua` (its `press` helper).
- **Smoke IDs:** WINDOW-24 for TS-1 (new, because WINDOW-18 to WINDOW-21 are signed off); TS-2 extends WINDOW-23,
  whose Result is blank.
- **The two deferred rows stay deferred:** both are about features that did not change since `2.0.0-release`.
- **No simulator.** The owner's request names sim mode; Item Search has none under R7, and building one is a
  design change this re-look does not propose.
