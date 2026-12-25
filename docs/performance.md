# Performance — Ka0s Search Master

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `SearchMasterPerfDB`.

## Buckets

| Bucket | Bracketed in | `within` | Measures |
|---|---|---|---|
| `windowRender` | `modules/ItemSearchWindow.lua` `ISW.Refresh` | — | one repaint of the window |
| `tooltipBlock` | `modules/ItemSearchTip.lua` `IST.OnTooltip`, around the block's `Guard` | — | the block added to one item tooltip |
| `gear.rebuild` | LibKa0s-Verdict-1.0's gear rebuild (`host.perf`, `core/VerdictSetup.lua`) | `tooltipBlock` | your gear snapshot, rebuilt |
| `evaluate` | LibKa0s-Verdict-1.0's judge of one item for you | `tooltipBlock` | one verdict |

The verdict engine's two buckets run in more than one place: inside the hover's bracket (a cold
verdict memo, the lazy first gear read), inside the window's (the verdict panel judges inside
`windowRender`) and at top level (a gear event). The descriptor declares the hover (performance-§3),
and every note passes the parent it observed: `NS.PerfParent.key`, which a Shape A bracket sets only
when it took a stamp and clears on the same exit, or `false` at top level. So a report reads a
sometimes-nested bucket as mixed ("observed inside tooltipBlock and at top level") rather than
claiming a containment seen only part of the time; do not add a nested bucket's time to its
parent's. The verdict host's `on` is a plain boolean, kept in step with `NS.Perf.on` by the
descriptor's `onChange` hook (`tests/test_perf.lua` holds the observed parents).

`tooltipBlock` states its own parent too (PF-IS-01, LibKa0s-TooltipBlock-1.0 minor 3): the block's
perf facade passes the bracket that was open when the hover began, `false` for a hover at top level
or `windowRender` for a scan tooltip filled inside the window's verdict panel. The library's static
`perfParent` would claim one of those for both, so the facade ignores Guard's third argument.

