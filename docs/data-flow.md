# Data flow — Ka0s Search Master

What runs, and when.

```
login ──► OnInitialize ──► OnEnable ──► dispatcher registers NS.FEATURE_EVENTS; NS.STAND_UP runs
                              │            (the verdict engine stands up and reads your gear)
                              └──► the tooltip blocks' post calls are hooked, Item and Unit
                                   (LibKa0s-TooltipBlock-1.0's HookType; a stand-down unhooks both,
                                   a stand-up hooks them again)

PLAYER_ENTERING_WORLD (first) ──► the pre-rename keys moved to the Search Master commands
                                  (IK.MoveOldBindings), then the Search Master key's one-time Ctrl-Alt-S
                                  and the Wowhead key's Ctrl-Alt-W defaults (out of combat); ForeverDB
                                  is not loaded here (clients-§11)

stand-up (OnEnable's included) ──► IS.Schedule: Search Master's wish to LibKa0s-ForeverDB-1.0's shared
              scheduler, which loads the base at its idle moment some 5 s after login (LibKa0s#150), out
              of combat, on a frame of its own; Full only on use (fullDB "window")

first use ──► IS.Ask ──► RequestLoad brings the load forward: it lands on a later frame, never inside
              │          the caller, out of combat (in combat it waits for PLAYER_REGEN_ENABLED); then
              │          the two session indexes, one per frame
              ├── the first item hover (no block yet)
              └── the window's first open or show (`/sm search`, the key, the launcher), which shows
                  "ForeverDB: loading…" until the load lands

ADDON_LOADED "ForeverDB_Full" (another addon's load), the base's own load, a stand-up ──► IS.NoticeFull:
              Full already in ──► the per-item cache and the spot memo emptied once (never a load),
                                  and NPC Search's creature, related and quest caches with them

item hover ──► TooltipDataProcessor post call ──► IS.Get(itemID) (cached static facts + live reads)
           (the static facts' quests: QuestsForItem's objectives, then QuestsSourcingItem's quests the
            item is the source item of, once per quest; StartsQuest; RewardFrom: IS.QuestLinks)
           ──► IVD.For: the badge (its memo; the gear part from NS.VerdictEngine:Judge)
           ──► ISC.Lines: the tooltip's kept lines when nothing they read moved, else IST.Lines
               built and kept (modules/ItemSearchTipCache.lua, one entry per tooltip)
           ──► the block's lines and the pill, written into the tooltip (each row under the reasons'
               bullet; the label, headings and body at tooltip.labelSize / headingSize / bodySize,
               read per paint; the clear and the hide put every changed font back; the pill from
               modules/ItemSearchTipBadge.lua, its size, flags and colors from tooltip.badge*)

creature hover ──► TooltipDataProcessor post call (Unit) ──► gates: addon up, tooltip.enabled,
           │       creatures.enabled, ForeverDB loaded, writable, a creature GUID (IsSecret first),
           │       creatures.modifier held
           ├── ForeverDB not yet asked ──► IS.Ask the next frame and NPC.PrepareSoon; nothing drawn
           ├── no creature index built yet ──► NPC.PrepareSoon; nothing drawn
           │      the stepper (modules/NPCSearch.lua, NS-FIX-3): one PrepareIndexesStep of 5 ms a frame,
           │      from the frame after any load, out of combat (else it waits for PLAYER_REGEN_ENABLED),
           │      until done ──► the creature caches emptied, an open window on a creature or quest
           │      repainted (after the first build, its last search run again)
           ├── a rebuild stepping (ForeverDB_Full loaded) ──► drawn from the indexes built before
           └──► NPC.Get(npcID): the kept static facts (one per creature, NPC.StaticFacts over the
                library's DropsOf, QuestsOf, VendorItems, Trains, SkinsInto, Rare, Money, ...) + NPC.Live
                (the quest-log set, level, race, class, faction, ranks, the verdict glyphs; the common
                turn-ins left out of Quests by ItemSourceCounts' memoized counts, ItemSearch#15; Still
                need's recipes, pets, mounts and toys (IsToy, IS-TOY-2), its world-drop recipes left out by the same counts, and
                the judged uncached ones asked of the client once, their arrival refilling the tooltip,
                ItemSearch#16)
           ──► the lines cache (modules/NPCSearchTipCache.lua) or NT.Lines ──► IST.Paint through the
               item block's block: label facts, In your log (ItemSearch#17), Quests, Top drops, Still need, Worth per kill, Sells,
               Trains, Skinned into, the key hint

QUEST_LOG_UPDATE ──► NPC Search's quest-log set marked stale; read once on its next ask

/sm toggle, the keys, the launcher ──► NS.Window ──► the Search Master window
    search box ──► 0.25 s debounce ──► the open search tab's search alone (only once loaded):
               SearchItems, SearchNPCs or SearchQuests, each behind its switch ──► its matches
               ──► the other tabs' searches a frame each ──► their counts (Items n | NPCs n | Quests n)
               ──► "Indexing…" while the tab's index builds; the stepper searches again once it is ready
    a match ──► IS.Get ──► ItemSearchCells' rows per tab ──► the grid; the verdict panel on the Items tab, held or not (FU-IS-PANE)
    a creature ──► NPC.Get + NPC.RelatedOf ──► NPCSearchCells' rows per tab ──► NPCSearchPane's tabs
    a quest ──► NPC.Quest ──► the quest view's tabs (Start and end, Objectives, Rewards)
    every show (a match, a row's click, /sm npc, the key over a creature) ──► pushed on the session
                history; the back and forward marks walk it (50 subjects)
    first open of a session ──► ForeverDB_Full may load (its setting, out of combat, while it stays open)
    every open ──► NPC.PrepareSoon: the creature indexes step from the frame after the loads; the
                creature and quest tabs (and search groups) answer from the indexes built so far
                (none the first time, the base's while Full's rebuild steps), then repaint when it ends
    open and close ──► LibKa0s-Widgets-1.0's fader (NS.FadeShow / NS.FadeHide; general.fade*, FF-2)
    the minimize mark ──► the fold (window.minimized): body and grip hidden, the search and retry
                          timers stopped until the expand (MIN-IS); a locked window has no grip

MERCHANT_SHOW / MERCHANT_UPDATE ──► the prices it shows recorded (global.prices)
TRADE_SKILL_SHOW ──► the profession window's recipes the shipped table lacks, learned
gear, bags, talents ──► NS.VerdictEngine (0.5 s throttle) ──► onChange("gear") ──► GEAR_CHANGED
                                                         ──► the verdict panel repaints
quests, skills, levels, collections ──► the badge memo goes stale (IVD.Bump)
```

