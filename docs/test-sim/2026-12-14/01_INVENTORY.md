# Test and sim mode re-look 2026-12-14: inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.30.0), run read-only on addon code on
`feat/2026-12-14-test-sim`. The second bundle in `docs/test-sim/`; the first is `docs/test-sim/2026-12-09/`.

**Focus area:** the features the 2026-12-13 issue batch added (merged 2026-12-14, `eb31713`):

- **IS-9, the quest relation** named in the tooltip and the window (`f01352d`, ItemSearch#9): every quest line
  reads *Starts quest*, *Drop for quest*, *Used in quest* or *Reward from*; a quest item ForeverDB ties to no
  quest reads *Quest item (quest unknown)*; *Hide completed quests* applies to every line; the old *Also*
  section folded into Quests (schema v2).
- **IS-7, the per-section heading icon** (`cf7ed70`, `cf30551`, ItemSearch#7): every tooltip section heading
  and the window's section header carry an icon the player picks per section (a game icon, or a glyph with a
  color).
- **MIN-IS, the window minimizes** (`746ebd6`, `578bf68`, `b995bac`): the minimize mark folds the window to its
  title bar; folded in test mode the title carries the mode word.

The inventory below still covers the whole addon, because a gap's fix lands in the shared canned set.

- **Standard:** v2.132.0 (2026-12-14). Read from the sibling `../WowAddonStandards` checkout, which is clean and
  whose HEAD (`8980ee5`) equals `git ls-remote origin master`. Sections followed from `STANDARDS.md`'s Sections
  list: `preview-mode` (whole), and its neighbors `options-ui`, `launcher`, `slash-commands`, `skinning`,
  `standalone-windows` (*The minimize mark*), `frame-layering`, `compat`, `clients`, `client-quirks`,
  `forever-quirks`, `events-frames-taint`, `localization`, `savedvariables`, `library-stack`, `testing`,
  `automated-tests`, `documentation` and `anti-patterns`.
- **Library:** LibKa0s v1.133.0 vendored (`CLAUDE.md` provenance line). `libs/LibKa0s/Sim.lua` is minor 9, so the
  Sim document read is `docs/api/Sim/version-9.3.13.7-docs.md` at tag `v1.133.0`, for *Sample characters* only:
  Item Search has no simulator, so the host contract H1 to H10 binds nothing here.
- **Clients:** `roster_clients.py ItemSearch` prints `forever`. The matrix has the Forever column only
  (clients-§9; `tests/client_pin.lua` pins the suite to the Forever kit profile).
- **Register:** `docs/ARCHITECTURE.md` -> `## Documented deviations` holds two rows, `launcher-§6` (the run-time
  Ctrl-Alt-S default) and `options-ui-§16` (the badge's per-verdict colors). Neither touches test mode or the
  three focus features.
- **Earlier answers.** The newest release answer, `docs/automated-tests/20261210-233442/ANALYSIS.md:97-110`, is
  *Refreshed*, citing the 2026-12-09 bundle's commits. That bundle's `04_PLAN.md` left one row deferred,
  TS-8 (the gear and collectible verdict parts), and it is carried forward in `03_FIX_LIST.md`.
- **Design ruling R7:** "Test mode is the preview; there is no Sim mode" (`docs/scope.md:34`). The owner's
  instruction asks for test-mode and sim-mode data for the new features; in this addon that is test-mode data
  only. Every simulator column is `n/a` under R7, and this bundle proposes no simulator.

## 1.1 What the addon draws (focus rows)

Sources: the three batch commits' diffs, `docs/module-map.md`, `README.md` Usage, `docs/smoke-tests.md` IS-42 to
IS-48 and WINDOW-10 to WINDOW-14, and the render code.

### Surfaces the batch changed

| Surface | Code | What changed |
|---|---|---|
| Tooltip block, Quests section | `modules/ItemSearchTip.lua:692-720` (`questLines`), `:679-690` (`relationText`) | One line per quest the item ties to, `<mark> <Relation>: <Title> (<Level>)`, the giver and zone on the right; the relation muted, memoized per skin. *Hide completed quests* (`hideCompleted`, default on, `:922`) drops a `done` line whatever its relation (`:700`). A quest item (`IS.IsQuestItem`, class 12 or bind type 4) with no quest reads one muted *Quest item (quest unknown)* line under the Quests heading (`:702-706`) |
| Window, Quests tab | `modules/ItemSearchCells.lua:463-515, 573, 587` | Role column carries the relation label (`ISC.RELATION_LABEL`); sort by Role follows `IS.RELATIONS`; a quest item with no quest gets one `unknownQuestRow` with no mark, status or giver, its hover saying ForeverDB ties it to no quest. The window applies no `hideCompleted`: a `done` row shows with its *Completed* status (`:491`) |
| The model | `modules/ItemSearchModel.lua:455-511, 1020-1043` | `IS.QuestLinks` merges `startsQuest`, the objectives and `rewardFrom`, each quest once; a quest tied twice keeps the relation first in `IS.RELATIONS` (starts, drop, used, reward); an objective with drop rows is *Drop for quest*. `Rank.quests` sorts by relation, then the tiers (log, can, high, done) |
| Heading icons | `modules/ItemSearchHeadIcons.lua` (`HI.Title`), shipped icons `core/Constants.lua:159-166` | Every tooltip section heading (Drops from, Gathered from, Sold by, Quests, Crafting, Skinned from) and the window's section header above the table start with an inline icon at the text's height: the shipped game icon, a picked game icon (border cropped) or a picked glyph (whole, tinted by `tooltip.iconColors`) |
| Section icons rows | `settings/ItemSearchRows.lua`, `modules/ItemSearchHeadIcons.lua` | Settings > Item Search > Contents > Section icons: one `O.IconChooser` per section opening the IconBrowser |
| Window fold | `modules/ItemSearchWindow.lua:52-57, 270-300, 700-775, 1025-1046, 1298-1309` | The minimize mark (HeaderButtons' stock `spec.minimize`) and one Widgets `Fold`: folded, the body, the strip, the footer and the grip hide. `window.minimized` stored per profile. Showing an item or searching expands it (`expand()`, `:769`, called from `ISW.ShowItem`, `:1175`). `paintTitle` (`:1025`) gives the title the mode word while test mode is on and the strip cannot show (folded, or no library) |

### States walked per focus surface

- **Amount:** a Quests section with one line, several, and past the row cap ("and N more"); a quest item with
  **no** quest (the unknown line); a section left out when every line is a hidden completed one.
- **Values:** each relation label; a quest tied **twice** (precedence); a relation line's giver and zone, the
  minimum level on a *Reward from* or *Starts quest* row; the level tone (can, high).
- **Variety:** all four relations; all six section headings on one tooltip; each heading's icon kind (shipped,
  picked game icon, picked glyph with a color).
- **Time:** quest states `log`, `ready`, `todo` (can or too high) and `done`.
- **Mode:** test mode on; folded and expanded; folded in test mode (the title word); test mode turned on over a
  folded window; the skin picker's preview entering test mode over a folded window; the addon stood down (the
  icon browser stands down).
- **Client:** Forever only.
- **Combat:** a fold in combat (no secure children); test mode cannot run in combat.

### Event-driven features in the focus

A quest turned in (`QUEST_TURNED_IN`) moving a relation line to `done`, so *Hide completed quests* drops it; a
section icon picked (a setting write repaints the window, the next tooltip reads the new pick); the minimize
mark clicked. None has a scenario: Item Search has no simulator (R7). The pick and the fold are the player's own
actions on the real UI, so test mode shows them as they happen; the quest turn-in is shown by a canned `done`
state (`03_FIX_LIST.md` TS-2).

## 1.2 Inventory of test and sim data

Discovery ran the command's two greps over tracked files outside `libs/`, `tests/_kit/` and `docs/`. The file
grep found `modules/TestMode.lua`, the showcase deck under `media/screenshots/` (project-page images, never
shipped, `.pkgmeta:16`) and the test doubles under `tests/`. The code grep found the switch, its three surfaces,
the strip and the read paths below. No `Sim`, `NewSeam`, `RunVerb`, `Sim.Sample` or `SampleCrowd` call exists.

### A. Test mode

- **Switch and handler.** `NS.ToggleTestMode` (`core/ItemSearch.lua:92-116`) with three surfaces: the `test`
  verb (`settings/Slash.lua:43`), the Master-controls *Test mode* row (`settings/General.lua:52, 98-99`,
  `state.testMode`, session only) and the launcher entry (`core/LauncherSetup.lua:58`). The skin picker enters
  and leaves it through the same handler (`core/SkinSetup.lua:226-229`).
- **Refusals and ends.** Unchanged since the 2026-12-09 bundle: stood down, combat start, the window switched off
  (`core/ItemSearch.lua:93-104`); ended by its own switch, combat (`:119-128`), a stand-down and *Reset all
  settings*.
- **The data set: one canned reader** (`modules/TestMode.lua`, 333 lines), deterministic (static tables, no
  `math.random`), session only. It answers every LibKa0s-ForeverDB-1.0 reader member the addon reads.
  - Eleven items (`:45-57`), real Forever ids, four qualities.
  - Eleven invented creatures and vendors on 990001 on (`:94-106`), all `Sample …`.
  - Five objects (`:111-117`), one container (`:120-122`).
  - Six invented quests (`:124-137`) and their canned states (`:142-145`): `log` for 990202, `todo` for the
    rest. **No quest is `done` or `ready`.**
  - `QUESTS_FOR` (`:167-172`): Peacebloom, Light Leather (two), Tough Jerky. `REWARD_FROM` and `STARTS`
    (`:175-176`): Light Leather only. `SKINNED` (`:179-182`): Light Leather only.
  - Three client stand-ins for canned ids only: `TMODE.Held`, `TMODE.QuestState`, `TMODE.ClientFacts`
    (`:225-251`).
- **The focus features in the canned set today.**
  - **IS-9.** Light Leather (2318) carries *Starts quest* (990204), *Used in quest* twice (990202 in your log,
    990205 too high) and *Reward from* (990203); Tough Jerky (117) carries *Drop for quest* (990206, an
    objective with a drop row). The IS-9 commit message says "Test mode already had every relation". It did not
    add a quest item tied to no quest, a `done` relation line or a quest tied twice: **no canned item is class 12
    or bind type 4**, and no canned quest is `done`.
  - **IS-7.** No data: the headings draw whatever pick the profile holds, on whatever sections the canned item
    has. The six sections are spread over items: Linen Cloth (the sample tooltip, `TMODE.FIRST`) has Drops from
    and Crafting; Copper Ore and Peacebloom have Gathered from; Mild Spices has Sold by; Light Leather has Quests
    and Skinned from. **No canned item has all six**, so no one tooltip or one window item shows every heading's
    icon.
  - **MIN-IS.** No data: the fold is the real window's. Turning test mode on calls `ISW.ShowTestSet`, which ends
    in `ISW.ShowItem` (`modules/ItemSearchWindow.lua:1104-1116`), which expands a folded window (`:1175`). No
    case or smoke row pins that path.
- **State words.** None: `/is test` takes no argument (the 2026-12-09 call, kept).

### B. The unlock preview

Not used: unlocking draws no placeholder data, and the explicit test mode is the preview.

### C. The simulator

None (R7). No setup file, seam, descriptor, scenario or step panel; no *Sim mode* row and no launcher *Sim mode*
entry. preview-mode's simulator bullets are a MAY, so the absence is compliant.

### D. One-shot previews and showcases

- The skin picker's preview (`core/SkinSetup.lua:224-230`): test mode on while the picker is up, put back as found.
- The IconBrowser's own preview, and `O.IconChooser`'s preview swatch on the Section icons rows: the library's,
  drawn inside the settings panel's canvas, so not a display (preview-mode, the two cases outside the marker
  rule).
