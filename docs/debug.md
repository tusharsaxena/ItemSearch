# Debug — Ka0s Search Master

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`). `/sm debug` toggles the window;
`/sm debug on` and `/sm debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window, so a
bug can be reproduced with the console closed and read afterwards. Lines are tag-first:
`[Set]` (the write seam), `[Test]` (test mode), `[SEARCH]` (ForeverDB's load and ForeverDB_Full's, the window's typed search step by step: typed, searched, the matches painted or kept,
the item facts' counts, the default key, the profession window's learner), `[TIP]` (the creature tooltip's icon room,
once per new font: `tip icon room: asked <W>, drawn <w>, now asking <W'> (font <face> <size>)`, FU-IS-GAP2: the
spacer escape asked W units drawn w units wide on the tooltip's probe, so W' is asked; see
`modules/ItemSearchTipIcons.lua`), `[Init]` (a dispatcher
handler that raised), `[Migrate]`, `[Bus]`, the verdict engine's own lines (through `host.debug`),
plus the library's own `[Cmd]`, `[Cfg]`, `[Launcher]` and `[Lifecycle]` lines.

## Timing lines

`core/DebugTiming.lua` (NS-DBG-1) writes `[TIMING]` lines while debug logging is on (`/sm debug on`),
and nothing at all while it is off:

- **A creature hover:** `creature hover <id>: <ms> ms (facts(cold|cached) …, lines …, paint …,
  badge Nx …, collect(Judge) Nx …) heap <+MB> drops=<n>`. The two counters are the per-drop verdict
  badges and the "do you still need it" checks inside the hover. A cold hover (the creature's facts
  built in it) adds `cold facts: item info N reads (M not loaded), K skipped` (FU-IS-FLOOD): N client
  item info reads the facts made (each a `GetItemInfo`), M of them on an item the client had not loaded
  (on WoW Forever each such read makes the client load the item and fire `GET_ITEM_INFO_RECEIVED`, which
  every addon listening handles: M should be 0), and K drops whose info was left unread because the
  client had not loaded them, or cannot say without loading (no `C_Item.IsItemDataCachedByID`), their
  worth priced from ForeverDB's `iprice` instead. The session's first block also adds `first block: item
  info N reads M asks, …`: the block's own lines' reads (its badges and Still need), not the facts'.
- **An item hover (FU-IS-STUT2):** `item hover <id>: <ms> ms (facts …, verdict …, lines …, paint …)
  heap <+MB> recipes ready before the hover yes|no, gear snapshot taken here yes|no, lines=<n>, first
  block on this tooltip yes|no`. `recipes ready … no` means the hover built (or finished) the recipe
  index in its frame, the library's sync fallback; `gear snapshot taken here yes` that the verdict's lazy
  gear read ran in it (the first gear item judged, LibKa0s#108); `first block on this tooltip yes` that
  the tooltip had never carried an item or creature block, so the client made its first lines' fonts.
- **The first blocks' next frames (FU-IS-STUT2):** after the session's first item block and first
  creature block, `first item block: the next frames <ms>, <ms> ms (Search Master work meanwhile: <what>,
  …; heap <+/-MB>)` and the same with `first creature block`, whatever the frames' length (the long-frame
  line below needs 100 ms). Two frames, since the watch may run in the hover's own frame first; the work
  is every timing line or note Search Master wrote meanwhile (`none` when it did nothing). A long frame
  with `none`, or with only small work, is the client's (its first layout of the block, a font size it
  rasterizes for the first time) or another addon's tooltip hook.
- **The collector step after a cold creature hover (FU-IS-STUT2):** `gc step after a cold creature
  hover: <ms> ms, heap <+/-MB>`, on the frame after the hover; a long frame after it names `gc step
  (<ms> ms)` as the last Search Master work.
