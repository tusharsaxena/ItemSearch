# Module map — Ka0s Item Search

Every non-vendored file the TOC loads, in load order, with its one responsibility. The TOC's `#`
section headers fix the folder order `libs → locales → core → defaults → modules → settings`
(layout-§1); inside `core/` the order is what each file resolves at load, and each load-bearing
position says so beside its TOC line (toc-file-§5).

| File | Responsibility | Load-order note |
|---|---|---|
| `locales/enUS.lua` | `NS.L` with its key-is-the-string fallback | creates `NS.L`, read at load by Namespace and every settings file |
| `core/Namespace.lua` | folder name, version fallback, `[IS]` chat tag, library-missing sentence | first core file: every file reads it |
| `core/MediaSetup.lua` | `NS.Icon`, `NS.MediaFont`, `RegisterLSM` (LibKa0s-Media-1.0) | before Constants, which resolves `FONT_MONO` from it |
| `core/Constants.lua` | brand, logo paths, monospace face, minimap path, `LAYERS` | read at load by the setup files below |
| `core/State.lua` | session-only state: the debug flag, test mode | conventional |
| `core/EnvSetup.lua` | `NS.Meta`, `NS.Version` (LibKa0s-Env-1.0) | conventional |
| `core/CoreSetup.lua` | `NS.Print`, SafeRegister family, window chrome, the `MakeCloseButton` wrapper (LibKa0s-Core-1.0) | before everything that prints |
| `core/SkinSetup.lua` | the skin owner, `NS.Skin`, the stored choice, the picker, the `skin` verb (LibKa0s-Skin-1.0) | registers at load; `NS.DEFAULT_SKIN` read by defaults |
| `core/Bus.lua` | `NS.MSG`, the bus record and targets (LibKa0s-Bus-1.0) | before any subscriber |
| `core/WidgetsSetup.lua` | `NS.Widgets` (LibKa0s-Widgets-1.0) and this addon's wrappers: the search box, the footer, the popup menu, the selection color, the fade (`NS.RegisterFadeConfig`, `NS.Fader`, `NS.FadeShow`, `NS.FadeHide`, `NS.FadeShown`; LibKa0s#98) | conventional (read at call time) |
| `core/PoolSetup.lua` | `NS.Pool` (LibKa0s-Pool-1.0): the window's row pools | conventional |
| `core/LifecycleSetup.lua` | the stand-down latch, `NS.StoodDownRefusal` (LibKa0s-Lifecycle-1.0) | before PerfSetup, which hands it to Perf |
| `core/PerfSetup.lua` | `NS.Perf` and its buckets (LibKa0s-Perf-1.0) | before any file taking `NS.Perf` as an upvalue |
| `core/DebugLogSetup.lua` | `NS.DebugLog`, `NS.Debug` and its gates (LibKa0s-DebugLog-1.0) | after Constants, State and CoreSetup |
| `core/ItemSearch.lua` | AceAddon registration, the event dispatcher (`NS.FEATURE_EVENTS`), `NS.STAND_DOWN` / `NS.STAND_UP`, `OnInitialize` / `OnEnable`, test mode | after CoreSetup: reclaims `NS.Print` from AceConsole; before every file that appends a row |
| `core/AnnounceSetup.lua` | The load-time indexing notice: Item Search as a LibKa0s-Stepper-1.0 Announce host (the shared ForeverDB, ForeverDB_Full, creature and recipe jobs), `NS.AnnounceEnabled` (LN-AD-ItemSearch) | straight after `core/ItemSearch.lua`: its stand-up step (Host) is the first in `NS.STAND_UP`; its stand-down step Unhosts |
| `core/Database.lua` | AceDB store and the migration runner | conventional |
| `core/LauncherSetup.lua` | the launcher object (LibKa0s-Launcher-1.0), registered OnEnable | conventional |
| `core/Compat.lua` | `NS.Compat`: the client calls made outside the library's majors (secret guard, units, a creature id from a unit GUID and a unit tooltip's GUID, items, a tooltip's hyperlink, chat links, spells, professions) | before CompatSearch, which extends it |
| `core/CompatSearch.lua` | Item Search's own reads: race and class (and a race's bit in a quest's race mask, Skyborne's own, FU-IS-RACEBIT), quests and the quest log's ids, skill ranks, the held modifier, the cached item, the profession window, the bound key (`ChordText`), coins, maps, TomTom, merchants, Auctionator | read inside functions |
| `core/ForeverDBSetup.lua` | `NS.ForeverDB` (LibKa0s-ForeverDB-1.0, or its all-absent stand-in) | read inside functions; nothing here loads ForeverDB |
| `core/VerdictSetup.lua` | `NS.Verdict` (LibKa0s-Verdict-1.0) and `NS.VerdictEngine`, this addon's `client = "forever"` instance; `NS.VerdictConfig` | after `core/ItemSearch.lua`: appends event rows and stand-up / stand-down steps at load |
| `core/RecipesSetup.lua` | `NS.Recipes` (LibKa0s-Recipes-1.0: the recipe table and the gathering nodes, or the library-absent stand-in answering empty forms) | read inside functions; the library builds on the first lookup |
| `core/IconBrowserSetup.lua` | `NS.IconBrowserLib` (LibKa0s-IconBrowser-1.0, or the library-absent stand-in: Resolve, IsGlyph, ValidColor, ColorFrom), IS-7 | read inside functions; the browser itself is the Section icons rows' lease, built on the first click |
| `defaults/Profile.lua` | `NS.defaults`, the only place a default is written (the comparison block from the library's DEFAULTS) | read by the schema rows at load |
| `modules/Chrome.lua` | `NS.Chrome` (a widget's tooltip, the flat text button), `NS.Rows` (row metrics, tones, the table font, the hover wash), `NS.Colored` | taken at load by the window files; registers a skin listener |
| `modules/TipMarks.lua` | `NS.TipMarks`: a tooltip line's shapes (escape, row, hint) | conventional |
| `modules/RowTooltip.lua` | `NS.RowTooltip`: where every tooltip opens (LibKa0s-Tooltip-1.0's placers, `PlaceOr` and `FollowGrowth`) and `RT.HideFor`, a leave that hides the game tooltip only while the control still owns it | conventional |
| `modules/ItemSearchModel.lua` | `NS.ItemSearch`'s pure model: the facts, the quest links (each quest the item ties to, with its relation: `IS.QuestLinks`), the ranking, the caps | first of the model |
| `modules/ItemSearch.lua` | the gate, ForeverDB's first-use load (`IS.Ask`), ForeverDB_Full, the per-item cache, a badge's lighter facts (`IS.BadgeFacts`, NS-FIX-8), `IS.Reader` (test mode's canned reader), the recipe index built at idle (`IS.StartRecipeIndex`: the `ItemSearch-recipes` LibKa0s-Stepper-1.0 WhenIdle job, queued at the stand-up, starts LibKa0s-Recipes-1.0's `StartIndexing`, one 5 ms step a frame, paused in combat, canceled at the stand-down; FU-IS-STUT1) | extends the model; appends event rows and a stand-down and a stand-up step |
| `modules/ItemSearchLearn.lua` | the profession window's reagents, learned | takes `NS.ItemSearch` at load |
| `modules/ItemSearchPrices.lua` | the vendor prices the merchant window shows, recorded | takes `NS.ItemSearch` at load |
| `modules/NPCSearchModel.lua` | `NS.NPCSearch`'s pure creature model (ItemSearch#10): the static facts (header, rank, spawns, services, rare, money, drops with their worth and quests, quests, vendor stock, trainer spells, skins) and the live half (quest status and what is left out, ranked drops, still need, the vendor's best three, the trainer's counts, the skinning skill), the related groups and the quest view | conventional; first of NPC Search |
| `modules/NPCSearch.lua` | the contexts the model reads, the per-creature, related and quest caches (emptied by `IS.Invalidate`), the creature indexes' stepper (`NPC.OptIn` at the stand-up, `NPC.PrepareSoon`: one `PrepareIndexesStep` a frame, never in a load's frame or in combat, NS-FIX-3; `NPC.Prepare`, the one-go build, for the tests and perf only), the quest log's id set | extends the model; appends the `QUEST_LOG_UPDATE` and `PLAYER_REGEN_ENABLED` rows and a stand-down and a stand-up step |
| `modules/NPCSearchBadges.lua` | a creature's drop badges (NS-FIX-8, NS-FIX-9, NS-FIX-10): the badge memo (per item, under the verdict's generation), `NB.Badge` over `IS.BadgeFacts` and `IVD.ForBadge` with its cost in parts (`NB.TakeParts`), and the window's badge pass (`NB.Want`: the pending badges of the Drops rows in view, and every one while the tab is sorted by Badge, under a hard average cap a frame on the real clock, never in a load's frame or in combat; the badges land in place, and the fill ends in one view-only re-sort; a drop the client has not loaded stays pending, is asked for once a window show and handed back to the pass when it comes in) | appends a stand-down and a stand-up step and the `PLAYER_REGEN_ENABLED`, `GET_ITEM_INFO_RECEIVED` and `ITEM_DATA_LOAD_RESULT` rows; read at call time by NPC Search and the pane |
| `modules/ItemSearchAuction.lua` | a Sell verdict's Auction or Vendor answer | before the verdict, which takes it |
| `modules/ItemSearchVerdict.lua` | the Keep / Hold / Auction / Vendor / Toss badge and its memo; the gear part from `NS.VerdictEngine` | takes the model and the auction rule |
| `modules/ItemSearchTipFonts.lua` | the tooltip block's text sizes (label, headings, body, and the gap line under and above each section heading, `C.ITEM_SEARCH.TIP_HEAD_GAP`, FU-IS-HEADGAP and FU-IS-HEADGAP2; both blocks part their sections by these gaps alone, no rule between the creature block's sections, FU-IS-HEADGAP3) and each line's role; LibKa0s-TooltipBlock-1.0's LineFont draws them and puts them back on a clear or a hide | before the block, which takes it at load |
| `modules/ItemSearchTipBadge.lua` | the verdict badge's look (text size and flags, each look's text and background colors, or the skin's) and its frames, one builder for the tooltip and the window's verdict panel | before the block, which takes it at load |
| `modules/ItemSearchTipIcons.lua` | the creature tooltip's item icons on Top drops and Still need (IR-IS-T3): each item's icon kept per id, a frame per row the block hangs on its line, its art cropped by LibKa0s-Core's `SetIcon` and filling the frame, no border (FU-IS-NOEDGE); the name's room (the spacer escape) measured on a hidden probe in the line's font and asked wider when drawn narrow (FU-IS-GAP2, `ISTI.Fit`, `ISTI.Correct`) | before the block, which reads it at call time |
| `modules/ItemSearchHeadIcons.lua` | each section heading's icon (IS-7): the player's pick or the shipped one (`C.ITEM_SEARCH.HEAD_ICONS`) as an inline escape, kept per pick, for the tooltip's headings and the window's section header; the writes behind the Section icons rows and their checks | before the block, which reads it at call time |
| `modules/ItemSearchTip.lua` | the item tooltip block and its badge pill, on a LibKa0s-TooltipBlock-1.0 block (hook, mark, separator, line fonts, hung badge and columns, guard) | its hook is installed OnEnable, unhooked by a stand-down, hooked again by a stand-up |
| `modules/ItemSearchTipCache.lua` | the tooltip block's lines cache, one entry per tooltip (ItemSearch#4) | takes `NS.ItemSearchTip` at load |
| `modules/NPCSearchTip.lua` | NPC Search's creature block on unit tooltips: a second TooltipBlock `HookType` for the Unit type, drawn through the item block's block and painter; its gates, the deferred load and index build, the sections in order | after the item block, whose parts it takes; its hook is installed OnEnable, unhooked by a stand-down, hooked again by a stand-up |
| `modules/NPCSearchTipCache.lua` | the creature block's lines cache, one entry per tooltip, the twin of the item block's | takes `NS.NPCSearchTip` at load |
| `modules/ItemSearchView.lua` | the window's pure search and header | before Cells and the window |
| `modules/ItemSearchCells.lua` | each tab's pure rows | takes the model and the view |
| `modules/ItemSearchTabs.lua` | the tabs, columns, filters and sorts; the layout, flex columns sharing the room by `weight` | before the grid and the window |
| `modules/ItemSearchGrid.lua` | the section headers (their Filter, Sort and Reset marks on LibKa0s-Widgets-1.0's `HeaderButtons` strip, the filter's badge and Reset's visibility the strip's own), tables (the virtual rows, NS-FIX-9: only the rows in view and a buffer painted, `ISG.Scrolled` on a scroll or a new height, `ISG.RepaintRows` in place; a cell's item icon and a cell's hover, IR-IS-W4) and match rows | takes the tabs |
| `modules/ItemSearchVerdictTips.lua` | the verdict panel's line tooltips | conventional |
| `modules/ItemSearchPaneSplit.lua` | the left pane's split (FU-IS-PANE): the column under the search tabs, 40% to the verdict panel and 60% to Matches, and the one rule of when the panel shows (an item shown on the Items search tab) | before the verdict panel, which takes it at call time |
| `modules/ItemSearchVerdictPanel.lua` | the window's verdict panel, for an item shown on the Items search tab (FU-IS-PANE), in its share of the column; repaints on `GEAR_CHANGED` | takes the verdict, the grid and the split |
| `modules/ItemSearchWaypoint.lua` | who draws the way to a pin: LibKa0s-WaypointArrow-1.0's shared list (TomTom by its folder name, Item Search's arrow, or chat alone; LibKa0s#141), its one chat line and `PinMethod` | before the settings rows, which take it |
| `modules/ItemSearchHistory.lua` | the window's back and forward history of subjects (item, creature, quest; 50, the session only), pure | conventional |
| `modules/ItemSearchBrowse.lua` | the search over creatures and quests and the group words, pure | before the groups and the subject pane |
| `modules/NPCSearchTabs.lua` | the creature's tabs (Drops, Quests, Where, Related, Sells, Trains, Skinned into) and the quest's (Start and end, Objectives, Rewards), registered in `TABS.DEF`, pure | takes the tabs at load |
| `modules/NPCSearchCells.lua` | the creature's and the quest's table rows, one tab at a time (`CreatureTab`, `QuestTab`) or all at once, each tab's row count from the raw lists with no row built (`CreatureCounts`, `QuestCounts`, IS13-8), and the header words (Nearest spawn, Hostile or Friendly, the main zone, Worth per kill), pure | takes the cells and the view at load |
| `modules/NPCSearchPane.lua` | the creature's and the quest's tabs in the window: Worth per kill and Nearest spawn, the tab strip, section header and table; the shown tab's rows built alone, another tab's on its first selection (IS13-8); row clicks through the history | takes the two files above and the grid at load |
| `modules/ItemSearchGroups.lua` | the left pane's search tabs (Items, NPCs, Quests, with counts) and the open tab's matches; each tab keeps its Sort (R6) | takes the browse half, the grid and the view at load |
| `modules/ItemSearchSubject.lua` | the title bar's back and forward marks and the creature and quest pane's header; `/is npc` | takes the browse half and the pane at load |
| `modules/ItemSearchWindowSearch.lua` | the window's search: the box's text, the debounce, the three groups' matches and the items' Sort, test mode's set (`NS.ItemSearchWindowSearch`, moved out of the window for the 1500-line cap, PL-R-ItemSearch) | before the window, which takes it at load |
| `modules/ItemSearchWindow.lua` | the Item Search window: the frame, the panes, test mode's set, the fold to its title bar (the minimize mark and LibKa0s-Widgets-1.0's `Fold`, MIN-IS, its test-mode marker `spec.marker`, FF-3), its open and close through the fader (THE FADE, FF-2), its corner grip hidden and refused while locked (Core's `MakeResizable` `isLocked`, synced in `applyLook`, R8B-GRIP), the subject (item, creature or quest) and its history (NPC Search) | takes the pure halves, the grid and the four NPC Search window files |
| `modules/ItemSearchKey.lua` | the Item Search key's press (an item, else a creature under the pointer) and the one-time defaults, Ctrl-Alt-S for it and Ctrl-Alt-W for the Wowhead key | conventional |
| `modules/Wowhead.lua` | the Wowhead link: the address (`C.ITEM_SEARCH.WOWHEAD.BASE`), its link window (Item Search's own, fixed 400 wide: the title bar, a line, a one-line box holding the address and a centered Close button; no grip, no scroll bar), the Wowhead key's press and what is under the pointer, the subject header's Wowhead button and the item name's button sized to the name as drawn (`WH.SizeName`), `/is wowhead` | appends a `NS.STAND_DOWN` step at load |
| `modules/TestMode.lua` | test mode's canned reader and its edges (the window's set, the sample tooltip) | registers its `TEST_MODE_CHANGED` receiver at load |
| `modules/TestModeCreatures.lua` | test mode's canned creatures and quests (the library's creature lookups on the canned reader, every value invented) and the creature sample tooltip | extends the canned reader at load |
| `modules/Window.lua` | `NS.Window`, the one surface every opener calls; the three key bindings' buttons | publishes `NS.BINDINGS` for the settings pages |
| `modules/Diagnostics.lua` | the diagnostics report's sections (NPC Search's `creatures` among them) | read at run time |
| `settings/Schema.lua` | the schema and the single write seam (LibKa0s-Schema-1.0) | before Slash, OptionsSetup and the pages |
| `settings/Slash.lua` | `NS.COMMANDS` and the dispatcher (LibKa0s-Slash-1.0) | before the landing spec reads it |
| `settings/OptionsSetup.lua` | the panel descriptor, `NS.Helpers` (LibKa0s-Options-1.0) | before every page file |
| `settings/RowMakers.lua` | `NS.Settings`: the row makers and checks | before every page file |
| `settings/General.lua` | landing spec, Master controls, Window, Skin and Keybindings tabs | first page registered |
| `settings/ItemSearchRows.lua` | the Item Search page's rows | before the page and the arrow rows |
| `settings/SectionList.lua` | the Contents tabs' Sections list (FU-IS-SECTLIST): one drag list a page, a row a section with its drag handle and an enabled checkbox, over LibKa0s-Widgets-1.0's ReorderPool; the move and switch writes, refused in combat | before ItemSearchPage and CreaturePage |
| `settings/ItemSearchPage.lua` | the Contents tab's host pieces: the Sections list's spec (`ISP.Sections`, over `tooltip.order` and `tooltip.sections.*`) and the Section icons rows, one `O.IconChooser` per section (`ISP.SectionIcons`, IS-7) | before Pages |
| `settings/ItemSearchArrowRows.lua` | the arrow's rows (LibKa0s-WaypointArrow-1.0's WaypointArrowSettings) | after OptionsSetup |
| `settings/CreatureRows.lua` | the Creatures page's rows (NPC Search: General, Contents, Item Search window) | before Pages, which takes `NS.Settings.CREATURES_PAGE` |
| `settings/CreaturePage.lua` | the Creatures Contents tab's Sections list spec (`CP.Sections`, over `creatures.sectionOrder` and `creatures.sections.*`) | after CreatureRows, before Pages |
| `settings/Pages.lua` | registers the Item Search page, the Creatures page and the Keep or Sell page (the Prices tab, then LibKa0s-Verdict-1.0's settings section) | after General, before Profiles |
| `settings/Profiles.lua` | the AceDBOptions Profiles page | last page registered |

`Bindings.xml` sits at the root beside the TOC and is never a TOC line (launcher-§6).
`libs/LibKa0s/` and `tests/_kit/` are vendored from LibKa0s v1.139.1 and never edited.