- **The reads never load.** Every ForeverDB read goes through `NS.ItemSearch.Get` or the reader only
  while `NS.ItemSearch.State()` is `loaded`; a tooltip or a window never asks for the 12 MB load.
- **Test mode** swaps the reader (`IS.Reader`) for modules/TestMode.lua's canned one and answers
  `loaded`: the window opens on the canned set, the sample tooltip shows the canned block, and its end
  (or combat, or a stand-down) clears both and empties the cache. While it is on, every tooltip block
  (the sample and any item hovered, all answered from the canned reader) carries the line *Test data:
  these sources are made up* under its label, the block's own marker (preview-mode, v2.86.0), since
  the window's strip does not reach a tooltip. With the window switched off (`window.enabled`) test
  mode does not start: `NS.ToggleTestMode` prints the window's own refusal (*Search Master's window is
  switched off.*) once and answers false before anything flips, so the `test` verb, the launcher's
  Test mode entry and the Master-controls box refuse alike and the box re-reads unticked (review
  F-008). Switching the window off while test mode is on leaves test mode on until it ends. Three
  more answers stand in for the client while it is on, for canned ids only (TS-1, TS-2 of
  docs/test-sim/2026-12-09): `NS.TestMode.Held` gives the count the verdict panel reads, so the panel
  shows; `NS.TestMode.QuestState` gives each canned quest's state to the quest-state reader in
  modules/ItemSearch.lua; and `NS.TestMode.ClientFacts` gives the sell price, bind type and auction
  price `IVD.ClientFacts` reads. So the five badge words come out the same on every character, and
  `IS.Verdict` stays pure.
- **NPC Search's reads** (ItemSearch#10) follow the same rule: `NS.NPCSearch` reads the library's
  creature lookups only while `IS.State()` is `loaded`, keeps a creature's static facts only when the
  answer was whole (a lookup refused in combat leaves them `partial`, read again next time), and
  `IS.Invalidate` empties its caches with the item cache. In test mode the canned reader answers the
  creature members too (`modules/TestModeCreatures.lua`, every value invented): the window lists the
  sample creatures and quests, and showing a sample creature puts up a sample tooltip with its
  creature block beside the window (`NS.NPCSearchTip.Sample`), taken down by another subject, test
  mode's end or a stand-down.
