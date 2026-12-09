# Test and sim mode re-look 2026-12-09: inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data`, run read-only on addon code on `feat/2026-12-09-addon-polish`.
This is the first bundle in `docs/test-sim/`.

- **Standard:** v2.128.0 (2026-12-08), fetched from `tusharsaxena/WowAddonStandards` master: `STANDARDS.md`
  and, by its Sections list, `preview-mode`, `options-ui`, `launcher`, `slash-commands`, `skinning`,
  `standalone-windows`, `frame-layering`, `compat`, `clients`, `client-quirks`, `forever-quirks`,
  `events-frames-taint`, `localization`, `savedvariables`, `library-stack`, `testing`, `automated-tests`,
  `documentation` and `anti-patterns`.
- **Library:** LibKa0s v1.129.0, vendored (`CLAUDE.md` provenance line). The Sim document read is
  `docs/api/Sim/version-7.3.12.5-docs.md` at tag `v1.129.0` (`Sim.lua` minor 7), for *Sample characters* only:
  Item Search has no simulator, so the host contract H1 to H10 binds nothing here.
- **Clients:** `roster_clients.py ItemSearch` prints `forever`. The matrix has the Forever column only
  (clients-§9; `tests/client_pin.lua` pins the suite to the Forever kit profile).
- **Register:** `docs/ARCHITECTURE.md` -> `## Documented deviations` has two rows, `launcher-§6` (the run-time
  Ctrl-Alt-S default) and `options-ui-§16` (the badge's per-verdict colors). Neither touches test mode.
- **Earlier answers:** `docs/automated-tests/20261128-003221/ANALYSIS.md:69-77` answered *Current* (a scaffold
  record, not a tag) and noted that "the canned item set and its verdicts arrive with the Item Search port".
  That set has since landed (`modules/TestMode.lua`). No earlier `docs/test-sim/` bundle exists, so there is no
  Deferred row to carry forward.
- **Design ruling R7:** "Test mode is the preview; there is no Sim mode" (`docs/scope.md:34`). Every simulator
  column below is therefore `n/a`, and every event-driven feature's "why not" is that ruling.

## 1.1 What the addon draws

Sources: `docs/module-map.md`, `docs/scope.md`, `README.md` Usage, the render code under `core/` and `modules/`,
and the settings inventory in `docs/settings-rework/2026-12-09/01_INVENTORY.md` section 1.1 (every row and the
surface it changes).

### Surfaces

| Surface | Code | What it draws |
|---|---|---|
| The Item Search window | `modules/ItemSearchWindow.lua`, `ItemSearchGrid.lua`, `ItemSearchTabs.lua`, `ItemSearchCells.lua`, `ItemSearchView.lua` | Title bar with lock, settings and close marks; test strip; search box; Matches list (sortable, 5 rows tall, `core/Constants.lua:171`, up to 50, `:222`); item header; six tabs (`ItemSearchTabs.lua:39`: Drops from, Gathered from, Sold by, Quests, Crafting, Skinned from), each a sortable, filterable table with map pins; footer |
| The verdict panel | `modules/ItemSearchVerdictPanel.lua` | Under Matches, **only while the character holds the item** (`:6-9`, `:339-340`): *You have N*, the badge, *Why this word*, *How sure*, the (?) scoring help |
| The tooltip block | `modules/ItemSearchTip.lua`, `ItemSearchTipBadge.lua`, `ItemSearchTipFonts.lua` | Separator, *Item Search* label, the badge pill, the test-data line (`:795`), reasons, seven sections (`:134`: the six above plus *Also*), per-section row cap and "and N more", the key hint |
| Item Search's waypoint arrow | `modules/ItemSearchWaypoint.lua` (LibKa0s-WaypointArrow-1.0) | The arrow and its distance text, when TomTom is absent |
| Launcher | `core/LauncherSetup.lua:58-59` | Status tooltip *Test mode: On/Off*; right-click *Test mode* entry |
| Chat lines | `core/ItemSearch.lua:92-104` | The refusals: stood down, *Test mode cannot start in combat.*, *Item Search's window is switched off.* |
| Diagnostics | `modules/Diagnostics.lua:25` | `window shown=… testMode=… locked=…` |

### Options that change rendering

Every row is in the settings inventory cited above. The ones a test-mode data set has to feed to be seen are:
the tooltip's display rows (`tooltip.rows`, `header`, `hint`, `shiftOnly`, `craftSkill`, `comparison`), its
seven section switches and their order, `hideCompleted`, `myProfessionsOnly`, `hideOtherFaction`, the badge
and its reasons, the three text sizes, the badge's size, flags and colors; the window's scale, alpha, lock,
`window.pins`, the bar color, class color and skin color; the waypoint drawer and the arrow's rows; the skin.

### States walked per surface

- **Amount:** the empty window (no query), one match, typical, the Matches list full (5 rows) and overflowing
  (scroll); a tab's rows at its section cap (3 in the tooltip) and past it ("and N more"); a tab with no rows (left
  out of the strip, `ItemSearchTabs.lua:180-197`).
