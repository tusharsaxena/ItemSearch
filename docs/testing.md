# Testing — Ka0s Search Master

## The headless suite

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua              # serial
KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs auto  # the same suite fanned out across worker processes
KA0S_KIT_CLIENT=forever lua tests/run.lua --list       # the case inventory, written to docs/test-cases.md
```

**Forever profile only** (clients-§6, clients-§9): this is a `Forever` addon, so every run, the commit
gate included, is the Forever profile. `tests/client_pin.lua` pins it in-repo, so a bare
`lua tests/run.lua` runs as Forever too, and `KA0S_KIT_CLIENT=retail` raises rather than test a client
the addon does not ship on.

The harness is the vendored LibKa0s testkit in `tests/_kit/` (kit revision 81, from LibKa0s v1.142.0; never edited; a kit problem is fixed
upstream and re-vendored). `tests/run.lua` loads `libs/LibKa0s/LibKa0s.xml`'s and then `LibKa0sForever.xml`'s files
(`Loader.libKa0sFiles`) and the TOC's
files into one shared mocked environment (over `tests/wow_mock.lua`, a thin extender of the kit's base
mock), runs `OnInitialize`, and declares every suite: the addon's own under `tests/` and the kit's
(`test_diagnostics_contract`, `test_eol`, `test_prose`, `test_layout_cap`, `test_lizard_sighted`,
`test_skin_values`, `test_skin_switch`, `test_client_globals`, and `test_toc_paths` since kit revision
68: every `core\`, `modules\` or `settings\` path a TOC comment names must exist) by directory.
`test_prose`'s per-file, per-word waivers live in `tests/prose_waivers.lua`, each with its reason (today
only the quest-objective count field the client names, IR-IS-T2).

**Two environments.** The scaffold's suites (load order, schema, database, bus, skin setup, slash,
window chrome, launcher, keybinds, perf, parity, disabled, diagnostics) read the shared one (`T.NS`, `T.mocks`). The Item Search suites, moved
from Ka0s Drop Watcher (DropWatcher#19), build a FRESH instance per case through `T.newAddon`,
`T.bootAddon` and `T.enableAddon` (`tests/loader.lua` over `tests/wow_mock_search.lua`, the item,
tooltip, gear and clock surfaces they read), so no file-local state leaks between cases. They drive
ForeverDB through the kit's fake (`tests/_kit/mock_foreverdb.lua`, invented data, never a ForeverDB
row) and the item tooltip through `tests/mock_tooltip_data.lua`, a TooltipDataProcessor double that
also answers the client's `GetOwner` / `IsOwned`, which LibKa0s-Tooltip-1.0's `HideFor` asks first.

| Suite | Covers |
|---|---|
| `test_item_search`, `test_recipes_seam`, `test_item_search_rank`, `test_item_search_sources`, `test_item_search_source_quest` | the model, ForeverDB's load, the cache, the learner; the `NS.Recipes` seam over LibKa0s-Recipes-1.0, its library-absent stand-in, and the crafting rows and curated nodes for real data (ItemSearch#8); the ranking and caps; gathering and test-named sources; a quest's source item tied to its quest (NS-FIX-6) |
| `test_item_search_prices`, `test_item_search_auction` | recorded vendor prices; the Auction or Vendor answer and its settings |
| `test_item_search_tip`, `test_item_search_verdict` | the tooltip block and its separator; every section row's bullet; the split Vendor and Auction price lines; the held tooltip's lines cache (`modules/ItemSearchTipCache.lua`: a refill reuses the lines, each input that moves rebuilds them); the badge, its memo and its breakdown; the verdict host (`core/VerdictSetup.lua`): one row per event `lib.EventsFor("forever")` lists, none with the library absent, and no `host.reads` (LibKa0s#111) |
| `test_item_search_tip_fonts` | the block's text sizes: the label, heading and body sizes (`tooltip.labelSize`, `.headingSize`, `.bodySize`), the client's own lines untouched, every changed font put back on the clear and the hide, no size compounded by a repost or a refill, a size setting on the next paint, and the tooltip font's own size, shadow and justification kept (split out of `test_item_search_tip`, layout-§1's cap) |
| `test_item_search_tip_block` | the block on LibKa0s-TooltipBlock-1.0 (TB-IS): what the tooltip draws (rows, rule, line fonts, the badge and crafting column kept through a refill and swept after another item, comparison tooltips), the hook unhooked by a stand-down and hooked again by a stand-up, the text sizes repainted per tooltip; read through the block's `RuleOf`, `Held` and `Hung` |
| `test_item_search_badge` | the verdict badge's look (`modules/ItemSearchTipBadge.lua`): its size and flags, the skin's colors or each verdict's text and background swatches, the Badge rows and their ranges, the pill and the room the tooltip keeps for it following the size and outline, the tooltip's and the verdict panel's badge from the same settings, a profile switch building it from the new profile |
| `test_item_search_key` | the key's press; Ctrl-Alt-S once per character on a free key (R11); a key that runs something else left alone (Review Focus 3); the hint's Ctrl, Alt, Shift order; the keys on the three pre-rename `ItemSearch` commands moved to their Search Master commands at login, saved once, before the defaults and after combat (`IK.MoveOldBindings`) |
| `test_wowhead` | the Wowhead link (`modules/Wowhead.lua`): the address for an item, a creature and a quest; the one small fixed window, reused; the Wowhead key over an item, a creature, a quest, a quest log entry, a window row and nothing; its one-time Ctrl-Alt-W default; the subject header's Wowhead button; `/sm wowhead`; no link for test mode's canned creatures and quests (docs/test-sim/2026-12-26 TS-5) |
| `test_announce` | the load-time indexing notice (`core/AnnounceSetup.lua`, LibKa0s-Stepper-1.0's Announce): the host registered at the stand-up with the five shared jobs, before the recipe idle job; the `announceLoad` row; off while the setting is off, stood down, perf-held or in test mode |
| `test_recipe_idle` | the recipe index built at the idle moment, a budgeted step a frame (FU-IS-STUT1): a hover after the build builds nothing, a hover before it finishes it, combat and the stand-down pause it, nothing builds with the tooltip and the window off |
| `test_tip_marks`, `test_row_tooltip`, `test_tooltip_placement` | a tooltip line's shapes; where each tooltip opens; the placement sweep over the window |
| `test_item_search_window`, `test_item_search_tabs`, `test_item_search_panel`, `test_item_search_round7` | the window, its tabs and cells, the verdict panel (for every item shown, held or not; on a creature its top drop or the Drops row clicked, R7), the round 7 fixes |
| `test_item_search_header_marks` | the section headers' Filter, Sort and Reset marks on LibKa0s-Widgets-1.0's `HeaderButtons` strip (HB-IS): their order and packing, a hidden Reset leaving no hole, the strip's pad and gap, the matches' header with Sort alone, the filter's badge through a skin switch, each mark's tooltip and click, and a header with no library drawing no marks |
| `test_item_search_fold` | the window's fold to its title bar (MIN-IS, standalone-windows): the stock minimize mark beside the lock, the body and the grip hidden and given back, the folded state stored in `window.minimized` like the lock, the saved size and point never written by a fold, the search and retry timers stopped while folded, the fold in combat (no secure children), test mode's word on the folded title bar, the library fold's marker after the title (preview-mode; WidgetsHeader 6, FF-3), and test mode turned on over a folded window expanding it on the canned set (docs/test-sim/2026-12-14) |
| `test_item_search_grip_lock` | the locked window's corner grip (R8B-GRIP, LibKa0s Core 22, standalone-windows *Locking*): unlocked it shows and a press sizes; locked (the setting, the lock mark, `/sm lock`, a locked profile) it hides and a press is refused, with no drag left in progress; unlock gives it back; fold and expand while locked keep it hidden; locked while closed, or built locked, the window opens with no grip; test mode turned on over a folded, locked window expands it with no grip (docs/test-sim/2026-12-16 TS-2) |
| `test_item_search_fade` | the window fade (FF-2, LibKa0s#98): the General page's Window tab (its three rows after Master controls and before the skin, their defaults), the owner's config the library reads from the profile, the Search Master window fading in to its opacity and out to hidden, a second press reversing a fade-out (`ISW.IsShown` logical), 0 s and the switch off showing and hiding at once, an opacity change as the next fade-in's resting alpha, the debug console following the tab, and test mode's edges through the fade (on fades a closed window in under the strip; off and combat fade out the window it opened with the strip and canned set gone at the start; on during a fade-out reverses it; docs/test-sim/2026-12-16 TS-1). The kit runs fades instant; these cases set `W.FadeMode("live")`, step with `W.FadeStep` and put the mode back |
| `test_item_search_head_icons` | each section heading's icon (IS-7): the shipped icon cropped at the text's height in front of every tooltip heading and the window's section header, a pick shown on the next tooltip (the lines cache keys on it), the shipped icon stored as none, a color kept only with a glyph, the rows' checks, the Section icons rows (one O.IconChooser per section) and the page's Defaults, and the stand-down of the browser |
| `test_item_search_settings` | the Items page, its five tabs, each tab's subsections in strip order (none restating its tab, options-ui-§7), the dependent-row tails on Waypoint pins and Waypoints, and its section order list; the Keep or Sell page, its Prices rows and LibKa0s-Verdict-1.0's section (R10) |
| `test_no_foreverdb` | Review Focus 1: ForeverDB absent, failing or loading late |
| `test_test_mode` | test mode's canned set, sample tooltip and edges; every canned creature an invented "Sample" name (ItemSearch#2); what the set covers (docs/test-sim/2026-12-09): the verdict panel from the canned held count, the five badge words the same on every character, the Skinned from tab, every Quests role, a vendor for the other side, every drop and gathering kind a tab filters on, a Matches list that overflows in four qualities; what the 2026-12-13 batch's features draw in it (docs/test-sim/2026-12-14): a quest item tied to no quest, a completed Reward from line under Hide completed quests and the Completed row, one item with all six sections and their heading icons, and one quest tied twice drawing one line; the title-bar fallback with no strip; what Reset all settings leaves it in, and that the reset ends it (G-11) |
| `test_npc_search_model` | NPC Search's creature model (ItemSearch#10): the pure static and live halves over invented readers and the kit fake (quests and what is left out, repeatables grouped, drops ranked with the in-log quest drops first, still need, worth per kill, the vendor's best three, the trainer's counts, the skinning rule, related groups, the quest view), the quest-log set (`Compat.QuestLogIDs`) and the cache (`modules/NPCSearch.lua`: kept only when whole, so nothing from a lookup refused in combat, and emptied by `IS.Invalidate`) |
| `test_npc_search_tip` | the creature block on unit tooltips (`modules/NPCSearchTip.lua`, `modules/NPCSearchTipCache.lua`) through the tooltip double's Unit fill: the gates and the modifier, no block on a player, a pet or a secret GUID, the deferred load and index build (never in the post call), the sections in order and capped, the in-log marks, the item icons on Top drops and Still need (hung, cropped, edged in the verdict's tone, neutral with the badge off, the fallback glyph whole, IR-IS-T3), the lines cache's hit and each input that rebuilds it, the stand-down and stand-up |
| `test_item_search_browse` | the window as one browser: the history (`modules/ItemSearchHistory.lua`), the search over creatures and quests, the left pane's search tabs (the pick, one tab a keystroke, Enter, Indexing) and their sorts, the creature and quest pane and the back and forward marks, the cross-links from an item's creature sources, the Search Master key over a creature tooltip |
| `test_npc_search_pane` | the creature's tabs and the quest view: tabs present only with rows, the extra sorts, the Drops tab's columns (Item with its icon, Chance, Quest, Verdict, Value, the pin last) and the Value cell's hover, every tab's one column grammar (R9: the name with its icon first, the pin last, Need, rank words, verdicts, a Related row's lazy pin), filters, the header's Worth per kill and Nearest spawn, row clicks through the history (a Drops row's first click selects it for the verdict panel, R7) |
| `test_npc_search_step` | the creature indexes' stepped build (`modules/NPCSearch.lua`, NS-FIX-3), frame by frame on a clock that moves with each read: at most one step a frame and none in a ForeverDB or ForeverDB_Full load's frame (a creature hover, the key over a creature after `/reload`), never a one-go build; with Full loaded mid-session the window shows the base's rows and no lookup builds, then the run's end empties the creature caches and repaints with Full's; the stand-down cancels the stepper; combat pauses it until `PLAYER_REGEN_ENABLED`, and a window opened in combat before the load steps after the load at combat's end; before any build a lookup builds nothing; once built, an invalidation or a window show arms no step (NS-FIX-9), and a later run's first step writes its "after the build" `[TIMING]` line (NS-FIX-9 review) |
| `test_npc_search_badges` | a creature's drop badges (`modules/NPCSearchBadges.lua`, NS-FIX-8, NS-FIX-9): the show's few badges, the pass for the rows in view landing in place and stopping, the placeholder and the Badge sort's order, a reopen working nothing out, the memo across a quest log update (a quest-free badge kept, a quest-linked one worked out again, any other bump emptying both, NS-FIX-12), the verdict engine's cache left as it was, Still need's bound, the cancels (stand-down, hide, another subject) and combat's pause, the `[TIMING]` lines with the badge's parts, and the lighter facts giving the full facts' verdict, their vendors read from `ItemVendors` with no `ItemSources` call (NS-FIX-14) |
| `test_npc_search_view` | the virtual rows and the badges in view (NS-FIX-9): a 620-row Drops tab painting only the rows in view and the buffer, a scroll painting only the rows that came in (their tooltip and click intact), the fallback before the scroll frame is laid out, a scroll's badges, the show's badge budget on the real clock, the hard average cap for the rows in view and the Badge sort's fill at its share of the real time (its "Reading badges" note and its one re-sort; NS-FIX-13: under a simulated 4 ms badge it finishes 577 drops within 5 s at 300 fps and at 60 fps with vsync, within 7.5 s at 60 fps CPU-bound, no frame past its 8 ms slice), the fill's `[TIMING]` line, another tab wanting nothing, and the pass working out the rows on screen only, the buffer's rows waiting (NS-FIX-9 review) |
| `test_npc_search_flood` | a creature's facts never make the client load an item (FU-IS-FLOOD): the cold facts read the client's item info only for an item already loaded (`NS.Compat.LoadedItemInfo`), else ForeverDB's price |
| `test_npc_search_uncached` | the uncached badges (NS-FIX-10, the owner's Tiger Meat over creature 7431): an uncached drop's badge pending (the muted `...`, last under the Badge sort, nothing kept) and asked for once a window show with no request storm; its arrival (`GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT`) re-working it, coalesced, in place, to the item tooltip's answer; an arrival off screen, for a drop not pending or while the window is hidden doing nothing; an arrival in combat waiting for its end; a cached drop's badge the tooltip's |
| `test_npc_search_world` | a creature's world drops hidden by default (ItemSearch#13) over an invented creature with three drops of its own (50%, exactly the 0.1% floor, a quest drop at 0.03%) and 40 world drops: the split rule and its edges, LiveDrops' cut and count (no badge for a cut drop), Worth per kill over every drop and Still need keeping the world recipes within its scan cap (IS13-7); the window's Drops tab label, header count and note, the filter both ways (built once on, view-only after), the filter tooltip's floor, the Badge sort's fill over the shown rows, a creature with world drops alone; `creatures.worldDrops`' row, default, persistence and change; the creature tooltip following the setting; the review's fixes (IS13-R): a Drops row's `worldDrop` mark filtering a reused build, the funnel plain with nothing hidden, the filter following a profile switch, copy and reset; and IS13-R2's: the creature tooltip's Still need switched off asking no collection read, the filter tooltip naming no world drops filter while nothing is hidden, a profile switch restarting the Drops tab in the new profile's sort and filter with Reset hidden |
| `test_npc_search_common` | a creature's common turn-in quests (ItemSearch#15) over an invented bootlegger: the rule (every relation `drop`, every linking item no quest item and dropped by `C.ITEM_SEARCH.COMMON_DROPPERS`, 100, or more creatures; an unknown count keeps the quest), a quest in your log never hidden, the rule off or no counts hiding nothing, the window's rows kept and marked `common` (a grouped repeatable common only when every one is), the counts read once per item, memoized for the session and read again once ForeverDB_Full is in, and Top drops, their order and Worth per kill unchanged by the hidden quests |
| `test_npc_search_need` | the creature tooltip's Still need (ItemSearch#16): its candidates narrowed to recipes, companion pets and mounts (misc subclasses 2 and 5; lockboxes, junk and an unknown class never judged, so the scan's asks reach further) and toys (IS-TOY-2: a drop the reader's `IsToy` names marked `toy` at the static build, none with a reader lacking it; both toys judged by the verdict engine, the owned one left out; no world-drop rule, a world toy kept aside and listed; on an invented needer's tooltip too, the lacking toy listed and the owned one not), the world drops set aside keeping only those, and the scan's cap past the rows shown; the world-drop recipe rule (IS16-2: a recipe that is a world drop `C.ITEM_SEARCH.WORLD_DROPPERS`, 20, or more creatures drop; an unknown count keeps it) left out by default and judged after the creature's own finds with `creatures.stillNeedWorld` on, whatever the drops' order, on an invented needer's tooltip too; the uncached candidates (IS16-3) over an invented hoard: the client asked for the judged ones alone (at most `C.ITEM_SEARCH.STILL_NEED_SCAN`, each once a session; never a trade good, a lockbox, a world-drop recipe or one past the scan), their arrival refreshing the open tooltip once a frame later (`RefreshData`), which then lists them with no further ask, and nothing refreshed in combat, for an item not asked or with the tooltip hidden |
| `test_npc_search_inlog` | the creature tooltip's In your log section (ItemSearch#17, IS17-1): every quest in your log, ready to turn in too, out of Quests and into a section of its own, first (`NT.ORDER`, on by default); its block layout (the title line with nothing on the right, then one objective sub-line per objective the creature answers: a loot one "3/10 Invented Fang (60%)" with the creature's drop chance, a kill one "4/20 <the objective's text>"; a ready quest one "turn in", a quest it only gives or takes in one muted relation line); the four progress tones (`objTodo`, `objProgress`, `objDone`, `objTurnIn`, owner tokens with the mockup's values) and Top drops' "for <quest>" line in its objective's tone; the cap and "and N more" counting quests; an empty section drawing no heading; a stored order without `inLog` writing it just before Quests; the sub-line's start under the title's first letter, the title's lead measured once per tooltip and font (`NS.ItemSearchTipIcons`' THE LEAD); `NPC.QuestProgress`' item id and objective text |
| `test_npc_search_lazy` | a tab's rows built only when it is shown (IS13-8) over an invented creature whose quest item 30 others drop: each creature and quest tab's count from the raw lists equal to its built rows (edge cases: a zone entry that is not a map and a count, no stock, spells or zones, money or experience at 0); a show building the shown tab alone with every label counted; Related built once on selection and reused on a reselect and a sort; the remembered tab's fallback, back and forward, a World drops flip starting a new build; `NP.Kept` over a one-tab build; a quest view built a tab at a time |
| `test_debug_timing` | the `[TIMING]` lines (`core/DebugTiming.lua`): nothing while debug logging is off; a creature hover, the key and a window show; the window show's paint parts, for a creature and an item, and no line for a plain repaint (NS-DBG-2); a long frame with the last Search Master work and the heap's move across it (a drop of 1 MB or more named the collector's, NS-FIX-9) |
| `test_npc_search_settings` | the Creatures page: its rows, tabs, defaults, choices, dimming and Defaults; the window rows' reactions (the search switches, the Drops tab's start order and its Value word; no Auction column switch); the `is.inLog` owner token; `/sm npc` |
| `test_npc_test_mode` | test mode's canned creatures (`modules/TestModeCreatures.lua`): the canned reader's creature lookups in the library's shapes with no ForeverDB, the window's creature and quest groups and panes, the creature sample tooltip and its edges, and spec §7's states (in your log, not in your log, a vendor, a trainer, a rare, a skinnable beast, a creature with nothing); the states NPC Search grew after it (docs/test-sim/2026-12-26): In your log's objective sub-lines in each tone, its overflow, a ready quest's turn in line, the common turn-ins hidden and behind the window's filter, and Still need's pet, toy and world-drop recipe |
| `test_locale` | localization-§3 both ways: every routed `L[...]` key is in `locales/enUS.lua`, and every key there is read by the addon's or the library's files (LibKa0s-Verdict-1.0 labels through the host's `L`) |

Three suites are named by the
rules that mandate them: `test_surface_parity` (testing-§8, every degradation stub against a real
library-absent load from `tests/degraded_env.lua`), `test_vendor_sync` (testing-§11, delegating to the
kit, which compares both payloads against the tag CLAUDE.md's provenance line names; a ref the sibling
`../LibKa0s` cannot resolve, or a sibling that is absent, registers as a declared skip carrying its
reason, never a pass, LibKa0s#110) and `test_disabled` (slash-commands-§7's ten steps). The counts
live in [test-cases.md](test-cases.md) alone.

Several kit suites read `git ls-files`, so a new file must be staged before it is checked.

## Suite order and `--jobs`

`lua tests/run.lua --jobs N` (or `--jobs auto`) fans the suites out to N child runs, each with
`--shard I/N`. Every shard loads every suite file, so what a suite publishes at load time is there,
but runs only its own contiguous slice of the `suites` list in `tests/run.lua`. `auto` picks N from
the machine, so the slice boundaries move from one machine to the next, and **every suite has to
stand on its own**: it may not lean on state an earlier suite left behind, and it must not leave
behind state a later one would trip on. The only hook between suites is the kit's `afterSuite`;
there is no before-suite hook, so a suite that needs something sets it up itself.

Today no suite needs a helper for this: the Item Search suites build a fresh instance per case
(`T.newAddon`, `T.bootAddon`, `T.enableAddon`), and the scaffold's suites on the shared environment
set up what they read and put back what they move. `test_disabled` still runs after the suites
that read a registration set, but it re-enables the addon before it finishes, so a slice that
starts after it is fine too.

To check one suite alone, run it as its own shard: `lua tests/run.lua --shard I/N`, where N is the
number of entries in that `suites` list and I the suite's place in it. The green gate's `--jobs auto`
line is what catches a new order dependency in the run as a whole.

## Seeds

None. The recipe table and the gathering nodes are LibKa0s-Recipes-1.0's (ItemSearch#8): their
generator, seed bundles and gate live in LibKa0s (its `docs/validate-seeds.md`), and a newer table
arrives here by re-vendoring LibKa0s.

## Lint

```sh
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .   # 0 warnings / 0 errors
```

`tests/` is linted; only `libs/`, `tests/_kit/` and the frozen stores are excluded (`.luacheckrc`).
There is no top-level `ignore` (lint): the one convention it carries, an unused `self` on a colon
method, is ignored per file, for `core/Database.lua` and `core/SearchMaster.lua` alone.
The kit bounds the suite on load; `luacheck` loads no kit, so it runs through the bounded runner
(testing-§15).

## The green commit gate

All of these, green, before every commit (testing-§4):

```sh
lua tests/run.lua                                      # pinned to the Forever profile: the same run as below
KA0S_KIT_CLIENT=forever lua tests/run.lua              # 0 failed
KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs auto  # sharded: every suite stands on its own
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .      # 0 warnings / 0 errors
```

| Suite | What it is | Checkpoint |
|---|---|---|
| lint | `luacheck .` | gates every commit and the tag |
| tests | the headless suite, Forever profile | gates every commit and the tag |
| perf | the offline scenarios (`tests/perf.lua`: first the frame-budget checks of `tests/perf_budgets.lua` (every window open, repaint and transition, the settings pages, the reports, test mode and the stepped passes, against performance-§13's budgets and deterministic ceilings), then the window's repaint off and on, a settings read, the tooltip block's cold and warm hover on the tooltip double, the same fill with the block off, and a hover before ForeverDB has loaded; NPC Search's creature index build in one go and stepped (the largest step held to twice the budget), the creature block's cold, warm and block-off unit hovers, and the window's show over a creature with 620 drops (its frame's badges held to the first 20 and its rows painted to the rows in view and the buffer; then the badge pass for the rows in view and the Badge sort's fill on a real clock, the fill's average held to twice its rate a frame); the hover scenarios carry byte ceilings, and a breach fails the suite, see [performance.md](performance.md)) | recorded on every run, never fails one and never gates a commit; the tag needs it passing |
| complexity | `lizard` over the kit's sighted shadow | recorded on every run, never fails one and never gates a commit; the tag needs it passing with zero functions above CCN 15 |

The full four-suite record is `tests/_kit/run-automated-tests.sh --release X.Y.Z` at release
([automated-tests/README.md](automated-tests/README.md)).

## Also

- [test-cases.md](test-cases.md) — the generated inventory, the authoritative pass count behind the
  README's tests badge. Regenerate it, and the badge, whenever the suite changes.
- [smoke-tests.md](smoke-tests.md) — the in-game checks, run on WoW Forever.
