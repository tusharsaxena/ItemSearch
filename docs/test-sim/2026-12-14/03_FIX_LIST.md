# Test and sim mode re-look 2026-12-14: fix list

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. Rows are ranked by priority; matrix cells refer to
`02_COVERAGE.md`. The only client is Forever. Item Search has no simulator (R7), so every fix is test-mode data,
a suite case, a smoke row or a doc line.

## Owner approval

The owner's instruction for this run, given in the conversation that launched it: "add test mode/sim mode data
for all the new features you added - e.g. in AbsorbTracker, should add sim mode data for the new heal absorbs".
The run applies it as: every P1 row, and every P2 or P3 row that closes a gap on a feature the 2026-12-13 issue
batch added (IS-9, IS-7, MIN-IS), is **APPROVED**. Rows about older features are **DEFERRED** for the owner to
choose later. No question was put to the owner in this stage; Claude's calls are listed at the end.

| Row | Priority | Feature | Decision |
|---|---|---|---|
| TS-1 | P2 | IS-9 | APPROVED |
| TS-2 | P2 | IS-9 | APPROVED |
| TS-3 | P3 | IS-7 | APPROVED |
| TS-4 | P3 | IS-9 | APPROVED |
| TS-5 | P3 | MIN-IS | APPROVED |
| TS-6 | P3 | all three | APPROVED |
| TS-7 | P2 | older (quest status) | DEFERRED |
| TS-8 | P2 | older (verdict), carried over | DEFERRED |

## P1: wrong or unsafe

None. The folded window keeps its marker (`b995bac`); the strip, the block's test-data line and the canned
quest states keep every canned fact off the client; no step or data set feeds a field no renderer reads.

## P2: a player-visible gap

### TS-1. A quest item tied to no quest, in test mode

- **Closes:** Q-6, Q-7, H-7.
- **Gap:** IS-9's unknown-quest line (`modules/ItemSearchTip.lua:702-706`) and the window's unknown row
  (`modules/ItemSearchCells.lua:510-515, 587`) draw only for an item the client calls a quest item (class 12 or
  bind type 4, `IS.IsQuestItem`). No canned item is either (`modules/TestMode.lua:45-57`), so test mode never
  shows the owner's ruled line, and the window's row is covered by nothing at all.
- **Fix kind:** data.
  - A twelfth canned item: **Wanted Notice (221314)**, `classID = 12`, quality 1, the item IS-44 already reads
    on Forever as a quest item ForeverDB ties to no quest.
  - No entry in `QUESTS_FOR`, `REWARD_FROM` or `STARTS`.
  - One invented drop, so the tooltip has a section above Quests as IS-44's live item does: a new
    `Sample Forge Sentry` (990007, rank 0).
  - `CLIENT[221314] = { sellPrice = 0, bindType = 4, stackCount = 1 }` and a `HELD` count, so the verdict and the
    panel read canned facts, never the client's.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** `tests/test_test_mode.lua`, *test mode: a canned quest item tied to no quest reads Quest item
  (quest unknown) in the block and the Quests tab (IS-9)*. It asserts the block's Quests heading is followed by
  the muted unknown line, and `W.SelectTab("quests")` after `W.ShowItem(221314)` shows one row with
  `unknown = true`.
  - `-- red under:` no canned item of class 12 or bind type 4 with no quest.
- **Smoke:** new **WINDOW-15** (Result blank): `/is test`, click Wanted Notice → its icon and name draw (never a
  blank icon: the currency check on 221314); the Quests tab has one *Quest item (quest unknown)* row; hover its
  header icon → the tooltip's Quests section, with its heading icon, has the one muted line.
- **Test churn:** the set grows from eleven to twelve. `#TM.ITEMS`-driven cases hold. WINDOW-3's text names
  *eleven sample items* and is signed off (owner-marked 2026-12-10); its count changes, so its Result is
  cleared and it owes a new run.
- **Clients:** Forever.

### TS-2. A completed quest on a relation line

- **Closes:** Q-11, Q-12.
- **Gap:** IS-9 made *Hide completed quests* apply to every relation line (`modules/ItemSearchTip.lua:700`), and
  the window shows a `done` row with *Completed* (`modules/ItemSearchCells.lua:491`). No canned quest is `done`
  (`modules/TestMode.lua:142-145`), so neither the hidden line nor the *Completed* row is ever drawn in test
  mode.
- **Fix kind:** data (a canned quest state).
  - Tigerseye (818) gains two invented quests: one it is **used in**, `todo` (`Sample`-free quest title, as the
    other canned quests), and one it is the **reward from**, `done`.
  - Both quests go in `QUESTS` with a giver, and both ids in `QUEST_STATE`, so `questState` never asks the client
    about an invented id (`02_COVERAGE.md`, the invented-id row).
  - With the defaults the tooltip shows the *Used in quest* line and hides the *Reward from* one; with *Hide
    completed quests* off it shows both, the completed one last. The window's Quests tab shows both, the reward
    row reading *Completed*.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: a completed Reward from line hides under Hide completed quests and shows with it
  off; the Quests tab reads Completed (IS-9)*.
  - `-- red under:` no canned quest in state `done`.
