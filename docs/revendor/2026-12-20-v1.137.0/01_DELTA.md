Delta: LibKa0s v1.136.0 -> v1.137.0

Item PL-RV-ItemSearch of Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/` (the M4
re-vendor step, `M4_REVENDOR_STEP.md`). A non-interactive run: no interview, adoption in PL-R-ItemSearch.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-18-v1.136.0/01_DELTA.md` line 1 states `v1.135.0 -> v1.136.0`; the provenance
line before the first v1.136.0 re-vendor (`13cfcc8`, parent `e614ce9`) named v1.135.0:

    for h in $(git log --format=%h -- libs/LibKa0s tests/_kit CLAUDE.md | head -8); do
      echo "$h $(git show $h:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+' | grep -oE 'v[0-9.]+$')"; done

Result: `ok`. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.136.0 (MIT).

Cross-check: the last payload commit is `bd41a8c` (NS-FIX-14: re-vendor LibKa0s v1.136.0), and its
CLAUDE.md names v1.136.0. The payload before this copy matched `git archive v1.136.0` file for file
(`diff -rq`), apart from `media/sounds/`, which the addon never shipped (no `LibKa0s sounds:` line
means none). Base: **v1.136.0**.

    git -C ../LibKa0s log --oneline v1.136.0..v1.137.0        # 27 commits
    git -C ../LibKa0s diff --stat v1.136.0 v1.137.0 -- LibKa0s testkit
    -> 33 files changed, 4222 insertions(+), 385 deletions(-)

The tag is local only (`v1.137.0` at `19be9735`).

## 3b. Actual version

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR ...' libs/LibKa0s/*.lua` before the copy gave the v1.136.0
minors (for example Core 22, ForeverDB 7, Widgets 33, Skin 19). The line and the bytes agreed.

## 3c. Per-file minor delta (files in the tag's LibKa0s.xml that moved)

| File | old | new |
|---|---|---|
| Stepper.lua | (new) | LibKa0s-Stepper-1.0 1 |
| ForeverDB.lua | 7 | 8 |
| ForeverDBCreatures.lua | CREATURES 1 | 2 |
| ForeverDBLoad.lua | (new) | LOAD 1 |
| VerdictScore.lua | SCORE 2 | 3 |
| VerdictGear.lua | GEAR 3 | 4 |
| FeedPreview.lua | PREVIEW 3 | 4 |
| Skin.lua | 19 | 20 |
| Widgets.lua | 33 | 34 |
| WidgetsSearchBox.lua | (new) | SEARCH 1 |
| WidgetsLoading.lua | (new) | LOADING 1 |
| WidgetsVirtualList.lua | (new) | VLIST 1 |
| DebugLog.lua | 25 | 26 |
| DebugLogDiagnostics.lua | DIAG 17 | 18 |
| DebugLogTiming.lua | (new) | TIMING 1 |
| Options.lua | 41 | 42 |
| OptionsTabbed.lua | TABBED 3 | 4 |
| OptionsScroll.lua | SCROLL 13 | 14 |
| OptionsSkinPicker.lua | PICKER 14 | 15 |
| OptionsSkinPickerQueue.lua | QUEUE 3 | 4 |
| OptionsMedia.lua | MEDIA 5 | 6 |
| IconBrowserSources.lua | LibKa0s-IconBrowser-1.0 1 | 2 |
| IconBrowser.lua | BROWSER 5 | 6 |

Every other file is at its v1.136.0 minor. No cross-major skew: the addon carried every v1.136.0 file.

## 3d. Diffs

After the copy, before the prune:

    diff -r --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s   -> empty
    diff -r --strip-trailing-cr <scratch>/testkit tests/_kit     -> empty
    diff -rq <scratch>/LibKa0s libs/LibKa0s                      -> empty

No `Only in libs/LibKa0s` line: no file was removed upstream. After the prune the only difference is
`media/sounds/` (no sounds line, so none).

## 3e. Consumption map

    grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' core modules settings defaults

Bus, Compat, Core, DebugLog, Env, ForeverDB, IconBrowser, Launcher, Lifecycle, Media, Perf, Pool,
Recipes, Skin, Verdict, Widgets, Options, Schema, Slash, Tooltip, TooltipBlock, WaypointArrow. The new
major `LibKa0s-Stepper-1.0` has no lookup (candidate C1).

## 3f. Kit revision

    grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua
    -> 78 (tag), 77 (addon)

Both payloads move together in one commit (the pairing rule: both are copied whole).

## 3g. Contract delta (moved majors this addon looks up)