- **Values:** item qualities (gray, white, green, blue, purple), a long item name, an uncached item (the `help`
  ring drawn until the client answers), a drop chance from low to 100%, a skill above yours (red) or unknown (`?`).
- **Variety:** every drop type (Creature, Elite, Rare, Rare Elite, Boss, Object, Container), every gathering
  kind (herb, vein, fishing), a vendor of either faction or both, a quest's three roles (needs it, rewards it,
  starts it) and four statuses (in your log, can pick up, too high, completed), every badge word (Keep, Hold,
  Auction, Vendor, Toss), the gear and collectible verdict parts.
- **Time:** ForeverDB loading, the verdict panel's retry while item info loads.
- **Mode:** locked and unlocked; test mode on; the addon stood down; the window switched off; every skin.
- **Client:** Forever only; no Retail column.
- **Combat:** test mode ends at combat and refuses in it; the tooltip renders in combat and its hovered id can be
  secret on Forever (forever-quirks-§3).

### Event-driven features

ForeverDB loading on first use (the next hover shows the block); ForeverDB_Full loading on the window's first
open; a merchant window's prices recorded; a profession window's recipes learned; a bag or bank change, a quest,
skill, level or recipe change, a gear change and the auction house closing repainting the verdict panel and
staling the badge; an item's info arriving (the ring turns into the icon). None has a scenario: Item Search has
no simulator (R7).

## 1.2 Inventory of test and sim data

Discovery ran the command's two greps over tracked files outside `libs/`, `tests/_kit/` and `docs/`. The file
grep found `modules/TestMode.lua` and the test doubles under `tests/`. The code grep found the switch, the
three surfaces, the strip and the read paths listed below. No `Sim`, `NewSeam`, `RunVerb`, `Sample(` or
`SampleCrowd` call exists.

### A. Test mode

- **Switch and handler.** `NS.ToggleTestMode` (`core/ItemSearch.lua:92-116`), with three surfaces on it: the `test`
  verb (`settings/Slash.lua:43`), the Master-controls *Test mode* row (`settings/General.lua:87-90`, `state.testMode`,
  session) and the launcher entry (`core/LauncherSetup.lua:58-59`, through the `test` verb). The skin picker's
  preview enters and leaves it through the same handler (`core/SkinSetup.lua:224-230`).
- **Refusals before the flip.** Stood down (`:93-94`, the one refusal helper); start in combat (`:95-99`); start
  with the window switched off (`:100-104`, review F-008).
- **What ends it.** Its own switch; combat (`addon:OnEnterCombat`, `:119-128`); the stand-down (`:147-149`, and
  `modules/TestMode.lua:179-181`). Re-locking does not touch it. *Reset all settings* runs the composed row walk
  (`settings/General.lua:29-31`); `tests/test_schema.lua:46-56` shows the reset re-arms the first-run picker, whose
  preview is test mode, so the state after a reset is not pinned by a case.
- **Session-only.** `NS.State.testMode` (`core/State.lua:9`), never SavedVariables; `tests/test_test_mode.lua:46`
  asserts nothing is stored.