Each is reached by a real bracket of the gated shape (performance-§2), and `tests/test_perf.lua`
holds every declared bucket to being reached and to noting nothing while capture is off:

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("windowRender", debugprofilestop() - t0) end
```

The offline scenarios are `tests/perf.lua` (outside the gate, performance-§9), recorded in each
automated-test bundle; `windowRenderOff` is the zero-overhead evidence. `itemSearchTipCold`,
`itemSearchTipWarm` and `tooltipFillOnly` are one item hover over the kit's ForeverDB fake on the
suites' tooltip double (`tests/mock_tooltip_data.lua`), so the measured hover reaches the paint path
a real tooltip does (the line sizes, the rule, the badge and the columns; review F-005). Each
iteration is one client fill: the clear, the item's line, then every Item post call. COLD reads the
database again (the item's static facts emptied first), WARM is the hover the caches serve, and
FILL ONLY is the same fill with the block switched off (`tooltip.enabled = false`), the double's own
cost. **Compare within one run:** the block's share of a warm hover is WARM minus FILL ONLY from the
same run, never a figure from another run, another machine or the older scenario shape.

On the double (2026-11-28, after the role font objects of review C-2) a run measured COLD 22297,
WARM 7257 and FILL ONLY 545 bytes an iteration, so the block's warm share is about 6.7 KB. The
lines cache (`modules/ItemSearchTipCache.lua`, ItemSearch#4) served every warm hover: `IST.Lines`
was built 0 times in 1000. The earlier figures (COLD 16409, WARM 1368 after the lines cache, 5385
before it, and 17113 / 6089 at the move from Ka0s Drop Watcher) were taken on a bare
`{ lines = 0 }` stub that never reached the paint path, and are not comparable with these. How often
the client refills a held item's tooltip has no recorded numbers yet: smoke IS-20 passed
(ItemSearch#5, 2026-11-28), but its `tooltipBlock` capture is not recorded in the repo.

Re-measured at TB-IS (2026-12-01), when the block's kept content moved onto LibKa0s-TooltipBlock-1.0
(the hook, mark, separator, line fonts, hung badge and columns, guard), the tree before and after
the port in the same run: bytes an iteration did not move (COLD 22297 to 22300, WARM 7257 to 7260,
FILL ONLY 545 and ASK 449 unchanged); the time of a warm hover rose from about 0.12 to about 0.21 ms
on the double (COLD 0.23 to 0.33 ms), FILL ONLY and ASK level. A probe put the added time in the
library's `LineFont`, which on each refill's first touch of a line reads the string's and its
object's font more times than the host's own helper did; it is the library's to trim, and an
in-game `tooltipBlock` capture still decides whether it matters.

Re-measured at IS-43 (2026-12-08), after the re-vendor of LibKa0s v1.129.0, whose TooltipBlock minor 2
reads each font once per `LineFont` call (LIB-IS-43). The tree before the re-vendor (v1.124.1) and after it
were run in turn, three times each, in one session (`KA0S_KIT_CLIENT=forever lua tests/perf.lua`): WARM minus
FILL ONLY fell from 0.230 / 0.212 / 0.285 ms (mean about 0.24) to 0.193 / 0.193 / 0.220 ms (mean about 0.20),
and bytes an iteration did not move (WARM 7259.5, FILL ONLY 544.7). The review's run of the old tree read
0.2571 / 0.0052 ms. The offline gain is about a sixth of the warm hover; whether the remainder matters
in the client is still the in-game `tooltipBlock` capture's to say (`/dev-copilot:wow-perf-analysis`), which
is not recorded yet.

Bisected at IS-SD-6 (2026-12-10). The side finding read COLD 17113.3 to 22971.7 and WARM 6088.6 to
7259.3 bytes an iteration since da73c74 (the 20261128-015157 bundle against 20261209-191216). Each
commit from 213b8f6 to 85ca8d6 was extracted with `git archive` and run through `tests/perf.lua`:

| Step | COLD | WARM | ASK | Cause |
|---|---|---|---|---|
| da73c74 to f8e52ab | 17113 to 22297 | 6089 to 7257 | 449 | the scenario's shape: 213b8f6 moved the hover off the bare `{ lines = 0 }` stub onto the tooltip double (review F-005) and f8e52ab's review fixes (the role font objects of C-2) settled it at the figures recorded above, so 17113 / 6089 are not comparable |
| 62d3e2f, the TooltipBlock-1.0 port | 22297 to 22300 | 7257 to 7260 | 449 | none worth naming: +3 bytes |
| af70fee, the hovered-link badge | 22300 | 7260 | 449 | none: level with the commit before it |
| 71210c6, the re-vendor of LibKa0s v1.129.0 | 22300 to 22972 | 7260 | 449 to 769 | LibKa0s-ForeverDB-1.0 minor 4 to 6: putting back that one file's minor 4 alone brings both figures back |
| 36cb853, the recipes seam | 22972 | 7259 | 769 | none: level with the commit before it |

So the warm hover did not move, and none of the three suspected commits did either. The +672 cold
bytes are ForeverDB minor 5's `ItemSources`, which now builds `vendorInfo` (a table per vendor) and
a per-call table for `origin`. That shape belongs to the library, and Search Master reads none of it yet
(side finding IS-SD-1), so it stays. Trimming it is the library's job, and it is recorded here
instead of filed. The +320 ask bytes were avoidable and were cut. Before the load, `IS.State` read
the adapter's `Status()` on every hover just for `present`, and minor 6 added a key (`sources`) to
the table `Status()` builds each time. The state now reads `present` once a session, because the
client's addon list cannot change until a reload (`tests/test_item_search.lua` holds the read to at
most one in five). ASK went from 768.6 to 0.6 bytes an iteration. COLD 22971.7 and WARM 7259.3 did
not move.

Before IS-SD-6 the hover scenarios had no byte ceiling. Each now has one in `tests/perf.lua`, set
to the figure at the fix plus 24 bytes. That margin is smaller than the smallest table, so any added
allocation trips it, and a breach fails the perf suite. The ceilings are COLD 22996, WARM 7284 and
ASK 24. A raise needs its reason recorded here.

IS-9 (ItemSearch#9, 2026-12-13) raised COLD to 25612 and WARM to 8548 (each the figure at the
change plus 24; recorded by the branch review, IS-REV). The perf item, the fake's blade, is the
errand's reward. Before IS-9 its Reward from line sat in the Also section, which was off by default,
so a default hover never ranked it. Quests now holds every quest an item ties to, so that line is
drawn by default: each hover copies it live (its quest state, which Hide completed quests reads)
and ranks it. Measured at the change: COLD 22971.7 to 25587.9, WARM 7259.3 to 8523.3. Taking the
live copy away alone brings WARM to 8059.3, and ranking the objectives alone, as before, brings it
back to 7259.3, so the whole rise is the one extra line and none of it is waste. IS-7 (the section
heading icons) adds nothing: its escapes are memoized per pick.

NPC Search (ItemSearch#10, NS-IS-06, 2026-12-18) raised COLD to 26068 (26044.2 plus 24). Bisected
with `git archive` and `tests/perf.lua`: the re-vendor of LibKa0s v1.136.0 (NS-IS-00, 13cfcc8) moved
COLD from 25587.9 to 25852.1, the ForeverDB shell's minor 7 (the library's, as at IS-SD-6), and the
creature model's cache (NS-IS-01, 396282d) to 26044.1: the scenario empties the item cache on every
iteration (`IS.Invalidate`), which now empties NPC Search's three caches too (three fresh tables,
192 bytes). WARM did not move (8523.5). Both are the scenario's shape or the library's, so the ceiling
follows.

The same run added the creature scenarios. `npcIndexBuild` forgets the library's six creature
indexes (its test seam) and builds them again through `PrepareIndexes`: what a session pays once,
out of combat, never in a hover. On the kit fake it is about 0.09 ms and 12.8 KB; the fake's tables
are tiny, so the in-game `/sm diagnostics` lines (`creature index <name>: built ms kb rows origin`)
are where its real size shows. `npcTipCold` (the creature cache emptied, the indexes still built),
`npcTipWarm` (the lines cache's hit) and `npcTipFillOnly` (the creature block off) are a unit hover on
the fake's rare elite, as the item scenarios are an item hover. Measured at the change: COLD 12325.2,
WARM 6848.7, FILL ONLY 544.6 bytes an iteration; the ceilings are COLD 12350 and WARM 6873.

### The stepped creature index build (NS-FIX-3, 2026-12-18)

The owner's smoke of 2026-12-18 found two hitches: the Search Master key (Ctrl-Alt-S) over a creature
froze the game for 5-7 s while the window opened, and the first tooltip after a `/reload` stuttered for
about a second. Measured offline over the real ForeverDB v2026.12.14.248 and ForeverDB_Full (Lua 5.1,
`os.clock`, a scratch harness outside the repo that drives Search Master's own code over the installed
data, one pass of the mock's timer queue per frame):

| Cost | Before | After |
|---|---|---|
| ForeverDB's load (the client's `LoadAddOn`: parse and run) | some 500-530 ms, +110-130 MB | the same: the client's, not Search Master's |
| ForeverDB_Full's load | some 780-840 ms, +210 MB | the same |
| The creature indexes over the base | some 200 ms, +23 MB in one frame (`NPC.Prepare`, the frame after a creature hover) | 27-28 steps, one a frame, some 160 ms in all; a step frame's median 5.0 ms |
| The creature indexes over Full (after Full's load) | some 926 ms, +115 MB in ONE frame (the drops index alone 1,670,797 pairs as small tables), or synchronously inside the window's paint (a lookup rebuilt it) | 159-166 steps, one a frame, some 0.9-1.0 s in all; a step frame's median 5.0 ms; +85 MB of heap during the build (garbage included), the packed drops index keeping some 38 MB |
| The window's repaint as Full's build ends (its creature's drops read afresh over Full, the item cache emptied by Full's load) | inside the one frozen frame | one frame of some 100-140 ms (a creature with 77 drops) |

So the Ctrl-Alt-S open over a creature right after a `/reload` costs the base's load in its frame,
Full's load in the next, and from then on frames of about 5 ms until the build ends with one repaint of
about 0.1 s; the 5-7 s freeze was the two loads, the one-frame Full rebuild and the collector working
through some 330 MB at once. The first creature hover costs the base's load the next frame and then
about 28 frames of 5 ms. The two loads stay ([known-limitations.md](known-limitations.md)).

Two offline scenarios hold the build's shape on the kit fake: `npcIndexBuild` (the one-go build,
12400.5 bytes an iteration over the packed drops and skins, ceiling 12425) and `npcIndexStep` (the same
build stepped at `C.ITEM_SEARCH.INDEX_STEP.BUDGET` ms on a real clock until done, 31296.5 bytes with
each index's coroutine, ceiling 31321; the run fails if any single step takes more than twice the
budget). `npcTipCold` was measuring a hover that drew no block since NS-REV (18af11f: the cache clear
forgot the prepare, so the cold hover found no index, 737.5 bytes); the scenario now checks that its
hover draws, and measures 9116.3-9122.9 bytes, so its ceiling moves from 12350 to 9147.

### A quest's source item (NS-FIX-6, 2026-12-18)

Search Master now asks ForeverDB for the quests whose source item an item is (`QuestsSourcingItem`, the
library's NS-FIX-5) beside its objectives' quests, on every cold item hover. Measured with
`tests/perf.lua`, one change at a time: the re-vendor of the moved v1.136.0 tag alone left COLD at
26044.1 and moved `npcTipCold` from 9103.9-9122.9 to 9215.8-9230.3 over six runs (the library's
prequest reader now reads each prequest field by number, a few more small tables per quest row); the
model's new read moved COLD to 26172.2, which is the library's empty answer (two fresh tables, 128
bytes) on the fake's items, none of which is a source item. Search Master's own part allocates nothing
more: the repeat check is a scan over the item's few quest rows, not a set (a set cost 64 bytes a
hover). So COLD's ceiling moves to 26196 and `npcTipCold`'s to 9254 (the largest run plus 24). WARM
did not move (8523.5). The library's index build gains about 1 ms and 171 KB once a session over the
real data (its own release record, LibKa0s bundle 20261218-232151).

### The window's creature badges (NS-FIX-8, 2026-12-19)

The owner's `[TIMING]` log of 2026-12-19 (WoW Forever, ForeverDB already loaded): Ctrl-Alt-S over
creature 7045 (540 drops) read `window show npc 7045: 11701.5 ms (... paint 11689.5, badge 540x
11206.9 ...) heap +401.7 MB`, the same creature again 336.8 ms (`badge 540x 201.2`); 7041 (657 drops)
paint 6671.6 ms; a later hover of 7041 76.2 ms with `collect(Judge) 59x 65.3`; and after every show a
second or more of 130-200 ms frames from the verdict engine's score retry. Three causes: the window
worked out every drop's badge in its frame, each badge read the item's full facts (every source of
every drop described), and each judge went through the engine's item-facts cache (512) and its score
retry.

Measured offline over the installed ForeverDB and ForeverDB_Full (Lua 5.1, `os.clock`; a scratch
harness outside the repo drives Search Master's own code over the data, one pass of the mock's timer
queue a frame, every drop given a client link so the verdict engine judges it; the same harness over
the code before the change for the left column):

| Creature (drops) | Show's frame before | Show's frame after | Badge steps after | Reopen before / after |
|---|---|---|---|---|
| 7045 (540) | 2789 ms, `badge 540x 2383`, heap +444 MB | 277 ms, `badge 20x 21`, heap +106 MB | 520 badges in 76 steps, 648 ms in all, largest step 9.4 ms | 77 ms (`badge 540x`) / 44 ms (no badge, no item facts read) |
| 7041 (657) | 1054 ms, `badge 657x 877` | 188 ms, `badge 20x 9` | 637 in 39 steps, 332 ms, largest 11.6 ms | 98 / 52 ms |
| 9695 (487) | 121 ms (items already read) | 64 ms | 466 in 13 steps, 66 ms, largest 8.1 ms | 64 / 46 ms |

A cold badge fell from some 4 ms to some 1.2 ms offline (`IS.BadgeFacts` reads no source rows; the
library's `ItemSources`, read for the vendors, is most of what is left). The largest frame of a run is
its last (some 30-40 ms offline): the last step and the view-only repaint of the Drops table. The rest
of the first show is the creature's own first read and the table's first paint (offline the Drops
table's 540 row frames are some 160 ms of the 277 ms; pooled after). A creature hover's Still need asks
at most 12 collection judges, kept until the verdict's generation moves (7041: 59 judges on every
rebuild before, 9-12 after and none on a rebuild with nothing moved), and no window paint arms the
engine's score retry any more. In game expect each figure some four to five times the offline one (the
owner's 11.7 s against 2.8 s offline).

`tests/perf.lua` holds the shape on the kit fake with an invented creature of 620 drops:
`npcWindowShowMany` (one show with every cache emptied; the run fails if its frame works out more than
`C.ITEM_SEARCH.BADGE_STEP.FIRST` badges) and the stepper on a real clock (`npcBadgeSteps:` printed; the
run fails past twice `BADGE_STEP.BUDGET` for any step). `npcTipCold`'s ceiling comes down from 9254 to
4857: the cold creature hover reads its three badges from the memo, kept across the creature cache's
emptying, instead of IS.Get's live facts and `IVD.For` each time.

### Virtual rows and the badges in view (NS-FIX-9, 2026-12-19)

The owner's second `[TIMING]` log (2026-12-19 02:06, WoW Forever, after NS-FIX-7 and NS-FIX-8; creature
7444 in Winterspring, 577 drops). These are the owner's in-game figures, quoted as logged:

- The index build: 331 steps, 1669 ms of steps, the largest 6.3 ms.
- The first creature hover: 20.2 ms (`facts(cold)` 12.9, `lines` 6.7, `badge 3x` 1.1), heap +2.6 MB,
  then a 241 ms long frame.
- The first Ctrl-Alt-S: `window show npc 7444: 474.1 ms (frame 12.0, paint 462.1, badge 20x 39.1) heap
  +36.9 MB`, then long frames of 509 and 174 ms.
- Reopens: 151.9 ms (paint 150.1, heap +11.8 MB), 139.0 ms (paint 137.3) and 212.5 ms (paint 210.5, heap
  -157.4 MB, a collection), each followed by a long frame of 157-168 ms that began 2-3 ms after Search
  Master's work ended.
- The badge stepper: `245 badges in 243 steps, 4672.9 ms in all, largest step 26.6 ms`, some 19 ms a
  badge in game against an offline 1.2-4 ms, so each step judged one badge and passed the 8 ms budget,
  every frame for seconds. The owner saw 300 fps fall to 40 for a few seconds after each open: 3.3 ms a
  frame plus 19 ms of badge is about 40 fps.
- `long frame: 228 ms (last Search Master work: index step 335 (0.0 ms))` some 45 s after the build ended
  at step 331.

Four changes answer it:

1. **The virtual rows.** A table paints only the rows in view and 4 each side (THE VIRTUAL ROWS in
   `modules/ItemSearchGrid.lua`), and a scroll paints only the rows that came in.
2. **Badges for the rows in view only,** under a hard average cap a frame on the real clock: 6 ms for
   the rows in view, and 2 ms for the fill that the Badge sort asks for. The show's own frame stops at
   8 ms of badges.
3. **No stray index step.** Every window show, and every invalidation, asked the stepper, which took one
   empty step: the log's "index step 335". It now arms only when ForeverDB_Full's state differs from
   the one the last build read.
4. **Long frames name the heap's move,** and a drop of 1 MB or more is named the collector's.

Measured offline over the installed ForeverDB and ForeverDB_Full (Lua 5.1, `os.clock`, the scratch
harness outside the repo that drives Search Master's own code over the data, one pass of the mock's timer
queue a frame, every drop given a client link; the scroll frame unmeasured offline, so the table paints
`ISG.FALLBACK_ROWS` and the buffer, 44 rows). Creature 7444 first, then 7045 in the same session, so
7045's badges partly come from the memo:

| Creature (drops) | | Before (NS-FIX-8) | After (NS-FIX-9) |
|---|---|---|---|
| 7444 (577) | the first show's frame | 273.7 ms, heap +113.4 MB (`ISG.PaintTable` 206.4 ms, +93.4 MB) | 66.9 ms, heap +25.7 MB (`ISG.PaintTable` 12.4 ms, +7.1 MB; 44 rows painted) |
| | after the show | 557 badges in 75 frames, 630.9 ms, the largest step 9.1 ms | 32 badges in view in 6 frames, 32.4 ms, the largest frame 7.0 ms; then nothing |
| | the Badge sort | (every badge already stepped) | the fill: 533 badges in 286 frames, 561.3 ms in all, 1.96 ms a frame, the largest frame 3.0 ms |
| | a reopen | 51.2 ms (`ISG.PaintTable` 27.2 ms) | 17.1 ms (`ISG.PaintTable` 1.8 ms) |
| 7045 (540) | the first show's frame | 79.3 ms, heap +12.1 MB | 37.0 ms, heap +9.7 MB |
| | a reopen | 38.6 ms | 17.7 ms |

Where a cold badge's time goes, offline. The new `badges in view` line splits it: for 7444's 32 badges
in view it read `facts 28.8, read 1.5, judge 0.2, rest 1.6` ms. Of the facts, LibKa0s-ForeverDB-1.0's
`ItemSources` is almost all. Over 7444's 577 drops a cold `IS.BadgeFacts` took 308.1 ms, and
`ItemSources` alone took 302.9 ms. It builds and sorts a row for every creature that drops each item
(365,655 rows in all) only for the item's vendors, and two of the 577 drops have a vendor. The rest of
the facts read is small: `QuestsForItem` and `QuestsSourcingItem` 3.3 ms, `StartsQuest` 0.5, `Item` 1.2,
the crafting rows 8.6, the live half 18.2. The library has no vendors-only read for an item, and
`VendorPrice` cannot tell "no vendor" from "vendors with no price". The verdict counts the second kind
too, so the cut waits on a library member (an open question of this round), and nothing the verdict
reads was dropped. Offline, `read` (the verdict engine's `ReadFacts`) is small. The mock has no Pawn and
a cheap tooltip scan, so the in-game 19 ms is the next owner log's to place: its `badges in view` and
`badge fill` lines carry the same parts.

`tests/perf.lua` holds the shape on the kit fake (620 invented drops, the scroll frame laid out 400
pixels tall). `npcWindowShowMany` paints 28 of 620 rows, and the run fails past the rows in view and the
buffer (32). It measured 41.06 ms and 4,500,176 bytes an iteration before and 13.4-13.8 ms and 543,585
bytes after, so its ceiling comes down from 4,600,000 to 555,000. `npcBadgesInView` and `npcBadgeFill`
run the pass on a real clock (the fill's 592 badges in 296 frames, some 0.09 ms a frame, the largest
frame 1.4-2.3 ms), and the run fails if the fill averages more than twice its rate or a badge is left
out. `npcTipCold` comes down from 4857 to 4597 bytes: its `NPC.Invalidate` no longer arms the index
stepper's next-frame handle once the indexes are built for the tables read now.

`itemSearchTipAsk` (IS-F1.11, audit IS-01) is a hover before ForeverDB has loaded, with the first
hover's ask pending: it writes no block and schedules nothing more. It measured 449 bytes an
iteration on 2026-11-28, 768.6 from the v1.129.0 re-vendor and 0.6 from IS-SD-6 (2026-12-10). The
load it asks for is the data addon's own cost and is not measured offline.

### The uncached badges (NS-FIX-10, 2026-12-19)

A drop the client has not loaded gets no badge until it has (docs/data-flow.md, *The uncached*),
so its badge costs one `GetItemInfo` read (`Compat.ItemCached`, no table built) and, from the window,
one `RequestLoadItemDataByID` a window show, against a full badge before (the facts, the engine's
read and judge) that answered a wrong Hold. A visit counts toward the pass's `MOST`, so a screen of
uncached drops asks for at most 10 items a frame, and waiting items are left out of the pass's lists
until they come in. Only the rows on screen ask: the Badge sort's fill leaves out the items the client
has not loaded, so it asks for nothing off screen, and an arrival lands in place with no re-sort or
window repaint (NS-FIX-10 review). The arrival events (`GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT`) fire for
every item the client loads; the handler costs two table reads for an item the window did not ask
for, and a frame's arrivals cost one next-frame handle, one scan of the rows on screen and one pass
over them. The badges then land in place as any other (`ISG.RepaintRows`), with no repaint of the
window.

Two ceilings move (`tests/perf.lua`):

- `npcTipCold` 4597 to 8960 bytes. Its creature's two fixture drops are not in the client's cache, so
  a cold hover asks for their badges afresh each time instead of reading a kept (wrong) one. With the
  collector stopped a hover allocates less than before, 34,867 bytes against 38,779; the table's
  figure is the net growth while the collector runs, which follows the collector's steps and reads
  8,935.7 over four runs.
- `npcWindowShowMany` 555,000 to 1,085,000 bytes. The scenario now puts its 620 items in the client's
  cache (an uncached drop costs nothing now, so the old scenario would have measured nothing). With
  the cached rule switched off it measures the same 1,062,543, so the rise is the scenario's real
  badges, not the rule. `npcBadgesInView` works out 4 badges (24 rows on screen less the show's 20,
  since NS-FIX-9's review the buffer's rows wait), and `npcBadgeFill` 596 badges at some 0.25 ms a
  frame, the largest frame 3.8-4.2 ms.

### The badge memo across quest log updates (NS-FIX-12, 2026-12-19)

The owner's ruling of 2026-12-19: badges should survive the quest log updates that cannot change
them. Each verdict event moved one generation, and `QUEST_LOG_UPDATE` fires constantly, so a
creature's badge memo emptied all the time and a reopen worked a screen of badges out again (the
log's `badges in view: creature 7458: 13 badges in 28 frames, 165.5 ms`). The quest log and a turn-in
are now quest-only bumps: the memo empties only on the other bumps, and a quest-linked entry (a drop
with a quest row or a quest it starts, docs/data-flow.md, *The memo*) is worked out again after
one.

Measured offline over the installed ForeverDB and ForeverDB_Full (build 2026-12-14; Lua 5.1, `os.clock`;
a scratch harness outside the repo drives Search Master's own code over the data, every drop in the
client's cache, the Drops table 400 pixels tall). Few drops are quest-linked: 5 of 7444's 577, 6 of
7443's 581, 9 of 7458's 649 and 4 of 7455's 482. A reopen after a `QUEST_LOG_UPDATE` worked out 24
badges before (the show's 20 and 4 in view) over each of the four, and works out 3 to 5 now (the
quest-linked ones among the rows in view). Offline a badge costs some 0.2-1 ms, so the reopen's own
time moves little there; in game, at some 4 ms a badge (the owner's log), that is some 80 ms less a
reopen after a quest change.

### The Badge sort's fill on the real time (NS-FIX-13, 2026-12-19)

The owner's ruling of 2026-12-19: Sort > Badge took about 1.5 minutes over 577 drops at 60 fps. The
fill earned a fixed 2 ms of credit a frame, so its pace followed the frame rate, and a badge dearer
than 2 ms went every other frame or less. It now earns half the real time since its last frame (at
most 8 ms banked), and starts no badge, after a frame's first, that would carry the frame past 8 ms
(docs/data-flow.md, *The pass*). The rows in view keep their 6 ms a frame.

Measured offline over the installed ForeverDB and ForeverDB_Full (the scratch harness of NS-FIX-12),
creature 7444, the 553 drops left after the show and the rows in view, each badge made to cost 4 ms on
a simulated clock (the owner's in-game average). CPU-bound: each frame is the client's 1000/fps ms plus
Search Master's. Vsync: the frame is the longer of the 16.7 ms refresh and the client's 6 ms plus Search
Master's.

| Client | Before (2 ms a frame) | After (half the real time, 8 ms slice) |
|---|---|---|
| 300 fps, CPU-bound | 1105 frames, 5.9 s | 660 frames, 4.4 s, 3.4 ms a frame on average (some 150 fps) |
| 60 fps, vsync | (one badge every other frame, some 18 s) | 277 frames, 4.6 s, two badges a frame |
| 60 fps, CPU-bound | 1105 frames, 20.6 s | 277 frames, 6.8 s, two badges a frame (the slice binds) |

Over 577 drops that is some 4.6 s at 300 fps. A badge cannot be split, so a badge dearer than 8 ms runs
alone in its frame and the next frames idle while the credit is repaid: at the owner's 19 ms a badge the
fill takes some 22 s over 577 drops, half the time either way. `tests/test_npc_search_view.lua` pins
the three clients on the kit fake (602 badges at 4 ms: at most 5 s, 5 s and 7.5 s over 577, no frame
past 8 ms), and `npcBadgeFill` in `tests/perf.lua` fails if the fill's average frame passes the slice
or any frame passes twice it.

The pace is independent of the frame rate from about 60 fps up. Below that, the 8 ms bank binds every
frame, so the fill takes 8 ms a frame and slows with the frame rate: some 10 s at 30 fps over 577 drops
at 4 ms a badge. That is the price of keeping each frame's share bounded (the NS-FIX-13 review). Without
a clock (no `debugprofilestop`) no cost is measured, and the fill works out at most `FILL.BLIND` (2)
badges a frame.

### The window show's paint parts (NS-DBG-2, 2026-12-19)

The owner asked where a reopen's some 65 ms of `paint` go (`window show npc 7458: 72.1 ms (... paint
71.6) heap +12.4 MB`, no badge work). The line's `paint` part now carries its parts (docs/debug.md).
Offline over the installed ForeverDB and ForeverDB_Full (the scratch harness of NS-FIX-12), three
reopens each: 7458 (649 drops) 16.7-17.8 ms, of it `rows` 9.8-10.1 (the tabs' rows built,
`NC.Creature` over every drop), `facts` 3.0-5.5 (`NP.CreatureFacts`), `table` 0.8-1.5 (the rows in
view painted), the rest under 1 ms each; 7443 (581 drops) 15.7-16.2 ms, `rows` 8.0-8.4 and `facts`
3.1-6.0. So offline some 60% of a reopen's paint is building every drop's row and some 25% the
creature's facts; the in-game line will say whether the client keeps those shares.

`npcTipCold`'s ceiling moves from 8960 to 9008 bytes (8962.8 to 8983.5 over five runs, against 8925.6
before). Nothing new runs on a creature hover: with the collector stopped the cold hover allocates
34,209.2 bytes before and after. The figure is the net growth while the collector runs, and the larger
`core/DebugTiming.lua` moves the collector's steps.

### An item's vendors alone (NS-FIX-14, 2026-12-19)

A badge's facts (`IS.BadgeStatic`) read only an item's vendors from ForeverDB, but asked
`ItemSources`, which builds and sorts every drop, object, item and world row of the item first. They
now ask LibKa0s-ForeverDB-1.0's `ItemVendors` (minor 7, LibKa0s#151), the same vendors from the same
reader with no drop table read; a no-vendor item answers nil, read as no vendor. The full item view
(`IS.Static`) keeps its one `ItemSources` call, since it draws the drops too. Measured offline over the
installed ForeverDB and ForeverDB_Full (the scratch harness of NS-FIX-12), a cold `IS.BadgeFacts` over
every drop, two runs each: 7444 (577 drops) 306-310 ms before, 296 ms of it `ItemSources`, and 16-18 ms
after, 2 ms of it `ItemVendors`; 7448 (505 drops) 268-278 ms before and 14 ms after. The same items
read as sold (2 of 7444's, none of 7448's) either way, and `tests/test_npc_search_badges.lua` holds the
vendors, prices and verdict to the full facts' with no `ItemSources` call.

### A creature's world drops hidden (ItemSearch#13, 2026-12-19)

The owner's log of 2026-12-19 (ItemSearch d690cba) put most of each creature window open in the paint's
`rows` and `facts` parts: `window show npc 7451: 146.9 ms (... facts 31.2, rows 85.9, table 14.3 ...)`,
7458 `facts 30.1, rows 96.3`, 7443 `rows 56.9`, 7455 `rows 51.4`. Those creatures list 482 to 649 drops,
and nearly all are world drops (docs/data-flow.md, *World drops*). With the World drops filter off
by default, the hidden ones build no row, get no badge and are not in the table; the live half no
longer copies and sorts them.

The split over the installed ForeverDB and ForeverDB_Full (build 2026-12-14; the scratch harness of
NS-FIX-12, which drives Search Master's own code over the data):

| Creature | Drops | Its own (quest drops under the floor among them) | World drops hidden (no chance / under 0.1%) |
|---|---|---|---|
| 7443 | 581 | 16 (3) | 565 (498 / 67) |
| 7448 Chillwind Chimaera | 505 | 11 (2) | 494 (443 / 51) |
| 7451 | 616 | 22 (1) | 594 (538 / 56) |
| 7455 | 482 | 11 (1) | 471 (448 / 23) |
| 7458 | 649 | 28 (6) | 621 (540 / 81) |

The window show's paint parts, offline (Lua 5.1, `os.clock`), the tree before (IS13-1's parent, d690cba)
and after, run in turn on the same machine. Each creature's first show of the run (its static facts and
related groups cold, the first badges worked out), then the mean of three reopens. Milliseconds:

| Creature | | Before: paint (facts, rows, table) | After: paint (facts, rows, table) |
|---|---|---|---|
| 7443 | first show | 17.3 (3.0, 12.0, 1.3) | 8.8 (0.4, 7.4, 0.5) |
| | reopen | 17.8 (4.6, 10.1, 1.2) | 13.1 (1.8, 8.5, 0.7) |
| 7448 | first show | 27.9 (7.5, 17.2, 2.1) | 23.0 (6.5, 15.5, 0.5) |
| | reopen | 17.3 (4.6, 9.4, 1.2) | 12.6 (2.9, 7.4, 0.6) |
| 7451 | first show | 38.2 (13.7, 22.1, 1.4) | 35.4 (11.0, 20.2, 3.4) |
| | reopen | 19.6 (7.2, 8.9, 1.3) | 11.9 (2.6, 6.6, 1.0) |
| 7455 | first show | 25.8 (7.5, 16.5, 1.0) | 21.4 (5.4, 15.1, 0.4) |
| | reopen | 18.9 (6.4, 8.9, 1.5) | 14.0 (3.0, 8.5, 0.7) |
| 7458 | first show | 44.5 (12.3, 29.9, 1.1) | 37.8 (8.6, 25.8, 2.7) |
| | reopen | 23.7 (6.5, 13.3, 1.2) | 16.4 (4.4, 9.7, 1.1) |

A reopen's paint fell by a quarter to two fifths, `facts` by half or more, and the `sort` part (a view
sort over 500 rows) from some 0.4 ms to nothing. `rows` fell less than the drop count would say, because
the drop rows were not most of it: a sample of `NS.NPCSearchCells.Creature` puts most of its time in the
Related tab's rows. Its "Drops your quest items" lists every creature that drops a quest item the
creature drops, and a gem a quest asks for brings hundreds: Star Ruby (7910, under 0.1% but a quest
drop, so the creature's own by the rule) is the best chance of 1,537 creatures for 7448, and 7458's
Star Ruby, Major Healing Potion, Kingsblood and Liferoot bring 2,206. The Related tab builds 1,540 to
2,209 rows for these five creatures on every show; it is outside ItemSearch#13 (Related is unchanged)
and is the next cut to make. The first show's `facts` is mostly the static facts, kept per creature for
the session: their per-drop item and price reads are 2.5-4 ms of the 5.3-7.6 ms (best of five, cold),
once. They are not cut: Worth per kill reads every drop with a chance, Related reads the quest drops,
and showing the world drops would need a second read.

The creature tooltip's lines (NS.NPCSearchTipCache's build, a fresh tooltip each time so nothing is
kept; the verdict badge off offline, the mean of five builds): before, 3.2-4.9 ms over the five
creatures; after, 0.9-1.8 ms with Show world drops off and 2.8-4.0 ms with it on. The owner's log
measured warm hovers rebuilding their lines at 5.7-12.2 ms in game, with `collect(Judge)` 5x 2.5-4.1 ms
among them: Still need's collection reads, which asked mostly about world-drop recipes and now ask
none for them.

`tests/perf.lua` gains `npcWindowShowWorld`: an invented creature with 12 drops of its own and 600
world drops, the tail hidden, against `npcWindowShowWorldAll`, the same with it shown. Over five runs
the hidden show allocated 220,726 to 220,938 bytes against 1,350,909 to 1,351,444 shown (some 9 ms
against 16 ms offline), and builds 12 Drops rows against 612. The run fails if the hidden show builds a
row past the creature's own or passes a quarter of the shown show's bytes; its ceiling is 225,000, the
largest plus some 2%. `npcWindowShowMany` (620 drops, every one above the floor) moved from 1,062,546
to 1,049,457 bytes; its ceiling stands.

### Still need keeps the world recipes (IS13-7, 2026-12-19)

The owner's ruling after ItemSearch#13: the creature tooltip's Still need keeps the world recipes, the
recipes and patterns you lack that ForeverDB gives every creature of a level band under 0.1%, whatever
Show world drops says; the drop lines keep following the cut. The cut world drops' collectibles are kept
aside (no copy: the static rows, sorted in the drops' order; 18 to 74 for these creatures, nearly all
recipes) and Still need scans them after the creature's own drops, inside the same cap of
`STILL_NEED_SCAN` (12) collection reads.

The hover's lines offline (the scratch harness, Show world drops off; Lua 5.1, `os.clock`, the mean of
five builds; the collection reads are offline judge calls, cheaper than the client's):

| Creature | Warm lines, before | Warm lines, after | Cold lines, before (judge reads) | Cold lines, after (judge reads) |
|---|---|---|---|---|
| 7443 | 1.46-1.60 ms | 1.98-2.09 ms | 2.19 ms (2) | 2.81 ms (12) |
| 7448 | 0.75-0.83 ms | 0.85-0.87 ms | 0.83 ms (1) | 1.51 ms (12) |
| 7451 | 0.81-0.94 ms | 0.93-1.02 ms | 1.03 ms (3) | 1.64 ms (12) |
| 7455 | 0.68 ms | 0.74-0.82 ms | 0.88 ms (3) | 1.63 ms (12) |
| 7458 | 0.87-0.97 ms | 1.07-1.10 ms | 0.96 ms (0) | 1.79 ms (12) |

A warm build (the collection answers kept per item under the verdict's generation) moves by 0.1 ms or
less outside 7443's noise. A cold one, after a generation change, asks the full 12 reads again, as it
did with Show world drops on (12 reads, 3.2-4.2 ms offline over every drop's lines); before the ruling it
asked 0 to 3. In game the owner's log put a read at some 0.5-0.8 ms, so a cold hover can pay some 5-7
ms more than under ItemSearch#13, once a generation, and never more than the 12 reads NS-FIX-8 bounded
it to. The offline player knows no profession, so Still need lists no row here; the smoke row NS-WD-8
reads it in game.

### A tab's rows built when it is shown (IS13-8, 2026-12-19)

ItemSearch#13's measurement left most of a creature show's `rows` part in the Related tab: its "Drops
your quest items" built 1,540 to 2,209 rows for these five creatures on every show, though the show draws
one tab. A show now builds the shown tab's rows alone and labels every tab from the raw lists' sizes
(docs/data-flow.md, *A tab's rows built when it is shown*); another tab's rows are built on its first
selection and kept with that build.

The window show's paint parts, offline over the installed ForeverDB and ForeverDB_Full (build
2026-12-14; the scratch harness of NS-FIX-12, modes `paint` and `selrelated`; Lua 5.1, `os.clock`), the tree
before (IS13-7, 7ec269c) and after, each the mean of two runs: a creature's first show of the run, then
the mean of its three reopens. The Drops tab shows. 7443 is the harness's own first creature, shown once
to lay the table out, so its "first show" is already warm. Milliseconds:

| Creature | | Before: paint (facts, rows, table) | After: paint (facts, rows, table) |
|---|---|---|---|
| 7443 | first show (warm) | 6.6 (0.4, 5.2, 0.5) | 1.6 (0.4, 0.3, 0.4) |
| | reopen | 13.0 (2.7, 7.9, 0.8) | 4.0 (1.1, 0.7, 0.9) |
| 7448 | first show | 25.7 (6.4, 18.0, 0.7) | 18.6 (6.3, 11.4, 0.5) |
| | reopen | 12.4 (2.9, 7.2, 0.5) | 2.8 (0.9, 0.4, 0.6) |
| 7451 | first show | 33.6 (10.2, 20.2, 2.6) | 27.4 (10.1, 14.0, 2.7) |
| | reopen | 14.6 (3.2, 8.3, 1.0) | 3.5 (1.1, 0.3, 1.0) |
| 7455 | first show | 24.3 (5.5, 17.5, 0.6) | 17.8 (5.5, 11.3, 0.5) |
| | reopen | 12.8 (2.8, 7.6, 0.6) | 3.1 (1.0, 0.7, 0.6) |
| 7458 | first show | 38.5 (8.6, 26.5, 2.8) | 29.4 (8.4, 17.5, 2.8) |
| | reopen | 17.4 (3.9, 10.8, 1.3) | 4.1 (1.2, 0.4, 1.4) |

A reopen's paint fell to a quarter to a third, its `rows` from 7-11 ms to under 1 ms; its `facts` fell
too (some 3 ms to some 1 ms), the collector having less of the rows' garbage to work through. A first
show's `rows` fell by some 6-9 ms and is now mostly the related groups' read (`NPC.RelatedOf`, 11.5-18.0
ms cold, best of three), once per creature a session: the Related tab's count needs them, since a
creature that drops two quest items counts once.

The Related tab's cost moves to its selection. Selecting it after a show (`NP.SelectTab`, its rows built
and the table painted), milliseconds:

| Creature | Related | Before: first show, reopen | After: first show, reopen | Again (kept) |
|---|---|---|---|---|
| 7443 | 1590 | 13.2, 3.4-3.7 | 16.5-16.7, 9.6-10.4 | 2.7-3.4 |
| 7448 | 1540 | 6.7, 2.6-3.5 | 11.0-11.7, 9.3-10.2 | 2.8 |
| 7451 | 1669 | 6.0, 2.8-3.3 | 10.4-11.6, 10.2-11.7 | 2.7-2.8 |
| 7455 | 1554 | 7.3, 2.9-3.3 | 12.5-12.8, 9.5-10.3 | 2.6-3.8 |
| 7458 | 2209 | 6.7, 3.4-4.3 | 15.8-17.6, 12.6-14.1 | 3.3-4.2 |

So a show that stays on Drops saves the 7-11 ms the Related rows cost, and one that goes to Related pays
them there, once, a few ms over the view-only repaint it paid before; a reselect is the same as before.

`tests/perf.lua` gains `npcWindowShowRelated`: an invented creature whose quest item 1,500 others drop,
against `npcWindowShowRelatedFew`, the same with 15. A reopen on the Drops tab allocates 73,142 bytes
gross (the collector stopped) against 73,113, and 70,727 net against 70,752; before IS13-8 the same
reopen allocated 2,918,114 bytes gross against 105,422. The run fails if a show builds a Related row,
the label does not read `Related 1500`, or the long list's reopen allocates more than a quarter over the
short one's, gross; its ceiling is 72,200 (the figure plus some 2%). Selecting Related there takes some
11 ms and 7.1 MB offline. Two existing figures moved with the collector's pace, not the code (the table's
bytes are the net growth over the iterations, which follows the live heap's size): `npcWindowShowMany`'s
net growth rose from 1,029,691 to 1,125,665 bytes while its gross allocation fell from 4,366,235 to
4,325,291 a show, so its ceiling rises from 1,085,000 to 1,150,000; and `npcWindowShowWorldAll`'s net
fell from 1,355,730 to 435,474 bytes, which broke IS13-5's check that the hidden show cost under a
quarter of the shown one. That check now compares a reopen's gross bytes with the collector stopped
(124,496 hidden against 2,485,987 shown), which the collector's pace cannot move.

### The hidden show's fresh-show guard and Still need off (IS13-R2, 2026-12-19)

IS13-8's reopen check left a fresh hidden show (the caches emptied, every drop's static facts read
again) guarded only by `npcWindowShowWorld`'s absolute ceiling, 225,000 against some 210,000-220,000
net: about 6% headroom, and a net figure the collector's pace moves. `tests/perf.lua` now also measures a
fresh show each way gross, with the collector stopped (`grossOf`): 1,823,592 bytes with the world drops
hidden against 4,272,955 shown (0.43, the same over three runs), and the run fails if the hidden one
passes half of the shown one. The bound is half, not the reopen's quarter, because a fresh show reads
every drop's static facts whether its rows are built or not. No ceiling moved.

The creature tooltip's Still need switched off (`creatures.sections.stillNeed`) now asks none of its
collect reads. Since IS13-7 kept the world recipes in Still need, a cold hover with the section off still
asked up to 12 of them (some 5-7 ms in game) for a section it never drew; the lines cache already keyed
on the section switches, so the fix is the live context's `stillNeed` set from the switch.

### The LibKa0s v1.137.0 re-vendor (PL-RV-ItemSearch, 2026-12-20)

The re-vendor moved COLD from 26172.2 to 26489.4-26489.6 bytes a hover over three runs, with no
Search Master change. Measured one change at a time in a scratch copy: the new payload with the v1.136.0
ForeverDB files put back measured 26169.6, so the +317 is LibKa0s-ForeverDB-1.0 minor 8 (LibKa0s#146),
whose `ItemSources` now reads each vendor's limit from `vlim` and adds `stack` and `restock` to each
`vendorInfo` row. COLD's ceiling moves to 26514 (the largest run plus 24). WARM and the other
scenarios did not move.

### The LibKa0s v1.138.0 re-vendor (IR-RV-ItemSearch, 2026-12-22)

No Search Master code changed; every figure below is the library's, the same over five runs.

- **The item-name index is stepped** (ForeverDBCreatures 3, LibKa0s#156). `itemNames` joins the stepped
  build, first, and once a host steps `SearchItems` never builds it on first use: before it is built a
  name search answers nothing and `IndexReady("itemNames")` answers `false, "pending"`. The suites and
  `tests/perf_budgets.lua` now wait for the index before they search (the window's "Indexing..." note and
  its search again once ready are IR-IS-W2 of Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/`).
  `npcIndexStep` (the budget check) moves from 1 step to 48, with its bytes (3,564,053) and API calls
  (5,083), since it now builds the 30,000 invented names too; its largest step stays under the step
  budget. The table's `npcIndexBuild` and `npcIndexStep` rise to 14217 and 35945 for the same reason
  (14192.5 and 35920.5 plus 24). `reportDiagnostics` writes 50 lines, one more: `IndexStatus` names
  `itemNames`.