Sources: the tag's `CHANGELOG.md` v1.137.0 block (its "What a consumer owes" lines) and
`docs/api/ForeverDB/version-8.2.1-docs.md`, `docs/api/DebugLog/version-26.18.2.6.1-docs.md`.

### Blockers (fixed in the re-vendor commit)

1. **The surface-parity stubs.** `Kit.assertSurfaceParity` compares each library-absent stub with the
   live surface by name, so three cases went red on the copy:
   - DebugLog: `CancelReport` (DebugLog 26; the doc's line 74, "a no-op answering 0"), `OpenTimer`,
     `TimingNote`, `TimingSection`, `Timings`, `WatchLongFrames` (DebugLogTiming 1). Added to
     `core/DebugLogSetup.lua`'s stand-in.
   - ForeverDB: `LOAD_DELAY`, `ScheduleLoad`, `RequestLoad`, `LoadMoment`, `LoadStats`, `LoadLine`
     (ForeverDBLoad 1; the doc's member table, lines 115-127). Added to `core/ForeverDBSetup.lua`'s
     stand-in, answering `false, "missing"` for a wish or an ask, `"use"`/`"never"` for the moment and
     the "nothing asked, nothing loaded" line.
   - Options: `ViewSwitch` and `ForgetTabs` (OptionsTabbed 4). Added to `settings/OptionsSetup.lua`'s
     degraded helpers (`ViewSwitch` runs its function, `ForgetTabs` does nothing).
2. **The kit's new suite.** `{ name = "test_foreverdb_loads", dir = "tests/_kit/" }` joins
   `tests/run.lua` (the changelog's ForeverDB load-check line: the suite inventory needs it). It passes:
   Item Search loads ForeverDB only through the library.
3. **The scheduler's shared frame.** `ForeverDBLoad.lua` makes one library-owned frame at file load that
   waits on `PLAYER_ENTERING_WORLD` and lets it go once fired. `tests/test_disabled.lua` (cases 2-3 and
   4b) counted it as a registration surviving the stand-down. The client fires the event once, so the
   suite's `bringUp` now fires it on that frame, as it already fires the Skin library's EllesmereUI
   retry frame's `PLAYER_LOGIN`. No addon code moved.
4. **A perf ceiling.** `tests/perf.lua`'s `itemSearchTipCold` measured 26489.4-26489.6 bytes a hover
   against its 26196 ceiling (master measured 26172.2). In a scratch copy the new payload with the
   v1.136.0 ForeverDB files put back measured 26169.6, so the +317 is ForeverDB minor 8's `vendorInfo`
   rows (`vlim` read, `stack` and `restock` added; LibKa0s#146). The ceiling moves to 26514, with its
   reason in the perf.lua comment block and `docs/performance.md`.

### Contract changes that needed no edit here

- **`W.SearchBox` debounces `onChange`** (WidgetsSearchBox 1, 0.15 s after the last key; Enter, the
  clear mark, `SetText` and focus loss flush). Item Search's one search box
  (`modules/ItemSearchWindow.lua:455`, through `core/WidgetsSetup.lua:78`) feeds `ISW.SetQuery`. No suite
  typed and asserted at once, so nothing went red and no test was changed.
- **`Skin:Repaint` paints only shown frames** (Skin 20; hidden frames paint on show, `PaintPending` to
  force). The kit's skin-switch cases (Item Search window, test mode, Wowhead window, debug console)
  pass with the Scope on and ignored.
- **ForeverDB 8's `vendorInfo.limited`** now comes from `vlim` alone. Item Search reads vendors through
  `ItemVendors` and `ItemSources` for who sells an item, so nothing it shows moves (the changelog says
  so for Item Search by name).
- **VerdictGear 4 / VerdictScore 3** keep a scorer's value for `Gear.SCORER_TTL` on one snapshot. No
  suite changes a stand-in Pawn value between judgements; none moved.

## 3h. Unrecorded tags

Every tag in the provenance history since the store's first bundle has a bundle. Nothing to back-fill.

## 3i. The icon declaration

    grep -n 'LibKa0s icons:' CLAUDE.md
    -> 48: LibKa0s icons: all (icon browser).

Kept as it stands: it is the next line under the provenance line, and the Section icons browser lets
the player choose from the whole catalog. The prune (`lua <scratch>/tools/prune-icons.lua .`) printed
`declares all icons (icon browser); nothing removed` and `sounds none (no LibKa0s sounds: line); kept 0
file(s), removed 362`. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`); with `all` there is no list to drift, and the owner's in-client smoke
stays the backstop.

## 3j. Tests that assume the whole icon folder

    grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'
    -> tests/test_tip_marks.lua:30 (reads the size of named, declared icons)

Not a blocker: every icon ships.