- **The data set: one canned reader** (`modules/TestMode.lua:28-123`), deterministic (static tables, no
  `math.random`), answering every LibKa0s-ForeverDB-1.0 reader member the addon calls (all thirteen: `Item`,
  `ItemSources`, `NPC`, `Object`, `Quest`, `QuestsForItem`, `RewardFrom`, `StartsQuest`, `SkinnedFrom`, `Meta`,
  `VendorPriceAt`, `SearchItems`, `Spots`).
  - Four items, real ids (`:29-34`): Linen Cloth 2589, Copper Ore 2770, Peacebloom 2447, Mild Spices 2678, all
    quality 1 (white), all class 7 (trade goods).
  - Four invented creatures on ids 990001 on (`:42-47`): ranks 0 and 1 only; one vendor, faction `AH` (both sides).
  - Two objects (`:49-52`), *Copper Vein* and *Peacebloom*, which `IS.GatherKind` files as a vein and a herb.
  - One quest (`:54-57`, `:68`) that needs Peacebloom.
  - One ForeverDB price (`:70`).
  - One spot per source on map 1429 (`:72-73`, `:118-123`).
  - `RewardFrom` answers `{}`, `StartsQuest` nil, `SkinnedFrom` `{}` (`:95-97`), always.
- **Read path.** `IS.Reader()` answers the canned reader and `IS.State()` answers `loaded` while test mode is on
  (`modules/ItemSearch.lua:101`, `:117`, `:126`); ForeverDB is never asked for (`:284`). The per-item cache is
  emptied on each edge (`modules/TestMode.lua:157-160`).
- **What fills which surface.** On: the window opens (if it was closed) on the canned set, Linen Cloth shown
  (`modules/ItemSearchWindow.lua:954-966`), and the first canned item's game tooltip is put up beside the window
  (`modules/TestMode.lua:132-141`). Any other item hovered meanwhile also reads the canned reader, so its block
  carries the test-data line.
- **Not canned.** Everything the verdict reads from the client: the held count (`modules/ItemSearchVerdictPanel.lua:339`),
  the sell price and bind type (`modules/ItemSearchVerdict.lua:820`), Auctionator's price (`:834`), the quest log
  and profession ranks, and the verdict engine's gear and collection judge. The badge word and the panel's
  visibility in test mode depend on the character playing.
- **State words.** None: `/is test` takes no argument.

### B. The unlock preview

Not used. Unlocking the window does not draw placeholder data; the explicit test mode is the preview, so
preview-mode's unlock exception does not apply.

### C. The simulator

None (design ruling R7, `docs/scope.md:34`). No setup file, seam, descriptor, scenario or step panel; no
*Sim mode* row (options-ui-§15 draws it only for an addon with a simulator) and no launcher *Sim mode* entry.

### D. One-shot previews and showcases

- The skin picker's preview (`core/SkinSetup.lua:224-230`): test mode on while the picker is up, put back as found.
- The waypoint arrow's sample label `L["Waypoint"]` (`modules/ItemSearchWaypoint.lua:147`), the library's
  position preview text.
- No `debug hold`.

### E. Sample people

- No named sample **person** (no player character, guild or pet) in shipped code. No `Sim.Sample` or
  `Sim.SampleCrowd` read, and none is needed.
- The canned **creatures and vendor** are named `Sample …`, multi-word (`modules/TestMode.lua:43-46`: *Sample
  Gnoll Scout*, *Sample Shore Brigand*, *Sample Murk Elder*, *Sample Grocer*), an addon convention from
  ItemSearch#2, pinned by `tests/test_test_mode.lua:108-119`. The objects (*Copper Vein*, *Peacebloom*) and the
  quest (*Herbs for the Healer*) carry real-sounding names: the objects must, because `IS.GatherKind` files a node
  by its game name (`modules/ItemSearchModel.lua:142-152`).
- No real realm and no `Name-Realm` pair anywhere.

### F. Suites

| Case | What it asserts | Goes red if the data stopped reaching the renderer? |
|---|---|---|
| `tests/test_test_mode.lua:30` | Window opens on the canned set under the strip; title bare; `IS.State()` loaded; Linen Cloth shown on Drops; 3+ table rows; ForeverDB never loaded; nothing stored | Yes: the row count and shown tab read the grid |
| `:49` | The sample tooltip shows the label, a canned source and the test-data line; off takes it down | Yes: reads the tooltip double's text |
| `:67` | Off leaves up a tooltip another frame took | n/a (edge) |
| `:79` | Off clears the window, hands ForeverDB's state back, no canned fact survives in the cache | Yes |
| `:92` | The canned reader answers the reader's shapes | No, reader-level only |
| `:108` | Every canned creature is named `Sample …` and survives `IS.IsTestSource` | No, reader-level |
| `:121` | Three surfaces one handler; combat and a stand-down end it | n/a (lifecycle) |
| `:139` | The block's test-data line only while test mode is on | Yes |
| `:158` | A stand-down with the window off leaves no canned fact in the cache | Yes |
| `:178` | With the window off every surface refuses once and stays off | n/a (refusal) |
| `tests/test_window.lua:100-129`, `test_item_search.lua:482`, `test_item_search_prices.lua:377`, `test_item_search_tip.lua:107, 1149-1172`, `test_row_tooltip.lua:330`, `test_tooltip_placement.lua:58`, `test_launcher.lua:48-72`, `test_schema.lua:21-56` | Test mode as a means: the window up, Full not loaded, the lines cache rebuilt on the flag, tooltip placement, the launcher entry, the Master row | Partly; none asserts the canned data's coverage |