- The waypoint arrow's sample label (`modules/ItemSearchWaypoint.lua:147`).
- The showcase deck (`media/screenshots/showcase.json`), captured from test mode; not shipped.

### E. Sample people

No named sample person (character, guild, pet) in shipped code, so `Sim.Sample`/`Sim.SampleCrowd` is not needed.
The canned creatures and vendors are invented non-person content named `Sample …` (preview-mode, *What the rules
name*, the SHOULD; ItemSearch#2), pinned by `tests/test_test_mode.lua:108`. The canned quest titles are invented
too and read as plain quest names (*Herbs for the Healer*); none is a title the game uses for another quest, as
far as the 2026-12-09 bundle checked. No real realm, no `Name-Realm` pair. `tests/test_test_mode.lua:476` pins
that test mode never draws the player's own name (LibKa0s#138).

### F. Suites (focus)

| Case | What it asserts | Goes red if the data stopped reaching the renderer? |
|---|---|---|
| `tests/test_test_mode.lua:313` | Light Leather's facts have a reward and a start; the Quests tab has the used-in rows plus two; the block labels *Starts quest* 1, *Used in quest* 2, *Reward from* 1; Tough Jerky's block has *Drop for quest* | Yes |
| `tests/test_test_mode.lua:291` | Light Leather's Skinned from tab, and the block's heading read past the icon escape (`^|T[^|]*|t `) | Yes, for one heading |
| `tests/test_item_search_fold.lua:224` | Folded in test mode the strip hides and the title reads *Item Search - Test mode*; expand brings the strip back; test mode off while folded leaves the bare title | Yes |
| `tests/test_item_search_fold.lua:190` | ShowItem and a search expand a folded window | Yes, but outside test mode |
| `tests/test_item_search_tip.lua:448-486` | Each relation label, the precedence (`:457`), the unknown line (`:467`, class 12 and bind type 4, not with ForeverDB missing) | Invented facts, not the canned set |
| `tests/test_item_search_tip.lua:625-650` | A `done` line hidden with *Hide completed quests* on, shown with it off | Invented facts |
| `tests/test_item_search.lua:563-600` | `IS.QuestLinks` once each, the precedence, `IS.IsQuestItem` | Model level |
| `tests/test_item_search_tabs.lua:292-310` | The window's quest rows with a `done` state | Invented facts |
| `tests/test_item_search_head_icons.lua:40-134` | Shipped icons at the text's height, a pick on the next tooltip and the window header, a glyph's tint, the rows, the stand-down | Invented facts |

No case drives, **in test mode**: the unknown-quest line or row; a `done` relation line under *Hide completed
quests*; a quest tied twice; one item with all six headings; test mode turned on over a folded window.

### G. Smoke rows (focus)

| ID | Line | What it runs | Result |
|---|---|---|---|
| WINDOW-3 | `docs/smoke-tests.md:59` | Test mode: eleven sample items, the sample tooltip, off restores | pass (owner-marked 2026-12-10) |
| WINDOW-8 | `:83` | Test mode's tabs and kinds, Light Leather's Quests roles | pass (owner-marked 2026-12-10) |
| WINDOW-14 | `:112` | Folded in test mode the title carries the mode word | blank |
| IS-42 | `:355` | Each relation label, live items; *Hide completed quests* on a turned-in quest | blank |
| IS-43 | `:365` | The Role column, live items, then test mode's Light Leather and Tough Jerky | blank |
| IS-44 | `:371` | The unknown line and row, live: Wanted Notice (221314) | blank |
| IS-46 to IS-48 | `:380-400` | The shipped icons, a pick, a glyph, reset and stand-down, live items | blank |
| WINDOW-10 to WINDOW-13 | `:94-111` | The fold, stored, geometry, what expands it | blank |

### H. Docs

`README.md:93` (*eleven sample items*); `docs/smoke-tests.md:60`; `docs/testing.md:48` (`test_test_mode`'s row);
`docs/data-flow.md`; `docs/scope.md:34` (R7); the header of `modules/TestMode.lua:2-34` (*WHAT IT COVERS*, IS-9's
relations named); `docs/ARCHITECTURE.md:256-260` registers `docs/test-sim/` as a repo-own store.

## 1.4 The client split

`forever` only; every source has one column. Currency of the game content the focus fixes would add:

- **Wanted Notice (221314)** for the unknown-quest line: IS-44 names it as a Forever quest item that ForeverDB
  2026-12-13 ties to no quest. It is not in `libs/LibKa0s/RecipesForever.lua` (not a reagent), so it cannot be
  checked offline here. Its icon and name become a smoke check (TS-1), never an assumed pass.
- **Tigerseye (818)** for the six-heading item: a reagent in 20 rows of the shipped Forever recipe table (build
  1.60.1.71139), so it exists on the client and its Crafting section is real.
- **The six shipped heading icons** (`core/Constants.lua:159-166`) are not test data; IS-46 reads them on Forever.
- Every new creature, vendor and quest id the fixes add is invented (990000 range) and answered only by the canned
  reader and `TMODE.QuestState`.

## 1.5 Secret values and combat

- Test mode refuses to start in combat and ends at combat start, so it shows no combat-only state.
- **The fold in combat:** the window has no secure children; `tests/test_item_search_fold.lua:205` folds and
  expands in combat, `M:WINDOW-13`.
- **The tooltip in combat:** the hover reads only `data.id` and `data.hyperlink`; a secret id writes nothing
  (`tests/test_item_search_tip.lua`, the `Kit.secret` case named in the 2026-12-09 bundle). IS-9 and IS-7 add no
  client read on the hover path: the relation comes from ForeverDB (or the canned reader), the icon from the
  profile. The quest-state reads the relations feed (`core/CompatSearch.lua:131-200`) are driven with secrets in
  `tests/test_item_search.lua` as before. These stay `K` with secrets.
- No restriction model (no sends, no instance lockdown path).

## 1.7 Baseline

Run through `~/.claude/dev-copilot/bin/ka0s-bounded` on `feat/2026-12-14-test-sim` at `eb31713`, output in the
session scratchpad:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 109 files |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 573 passed, 0 failed, 1 skipped, 574 total |

The bare run is the same profile (`tests/client_pin.lua`), so it was not run twice. The one skip is the
diagnostics contract's opt-out case. The baseline is green, so Phase 2 is not blocked on it.