- **The verdict engine** is LibKa0s-Verdict-1.0's instance (`core/VerdictSetup.lua`, `client =
  "forever"`): its events are rows of the one dispatcher, its config the six `comparison.*` values
  read per judgment.
- `enabled = false` (or a perf capture) stands the addon down through the one latch: every
  `NS.STAND_DOWN` step runs (the window closes, a load waiting for combat is dropped, the engine drops its
  timers and caches, test mode ends, both tooltip hooks come off and the block releases what it hung), every event and message is unregistered and every timer
  canceled; standing up re-registers from current state and runs `NS.STAND_UP`. A step that raises
  is logged on the `Init` debug category and the rest still run, the teardown included, and the first
  error is raised once the edge's work is done (IS-40), so one broken step cannot strand the addon
  half torn down.

The README's `## How the search and the badge work` is the player-facing version of this page.

## Design notes

How the addon builds its indexes and draws the creature, quest and item views. These paragraphs sat in
ARCHITECTURE.md's Taint Notes until 2026-12-25, when that section passed the hub's ~60-line limit
(documentation-§3).

**Common turn-in quests (ItemSearch#15).** A quest reaches a creature that is not its giver, ender or
kill target through the drops it wants; when every one of those is a trade good 100 or more creatures
drop (`C.ITEM_SEARCH.COMMON_DROPPERS`; LibKa0s-ForeverDB-1.0's `ItemSourceCounts`, read from whatever is
loaded, the base and Full once it is in) and none is a quest item, the quest is a common turn-in
(`NPC.CommonTurnIn`, the owner's live rule: no shipped list, so nothing to re-derive per build).
`NPC.LiveQuests` leaves it out of the creature tooltip's Quests by the owner's precedence (a quest in your
log, Never hide, Always hide, the rule while `creatures.hideCommon` is on) and hands the left-out rows to
`NPC.LiveDrops`, so Top drops' quest marks and order, Worth per kill and the in-log line do not change.
The tooltip says nothing of them (the owner's option A). The window's facts keep them, marked `common`,
behind the Quests tab's Common turn-ins filter. The counts are memoized per item for the session
(`modules/NPCSearch.lua`), emptied when ForeverDB_Full comes in or the reader changes.

**In your log (ItemSearch#17, the owner's rulings of 2026-12-24).** Every quest in your log, ready to turn
in too, leaves the creature tooltip's Quests for a section of its own, In your log
(`creatures.sections.inLog`, on), first in `NT.ORDER`. Each quest is a block (`NT.Lines`' `inLogLines`):
the title line (the quest's mark and title in `is.inLog`, the green `?` and the good tone once ready; no
level, nothing on the right), then one objective sub-line per objective the creature answers
(`NPC.QuestProgress`, which carries the objective's own text and a loot objective's item id): a loot one
reads "3/10 Okra (48%)", the creature's drop chance for that item in `IS.Percent`'s words ("(?)" unknown),
a kill one "4/20 Harvest Golem slain". A ready quest has one "turn in" sub-line; a quest the creature only
gives or takes in (or one whose objectives the client did not answer) one muted relation sub-line
("starts here", "ends here", "loot", "kill"). A sub-line's color says how far along it is (option A):
four owner tokens, `is.objTodo` (0/Y, #ff8080), `is.objProgress` (X/Y or no count, #ffe680), `is.objDone`
(Y/Y, #7dff7d) and `is.objTurnIn` ("turn in", #80d8ff), C.TONE's `objTodo`, `objProgress`, `objDone` and
`objTurnIn`; the count is always written, so no state rests on color alone. Top drops' "for <quest> (in
your log)" line keeps its words and takes the tone of that quest's objective for the item (`objDone` for
a ready quest, `objProgress` with none matching). A sub-line starts under the title's first letter: the
title's lead (indent, mark, space) is measured at paint on the icon room's probe, the spacer asked at
that width corrected as FU-IS-GAP2's room is (`NS.ItemSearchTipIcons`' THE LEAD, kept per tooltip, font
and lead; `C.ITEM_SEARCH.TIP_ICON.LEAD` asked when no measure answers). The section's cap
(`tooltip.rows`) and its "and N more" count quests, not lines; an empty section draws no heading. Quests
keeps every other row (to pick up, too low, done while Hide completed quests is off). The window's Quests
tab is unchanged; it already lists the quests in your log first.

The creature block (NPC Search) keeps the same rules on the Unit post call. The creature id comes from
the unit's GUID (`data.guid`, else the tooltip's `GetUnit` through `UnitGUID`), and the GUID meets
`IsSecret` before any string work (`NS.Compat.CreatureIDFromGUID`): a secret GUID, a player, a pet or
any other kind gets no block. The block never loads ForeverDB and never builds a reverse index inside
the post call: the first creature hover asks the scheduler for ForeverDB (`IS.Ask`) and arms the
creature indexes' stepper (`NS.NPCSearch.PrepareSoon`), and a hover before any index build ended draws
nothing.

**The stepped index build (NS-FIX-3).** The creature lookups' reverse indexes are built a few
milliseconds a frame, never in one go: built in one go over ForeverDB_Full (1.67 million drop pairs)
they froze the client for most of a second, and the owner saw a 5-7 s freeze on the Search Master key
over a creature. Search Master opts in to the library's stepped build at its stand-up (`NPC.OptIn`, the
first `PrepareIndexesStep` call, before any load of its own), so no lookup ever builds an index after
that: a lookup answers from the index last built (the base's while Full's rebuild steps) or, before any
build, as unavailable. The stepper is a chain of cancelable next-frame `C_Timer.NewTimer` handles, one
`PrepareIndexesStep(C.ITEM_SEARCH.INDEX_STEP.BUDGET)` call (5 ms) a frame, re-armed while the library
answers `pending`. It is armed by a creature hover, the window's open, and a cache clear, but once a
build has ended only when ForeverDB_Full's state differs from the one that build read (`IS.FullIn`;
NS-FIX-9: before, every show and every cache clear took one empty step, the stray "index step 335" of
the owner's 2026-12-19 log). Each later run's first step writes an `index step <n> after the build`
`[TIMING]` line, however cheap, so a stray step shows in the console (NS-FIX-9 review). It steps only once `IS.State()` is `loaded`, never in a frame where ForeverDB
or ForeverDB_Full loaded (`IS.LoadPending`, `IS.FullPending`, `IS.JustLoaded`: it waits a frame), never
in combat (it waits for `PLAYER_REGEN_ENABLED`, the progress kept in the library), and never while
stood down (the stand-down cancels the pending handle). When a run that had work ends, NPC Search's
kept creatures, related groups and quest views are emptied and an open window showing a creature or a
quest repaints (`W.Refresh`, `onFull`'s path), so Full's rows replace the base's; after the session's
first build the window's last search runs again (`W.SearchAgain`). `NPC.Prepare` (the one-go
`PrepareIndexes`) stays for the tests and the perf scenarios; no production path calls it. The block
shares the item block's guard, so neither re-enters the other.

**The virtual rows (NS-FIX-9).** The owner's second `[TIMING]` log (2026-12-19) measured the first
Ctrl-Alt-S over creature 7444 (577 drops) at 474 ms, 462 ms of it the paint, which built, placed,
refonted and painted a row frame for every drop; each reopen painted for 140-210 ms. Every table of the
window (`modules/ItemSearchGrid.lua`, the item tabs and the creature and quest tabs alike) now paints
only the rows in view plus `ISG.BUFFER` (4) each side (`ISG.ViewRange`, from the scroll offset and the
scroll frame's height; `ISG.FALLBACK_ROWS` (40) from the top while the frame has no height yet). The
content keeps the height of every row, so the scroll bar is true. A scroll (`OnVerticalScroll`: the
wheel, the bar, a drag) or a new height (`OnSizeChanged`) runs `ISG.Scrolled`, which parks the row
frames that left the view (hidden, still the pool's, taken back by the next full paint's `ReleaseAll`)
and paints only the rows that came in; a row still in view is not touched. `ISG.RepaintRows` paints the
rows in view again in place when their data changed (a badge came in), with nothing sorted or moved.
A row keeps every behavior it had (its tooltip, click, link, pin, font, stripe and the window's
selection look), since it is painted by the same `ISG.PaintRow`. `ISG.Rows` (the tests' `TableRows`)
answers the rows painted now.

**One column grammar (IR-IS-W5, ruling R9, spec §3.5).** Every tab of the three modes reads the
name with its icon first, then kind, level, zone, the number, For you, and the pin last on a tab whose
rows have a place; the shared widths live in `TABS.WIDTH` (Level 64, Chance 120, money 84, For you 110,
Verdict 76, pin 28). The grid paints a text cell's extras at paint, never at build: `iconItem` or
`iconSpell` (the icon at the cell's left, cropped 0.08 through LibKa0s-Core's `SetIcon`), `mark` (the
quest mark before the title), `craft` (the recipe's skill-up glyph before its name) and `tag` (a word
after the text in its tone: `ISC.CreatureCell`'s Rare, Elite, Rare Elite or Boss). A row's pin takes
its `spot`, or a `lazySpot` (a function and its two arguments) worked out at the row's first paint and
kept on the row (`ISG.SpotOf`), so a Related list of thousands of rows builds no spot. The creature's
Worth per kill joined its header's one facts line (`NP.WorthText`, `B.CreatureLine`'s `worth`), its
hover button laid over that line. Crafting has no pin: neither ForeverDB nor LibKa0s maps a recipe to
the trainers who teach it.

**The window's creature badges (NS-FIX-8, NS-FIX-9).** The owner's `[TIMING]` log of 2026-12-19
measured Ctrl-Alt-S over a creature with 540 drops at 11.7 s in one frame, 11.2 s of it the verdict
badge of every drop. NS-FIX-8 stepped them: 20 in the show's frame, then 8 ms or 40 badges a frame,
always at least one, until every drop had its badge. The owner's second log measured some 19 ms a badge
in game (offline 1.2 ms), so that stepper took one badge a frame at 19 ms for seconds: 300 fps down to
40. `modules/NPCSearchBadges.lua` owns a creature's drop badges:

- *The badge* is the item tooltip's verdict (`IVD.ForBadge`, the same memo as `IVD.For`) over
  `IS.BadgeFacts`: IS.Get's facts when its cache keeps the item, else `IS.BadgeStatic`'s lighter facts
  (the item, its quests, the quest it starts, its vendors and its crafting: what the verdict reads),
  with no drop, gathering, reward or skinning rows. They are kept apart from IS.Get's cache (at most
  `C.ITEM_SEARCH.BADGE_STEP.MEMO_CAP`) and emptied with it. The verdict engine's judge is read through
  `IVD.PeekJudge` (its `ReadFacts` and `JudgeFacts`): no item load, no entry in the engine's item-facts
  cache, and no score retry. A badge's time is kept in parts (`NB.TakeParts`: `facts`, `read` for the
  engine's `ReadFacts`, `judge` for its `JudgeFacts`, timed through `IVD.SetPartsSink`, and `rest`) for
  the `[TIMING]` lines.
- *The memo* keeps each item's badge answer until its retry time while the client had not cached the
  item or Pawn had not scored it, and for gear while your gear's signature stands: a reopen or a
  repaint of the same creature works nothing out. The creature tooltip's few badges read and fill the
  same memo. Its generations (NS-FIX-12, the owner's ruling of 2026-12-19: badges survive the quest log
  updates that cannot change them): `IVD.Bump(questOnly)` moves `IVD.Generation` on every bump, and
  `IVD.SteadyGeneration` on every bump but a quest-only one (`QUEST_LOG_UPDATE`, `QUEST_TURNED_IN`).
  The memo empties when the steady generation moves (a skill, a level, a recipe, a collectible, the
  auction house shut, a spell, and every `IS.Invalidate`). An entry is *quest-linked* when the facts
  it was worked out from carry a quest row (`facts.quests`: `QuestsForItem` and `QuestsSourcingItem`)
  or a quest the item starts (`facts.startsQuest`), or when there are no facts to tell; it records
  `IVD.Generation` and is stale once that moves. The verdict reads the quest state only through those
  two (`questPart`, `trivial` and the confidence's `questsAnswered` in `modules/ItemSearchVerdict.lua`):
  the quest item's floor reads the quest part's sum, 0 without them, and the client's facts and the
  gear and collection judges read no quest. Every other caller of `IVD.Generation` (the tip caches,
  the verdict panel, Still need) is unchanged.
- *The uncached (NS-FIX-10).* The owner's report of 2026-12-19 (WoW Forever, creature 7431): Tiger
  Meat and three other drops read Hold in the window while the item tooltip said Auction 75, and
  corrected only after a hover loaded them. A badge is never worked out from an item the client has
  not loaded: without it `IVD.ClientFacts` knows no sell price, auction or bind, and the verdict says a
  plain Hold. `NB.Badge` asks `IVD.ClientCached` first (`Compat.ItemCached`, a `GetItemInfo` read that
  builds no table, skipped for an item `C_Item.IsItemDataCachedByID` calls unloaded so the ask never
  loads it, FU-IS-FLOOD; test mode's canned items count as loaded), and an item not loaded answers pending:
  the muted `...`, last under the Badge sort, nothing kept in the memo. The window's badges (the
  show's first ones and the pass's) ask the client for the item (`Compat.RequestItem`) at most once an
  item a window show, a visit counting toward the pass's `MOST`, and the item then waits: `NB.Want`
  leaves waiting items out of the pass's lists, so the pass never spins on them. Its arrival
  (`GET_ITEM_INFO_RECEIVED` or `ITEM_DATA_LOAD_RESULT` with success, both `NS.FEATURE_EVENTS` rows
  registered through `NS.SafeRegisterEvent`, so a client without one keeps the other) for a waiting
  item is collected and handed on the next frame, all of a frame's arrivals at once, to
  `NP.Arrived`: the arrived drops still pending go to the pass (`NB.Want` with `keepFill`, the fill
  left as it is), wherever their rows now sit, and land in place (`NP.BadgesLanded`; no re-sort, no
  repaint). Only rows that were on screen asked, so these are few; under the Badge sort a pending drop
  sits last, off screen, and still settles (NS-FIX-10 review). Only the pass over the rows on screen
  asks the client for an item: the Badge sort's fill leaves out every item the client has not loaded,
  so it asks for nothing off screen and never ends with a drop it could still work out. An arrival for
  an item not pending does nothing; the window's hide forgets what it asked
  (`NB.Hidden`), so a hidden window does nothing; the pass waits out combat as ever. The verdict's own
  memo (`IVD.For`) marks an answer worked out from an uncached item, and that answer is stale as soon
  as the client has the item, for the item tooltip too. The creature tooltip asks for nothing: an
  uncached drop there shows no badge glyph yet. A gear item whose Pawn score is still pending keeps
  NS-FIX-8's rule (kept until its retry time, worked out again at the next paint of its row after
  that): the item is loaded, only the scorer is not ready, and the item tooltip's judge answers the
  same unscored verdict until it is. Once the score settles the badge can trail the tooltip until
  its retry time (`C.ITEM_SEARCH.VERDICT.RETRY`, 1 s) has passed and its row paints again (an open
  owner call).
- *The show.* The window's creature view (`NP.CreatureFacts`) works out at most
  `C.ITEM_SEARCH.BADGE_STEP.FIRST` (20) badges in its own frame, and none once `SHOW_BUDGET` (8) ms of
  them are spent on the real clock (`NPC.Me`'s `badgeBudget`); it reads the kept ones past them and
  marks the rest `badgePending` (a muted `...` in the Verdict column, no sort key, so the Verdict sort puts
  them last).
- *The pass, for the rows in view only.* Each paint of the Drops tab's rows in view, a scroll's
  included (the grid's `onView`), hands the pending drops on screen, in the view's order, to the pass
  (`NP.InView`, `NB.Want`); any other tab wants nothing. "On screen" is `ISG.ViewRange`'s strict range,
  without the buffer: the buffer's rows are painted, and their badges wait until they scroll on
  (NS-FIX-9 review; with the buffer each scroll stop worked out up to 8 badges off screen). Nothing works out a badge off screen, except
  while the tab is sorted by Badge, which needs every badge: then the rest are wanted after the rows in
  view (the fill). One chain of cancelable next-frame `C_Timer.NewTimer` handles works them out under a
  hard average cap on the real clock: a badge runs only while the credit is above zero and its real
  cost comes off it, and at most `MOST` run a frame, so a badge dearer than the credit leaves it in
  debt and the next frames idle. The rows in view (`VIEW`) earn 6 ms of credit a frame (never more
  than 6 banked, 10 badges a frame): at the owner's 19 ms a badge, one every third frame. The fill
  (`FILL`, NS-FIX-13, the owner's ruling of 2026-12-19: the Badge sort took some 1.5 minutes over 577
  drops at 60 fps) earns a share of the real time instead of a fixed credit a frame: `SHARE` (0.5) of
  the ms since the pass's last frame, at least `FLOOR` (0.25 ms) a frame so a clock that does not move
  still goes on, never more than `BANK` (8 ms) banked, 16 badges a frame at most. Its pace so follows
  the real time, not the frame rate, and Search Master takes about half the time while it runs. Within a
  frame it starts no badge, after its first, that its last badge's cost says would carry the frame's
  work past `SLICE` (8 ms); one badge dearer than that still runs alone, since a badge cannot be split.
  At 4 ms a badge the fill over 577 drops takes some 4.6 s at 300 fps (about 150 fps meanwhile), and
  two badges a frame at 60 fps: some 4.8 s where the frame has the idle time, some 7 s where the
  client already takes the whole 16.7 ms. Never in a frame where
  ForeverDB or ForeverDB_Full loaded (`IS.LoadedThisFrame`), never in combat (it waits for
  `PLAYER_REGEN_ENABLED`). Each frame's badges land in the pane's built rows in place (the cell and the
  Badge sort key) and the rows in view among them repaint (`NP.BadgesLanded`, `ISG.RepaintRows`). While
  the fill runs, the section header reads "Reading badges: n left" (muted, in place of the sort note),
  and its end sorts the tab once, view only (`NP.BadgesIn`). A stand-down, the window hiding (an
  `OnHide` hook and each frame's check) and the window showing another subject cancel the pass.
- *Still need* (the creature tooltip) asks the verdict engine's collection judge, kept per item under
  the verdict's generation, for at most `C.ITEM_SEARCH.STILL_NEED_SCAN` (12) candidates past the
  top rows, most likely first; the window draws no Still need and asks none, nor does a hover with the
  section switched off (`creatures.sections.stillNeed`, the live context's `stillNeed`, IS13-R2).
  ItemSearch#16 (the owner's rulings of 2026-12-24): the candidates are recipes, companion pets and mounts
  (misc subclasses 2 and 5), so lockboxes, junk and items of unknown class spend no ask (IS16-1), and toys
  (IS-TOY-2, the owner's rulings of 2026-12-24): ForeverDB's class cannot tell a toy from a lockbox, so
  `NPC.StaticFacts` marks a drop `toy` when the reader's `IsToy` (LibKa0s-ForeverDB-1.0 11, ForeverDB's
  `toy` table) names it, once per drop at the static build; a reader without `IsToy` (test mode's) marks
  none. Whether the player lacks a toy stays the verdict engine's call (`C_ToyBox.GetToyInfo`,
  `PlayerHasToy`), the same `collect` as a pet's or a mount's, and a toy has no world-drop rule. A world-drop recipe (`NPC.WorldRecipe`: a world drop `C.ITEM_SEARCH.WORLD_DROPPERS`, 20,
  or more creatures drop, through the common turn-in rule's memoized `ItemSourceCounts`) is left out unless
  `creatures.stillNeedWorld` is on, and then judged after every one of the creature's own finds (IS16-2).
  A judged candidate the client has not loaded (`C_Item.IsItemDataCachedByID` says so) is asked of the
  client once a session (`Compat.RequestItem`), so a hover asks for at most 12 items and only ones it
  judged; their arrival moves `NPC.NeedGeneration` a frame later (the creature lines cache keys on it) and
  refills the open creature tooltip (`NT.RefreshOpen`, `Compat.RefreshTooltip`: its `RefreshData`, out of
  combat, while it still shows that creature) (IS16-3).

**A tab's rows built when it is shown (IS13-8).** A creature or quest show builds the shown tab's rows
alone (`NP.Paint` through `rowsOf`: `NS.NPCSearchCells.CreatureTab` or `QuestTab`); another tab's are built
the first time it is selected and kept with that build, so a reselect, a sort, a filter or Reset reuses
them, and a new build (another show, the history's back or forward, a World drops flip, any repaint that is
not view only) starts empty again. The player and the rows' context are read once per build and kept for
the tabs built later. Each tab's label counts without a build (`NC.CreatureCounts`, `NC.QuestCounts`): the
raw lists' sizes the rows come one for one from (the drops, the quests, the zones that are a map and a
count, the related groups' sizes, the stock, the spells, the skins; a quest's givers and enders, its
objectives, and its rewards with money and experience each counted once above 0); the tests hold each
count equal to the built tab's rows. The Related count needs the related groups, so `NPC.RelatedOf` is
still read at the show (kept per creature for the session). The remembered tab and `TABS.Pick`'s fallback
read the counts, and the badge pass reads the Drops tab's rows only while that tab is shown and built. An
item's tabs are lazy the same way (IR-IS-W6, spec §3.6, LibKa0s#157): a show reads every tab's count
from the cached facts with no row built (`ISC.Counts`: each tab's input list's size, the World drop row,
the quest links or the one "quest unknown" row, and Crafting's My professions count through
`ISC.HasProfession`), and `paintTab` builds the open tab's rows alone (`ISC.Build(facts, me, ctx, key)`),
keeping each tab built in the last build for the item's later picks; the tests hold each count equal to
the built tab's rows. The counts come from the facts and not from ForeverDB's `ItemSourceCounts`: the
facts the tooltip and the verdict panel read already hold every source, described, and the tabs split the
library's kinds their own way (a gathering node's object is Gathered from, a test-named source and a
nameless object are left out, named objects are merged), so only the facts give the counts the rows will.

**World drops (ItemSearch#13).** ForeverDB gives every creature of a level band its world drops: the
band's recipes, ores and gems under 0.1%, and the world epics, blues and set greens with no chance at
all. Chillwind Chimaera (7448) lists 505 drops and about a dozen are its own. A drop is the creature's
own when its chance is known and at least `C.ITEM_SEARCH.DROP_FLOOR` (0.001, 0.1%), or it has quest rows
(a quest drop), whatever its chance; every other drop is a world drop (`NPC.IsWorldDrop`,
`modules/NPCSearchModel.lua`). The rule reads the chance alone, never ForeverDB's `world` table, so a
creature's real drop is never hidden, and a drop at exactly the floor shows.

- *The cut is in the live half.* `NPC.LiveDrops` with `me.worldDrops` false leaves the world drops out
  before anything else and only counts them, so they are not copied, sorted or badged; `NPC.Live`
  carries `worldHidden` (that count) and `worldShown`. The static facts (`NPC.StaticFacts`, kept per
  creature for the session) still carry every drop: Worth per kill stays over every drop (a fact about
  the creature; an unknown chance adds nothing anyway), Related reads them, and showing the world drops
  needs no second read. Their per-drop item and price reads are some 2.5-4 ms once per creature a
  session (docs/performance.md, *ItemSearch#13*).
- *The window.* The Drops tab's filter menu has "World drops", off by default, its default
  `creatures.worldDrops` (Show world drops, Creatures > Contents > Drops, off). Like the other filters it
  is view state for the session, never saved, and Reset puts the default back; the setting's change
  moves it in an open window (`NP.WorldDefault`). Unlike them it decides what is built:
  `NP.CreatureFacts` asks for the facts with the filter's value, so a hidden world drop gets no row
  (`NS.NPCSearchCells.Creature`), no badge (the show's first ones, the pass in view and the Badge sort's
  fill all read the built rows) and no place in the table. A flip is a view click, but `NP.Kept`
  answers nil for facts built the other way, so its repaint builds afresh, once, and every view-only
  repaint after it reuses that build. Each Drops row carries its drop's `worldDrop` mark, so a build
  made with them shown and then reused with the filter off still leaves them out of the view (IS13-R).
  A profile switch, copy or reset restarts the Drops tab from the new profile (`NP.RestartDrops`, from
  `reloadProfile` in core/SearchMaster.lua, the same path a change of `window.dropsSort` takes): its start
  sort and its World drops filter are the new profile's and Reset hides (IS13-R2). The funnel fills for
  this filter only while the build left a world drop out (the filter's `builtOut`, `TABS.Narrowed`' third
  argument): a creature with none to hide shows a plain funnel, and the filter tooltip's "Showing" does
  not name it either (`NP.FilterTip`, IS13-R2). The tab label counts the rows built (`Drops 12`; every drop with
  the filter on), the section header's note adds "· N world drops hidden" after the sort note or the
  fill's "Reading badges" while any are hidden, and the filter tooltip names the floor and the quest
  exception. A creature with world drops alone keeps its Drops tab, empty, so the filter stays in reach
  (`NT.Tabs`' `hidden`).
- *The creature tooltip* reads the same setting (`NT.Options`' `worldDrops`, in the lines cache's key):
  Top drops lists the creature's own drops while it is off. Still need keeps the world recipes whatever
  the setting (IS13-7, the owner's ruling): `NPC.LiveDrops` keeps the cut world drops' Still need
  candidates aside (the static rows, sorted in the drops' order) and `NPC.StillNeed` scans them after the own drops
  past the top rows, inside the same `STILL_NEED_SCAN` (12) asks, so a cold hover asks at most 12
  collection reads either way (docs/performance.md, *Still need keeps the world recipes*). Since
  ItemSearch#16 the world-drop recipes among them (20 or more creatures drop them) are left out unless
  `creatures.stillNeedWorld` is on (IS16-2).
- Related, Quests and the creature's other tabs are unchanged. An item view lists every source as
  before, world drops included: a world drop is a creature's to hide, never an item's. Test mode's Sample
  Gnoll Scout has two world drops for the smoke tests, Small Glimmering Shard (10978, under the floor) and
  Greater Shadow Protection Potion (13459, no chance), so those items' Drops from tabs list the Scout too.
