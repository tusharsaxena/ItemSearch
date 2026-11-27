# Performance — Ka0s Item Search

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `ItemSearchPerfDB`.

## Buckets

| Bucket | Bracketed in | Measures |
|---|---|---|
| `windowRender` | `modules/Window.lua` `W.Render` | one pass over the window body |

Each is reached by a real bracket of the gated shape (performance-§2), and `tests/test_perf.lua`
holds every declared bucket to being reached and to noting nothing while capture is off:

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("windowRender", debugprofilestop() - t0) end
```

The Item Search port adds its own buckets (the tooltip block, the search, the verdict) as it lands.
The offline scenarios are `tests/perf.lua` (outside the gate, performance-§9), recorded in each
automated-test bundle; `windowRenderOff` is the zero-overhead evidence.

## Capture

`/is perf` prints the workflow. A capture holds the latch's `perf` hold: the addon stands down
through the same teardown as `disabled`, with no `/reload`, and feature verbs answer "Not available
during a performance capture." until it ends.

## Budget

Nothing polls per frame. The scaffold registers one event (`PLAYER_REGEN_DISABLED`) and draws only
when the player opens the window or flips test mode. In-game captures live in
[perf-analysis/README.md](perf-analysis/README.md); none has been taken.
