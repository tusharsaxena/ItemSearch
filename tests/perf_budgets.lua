-- tests/perf_budgets.lua — the frame-budget scenarios (performance-§13, LibKa0s#149), run by
-- tests/perf.lua before its orientation table, on the fresh Lua state:
-- `dofile("tests/perf_budgets.lua")()` answers the number of checks over budget. Every check goes
-- through the kit's tests/_kit/perf_budget.lua, so each prints one `budget:` line (the shape
-- run-automated-tests.sh reads into its record).
--
-- WHAT IS JUDGED HOW. Wall clock (`ms`, the largest iteration; for stepped work the largest step) is
-- held to the owner's budgets times the kit's machine factor (2): a first open 50 ms, a transition or
-- a repaint 16 ms, any other frame 16 ms, one step 5 ms. The deterministic figures are held strictly
-- to CEIL below, the figures measured when the scenarios were added plus about 2%: bytes allocated
-- (gross, the collector stopped), client API calls (`api`, every function the mock publishes), frames
-- created (`frames`), and per check the rows painted (`rows`: table rows, item match rows and group
-- rows), ForeverDB loads (`fdbLoads`: the base's and Full's LoadAddOn calls), AceGUI widgets
-- (`widgets`), report lines (`lines`) or steps (`steps`). A figure that has to grow moves its CEIL row
-- in the same commit, and the commit says why.
--
-- WHAT IS COVERED (Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS/inputs/audit/ItemSearch.md,
-- "Windows and transitions", W1-W17 and T1-T2):
--   Window      first open (W1: the frame, its chrome and panes, its partial state; the base ForeverDB
--               load is asked of the scheduler, `fdbLoads` = 0), the three frames after (the base's
--               load, the after-load work and repaint, Full's load: `fdbLoads` 1, 0, 1), full
--               repaint, close, reopen (W2), the settings re-apply (W15). The item-name index warm
--               (30,000 invented names, the audit's row 6, over budget) runs unmeasured: the runner
--               has no expected-over mark (docs/performance.md, its deviation)
--   Search      a two-letter query over the 30,000 names (W4), the box's clear mark (W6), the matches'
--               sort (W5), the fold and an unfold that runs a pending search (W14); the search tabs
--               (IR-IS-W2): a tab's click, a keystroke's frame (the open tab's search alone) and the
--               frame after it (the next tab's)
--   Item        a cold and a warm show (W3), a cold show of an item 300 invented creatures drop
--               (the audit's row 12), each of the six tabs (W7), sort, filter and reset (W8); a cold
--               show of an item whose 300 sources fill two tabs and its other tab's first pick
--               (IR-IS-W6: the lazy tabs)
--   Creature    a cold and a warm show of an invented creature with 200 drops (W3), each of its
--               seven tabs on its first selection (W9), the frame after a cold show that reads its
--               related groups (`npcRelatedRead`), sort and filter (W10), the World drops flip (W11)
--   Quest       a show and each of its three tabs (W12)
--   History     back and forward (W13)
--   Wowhead     the link window's first open (W17)
--   Settings    the Items page (its Contents tab holds the host-built section order list and
--               the icon choosers) on its first draw and two tab switches, and the Creatures page
--               (its rows are settings/RowMakers.lua's makers) on its first draw and a tab switch
--   Reports     `/sm diagnostics` (walks the saved variables) and `/sm list` (every setting, in chat)
--   Test mode   its start and its end (`/sm test`; Search Master ships no simulator)
--   Tooltip     the frame after the first item hover (T1: the deferred base load, `fdbLoads` = 1); a
--               cold and a warm creature hover over the 200-drop creature (PL-IS-14, ItemSearch#14);
--               a hover with 3 Top drops and 3 Still need rows and their hung item icons, its first
--               block, cold and warm (IR-IS-T3); the first item hover before the idle recipe build,
--               and the first item hover and badge-on creature hover after it (FU-IS-STUT1); a cold
--               and a warm hover over a creature with many common turn-ins (ItemSearch#15) and over one
--               with many world-drop recipes and uncached recipes of its own (ItemSearch#16)
--   Stepped     the creature index build (PrepareIndexesStep), the badges for the rows in view and
--               the Badge sort's fill (W16), each on a clock that reads 0.05 ms more at every
--               debugprofilestop call, so the step count is the same on every run; the idle recipe
--               index build (FU-IS-STUT1), on the real clock, as the library bounds its steps by it
-- Every id a fixture invents is outside ForeverDB's ranges (the kit fake's 990000..990999, and the
-- 9600001.. and 9840001.. blocks here); no ForeverDB row is copied (LICENSING: the kit's mock and
-- invented rows only).

-- THE CEILINGS, one row per check: the largest of five runs (2026-12-20, KA0S_KIT_CLIENT=forever;
-- every figure was the same in all five) plus about 2%; npcShowCold, npcWorldFlip and tipHoverLoadFrame
-- re-measured and itemShowColdMany added the same way at the review (PL-R-ItemSearch, 2026-12-20).
-- Bytes round up to the next 100 and API calls up; the discrete counts (frames, rows, fdbLoads,
-- widgets, lines, steps) take the 2% rounded down, so a small count is held exactly.
-- Re-measured at the LibKa0s v1.138.0 re-vendor (IR-RV-ItemSearch, 2026-12-22; five runs, the same
-- figures each time), the library's changes and no host change:
--   isLoadFrame1, tipHoverLoadFrame  a load waiter is now a `{ host, fn }` table (ForeverDBLoad 2, #155)
--   foldDown, unfoldPendingSearch    the header title's bounding on a fold (#140: WidgetsHeader 8,
--                                    SkinPaintTitle 1)
--   reportDiagnostics                one more index line: IndexStatus names `itemNames` (ForeverDB 10.3.2)
--   npcIndexStep                     the item-name index over the 30,000 names now builds in the stepped
--                                    run, first (#156): 48 steps where it was 1, its bytes and API calls
--                                    with it; its largest step stays under the step budget
-- Re-measured at the LibKa0s v1.139.0 re-vendor (FU-RV-ItemSearch, 2026-12-22; three runs, 318,605
-- bytes each time), the library's change and no host change:
--   reportDiagnostics                1,305 more bytes from the v1.139.0 payload (lines, API calls and
--                                    frames unchanged; no host code on the path moved)
-- Moved by the creature tooltip's item icons (IR-IS-T3, 2026-12-22; three runs, the same figures each
-- time; reason in docs/performance.md):
--   npcHoverCold       the session's first block on the tooltip makes its three icon frames (frames 3;
--                      later hovers reuse them) and the hung icons' record
--   npcHoverWarm       each refill's clear marks the hung icons stale and arms the block's sweep
--   npcHoverIcons*     added: a hover with 3 Top drops and 3 Still need rows, the badge on
-- Moved by the creature tooltip's section rules (IR-IS-T5, LibKa0s#142, 2026-12-22; five runs, the same
-- figures each time; reason in docs/performance.md): a rule between every two sections, on a spacer
-- line of its own:
--   npcHoverCold, npcHoverIconsFirst  the first block makes its rules' textures and edges (API 470, 296, plus 2%)
--   npcHoverIconsWarm                 each refill claims its rules again and arms their sweep (8,127 bytes)
-- Moved by the left pane's search tabs (IR-IS-W2, R6, LibKa0s#156, 2026-12-22; three runs, the same
-- figures each time; reason in docs/performance.md): groupFold went with the fold-away groups;
--   isFirstOpen                       the tab strip and its three tabs (frames 110, their skin regions)
--   searchClearMark, unfoldSearchFrame  the tabs' counts move with the matches, so the strip paints again
--   itemTab_vendors                   bytes 75,272 (+1.5 KB, no new call; the other item tabs fell ~3 KB)
--   searchTabSwitch, searchKeystroke, searchTabLater  added: a tab's click; a keystroke's frame (the open
--                                     tab's search alone, 6 ms over the 30,000 names); the frame after it
--                                     (the next tab's search, its count painted alone)
-- Moved by the verdict panel for every item shown and a creature's drop (IR-IS-W3, R7, 2026-12-22; three
-- runs, the same figures each time; reason in docs/performance.md): the panel now works out and paints
-- the breakdown of an item you hold none of (every item scenario's fixture item) and of a creature's
-- top drop, so every item and creature show, tab, sort, filter and reset repaint it (bytes +1 to +7%;
-- itemShowCold, itemShowWarm, npcShowWarm, npcRelatedRead and itemShowColdMany its API calls too):
--   isRepaint, isReopen, isApplySettings, searchTabSwitch, itemShowCold, itemShowWarm, itemTab_*,
--   itemSort, itemFilter, itemReset, itemShowColdMany, npcShowCold, npcShowWarm, npcTab_npcDrops,
--   npcTab_npcQuests, npcTab_npcWhere, npcTab_npcRelated, npcTab_npcSkins, npcRelatedRead, npcSort,
--   npcFilter
-- Moved by the creature's Drops columns (IR-IS-W4, R8, 2026-12-22; three runs, the same figures each
-- time; reason in docs/performance.md): each painted Drops row draws its item's icon (the client's
-- icon read and LibKa0s-Core's crop, made once per pooled row) and places its Value cell's hover
-- overlay (made once per pooled row); the Vendor and Auction cells went, so the build allocates less
-- but each paint calls more:
--   npcShowCold, npcShowWarm, npcWorldFlip, historyBack, historyForward, npcBadgesInView  API calls
--   npcTab_npcDrops, npcSort, npcFilter                                         bytes and API calls
-- Moved by the one column grammar (IR-IS-W5, R9, 2026-12-22; three runs, the same figures each time;
-- reason in docs/performance.md): a container drop, a creature's Related detail, its skins and a quest's
-- item rewards draw their item's icon (made once per pooled row, so a sort that moves the container row
-- into other pooled rows makes their icons); a creature's quest rows read the giver's spawn for the pin
-- and the tooltip's Need words; a Related row's pin reads its spawn on its first paint; Skinned into and
-- Rewards work out their few items' verdict badges when the tab is first built:
--   itemSort, npcTab_npcQuests                                                  bytes
--   npcTab_npcRelated, npcTab_npcSkins, questTab_questRewards                   bytes and API calls
-- Moved by the lazy tabs (IR-IS-W6, spec §3.6, LibKa0s#157, 2026-12-22; three runs, the same figures
-- each time; reason in docs/performance.md): a show counts every tab and builds the open tab's rows
-- alone, so a tab's first pick builds its rows in its own frame:
--   itemTab_vendors, itemTab_quests     bytes (88,020 and 71,496: the tab's rows built on its pick)
--   itemShowColdMixed, itemTabFirstBuild  added: a cold show of an item whose 300 sources fill two tabs
--                                     (Drops from 150, Sold by 150; 1,030,614 bytes, 1,445,320 when
--                                     every tab was built), and Sold by's first pick (561,680 bytes)
-- Moved by the shared waypoint list (IR-IS-ADOPT, LibKa0s#141, 2026-12-22; three runs, the same figures
-- each time; reason in docs/performance.md): TomTom is told by its folder name, one
-- C_AddOns.IsAddOnLoaded read a table paint with a pinned row (WP.PinMethod) and one more for a
-- creature's Nearest spawn, and one a dimming read on the Waypoints tab's arrow rows:
--   searchTabSwitch, searchClearMark, itemTab_vendors, npcTab_npcQuests, npcTab_npcWhere,
--   npcTab_npcSells, settingsWaypointsTab                                       API calls
-- Moved by the pooled section order list (IR-IS-ADOPT, LibKa0s#161, 2026-12-22; three runs, the same
-- figures each time; reason in docs/performance.md): the list is built once with its host, so the
-- Contents tab's first visit makes its own frame too and every later render makes none:
--   settingsContentsTab                 frames 21 and API calls 38 (the list's frame and its first Refresh)
--   settingsSectionOrderRepaint         added: a render of the Contents tab, `built` 0 and `binds` 6 exact
-- Moved by the kept bodies (IR-IS-ADOPT, LibKa0s#160, 2026-12-22; three runs, the same figures each
-- time): the Creatures page renders with `keep`, so its first open records the body it draws:
--   settingsCreaturesFirst              bytes (190,750)
-- Added by the review fixes (IR-IS-REV, 2026-12-22; three runs, the same figures each time): the cold
-- creature hover with Auctionator loaded, every counted drop priced through its API v1 (R5):
--   npcHoverColdAuction                 858,432 bytes, 475 API calls, 3.4 to 4.2 ms (the cold hover's 836,810)
-- Moved by the gap under a section heading (FU-IS-HEADGAP, 2026-12-23; three runs, the same figures each
-- time; reason in docs/performance.md): every heading is followed by a gap line, a line more a section,
-- which a warm refill writes at the same cost as any row (the double's line record; nothing new kept):
--   npcHoverWarm                      bytes 5,471 (5,023 before)
--   npcHoverIconsWarm                 bytes 8,767 (8,127 before)
-- Moved by the gap above a section heading (FU-IS-HEADGAP2, 2026-12-23; three runs, the same figures
-- each time; reason in docs/performance.md): one gap line more a block (above the first heading; a
-- rule's spacer is the gap above the others), each ceiling up by exactly the measured rise. The cold
-- hover's is the tooltip double making the new line index's two font strings, once a tooltip, as the
-- client makes GameTooltipTextLeft/RightN once:
--   npcHoverCold                      bytes 860,672 (848,115 before; ceiling 850,200 + 12,557)
--   npcHoverWarm                      bytes 5,791 (5,471; ceiling 5,600 + 320)
--   npcHoverIconsWarm                 bytes 9,343 (8,767; ceiling 8,950 + 576)
-- Added by the recipe index at idle (FU-IS-STUT1, 2026-12-23; five runs, the same figures each time;
-- reason in docs/performance.md): the first item hover before any idle build (the library's sync
-- fallback builds the whole recipe index in the hover: 3,297,589 bytes), the idle build itself (two
-- steps on the real clock, 3,125,272 bytes over the run; its step count follows the machine, so no
-- ceiling), and the first item hover and the first badge-on creature hover after it (174,059 and
-- 912,421 bytes; npcHoverIconsFirst, the same hover before the build, stays 4,039,797):
--   itemHoverFirst, recipeIndexStep, itemHoverFirstIdle, npcHoverIconsFirstIdle
-- Moved by the Sections lists (FU-IS-SECTLIST, 2026-12-23; three runs, the same figures each time;
-- reason in docs/performance.md): the Creatures page's Contents tab draws the same pooled list as the
-- Items page's, built once with its host on the tab's first visit (its frame, seven rows with
-- their handles and boxes, an AceGUI CheckBox a row, and the first Refresh), and every later render
-- makes none; the Waypoints transition's setup visits the Items Contents tab, whose list rows
-- now carry their checkboxes:
--   settingsCreaturesTab                bytes 626,267, API calls 41, frames 23 (ceilings 359,600, 2, 0)
--   settingsWaypointsTab                bytes 694,294 (ceiling 667,400)
--   settingsCreatureSectionsRepaint     added: a render of the Creatures Contents tab, `built` 0 and
--                                       `binds` 7 exact (260,146 bytes)
-- Re-measured at the LibKa0s v1.140.0 re-vendor (LN-RV-ItemSearch, 2026-12-23; three runs, the same
-- figures each time), the library's change and no host change (the same frames at the parent commit:
-- 4,800 and 3,840 bytes):
--   isLoadFrame1, tipHoverLoadFrame  bytes 6,720 and 5,760 (+1,920 each): the load frame's Stepper 2
--                                    announcer seams (ForeverDBLoad 3, Stepper 2), no Announce host
-- Moved by the load-time indexing notice (LN-AD-ItemSearch, 2026-12-23; three runs, the same figures
-- each time): Search Master is now an Announce host (core/AnnounceSetup.lua), so the first shared job a
-- session begins makes the announcer's one event frame (LibKa0s-Stepper-1.0's, registered while a job
-- runs), its summary and its start-line timer, in whichever frame that job begins:
--   isLoadFrame1, tipHoverLoadFrame  the ForeverDB load's Begin and End: frames 1, bytes 17,480 and
--                                    16,536, API calls 23 and 19 (6,720 / 15 and 5,760 / 11 before)
--   isLandedFrame                    bytes 9,046 (the creature build's Begin joins the summary)
--   npcHoverIconsFirst, itemHoverFirst, recipeIndexStep  frames 7, 2, 1: the recipe job's Begin makes
--                                    the announcer's frame there (itemHoverFirst API calls 37)
-- Moved by the common turn-in settings (ItemSearch#15, IS15-2, 2026-12-24; three runs, the same figures
-- each time): Creatures > Contents > Quests gains the Hide common turn-in quests switch and the Always hide
-- and Never hide quest lists, two LibKa0s IdLists (each an id input, its Add button and its status line);
-- `/sm list` lists the three new rows:
--   settingsCreaturesTab              bytes 750,667, widgets 46 (ceilings 638,800 and 35)
--   settingsCreatureSectionsRepaint   bytes 385,026, widgets 39 (ceilings 265,400 and 35)
--   reportList                        bytes 72,305, lines 122 (ceilings 71,900 and 120)
-- Added by the common turn-in rule (ItemSearch#15, IS15-4, 2026-12-24; three runs, the same figures each
-- time; reason in docs/performance.md): a creature 30 drop-only quests reach through one item 300
-- creatures drop, every quest judged and none listed (one ItemSourceCounts read, memoized for the
-- session; the cold hover's first block makes the tooltip's one frame):
--   npcHoverCommonCold                175,160 bytes, 33 API calls, frames 1, 1.3 to 1.4 ms
--   npcHoverCommonWarm                3,949 bytes, 2 API calls
-- Moved by the world-drop recipe switch (ItemSearch#16, IS16-2, 2026-12-24; three runs, the same figures each
-- time): Creatures > Contents > Drops gains Include world-drop recipes in Still need; `/sm list` lists the
-- new row:
--   settingsCreaturesTab              bytes 760,168, widgets 47 (ceilings 765,700 and 46)
--   settingsCreatureSectionsRepaint   bytes 396,442, widgets 40 (ceilings 392,700 and 39)
--   reportList                        bytes 72,733, lines 123 (ceilings 73,700 and 122)
-- Added by Still need's world-drop recipes and uncached candidates (ItemSearch#16, IS16-4, 2026-12-24; three
-- runs, the same figures each time; reason in docs/performance.md): a creature with 150 world-drop recipes
-- each dropped by 600 creatures, every one's count read on the first hover (memoized for the session) and
-- none judged, and 20 uncached recipes of its own, the twelve judged asked of the client once (the cold
-- hover's first block makes the tooltip's three frames):
--   npcHoverNeedCold                  796,110 bytes, 743 API calls, frames 3, 4.0 to 4.4 ms
--   npcHoverNeedWarm                  5,359 bytes, 2 API calls
-- Moved by the In your log section (ItemSearch#17, IS17-1, 2026-12-24; three runs, the same figures each
-- time): Creatures > Contents > Sections gains In your log, one more row in the drag list (its frame,
-- handle and box) and one more schema row; `/sm list` lists it:
--   settingsCreaturesTab              bytes 807,544, API calls 46, frames 26, widgets 48 (ceilings 775,400,
--                                     42, 23 and 47)
--   settingsCreatureSectionsRepaint   binds 8 (ceiling 7)
--   reportList                        lines 124 (ceiling 123)
-- Added by toys in Still need (IS-TOY-2, 2026-12-24; three runs, the same figures each time; reason in
-- docs/performance.md): the needy creature with its 150 world drops made toys, each asked of
-- ForeverDB.IsToy at the static build and kept aside, none reached by the twelve asks; every other figure,
-- npcHoverNeedCold's and npcHoverCold's among them, is the one before (the toy check asks no recipe, pet or
-- mount, and ForeverDB's base ships a `toy` table, so IsToy makes no client call):
--   npcHoverToysCold                  796,814 bytes, 743 API calls, frames 3
--   npcHoverToysWarm                  5,359 bytes, 2 API calls
local CEIL = {
    isFirstOpen              = { bytes = 3948000, api = 671, frames = 112, rows = 0, fdbLoads = 0 },
    isLoadFrame1             = { bytes = 17900, api = 24, frames = 1, rows = 0, fdbLoads = 1 },
    isLandedFrame            = { bytes = 9300, api = 47, frames = 0, rows = 0, fdbLoads = 0 },
    isFullLoadFrame          = { bytes = 5000, api = 20, frames = 0, rows = 0, fdbLoads = 1 },
    isRepaint                = { bytes = 95900, api = 70, frames = 0, rows = 5, fdbLoads = 0 },
    isClose                  = { bytes = 800, api = 0, frames = 0, rows = 0, fdbLoads = 0 },
    isReopen                 = { bytes = 96000, api = 70, frames = 0, rows = 5, fdbLoads = 0 },
    isApplySettings          = { bytes = 96600, api = 70, frames = 0, rows = 5, fdbLoads = 0 },
    searchTwoLetters         = { bytes = 4894900, api = 1037, frames = 60, rows = 57, fdbLoads = 0 },
    matchSort                = { bytes = 151500, api = 176, frames = 0, rows = 57, fdbLoads = 0 },
    searchTabSwitch          = { bytes = 180300, api = 97, frames = 2, rows = 6, fdbLoads = 0 },
    searchKeystroke          = { bytes = 715600, api = 181, frames = 0, rows = 55, fdbLoads = 0 },
    searchTabLater           = { bytes = 27100, api = 14, frames = 0, rows = 0, fdbLoads = 0 },
    searchClearMark          = { bytes = 93000, api = 79, frames = 0, rows = 5, fdbLoads = 0 },
    foldDown                 = { bytes = 2500, api = 3, frames = 0, rows = 0, fdbLoads = 0 },
    unfoldPendingSearch      = { bytes = 4200, api = 4, frames = 0, rows = 0, fdbLoads = 0 },
    unfoldSearchFrame        = { bytes = 735000, api = 181, frames = 0, rows = 57, fdbLoads = 0 },
    itemShowCold             = { bytes = 119900, api = 84, frames = 0, rows = 5, fdbLoads = 0 },
    itemShowColdMany         = { bytes = 6796100, api = 1405, frames = 86, rows = 28, fdbLoads = 0 },
    itemShowColdMixed        = { bytes = 1051300, api = 286, frames = 1, rows = 28, fdbLoads = 0 },
    itemTabFirstBuild        = { bytes = 573000, api = 55, frames = 1, rows = 28, fdbLoads = 0 },
    itemShowWarm             = { bytes = 107100, api = 78, frames = 0, rows = 5, fdbLoads = 0 },
    itemTab_drops            = { bytes = 57900, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    itemTab_gathered         = { bytes = 57900, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    itemTab_vendors          = { bytes = 89800, api = 60, frames = 1, rows = 2, fdbLoads = 0 },
    itemTab_quests           = { bytes = 73000, api = 61, frames = 1, rows = 1, fdbLoads = 0 },
    itemTab_crafting         = { bytes = 57900, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    itemTab_skinned          = { bytes = 57900, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    itemSort                 = { bytes = 68000, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    itemFilter               = { bytes = 57500, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    itemReset                = { bytes = 60000, api = 66, frames = 0, rows = 5, fdbLoads = 0 },
    npcShowCold              = { bytes = 1658800, api = 907, frames = 0, rows = 28, fdbLoads = 0 },
    npcShowWarm              = { bytes = 1009600, api = 382, frames = 0, rows = 28, fdbLoads = 0 },
    npcTab_npcDrops          = { bytes = 147600, api = 189, frames = 0, rows = 28, fdbLoads = 0 },
    npcTab_npcQuests         = { bytes = 126900, api = 76, frames = 1, rows = 2, fdbLoads = 0 },
    npcTab_npcWhere          = { bytes = 83400, api = 59, frames = 1, rows = 1, fdbLoads = 0 },
    npcTab_npcRelated        = { bytes = 98700, api = 63, frames = 1, rows = 2, fdbLoads = 0 },
    npcTab_npcSells          = { bytes = 77200, api = 67, frames = 1, rows = 2, fdbLoads = 0 },
    npcTab_npcTrains         = { bytes = 61700, api = 54, frames = 1, rows = 2, fdbLoads = 0 },
    npcTab_npcSkins          = { bytes = 85200, api = 70, frames = 1, rows = 1, fdbLoads = 0 },
    npcRelatedRead           = { bytes = 60300, api = 31, frames = 0, rows = 0, fdbLoads = 0 },
    npcSort                  = { bytes = 149700, api = 190, frames = 0, rows = 28, fdbLoads = 0 },
    npcFilter                = { bytes = 149100, api = 191, frames = 0, rows = 28, fdbLoads = 0 },
    npcWorldFlip             = { bytes = 920400, api = 218, frames = 0, rows = 28, fdbLoads = 0 },
    questShow                = { bytes = 90800, api = 60, frames = 1, rows = 3, fdbLoads = 0 },
    questTab_questPeople     = { bytes = 43500, api = 50, frames = 0, rows = 3, fdbLoads = 0 },
    questTab_questObjectives = { bytes = 73800, api = 60, frames = 1, rows = 2, fdbLoads = 0 },
    questTab_questRewards    = { bytes = 56000, api = 57, frames = 0, rows = 5, fdbLoads = 0 },
    historyBack              = { bytes = 924500, api = 219, frames = 0, rows = 28, fdbLoads = 0 },
    historyForward           = { bytes = 921300, api = 222, frames = 0, rows = 28, fdbLoads = 0 },
    wowheadFirstOpen         = { bytes = 131900, api = 34, frames = 11, rows = 0, fdbLoads = 0 },
    reportDiagnostics        = { bytes = 325000, api = 132, frames = 18, lines = 50 },
    reportList               = { bytes = 74200, api = 0, frames = 0, lines = 124 },
    testModeStart            = { bytes = 3897900, api = 1007, frames = 43, rows = 73, fdbLoads = 0 },
    testModeEnd              = { bytes = 2600, api = 2, frames = 0, rows = 0, fdbLoads = 0 },
    settingsItemSearchFirst  = { bytes = 405500, api = 11, frames = 7, widgets = 30 },
    settingsContentsTab      = { bytes = 1447100, api = 38, frames = 21, widgets = 94 },
    settingsSectionOrderRepaint = { bytes = 953400, api = 1, frames = 0, widgets = 94, built = 0, binds = 6 },
    settingsWaypointsTab     = { bytes = 708200, api = 29, frames = 0, widgets = 64 },
    settingsCreaturesFirst   = { bytes = 194600, api = 7, frames = 4, widgets = 12 },
    settingsCreaturesTab     = { bytes = 823700, api = 46, frames = 26, widgets = 48 },
    settingsCreatureSectionsRepaint = { bytes = 404400, api = 1, frames = 0, widgets = 40, built = 0, binds = 8 },
    npcIndexStep             = { bytes = 3635400, api = 5185, frames = 0, rows = 0, fdbLoads = 0, steps = 48 },
    npcBadgesInView          = { bytes = 230600, api = 496, frames = 0, rows = 12, fdbLoads = 0, steps = 2 },
    npcBadgeFill             = { bytes = 2970600, api = 7694, frames = 0, rows = 32, fdbLoads = 0, steps = 234 },
    tipHoverLoadFrame        = { bytes = 16900, api = 20, frames = 1, rows = 0, fdbLoads = 1 },
    npcHoverCold             = { bytes = 862757, api = 480, frames = 3, rows = 0, fdbLoads = 0 },
    npcHoverWarm             = { bytes = 5920, api = 2, frames = 0, rows = 0, fdbLoads = 0 },
    npcHoverColdAuction      = { bytes = 875700, api = 485, frames = 3, rows = 0, fdbLoads = 0 },
    npcHoverIconsFirst       = { bytes = 4096700, api = 302, frames = 7, rows = 0, fdbLoads = 0 },
    npcHoverIconsCold        = { bytes = 753100, api = 277, frames = 0, rows = 0, fdbLoads = 0 },
    npcHoverIconsWarm        = { bytes = 9526, api = 2, frames = 0, rows = 0, fdbLoads = 0 },
    itemHoverFirst           = { bytes = 3363600, api = 38, frames = 2, rows = 0, fdbLoads = 0 },
    recipeIndexStep          = { bytes = 3187800, frames = 1 },
    itemHoverFirstIdle       = { bytes = 177600, api = 32, frames = 1, rows = 0, fdbLoads = 0 },
    npcHoverIconsFirstIdle   = { bytes = 930700, api = 301, frames = 6, rows = 0, fdbLoads = 0 },
    npcHoverCommonCold       = { bytes = 178700, api = 34, frames = 1, rows = 0, fdbLoads = 0 },
    npcHoverCommonWarm       = { bytes = 4100, api = 2, frames = 0, rows = 0, fdbLoads = 0 },
    npcHoverNeedCold         = { bytes = 812100, api = 758, frames = 3, rows = 0, fdbLoads = 0 },
    npcHoverNeedWarm         = { bytes = 5500, api = 2, frames = 0, rows = 0, fdbLoads = 0 },
    npcHoverToysCold         = { bytes = 812100, api = 758, frames = 3, rows = 0, fdbLoads = 0 },
    npcHoverToysWarm         = { bytes = 5500, api = 2, frames = 0, rows = 0, fdbLoads = 0 },
}

local NAMES, HOARDER, FIRST_DROP, DROPS, FIRST_NAME, SEEN = 30000, 990970, 9840001, 200, 9600001, 400
-- An item many creatures drop (the audit's row 12, F7: a cold item show over many sources): WIDE_SOURCES
-- invented creatures from FIRST_DROPPER, each dropping the invented item WIDE.
local WIDE, FIRST_DROPPER, WIDE_SOURCES = 9850001, 990500, 300
-- An item with 300 sources over two tabs (IR-IS-W6, spec §3.6, LibKa0s#157): the first half of those
-- creatures drop it, the second half sell it, so a cold show builds Drops from's 150 rows alone and Sold
-- by's 150 on its first pick.
local MIXED = 9850002
-- A creature with many common turn-ins (ItemSearch#15, IS15-4): TURNIN drops WIDE (WIDE_SOURCES creatures
-- drop it, over C.ITEM_SEARCH.COMMON_DROPPERS) and TURNINS invented quests want it alone, a cloth donation's
-- shape; only in the instance that measures it.
local TURNIN, FIRST_TURNIN, TURNINS = 990981, 990600, 30
-- A creature with many world-drop recipes (ItemSearch#16, IS16-4): NEEDY drops NEED_OWN trade goods of its
-- own (Top drops), NEED_PATTERNS recipes of its own the client has not loaded (Still need asks the client
-- for the twelve it judges) and NEED_WORLD recipes at 0.02%, each of them dropped by NEED_SOURCES creatures
-- (ForeverDB_Full's band patterns drop from 540 to 670), so every one is a world-drop recipe Still need
-- leaves out; only in the instance that measures it.
local NEEDY, FIRST_NEED, NEED_OWN, NEED_PATTERNS, NEED_WORLD, NEED_SOURCES = 990982, 9880001, 12, 20, 150, 600

-- The perf data's instance variants (`data`, inside the scenarios), each filled into the fixture `D`:

-- the turn-in creature and the quests that reach it through the wide item alone (IS15-4)
local function addCommon(D)
    D.npc[TURNIN] = { "Fixture Budget Bootlegger", nil, 55, 56, 0 }
    D.item[WIDE] = { "Widely Dropped Scrap", 1, 0, 20, 7, 5, 0, 9990001 }
    local list = { TURNIN, 3000 }
    for i = 1, WIDE_SOURCES - 1 do list[#list + 1], list[#list + 2] = FIRST_DROPPER + i - 1, 100 end
    D.drop[WIDE] = list
    for i = 1, TURNINS do
        local q = FIRST_TURNIN + i - 1
        D.quest[q] = { ("Invented Donation %d"):format(i), 50, 45 }
        D.qx[q] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { WIDE } }
    end
    return D
end

-- the needy creature, its own drops and the world-drop recipes (IS16-4); need "toys" (IS-TOY-2): the
-- world drops are toys instead, filed as misc junk and listed in ForeverDB's `toy` table, so every one is
-- asked of IsToy and kept aside as a candidate. The base ships a `toy` table (22 rows), so both instances
-- carry one, and IsToy never falls back to asking whether ForeverDB_Full is loaded.
local function needItem(D, i, toys)
    local id = FIRST_NEED + i - 1
    local own, pattern = i <= NEED_OWN, i > NEED_OWN and i <= NEED_OWN + NEED_PATTERNS
    local world = not own and not pattern
    local class, sub = own and 7 or 9, 0
    if world and toys then class, sub, D.toy[id] = 15, 0, 1 end
    D.item[id] = { ("Invented Need Item %d"):format(i), 2, 0, 50, class, sub, 0, 9990001 }
    local list = { NEEDY, own and 6000 - 100 * i or pattern and 500 - 10 * i or 2 }
    if world then
        for j = 1, NEED_SOURCES - 1 do list[#list + 1], list[#list + 2] = FIRST_DROPPER + j - 1, 2 end
    end
    D.drop[id] = list
end

local function addNeed(D, need)
    D.npc[NEEDY] = { "Fixture Budget Needer", nil, 50, 51, 0 }
    D.toy = {}
    for i = 1, NEED_OWN + NEED_PATTERNS + NEED_WORLD do needItem(D, i, need == "toys") end
    return D
end

-- the wide item and its droppers, only in the instance that measures them (more creatures change
-- every index and search figure the other instances hold)
local function addWide(D)
    D.item[WIDE] = { "Widely Dropped Scrap", 1, 0, 20, 15, 0, 0, 9990001 }
    local list = {}
    for i = 1, WIDE_SOURCES do
        local id = FIRST_DROPPER + i - 1
        D.npc[id] = { ("Budget Dropper %d"):format(i), nil, 10 + i % 40, 11 + i % 40, 0 }
        list[#list + 1], list[#list + 2] = id, 10 + (i * 37) % 9000
    end
    D.drop[WIDE] = list
    D.item[MIXED] = { "Widely Found Scrap", 1, 0, 20, 15, 0, 0, 9990001 }
    local drops, sellers = {}, {}
    for i = 1, WIDE_SOURCES / 2 do
        drops[#drops + 1], drops[#drops + 2] = FIRST_DROPPER + i - 1, 10 + (i * 37) % 9000
        sellers[#sellers + 1] = FIRST_DROPPER + WIDE_SOURCES / 2 + i - 1
    end
    D.drop[MIXED], D.vend[MIXED] = drops, sellers
    return D
end

-- Fire mock `mm`'s timers until `ready()` answers true, at most `n` times; `step()` first each time.
local function fireUntil(mm, n, ready, step)
    for _ = 1, n do
        if ready() then break end
        if step then step() end
        mm.__fireTimers()
    end
end

return function()
    local PB = dofile("tests/_kit/perf_budget.lua")
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local B = PB.new()
    local IDS = FDB.IDS

    local function spec(name, extra)
        local s = extra or {}
        s.ceilings = CEIL[name]
        return s
    end

    -- The invented data: the kit's fixture, plus NAMES items whose names all hold "in" (a two-letter
    -- query's worst case: every name is a hit), plus a creature dropping DROPS invented items.
    local function data(wide, common, need)
        local D = FDB.fixture()
        for i = 1, NAMES do
            D.item[FIRST_NAME + i - 1] = { ("Invented Name %05d"):format(i), 1 + i % 4, 0, 1 + i % 60, 15, 0, 0, 9990001 }
        end
        D.npc[HOARDER] = { "Fixture Budget Hoarder", nil, 30, 31, 0 }
        -- the trinkets are misc subclass 2 (companion pets), so Still need judges them (ItemSearch#16, IS16-1)
        for i = 1, DROPS do
            D.item[FIRST_DROP + i - 1] = { ("Invented Budget Trinket %d"):format(i), 2, 0, 30, 15, 2, 0, 9990001 }
            D.drop[FIRST_DROP + i - 1] = { HOARDER, 9000 - 40 * i }
        end
        if common then return addCommon(D) end
        if need then return addNeed(D, need) end
        if not wide then return D end
        return addWide(D)
    end

    -- A fresh instance over the fake (Full present), enabled, PLAYER_ENTERING_WORLD fired, ForeverDB
    -- NOT yet loaded. Answers NS, the mock, the fake handle and the counters a check samples.
    local function boot(extra, wide, common, need)
        local fake
        local NS, _, m = loadAddon{ mock = function(mm)
            fake = FDB.install(mm, { preset = "present", data = data(wide, common, need), full = "present" })
            if extra then extra(mm) end
            mm.GetCoinTextureString = function(copper) return tostring(copper) end
            -- every drop in the client's item cache, so a badge is worked out for it (NS-FIX-10)
            for i = 1, DROPS do
                mm.addItem("item:" .. (FIRST_DROP + i - 1), { name = ("Invented Budget Trinket %d"):format(i),
                    quality = 2, ilvl = 30, classID = 15, subClassID = 0 })
            end
            local info = mm.C_Item.GetItemInfo
            mm.C_Item.GetItemInfo = function(x)
                if type(x) == "number" then x = "item:" .. x end
                return info(x)
            end
        end }
        NS.addon:OnInitialize()
        NS.db.profile.skin.pickerSeen = true
        NS.addon:OnEnable()
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        -- the deterministic clock: every read 0.05 ms on (the stepped checks' step counts)
        local clk = 0
        m.debugprofilestop = function() clk = clk + 0.05 return clk end
        local made, painted = 0, 0
        local create = m.CreateFrame
        m.CreateFrame = function(...) made = made + 1 return create(...) end
        local ISG, GR = NS.ItemSearchGrid, NS.ItemSearchGroups
        for _, pair in ipairs({ { ISG, "PaintRow" }, { ISG, "PaintMatch" }, { GR, "PaintRow" } }) do
            local t, key = pair[1], pair[2]
            local real = t[key]
            t[key] = function(...) painted = painted + 1 return real(...) end
        end
        local api = PB.countCalls(m)
        local k = { api = api.count, frames = function() return made end, rows = function() return painted end,
            fdbLoads = function() return fake.loads + fake.fullLoads end }
        return NS, m, fake, k
    end

    -- ── the window ──────────────────────────────────────────────────────────────────────────
    local NS, m, _, k = boot()
    local W, NP, IS = NS.ItemSearchWindow, NS.NPCSearchPane, NS.ItemSearch
    B:open("isFirstOpen", function() W.Open() end, spec("isFirstOpen", { counters = k }))
    -- performance-§14: the open asks the load scheduler and paints its partial state; it never loads
    -- ForeverDB in its own frame
    assert(W.IsShown() and IS.State() == "loading" and IS.LoadPending(),
        "perf budgets: the first open loaded ForeverDB in its own frame, or asked nothing")
    local f = W.Frame()
    -- The frames after that ask, none an input's: the scheduler's base load (`fdbLoads` 1), the frame
    -- Search Master hears it in (the after-load work: Full asked, the creature stepper armed, the window
    -- repainted from its partial state), and Full's load in a frame of its own (`fdbLoads` 1).
    B:frame("isLoadFrame1", function() m.__fireTimers() end, spec("isLoadFrame1", { counters = k }))
    B:frame("isLandedFrame", function() m.__fireTimers() end, spec("isLandedFrame", { counters = k }))
    B:frame("isFullLoadFrame", function() m.__fireTimers() end, spec("isFullLoadFrame", { counters = k }))
    -- The stepped indexes, the item-name index over the 30,000 names among them (from LibKa0s v1.138.0,
    -- ForeverDB 10.3.2, LibKa0s#156, it is stepped and built first, and once the host steps SearchItems
    -- never builds it: IndexReady("itemNames")), and every other follow-up, frame by frame until the
    -- item names are ready, so the search checks below measure a search and not an empty index.
    for _ = 1, 40 do m.__fireTimers() end
    fireUntil(m, 400, function() return NS.ForeverDB.IndexReady("itemNames") end)
    assert(NS.ForeverDB.IndexReady("itemNames"), "perf budgets: the item-name index never became ready")
    W.ShowItem(IDS.blade)
    rawset(f.grid.scroll, "GetHeight", function() return SEEN end)
    B:repaint("isRepaint", function() W.Refresh() end, spec("isRepaint", { iters = 10, counters = k }))
    B:frame("isClose", function() W.Close() end, spec("isClose", { counters = k,
        setup = function() if not W.IsShown() then W.Open() end end }))
    m.__fireTimers()
    B:frame("isReopen", function() W.Open() end, spec("isReopen", { iters = 5, counters = k,
        setup = function() W.Close(); m.__fireTimers() end }))
    B:repaint("isApplySettings", function() W.ApplySettings() end, spec("isApplySettings", { iters = 10, counters = k }))

    -- the search
    B:repaint("searchTwoLetters", function() W.SetQuery("in"); W.SearchNow() end,
        spec("searchTwoLetters", { iters = 5, counters = k, setup = function() W.Clear() end }))
    B:repaint("matchSort", function() W.SortMatches("name") end, spec("matchSort", { iters = 5, counters = k,
        setup = function() W.SortMatches("best") end }))
    -- the search tabs (R6, LibKa0s#156, IR-IS-W2): a tab's click over a search every tab ran, and a
    -- keystroke's frame (the debounce's: the open tab's search alone) and the frame after (the next tab's)
    B:transition("searchTabSwitch", function() W.Frame().searchTabs.tabs.creatures:__fire("OnClick", "LeftButton") end,
        spec("searchTabSwitch", { iters = 6, counters = k, setup = function()
            W.Frame().searchTabs.tabs.items:__fire("OnClick", "LeftButton")
        end }))
    W.Frame().searchTabs.tabs.items:__fire("OnClick", "LeftButton")
    B:frame("searchKeystroke", function() m.__fireTimers() end, spec("searchKeystroke", { iters = 5, counters = k,
        setup = function() W.Clear(); m.__fireTimers(); W.SetQuery("in") end }))
    B:frame("searchTabLater", function() m.__fireTimers() end, spec("searchTabLater", { iters = 5, counters = k,
        setup = function() W.Clear(); m.__fireTimers(); W.SetQuery("in"); m.__fireTimers() end }))
    B:frame("searchClearMark", function() f.searchBox.clear:__fire("OnClick", "LeftButton") end,
        spec("searchClearMark", { iters = 5, counters = k,
            setup = function() f.searchBox:SetText("in"); W.SetQuery("in"); W.SearchNow() end }))
    B:transition("foldDown", function() W.ToggleFold() end, spec("foldDown", { iters = 5, counters = k,
        setup = function() if W.IsFolded() then W.ToggleFold() end end }))
    B:transition("unfoldPendingSearch", function() W.ToggleFold() end, spec("unfoldPendingSearch", {
        iters = 5, counters = k, setup = function()
            if W.IsFolded() then W.ToggleFold() end
            W.Clear()
            W.SetQuery("in")   -- typed, still in its debounce: the fold keeps it for the unfold
            W.ToggleFold()
        end }))
    -- the frame after that unfold: the search it kept, run then (PL-R-ItemSearch item 6)
    B:frame("unfoldSearchFrame", function() m.__fireTimers() end, spec("unfoldSearchFrame", { iters = 5,
        counters = k, setup = function()
            if W.IsFolded() then W.ToggleFold() end
            W.Clear()
            W.SetQuery("in")
            W.ToggleFold(); W.ToggleFold()
        end }))
    W.Clear()

    -- the item
    local other = IDS.pebble
    B:transition("itemShowCold", function() W.ShowItem(IDS.blade) end, spec("itemShowCold", { iters = 5,
        counters = k, setup = function() W.ShowItem(other); IS.Invalidate() end }))
    B:transition("itemShowWarm", function() W.ShowItem(IDS.blade) end, spec("itemShowWarm", { iters = 10,
        counters = k, setup = function() W.ShowItem(other) end }))
    for _, tab in ipairs(NS.ItemSearchTabs.ORDER) do
        local away = tab == "drops" and "crafting" or "drops"
        B:transition("itemTab_" .. tab, function() W.SelectTab(tab) end, spec("itemTab_" .. tab, { iters = 5,
            counters = k, setup = function() W.SelectTab(away) end }))
    end
    W.SelectTab("drops")
    B:repaint("itemSort", function() W.SortBy("drops", "level") end, spec("itemSort", { iters = 6, counters = k }))
    B:repaint("itemFilter", function() W.SetFilter("drops", "zone") end, spec("itemFilter", { iters = 6, counters = k }))
    B:repaint("itemReset", function() W.ResetView("drops") end, spec("itemReset", { iters = 5, counters = k,
        setup = function() W.SetFilter("drops", "band", true) end }))

    -- the creature
    W.ShowCreature(HOARDER)
    rawset(NP.frame.grid.scroll, "GetHeight", function() return SEEN end)
    B:transition("npcShowCold", function() W.ShowCreature(HOARDER) end, spec("npcShowCold", { iters = 5,
        counters = k, setup = function() W.ShowItem(IDS.blade); IS.Invalidate(); NP.Forget() end }))
    B:transition("npcShowWarm", function() W.ShowCreature(HOARDER) end, spec("npcShowWarm", { iters = 10,
        counters = k, setup = function() W.ShowItem(IDS.blade) end }))
    -- each tab on its first selection, over a creature that has it (the kit's creatures, the hoarder's
    -- Drops): the shown tab's rows are built on selection (IS13-8)
    local HAS = { npcDrops = HOARDER, npcQuests = IDS.gnoll, npcWhere = IDS.gnoll, npcRelated = IDS.gnoll,
        npcSells = IDS.vendor, npcTrains = IDS.trainer, npcSkins = IDS.stalker }
    for _, tab in ipairs(NS.NPCSearchTabs.ORDER.npc) do
        B:transition("npcTab_" .. tab, function() NP.SelectTab(tab) end, spec("npcTab_" .. tab, { counters = k,
            setup = function()
                W.ShowItem(IDS.blade); IS.Invalidate(); NP.Forget(); W.ShowCreature(HAS[tab])
                m.__fireTimers()   -- the frame after the show: its related groups read (PL-R-ItemSearch)
                NP.SelectTab(tab == "npcDrops" and "npcWhere" or "npcDrops")
            end }))
        assert(NP.ShownTab() == tab, ("perf budgets: %s is not shown over %d"):format(tab, HAS[tab]))
    end
    -- the frame after a cold creature show: its related groups read and the tab strip repainted
    -- (audit §5 item 5: out of the show's frame)
    B:frame("npcRelatedRead", function() m.__fireTimers() end, spec("npcRelatedRead", { iters = 5, counters = k,
        setup = function()
            W.ShowItem(IDS.blade); m.__fireTimers(); IS.Invalidate(); NP.Forget(); W.ShowCreature(IDS.gnoll)
        end }))
    W.ShowCreature(HOARDER)
    m.__fireTimers()
    NP.SelectTab("npcDrops")
    B:repaint("npcSort", function() NP.SortBy("npcDrops", "chance") end, spec("npcSort", { iters = 6, counters = k }))
    B:repaint("npcFilter", function() NP.SetFilter("npcDrops", "gray") end, spec("npcFilter", { iters = 6, counters = k }))
    NP.ResetView("npcDrops")
    B:transition("npcWorldFlip", function() NP.SetFilter("npcDrops", "world") end, spec("npcWorldFlip", {
        iters = 4, counters = k }))
    NP.ResetView("npcDrops")

    -- the quest
    B:transition("questShow", function() W.ShowQuest(IDS.errand) end, spec("questShow", { iters = 5,
        counters = k, setup = function() W.ShowItem(IDS.blade) end }))
    for _, tab in ipairs(NS.NPCSearchTabs.ORDER.quest) do
        B:transition("questTab_" .. tab, function() NP.SelectTab(tab) end, spec("questTab_" .. tab, { iters = 5,
            counters = k, setup = function()
                W.ShowQuest(IDS.errand)
                NP.SelectTab(tab == "questPeople" and "questRewards" or "questPeople")
            end }))
    end

    -- history: blade, the creature, the quest; back and forward over them
    W.ShowItem(IDS.blade); W.ShowCreature(HOARDER); W.ShowQuest(IDS.errand)
    B:transition("historyBack", function() W.Back() end, spec("historyBack", { iters = 4, counters = k,
        setup = function() W.Forward() end }))
    B:transition("historyForward", function() W.Forward() end, spec("historyForward", { iters = 4, counters = k,
        setup = function() W.Back() end }))

    -- the Wowhead link window
    B:open("wowheadFirstOpen", function() NS.Wowhead.Show("item", IDS.blade) end,
        spec("wowheadFirstOpen", { counters = k }))
    NS.Wowhead.Hide()

    -- reports: lines written to the debug console, lines printed in chat
    local lines = 0
    local kr = { api = k.api, frames = k.frames, lines = function() return lines end }
    B:frame("reportDiagnostics", function() lines = lines + (NS.DebugLog:RunDiagnostics() or 0) end,
        spec("reportDiagnostics", { counters = kr }))
    B:frame("reportList", function()
        local n = #m.prints
        NS.Slash:OnSlash("list")
        lines = lines + #m.prints - n
    end, spec("reportList", { counters = kr }))

    -- test mode, from a closed window (it opens it)
    W.Close(); m.__fireTimers()
    B:frame("testModeStart", function() NS.ToggleTestMode() end, spec("testModeStart", { counters = k }))
    assert(NS.IsTestMode(), "perf budgets: test mode did not start")
    B:frame("testModeEnd", function() NS.ToggleTestMode() end, spec("testModeEnd", { counters = k }))
    m.__fireTimers()

    -- ── the settings pages ──────────────────────────────────────────────────────────────────
    do
        local AceGUI = m.LibStub("AceGUI-3.0")
        local widgets, create = 0, AceGUI.Create
        AceGUI.Create = function(self, ...) widgets = widgets + 1 return create(self, ...) end
        local ks = { api = k.api, frames = k.frames, widgets = function() return widgets end }
        local function first(key)
            local ctx = NS.Helpers.__panelFor(key)
            assert(ctx, "perf budgets: no settings page " .. key)
            ctx.panel.__isTree = true
            ctx.panel:Show()
            ctx.panel:__fire("OnShow")
            return ctx
        end
        local function tabTo(ctx, tab)
            return function() ctx.activeTab = tab; NS.Helpers.RefreshPanel(ctx, true) end
        end
        local ctx
        B:open("settingsItemSearchFirst", function() ctx = first("itemSearch") end,
            spec("settingsItemSearchFirst", { counters = ks }))
        B:transition("settingsContentsTab", tabTo(ctx, "Contents"), spec("settingsContentsTab", { iters = 3,
            counters = ks, setup = tabTo(ctx, "Item tooltip") }))
        -- The section order's pooled list (ReorderPool, LibKa0s#161): a render of the tab it sits on
        -- makes no row and binds the six sections again (`built` 0, `binds` 6 exactly).
        local function pool(field)
            return function() local l = ctx.isSectionList; return l and l:Stats()[field] or 0 end
        end
        B:repaint("settingsSectionOrderRepaint", tabTo(ctx, "Contents"), spec("settingsSectionOrderRepaint",
            { iters = 3, counters = { api = k.api, frames = k.frames, widgets = ks.widgets,
                built = pool("built"), binds = pool("binds") } }))
        B:transition("settingsWaypointsTab", tabTo(ctx, "Waypoints"), spec("settingsWaypointsTab", { iters = 3,
            counters = ks, setup = tabTo(ctx, "Contents") }))
        ctx.panel:Hide()
        local cctx
        B:open("settingsCreaturesFirst", function() cctx = first("creatures") end,
            spec("settingsCreaturesFirst", { counters = ks }))
        B:transition("settingsCreaturesTab", tabTo(cctx, "Contents"), spec("settingsCreaturesTab", { iters = 3,
            counters = ks, setup = tabTo(cctx, "General") }))
        -- The creature Sections list (FU-IS-SECTLIST), the same pooled list: a render of its tab makes
        -- no row and binds the seven sections again.
        local function cpool(field)
            return function() local l = cctx.isSectionList; return l and l:Stats()[field] or 0 end
        end
        B:repaint("settingsCreatureSectionsRepaint", tabTo(cctx, "Contents"), spec("settingsCreatureSectionsRepaint",
            { iters = 3, counters = { api = k.api, frames = k.frames, widgets = ks.widgets,
                built = cpool("built"), binds = cpool("binds") } }))
        cctx.panel:Hide()
    end

    -- ── stepped work ────────────────────────────────────────────────────────────────────────
    do
        local reader, budget = NS.ForeverDB, NS.Constants.ITEM_SEARCH.INDEX_STEP.BUDGET
        B:stepped("npcIndexStep", function() return reader.PrepareIndexesStep(budget) == true end,
            spec("npcIndexStep", { counters = k, start = function()
                reader.__resetCreatures()
                reader.PrepareIndexesStep(0)   -- opted in again (the seam forgets it)
            end }))
        local NB = NS.NPCSearchBadges
        local function frame()
            m.__now = (m.__now or 0) + 0.016   -- a frame's GetTime
            m.__fireTimers()
            return not NB.State().armed
        end
        B:stepped("npcBadgesInView", frame, spec("npcBadgesInView", { counters = k, start = function()
            W.Open(); m.__fireTimers()
            IS.Invalidate()
            W.ShowCreature(HOARDER)
        end }))
        B:stepped("npcBadgeFill", frame, spec("npcBadgeFill", { counters = k, start = function()
            NP.SortBy("npcDrops", "badge")
        end }))
        NP.ResetView("npcDrops")
        W.Close(); m.__fireTimers()
    end

    -- ── the tooltip: the frame after the first item hover ───────────────────────────────────
    do
        local NS2, m2, _, k2 = boot()
        local tip = { lines = 0 }
        function tip.AddLine(self) self.lines = self.lines + 1 end
        function tip.AddDoubleLine(self) self.lines = self.lines + 1 end
        function tip.GetName() return "GameTooltip" end
        function tip.IsShown() return false end
        function tip.HookScript(self, script, fn) self[script] = fn end
        NS2.ItemSearchTip.OnTooltip(tip, { id = IDS.blade })
        assert(NS2.ItemSearch.LoadPending(), "perf budgets: the first hover left no load pending")
        B:frame("tipHoverLoadFrame", function() m2.__fireTimers() end, spec("tipHoverLoadFrame", { counters = k2 }))
    end

    -- ── the creature tooltip: a cold and a warm hover (PL-IS-14, ItemSearch#14) ─────────────────
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS3, m3, _, k3 = boot(function(mm) tdp = TDP.install(mm, { fonts = true }) end)
        NS3.db.profile.tooltip.badge = false
        NS3.ForeverDB.Available()
        assert(NS3.NPCSearch.Prepare(), "perf budgets: the creature indexes did not build")
        local tip = tdp.tooltip("GameTooltip")
        local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(HOARDER)
        B:frame("npcHoverCold", function() tdp.showUnit(tip, guid) end, spec("npcHoverCold", { iters = 5,
            counters = k3, setup = function() NS3.ItemSearch.Invalidate(); m3.__fireTimers() end }))
        B:frame("npcHoverWarm", function() tdp.showUnit(tip, guid) end, spec("npcHoverWarm", { iters = 10,
            counters = k3 }))
    end

    -- ── the creature tooltip over a creature with many common turn-ins (ItemSearch#15, IS15-4) ──────
    -- TURNIN's TURNINS quests reach it through the wide item alone, so the hover judges each one (one
    -- ItemSourceCounts read for the item, memoized for the session) and lists none of them. COLD empties
    -- the kept facts before each hover (the counts memo survives, as it does a recipe learned); WARM refills.
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS11, m11, _, k11 = boot(function(mm) tdp = TDP.install(mm, { fonts = true }) end, false, true)
        NS11.db.profile.tooltip.badge = false
        NS11.ForeverDB.Available()
        assert(NS11.NPCSearch.Prepare(), "perf budgets: the creature indexes did not build")
        local facts = NS11.NPCSearch.Get(TURNIN, { badge = false })
        assert(facts and facts.commonHidden == TURNINS, "perf budgets: the turn-in creature hid "
            .. tostring(facts and facts.commonHidden) .. " common turn-ins, not " .. TURNINS)
        local tip = tdp.tooltip("GameTooltip")
        local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(TURNIN)
        B:frame("npcHoverCommonCold", function() tdp.showUnit(tip, guid) end, spec("npcHoverCommonCold", { iters = 5,
            counters = k11, setup = function() NS11.ItemSearch.Invalidate(); m11.__fireTimers() end }))
        B:frame("npcHoverCommonWarm", function() tdp.showUnit(tip, guid) end, spec("npcHoverCommonWarm", { iters = 10,
            counters = k11 }))
    end

    -- ── the creature tooltip over a creature with many world-drop recipes (ItemSearch#16, IS16-4) ────
    -- NEEDY's NEED_WORLD recipes are world drops NEED_SOURCES creatures drop, so the hover reads each one's
    -- count (ForeverDB.ItemSourceCounts, memoized for the session) and judges none of them; its own uncached
    -- recipes are judged, and the twelve the scan reaches asked of the client once (the client says it has
    -- not loaded them: C_Item.IsItemDataCachedByID). COLD empties the kept facts before each hover (the
    -- counts memo and the asks survive, as they do a recipe learned; the first hover reads every count);
    -- WARM refills.
    -- The toys' pair (IS-TOY-2) is the same creature with its 150 world drops made toys (`need` "toys"):
    -- each one asked of ForeverDB.IsToy once, at the static build, and kept aside as a candidate the
    -- twelve asks (spent on the creature's own recipes) never reach, so the client is asked for the same
    -- twelve; and no world-drop count is read, since a toy has no world-drop rule.
    local function needHover(cold, warm, need)
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS12, m12, _, k12 = boot(function(mm)
            tdp = TDP.install(mm, { fonts = true })
            mm.C_Item.IsItemDataCachedByID = function(id)
                local d = mm.items["item:" .. id]
                return d ~= nil and (d.loadsNeeded or 0) == 0
            end
        end, false, false, need)
        NS12.db.profile.tooltip.badge = false
        NS12.ForeverDB.Available()
        assert(NS12.NPCSearch.Prepare(), "perf budgets: the creature indexes did not build")
        local tip = tdp.tooltip("GameTooltip")
        local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(NEEDY)
        B:frame(cold, function() tdp.showUnit(tip, guid) end, spec(cold, { iters = 5,
            counters = k12, setup = function() NS12.ItemSearch.Invalidate(); m12.__fireTimers() end }))
        local scan = NS12.Constants.ITEM_SEARCH.STILL_NEED_SCAN
        assert(#m12.loadRequests == scan, "perf budgets: the needy hover asked for " .. #m12.loadRequests
            .. " items, not the " .. scan .. " judged")
        B:frame(warm, function() tdp.showUnit(tip, guid) end, spec(warm, { iters = 10,
            counters = k12 }))
    end
    needHover("npcHoverNeedCold", "npcHoverNeedWarm", true)
    needHover("npcHoverToysCold", "npcHoverToysWarm", "toys")

    -- ── the creature tooltip's cold hover with Auctionator loaded (R5, IR-IS-T4; IR-IS-REV) ──────────
    -- the worth per kill prices every counted drop through Auctionator's public API v1 (a double that
    -- prices each of the HOARDER's DROPS by link, so each drop makes one read), on an instance of its own
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp, reads = nil, 0
        local api = {
            GetAuctionPriceByItemLink = function(_, link)
                reads = reads + 1
                local id = tonumber(tostring(link):match("item:(%d+)"))
                return id and 100 + id % 50 or nil
            end,
            GetAuctionPriceByItemID = function(_, id) reads = reads + 1; return 100 + id % 50 end,
        }
        local NS7, m7, _, k7 = boot(function(mm)
            tdp = TDP.install(mm, { fonts = true })
            mm.Auctionator = { API = { v1 = api } }
        end)
        NS7.db.profile.tooltip.badge = false
        NS7.ForeverDB.Available()
        assert(NS7.Compat.AuctionatorLoaded(), "perf budgets: the Auctionator double is not seen")
        assert(NS7.NPCSearch.Prepare(), "perf budgets: the creature indexes did not build")
        local tip = tdp.tooltip("GameTooltip")
        local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(HOARDER)
        B:frame("npcHoverColdAuction", function() tdp.showUnit(tip, guid) end, spec("npcHoverColdAuction", {
            iters = 5, counters = k7, setup = function() NS7.ItemSearch.Invalidate(); m7.__fireTimers() end }))
        assert(reads >= DROPS, "perf budgets: the cold hover read " .. reads .. " Auctionator prices, not every drop's")
    end

    -- ── the creature tooltip's item icons: 3 Top drops and 3 Still need rows (IR-IS-T3, R4) ──────
    -- The badge on (each edge in its verdict's tone) and every drop past the top rows judged a
    -- collectible you lack (the verdict engine's PeekJudge answered newCollect: the fixture's invented
    -- trinkets are companion pets in ForeverDB's class, so Still need judges them, IS16-1, but the client
    -- knows no pet for them), so the hover hangs six icon frames. FIRST is a fresh
    -- tooltip's first block (the six frames made); COLD and WARM as above.
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS6, m6, _, k6 = boot(function(mm) tdp = TDP.install(mm, { fonts = true }) end)
        NS6.db.profile.tooltip.badge = true
        NS6.ItemSearchVerdict.PeekJudge = function() return { collect = true, verdict = "newCollect" } end
        NS6.ForeverDB.Available()
        assert(NS6.NPCSearch.Prepare(), "perf budgets: the creature indexes did not build")
        local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(HOARDER)
        local tip
        B:frame("npcHoverIconsFirst", function() tdp.showUnit(tip, guid) end, spec("npcHoverIconsFirst", { iters = 1,
            counters = k6, setup = function() tip = tdp.tooltip("GameTooltip") end }))
        local icons = NS6.ItemSearchTipIcons.Of(tip)
        assert(icons and #icons == 6, "perf budgets: the 3+3 hover hung " .. tostring(icons and #icons) .. " icons, not 6")
        B:frame("npcHoverIconsCold", function() tdp.showUnit(tip, guid) end, spec("npcHoverIconsCold", { iters = 5,
            counters = k6, setup = function() NS6.ItemSearch.Invalidate(); m6.__fireTimers() end }))
        B:frame("npcHoverIconsWarm", function() tdp.showUnit(tip, guid) end, spec("npcHoverIconsWarm", { iters = 10,
            counters = k6 }))
    end

    -- ── the recipe index at idle and the first hovers after it (FU-IS-STUT1) ──────────────────────
    -- The session's first item hover read LibKa0s-Recipes-1.0's index (its crafting rows), which the
    -- library's sync fallback built whole in the hover's frame: itemHoverFirst, the hover with no idle
    -- build before it (the path a hover before the idle moment still takes). The idle job builds it a
    -- step a frame (recipeIndexStep, from the idle moment: the job's frame, then one IndexStep a frame);
    -- itemHoverFirstIdle and npcHoverIconsFirstIdle are the first item hover and the first creature
    -- hover with the badge on (3 Top drops and 3 Still need rows, as npcHoverIconsFirst) after it.
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS8, _, _, k8 = boot(function(mm) tdp = TDP.install(mm, { fonts = true }) end)
        NS8.ForeverDB.Available()
        assert(not NS8.Recipes.IndexReady(), "perf budgets: the recipe index was built before the first hover")
        local tip = tdp.tooltip("GameTooltip")
        B:frame("itemHoverFirst", function() tdp.show(tip, IDS.blade) end, spec("itemHoverFirst", { counters = k8 }))
        assert(NS8.Recipes.IndexReady(), "perf budgets: the first item hover did not read the recipe index")
    end
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS9, m9, _, k9 = boot(function(mm) tdp = TDP.install(mm, { fonts = true }) end)
        NS9.ForeverDB.Available()
        local R, S = NS9.Recipes, m9.LibStub("LibKa0s-Stepper-1.0")
        local function frame()
            m9.__now = (m9.__now or 0) + 0.016   -- a frame's GetTime (the stepper keeps out of a skipped one)
            m9.__fireTimers()
        end
        local k9s = { api = k9.api, frames = k9.frames }
        B:stepped("recipeIndexStep", function()
            frame()
            return R.IndexReady() == true
        end, spec("recipeIndexStep", { counters = k9s, start = function()
            -- the real clock: the library bounds a step by debugprofilestop, and the deterministic clock's
            -- 0.05 ms a read lets the whole build pass as one step (the step count then varies with the
            -- machine, so it has no ceiling; the largest step is judged against the 5 ms budget)
            m9.debugprofilestop = function() return os.clock() * 1000 end
            local idle = S.__idleFrame
            idle:GetScript("OnEvent")(idle, "PLAYER_ENTERING_WORLD")
            frame()   -- the idle moment: the job starts the stepper (its first step is the next frame's)
            assert(NS9.ItemSearch.RecipeStepper(), "perf budgets: the idle job started no recipe stepper")
        end }))
        local tip = tdp.tooltip("GameTooltip")
        B:frame("itemHoverFirstIdle", function() tdp.show(tip, IDS.blade) end, spec("itemHoverFirstIdle",
            { counters = k9 }))
    end
    do
        local TDP = dofile("tests/mock_tooltip_data.lua")
        local tdp
        local NS10, m10, _, k10 = boot(function(mm) tdp = TDP.install(mm, { fonts = true }) end)
        NS10.db.profile.tooltip.badge = true
        NS10.ItemSearchVerdict.PeekJudge = function() return { collect = true, verdict = "newCollect" } end
        NS10.ForeverDB.Available()
        assert(NS10.NPCSearch.Prepare(), "perf budgets: the creature indexes did not build")
        local S = m10.LibStub("LibKa0s-Stepper-1.0")
        local idle = S.__idleFrame
        idle:GetScript("OnEvent")(idle, "PLAYER_ENTERING_WORLD")
        fireUntil(m10, 200, function() return NS10.Recipes.IndexReady() end,
            function() m10.__now = (m10.__now or 0) + 0.016 end)
        assert(NS10.Recipes.IndexReady(), "perf budgets: the idle recipe build never finished")
        local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(HOARDER)
        local tip = tdp.tooltip("GameTooltip")
        B:frame("npcHoverIconsFirstIdle", function() tdp.showUnit(tip, guid) end, spec("npcHoverIconsFirstIdle",
            { counters = k10 }))
    end

    -- ── the audit's row 12 (F7): a cold show of an item WIDE_SOURCES invented creatures drop ─────────
    -- every source built and sorted in the show's frame (the library's ItemSources), on an instance of
    -- its own
    do
        local NS4, m4, _, k4 = boot(nil, true)
        local W4, IS4 = NS4.ItemSearchWindow, NS4.ItemSearch
        W4.Open()
        for _ = 1, 40 do m4.__fireTimers() end
        W4.ShowItem(IDS.pebble)
        rawset(W4.Frame().grid.scroll, "GetHeight", function() return SEEN end)
        B:transition("itemShowColdMany", function() W4.ShowItem(WIDE) end, spec("itemShowColdMany", { iters = 5,
            counters = k4, setup = function() W4.ShowItem(IDS.pebble); IS4.Invalidate() end }))
        -- the lazy tabs (IR-IS-W6, spec §3.6): a cold show of the item whose 300 sources fill two tabs
        -- builds the open tab's rows alone (Drops from, picked before the pebble shows), then Sold by's
        -- first pick builds its own
        local function coldMixed()
            W4.SelectTab("drops"); W4.ShowItem(IDS.pebble); IS4.Invalidate()
        end
        B:transition("itemShowColdMixed", function() W4.ShowItem(MIXED) end, spec("itemShowColdMixed", { iters = 5,
            counters = k4, setup = coldMixed }))
        assert(W4.ShownTab() == "drops", "perf budgets: the mixed item opened " .. tostring(W4.ShownTab()))
        B:transition("itemTabFirstBuild", function() W4.Frame().tabs.vendors:__fire("OnClick", "LeftButton") end,
            spec("itemTabFirstBuild", { iters = 5, counters = k4,
                setup = function() coldMixed(); W4.ShowItem(MIXED) end }))
        assert(W4.ShownTab() == "vendors", "perf budgets: Sold by's pick showed " .. tostring(W4.ShownTab()))
    end

    B:finish(true)
    return B:overCount()
end
