# Analysis — 20261210-122253

- **Addon:** ItemSearch 0.1.0 (record schema 2, client interface 16001 — WoW Forever)
- **Record validated:** dump `addon` = `ItemSearch`, the repository this bundle sits in; dump
  `version` = `0.1.0`, matching `ItemSearch.toc:7` (`## Version: 0.1.0`); dump `schema` = 2, matching
  the vendored `libs/LibKa0s/Perf.lua:54` (`lib.SCHEMA = 2`); dump `interface` 16001 matches the TOC's
  `## Interface: 16001` (`ItemSearch.toc:1`), a Forever-only addon. Both arms have frames (9429 and
  6272), so the delta was computed rather than zeroed. Every rounded figure in
  [`report.md`](report.md) reconciles with the four-decimal figure in [`dump.json`](dump.json): 45.9980 s
  → 46.0, 204.9872 → 205.0, 4.8784 → 4.88, 167.9250 → 167.9, −1.0767 → −1.08; 37.3500 → 37.4 and
  5.9550 → 5.96 sit exactly on the half, and the report's rounding up is consistent with the
  unrounded values lying at or just above it. Each arm's `msPerFrame` is its `seconds × 1000 /
  frames` and its `avgFps` is `frames / seconds`. Nothing failed.
- **Captured:** 2026-12-10 12:22 local (the record's `timestamp`, which is when the run finished),
  label `2026-12-10 12:20`
- **Who / where:** Traxex (realm blank in the record), level 48 Hunter (spec recorded as `Hunter`) ·
  Desolace (no subzone) · solo
- **Delta:** −1.08 ms/frame — **backwards** (the suspended arm was slower), so the environment
  moved; with no bucket time at all, nothing in it is attributable to the addon
- **Previous capture:** none — this is the first

## Headline

The first in-game capture of Item Search. **No bucket fired**: the record's `buckets` is `{}`
([`dump.json`](dump.json)), so not one bracketed line of the addon ran inside either recorded window,
and the accounted cost is **0 ms per second of combat**. That is a statement about what the run
exercised, not a clean bill of health: the addon's combat-time cost is an item tooltip being hovered
or the window being repainted, and the run did neither (post-run diagnostics, below). The frame-time
delta, −1.08 ms/frame, is backwards-signed and reads as the environment moving between pulls. The
actionable result is the protocol: the next capture has to hover items and use the window during
arm A.

## The arms

Both figures come from [`dump.json`](dump.json)'s `fps` block; the rounded forms are in
[`report.md`](report.md).

| Arm | Seconds | Frames | Avg fps | ms/frame |
|---|---|---|---|---|
| active (addon running) | 45.9980 | 9429 | 204.9872 | 4.8784 |
| suspended (addon inert) | 37.3500 | 6272 | 167.9250 | 5.9550 |
| **delta** (active − suspended) | +8.648 | +3157 | +37.062 | **−1.0767** |

The delta is backwards: the arm with the addon **suspended** ran 1.08 ms/frame slower than the arm
with it running. Suspend can only remove work, so a slower suspended arm is the `performance-§7` tell
that the fight changed between the arms, and it is not a speed-up. The magnitude would clear the
~0.5 ms/frame line on paper, but that line is not calibrated here: the ±0.3 ms/frame run-to-run floor
was measured on 60–80 s arms, and these ran 46.0 s and 37.4 s (about 30–40 s is what a Forever
capture allows), so the floor on these arms is wider by an amount no capture has measured. And there
is nothing for the delta to measure: the buckets account for 0 ms of Lua in arm A, and with the
window closed the addon draws nothing that suspend could hide. The arms differ by 8.648 s (B 18.8%
shorter than A) and ran 14 s apart.

## The buckets — what the addon actually cost

Every figure from [`dump.json`](dump.json)'s `buckets`; `ms/s` is `totalMs` over the **active** arm's
45.9980 s, as [`report.md`](report.md) computes it. Buckets nest — **do not sum the column**.

| Bucket | Calls | Total ms | ms/s | Max ms | Parent |
|---|---|---|---|---|---|
| `windowRender` | — | — | — | — | none declared — a root (`core/PerfSetup.lua:42`); **absent: never fired** |
| `tooltipBlock` | — | — | — | — | none declared — a root (`core/PerfSetup.lua:43`); **absent: never fired** |
| `gear.rebuild` | — | — | — | — | declares `within: tooltipBlock` (`core/PerfSetup.lua:44`); **absent**, so the nesting is neither observed nor contradicted |
| `evaluate` | — | — | — | — | declares `within: tooltipBlock` (`core/PerfSetup.lua:45`); **absent**, likewise |

**Total accounted cost: 0 ms per second of combat.** Both roots (`windowRender`, `tooltipBlock`) are
absent, so the sum over roots is 0 and there is no nested child to double-count. The report shows
this the only way it can: the bucket header with no row under it and no `(buckets nest: …)` footer,
because the library prints that footer only when a recorded bucket nests
(`libs/LibKa0s/Perf.lua:303-319`).

No per-call ratio exists: every ratio would divide by zero calls.

**Nesting, declared against observed.** The descriptor declares `gear.rebuild` and `evaluate` inside
`tooltipBlock`, and `docs/performance.md` says they also run inside `windowRender` (the verdict panel)
and at top level (a gear event), so a capture that exercises them is expected to report them
`observedMixed`. When it does, their totals cannot simply be credited to `tooltipBlock`: the roots'
sum will then *under*-count the accounted cost by whatever ran at top level. None of that arises in
this record, because nothing ran. The declared containment stays an unverified claim.

### Why each bucket is absent

The brackets record only while `P.on` is true, which the library sets on the recorded window's open
and clears on its close (`libs/LibKa0s/PerfSampler.lua:222-238`), so only in-combat work counts.

- **`tooltipBlock`** brackets the block Item Search adds to an **item** tooltip: `IST.OnTooltip`
  (`modules/ItemSearchTip.lua:1248-1255`) sets the observed parent and calls the block's `Guard`,
  which times the fill into the bucket (`libs/LibKa0s/TooltipBlock.lua:357-366`). It runs from the
  library's `Item` post call (`modules/ItemSearchTip.lua:1265-1267`), so a mob's unit tooltip does
  not reach it. It fires only when the player hovers an item. Post-run diagnostics (the lead's notes,
  taken at 12:22:54 after the run, not capture output) say no item tooltip was hovered in arm A.
- **`windowRender`** brackets `ISW.Refresh` (`modules/ItemSearchWindow.lua:893-906`), which returns
  before the bracket when the window is not shown (`modules/ItemSearchWindow.lua:897`). Post-run
  diagnostics report `window shown=false`: the window was never opened.
- **`gear.rebuild`** is noted from the verdict engine's `RefreshGear`
  (`libs/LibKa0s/VerdictGear.lua:308-314`). Item Search stands the engine up lazily
  (`core/VerdictSetup.lua:140`), so the first gear read waits for the first hover or window ask, and
  neither happened. In combat a `BAG_UPDATE_DELAYED` arms nothing (`libs/LibKa0s/VerdictGear.lua:348-353`,
  with `deferWhile` = combat lockdown at `core/VerdictSetup.lua:113`); it is held for the next
  `PLAYER_REGEN_ENABLED`, which falls after the window closes. Only an equipment or spec change
  inside combat would have rebuilt at top level, and none did.
- **`evaluate`** is the engine judging one item (`libs/LibKa0s/VerdictGear.lua:443-457`). It is asked
  for by the hover and by the window's verdict panel, and the run asked for neither.

What the addon does in combat **outside** a bracket is small and was not measured by any bucket:
the shared `PLAYER_REGEN_DISABLED` dispatch, whose `OnEnterCombat` returns at once unless test mode is
on (`core/ItemSearch.lua:22`, `:119-120`), and `ISW.Refresh`'s early return while the window is closed.
Neither is a credible source of a 1 ms/frame difference.

## What the capture did not hold constant

From the context block and run log in [`report.md`](report.md):

- **Arm length.** A ran 45.998 s, B ran 37.350 s, 18.8% shorter. Both are short of the 60–80 s the
  resolution floor was measured on.
- **The pulls.** Nothing ties the two arms to the same mob. A 14 s gap separates them (`Experiment A
  ENDED` 12:21:49, `Experiment B RECORDING` 12:22:03), with the suspend landing at 12:21:51. The two
  arms' frame rates differ by 37 fps (205.0 against 167.9), which is the size of thing a different
  pull, camera angle or spell set does, and it points the wrong way for an addon cost.
- **No `/reload` and no zone change.** One `run started` banner and no world transition in the log.
  The `where:` line is taken once, at 12:20:56, so arm B's zone is inferred from the absence of a
  transition.
- **Solo, open world, both arms.** Desolace is a quiet zone, which is what `performance-§7` asks for.
- **Not a clean arm.** Post-run diagnostics report Auctionator and TomTom loaded (Item Search's
  optional integrations), so this was not the "addon plus stock UI" arm `performance-§7` puts first.
  The addon set was the same in both arms, which is the condition for comparing them.
- **The suspend is clean in the log.** `addon SUSPENDED — inert` before arm B armed and `addon
  RESUMED — events and frames restored` before the save, as `performance-§6` requires. A capture holds
  the lifecycle's `perf` latch, the same teardown as disabling the addon (`core/PerfSetup.lua:54-55`),
  which unhooks the item tooltip post call (`modules/ItemSearchTip.lua:1274-1278`). `dump.json` carries
  one aggregate `buckets` object for the whole run; here it is empty, so neither arm contributed.
- **Debug logging was off during the run.** The run's lines are all `[Perf]`; per the lead's notes,
  debug was turned on at 12:22:54, after the report.

## What moved

First capture — nothing to diff against. There is no earlier bundle in this store, and every figure
above is a baseline reading. It is a thin baseline: the arms' frame times describe the client and the
fights, and the buckets, the part that describes the addon, are empty.

## Actions

1. **Retake with item tooltips hovered during arm A.** Hover bag items, a quest reward or loot while in
   combat so `tooltipBlock` fires. Make the first hover of the session one of them (after a `/reload`,
   before any hover out of combat), so the lazy first gear read (`gear.rebuild`) and a cold `evaluate`
   happen inside the hover's bracket and the report can show their nesting observed. Until then the
   store has no in-game figure for the addon's main combat path. **New here.**
2. **Exercise the window in a recorded arm.** Open `/is` during arm A (or in a separate capture), type
   a search and select rows, so `windowRender` fires and `evaluate` runs inside it through the verdict
   panel. That is the run that should produce the `observedMixed` reading `docs/performance.md`
   predicts, and it settles how the roots' sum bounds the cost. **New here.**
3. **Read nothing into this delta.** −1.08 ms/frame is backwards-signed, on arms shorter than the floor's
   calibration, with zero bucket time. It is the environment. No code change follows from it. **New
   here.**
4. **Optional, library-side: say so when no bucket fired.** The report prints a bucket header with
   nothing under it, which a reader holding only `report.md` could take for a truncated paste. A line
   such as "(no bucket fired)" from `libs/LibKa0s/Perf.lua`'s report would make the empty result
   explicit. That belongs in a LibKa0s issue, not in this addon. **New here.**