- **Smoke:** new **WINDOW-16** (Result blank): `/is test`, hover Tigerseye's header icon → one *Used in quest*
  line and no *Reward from*; Settings → Item Search → *Hide completed quests* off → the *Reward from* line shows,
  last, with the completed mark; the Quests tab lists both, the reward row *Completed*.
- **Test churn:** none: no case pins Tigerseye's quests or its badge word (TS-2 of 2026-12-09 pins five other
  items).
- **Clients:** Forever.

## P3: depth

### TS-3. One canned item with every section, so one hover shows all six heading icons

- **Closes:** H-2.
- **Gap:** each heading's icon is drawn in test mode, but on five different items; the sample tooltip
  (Linen Cloth) shows two. A player who picks icons (IS-7) cannot judge the six together.
- **Fix kind:** data. Tigerseye already has Drops from, Gathered from (Mithril Deposit) and Crafting (a reagent in
  the shipped Forever table); TS-2 gives it Quests. It gains:
  - **Sold by:** the both-sides vendor `Sample Grocer` (990011), with a `PRICES` entry, so no faction case moves.
  - **Skinned from:** one invented beast, `Sample Crag Basilisk` (990023).
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: one canned item ties to all six sections: its block draws six headings, each with its
  icon (IS-7)*. It asserts six heading lines for 818, each starting with the `|T…|t` escape of its section's
  shipped icon (`C.ITEM_SEARCH.HEAD_ICONS`), and that the window shows all six tabs for it.
  - `-- red under:` no canned item with all six sections.
- **Smoke:** new **WINDOW-17** (Result blank): pick an icon for two sections (one a tinted glyph), `/is test`,
  hover Tigerseye's header icon → six headings, each with its icon, the two picks among them; click through its
  six tabs → each section header carries the same icon.
- **Depends on:** TS-2 (the Quests section).
- **Clients:** Forever.

### TS-4. A quest tied twice, in test mode

- **Closes:** Q-5.
- **Gap:** the precedence (one line, the relation first in `IS.RELATIONS`) is covered only by suites with
  invented facts (`tests/test_item_search_tip.lua:448`, `tests/test_item_search.lua:563`).
- **Fix kind:** data. Tough Jerky (117) becomes also the **reward** of the quest it already drops for (990206,
  *Rations for the Watch*): `REWARD_FROM[117]`. The block and the tab then show one *Drop for quest* line for
  that quest, never a second *Reward from*. The verdict reads `startsQuest` and the objectives, not `rewardFrom`
  (`modules/ItemSearchVerdict.lua:168, 289`), so Tough Jerky's Hold is unchanged.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: Tough Jerky drops for and is the reward of one quest: one line, Drop for quest
  (IS-9)*. It asserts `facts.rewardFrom` has 990206 and the block has one line naming *Rations for the Watch*,
  labeled *Drop for quest:*.
  - `-- red under:` no canned item tied to one quest twice.
- **Smoke:** IS-43 (Result blank, so no sign-off is lost) gains: Tough Jerky → one *Drop for quest* row for
  Rations for the Watch and no *Reward from* row.
- **Test churn:** `tests/test_test_mode.lua:313`'s Tough Jerky check holds (it asserts the label is present).
- **Clients:** Forever.

### TS-5. Test mode turned on over a folded window

- **Closes:** F-5, F-6 (pinned).
- **Gap:** turning test mode on expands a folded window through `ISW.ShowTestSet` -> `ISW.ShowItem` -> `expand`
  (`modules/ItemSearchWindow.lua:1104-1116, 1175`). Nothing pins it: `tests/test_item_search_fold.lua:224` starts
  expanded and `:190` runs outside test mode, and WINDOW-14 starts expanded.
- **Fix kind:** a suite-only case and a smoke step.
- **Pinned by:** `tests/test_item_search_fold.lua`, *item search fold: test mode turned on over a folded window
  expands it on the canned set under the strip*. Fold, `NS.ToggleTestMode()`, then assert not folded, the strip
  shown, the title bare and the first canned item shown.
  - `-- red under:` `ShowTestSet` showing the item without expanding. It passes before any change; the case pins
    today's behavior, as TS-9 and TS-13 of 2026-12-09 did.
- **Smoke:** WINDOW-14 (Result blank) gains: fold the window with test mode off, `/is test` → the window expands
  on the sample items under the strip; and the same through the skin picker's preview.
- **Clients:** Forever.