- **A load waiter is a table** (ForeverDBLoad 2, LibKa0s#155: `{ host, fn }`, so `WithdrawLoad` can find
  a host's asks). `isLoadFrame1` moves from 2240 to 4800 bytes and `tipHoverLoadFrame` to 3840; ceilings
  4900 and 4000.
- **The header title is bounded** (LibKa0s#140: WidgetsHeader 8, SkinPaintTitle 1). `foldDown` moves to
  2410 bytes and `unfoldPendingSearch` to 4078; ceilings 2500 and 4200.

### The LibKa0s v1.139.0 re-vendor (FU-RV-ItemSearch, 2026-12-22)

No Search Master code on a measured path changed. `reportDiagnostics` writes 318,605 bytes, over its 317,300
ceiling (three runs, the same figure each time; still 50 lines, 131 API calls, 18 frames), so its
bytes ceiling moves to 325,000 (the figure plus about 2%, rounded up). Every other scenario stays under
its ceiling.

### The LibKa0s v1.140.0 re-vendor and the load-time indexing notice (LN-RV-ItemSearch, LN-AD-ItemSearch, 2026-12-23)

The re-vendor alone (no host change, three runs, the same figures each time): the load frame gains the
library's Stepper 2 announcer seams (ForeverDBLoad 3, Stepper 2), with no Announce host yet.
`isLoadFrame1` moves from 4,800 to 6,720 bytes and `tipHoverLoadFrame` from 3,840 to 5,760; ceilings
6,900 and 5,900.

Search Master then becomes an Announce host (`core/AnnounceSetup.lua`), so the first shared job a session
begins makes the announcer's one event frame (LibKa0s-Stepper-1.0's, registered while a job runs), its
summary and its timer, in whichever frame that job begins. `isLoadFrame1` and `tipHoverLoadFrame` (the
ForeverDB load's Begin and End) read 1 frame, 17,480 and 16,536 bytes and 23 and 19 API calls; ceilings
17,900 / 24 and 16,900 / 20. `isLandedFrame` reads 9,046 bytes (the creature build's Begin joins the
summary; ceiling 9,300). The recipe job's Begin makes the announcer's frame in `npcHoverIconsFirst`,
`itemHoverFirst` and `recipeIndexStep` (frames 7, 2 and 1; `itemHoverFirst` 37 API calls, ceiling 38).
No ceiling moved at the LibKa0s v1.140.1 (Stepper 3) or v1.141.0 (ForeverDB 11) re-vendor. On the
v1.141.0 tree (PRR-DOC, 2026-12-25) the two load frames read below the figures above: `isLoadFrame1`
12,864 bytes and 22 API calls, `tipHoverLoadFrame` 11,888 and 18, still 1 frame each; the commit that
lowered them is not bisected, and the ceilings stay.

### The creature tooltip's item icons (IR-IS-T3, 2026-12-22)

Top drops and Still need rows start with the item's icon, edged in the verdict's tone (ruling R4; the edge is
neutral since FU-IS-EDGE, 2026-12-23, at the same cost). The
edge cannot be inline markup, so each icon is a small frame of the tooltip's own that the shared
TooltipBlock hangs on its line (`block:Hang`), kept per tooltip and reused, its size, inset, tone and
art set again only when they moved (`modules/ItemSearchTipIcons.lua`). The hang approach is within the
tooltip budget, so the spec's fallback (a tinted square glyph after the name) was not needed:

- `npcHoverIconsFirst`, `npcHoverIconsCold` and `npcHoverIconsWarm` (added): the 200-drop creature with
  the badge on and every drop past the top rows a collectible you lack, so a hover draws 3 Top drops and
  3 Still need rows and hangs six icons. The first block on a fresh tooltip makes the six frames (11 to
  13 ms offline, against the 16 ms frame budget, most of it the creature's first facts); a cold hover
  5 ms and a warm one 0.6 ms (7,663 bytes, 2 API calls).
- `npcHoverCold` makes its three icon frames on the tooltip's first block (frames 0 to 3) and allocates
  833,441 bytes (788,900 before); `npcHoverWarm` 5,023 bytes (about 4,600): each refill's clear marks the
  hung icons' record stale and arms the block's next-frame sweep, as the item block's badge does. The
  table's `npcTipCold` and `npcTipWarm` rise to 9252 and 7161 for the same reason (9227.8 and 7136.7
  plus 24).
- FU-IS-GAP2 (2026-12-22): the icon's room is measured once per tooltip, font and icon size on a
  hidden probe FontString (`ISTI.Fit`). `npcHoverIconsFirst` rises 6,481 bytes (4,032,284 to 4,038,765,
  the probe and its one measure, API calls unchanged at 296); `npcHoverIconsCold` and `npcHoverIconsWarm`
  are unchanged (738,883 and 8,127 bytes): a warm paint reads the line's font and measures nothing.

### The creature tooltip's roles and section rules (IR-IS-T5, 2026-12-22)

The tooltip draws by LibKa0s-TooltipBlock-1.0's line roles and lays a rule between every two sections
of the creature block (LibKa0s#142, spec §2.5). The roles cost nothing on a warm hover: each role's
colors are read once a skin and kept (`roleRGB` in `modules/ItemSearchTip.lua`), and a line sets its
role after its constructor, so it keeps its four-slot table (a role line leaves its tone nil);
`itemSearchTipCold` stays at 26,364 bytes. The rules are the cost: each is a spacer line more and a
`block:Rule` claim, kept per tooltip and swept like the separator. With the rules left out the same
runs read 9,082.4 and 7,136.7 bytes for `npcTipCold` and `npcTipWarm`; with them 11,086.3 and 8,784.7,
so their ceilings rise to 11,111 and 8,809. In the frame budgets, `npcHoverCold` and
`npcHoverIconsFirst` make the rules' textures and edges on the tooltip's first block (API calls 461 to
470 and 285 to 296; ceilings 480 and 302), and `npcHoverIconsWarm` claims them again on each refill
(7,663 to 8,127 bytes; ceiling 8,300). Every frame stays far under its 16 ms budget.

### The gap under a section heading (FU-IS-HEADGAP, 2026-12-23)

Both tooltip blocks put a small gap under every section heading (the owner, 2026-12-23). A tooltip line
has no padding, so the gap is a line of its own: `" "` drawn at `C.ITEM_SEARCH.TIP_HEAD_GAP` (1 point)
through the block's `gap` role font. It is kept with the lines (the lines caches), and it is written
and sized as any row is, so a warm hover keeps nothing new. Measured with the collector stopped, one
paint of the blade's block allocates 7,280 bytes with its three gaps, 6,064 without, and 7,280 with
three plain rows in their place: a gap line costs exactly a row (the tooltip double's line record).
The ceilings move with the extra lines (three runs, the same figures each time): in `tests/perf.lua`'s
table `itemSearchTipCold` 28,268.3, `itemSearchTipWarm` 9,739.6, `npcTipCold` 12,743.2 and `npcTipWarm`
10,064.8 bytes (ceilings 28,293, 9,764, 12,768 and 10,089); in the frame budgets `npcHoverWarm` 5,471
(5,023 before; ceiling 5,600) and `npcHoverIconsWarm` 8,767 (8,127; ceiling 8,950). The cold frames
stay under their ceilings (`npcHoverCold` 848,115, `npcHoverIconsCold` 739,811, `npcHoverIconsFirst`
4,046,960 bytes); the cold frames' API calls rise by one (`npcHoverCold` 471, `npcHoverColdAuction` 476,
`npcHoverIconsFirst` 297), each under its ceiling, and the warm ones stay at 2. Every frame stays far under its 16 ms budget.

### The gap above a section heading (FU-IS-HEADGAP2, 2026-12-23)

The owner asked for the same gap above every heading as below it. Above a heading the block writes the
same `gap` line, except where a creature section's rule already sits: that rule's spacer line is now
drawn in the `gap` size and is the gap (before, it was never sized and kept the client's 12-point
line, the full blank line above Top drops). A warm paint pays 320 bytes a new line (the tooltip double's
line record); sizing the rule spacers costs nothing measurable (the same figures with them left
unsized). Three runs, the same figures each time: in `tests/perf.lua`'s table `itemSearchTipCold`
29,916.2 (28,268.2 before), `itemSearchTipWarm` 10,699.6 (9,739.6), `npcTipCold` 13,115.2 (12,743.6)
and `npcTipWarm` 10,384.8 (10,064.8), the blade's block three lines more and the creature's one; the
ceilings move by exactly those rises (29,941, 10,724, 13,140, 10,409). In the frame budgets
`npcHoverWarm` 5,791 (5,471; ceiling 5,920) and `npcHoverIconsWarm` 9,343 (8,767; ceiling 9,526);
`npcHoverCold` 860,672 (848,115; ceiling 862,757), the rise being the tooltip double making the new line
index's two font strings once a tooltip, as the client makes its own once. `npcHoverColdAuction`,
`npcHoverIconsCold` and `npcHoverIconsFirst` stay under their ceilings; API calls and frames are
unchanged. Every frame stays far under its 16 ms budget.

### No rule between the creature block's sections (FU-IS-HEADGAP3, 2026-12-23)

The creature block now parts its sections as the item block does, by the headings' gap lines alone: the
rule spacer above each heading after the first became a plain gap line (the same line count) and no
section rule is hung. Nothing rose, so no ceiling moved (three runs, the same figures each time but
`npcTipCold`'s 12,703.6 to 12,728.7, 13,115.2 with the rules): `npcTipWarm` 9,952.8 (10,384.8), `npcHoverWarm` 5,791,
`npcHoverIconsWarm` 9,199 (9,343), `npcHoverCold` 860,672, `npcHoverColdAuction` 862,895 (872,503) with
474 API calls (476), `npcHoverIconsFirst` 4,039,797 with 295 (297), `npcHoverIconsCold` 740,163 with
271 (272); the item block's figures are unchanged.

### Common turn-in quests (ItemSearch#15, IS15-1 to IS15-4, 2026-12-24)

The creature model judges each quest that reaches a creature through its drops alone against the common
turn-in rule: every linking item no quest item and dropped by 100 or more creatures. The count is
LibKa0s-ForeverDB-1.0's `ItemSourceCounts` (it counts the item's `drop` row and builds no row, no index
and no sort), read once per item and memoized for the session in `modules/NPCSearch.lua`; the memo is
emptied only when ForeverDB_Full comes in (its rows are longer: Runecloth 279 creatures on the base, 785
with Full) or the reader changes (test mode). A quest the creature gives, ends or is killed for, or one a
quest item keeps, reads no count. The hidden quests are handed to the drops aside, so Top drops and Worth
per kill build exactly as before.

`npcHoverCommonCold` and `npcHoverCommonWarm` (added, three runs, the same figures each time) hover an
invented creature 30 drop-only quests reach through one item 300 creatures drop: 175,160 bytes and 33 API
calls cold (some 1.3 ms offline; the first iteration reads the one count, the block makes the tooltip's
one frame), 3,949 bytes and 2 API calls warm (the lines cache keys on the switch and both lists' sets,
each the same table while its stored list is unchanged). Both sit far under the 16 ms frame budget and
under the 200-drop creature's `npcHoverCold` (717,013 bytes) and `npcHoverWarm` (5,359).

The settings move three deterministic ceilings: the Creatures Contents tab gains the switch and two
LibKa0s IdLists (each an id input, its Add button and a status line), so `settingsCreaturesTab` reads
750,667 bytes and 46 widgets (ceilings 638,800 and 35 before) and `settingsCreatureSectionsRepaint`
385,026 bytes and 39 widgets (265,400 and 35); `/sm list` prints the three new rows (`reportList` 72,305
bytes and 122 lines, ceilings 71,900 and 120). Each is one render's or report's cost, never a frame's
on a hover.

### In your log (ItemSearch#17, IS17-1 and IS17-2, 2026-12-24)

The In your log section reads what the creature's facts already hold: the in-log rows' progress
(`NPC.QuestProgress`, read once per quest under the verdict's generation as before) and each loot
objective's chance from the drops in hand, so a hover makes no new client read. Its sub-lines' start is
measured once per tooltip, font and title lead (two probe measures, the lead and its spacer), then kept;
a warm paint measures nothing and builds no string (`line.leadSpaced`). No hover scenario moved.

The section adds one row to the Creatures Contents tab's Sections drag list and one schema row, which
moves three deterministic ceilings: `settingsCreaturesTab` reads 807,544 bytes, 46 API calls, 26 frames
and 48 widgets (ceilings 775,400, 42, 23 and 47 before: the row's frame, handle and box),
`settingsCreatureSectionsRepaint` binds 8 rows (7), and `/sm list` prints the new row (`reportList` 124
lines, 123). Each is one render's or report's cost, never a frame's on a hover.

### Still need: candidates, world-drop recipes and the few (ItemSearch#16, IS16-1 to IS16-4, 2026-12-24)

Still need judges recipes, companion pets and mounts only (IS16-1), so lockboxes, junk and items of
unknown class no longer spend its twelve asks. A world-drop recipe (a recipe that is a world drop 20 or
more creatures drop) is left out unless Include world-drop recipes in Still need is on (IS16-2): telling
one reads the recipe's count through the common turn-in rule's memo (`ItemSourceCounts`, once per item for
the session), only for a recipe that is a world drop, and a skipped one spends no ask. A judged candidate
the client has not loaded is asked of the client once a session (IS16-3), at most twelve a hover and never
a drop it did not judge (FU-IS-FLOOD's lesson); the arrivals cost one generation bump and one tooltip
refill a frame later, out of combat.

`npcHoverNeedCold` and `npcHoverNeedWarm` (added, three runs, the same figures each time) hover an
invented creature with 12 trade goods of its own, 20 recipes of its own the client has not loaded and 150
world-drop recipes at 0.02%, each dropped by 600 creatures (ForeverDB_Full's band patterns drop from 540
to 670): 796,110 bytes and 743 API calls cold (some 4 ms offline; the first iteration reads the 150
counts, about 90,000 `drop` entries, and asks the client for the twelve judged recipes; the block makes
the tooltip's three frames), 5,359 bytes and 2 API calls warm. Both sit under the 16 ms frame budget and
beside the 200-drop creature's `npcHoverCold` (717,013 bytes) and `npcHoverWarm` (5,359). The suites' and
scenarios' invented trinkets became companion pets in ForeverDB's class (IS16-1), so every existing
scenario judges what it judged before and no other figure moved.

The switch moves three deterministic ceilings: `settingsCreaturesTab` reads 760,168 bytes and 47 widgets
(ceilings 765,700 and 46 before), `settingsCreatureSectionsRepaint` 396,442 bytes and 40 widgets (392,700
and 39), and `/sm list` prints the new row (`reportList` 72,733 bytes and 123 lines, ceilings 73,700 and
122). Each is one render's or report's cost, never a frame's on a hover.

### Still need: toys (IS-TOY-2, 2026-12-24)

Still need judges toys too: `NPC.StaticFacts` asks the reader's `IsToy` (LibKa0s-ForeverDB-1.0 11, a
lookup in ForeverDB's `toy` table) once per drop that is not already a recipe, pet or mount, when it
builds a creature's kept facts, never on a warm hover. The check adds no measurable cost: with the toy
check in, `npcHoverCold` (717,717 bytes, 471 API calls), `npcHoverNeedCold` (796,814 bytes, 743) and every
other figure read what they read before it (three runs). The 200-drop creature's trinkets are pets, so
they are not asked; the needy creature's 12 trade goods are, and the lookup makes no client call, because
ForeverDB's base ships the `toy` table (a base without one would make IsToy ask whether ForeverDB_Full is
loaded, one call a drop; the scenarios carry an empty table, as the base does). `npcHoverToysCold` and
`npcHoverToysWarm` (added) hover the needy creature with its 150 world drops made toys: each asked of
`IsToy` and kept aside as a candidate, none reached by the twelve asks the creature's own recipes spend,
so the client is asked for the same twelve: 796,814 bytes and 743 API calls cold, 5,359 bytes and 2 calls
warm, the same as `npcHoverNeedCold`/`Warm` (the world-drop counts it no longer reads were memoized after
the first iteration there).

### The search tabs (IR-IS-W2, 2026-12-22)

The left pane's search tabs (Items, NPCs, Quests; ruling R6, LibKa0s#156, spec §3.2) run only the
open tab's search in a keystroke's frame; the other two follow, one a frame, on a cancelable
next-frame handle (`modules/ItemSearchWindowSearch.lua`), and a deliberate search (Enter, `/sm search`,
a Search finds switch) runs all three at once. Over the 30,000 invented names `searchKeystroke` (the
debounce's frame, the Items tab open) takes about 6 ms, against 11.5 ms for `searchTwoLetters` (all
three); `searchTabLater` (the next tab's search) about 0.3 ms, because a tab out of view paints its
count alone and leaves the list. A search repaints the right pane from its last build (a search never
changes the subject), so the item tab transitions fell about 3 KB each. The strip paints only when the
open tab, a count, its width or the skin moved, so a full repaint adds no API call.

Ceilings moved (three runs, the same figures each time): `isFirstOpen` makes the strip and its three
tabs (frames 104 to 110, 3,870,537 bytes, 657 API calls); `searchClearMark` and `unfoldSearchFrame`
repaint the strip as the counts move (API 76 and 177); `itemTab_vendors` reads 75,272 bytes with no new
call. `groupFold` went with the fold-away groups; `searchTabSwitch`, `searchKeystroke` and
`searchTabLater` were added.

### The verdict panel for every item and a creature's drop (IR-IS-W3, 2026-12-22)

The window's verdict panel (ruling R7, spec §3.3) now shows for every item shown, held or not, and on a
creature for its top drop or the Drops row clicked, so a show, a tab, a sort, a filter or a reset of an
item or creature works out (from its kept breakdown when fresh) and paints the panel where it used to
hide it for an item the fixture's character holds none of. A creature's drop is judged through the same
breakdown as an item's (one engine entry, the badges' none), and its uncached item is asked for through
the badges' once-a-show record (`NS.NPCSearchBadges.Ask`), so no item is asked for twice. Every frame
stays under 2 ms against its 16 ms budget (`itemShowColdMany` 12 ms, as before).

Ceilings moved (three runs, the same figures each time): the item scenarios' bytes rise 1 to 10%
(`itemShowCold` 117,535 and 82 API calls, `itemShowWarm` 104,959 and 76, `itemShowColdMany` 6,662,788
and 1,377, the six item tabs, sort, filter and reset 56 to 79 KB) and the window repaints' (`isRepaint`,
`isReopen`, `isApplySettings`, `searchTabSwitch`) about 2%; the creature scenarios' about 1 to 4%
(`npcShowCold` 1,626,247, `npcShowWarm` 989,799 and 350, `npcRelatedRead` 59,100 and 30, the tabs, sort
and filter). In `tests/perf.lua`'s table `npcWindowShowRelated` rises from 71,560 to 76,575.8 bytes a
show, its ceiling 78,100.

### The creature's Drops columns (IR-IS-W4, 2026-12-22)

The creature's Drops tab (ruling R8, spec §3.4) folds Vendor, Auction and Per kill into one Value
column, puts the pin last and draws each item's icon before its name. A Drops row's build drops its
Vendor and Auction cells and the per-row Auctionator read the pane's context used to make (the price is
the model's, read once into the kept facts since IR-IS-T4); the Value cell's hover is built only when
hovered (`cellTips`, a shared function of the row), and the icon is read at paint (`iconItem`), so a
creature of 600 drops reads 28 icons, not 600. Each painted row now places its icon (the client's icon
read and LibKa0s-Core's crop) and its Value hover overlay (both made once per pooled row), so the
paints call a little more. Every frame stays under 7 ms against its 16 ms budget.

Ceilings moved (three runs, the same figures each time): API calls for `npcShowCold` 889, `npcShowWarm`
374, `npcWorldFlip` 213, `historyBack` 214, `historyForward` 217 and `npcBadgesInView` 486; bytes and
API calls for `npcTab_npcDrops` (144,614 and 185), `npcSort` (146,756 and 186) and `npcFilter` (146,176
and 187), each plus about 2%.

### One column grammar on every tab (IR-IS-W5, 2026-12-22)

Every item, creature and quest tab (ruling R9, spec §3.5) puts the name with its icon first and the
pin last. The icons are read at paint (`iconItem`, `iconSpell`), so only the painted rows read one.
A creature's quest rows now work out the giver's nearest spawn for the pin and the tooltip's Need
words; a Related row's pin is lazy (`lazySpot`, its spawn read at its first paint and kept on the
row), so a Related list of 2,200 rows still builds no spot; Skinned into and Rewards work out their
few items' verdict badges as the tab builds. Each costs bytes on its tab's first show and a few API
calls (the icon reads); every frame stays under 2 ms against its 16 ms budget.

Ceilings moved (three runs, the same figures each time): bytes for `itemSort` (66,688: a sort moves
the container row with its icon into other pooled rows) and `npcTab_npcQuests` (124,420); bytes and
API calls for `npcTab_npcRelated` (96,742 and 62), `npcTab_npcSkins` (83,453 and 69) and
`questTab_questRewards` (54,856 and 56), each plus about 2%.

### Lazy item tabs (IR-IS-W6, 2026-12-22, LibKa0s#157)

An item show (spec §3.6) now reads every tab's count from the cached facts with no row built
(`ISC.Counts`) and builds the open tab's rows alone; each other tab builds on its first pick and is kept
for the item's later picks, as the creature pane's tabs have since IS13-8. The counts are the facts'
list sizes, which the tests hold equal to the built rows, so a label never moves when its tab is
built; ForeverDB's `ItemSourceCounts` is not read, because the facts already hold every source and the
tabs split the library's kinds their own way (`docs/data-flow.md`, *A tab's rows built when it is shown*). The new `itemShowColdMixed`
check is a cold show of an invented item whose 300 sources fill two tabs (150 creatures drop it, 150
sell it): 5.4 to 6.8 ms and 1,030,614 bytes, where building every tab took 6.8 ms and 1,445,320 bytes;
`itemTabFirstBuild`, Sold by's first pick after it, 2.9 to 3.7 ms and 561,680 bytes. `itemShowColdMany`
(300 creatures, one tab: the open tab is all there is to build) stays at 12 to 13 ms, within the 16 ms
transition budget before the factor of 2.

Ceilings moved (three runs, the same figures each time): `itemTab_vendors` and `itemTab_quests` bytes
(88,020 and 71,496: the tab's rows are built on its pick now, not at the show), each plus about 2%;
`itemShowColdMixed` and `itemTabFirstBuild` were added. `itemShowCold` and `itemShowWarm` fell (105,327
and 92,751 bytes) and keep their ceilings.

### The library adoptions (IR-IS-ADOPT, 2026-12-22)

The last item of the Item Search redesign moves four host pieces onto LibKa0s v1.138.0 (Ka0sAddonsCommonTasks
`docs/2026-12-21-IS_REDESIGN_LK140/`, spec §1.4 and LibKa0s#141, #155, #160, #161). Every frame stays far
under its budget; the figures below are three runs, the same each time.

- **Waypoints on the shared list** (LibKa0s#141). TomTom is told by its folder name, a
  `C_AddOns.IsAddOnLoaded` read under pcall where it was a bare global read, so a table paint reads the
  method once, at its first pinned row (`WP.PinMethod`), not once a row. `searchTabSwitch` (97),
  `searchClearMark` (79), `itemTab_vendors` (60), `npcTab_npcQuests` (76), `npcTab_npcWhere` (59, the
  Nearest spawn button's read too) and `npcTab_npcSells` (67) each gain one or two API calls;
  `settingsWaypointsTab` 6 -> 29, one read per arrow row's dimming predicate as the tab draws (1.2-1.5 ms).
- **The stand-down withdraws** (LibKa0s#155): `WithdrawLoad` once a stand-down; nothing in a measured
  frame moves.
- **Section order on the pooled list** (LibKa0s#161). The list is built once with its host: the
  Contents tab's first visit makes the list's own frame too (`settingsContentsTab` frames 21, API 38,
  bytes 1,235,444 against 1,447,100 before), and a render of the tab makes no row and binds the six
  sections again. The new `settingsSectionOrderRepaint` (a structural render of the Contents tab)
  holds `built` 0 and `binds` 6 exactly, 1.6 ms and 942,848 bytes.
- **The Sections lists** (FU-IS-SECTLIST, 2026-12-23). Both Contents tabs draw one pooled list, a row a
  section with an AceGUI CheckBox made once a pooled row. The Creatures tab's first visit builds its list
  (`settingsCreaturesTab` 626,267 bytes, 41 API calls, 23 frames, against ceilings 359,600, 2 and 0), and
  a render of it makes no row and binds the seven sections again (`settingsCreatureSectionsRepaint`,
  `built` 0, `binds` 7, 260,146 bytes, 0.75 ms). The Items page's figures stand (its list rows now
  carry their boxes, and the seven section checkboxes the flow drew are gone); `settingsWaypointsTab`,
  whose setup visits that tab, rose to 694,294 bytes.
- **Kept bodies** (LibKa0s#160). The Items and Creatures pages render with `keep`; a tab you
  return to is re-shown with no widget made. `settingsCreaturesFirst` records the body it draws:
  190,750 bytes (188,854), ceiling 194,600.
- **The icon crop** (R10): Core's `SetIcon` on the window's item header and match rows adds no API
  call the checks count.

### Review fixes (IR-IS-REV, 2026-12-22)

- The verdict box judges a creature's drop from the badge's lighter facts (`IS.BadgeFacts`, the fields
  the verdict reads) instead of `IS.Get`'s full build, so a creature whose top drop many creatures drop
  (Linen Cloth) no longer builds and sorts every source of that drop in the show's frame, and the
  drop's full facts no longer fill `IS.Get`'s cache. `npcShowCold` fell from 1,526,623 bytes and 889 API
  calls to 1,519,135 and 885 (the fixture's top drop has few sources; a widely dropped one saves more).
- `npcHoverColdAuction` (added): the cold hover over the 200-drop creature with Auctionator loaded,
  every counted drop priced through its API v1 for the worth per kill (R5). 858,432 bytes, 475 API
  calls, 3.4 to 4.2 ms offline over three runs (`npcHoverCold`: 836,810 bytes, 470 calls, 3.4 to
  3.7 ms), far under the 16 ms budget.
- A keystroke drops the last query's later tab searches, and an index that is ready while the window
  is closed runs no search on the hidden window (the next open runs it, the frame after), so no
  stepped search runs once the window has hidden.

### Frame budgets (PL-R-ItemSearch, 2026-12-20, performance-§13)

Before its table, `tests/perf.lua` runs `tests/perf_budgets.lua`: 75 checks through the kit's
`tests/_kit/perf_budget.lua`, each printing one `budget:` line, and the run exits 1 when any is over.
Wall clock (the largest iteration, or the largest step) is held to the owner's budgets times the kit's
machine factor of 2: a first open 50 ms, a transition, a repaint or any other frame 16 ms, one step of
stepped work 5 ms. The deterministic figures are held strictly to the file's `CEIL` rows, the largest of
five runs plus about 2% (every figure was the same in all five): bytes allocated (gross, the collector
stopped), client API calls, frames created, and per check the rows painted (table rows, item match rows
and group rows), ForeverDB loads, AceGUI widgets, report lines or steps. The fixture is the kit's fake
plus 30,000 invented item names (every one holding "in") and an invented creature with 200 drops, all
in the client's cache; ForeverDB_Full's fake is present. `itemShowColdMany` runs on an instance of its own
whose fixture adds an invented item 300 invented creatures drop (more creatures would move every index
and search figure the other checks hold), and one that 150 of them drop and the other 150 sell (IR-IS-W6).

| Surface | Checks |
|---|---|
| Window | `isFirstOpen` (the frame, chrome, panes and its partial state: `fdbLoads` 0), `isLoadFrame1` (the scheduler's base load: `fdbLoads` 1), `isLandedFrame` (the after-load work and repaint), `isFullLoadFrame` (Full alone: `fdbLoads` 1), `isRepaint`, `isClose`, `isReopen`, `isApplySettings` |
| Search | `searchTwoLetters` (a two-letter query over the 30,000 names), `searchClearMark` (the box's "x"), `matchSort`, `searchTabSwitch` (a search tab's click), `searchKeystroke` (a keystroke's frame: the open tab's search alone, IR-IS-W2), `searchTabLater` (the frame after it: the next tab's search, its count painted alone), `foldDown`, `unfoldPendingSearch` (the unfold itself, which keeps the search the fold held for the next frame), `unfoldSearchFrame` (that next frame: the kept search runs) |
| Item | `itemShowCold`, `itemShowColdMany` (a cold show of an item 300 invented creatures drop, the audit's row 12), `itemShowColdMixed` (a cold show of an item whose 300 sources fill two tabs: the open tab built alone, IR-IS-W6), `itemTabFirstBuild` (the other tab's first pick), `itemShowWarm`, `itemTab_<tab>` for the six tabs, `itemSort`, `itemFilter`, `itemReset` |
| Creature | `npcShowCold`, `npcShowWarm` (200 drops), `npcTab_<tab>` for the seven tabs on their first selection (each over a creature that has the tab), `npcRelatedRead` (the frame after a cold show: its related groups read), `npcSort`, `npcFilter`, `npcWorldFlip` |
| Quest, history | `questShow`, `questTab_<tab>` for the three tabs; `historyBack`, `historyForward` |
| Wowhead | `wowheadFirstOpen` |
| Settings | the Items page (`settingsItemSearchFirst`, then `settingsContentsTab`, which holds the host-built section order list and icon choosers, `settingsSectionOrderRepaint` (a render of that tab: the pooled list's `built` 0 and `binds` 6, IR-IS-ADOPT) and `settingsWaypointsTab`) and the Creatures page (`settingsCreaturesFirst`, `settingsCreaturesTab`, `settingsCreatureSectionsRepaint`: a render of its Contents tab, the pooled Sections list's `built` 0 and `binds` 7, FU-IS-SECTLIST) |
| Reports, test mode | `reportDiagnostics` (`/sm diagnostics`, 50 lines), `reportList` (`/sm list`, 118 chat lines); `testModeStart`, `testModeEnd` (there is no simulator) |
| Stepped | `npcIndexStep`, `npcBadgesInView`, `npcBadgeFill`, on a clock that reads 0.05 ms more at every `debugprofilestop`, so the step count is the same on every run; `recipeIndexStep` (the idle recipe index build, FU-IS-STUT1) on the real clock |
| Tooltip | `tipHoverLoadFrame` (the frame after the first item hover: the scheduler's base load, `fdbLoads` 1), `npcHoverCold` and `npcHoverWarm` (a creature hover over the 200-drop creature, cold and warm; PL-IS-14), `npcHoverIconsFirst`, `npcHoverIconsCold` and `npcHoverIconsWarm` (3 Top drops and 3 Still need rows with their item icons; IR-IS-T3), `npcHoverColdAuction` (the cold creature hover with Auctionator loaded, every drop priced; IR-IS-REV), `itemHoverFirst` (the first item hover before the idle recipe build: the sync fallback), `itemHoverFirstIdle` and `npcHoverIconsFirstIdle` (the first item hover and badge-on creature hover after it; FU-IS-STUT1) |

Recorded for step 3 of the run (Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/`): the
second frame after the first open's load builds the item-name index over the 30,000 names in one frame,
45 ms offline (the audit's row 6, over the 16 ms frame budget). It has no check yet, because the kit's
runner has no expected-over mark; it gets one with its stepped build. Since SCHED, `isFirstOpen` asks
the shared load scheduler and loads nothing (`fdbLoads` 0); `isLoadFrame1` and `tipHoverLoadFrame` are
the scheduler's own load frames, a frame after the asking input, and stay at `fdbLoads` 1 by design. On the watch list, within the limit offline: `searchTwoLetters` (about 20 ms) and
`testModeStart` (about 17 ms).

### Every step at 5 ms (PL-R-ItemSearch STEP, 2026-12-20, performance-§13)

The badges' show budget (`BADGE_STEP.SHOW_BUDGET`), their view rate (`VIEW.RATE`) and the Badge sort's
fill slice (`FILL.SLICE`) move from 8, 6 and 8 ms to the owner's 5 ms a step, and the index stepper
logs a step past its 5 ms budget (it logged past 8). The cost is pace: a 4 ms badge now goes one a
frame, never two, so the Badge sort's fill over 577 drops at 60 fps takes some 9.6 s (some 5 s before)
and some 12 s CPU-bound (7.5 s). The rows in view take two frames over the budget fixture
(`npcBadgesInView` steps 1 -> 2, rows 6 -> 12, since each frame's pass repaints its rows), and a warm show
or the World drops flip works out the badges the shorter show budget left (`npcShowWarm` api 195 -> 342,
`npcWorldFlip` 193 -> 340, each still some 5-7 ms offline); their ceilings moved in the same commit.

### The related groups out of the show's frame (PL-R-ItemSearch PARTIAL, 2026-12-20)

A creature show no longer reads its related groups (`NS.NPCSearch.RelatedOf`: the creatures that drop
your quest items, the same family and so on, some 1,500-2,200 rows' worth on Winterspring's creatures)
in its own frame. Kept groups are used at once; otherwise the tab reads "Related ..." (and its section,
if shown, "Reading ForeverDB...") and `NP.ReadRelated` reads them on the next frame, fills the count and
repaints only the tab strip (the whole window only while the Related tab is the one shown). A creature
with no other tab shows no lone pending tab. `npcShowCold` fell from api 1024 to 858 and from 1,674,800
to 1,591,988 bytes offline; the read's own frame is `npcRelatedRead` (0.7 ms, 53,645 bytes offline).

**Deviations.** The Related rows are still built in one go on the tab's first selection
(`npcTab_npcRelated`, 0.7 ms on the fixture, 10.4-17.6 ms on real data offline, audit row 9): no
stepped build with a loading state yet. The World drops flip still rebuilds the creature's facts the
other way (audit row 10, about a first show); caching both builds per creature needs the badge pass and
the live facts (quest states) kept in step across the two, which this run did not risk. Both are left
for a later round, with the in-game captures to say whether they matter.

### The unfold's search on the next frame (PL-R-ItemSearch DEBOUNCE, 2026-12-20)

A fold stops a search still in its debounce; the expand used to run it inline, so the unfold's frame
paid for the three name lists and the repaint (`unfoldPendingSearch` some 727,000 bytes, 57 rows). It
now arms the search for the next frame (`ISW.SearchSoon`, the debounce's own cancelable handle): the
unfold is 0.08 ms and 3,806 bytes offline, and the search's frame (`unfoldSearchFrame`) is the old cost,
8.8 ms and 720,504 bytes over the 30,000 names.

*Narrowed 2026-12-22 (IR-IS-W2, LibKa0s#156): a keystroke runs only the open search tab's search
(`searchKeystroke`, about 6 ms) and the other two follow a frame each (`searchTabLater`); a deliberate
search (Enter, `/sm search`, a Search finds switch) still runs the three in one frame (`searchTwoLetters`,
about 11.5 ms offline), which the paragraph below describes.*
**Deviation.** The three groups (items, creatures, quests) still run in one frame, so a two-letter
search over the real name lists stays a single frame (`searchTwoLetters`, about 20 ms offline, audit
row 8). Splitting them over successive frames changes what Enter and the slash verb's first match can
see in their own call; the bounded top-K scan is library work (audit X-5). Left for a later round.

### View-only repaints leave the matches list (PL-R-ItemSearch GC, 2026-12-20)

A view-only repaint (a sort, filter, tab or Reset of the detail pane, a resize) no longer repaints the
matches list when its groups, the subject, the window's size and the row metrics are what it was last
painted from, and `ISW.Groups` keeps its sorted copies until the matches or a group's sort change
(it sorted all three groups afresh on every call). Offline: `itemSort` 55,785 -> 53,760 bytes and 64 ->
62 API calls, `itemFilter` 54,343 -> 52,318, `itemReset` 56,840 -> 54,815, `itemTab_drops` 54,795 ->
52,770; the creature tab checks some 600 bytes less. The budget fixture's list holds no match during
these checks, so a long list saves more.

**Deviation: a cold item show (audit row 12).** *Closed 2026-12-22 (IR-IS-W6): the item show builds the
open tab's rows alone and each other tab on its first pick, its labels from `ISC.Counts`; see "Lazy item
tabs" above. A cold show of an item whose sources sit on one tab still builds and sorts them all, which
`itemShowColdMany` holds at 12 to 13 ms; an in-game capture over a widely dropped item is still owed.*
**Deviation: a cold item show (audit row 12).** The item show still builds every tab's rows at once
(`ISC.Build`); a lazy per-tab build like the creature pane's (IS13-8) was not made. The cost is mostly
the library's `ItemSources`, which builds and sorts every source before any tab is drawn, so a lazy
row build alone would save little. `itemShowCold` (the kit's blade, five sources) cannot show it; the
review added `itemShowColdMany`, a cold show of an invented item 300 invented creatures drop:
13-22 ms (five runs) and 6,135,183 bytes offline, so the row is at or over the 16 ms transition budget
before the factor of 2, and an item with more sources on real data goes further over. Still open: it
needs the library's partial sources or a lazy per-tab build, with an in-game capture over a widely
dropped item to size it.

### The first creature tooltip after `/reload` (PL-IS-14, ItemSearch#14, 2026-12-20)

The owner's log showed one 179-251 ms frame after the session's first creature tooltip, beginning after
Search Master's 13-18 ms of hover work had returned. Search Master now names its part and cuts what it can:

- **Named.** With debug logging on, the session's first creature block adds `first block: item info N
  reads M asks, Show and layout X ms` to its `creature hover` line, and the next frame writes
  `first creature block: the next frame began N ms after the hover returned`: a long next frame with a
  short Show and layout is the client's drawing or another addon's hook (smoke IS-57's A/B decides).
- **Pre-warmed.** The session's first index build queues `NS.NPCSearch.Prewarm` with LibKa0s-Stepper-1.0's
  `WhenIdle`: the player's context the lookups read and, when the target or the mouseover is a creature,
  its static facts, at an idle moment, out of combat.
- **Garbage paid in a step.** A cold hover's facts are followed on the next frame by one collector step
  of 256 KB (`GC_STEP_KB`), so the 1.5-3.5 MB a cold hover leaves is not all paid in one later pause.
- **Lines kept per creature.** The tooltip's lines cache keeps its last eight creatures
  (`TIP_LINES_KEEP`), so a hover back and forth builds nothing (it kept one, and rebuilt on every return:
  0.5-1.2 MB a warm hover in the owner's log).

`tests/perf_budgets.lua` gains `npcHoverCold` (the 200-drop creature, caches emptied: 5.8 ms, 773,326
bytes offline) and `npcHoverWarm` (0.3 ms, 4,591 bytes). Not done: the client's own first layout of
the block (fonts, textures) cannot be warmed without a tooltip on screen; the A/B says whether it is
Search Master's at all.

### The recipe index at idle (FU-IS-STUT1, 2026-12-23)

The owner (2026-12-23): "There is still a micro stutter on first tooltip load after a /reload". The
session's first item hover read LibKa0s-Recipes-1.0's index (its crafting rows, `IS.CraftingRows`'
`ByReagent`, and `IS.Learned`'s once-a-session prune through `Get`), and the library's sync fallback
built the whole index in the hover's frame: the shipped table's 2,494 recipes, some 3 MB resident, 6-8 ms
offline; the first creature hover with the badge on did the same. Search Master never stepped it. Now the
stand-up queues one LibKa0s-Stepper-1.0 WhenIdle job (`ItemSearch-recipes`), whose frame hears
`PLAYER_ENTERING_WORLD`; at the idle moment (some 5 s after the loading screen, out of combat, never under
a load's hold or in its skipped frame) it calls `NS.Recipes.StartIndexing{ budget = INDEX_STEP.BUDGET (5),
combat = "pause", lifecycle = NS.Lifecycle }`: one budgeted step a frame, paused in combat, canceled at the
stand-down and resumed at the stand-up, nothing while the tooltip and the window are both switched off
(started when one is switched on). The table is not ForeverDB's, so it waits for no load. A hover before
the build finishes keeps the sync fallback, which finishes the build from where the steps were (correct,
not faster); so does any other first lookup, `/sm diagnostics`' recipe count among them (the owner's
2026-12-23 capture ran it before the first hover, so the index was already built there). While another
addon's copy builds the same index, both steppers advance the one shared job (StartIndexing answers nil
once it is ready).

| Offline (`tests/perf_budgets.lua`, five runs) | Before | After |
|---|---|---|
| The first item hover (the kit's blade) | `itemHoverFirst`: 3,297,589 bytes, 7.2-9.9 ms (the whole index built in it) | `itemHoverFirstIdle`: 174,059 bytes, 0.9-1.3 ms |
| The first creature hover, badge on, 3 Top drops and 3 Still need icons | `npcHoverIconsFirst`: 4,039,797 bytes, 9.6-11.6 ms | `npcHoverIconsFirstIdle`: 912,421 bytes, 4.0-5.0 ms |
| The build itself | in the hover's frame | `recipeIndexStep`: 2 steps on the real clock, largest 5.1-5.2 ms (budget 5, limit 10), 3,125,272 bytes over the run |

`itemHoverFirst` (the hover with no idle build before it, the path a hover before the idle moment still
takes) and `npcHoverIconsFirst` keep measuring the sync fallback; the existing ceilings did not move.
`recipeIndexStep` runs on the real clock because the library bounds a step by `debugprofilestop`; under
the budgets' deterministic clock (0.05 ms a read) the whole build passed as one step. In game a step is
held to 5 ms by that clock, apart from one builder part (at most 250 recipes, some 0.6 ms offline), which
cannot yield.

### The first blocks' evidence (FU-IS-STUT2, 2026-12-23)

The owner's capture after a `/reload` (WoW Forever, 2026-12-23; ForeverDB and Full loaded by another
addon at idle, Pawn, Auctionator and TomTom loaded; `/sm diagnostics` run first, so the recipe index was
already built): `creature hover 5858: 21.9 ms (facts(cold) 18.4, lines 2.4, paint 1.1) heap +2.5 MB
drops=857`, then `first creature block: the next frame began 351 ms after the hover returned` and
`long frame: 350 ms (last Search Master work: creature hover 5858 (22 ms), 367 ms before the frame ended,
heap +0.2 MB)`. Later hovers of the same creature took 0.7-1.4 ms; a cold hover of a creature with no
drops 1.2 ms and no long frame. So the stutter felt is mainly that 350 ms frame after the first creature
hover, not the hover's own 22 ms (whose `facts(cold)` 18.4 ms for an 857-drop creature is within the
50 ms first-open budget, though over the 16 ms frame budget a later hover is held to; it is paid once
per creature a session).

Between the hover's return and the next frame Search Master runs two one-shot timers on the next frame:
the first block's `afterFirst` (one clock read and its line) and, after a cold hover, one collector step
(`collectgarbage("step", 256)`, `GC_STEP_KB`). Nothing else: no OnUpdate, no stepper, no item request
(the capture's `0 asks`); the hung icons' frames and textures and the block's lines are made inside the
hover (its `Show and layout 1.1 ms`), though the client resolves their fonts and draws them in its own
next frame. Offline, on a 323 MB live heap of small tables with a weak table and writes into old tables
(Lua 5.1.5, 3,000 frames of 0.2 MB of garbage each): one `step(256)` averaged 0.19 ms, exceeded 1 ms in
90 frames and 10 ms in 9, and reached 22.5 ms when it landed on the large array; without the explicit
step the collector's own allocation-paced steps reached 37.3 ms in the same loop. That is tens of ms
(some 100 ms at the four-to-five-times in-game factor), never hundreds, and the collector pays the same
work without it, so `gcStep` is not shown to be the 350 ms and stays as it is (no FU-IS-STUT4).

The new lines settle it in the next capture (`docs/debug.md`, "Timing lines"): `first creature block:
the next frames <ms>, <ms> ms (Search Master work meanwhile: …)` gives that frame's length with every piece
of Search Master work in it, and `gc step after a cold creature hover: <ms> ms, heap <+/-MB>` the step's
own cost (a long-frame line after it names `gc step (<ms> ms)`). A 350 ms frame whose work list holds
only a small `gc step` is the client's first layout of the block (a font face or size it rasterizes for
the first time: the capture's `tip icon room: … now asking 28` moved the icon room's font size) or
another addon's tooltip hook. The item hover gets the same treatment (`item hover <id>` and `first item
block: the next frames`), with whether the recipe index was ready and whether the hover took the lazy gear
snapshot. Every line is behind debug logging (`NS.Timing.Start`/`Clock`/`TraceFrames` answer nil while
off, and the watch's OnUpdate runs only while on); no perf ceiling moved.

### No item load per drop in a creature's facts (FU-IS-FLOOD, 2026-12-23)

Proven in game on WoW Forever with a per-frame probe (2026-12-23): the first hover of creature 5854
(some 750 drops) fired `GET_ITEM_INFO_RECEIVED` some 750 times in one frame. EllesmereUIBlizzardSkin
(558 ms) and ItemTree (138 ms) handle each one, so the hover made a 300-400 ms hitch while Search Master's
own CPU was 17 ms. The cause: the cold facts read `C_Item.GetItemInfo` for every drop (its sell price for
the worth per kill, `sellOf` in `modules/NPCSearchModel.lua`), and on Forever a `GetItemInfo` on an item
the client has not loaded makes the client load it and fire the event. The debug line's `first block:
item info 12 reads 0 asks` counted only the block's own lines, which is why it was missed.

Now nothing on a creature's path makes the client load an item to judge it. `NS.Compat.LoadedItemInfo`
answers the client's item info only for an item already loaded, asked through
`C_Item.IsItemDataCachedByID` (`NS.Compat.ItemLoaded`; guarded, since whether WoW Forever 1.60 has it is
unconfirmed, though Ketho's forever API set lists it). The cold facts' per-drop worth reads it, so an
unloaded drop prices from ForeverDB's `iprice` sell, which is the same number in practice and was
already the fallback (a cold `GetItemInfo` answered nothing until the load arrived). Still need's
`collect` reads it, so an unloaded drop answers false, unkept, as before. `NS.Compat.ItemCached`, the
badges' check, answers false for an unloaded item without a `GetItemInfo`, so a hover's badge stays
pending as before and the window's badge pass still asks with `RequestItem`, as it always has. Without
the API, the facts read the client for no drop (every drop's worth from `iprice`, with no client bind
type or stack size for the auction judge), and the client is read only for what the block draws: its
badges' rows and Still need's scan of at most `STILL_NEED_SCAN` (12) collectibles. The item tooltip and
the window's own asks are unchanged.

Offline: `tests/perf.lua` gains `npcFactsFlood`, which marks the 620-drop creature's every drop unloaded
and fails the run if its cold facts make any `GetItemInfo` on one (0 after, 620 before). The many-drops
window scenarios give the mock `IsItemDataCachedByID` (every drop cached there), so their figures stay
as they were (`npcWindowShowMany` 492,033 net, `npcWindowShowWorld` 133,300); without it the facts read
no client info, which allocates less gross (a fresh world show 1,420,740 bytes against 1,870,788) but
moved the collector's pace past the net ceilings. In `tests/perf_budgets.lua` (no API in its mock)
`npcHoverCold` fell from 852,837 to 706,021 bytes; no ceiling moved.

### The gear snapshot stays lazy (FU-IS-STUT3, not built, 2026-12-23)

The verdict's gear snapshot is read on the first gear item judged (`StandUp{ lazy = true }`,
LibKa0s#108: the first read waits for the first hover or window ask, as ForeverDB's load does, and is
quiet). Measured offline over 16 worn items and 16 bag items: `NS.VerdictEngine:Snapshot()` alone, cold,
1.38-1.58 ms and 161,920 bytes, 522 client calls (96 `C_TooltipInfo.GetHyperlink`, 96 `C_Item.GetItemInfo`);
the first gear item hover with it 2.1-3.4 ms and 352,912 bytes (565 calls), 1.0-1.3 ms and 188,747 bytes
once the snapshot was taken. A read at idle would be one unstepped call above the 5 ms step budget in game
(1.4-1.6 ms offline is past 5 ms / 4, and a real character carries more bag items and real tooltip scans),
so it was not built: the owner did not approve it, and it needs `ReadGear` stepped in LibKa0s first.

### Large loads on the scheduler (PL-R-ItemSearch SCHED+NOSTACK, 2026-12-20, performance-§14)

Search Master no longer loads ForeverDB or ForeverDB_Full itself. `IS.Schedule` hands LibKa0s-ForeverDB-1.0's
load scheduler a wish at the stand-up (`ScheduleLoad{ host, moment = "idle" }` while the tooltip block
or the window is on, else `"never"`; Full `"use"` under Load ForeverDB (Full): Window, else `"never"`),
and `IS.Ask` turns a hover, a key or a window open into a `RequestLoad`. The scheduler loads the base
5 s after login when the player is idle and out of combat, once a session and shared with every other
addon reading it; an ask before that loads on the next frame, never in the asking frame; combat waits
for its end, and the load never shares the regen frame. Its `onDone` arrives a frame after the load, and
Search Master's after-load work (Full asked for an open window, the creature stepper armed, the window
repainted from its partial "loading" state, the item-name index warm) runs in that frame or later, never
in a load's. Full loads in a frame of its own after the base's, and its repaint runs a frame after that.

| Frame | Before | After |
|---|---|---|
| The window's first open | the base load inside the open: some 500-530 ms, +110-130 MB (owner capture), `fdbLoads` 1 | the frame, its chrome and its partial state: 10.8 ms offline, `fdbLoads` 0 |
| The frame after the first open | the item -> quests index and Full's load (some 780-840 ms, +210 MB) with its repaint | the scheduler's base load alone (`isLoadFrame1`, `fdbLoads` 1), then the after-load frame (`isLandedFrame`, 0.2 ms, 0 loads), then Full alone (`isFullLoadFrame`, `fdbLoads` 1) |
| Login | nothing (first use only) | the base 5 s after the loading screen, idle and out of combat, once a session (shared) |
| A first item hover | the deferred base load the next frame (Search Master's own `LoadAddOn`) | the same frame for the scheduler's load (`tipHoverLoadFrame`, `fdbLoads` 1), usually long since loaded at idle |

`/sm diagnostics` prints the scheduler's line (`ForeverDB load: moment=idle (1 host); base N ms +M MB (via)`),
and with debug logging on each load the library made writes a `[TIMING]` line with its time, heap and
moment (`IS.TimeLoad`). `npcBadgeFill`'s API ceiling moved from 7460 to 7694: the badge pass's frame
check (`IS.LoadedThisFrame`) now also reads the Stepper's `FrameFree`, one `GetTime` a step.

*Closed 2026-12-22 (LibKa0s v1.138.0, LibKa0s#156; IR-RV-ItemSearch and IR-IS-W2): `itemNames` is
the first index of the library's stepped build (`PrepareIndexesStep`, at most 5 ms a step), so no frame
builds it whole; a search typed before it is ready shows "Indexing..." and runs again when
`IndexReady("itemNames")` answers true. `IS.WarmNames` still runs its one `SearchItems` in a frame of
its own after the load, which over a built index is an ordinary search.*
**Deviation: the item-name index** (the library steps it from LibKa0s v1.138.0, see *The LibKa0s v1.138.0
re-vendor*; this paragraph stands until IR-IS-W2 retires `IS.WarmNames`). SearchItems' name index (LibKa0s-ForeverDB-1.0's `nameIndexFor`, one
pass over every item name plus a sort) has no stepped form, and Search Master cannot step a library build.
It now runs in a frame of its own, idle after the load, once the creature indexes' stepper is done, out
of combat and never in a load's frame (`IS.WarmNames`), so no search pays for it. Over the 30,000
invented names it is some 45 ms offline, over the 16 ms frame budget, and it stays unmeasured in
`tests/perf_budgets.lua` (the runner has no expected-over mark). The fix is the library's stepped index
order (the audit's X-4); until then this frame is the one known budget breach. The item -> quests
index is built stepped in `PrepareIndexesStep`'s order.

## Capture

`/sm perf` prints the workflow. A capture holds the latch's `perf` hold: the addon stands down
through the same teardown as `disabled`, with no `/reload`, and feature verbs answer "Not available
during a performance capture." until it ends.

## Budget

Nothing polls per frame, apart from the creature indexes' stepper while a build is in progress: one
5 ms step a frame, and none once the build ends (some 28 frames over the base, some 165 over Full; see
*The stepped creature index build*), and nothing at all after that until ForeverDB_Full comes in. The
window's badge pass is the other: after a creature with drops not yet badged is shown, it works out the
badges of the rows in view at an average of at most 5 ms a frame, and only while the Drops tab is sorted
by Badge the rest at about half the real time, at most 5 ms a frame unless one badge alone costs more
(see *The Badge sort's fill on the real time*). It stops when they are in, the window hides or
shows another subject, or another tab shows (see *Virtual rows and the badges in view*). The tooltip block runs on an item hover only, and a warm hover is
served by the per-item cache, the badge's memo and the lines cache; the window draws only while it is
open; ForeverDB (some 12 MB on disk, some 110-130 MB of Lua heap measured offline) loads once a session
through LibKa0s's shared load scheduler: idle 5 s after login, or the frame after a hover's, key's or
window open's ask, out of combat either way (see *Large loads on the scheduler*). ForeverDB_Full (some
80 MB on disk, some 210 MB of heap) loads only after the window's first open of a session, in a frame of
its own; the verdict engine rebuilds your gear at most once each 0.5 s. In-game captures live in
[perf-analysis/README.md](perf-analysis/README.md). The first, `20261210-122253` (WoW Forever), fired
no bucket: no item was hovered and the window was not opened, so the hover and window costs are still
unmeasured in game.
