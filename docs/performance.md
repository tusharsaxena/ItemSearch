# Performance — Ka0s Item Search

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `ItemSearchPerfDB`.

## Buckets

| Bucket | Bracketed in | Measures |
|---|---|---|
| `windowRender` | `modules/ItemSearchWindow.lua` `ISW.Refresh` | one repaint of the window |
| `tooltipBlock` | `modules/ItemSearchTip.lua` `IST.OnTooltip` | the block added to one item tooltip |
| `gear.rebuild` | LibKa0s-Verdict-1.0's gear rebuild (`host.perf`, `core/VerdictSetup.lua`) | your gear snapshot, rebuilt |
| `evaluate` | LibKa0s-Verdict-1.0's judge of one item for you | one verdict |

Each is reached by a real bracket of the gated shape (performance-§2), and `tests/test_perf.lua`
holds every declared bucket to being reached and to noting nothing while capture is off:

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("windowRender", debugprofilestop() - t0) end
```

The offline scenarios are `tests/perf.lua` (outside the gate, performance-§9), recorded in each
automated-test bundle; `windowRenderOff` is the zero-overhead evidence. `itemSearchTipCold` and
`itemSearchTipWarm` are one item hover's post call over the kit's ForeverDB fake: COLD reads the
database again (the item's static facts emptied first), WARM is the hover the cache serves. They
measured 17113 and 6089 bytes an iteration at the move (2026-11-28), where Ka0s Drop Watcher measured
the same hovers at 17248 and 6144 (its ceilings 17500 and 6500). With the block's options refilled in one table
(review F-003, 2026-11-28) they measured 16409 and 5385. The rest of a warm hover is the lines the
block writes (about 4.2 KB) and the item's live facts (about 1.4 KB). The lines cache
(`modules/ItemSearchTipCache.lua`, ItemSearch#4, 2026-11-28; built ahead of the in-game capture, the
owner's call) keeps each tooltip's last lines and paints them again while nothing they read moved:
WARM measured 1368 bytes an iteration after it (5385 before), the item's live facts alone; COLD,
which empties the facts first and so misses the cache, 16409. How often the client refills a held
item's tooltip has no recorded numbers yet: smoke IS-20 passed (ItemSearch#5, 2026-11-28), but its
`tooltipBlock` capture is not recorded in the repo.

`itemSearchTipAsk` (IS-F1.11, audit IS-01) is a hover before ForeverDB has loaded, with the first
hover's ask pending: it writes no block and schedules nothing more, and measured 449 bytes an
iteration (2026-11-28). The load it asks for is the data addon's own cost and is not measured
offline.

## Capture

`/is perf` prints the workflow. A capture holds the latch's `perf` hold: the addon stands down
through the same teardown as `disabled`, with no `/reload`, and feature verbs answer "Not available
during a performance capture." until it ends.

## Budget

Nothing polls per frame. The tooltip block runs on an item hover only, and a warm hover is served by
the per-item cache, the badge's memo and the lines cache; the window draws only while it is open; ForeverDB (some
12 MB on disk) loads once, on first use and never at login (clients-§11): the first item hover asks
and the load runs the next frame, or the window's first open loads it at once, out of combat either
way; the memory it adds is unmeasured until an in-game capture records it. ForeverDB_Full (some 80 MB)
loads only on the window's first open of a session; the verdict engine rebuilds your gear at most once each 0.5 s. In-game captures live in
[perf-analysis/README.md](perf-analysis/README.md); none has been taken.