No case drives the verdict panel, a badge word, the Skinned from or Quests reward roles, an other-faction vendor
or the Matches overflow **in test mode**. The panel and the words are covered with invented inputs in
`tests/test_item_search_panel.lua` (sixteen cases) and `tests/test_item_search_verdict.lua`.

### G. Smoke rows

| ID | Line | What it runs | Result |
|---|---|---|---|
| INSTALL-3 | `docs/smoke-tests.md:40` | First-run picker over the window in test mode | blank |
| WINDOW-3 | `:59` | Test mode: band, four sample items, the sample tooltip and its line, off restores | blank |
| IS-20 | `:154` | The lines cache: the test-data line on and off | pass, 2026-11-28 |
| IS-24 | `:185` | Badge look over every verdict word, "`/is test` has them" | pass, 2026-11-28 |
| IS-28 | `:218` | Off leaves a bag item's tooltip up | blank |
| PANEL-2 | `:330` | The launcher menu lists *Test mode* | blank |
| COMBAT-1 | `:347` | Combat ends test mode | blank |

### H. Docs

`README.md` *Test mode and skins* (four sample items, the amber band, the refusal); `docs/scope.md:19, 34, 39`;
`docs/data-flow.md:45-54`; `docs/settings-panel.md:41, 61`; `docs/debug.md:9, 34`; `docs/testing.md:46`;
`docs/ARCHITECTURE.md:124`; the file header of `modules/TestMode.lua:2-23`.

## 1.4 The client split

`forever` only. Every source has one column. Currency of the canned game content on Forever 1.60.1:

- **Items** 2589, 2770, 2447, 2678: each appears in LibKa0s-Recipes-1.0's Forever table
  (`libs/LibKa0s/RecipesForever.lua`, built from the Forever DB2, `docs/seed-research/2026-11-26-forever-recipes-gathering/`),
  so each exists on the client.
- **Gathering nodes** *Copper Vein* and *Peacebloom*: both in `libs/LibKa0s/GatherNodes.lua:48, 58`.
- **Map 1429** (the canned spot, `modules/TestMode.lua:73`): not checkable offline from anything in the repo or the
  library. It becomes a smoke check (03_FIX_LIST TS-10), never an assumed pass.
- Creatures, objects, quests and prices are invented ids (990001 on) that only the canned reader answers.

## 1.5 Secret values and combat

- **Test mode cannot show a combat state:** it refuses to start in combat and ends at combat start
  (`core/ItemSearch.lua:95-99, 119-128`). `K:test_test_mode.lua:121` drives the combat end; `M:COMBAT-1` checks
  it in game.
- **The tooltip renders in combat.** Forever's secret-value system is live (forever-quirks-§3). The hover path
  reads only `data.id` and `data.hyperlink`, and a secret id writes nothing: `tests/test_item_search_tip.lua:831-851`
  drives it with `Kit.secret`. The compat reads the verdict uses (quest log, quest ready, spell known, merchant
  GUID) are driven with secrets in `tests/test_item_search.lua:226-333` and `tests/test_item_search_prices.lua:66`.
  These are `K` with secrets, not `—`.
- **The window and the panel** do not draw combat-only values; the settings panel refuses in combat (COMBAT-1).
- **No restriction model** (no sends, no instance lockdown path).

## 1.7 Baseline

Run through `~/.claude/dev-copilot/bin/ka0s-bounded`, output in the session scratchpad:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 105 files |
| `lua tests/run.lua` (Forever by `tests/client_pin.lua`) | 537 passed, 0 failed, 1 skipped, 538 total |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 537 passed, 0 failed, 1 skipped, 538 total |

The one skip is the diagnostics contract's opt-out case, which this addon does not take. The baseline is
green, so Phase 2 is not blocked on it.