- **The idle recipe build (FU-IS-STUT1):** `ItemSearch-recipes: <n> steps, <ms> ms of steps in all,
  largest step <ms> ms` when LibKa0s-Recipes-1.0's index finishes at the idle moment (the stepper's own
  line), and `ItemSearch-recipes step <n>: <ms> ms (over the 5 ms budget)` for a step past twice it.
  None prints when something else built the index first (a hover, or `/sm diagnostics`' recipe count).
- **The Wowhead key:** `wowhead key: <ms> ms (decide …) act=<item|npc|quest>=<id>`, or `act=none`
  over nothing. `decide` is the read of what is under the pointer (modules/Wowhead.lua, WH.Hovered).
- **The Search Master key:** `key press: <ms> ms (decide …) act=<item|creature|close|open>`. The
  window's own line follows: `window show <kind> <id>` or `window open`, with its `ForeverDB_Full`,
  `ForeverDB` and `paint` parts. The `paint` part carries its own parts in brackets (NS-DBG-2), in
  the order they ran: `panel` (the title, the verdict panel and the back and forward buttons),
  `matches` (the left pane's lists), then for a creature or a quest `facts` (the creature's facts,
  `NP.CreatureFacts`, with the show's first badges in it, which the `badge Nx` counter also gives
  alone), `subject` (its name and line), `rows` (the related groups' read, kept per creature for the session, and the shown tab's rows built: IS13-8 builds the other tabs' on their selection), `header` (Worth per kill,
  Nearest spawn), `tabs`, `sort` (the tab's view sorted and filtered), `section` (its header) and
  `table` (`ISG.PaintTable`, the rows in view), or for an item `rows` (its facts and rows) and `table` (its header and table); then
  `footer`, and `rest` for what none of them covers. A creature's reopen without badge work places
  its time this way.
- **The loads:** `ForeverDB load: <ms> ms, heap <+MB>`; `ForeverDB_Full load: <ms> ms, heap <+MB>`;
  then `after Full: caches emptied + repaint <ms> ms`.
- **The window's creature badges (NS-FIX-8, NS-FIX-9):** the `window show npc <id>` line's `badge Nx`
  counts only the badges its own frame worked out (at most 20, and none past 8 ms of them). After the
  show only the rows on screen get theirs (the rows painted just off screen wait until they scroll on),
  and each pass over them ends with `badges in view: creature
  <id>: <n> badges in <f> frames, <ms> ms (facts …, read …, judge …, rest …), largest frame <ms> ms`.
  The parts say where a badge's time goes: `facts` is Search Master's facts for the item (its
  vendors from ForeverDB's `ItemVendors` since NS-FIX-14, its quests and crafting), `read` the verdict engine's client read (`ReadFacts`: the item info, the
  tooltip scan and Pawn's score), `judge` the engine's judge (`JudgeFacts`), and `rest` the item info
  and the verdict itself. While the Drops tab is sorted by Badge the rest are filled at about half the
  real time (NS-FIX-13), and the fill ends with `badge fill: creature <id>: <n> badges in <f> frames
  over <s> s, <ms> ms in all, <ms> ms a frame (facts …, read …, judge …, rest …), largest frame <ms>
  ms`: the seconds from its first frame to its end, then Search Master's own time. NS-FIX-8's `badge steps:`
  line is gone with its stepper. Both lines end with `<n> not loaded by the client` (NS-FIX-10): the
  drops on screen the client had no item data for, which read `...` and are asked for once a window
  show instead of being judged into a Hold. When those items come in, `badge items in: creature <id>:
  <n> pending on screen handed back to the badge pass` (one line a frame of arrivals) and a new
  `badges in view:` line follow. A `not loaded` count that never comes back as `badge items in`
  while the rows stay on screen means the client never answered the request. A creature tooltip's `collect(Judge) Nx` is at most 12 (Still need's
  bound) and 0 for a drop already judged since the verdict's last change.
- **The stepped index build:** any step clearly over the 5 ms budget, past twice it (LibKa0s-Stepper-1.0's
  OVER_FACTOR, FU-IS-STEPLOG): `index step <n>: <ms> ms (over the 5 ms budget)`; a step a hair over 5 ms
  is the budget met and writes nothing. On finishing
  `index build: <steps> steps, <ms> ms of steps in all, largest step <ms> ms` (`<steps>` counts every
  step this session). Once a build has finished, nothing steps again unless ForeverDB_Full comes in
  (NS-FIX-9), and the first step of any later run is always logged, however cheap: `index step <n>
  after the build: <ms> ms (a rebuild)` once when Full's rebuild starts, or `(nothing to build)` for a
  stray step that should not have run (NS-FIX-9 review; before it, a cheap step reached only a later
  long frame's "last Search Master work"). Before that fix every window show, and every recipe learned or vendor price recorded,
  took one empty step to learn there was nothing to build. That empty step is the "index step 335
  (0.0 ms)" the owner's 2026-12-19 log named some 45 s after a build of 331 steps: it was not a
  rebuild, and it cost nothing itself.
- **Long frames:** every frame over 100 ms reads `long frame: <ms> ms (last Search Master work: <what>,
  <ms> ms before the frame ended, heap <+/-MB>)`. The heap figure is the Lua heap's move from the frame
  before to this one, and a drop of 1 MB or more adds `: the collector ran`, so a garbage collection
  pause reads apart from the client's own layout or render (NS-FIX-9). A long frame whose Search Master
  work is small belongs to another addon, to the client, or to the collector.

## The diagnostics report

Two forms and no third: `/sm diagnostics` and `/sm debug diagnostics`, plus the console title bar's
Diagnostics link. All three run `NS.DebugLog:RunDiagnostics()`.

- It runs while the addon is disabled.
- It turns debug logging on for the session first when it is off (the addon keeps the default; it
  never calls `SetEnabled` around the run).
- It **appends** to the console, after whatever trace is already there, and never clears it, so one
  Copy carries the trace and the report.
- It stays under the library's line cap and per-list caps; a capped report ends with a `truncated` line.

The library writes both markers (with the brand `Ka0s Search Master`), the identity header (client
build, locale, debug flag, combat reads, the LibKa0s minors, the `[Init]` summary) and a guard per
section. This addon writes the sections, in `modules/Diagnostics.lua`:

| Section | Lines |
|---|---|
| `identity` | stored and code schema version, the profile, `enabled` and stood-down, the latch's holds |
| `settings` | every setting that differs from its default, plus `enabled`, `skin.source`, `skin.skin` always |
| `state` | whether the window is shown, test mode is on, the window is locked and it is folded to its title bar (`window.minimized`); or "stood down: runtime state released" |
| `search` | ForeverDB's state for Search Master (never a load), its fail reason, a first-use ask waiting for the next frame and the combat wait; ForeverDB_Full's state, the policy and what its load cost; the recipe table's build; the price store's entries against its cap (`PRICE_CAP`) and the learned-recipe count, each read as stored (no store created or pruned); the Search Master key and the Wowhead key (as the hint writes them) and whether each one-time default was tried here |
| `creatures` | NPC Search (ItemSearch#10): whether an index build ended this session (`prepared`), how many creatures, related groups and quest views NPC Search keeps; the stepper (NS-FIX-3: `creature stepper: armed waitingForCombat steps runs pending`, `pending` the library's word that some index is not built for the tables read now); then one line per reverse index the library builds (`creature index <name>: built ms kb rows origin steps`, from LibKa0s-ForeverDB-1.0's `IndexStatus`, which builds nothing; a stepped build's `ms` and `kb` are the sums of its steps), or one line saying the payload has no `IndexStatus` |
| `integrations` | the launcher; the verdict engine (LibKa0s-Verdict-1.0 or absent), the scorer configured and in use; Auctionator by presence and TomTom by its folder name (LibKa0s-WaypointArrow-1.0's `TomTomLoaded`) |
| `skin` | the skin engine's minor, the stored and the applied choice |
| `rejected` | the events `SafeRegisterEvent` refused this session |

The report reads state only. It registers no event, takes no hold, starts no timer, calls no
protected function and is safe in combat. It does not read other addons' data or the chat log.
