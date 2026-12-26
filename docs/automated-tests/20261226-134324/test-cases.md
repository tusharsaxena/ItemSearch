# Test Cases

The full inventory of every headless test case in this repo, grouped by the suite file it
lives in. The `## Totals` table below counts the cases that run: its **Total** is the
authoritative pass count, and the README test badge and any count quoted in the docs must equal
it. A declared skip is listed by name in its group and counted on the `Skipped` row, never in
Total.

**Generated — do not hand-edit.** Regenerate with `lua tests/run.lua --list > docs/test-cases.md`.

### test_loadorder.lua (8)

- loadorder: the runner loads exactly the TOC's files and the library XML's files
- loadorder: the badge's look and frames load before the tooltip block that takes them at load
- loadorder: FONT_MONO resolved from the Media seam, not the fallback (MediaSetup before Constants)
- loadorder: NS.Print is reclaimed from AceConsole and is the same object as NS.Util.print
- toc: the Forever-only shape (clients-§9): one 16001 number and both gating lines, in order
- clients-§9: no Retail branch, no client read and no retail declaration in the addon's source
- loadorder: the one MakeCloseButton wrapper is the only caller of the library factory
- hygiene: no Drop Watcher-era dw-prefixed private field in the shipped files (ItemSearch#3)

### test_schema.lua (7)

- schema: every row resolves against the defaults tree
- schema: every row carries a group, a label and a desc (options-ui-§13)
- schema: the Master controls come first, General visibility omitted, Test mode present
- schema: a write through the seam lands in the profile and reaches its reaction
- schema: the minimap row says SHOWN while LibDBIcon's stored key says hidden (launcher-§3)
- schema: the reset-all veto keeps the minimap row and every profile row out of the walk
- schema: Reset all settings refuses in combat on the press and on the accept, through the library

### test_locale.lua (5)

- locale: the TOC loads one enUS file, locales/enUS.lua
- locale: every enUS key is written once
- locale: the scan finds routed literals in the addon's files
- locale: enUS carries every string routed through NS.L
- locale: every enUS key is still read by the addon's or the library's files

### test_database.lua (10)

- database: the defaults stamp 0 and the runner raises it to the code's target
- database: the runner is idempotent
- database: the store is the addon's own; nothing names another addon's SavedVariables
- database: a fresh profile wears the library's per-client default skin (skinning-§2)
- database: v2 folds the tooltip's old also section into Quests, in every stored profile (IS-9)
- database: v3 stamps the creature settings' arrival and moves no stored value (NPC Search)
- database: v4 retires the Drops table's Auction column switch in every stored profile (IR-IS-W4, R8)
- database: v5 maps a stored Waypoints choice onto the library's shared list, once (IR-IS-ADOPT, LibKa0s#141)
- database: v6 writes the creature block's In your log section just before Quests in a stored order (ItemSearch#17, IS17-1)
- database: a 2.1.0-release store (schema v2) upgrades end to end to v6, values kept, once (releasing-§2.B10)

### test_bus.lua (3)

- bus: the message is declared once, PascalCase on the wire
- bus: the catalog is strict, so a misspelled constant raises instead of going silent
- bus: a subscriber on its own target receives a published message

### test_slash.lua (6)

- slash: every entry is a positional triple
- slash: the reserved verbs are all present, `skin` directly after `config`
- slash: /sm lock and /sm unlock write `locked` through the seam and echo it
- slash: /sm test flips test mode, and again turns it off
- slash: the stub's one library string is pinned to the live major
- slash: on a library-absent load, /sm enable still lands through writeThrough

### test_window.lua (10)

- window: Show builds a toplevel, clamped window in the layers table's strata, Escape-closable
- window: the title-bar marks are lock, minimize, settings, close, left to right (standalone-windows)
- window: the lock mark writes `locked` through the seam, and the lock holds the drag
- window: the lock mark shows the padlock of the lock's state, through the mark's SetArt
- window: a title-bar drag's end stores the drop point, and Reset position clears it
- window: a locked window does not start a drag
- window: test mode opens the window on the canned set with the strip, and off takes both down
- window: combat ends test mode (preview-mode)
- window: test mode refuses to start in combat
- window: Master scale and opacity reach the window

### test_item_search.lua (46)

- item search: the skill-up color is orange, yellow, green, gray at the classic breakpoints
- item search: a race or class mask lets in its bits, and nil or 0 means any
- item search: a race mask reads Skyborne's own bits, 32 and 33, past 2^32 exactly (FU-IS-RACEBIT)
- item search: SF-DW-01's percent and source merge moved here, and the retired chip's module is gone
- item search: crafting rows are the table's recipes in ascending spell order, then the learned ones it lacks
- item search: the static facts read ForeverDB's drops, vendors, quests and also-rows when loaded
- item search: before the load (or without ForeverDB) the reader is never asked; crafting still answers
- item search: the live half adds quest states, known marks, ranks, colors and the drops past the shown
- item search: the learner keeps only recipes the table lacks, and counts what it changed
- item search: an entry the shipped table now covers is dropped from the learned store
- compat search: a quest's log and completion reads, nil for no API or a secret
- compat search: QuestReady tries ReadyForTurnIn, then IsComplete, then the log title's flag; each guarded
- compat search: QuestObjectives tries GetQuestObjectives, then GetQuestObjectiveInfo, then the leader board; each guarded (IR-IS-T2)
- item search: a quest's state is done, then ready, then in the log, else not picked up
- compat search: the skill-line ranks answer a child line under its parent, else the professions
- compat search: a known spell reads IsPlayerSpell, then C_SpellBook, then IsSpellKnown
- compat search: a cached item by id, the build, and the player's race and class ids
- compat search: the profession window's recipes and their basic reagents
- item search: the scheduler loads ForeverDB at the idle moment after login, once; nothing at file load, OnEnable or in PLAYER_ENTERING_WORLD's frame (performance-§14)
- item search: an ask before the idle moment asks the scheduler: the load lands on a later frame, never in the ask's own
- item search: an ask in combat waits for the combat's end, and loads on a frame after the regen frame
- item search: a read before the load never loads, and shows no ForeverDB facts
- item search: switched off entirely, nothing loads, not even at the idle moment; switched back on, the wish returns
- item search: test mode's canned reader stands in, so an ask under it asks nothing
- item search: without ForeverDB the state says so, nothing loads, and crafting still answers
- item search: before the load the state asks the adapter's Status() once a session, not once a hover (IS-SD-6)
- item search: a stand-down withdraws the idle wish: no idle load, and the stand-up records it again
- item search: a stand-down withdraws Search Master's pending ask, so the armed load does not land; the stand-up asks again (IR-IS-ADOPT, #155)
- item search: after the load the creature steps run first, then the item-name warm alone in a later frame, once
- item search: switched off, another addon's ForeverDB load builds no index; switched on, the after-load work runs
- item search: ForeverDB loaded by another addon while stood down: the stand-up runs the after-load work
- item search: the facts read the fake: drops, vendors, each vendor's price, the quest it rewards
- item search: every quest the item ties to, once, with its relation (IS-9)
- item search: a reward's and a started quest's rows carry the quest's giver and minimum level (IS-9)
- item search: the quests are filtered by the player's race and class, each with its live state
- item search: a quest in your log shows though its race mask refuses you (FU-IS-RACEBIT)
- item search: an item's facts are kept for the session; a repeat read asks ForeverDB nothing
- item search: crafting from the shipped table, known through IsPlayerSpell, colored by the rank
- item search: the profession window teaches a recipe the table lacks, out of combat, after the burst
- item search: a profession read in combat waits for its end; switched off, nothing is read
- item search: the first read of a session drops learned entries the shipped table covers
- item search: same-named objects merge into one row: the highest chance, every id, creatures untouched
- item search: an object with no name is dropped and counted, never an Object <id> row
- item search: the fake's strongboxes are one row at the higher chance; the husk and the scrap go
- item search: an item's unnamed objects are logged once, when its facts are kept
- item search: a merged object's window row unions its parts' spots and counts its kinds

### test_recipes_seam.lua (6)

- item search: crafting rows for Linen Cloth (2589) list the shipped recipes as a set
- item search sources: every curated node answers its profession and skill
- recipes seam: NS.Recipes is the live LibKa0s-Recipes-1.0 on WoW Forever
- recipes seam: the library-absent stand-in answers the empty forms
- item search: the crafting rows never write to the shared records or lists
- item search: a learned entry for a recipe the newer table carries is pruned on the first session

### test_recipe_idle.lua (7)

- recipe idle: the stand-up queues the idle job, which builds the index a step a frame
- recipe idle: every step keeps to the step budget
- recipe idle: an item hover after the idle build builds nothing
- recipe idle: a hover before the build finishes it from where the steps were
- recipe idle: combat puts the job and the steps off until its end
- recipe idle: the stand-down stops the build and the stand-up resumes it
- recipe idle: with the tooltip and the window off nothing builds until one is switched on

### test_announce.lua (11)

- announce: OnEnable registers Search Master with the five shared load-time jobs
- announce: the host is registered before the stand-up queues the recipe idle job
- announce: the host prints through the addon's own chat printer
- announce: the setting is a General > Master controls row, a bool defaulting on
- announce: enabled() reads off while the setting is off
- announce: stood down reads off and unhosts; the stand-up hosts again
- announce: perf-held reads off
- announce: test mode reads off
- announce: the idle recipe build prints one end line and no start line
- announce: with the setting off the idle recipe build prints nothing
- announce: an older winning Stepper copy with no Announce is left alone

### test_item_search_rank.lua (14)

- item search rank: the level band is [level - 5, level + 3], a range overlapping it is in
- item search rank: drops: your zone first, then band creatures with objects and containers, then the rest
- item search rank: drops: within a tier the higher chance first, an unknown chance last, then the name
- item search rank: a source's spots are read once, whatever the zone, until ForgetSpots
- item search rank: vendors: your zone, your continent, elsewhere, and last the other side's
- item search rank: quests: in your log, can pick up, too high, completed; the lower level first
- item search rank: quests: ready to turn in shares the log's tier and comes first in it
- item search rank: crafting: known skill-ups orange, yellow, green, then gray, then not known, then other professions
- item search rank: crafting: a row with no known mark asks the context, and its color comes from the rank
- item search rank: skinned: your zone, then your band, then the rest; the higher chance first
- item search rank: only the professions you know: the others counted; off, or skills unread, everything passes
- item search rank: Ranked filters crafting before ranking it and ranks every section
- item search rank: the cap shows the first n, counts the rest, and clamps n to a whole 1 to 20
- item search rank: the defaults: rows 3, only the professions you know on, no dropsShown

### test_npc_search_model.lua (38)

- npc model: the rank word, a rare's rank over the npc row's
- npc model: the classic skinning rule, floored at 1
- npc model: spawn counts per map, bad entries skipped
- npc model: worth per kill sums chance x sell price plus the money average
- npc model: worth per kill keeps the vendor-only sum and says when a drop counted at Auction (FU-IS-WORTH)
- npc model: a rare's static facts: header, rank word, spawns from rarenpc, money, drops, skins
- npc model: the client's sell price comes before iprice's
- npc model: a drop counts at its auction net only when the verdict's rule says Auction (FU-IS-WORTH, C4)
- npc glue: the kept static facts price drops at their auction net, worked out again once the house closes (R5, IR-IS-T4)
- npc glue: a Prices tab change prices the kept worth again at once (FU-IS-WORTH, C4)
- npc glue: a profile switch or reset prices the kept worth again under the new profile's rule (FU-IS-REV, C4)
- npc glue: without Auctionator the house closing keeps the static facts
- npc model: the static facts are empty until ForeverDB is loaded, and with a reader lacking the members
- npc model: a lookup refused in combat leaves the static facts partial
- npc model: quests leave out gone, unobtainable and other side's, and say why
- npc model: a Skyborne player's race bit, and a quest in your log never left out as another's (FU-IS-RACEBIT)
- npc model: quest status and order: in your log first, then available, later, done, repeatables last
- npc model: one row per quest, its relations merged, kill before drop before gives
- npc model: a quest's progress from this creature: its kill and loot objectives matched by name (IR-IS-T2, R2)
- npc model: LiveQuests reads the objectives of a quest in your log only, and a grouped repeatable keeps them
- npc model: repeatables with one title become one row, every id kept; on ask each its own
- npc model: the kit's gnoll: its gone quest left out, its giver and drop quests kept
- npc model: in-log quest drops always first and their quest named, then by chance
- npc model: the drop orders: quality, value, quests first
- npc model: gray drops left out on ask unless a quest wants them; badges on the shown rows only
- npc model: still need: collectibles past the shown rows, any chance
- npc model: the vendor's best three: a recipe you lack, a reagent you use, supplies for your level
- npc model: a trainer's counts: learnable now, and the next one
- npc model: the kit's artisan and mentor through Trains
- npc model: skinning facts from the creature's levels and your rank
- npc model: Live adds every live part and leaves the static facts alone
- npc model: related: others dropping its quest items, the family in its zone, the same name
- npc model: the quest view: faction, named givers and enders, objective droppers
- compat search: QuestLogIDs reads C_QuestLog's entries, else the 1.12-style log; headers and secrets skipped
- npc search: Get keeps the static facts per creature; the item cache's Invalidate empties them
- npc search: nothing is kept before ForeverDB loads, or when a lookup was refused in combat
- npc search: the quest log set is read once per QUEST_LOG_UPDATE and decides in-log
- npc search: the related groups are kept per creature

### test_item_search_sources.lua (21)

- item search sources: a test or dev name is caught, and a word that only contains "test" is not
- item search sources: a quest's giver skips a test-named one for the next
- item search sources: one giver helper for the tooltip and the window: the first named, non-test giver (R4-DW-09)
- item search sources: the static facts resolve each quest's giver once (R4-DW-09)
- item search sources: a quest's giver is read from ForeverDB once, until its state moves (R4-REV)
- item search sources: a test-named creature, object, vendor and skinned creature are left out and counted
- item search sources: the test-named count reaches the debug log once per item
- item search sources: GatherKind files fishing, then mining, then herbalism, else a drop
- item search sources: the curated nodes name a herb and a vein with their skill; fishing has none
- item search sources: the gathering nodes leave the drops, one row per name, each with its profession and skill
- item search sources: Gathered from ranks a profession you have at your skill, then above it, then one you lack
- item search sources: the Gathered from tab sits after Drops from with its columns and filters
- item search sources: Gathered from's rows: the node, its profession, its skill against yours, zone and chance
- item search sources: an unknown rate's Chance cell is a muted ?, its hover says the rate is unknown (R6-DW-04)
- item search sources: every profession has its own fixed tone, clear of the skill-up hues, red and the Type tones
- item search sources: the window's Crafting and Gathered from Profession cells carry the profession's tone
- item search sources: the tooltip's crafting row names its profession in that profession's tone
- item search sources: every Type has its own fixed tone; a source's name is plain everywhere
- item search sources: the tooltip's Gathered from section, after Drops from, capped by Rows per section
- item search sources: the tooltip draws every source's name plain, an unnamed one muted
- item search sources: on WoW Forever a hovered herb's Gathered from section comes from the kit fake

### test_item_search_source_quest.lua (7)

- source quest: a quest item carried for a quest in your log names it and keeps (the owner's 11133 case)
- source quest: once turned in, the carried item no longer keeps, as an objective would not
- source quest: an item with drop rows carried for a quest it is no objective of reads Used in quest
- source quest: an item both objective and source of one quest is one quest, counted once
- source quest: an item that starts and is carried for one quest reads one Starts quest line, counted once
- source quest: a race or class mask filters a source quest like an objective
- source quest: a reader without the member (an older library) reads objectives alone, no error

### test_item_search_prices.lua (21)

- item search prices: the merchant's npc id is the creature id in UnitGUID("npc"); anything else is none
- item search prices: the merchant's slots, a token slot left out, the legacy API as the second rung
- item search prices: MERCHANT_SHOW records each slot's price, quantity and time, account-wide
- item search prices: MERCHANT_UPDATE is debounced while open; a nil GUID, the setting off or a close records nothing
- item search prices: a merchant opened in combat records at combat's end, if still open
- item search prices: past the cap the oldest tenth goes, and an emptied vendor with it
- item search prices: a row's price: seen, else vendx, else vp, else the dash, each with its note
- item search prices: the tooltip's vendor rows carry each one's price, and the other side's in red
- item search prices: hiding the other faction's vendors: counted on one dim line, the unknown side kept (R4-DW-08)
- item search prices: a source with no spot anywhere says No known spawn on its row tooltip
- item search prices: the window's first open loads ForeverDB_Full once, on a later frame, empties the caches and the footer says Full
- item search prices: in combat the load waits for combat's end; Never and a missing Full load nothing
- item search prices: an open before the idle moment asks for the base, then Full, each on a frame of its own
- item search prices: the diagnostics name ForeverDB_Full's state and its cost
- item search prices: Full failed to load (FullStatus failed): no ask, the row and the footer say so (IR-IS-ADOPT, #155)
- item search prices: a stand-down withdraws the window's pending Full ask; the stand-up asks again (IR-IS-ADOPT, #155)
- item search prices: the diagnostics count the price store against its cap and the learned recipes, reading only (IS-44)
- item search prices: a window opened for test mode and closed asks for no Full; a later hover loads only the base (IS-27, clients-§11)
- item search prices: ForeverDB_Full loaded by another addon is noticed at once, even with fullDB=never (IS-38)
- item search prices: Search Master's own ForeverDB_Full load is logged as its own, with its cost (PL-R-ItemSearch review)
- item search prices: Full already loaded before the base's first load is noticed by that load, no window needed (IS-38)

### test_item_search_auction.lua (16)

- auction: the deposit is the vendor price's share by the auction's length, at least 1 silver a full stack
- auction: Auction when the net beats the vendor by over the margin; else Vendor; bound, off or no price is Vendor
- auction: the rule reads the settings, bounded; the words and the reason line
- auction: the seam asks Auctionator's public API by link, then by id, as ItemSearch; nil without it or on an error
- auction: a Sell keeps its key and says Auction or Vendor, with the prices; the reason names both
- auction: no vendor price but an auction price: Auction where it was Toss, at any confidence (R6-DW-06)
- auction: the hover reads Auctionator's price and the settings; the switch, a bind and the house closing move it
- auction: the hover judges and prices the hovered link, not the base item's; two variants of one id keep two answers (IS-39)
- auction: the badge says Auction under the gavel in its own tone, Vendor under the coins in amber
- auction: the (?) help explains Auction and Vendor from the live settings
- auction: the verdict panel shows Vendor: and Auction: ~<net>, one price a line, after the word's line
- auction settings: four rows on Keep or Sell > Prices, dimmed without Auctionator, the client's lengths, a change re-judges
- auction: a profile switch, copy or reset makes every kept verdict stale (its auction settings came with it)
- auction settings: the Prices tab leads Keep or Sell, and no subgroup is drawn twice on either page
- auction settings: the badge row says the badge sits on the tooltip's right side (R5-DW-12)
- auction: How sure's money line stays on its word's side of the margin at the edge (R6-REV)

### test_item_search_tip.lua (43)

- item search tip: one Item post call is registered at OnEnable, once a session
- item search tip: the first item hover loads ForeverDB the next frame, never in the post call; the block from the next hover (clients-§11)
- item search tip: a hover asks only for the block it would draw: switch off, Shift-only without Shift, or test mode ask nothing
- item search tip: without ForeverDB (or a failed load) no block, not even Crafting
- item search tip: separator, label line, Drops from, Sold by and Quests, in order; no hint unbound
- item search tip: an unknown drop rate reads a ? on the right, never "rate unknown" (R6-DW-04)
- item search tip: a Horde player's Sold by hides the Alliance trainer by default and counts it (R4-DW-08)
- item search tip: the hint names the bound key as the client writes it, and its switch hides it
- item search tip: the separator stays one physical pixel when the UI scale moves between two shows (R4-REV)
- item search tip: the separator's pixel is LibKa0s-Core's public PixelSize
- item search tip: the separator hangs from the spacer line on two invisible edges, 8 in, one pixel, is.tipRule
- item search tip: a refill of the same item keeps the separator up: no one-frame gap
- item search tip: a refill never draws the separator at a second height: no ghost line
- item search tip: the post call never shows the tooltip mid-fill; a paint outside a fill does
- item search tip: Separator line off: no spacer and no hairline; the label line stays
- item search tip: sections follow their switches and the stored order; Quests labels each quest's relation (IS-9)
- item search tip: an objective that drops reads Drop for quest; a quest the item starts and needs reads Starts quest, once (IS-9)
- item search tip: a quest item ForeverDB ties to no quest reads Quest item (quest unknown) (IS-9, the owner)
- item search tip: every section's rows start with the reasons' muted gold bullet; headings stay bare (the owner, 2026-11-28)
- item search tip: the drop count setting caps the rows, the rest is "and N more"
- item search tip: a quest row reads mark, Title (Level) in its tone on the left, Giver - Zone on the right (R4-DW-09)
- item search tip: quest marks in the game's style: yellow !, dim !, gray ?, green ?, a green check; completed hidden by default
- item search tip: the window's quest marks are the tooltip's, at MARK_SIZE
- item search tip: crafting glyphs: a fat up arrow for a skill-up, a thick gray dash for none, a dark gray lock for not known
- item search tip: recipe rows show their skill breakpoints in their hues, memoized per recipe and emptied by a skin switch
- item search tip: an item with nothing to show gets no block, title and hint included
- item search tip: never twice per show; the client's refresh, a hide and another item write it again
- item search tip: every item tooltip, comparison tooltips only with their setting
- item search tip: Shift-only writes the block only while Shift is held
- item search tip: the tooltip switch, a stand-down and a forbidden tooltip write nothing
- item search tip: a fill nested in the post call (Pawn's private scan tooltip) is skipped, never recursed (R5-DW-00)
- item search tip: an error inside the post call releases the guard (R5-DW-00)
- item search tip: it reads only data.id and data.hyperlink, and a secret id writes nothing
- item search tip: the rows follow the player: the level band and the zone move a creature up
- item search tip: every section stops at Rows per section, the rest one "and N more" line
- item search tip: only the professions you know: the rest counted on one dim line, or that line alone
- item search tip: crafting rows are a table: glyph and name left, skill levels and profession right in fixed columns (R5-DW-09, R5-DW-10)
- item search tip: a larger body text widens the crafting profession column instead of cutting the name short (R5-REV)
- item search tip: the options are one table, refilled from the settings on every call (review F-003)
- item search tip: a held item's refill reuses its lines and still paints them (ItemSearch#4)
- item search tip: every input the lines read forces a rebuild (ItemSearch#4)
- item search tip: test mode's edges rebuild the canned item's lines; facts not kept are never cached (ItemSearch#4)
- item search tip: the lines cache holds one entry per tooltip: another item replaces it (ItemSearch#4)

### test_item_search_tip_fonts.lua (11)

- item search tip: each line is drawn at its role's size: label 14, headings 12, body 11, a note 10, the spacer untouched
- item search tip: the client's own lines above the block are never touched
- item search tip: every font string the block sized is put back on a clear and on a hide
- item search tip: a repost or a refill never compounds a size; a moved label line goes back to normal
- item search tip: a size setting shows on the next paint, kept lines or not, clamped to its range
- item search tip: after a hover and a clear, a change to the tooltip font's size reaches every line (review F-002)
- item search tip: a line drawn in a role font keeps the tooltip font's shadow and justification (review T10, F1)
- item search tip gap: a gap line under every section heading in TIP_HEAD_GAP points, the rows after it (FU-IS-HEADGAP)
- item search tip gap: one gap a drawn heading; a section switched off leaves none behind (FU-IS-HEADGAP)
- item search tip gap: the same small gap above every section heading as below it, one spacer each (FU-IS-HEADGAP2)
- item search tip gap: the first heading right under the label gets the gap too; no reasons, no hint (FU-IS-HEADGAP2)

### test_item_search_tip_block.lua (10)

- tip block: a fill draws the rule, the label and rows in role fonts, and the badge on the label line
- tip block: the badge and the crafting column survive a refill of the same item and are swept after another
- tip block: a comparison tooltip draws nothing by default, the whole block with its setting
- tip block: stood down, a fill draws nothing; stood up again, the next fill draws the block
- tip block: the block is LibKa0s-TooltipBlock-1.0's, one hook in its Item list, read through RuleOf, Held and Hung
- tip block: a stand-down takes the block down at once and unhooks it; a stand-up hooks it again
- tip block: the key reads an item tooltip that answers only its tooltip data
- tip block: a repaint after a hover on one tooltip and a block on another never touches the first one's lines
- tip block: a size row's repaint reaches a pinned tooltip after a hover on another one cleared
- tip block: a paint after a clear hangs exactly what it draws (no region of the last item counted)

### test_npc_search_tip.lua (52)

- npc tip compat: a creature's or vehicle's id from its GUID; players, pets, secrets and junk none
- npc tip compat: the unit tooltip's GUID from the post call's data, else GetUnit and UnitGUID
- npc tip compat: the modifier setting's key: always, Shift, Ctrl, Alt
- npc tip: a rare's hover draws the label with its facts and its sections in the spec's order
- npc tip: worth per kill counts a drop at its auction net when the verdict's rule says Auction (FU-IS-WORTH, C4)
- npc tip: no block for a player, a pet, a secret GUID or a creature with nothing to show
- npc tip: the first creature hover loads ForeverDB the next frame; the indexes build the frame after; then the block
- npc tip: the indexes are never built in combat; the hover after it builds them
- npc tip: a ForeverDB_Full load never rebuilds the creature indexes inside the post call
- npc tip: after a cache clear with the same tables nothing rebuilds and no hover is lost
- npc tip: a quest under a collapsed log header still reads as in your log (IsOnQuest)
- npc tip: the gates: the tooltip switch, the creature switch, the stand-down and the modifier
- npc tip: never twice: a second post call for the same creature without a clear writes nothing
- npc tip: each section switches off; every section off is no block at all
- npc tip: the sections follow creatures.sectionOrder, and a move refills the block
- npc tip: rows stop at tooltip.rows with "and N more"
- npc tip: Quests and Worth per kill rows, and the Quests "and N more", carry no dot
- npc tip: a Skyborne player's race-limited drop quest is listed under Quests (FU-IS-RACEBIT)
- npc tip: a quest in your log is listed though its race mask refuses you (FU-IS-RACEBIT)
- npc tip: a quest in your log is orange with the game's `?` (IR-IS-T1, R1), first, and names its drop
- npc tip: a quest in your log shows its progress from the quest log: "3/10 Invented Fang" (IR-IS-T2, R2, R3; IS17-1)
- npc tip: every objective done is green, and the progress moves with the quest log (IR-IS-T2, R2)
- npc tip: the objectives are read once per quest log generation, not per refill (IR-IS-T2)
- npc tip: a quest ready to turn in is the green `?` with "turn in" (IR-IS-T1, R1)
- npc tip: a quest not picked up is the `!`; too low the dim `!` "from level N" (IR-IS-T1, R1)
- npc tip: a completed quest is the green check, shown only with Hide completed off (IR-IS-T1, R1)
- npc tip: each drop row starts with its item icon, cropped 0.08, with no border whatever the verdict (IR-IS-T3, FU-IS-NOEDGE)
- npc tip: a drop row's name starts GAP past its icon, the "for <quest>" line under the name (FU-IS-GAP, F1)
- npc tip: the icon's room is measured in the line's font and asked wider when drawn narrow (FU-IS-GAP2)
- npc tip: the clamps of the icon room's correction and its fallback with no measure (FU-IS-GAP2)
- npc tip: with the badge off the drop icons stay, with no border (IR-IS-T3, FU-IS-NOEDGE)
- npc tip: an item with no icon draws the media fallback, whole; icons are read once per item (IR-IS-T3)
- npc tip: fewer drop rows hide the icons past them at once; a warm refill sets nothing again (IR-IS-T3)
- npc tip: Still need rows carry the item icon with no border, its name in its quality color, no check mark (IR-IS-T3, FU-IS-NOEDGE)
- npc tip: the lines are kept per tooltip: a refill builds nothing; a quest log update builds again
- npc tip: the options read the defaults, and an unknown order or modifier falls back
- npc tip: a vendor's stock and a trainer's counts
- npc tip: a stand-down cancels a next-frame prepare still pending (slash-commands-§7, IS-26)
- npc tip: learning a trainer's spells moves its counts on the next hover (SPELLS_CHANGED)
- npc tip: every section's "and N more" carries no dot, as Quests' (FU-IS-MOREBULLET)
- npc tip roles: each line names its library role; a role's side has no tone, a meaning tone stays (IR-IS-T5, #142)
- npc tip roles: the painter draws a role's side in the library's role color, a meaning tone in its own (IR-IS-T5)
- npc tip roles: a note and the hint draw one point under the body size, at the role's step (IR-IS-T5)
- npc tip rules: no rule between the sections, only the separator above the label; the switch takes it (FU-IS-HEADGAP3)
- npc tip gap: every section heading is followed by a gap line in the gap size, then its rows (FU-IS-HEADGAP)
- npc tip gap: no stray gap: a heading with nothing under it, a section switched off, every section off (FU-IS-HEADGAP)
- npc tip gap: painted at TIP_HEAD_GAP points, kept by a size repaint; the hung icons stay on their rows (FU-IS-HEADGAP)
- npc tip gap: every section heading has one small gap line above it as well as below, separator on or off (FU-IS-HEADGAP2, FU-IS-HEADGAP3)
- npc tip gap: no stray gap above: a lone heading closes on itself, a switched-off section leaves none (FU-IS-HEADGAP2)
- npc tip gap: the gap above Top drops is drawn at TIP_HEAD_GAP, no rule on it, never a full blank line (FU-IS-HEADGAP2, FU-IS-HEADGAP3)
- npc tip gap: a creature heading's spacing is the item block's: the same gap lines, roles and sizes around it (FU-IS-HEADGAP3)
- npc tip settings: the Separator line row names the line above the block alone (FU-IS-HEADGAP3)

### test_item_search_verdict.lua (38)

- verdict: quest parts: +60 in the log or ready, +35 one you can pick up, +50 a quest it starts, 80 in all
- verdict: crafting parts: known orange 30, yellow 20, green 8, gray 0; learnable +10; 50 in all; others +3 to 9
- verdict: gear: +70 an upgrade, +20 a sidegrade, nothing for an item you cannot wear
- verdict: dampers: -20 easy to buy again (3 vendors, or 500 copper a unit), -15 every use gray or done
- verdict: a poor item stays at 15 unless a quest wants it; a quest item is floored at 20
- verdict: the bars: 19 sells, 20 and 49 hold, 50 keeps; Sell, Toss or Hold under 20 by the sell price
- verdict: a new collectible is a Keep at 100, nothing else worked out
- verdict: confidence tiers: High at 80, Medium from 50 to 79, Low under 50
- verdict: each confidence input is needed only when the score needs it, and counts when answered
- verdict: under High the hint names the heaviest unanswered input's fix
- verdict: a Low confidence never says Toss: it holds
- verdict: gear whose gear verdict has not answered never says Toss, at any confidence
- verdict: the reasons are the top two by points; Sell and Toss name the price first
- compat: money reads in gold, silver and copper coins on both clients, never a bare number (R5-DW-11)
- verdict: the scoring help's collectible number is the scorer's own constant (R5-REV)
- verdict: the scoring help reads in sections: gold headers, bulleted entries, a blank line between (R6-DW-03)
- verdict: the reasons always carry the largest negative part, so the shown parts explain the score
- verdict score: the use value picks the word, unclamped; the score is how sure (R6-DW-07)
- verdict score: the design's worked examples (R6-DW-07)
- verdict score: each word's evidence, edges 0.5 and clear calls 1 (R6-DW-07)
- verdict score: the money part for Auction, Vendor and Toss (R6-DW-07, IAU.Money)
- verdict score: Toss, Auction for no vendor, and a Low hold read their money and data known (R6-DW-07)
- verdict score: the breakdown's lines add up to the use value; its score is the badge's (R6-DW-07)
- verdict breakdown: How sure says each evidence part, the data known and the score (R6-DW-08)
- verdict: the badge is one pill: icon and <Verdict> <score> in dark ink on the verdict's tone; no tier (R5-DW-02)
- verdict: on the tooltip the pill hangs on the tooltip's right side, smooth, never measured, never over the label (R5-DW-01, R5-DW-02)
- verdict: the client's sell price and bind type reach the verdict; a cached item answers the item info
- verdict: the memo keeps one answer per item until a quest, skill, level or cache event, or its retry
- verdict breakdown: the score's parts in the order the score adds them, adding up to the score (R4-DW-11)
- verdict breakdown: a zero part is left out; the dampers, the poor cap and the quest-item floor are listed
- verdict breakdown: the word's line for each bar, a plain hint for a missing input, never the tier
- verdict breakdown: the tooltip's verdict is unchanged by it, and builds no breakdown
- verdict score: the memo keeps a new answer when the use value moves under the same score (R6-DW-07)
- verdict host: every event the instance listens to has its row, and no row is dead (ItemSearch#6)
- verdict host: with the library absent the stand-in lists no event, so no row is registered (ItemSearch#6)
- verdict host: Search Master answers none of the instance's reads, so each is the library's (LibKa0s#111)
- verdict host: the instance stands up lazily, its first gear read waits for the first ask (LibKa0s#108)
- verdict: a Sell's price pair, Vendor then Auction, counts as one reason; the tooltip draws each on its own line (the owner, 2026-11-28)

### test_item_search_badge.lua (5)

- badge look: the Look rows on the Badge tab, their ranges and values
- badge look: the defaults draw today's colors, the swatches hold them; flags default none
- badge look: each look's own colors, the skin's off, on the tooltip's pill and the panel's
- badge look: a size or flags change resizes the pill and the room the tooltip keeps for it
- badge look: a profile switch builds the badge from the new profile's look

### test_item_search_key.lua (18)

- item search key: the press's decision follows the owner's table
- item search key: a pinned chat link's tooltip is not a hover; only GameTooltip and its comparisons are read
- item search key: with no item tooltip a press opens the window empty, and the next press closes it
- item search key: over an item tooltip it opens that item; over another it switches, over the same one it stays
- item search key: a comparison tooltip counts; a hidden one and a pinned chat link's do not
- item search key: with the window open on an item and a chat link pinned, a press with no hover closes it
- item search key: stood down, a press refuses with the one line and opens nothing
- item search key: Ctrl-Alt-S (ALT-CTRL-S) is bound at the first PLAYER_ENTERING_WORLD on a free key, saved to the set in force
- item search key: a bound ALT-CTRL-S that is not ours is left alone, and the hint is omitted until a key is bound
- item search key: a binding that already has a key keeps it
- item search key: once per character: a key the player clears is not put back
- item search key: in combat the default waits for the combat's end
- item search key: every key an old ItemSearch command holds moves to its Search Master command at login, saved once
- item search key: with no old ItemSearch binding the move writes and saves nothing
- item search key: the move runs before the defaults, so a moved key is kept and Ctrl-Alt-S is not read as busy
- item search key: in combat the move waits for the combat's end
- item search key: the bound key's text reads Ctrl, Alt, Shift order, and the window's footer carries no key hint (W2)
- item search key: every key constant the addon binds is in the client's canonical modifier order

### test_wowhead.lua (30)

- wowhead: the address for an item, a creature and a quest, on WoW Forever's Wowhead
- wowhead: the window shows the address selected and focused, with its line and a Close button
- wowhead: a small fixed window: no grip, no scroll, a one-line box and a centered Close (FU-IS-WHBOX)
- wowhead: one window, reused: a second link replaces the address in the same frame
- wowhead: a typed key never changes the address in the box
- wowhead: the window opens in combat: the link window is not protected
- wowhead: stood down, the window closes and the key refuses
- wowhead key: over an item tooltip it shows the item's address
- wowhead key: over a creature's unit tooltip it shows the creature's address
- wowhead key: over a quest tooltip it shows the quest's address
- wowhead key: over a 1.12-style quest log title it shows that quest's address
- wowhead key: over a quest log entry that carries its quest id it shows that quest's address
- wowhead key: over the window's rows it shows the row's item, creature or quest
- wowhead key: over a forbidden frame, or one whose name or id cannot be read, it does nothing and raises nothing
- wowhead key: over a row of an item's Quests tab it shows that quest's address, and the row stays unclickable
- wowhead key: over nothing it does nothing and says nothing
- wowhead key: a press writes a [TIMING] line while debug logging is on
- wowhead key: Ctrl-Alt-W (ALT-CTRL-W) is bound at the first PLAYER_ENTERING_WORLD on a free key
- wowhead key: a bound ALT-CTRL-W that is not ours is left alone, for good
- wowhead key: once per character: a key the player clears is not put back; a key of their own stays
- wowhead key: in combat the default waits for the combat's end
- wowhead button: the subject header carries it for an item, a creature and a quest
- wowhead button: beside Nearest spawn on a creature, in the header's corner otherwise
- wowhead button: the name's hover and Shift-click area is the rendered name, capped at the name's width (IS13-R2)
- wowhead button: the fold hides it with the body and brings it back
- wowhead slash: a kind and an id, or a bare id for an item
- wowhead slash: with no argument it links what the window shows; with nothing shown it prints the usage
- wowhead slash: bad input prints the usage and opens nothing
- wowhead slash: /sm help lists the verb
- wowhead: [TS-5] in test mode a canned creature or quest offers no Wowhead link; a canned item keeps its own

### test_tip_marks.lua (3)

- tip marks: the escape is the whole 64x64 canvas at the text's height, tinted as 0..255
- tip marks: a non-wrapping line and its text; names in quality colors
- tip marks: a row is `• Label: value`, the bullet and label muted gold, the value plain or in its tone

### test_row_tooltip.lua (18)

- row tooltip: it opens beside the window, TOPLEFT a TIP_GAP right of its edge, level with the row
- row tooltip: with no room on the right it opens left of the window, TOPRIGHT a TIP_GAP left
- row tooltip: the room is measured at each frame's effective scale
- row tooltip: unreadable geometry places nothing; the fallback attaches it above the row
- row tooltip: a window row's tooltip goes beside the docked Offer panel, not over it
- row tooltip: the docked Rolls panel is part of the window group; an Offer row prefers its own side
- row tooltip: a window row below a short Rolls panel opens flush beside the window (AF-DW-TIP)
- row tooltip: flush on the left too, beyond a left Rolls panel only where it overlaps (AF-DW-TIP)
- row tooltip: a hidden panel or a panel's own row keeps today's rule; an unmeasured flush keeps the group
- row tooltip: a docked panel's row never opens over the window; a hidden or floating panel is ignored
- row tooltip: GroupOf is the outermost frame and its docked panels, in name order
- row tooltip: a cell, a button or an icon in a marked row opens at the row's top, not its own
- row tooltip: a group as wide as the screen falls back above the row, centered (body rule 4)
- chrome tooltip: centered TIP_GAP above the control, below only without room above
- row tooltip: the chrome and the body rules are the library's PlaceOr, remembered as one call
- row tooltip: a match row's and a table row's item tooltips open beside the window, level with the row
- row tooltip: with no room on the right a row tooltip opens left of the window
- row tooltip: a tab is attached above itself (the chrome rule)

### test_tooltip_placement.lua (4)

- tooltip placement: every hooked widget is classified by the file that built it
- tooltip placement: the grid's section marks and chip are chrome, its rows and column labels body
- tooltip placement: a hover of every hooked widget calls its class's placer, owned at ANCHOR_NONE
- tooltip placement: the addon's own code names no cursor or corner anchor (anti-pattern #119)

### test_item_search_window.lua (58)

- item search view: the box's text is an id (all digits), a name (two letters or more), short or empty
- item search view: an id is looked up directly, without ForeverDB from the client's cache, else a bare row
- item search view: a name searches ForeverDB only once it is loaded; before it says loading, without it the spec line
- item search view: a source's map is the one with the most spots (the lower id on a tie), its first spot the pin
- item search view: the item line names quality, class, subclass, level and id; the footer names ForeverDB's state
- item search view: the matches sort by Best match (SearchItems' order), Name or Item id
- item search window: the Show window key opens it, with the search box focused, and closes it
- item search window: `/sm search <id>` shows the item, `/sm search <name>` lists the matches, bare opens it
- item search window: the search runs 0.25 s after the last key, and Enter shows the first match
- item search window: without ForeverDB an id still shows the item, with Crafting and the spec §1 line
- item search window: ForeverDB installed but not loading: the matches note agrees with the notice
- item search window: the first open loads ForeverDB; opened in combat, a search says loading until combat's end
- item search window: the title is the short brand, the footer ForeverDB alone, and the lock holds the title-bar drag
- item search window: it opens at 1180 x 680, resizes from the corner down to 900 x 520, and keeps its size
- item search window: a saved size under the new default is kept; only the minimum clamps (R9)
- item search window: a wider window gives the tables' flex columns the room
- item search window: every text takes the table font and the one row height
- item search window: recent searches are gone: no list and no store
- item search window: the matches' header counts them and sorts them
- item search window: the search box's clear mark replaces the Clear button and empties the matches at once
- item search window: a key typed in the box waits the window's debounce alone, not the box's as well
- item search window: the selected match wears the selection look; hover is its tooltip; shift-click links it
- item search window: the header's icon and name show the item's tooltip and shift-click link it
- item search window: the blade has a tab per section with rows, its count in the label, and remembers the pick
- item search window: the Quests tab's marks are the tooltip's, game-style at MARK_SIZE: ready, in the log, can pick up
- item search window: the section header counts the rows, names the sort and shows Reset only off the default
- item search window: a column's title sorts the table, and a second click flips it
- item search window: a column title lights under the pointer and shows the triangle its click would give
- item search window: every row has a tooltip under the Ka0s rules, a stripe on every other one and the hover wash
- item search window: Linen's Crafting tab: the glyphs, the My professions chip and the filtered count
- item search window: a known recipe with no skill-up draws the tooltip's thick gray dash (R4-DW-02)
- item search window: not-known recipes say Trainer or name their recipe item, and a click opens it (ISR3-DW-08)
- item search window: Sold by's Only my faction starts at Hide the other faction's vendors, and Reset returns to it (R4-DW-08)
- item search window: the Crafting tab's filter follows Only professions you know when the setting moves
- item search window: a corner drag, a sort click or a tab pick re-lays the table without building it again
- item search window: a show builds the open tab's rows alone; each other tab builds on its first pick (IR-IS-W6)
- item search waypoints: who draws the way is the library's shared list, by the setting and what is loaded (LibKa0s#141)
- item search waypoints: a TomTom global without the TomTom folder loaded is not TomTom (LibKa0s#141)
- item search window: Chat only names the place in the library's one line and draws no arrow (LibKa0s#141)
- item search window: with TomTom loaded, Automatic sets TomTom's waypoint at the spot; never the client's
- item search window: TomTom refusing the point falls to Search Master's arrow, else to chat
- item search window: without TomTom, Search Master's arrow points at the spot; Search Master's arrow wins over TomTom
- item search window: a pin is a dim map pin, lit on its row's hover, and its tooltip names the arrow
- item search window: a stand-down takes Search Master's arrow down
- item search window: the arrow's tooltip opens beside the arrow, owned at ANCHOR_NONE
- item search settings: the arrow's rows are LibKa0s's, dimmed while TomTom draws the way
- item search window: a stand-down closes it
- item search tooltips: the chrome opens attached to its control, every body tooltip beside the window
- item search tooltips: the Makes cell's item tooltip opens right of the window, level with its row
- item search tooltips: an item tooltip that grows or is moved after Show is placed beside the window again
- item search tooltips: an item tooltip is placed by the library's PlaceOr and follows its growth by FollowGrowth
- item search tooltips: leaving an item control hides its tooltip, not one another frame took
- item search tooltips: leaving a chrome control or the arrow hides its tooltip, not one another frame took
- item search window: a close ends the retry chain and the search debounce (review F-008)
- item search window: the bars take the class color, else the skin's accent, else the swatch, its opacity kept (IS-18)
- item search window: a class that does not resolve leaves the bars to the skin's accent, else the swatch (IS-18)
- item search window: a view-only change leaves the matches list unpainted; the sorted groups are kept
- item search window: the header's and the matches' item icons are cropped by the library's ICON_CROP (skinning-§11, IR-IS-ADOPT)

### test_item_search_browse.lua (19)

- browse history: a push drops the forward, a repeat is not pushed, back and forward walk it
- browse history: it keeps 50 subjects, the oldest dropped first
- browse search: creatures and quests are searched only once ForeverDB is loaded, and each can be off
- browse words: the creature and quest panes' lines
- browse tabs: which tab a new query opens, each tab's label and note, and Indexing
- browse window: tabs under the box count each group; the list shows the open tab's matches alone
- browse window: a new query keeps the open tab while it has rows, else the first with rows; an empty tab is dimmed and still opens
- browse window: a keystroke searches the open tab alone; the other tabs follow, a frame each
- browse window: a keystroke drops the last query's later tab searches; the new query picks its own tab
- browse window: each tab sorts on its own; the Matches mark sorts the open tab
- browse window: Enter shows the first row of the open tab, the tab a new query picks
- browse window: a search typed while the item-name index builds says Indexing, and runs again once it is ready
- browse window: an index ready while the window is closed searches on the next open, never hidden
- browse window: the Search finds switches leave a tab out
- browse window: a creature match shows the creature pane; back and forward walk the history
- browse window: a quest shows the quest pane, its title in the in-log color while it is in your log
- browse window: without ForeverDB a creature shows by its id, with the notice, and no error
- browse links: a creature source row (Drops from, Sold by, Skinned from) opens that creature
- browse key: over a creature tooltip the key opens the window on that creature

### test_npc_search_pane.lua (14)

- npc tabs: extra sorts, a tab's own best label; Drops is Item, Chance, Quest, Verdict, Value, pin (R8)
- npc tabs: every creature and quest tab reads the one column grammar, name first and the pin last (R9, IR-IS-W5)
- npc cells: the nearest spawn by distance, else your zone's, else the busiest map, another continent named
- npc cells: the creature's rows, each tab in its order with its cells and sort keys
- npc cells: the quest view's rows, who gives and takes it, its objectives and rewards
- npc words: the creature's line with its reaction and zone, the quest's with faction and status
- npc pane: a creature's tabs, each only with rows; the Drops tab in chance order with its sorts and filters
- npc pane: one Value column, the same with or without Auctionator; its hover names both prices (R8)
- npc pane: row clicks open items, creatures and quests through the history
- npc pane: the quest view's header and objectives; a trainer's tab opens a recipe's made item
- npc pane: the header's worth with its money range, the Nearest spawn button, the con color
- npc pane: while the creature indexes still build, the header says ForeverDB is being read
- npc pane: without ForeverDB a creature and a quest show no tabs, and no error
- npc pane: a quest's title and a creature of unknown level name a skin token that exists (no error)

### test_debug_timing.lua (12)

- debug timing: nothing at all while debug logging is off
- debug timing: a creature hover, a window show and the key each write their parts
- debug timing: a creature window show's paint carries its parts (facts, rows, header, tabs, table, ...)
- debug timing: a long frame is logged with the last Search Master work; a short one is not
- debug timing: a long frame's line says how the Lua heap moved across it, and calls a big drop the collector's
- debug timing: the first creature block names its parts and the next frame; a cold hover steps the collector
- debug timing: an item hover writes its parts, the recipe index and gear snapshot flags and its lines
- debug timing: the item hover line says when the hover took the lazy gear snapshot
- debug timing: the first item and creature blocks log the next frames whatever their length
- debug timing: the collector step after a cold creature hover says its cost
- debug timing: the idle recipe build says when it finished, its steps and its largest step
- debug timing: with debug logging off an item hover and the first blocks write nothing

### test_npc_search_step.lua (11)

- npc step: a creature hover after /reload: the load the next frame, one step a frame from the frame after, never in the load's
- npc step: the key over a creature after /reload: the window opens, Full loads the next frame, the steps follow, the Drops tab fills
- npc step: Full loaded mid-session: the pane shows the base's rows, no lookup builds; the run's end empties the caches and repaints
- npc step: the stand-down cancels the stepper mid-run; the stand-up's next ask goes on
- npc step: combat pauses the stepper, its progress kept; it goes on after combat's end
- npc step: the window opened in combat before the load: the load and then the steps follow combat's end
- npc step: before any build a lookup builds nothing and a hover draws nothing; a stepper with nothing to do ends at once
- npc step: once the indexes are built for the tables read now, a window show arms no step
- npc step: once a build has finished, a later run's first step writes an "after the build" [TIMING] line
- npc step: every stepped pass is held to the owner's 5 ms a step; an index step is logged only past 2x the budget
- npc step: the first build queues an idle pre-warm that keeps the target creature's facts

### test_npc_search_badges.lua (14)

- npc badges: the window's show works out a fixed few badges in its own frame, the rest marked pending
- npc badges: after the show, the pass works out the rows in view only, a few a frame, lands them in place and stops
- npc badges: a pending badge reads a muted placeholder and the Badge sort puts it last
- npc badges: a reopen of the same creature works no badge out and reads no item facts
- npc badges: the badge pass leaves the verdict engine's item-facts cache as it was
- npc badges: a creature hover's Still need asks a bounded number of judges, kept until the verdict's generation moves
- npc badges: a stand-down, a hide and another subject cancel the run; combat pauses it
- npc badges: the window show's [TIMING] line counts its own frame's badges; the pass's end writes its line with the parts
- npc badges: the badge's lighter facts give the verdict the full facts give, for every fixture item
- npc badges: the badge's facts read the vendors alone, never ItemSources, and answer as before
- npc badges: a verdict memo hit answers the entry's retry time and gear signature too
- npc badges: a quest-free drop's badge is not worked out again after a quest log update; a reopen reads it
- npc badges: a quest-linked badge is worked out again after a quest log update; a quest-free one is kept
- npc badges: a bump past the quest log (a skill change) empties quest-free and quest-linked badges alike

### test_npc_search_view.lua (14)

- npc view: a 620-row Drops tab paints only the rows in view and a buffer; the content keeps every row's height
- npc view: a scroll paints the rows that came into view, and only those; their hover and click still work
- npc view: the table's rows before the scroll frame is laid out: the fallback's few, never every row
- npc view: a scroll works out the badges of the rows that came into view, and no others
- npc view: the badge pass works out the rows on screen only; the buffer's rows are painted and keep waiting
- npc view: the show's frame stops working badges out at its budget on the real clock
- npc view: dear badges in view go at a hard average cap: Search Master's time a frame stays near VIEW's rate
- npc view: the Badge sort fills every badge at the fill's share of real time, notes what is left, and sorts once at the end
- npc view: the Badge sort's fill finishes in seconds at 300 fps (CPU-bound), each frame within its slice
- npc view: the Badge sort's fill finishes in about ten seconds at 60 fps (vsync), one 4 ms badge a frame
- npc view: at 60 fps CPU-bound the fill is held by its slice, some twelve seconds over 577 drops
- npc view: without a clock the fill works out at most BLIND badges a frame
- npc view: a Badge sort picked again counts its fill's seconds from the new start
- npc view: the fill's end writes its [TIMING] line; another tab wants no badge

### test_npc_search_uncached.lua (6)

- npc uncached: an uncached drop's badge reads pending, never Hold, and the window asks for the item once a show
- npc uncached: the item's arrival re-works its badge to the tooltip's answer, in place, coalesced
- npc uncached: an arrival for an item not in view, or not pending, or while the window is hidden, does nothing
- npc uncached: an arrival in combat waits for combat's end
- npc uncached: for a cached drop the window's badge is the item tooltip's
- npc uncached: under the Badge sort the fill asks for nothing off screen, and an arrival lands in place

### test_npc_search_flood.lua (5)

- npc flood: with IsItemDataCachedByID the cold facts read no unloaded item, and its worth falls back to iprice
- npc flood: with IsItemDataCachedByID a first hover's facts, badges and Still need load no item
- npc flood: without IsItemDataCachedByID the cold facts read the client for no drop and price from iprice
- npc flood: Compat's non-loading reads answer only a loaded item, and none without the API
- npc flood: the cold hover's debug line names the facts' client item reads and the unloaded ones

### test_npc_search_world.lua (19)

- npc world: the split: a known chance at the 0.1% floor or more, or a quest drop at any chance, is the creature's own
- npc world: LiveDrops leaves the world drops out on ask, counts them, and works out no badge for one
- npc world: Live counts the hidden ones; Worth per kill stays over every drop; Still need keeps the world recipes (IS13-7)
- npc world: Still need's world recipes stay inside the scan cap and never reach the drop lines (IS13-7)
- npc world: the Drops tab opens on the creature's own drops; the tab, header and note count them
- npc world: the filter shows them, built then and once, and hides them again; the counts follow
- npc world: the filter menu names the floor; the funnel and Reset read the toggle
- npc world: the funnel is plain on a creature with no world drop hidden, filled once one is (IS13-R)
- npc world: a row built with the world drops shown carries the mark, and the filter off hides it from a reused build (IS13-R)
- npc world: a profile switch, copy or reset puts the World drops filter at the new profile's setting (IS13-R)
- npc world: a profile switch restarts the Drops tab in the new profile's sort and World drops filter, Reset hidden (IS13-R2)
- npc world: the Badge sort's fill covers the shown rows only
- npc world: a creature with world drops alone still has its Drops tab, empty, with the note
- npc world: the filter tooltip names no world drops filter while nothing is hidden, as the funnel (IS13-R2)
- npc world: the filter tooltip names the world drops filter while some are hidden (IS13-R2)
- npc world: Show world drops is off by default, on the Creatures page, and stored in the profile
- npc world: the setting is the filter's default, and its change applies to the open window
- npc world: the creature tooltip's drop lines follow the same rule and setting
- npc world: the Still need section off asks no collection read on a cold hover; on, it does (IS13-R2)

### test_npc_search_common.lua (15)

- npc common: the threshold is 100 creatures (IS15-1)
- npc common: a drop-only quest whose items 100 or more creatures drop is left out; the rest kept (IS15-1)
- npc common: a quest in your log always shows; the rule off or no counts hides nothing (IS15-1)
- npc common: the window keeps them, marked, and a grouped repeatable is common only when every one is (IS15-1)
- npc common: the precedence: in your log, then Never hide, then Always hide, then the rule (IS15-2)
- npc common: the counts are read once per item while a hover judges its quests (IS15-1)
- npc common: the bootlegger's cloth donations are left out by default; its other quests stay (IS15-1)
- npc common: hidden quests change no drop: Top drops' quest marks, order and Worth per kill (IS15-1)
- npc common: the counts are memoized for the session and read again once ForeverDB_Full is in (IS15-1)
- npc common: the switch and the two lists: rows under Contents > Quests, on by default, empty lists (IS15-2)
- npc common: the creature tooltip follows the switch and the lists, its kept lines rebuilt (IS15-2)
- npc common: the lists' writers keep a quest on one list only and write a new list each time (IS15-2)
- npc common: the page draws both lists under Quests (IS15-2)
- npc common: the window keeps every quest and marks the ones the tooltip leaves out, as the settings say (IS15-3)
- npc common: the Quests tab's filter hides the marked rows until it is ticked, and a row says why (IS15-3)

### test_npc_search_need.lua (17)

- npc need: by class the candidates are recipes, companion pets and mounts only (IS16-1)
- npc need: lockboxes and junk no longer spend the scan's asks, so it reaches further (IS16-1)
- npc need: the world drops set aside keep only the candidates, after the creature's own (IS16-1)
- npc need: at most the scan's asks, past the rows shown, in the drops' order (characterization)
- npc need: the world-drop threshold is 20 creatures (IS16-2)
- npc need: a world-drop recipe is a world drop 20 or more creatures drop (IS16-2)
- npc need: world-drop recipes are left out by default, after the creature's own with the switch on (IS16-2)
- npc need: the creature's own finds are judged before any world recipe, whatever the order (IS16-2)
- npc need: a drop ForeverDB names a toy is marked a toy in the static facts, through the reader (IS-TOY-2)
- npc need: a toy is a candidate the verdict engine judges; an owned one is not listed (IS-TOY-2)
- npc need: a toy has no world-drop rule: listed at any chance, kept aside with the world drops (IS-TOY-2)
- npc need: the creature tooltip leaves the world-drop recipe out until Include world-drop recipes is on (IS16-2)
- npc need: the creature tooltip lists the toy the player lacks and not the one they have (IS-TOY-2)
- npc need: a hover asks the client for the uncached candidates it judged alone, each once a session (IS16-3)
- npc need: their arrival refreshes the open creature tooltip once, which then lists them (IS16-3)
- npc need: an arrival in combat, for an item not asked or after the tooltip moved on refreshes nothing (IS16-3)
- npc need: the Still need section's tooltip names what it judges, toys too, world recipes behind their switch (IS-TOY-2)

### test_npc_search_inlog.lua (12)

- npc inlog: a quest's progress names the item a loot objective is for and the objective's own text (IS17-1)
- npc inlog: In your log is a section of its own, first in the default order and on by default (IS17-1)
- npc inlog: a quest in your log leaves Quests for In your log: its title, then "have/need item (chance)" (IS17-1)
- npc inlog: a kill objective reads "have/need <the objective's text>" with no chance (IS17-1)
- npc inlog: each objective line's tone says how far along it is: 0/Y, X/Y, Y/Y, unknown (IS17-1, option A)
- npc inlog: a quest ready to turn in is the green `?` in the good tone with one "turn in" line (IS17-1)
- npc inlog: a quest it only gives or takes in has one muted relation line (IS17-1)
- npc inlog: the cap and "and N more" count quests, not lines (IS17-1)
- npc inlog: an empty section draws no heading; switched off, Quests still keeps only the rest (IS17-1)
- npc inlog: a stored order without inLog writes it just before Quests (IS17-1)
- npc inlog: an objective line starts under the title's first letter, the mark's room measured at paint (IS17-1)
- npc inlog: Top drops' "for <quest>" line keeps its words, in its objective's progress tone (IS17-1)

### test_npc_search_lazy.lua (7)

- npc lazy: a creature's tab counts from the raw lists match the rows a full build makes, tab by tab
- npc lazy: a quest's tab counts match its rows, money and experience counted only when there
- npc lazy: a show builds the shown tab's rows alone; every tab's label still has its count
- npc lazy: Related builds once when selected, is reused on a reselect and a sort, and its count holds
- npc lazy: the remembered tab opens built; an empty one falls back; history and a World drops flip rebuild
- npc lazy: NP.Kept answers the last build's facts while only one tab is built
- npc lazy: a quest's view builds the shown tab alone and the rest on selection, with their counts

### test_item_search_tabs.lua (25)

- item search tabs: one tab per section with rows, in spec order; Crafting counts my professions of all
- item search tabs: each tab draws the one column grammar: name first, then kind, level, zone, number, For you, pin last (IR-IS-W5)
- item search tabs: every tab of every mode takes the shared widths: Level 64, Chance 120, money 84, For you 110, pin 28 (R9)
- item search tabs: fixed columns keep their width, the flex ones share the rest, a narrow table scales the fixed
- item search tabs: a flex column's weight shares the room in proportion, 1 by default (IR-IS-W4)
- item search tabs: the columns start TABS.INSET in and end TABS.INSET short
- item search tabs: a column's click sorts by it, a second flips it; Best for you is the default
- item search tabs: the view sorts by a column with unknowns last, ties by the ranking, the World drop row last
- item search tabs: each tab's filters narrow its view; the funnel fills and Reset shows while one moved
- item search cells: a level's difficulty color against yours, the game's quest colors
- item search cells: DROPS FROM's rows: the type from its rank, the colored level, the zone, the container's tooltip
- item search cells: SOLD BY's rows: the faction (Horde only for the other side), each row's own price
- item search cells: QUESTS' rows join the objectives, the rewards and the one it starts, with a Role (the relation, IS-9)
- item search cells: a Reward from row with no level in the facts ranks by its quest row's level
- item search cells: the leather's quests from the fake carry their giver and their zone
- item search cells: CRAFTING's rows: the breakpoints, the uses, what it makes and the status
- item search cells: a not-known recipe's Status says where it is learned: a trainer, a vendor, a quest, a drop (ISR3-DW-08)
- item search cells: a recipe source's tooltip caps each kind, and of several recipe items the best source wins
- item search cells: Known, Learn at N and No <profession> keep their Status; the last two still open the recipe item
- item search cells: the Skill cue: the orange start always, your band bracketed and bright, the rest dimmed
- item search cells: a gathering line names its profession; a learned-only recipe's Skill is ? with a tip
- item search cells: a creature's name says Rare and Elite one way, a level is in its difficulty color, a container carries its icon (R9)
- item search cells: SKINNED FROM's Skill: level x 5 above 20, (level - 10) x 10 from 11, red above your rank
- item search cells: Counts gives every tab's rows, sources and My professions count, with no row built (IR-IS-W6)
- item search cells: Build with a tab key builds that tab alone; the others stay unbuilt (IR-IS-W6)

### test_item_search_header_marks.lua (6)

- header marks: Filter · Sort read left to right, packed right, a hidden Reset leaving no hole
- header marks: the marks are the library's strip, at its pad and gap
- header marks: with the library absent the section header draws no marks and still paints
- header marks: the matches' header carries Sort alone, the verdict panel's none
- header marks: a narrowing filter fills the funnel in text.accent, the funnel in win.bg, through a skin switch
- header marks: each mark keeps its chrome tooltip and its click

### test_item_search_fold.lua (10)

- item search fold: an open window shows its title bar, its body and its grip
- item search fold: a settings pass leaves the saved size and point as they were
- item search fold: the minimize mark folds the window to its title bar and expands it back
- item search fold: the state lives in the profile; a profile without it opens expanded
- item search fold: a fold never writes the saved size or point, and the title bar stays put
- item search fold: folded, the search debounce and the retry chain stop; the expand runs them
- item search fold: showing an item or searching for text expands a folded window
- item search fold: the window has no secure children, so it folds and expands in combat
- item search fold: folded in test mode, the title bar carries the mode word the strip did (preview-mode)
- item search fold: test mode turned on over a folded window expands it on the canned set under the strip

### test_item_search_grip_lock.lua (8)

- item search grip lock: unlocked, the grip shows and a press starts sizing
- item search grip lock: locking hides the grip and refuses a press; unlocking gives both back
- item search grip lock: the lock mark and /sm lock reach the grip
- item search grip lock: a profile switch to a locked profile hides the grip
- item search grip lock: fold and expand while locked keep the grip hidden
- item search grip lock: locked while closed, the window opens with no grip
- item search grip lock: a window first built locked has no grip
- item search grip lock: test mode turned on over a folded, locked window expands it with no grip

### test_item_search_fade.lua (7)

- fade: the General page's Window tab carries the three rows, after Master controls and before the skin
- fade: the owner's config is the profile's Window tab, read at every show and hide
- fade: the window fades in to its opacity and out to hidden; a second press reverses a fade-out
- fade: 0 s and the setting off show and hide the window at once
- fade: an opacity change is the resting alpha the next fade-in ends at
- fade: the debug console follows the Window tab
- fade: test mode opens the window through the fader, and its end fades out the window it opened with nothing canned on it

### test_item_search_head_icons.lua (6)

- head icons: every section ships an icon, drawn cropped at the text's height in front of its tooltip heading
- head icons: a pick shows on the next tooltip and the window header; the shipped icon is stored as none
- head icons: a glyph keeps its color, drawn whole and tinted; a reset drops both
- head icons: the rows refuse an unknown section, an empty pick and a color not six lowercase hex digits
- head icons: Contents draws Section icons, one icon chooser per section; the page's Defaults resets the picks
- head icons: the addon's stand-down stands the icon browser down until the stand-up

### test_item_search_panel.lua (17)

- verdict panel: shown under Matches while you hold the item in your bags, with the tooltip's badge
- verdict panel: shown when the item is only in your bank (the client's cached count, bank closed)
- verdict panel: shown when you hold none, You have 0 (R7, IR-IS-W3); hidden with no item and on a quest
- verdict panel: hidden on a creature, the Matches list to the footer; a Drops row's click opens its item (FU-IS-PANE, F3)
- verdict panel: shown on the Items search tab alone; another tab hides it, the Matches list the whole column (FU-IS-PANE, F3)
- verdict panel: its lines are the verdict module's breakdown, in order, adding up to the score
- verdict panel: + points green, - points red, the word's line in plain words, then How sure (R5-DW-04..06, R6-DW-08)
- verdict panel: a (?) beside the badge explains the score from the scorer's own numbers (R5-DW-07)
- verdict panel: the tooltip's pill, the panel's pill and its (?) are one size, within a tooltip line (R6-DW-02)
- verdict panel: a bag change for the item repaints it, throttled, down to You have 0
- verdict panel: the column under the search tabs splits 60% Matches, 40% verdict, again on every resize (FU-IS-PANE, F2)
- verdict panel: a corner drag re-lays it without working the breakdown out again
- verdict panel: while the item's info is still loading it is worked out again on its own, four times at most
- verdict panel: an item you only wear is not held; one worn, one in the bags and two banked reads You have 3
- verdict panel: a gear change works the breakdown out again, so it and the tooltip's badge agree
- verdict panel: still loading after its retries, a repaint or coming back to the item works it out again
- verdict panel: the auction house closing repaints it, as the verdict reads Auctionator's prices again (R6-REV)

### test_item_search_round7.lua (5)

- item search window: a corner drag moves the columns and the panel, painting nothing until the mouse comes up (R7-DW-01)
- verdict panel: its first header reads Why this verdict (R7-DW-03)
- verdict panel: every line but the blank one explains itself on hover (R7-DW-02)
- verdict tips: every part and How sure key the scorer emits has a tooltip, its numbers read live (R7-DW-02)
- verdict tips: every breakdown line the scorer builds carries a key with a tooltip (R7-DW-02)

### test_item_search_settings.lua (28)

- item search settings: every spec §4.7 row is on the page, in order, with its default
- item search settings: the defaults are the spec's (on, off, on, on, off; 3 rows, my professions; the window's)
- item search settings: the seam refuses an out-of-range count, a fractional size and a bad order
- item search settings: a dimmed knob names what it needs; the block's switch dims its sub-rows
- item search settings: the block's switch says ForeverDB loads at the idle moment after login, not on the first hover
- item search settings: Bar color declares the player's class, Use class color right after it, then the skin's (IS-18)
- item search settings: the switches reach the load, and the window's switch closes an open window
- item search settings: Sections is one drag list, a row a section with its checkbox, in the stored order
- item search settings: a row's checkbox switches its own section, and follows the row through a move
- item search settings: in combat a row's checkbox and a move are refused, nothing written (options-ui-§2)
- item search settings: Moved is a pure splice, and an index outside the list changes nothing
- item search settings: a render parks the list first; its host never rides a released placeholder; the pooled list is kept
- item search settings: the strip is Item tooltip, Contents, Badge, Search Master window, Waypoints; no Keybindings tab
- item search settings: each tab's subsections in strip order; none restates its tab's name or a stem
- item search settings: the pins and the Waypoints choice each name the row they need (options-ui-§21)
- item search settings: the arrow's blocks show while Waypoints can pick the arrow, hidden under TomTom (options-ui-§22)
- item search settings: the Search Master window's gear opens the settings panel
- keep or sell: the Prices rows lead, then the library's six at comparison.*, defaulted from defaults/Profile.lua
- comparison: a write through the seam reaches the verdict engine and makes every kept badge stale
- comparison: the two editor tabs draw through this addon's Options instance, every write through the seam
- comparison: the noStats import line names no addon (the library's string, in this addon's locale)
- item search settings: no tab has a note flush on the control under it (LibKa0s#127)
- item search settings: Waypoints offers the library's shared list, Chat only included (LibKa0s#141)
- item search settings: Waypoints names TomTom while Automatic resolves to it
- item search settings: Waypoints names Search Master's arrow without TomTom
- item search settings: Waypoints names the forced choice under TomTom or arrow
- item search settings: a tab click and a profile switch re-show the kept Contents body, refreshed (IR-IS-ADOPT, #160)
- item search settings: a profile whose Waypoints choice hides the arrow's rows builds the tab anew (IR-IS-ADOPT, #160 probe)

### test_npc_search_settings.lua (14)

- npc settings: every spec §6 row is on the Creatures page, in order, on its tab, with its default
- npc settings: the spec's defaults: on, always, chance, every section, gray kept, others left out, grouped
- npc settings: the choices check their values; a bad one is refused through the seam
- npc settings: the block's rows dim with either switch off; the window rows with the window off
- npc settings: the page's Defaults puts every row back and touches no other page
- npc settings: Sections is one drag list of the block's eight sections with their checkboxes; Rare and spawn count and Hide gray drops under Details
- npc settings: a move writes creatures.sectionOrder whole; a row's box switches its section; Defaults restores both
- npc settings: the in-log highlight is the owner token is.inLog, orange under Ka0s Default
- npc settings: Search finds Items off lists no item; Creatures and Quests still list theirs
- npc settings: the Drops tab starts in window.dropsSort's order, and Reset puts that order back
- npc settings: the Drops table's start order offers Value, the per kill column's word (R8)
- npc settings: /sm npc is in the slash table, after search
- npc settings: /sm npc <id> shows that creature, /sm npc <name> its first match, with the search listed
- npc settings: /sm npc with the window switched off says so and opens nothing

### test_no_foreverdb.lua (4)

- no foreverdb: absent, an item tooltip carries no Search Master block and nothing raises
- no foreverdb: absent, the window says ForeverDB is missing, and a name search says why it has no match
- no foreverdb: loading late, the first hover shows no block and loads nothing in its post call; after the load, the block
- no foreverdb: a reshaped or failing ForeverDB says it did not load, and the tooltip stays quiet

### test_test_mode.lua (25)

- test mode: without ForeverDB the window shows the canned set and the strip
- test mode: the sample tooltip is the first canned item's, beside the window, with the canned block
- test mode: off leaves up a tooltip another frame took from the sample
- test mode: off clears the window and hands ForeverDB's own state back; the cache holds nothing canned
- test mode: the canned reader answers the ForeverDB reader's shapes
- test mode: every canned creature is plainly invented, its name marked Sample (ItemSearch#2)
- test mode: three surfaces, one handler; combat and a stand-down end it
- test mode: the tooltip block carries its test-data marker only while test mode is on
- test mode: a stand-down with the window switched off leaves no canned fact in the cache (review F-001)
- test mode: with the window switched off every surface refuses, once, and stays off (review F-008)
- test mode: the verdict panel shows for the first canned item with none held
- test mode: the canned set draws Keep, Hold, Auction, Vendor and Toss, whatever the character
- test mode: a canned item is skinned from canned creatures: the Skinned from tab and the tooltip's section
- test mode: the Quests tab and the block label every relation: starts, drop for, used in, reward (IS-9)
- test mode: Mild Spices has a vendor only the other side can use
- test mode: the canned drops and nodes hold every kind the tabs filter on
- test mode: the canned matches overflow the list and span four qualities
- test mode: with no Widgets library the title carries the mode word
- test mode: Reset all settings previews it through the re-armed picker; the picker's close leaves it off
- test mode: Reset all settings ends test mode (the composed row's default, a value-taking set)
- test mode: never draws the player's real name or realm
- test mode: a canned quest item tied to no quest reads Quest item (quest unknown) in the block and the Quests tab (IS-9)
- test mode: a completed Reward from line hides under Hide completed quests and shows with it off; the Quests tab reads Completed (IS-9)
- test mode: one canned item ties to all six sections: its block draws six headings, each with its icon (IS-7)
- test mode: Tough Jerky drops for and is the reward of one quest: one line, Drop for quest (IS-9)

### test_npc_test_mode.lua (13)

- npc test mode: the canned reader answers the creature lookups in the library's shapes, invented ids only
- npc test mode: the window lists the canned creatures and quests and draws a canned creature's tabs
- npc test mode: Sample Gnoll Scout drops two world drops besides its own, so the World drops filter has work (ItemSearch#13)
- npc test mode: a canned creature shown puts up its sample tooltip with the creature block
- npc test mode: the vendor, the trainer, the rare and the beast each draw their section
- npc test mode: a creature with nothing to say gets no block, and no tab in the window
- npc test mode: an item subject, test mode's end and a stand-down take the creature sample down
- npc test mode: the creature block's switch still decides the sample
- npc test mode: every canned drop's Value and its Verdict badge's Auction or Vendor agree (FU-IS-WORTH, W1)
- npc test mode: [TS-1] In your log draws a kill, a loot and a finished objective under the canned quests, each in its tone
- npc test mode: [TS-2] a ready canned quest draws its green mark and its turn in line, first in In your log
- npc test mode: [TS-3] the canned donations are common turn-ins: hidden from the tooltip, behind the window's filter, and Never hide brings one back
- npc test mode: [TS-4] Sample Shore Brigand's Still need lists the pet and the toy, and the world-drop recipe only with Include world-drop recipes

### test_launcher.lua (4)

- launcher: the object is the brand, the 128 px logo, registered once OnEnable runs
- launcher: left-click opens the settings panel through the same opener as /sm config
- launcher: the menu is Enabled, Locked, Test mode, Show window in that order (launcher-§2)
- launcher: each entry runs the verb's own handler and reads its state

### test_keybinds.lua (4)

- keybinds: Bindings.xml is three CLICK lines in this addon's category, no header, no default
- keybinds: the bound button is plain and runs the window's one toggle handler
- keybinds: a press while stood down refuses on the toggle verb's line
- keybinds: the General page ends with the Keybindings tab over NS.BINDINGS (options-ui-§20)

### test_skinsetup.lua (5)

- skin: this addon is a registered owner wearing its stored choice
- skin: writing the skin row applies it through the owner
- skin: the picker's preview is the test mode (skinning-§10)
- skin: /sm skin opens the library's picker
- skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)

### test_perf.lua (7)

- perf: the perf window's title is the short brand
- perf: windowRender is noted while a capture is on, and nothing is noted while off
- perf: tooltipBlock, gear.rebuild and evaluate are each reached by a real bracket
- perf: the verdict's buckets name the bracket they ran in, tooltipBlock on a hover and false on a gear event
- perf: a bracket puts back the parent it found, inside another and on an error
- perf: tooltipBlock names the bracket the hover ran in, false at top level and windowRender inside the window
- perf: the creature block's hover and its sample each reach tooltipBlock

### test_surface_parity.lua (13)

- parity: the Core stub publishes every NS member core/CoreSetup.lua publishes live
- parity: the DebugLog stub carries the whole live surface
- parity: the Options stub carries every helper the degraded build can reach
- parity: the Slash stub carries every dispatcher member the addon calls
- parity: the Launcher stub carries the whole live surface
- parity: the Lifecycle stub carries the whole live surface
- parity: the Bus stub carries the library's whole surface
- parity: the Schema stub carries the library's lib-level surface, and its instance a live one's
- parity: the Perf and Widgets stubs carry every member the addon reaches
- parity: the ForeverDB stub carries the library's whole surface (review F-002)
- parity: the Recipes stub carries the library's whole surface (ItemSearch#8)
- parity: the Verdict stubs carry every member the addon reaches, live and degraded (review F-002)
- parity: the degraded load completes: options, slash, launcher and the window answer

### test_vendor_sync.lua (3)

- libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles
- tests/_kit is the test kit that shipped with that release
- the automated-test runner is recorded executable (100755)

### test_disabled.lua (11)

- disabled 1: the enabled addon registers something to stand down from
- disabled 2-3: writing `enabled` through the seam leaves NOTHING registered
- disabled 4: no timer is left armed, the addon's own one-shots included (IS-26)
- disabled 4b: a raising stand-down step still leaves nothing registered or armed (IS-40)
- disabled 5: every frame that was on screen is hidden, and Show refuses
- disabled 6: firing every baseline event writes nothing, says nothing, shows nothing
- disabled 7: every live verb answers, and each feature verb refuses on one line
- disabled 7b: under the perf hold alone every feature verb refuses on the capture line and writes nothing
- disabled 8: the launcher's clicks and the key bindings while disabled
- disabled 9: re-enabling restores the registration set from current state
- disabled 10: releasing ONE hold does not resurrect an addon the other holds down

### test_diagnostics.lua (8)

- diagnostics: the console's title is the short brand, the report's markers the full one
- diagnostics: the report carries this addon's sections and raises in none
- diagnostics: stood down, the state section says so and reads nothing else
- diagnostics: the search section reads ForeverDB's state without moving it (review F-007)
- diagnostics: the recipes line names the library's build and count (ItemSearch#8)
- diagnostics: the search section's lines, word for word, with every store present and with none (RG, CCN split)
- diagnostics: the report names the large load's time and memory and the moment that asked (performance-§14)
- diagnostics: the creatures section names the index builds and their costs, and builds nothing (NPC Search)

### test_diagnostics_contract.lua (9)

- diagnostics contract: both forms run the report
- diagnostics contract: the debug word is matched in any case
- diagnostics contract: both markers carry the brand and the end counts the report
- diagnostics contract: the report appends after what the console already holds
- diagnostics contract: the report lands with logging off and turns it on for the session
- diagnostics contract: an addon that opts out lands the report and leaves logging off (skipped: this addon keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on; the case above holds it)
- diagnostics contract: with logging already on, the report writes no second enable line
- diagnostics contract: both forms run while the addon is disabled
- diagnostics contract: no other name runs the report

### test_eol.lua (2)

- eol: every tracked file carries the terminator .gitattributes declares for it
- eol: .gitattributes is line-endings-§5's canonical body for this repo kind

### test_prose.lua (16)

- prose: no authored file carries a British spelling from localization-§5's published list
- prose: the gate carries localization-§5's two lists whole, and nothing of its own
- prose self-test: the carve-out suppresses the named generated folder, and only it
- prose self-test: a path the carve-out does not name is not covered by one that looks like it
- prose self-test: a carve-out that is not a set of path strings is a failure, not a silence
- prose self-test: a TOC's file lines are read as paths, and its directives and comments are not
- prose self-test: a .pkgmeta's ignore block is read, and the keys around it are not
- prose self-test: an ignore entry covers a path exactly, by folder, and by wildcard
- prose self-test: the carve-out admits a generated dump and refuses a file the TOC loads
- prose self-test: a waiver-file exclusion meets the same two refusals as the carve-out
- prose self-test: each list is refused on the matching rule its own scan uses
- prose self-test: the scan and the refusals read the added exclusions through one reader
- prose self-test: a narrowing is refused by what it suppresses, not by how it is written
- prose self-test: the disclosure names what each entry suppressed, and says when it is bounded
- prose self-test: the seed-research, test-sim and settings-rework bundles are skipped, docs/testing.md is not
- prose self-test: a malformed waived is a failure, not a silence

### test_layout_cap.lua (13)

- layoutcap: every authored file over the 1500-line cap is named in the census
- layoutcap: no census row outlives the breach it records
- layoutcap: every over-cap census row carries one of layout-§1's three terminal states
- layoutcap: the census and the exempt set agree about which paths were exempted
- layoutcap: an empty census is written as a result rather than left standing empty
- layoutcap self-test: the parser reads the census nested under the register, and stops there
- layoutcap self-test: a census outside its register, or at the wrong level, is not read
- layoutcap self-test: an over-cap file missing from the census is reported, and an exempt one is not
- layoutcap self-test: a census row that outlives its breach is reported
- layoutcap self-test: an over-cap row that names no terminal state is reported
- layoutcap self-test: the census and the exempt set are held to naming the same paths
- layoutcap self-test: a census that states nothing is told apart from one that states none
- layoutcap self-test: the exempt set takes folders as well as paths

### test_lizard_sighted.lua (8)

- lizard sighted: every hazard lizard loses a function over is neutralized
- lizard sighted: fields, strings, comments and look-alike names come through unchanged
- lizard sighted: a method definition is rewritten to its dot form with self
- lizard sighted: no line is added or removed, CRLF included
- lizard sighted: countFunctions counts the keyword, not strings, comments or longer names
- lizard sighted: listedCounts reads the per-file table, once per file
- lizard sighted: parity names every file whose counts differ, and only those
- lizard sighted: lizard lists every function of a hazard fixture once it is sanitized

### test_skin_values.lua (3)

- skin values: every host row carries its file, substring, why and a cause id or kit row category
- skin values: no typed value outside the kit's categories and the host's rows
- skin values: the check is falsifiable, a planted value of each shape is reported

### test_skin_switch.lua (10)

- skin switch: the check is falsifiable, a surface that redraws a literal is reported
- skin switch: the check is falsifiable, a bar whose texture never moves is reported
- skin switch: the Search Master window changes
- skin switch: the Search Master window changes with the Scope ignored
- skin switch: the Search Master window in test mode changes
- skin switch: the Search Master window in test mode changes with the Scope ignored
- skin switch: the Wowhead link window changes
- skin switch: the Wowhead link window changes with the Scope ignored
- skin switch: the debug console changes
- skin switch: the debug console changes with the Scope ignored

### test_client_globals.lua (3)

- client globals: no call of a global a client lacks
- client globals: every allowlist row has a reason and a finding to excuse
- client globals: the check is falsifiable, a planted bare call is flagged for both clients

### test_toc_paths.lua (2)

- toc paths: every core/modules/settings path a TOC comment names exists
- toc paths: the check is falsifiable, a planted stale path fails and a live one passes

### test_foreverdb_loads.lua (3)

- foreverdb loads: no addon code loads ForeverDB, ForeverDB_Full or ForeverDB_Locales itself
- foreverdb loads: every allowlist row has a path, a reason and a load to excuse
- foreverdb loads: the check is falsifiable, a planted load is flagged and a comment is not

## Totals

| Suite | Cases |
|-------|------:|
| test_loadorder.lua | 8 |
| test_schema.lua | 7 |
| test_locale.lua | 5 |
| test_database.lua | 10 |
| test_bus.lua | 3 |
| test_slash.lua | 6 |
| test_window.lua | 10 |
| test_item_search.lua | 46 |
| test_recipes_seam.lua | 6 |
| test_recipe_idle.lua | 7 |
| test_announce.lua | 11 |
| test_item_search_rank.lua | 14 |
| test_npc_search_model.lua | 38 |
| test_item_search_sources.lua | 21 |
| test_item_search_source_quest.lua | 7 |
| test_item_search_prices.lua | 21 |
| test_item_search_auction.lua | 16 |
| test_item_search_tip.lua | 43 |
| test_item_search_tip_fonts.lua | 11 |
| test_item_search_tip_block.lua | 10 |
| test_npc_search_tip.lua | 52 |
| test_item_search_verdict.lua | 38 |
| test_item_search_badge.lua | 5 |
| test_item_search_key.lua | 18 |
| test_wowhead.lua | 30 |
| test_tip_marks.lua | 3 |
| test_row_tooltip.lua | 18 |
| test_tooltip_placement.lua | 4 |
| test_item_search_window.lua | 58 |
| test_item_search_browse.lua | 19 |
| test_npc_search_pane.lua | 14 |
| test_debug_timing.lua | 12 |
| test_npc_search_step.lua | 11 |
| test_npc_search_badges.lua | 14 |
| test_npc_search_view.lua | 14 |
| test_npc_search_uncached.lua | 6 |
| test_npc_search_flood.lua | 5 |
| test_npc_search_world.lua | 19 |
| test_npc_search_common.lua | 15 |
| test_npc_search_need.lua | 17 |
| test_npc_search_inlog.lua | 12 |
| test_npc_search_lazy.lua | 7 |
| test_item_search_tabs.lua | 25 |
| test_item_search_header_marks.lua | 6 |
| test_item_search_fold.lua | 10 |
| test_item_search_grip_lock.lua | 8 |
| test_item_search_fade.lua | 7 |
| test_item_search_head_icons.lua | 6 |
| test_item_search_panel.lua | 17 |
| test_item_search_round7.lua | 5 |
| test_item_search_settings.lua | 28 |
| test_npc_search_settings.lua | 14 |
| test_no_foreverdb.lua | 4 |
| test_test_mode.lua | 25 |
| test_npc_test_mode.lua | 13 |
| test_launcher.lua | 4 |
| test_keybinds.lua | 4 |
| test_skinsetup.lua | 5 |
| test_perf.lua | 7 |
| test_surface_parity.lua | 13 |
| test_vendor_sync.lua | 3 |
| test_disabled.lua | 11 |
| test_diagnostics.lua | 8 |
| test_diagnostics_contract.lua | 8 |
| test_eol.lua | 2 |
| test_prose.lua | 16 |
| test_layout_cap.lua | 13 |
| test_lizard_sighted.lua | 8 |
| test_skin_values.lua | 3 |
| test_skin_switch.lua | 10 |
| test_client_globals.lua | 3 |
| test_toc_paths.lua | 2 |
| test_foreverdb_loads.lua | 3 |
| Skipped | 1 |
| **Total** | **982** |