### TS-6. Docs that follow the data

- **Fix kind:** doc.
  - The header of `modules/TestMode.lua` (*WHAT IT COVERS*: twelve items, the unknown-quest item, the `done`
    quest, the six-section item, the quest tied twice) and its `TMODE.ITEMS` comment (*Eleven*).
  - `README.md:93` (*eleven sample items*).
  - `docs/smoke-tests.md`: WINDOW-3's count, WINDOW-15 to WINDOW-17, the IS-43 and WINDOW-14 lines, and the
    pending-runs table at the end.
  - `docs/testing.md:48`, `test_test_mode`'s row, and the fold suite's row.
  - `docs/test-cases.md` and the README badge, regenerated when the case count moves.
  - `docs/test-sim/` is already registered (`docs/ARCHITECTURE.md:256-260`); nothing to add.

## Deferred (older features, the owner's later call)

### TS-7. A quest ready to turn in

- **Gap:** the `ready` state (in your log and ready to turn in, sorted first in its tier, its own mark) is never
  drawn in test mode: `QUEST_STATE` holds only `log` and `todo`. `K:test_item_search_tip:641`.
- **Why deferred:** the quest states predate the batch (R4-DW-09); the owner ruled that older features wait.
- **Would be:** data, one more canned quest state; a WINDOW row line.

### TS-8. The gear and collectible parts of the verdict (carried over)

- From `docs/test-sim/2026-12-09/03_FIX_LIST.md` TS-8, deferred in its `04_PLAN.md`: a test-mode stand-in for
  the verdict engine's judge would shadow a library answer; `K` (`tests/test_item_search_verdict.lua`) and
  `M:IS-13` cover both with live items. The reason stands.

## Trade-offs, and the choice made

- **One data set against many states.** No state word: each new state is one canned item (or one canned quest
  state) the player clicks in Matches, as the 2026-12-09 bundle chose. `TMODE.FIRST` stays Linen Cloth, so the
  default view and WINDOW-3's signed-off opening are unchanged; the six-heading view is a hover on Tigerseye.
- **Overflow without noise.** Twelve items against the list's five rows still scroll at the default size; no
  fix is about overflow.
- **Determinism.** Every addition is a static table row; nothing reads `math.random`.
- **A scenario against a suite case.** No scenario exists (R7). The fold path (TS-5) is a case plus a smoke step,
  because it needs no data.
- **Test churn.** WINDOW-3 loses its sign-off for the count (TS-1). Cases keyed on `#TM.ITEMS` hold;
  `tests/test_test_mode.lua:313` holds; no case pins Tigerseye.
- **Tigerseye carries every section.** Basilisks are not skinned for gems in the game, and the vendor and quests
  are invented. The set is plainly invented already (`Sample …` names); one item with all six sections is worth
  more to IS-7 than plausibility. The alternative, a new thirteenth item, grows the list for one view.

## Side findings (reported, left alone)

- **The sample tooltip stays up when the window folds.** Test mode puts the first canned item's tooltip beside
  the window, owned by it (`modules/TestMode.lua:279-288`). The fold's `onFold` hides the grid's tip only
  (`ISG.HideTip()`, `modules/ItemSearchWindow.lua:721`), so a fold in test mode leaves the sample tooltip beside
  a title bar with no body. It still carries its test-data line, so no marker is missing. Whether it should go
  down with the body is a render question for `/dev-copilot:review` or the owner, not a coverage gap. Not
  verified in the client.
- **IS-44 depends on ForeverDB's data.** Wanted Notice is the live example because ForeverDB 2026-12-13 ties it
  to no quest. A ForeverDB update that links it would turn IS-44's live check into a normal Quests line; TS-1's
  canned copy is unaffected, because the canned reader invents its sources.

## Upstream items

None. The heading icons, the IconBrowser and the fold are the library's, and none showed a gap in this re-look.

## Open decisions, decided by Claude (no owner question in this stage)

- **No state word for `/is test`;** each state is a canned item or quest state.
- **The unknown-quest item is Wanted Notice (221314),** because IS-44 already names it as a Forever quest item;
  its currency is WINDOW-15's first check.
- **The six-section item is Tigerseye (818),** because it already holds three sections and is a real reagent.
- **New invented names:** `Sample Forge Sentry` (990007) and `Sample Crag Basilisk` (990023); the two new quest
  titles are invented plain quest names in the canned quests' style, picked at execution and checked not to be a
  title the game uses.
- **Smoke IDs:** WINDOW-15, WINDOW-16, WINDOW-17 for TS-1, TS-2, TS-3; TS-4 and TS-5 extend IS-43 and WINDOW-14,
  whose Results are blank.
- **No simulator.** The owner's instruction names sim mode; Item Search has none under R7, and building one is a
  design change this re-look does not propose.
