Delta: LibKa0s v1.120.0 -> v1.124.0

The payload is the LibKa0s tag `v1.124.0` (merge `d77d4858`, "v1.124.0, LibKa0s-Feed-1.0 key 3.5.4.1.2.1,
OptionsTabs 18"), taken with `git -C ../LibKa0s archive v1.124.0 LibKa0s testkit tools`. This is item
`RV124-IS` of the collection run `Ka0sAddonsCommonTasks/docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/`
(milestone M1). The run settled candidates and adoptions upfront with the owner. They are milestone M2,
which adds `02_CANDIDATES.md` to `04_EXECUTION_PLAN.md` to this bundle, so this file records the delta
and the blockers only. Written before the copy.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` → line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.120.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` → `c4e6768` ("I1: re-vendor LibKa0s v1.120.0"), and
  `git show c4e6768:CLAUDE.md` names v1.120.0. The two walks agree. `git log c4e6768..HEAD -- CLAUDE.md`
  shows no later roll.
- `diff -rq` of `git -C ../LibKa0s archive v1.120.0 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit`
  prints only the icons the declaration prunes and `media/sounds/callout` (no `LibKa0s sounds:` line, so
  none ship). The kit matches exactly. Base: **v1.120.0**.
- Step 0 pre-flight for this addon: the newest single-tag bundle, `2026-11-28-v1.120.0`, states base
  v1.119.0, and the provenance at `c4e6768^` is v1.119.0. It agrees, so no correction is owed.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.120.0
minors. The line and the bytes agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.120.0..v1.124.0`: 44 commits, four releases (merges `54152400`
v1.121.0 Feed, `ff1a5953` v1.122.0, `53a420fc` v1.123.0 issues #112-#125, `d77d4858` v1.124.0). The
v1.123.0 work: LK-112 kit revision 68 and the TOC-comment path gate, LK-115 `Kit.keybindThroughTab` mock,
LK-117 `Core.PixelSize`, LK-118 Feed `onClose`, LK-125 `shownWhen {all=}`, LK-114 header mark badge,
crop and shown flag, LK-124A Tooltip minor 2, LK-124B the new major TooltipBlock, LK-123
`O.IconChooser` and `IB.Lease`, LK-120 the DragHandle place spec.

`git -C ../LibKa0s diff --stat v1.120.0 v1.124.0 -- LibKa0s testkit` (icons aside): 26 files,
+6033 / -175. New files: `Feed.lua`, `FeedInput.lua`, `FeedModel.lua`, `FeedPreview.lua`, `FeedRow.lua`,
`FeedRowFit.lua`, `OptionsIconChooser.lua`, `TooltipBlock.lua`, `WidgetsDragPlace.lua`,
`testkit/test_toc_paths.lua`, `testkit/toc_paths.lua`. No file is removed.

## Per-file minors that moved (3c)

From the loop over the tag's `LibKa0s.xml` (only rows whose constant changed):

```
CorePixel.lua           PIXEL_MINOR 1 -> 2
Tooltip.lua             "LibKa0s-Tooltip-1.0" 1 -> 2
TooltipBlock.lua        (new) "LibKa0s-TooltipBlock-1.0" 1
Feed.lua                (new) "LibKa0s-Feed-1.0" 3
FeedModel.lua           (new) MODEL_MINOR 5
FeedRow.lua             (new) ROW_MINOR 4
FeedRowFit.lua          (new) FIT_MINOR 1
FeedInput.lua           (new) INPUT_MINOR 2
FeedPreview.lua         (new) PREVIEW_MINOR 1
Widgets.lua             "LibKa0s-Widgets-1.0" 30 -> 31
WidgetsDragHandle.lua   DRAG_MINOR 17 -> 18
WidgetsHeader.lua       HEADER_MINOR 2 -> 3
WidgetsDragPlace.lua    (new) PLACE_MINOR 1
DebugLogDiagnostics.lua DIAG_MINOR 13 -> 15
Options.lua             "LibKa0s-Options-1.0" 38 -> 39
OptionsTabs.lua         TABS_MINOR 17 -> 18
OptionsSwitch.lua       SWITCH_MINOR 1 -> 2
OptionsIconChooser.lua  (new) CHOOSER_MINOR 1
IconBrowser.lua         BROWSER_MINOR 2 -> 3
```

No file is behind, so there is no cross-major skew.

## Both diffs (3d)

Before the copy, content and bytes against the claimed tag are clean apart from the declared-icon prune
and the undeclared sound pack (above). After the copy, `diff -r --strip-trailing-cr` of the extract
against `libs/LibKa0s` and `tests/_kit` must be empty before the prune. The result is in `05_SUMMARY.md`.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'` (outside `libs/` and
`tests/`): Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool,
Schema, Skin, Slash, Tooltip (`modules/RowTooltip.lua:35`), Verdict (`core/Constants.lua:224`,
`core/VerdictSetup.lua:40`, `defaults/Profile.lua:10`), WaypointArrow, Widgets. Core is also looked up in
`modules/ItemSearchTip.lua:941` for the `__PixelSize` read. Feed, TooltipBlock and IconBrowser have no
lookup. TooltipBlock is adopted in M2 (`TB-IS`).

## Kit revision (3f)

`grep -n 'Kit.VERSION'`: extract 68, vendored 67. Both payloads move together in one commit (the pairing
rule: kit revision 11 or later with LibKa0s v1.9.0 or later, satisfied by construction).

## Contract delta (3g)

The majors that moved and that this addon consumes are Core (CorePixel), Tooltip, Widgets (Widgets,
DragHandle, Header, DragPlace), DebugLog (Diagnostics) and Options (Options, Tabs, Switch, IconChooser).
The library states every change in the range as additive (CHANGELOG v1.123.0, *Re-vendor notes
(REL-01)*), and the newest Core, DebugLog and Options documents' `## Compatibility` sections keep the
additive-only rule. `grep -rn '__Attach[A-Za-z]*'` outside `libs/` and `_kit` finds no host-supplied seam,
so no host member's call site can move. Tooltip version 2 (`docs/api/Tooltip/version-2-docs.md`) adds
`PlaceOr`, `FollowGrowth`, `HideFor` and `ShowLines`, and the placers this addon already calls keep their
behavior.

### Blockers

1. **The kit suite entry.** Kit revision 68 adds `tests/_kit/test_toc_paths.lua` (and `toc_paths.lua`), and
   the kit inventory fails a vendored kit suite that `tests/run.lua` does not declare. Fix: add
   `{ name = "test_toc_paths", dir = "tests/_kit/" }` to the suites in `tests/run.lua`. The new gate reads
   the TOC's comment paths; `ItemSearch.toc` names only paths that exist.
2. **Options surface parity.** Options minor 39 attaches five public instance members at `lib:New`
   (`LibKa0s/Options.lua`, `lib.__AttachIconChooser`; `LibKa0s/OptionsIconChooser.lua`): `IconChooser`,
   `IconChooserLease`, `IconChooserStandDown`, `IconChooserStandUp` and `IconChooserIsStoodDown`.
   `tests/test_surface_parity.lua` compares the degraded Helpers stub against the live instance, so the
   case fails with five missing members. No page file reaches them, so they join that case's
   live-renderer-only ignore list.

Not blockers, checked: no suite lists library files or majors by hand (`tests/run.lua`, `tests/loader.lua`
and `tests/perf.lua` load through `Loader.xmlFiles`). No suite pins a moved minor exactly. No addon test
references `Kit.keybindThroughTab`.

## Span (3h)

The walk over the store's horizon (2026-11-28) lists vendored tags v1.119.0 and v1.120.0; the store
records v1.120.0 only. v1.119.0 was vendored at birth (`58e7d55`, the scaffold) and carried by
`2d18b9a` and `d6e0364`, so this run writes the span bundle `docs/revendor/2026-12-01-v1.119.0-v1.119.0/`.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` → line 47, the next non-blank line after the provenance line. Kept
as it stands (28 names). This run's plan does not change it in M1. The adoptions in M2 that draw a new
catalog icon declare it in their own commit. Hand lists have drifted before (KickCD
`tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`), and the owner's in-client smoke
is the backstop for a name the host forgot to declare. No `LibKa0s sounds:` line, so no sound pack ships.

## Tests that assume the whole icon folder (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua'` (kit excluded) →
`tests/test_tip_marks.lua:30`, which opens eight named icons, all declared (`dash`, `ph:lock`,
`ph:arrow-fat-up`, `ph:check-fat`, `ph:hourglass`, `ph:coins`, `ph:gavel`, `ph:trash`). Not a blocker.
