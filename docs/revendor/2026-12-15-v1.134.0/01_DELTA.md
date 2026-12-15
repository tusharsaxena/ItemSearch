Delta: LibKa0s v1.133.0 -> v1.134.0

The payload is the LibKa0s tag `v1.134.0` (annotated tag `e977ef52`, commit `a7d4b3a8`), a **local** tag cut on
the library's run branch `feat/2026-12-15-fade-fold-marker` and not yet pushed. It is taken with
`git -C ../LibKa0s archive v1.134.0 LibKa0s testkit tools`, never the working tree. This is the Item Search
re-vendor of the fade and folded-marker rollout (Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/`,
milestone M2, item FF-1, branch `feat/2026-12-15-fade-fold-marker`). No owner is present and no adoption
interview is held: the run's plan (calls C1-C8) and its host brief (`plan-data/api-brief.md`) decide. Written
before the copy.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-14-v1.133.0`, states base v1.132.0 on line 1, and the commit that
vendored v1.133.0 (`bd66f12`, RV133-IS) has a parent `CLAUDE.md` naming v1.132.0. It agrees; no correction
is owed.

## Base (3a) and actual version (3b)

- `CLAUDE.md:46`: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.133.0 (MIT).`
- `git log -1 -- libs/LibKa0s tests/_kit` -> `bd66f12` (RV133-IS), whose `CLAUDE.md` names v1.133.0.
- `diff -rq --strip-trailing-cr` of the v1.133.0 archive against `libs/LibKa0s` and `tests/_kit`, the
  undeclared `media/sounds` pack aside, prints nothing: the payload is v1.133.0's. Base: **v1.133.0**.

## What arrived

`git -C ../LibKa0s log --oneline v1.133.0..v1.134.0`: LK-FOLD `dad7f028` (the fold's mode marker), LK-FADE
`0605e005` (the window fade, LibKa0s#98), LK-REV `c3d7a6a8` (review fixes to the fader), LK-REL `fda63234`,
`c80e28ef`, `a7d4b3a8` (the release, its gate and record), plus the v1.133.0 merge. `git diff --stat v1.133.0
v1.134.0 -- LibKa0s testkit tools`: 15 files, one added (`LibKa0s/WidgetsFade.lua`, loaded by `LibKa0s.xml`
after `WidgetsFramePick.lua`). No payload file removed, no major new, no `NEEDS_*` floor raised.

## Per-file minors that moved (3c)

| File | Old | New |
|---|---|---|
| `WidgetsFade.lua` | (new) | `FADE_MINOR = 1` |
| `WidgetsHeader.lua` | `HEADER_MINOR = 5` | 6 |
| `WidgetsCopyWindow.lua` | `COPY_MINOR = 8` | 9 |
| `OptionsAppearance.lua` | `APPEARANCE_MINOR = 8` | 9 |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 13` | 14 |
| `DebugLog.lua` | 24 | 25 |
| `ExportWindow.lua` | `WINDOW_MINOR = 1` | 2 |
| `PerfPanel.lua` | `PANEL_MINOR = 14` | 15 |
| `SimPanelRender.lua` | `RENDER_MINOR = 7` | 8 |
| `IconBrowser.lua` | `BROWSER_MINOR = 4` | 5 |
| `WaypointArrow.lua` | 4 | 5 |

Command: 3c's loop over the tag's `LibKa0s.xml`, printing only the files whose constant moved. No file is
behind: no cross-major skew.

## Consumption map (3e)

Item Search looks up, among others, `LibKa0s-Widgets-1.0` (`core/WidgetsSetup.lua:8`, `settings/ItemSearchPage.lua:43`),
`LibKa0s-Options-1.0` (`settings/OptionsSetup.lua:16`), `LibKa0s-DebugLog-1.0` (`core/DebugLogSetup.lua:8`),
`LibKa0s-Perf-1.0` (`core/PerfSetup.lua:17`), `LibKa0s-IconBrowser-1.0` (`core/IconBrowserSetup.lua:17`) and
`LibKa0s-WaypointArrow-1.0` (`modules/ItemSearchWaypoint.lua:34`). Every moved major is consumed. Item Search
ships no simulator (`settings/General.lua`, Master controls), so the sim step panel never opens here.

## Kit revision and pairing (3f)

`Kit.VERSION` 75 -> **76** (`testkit/framework.lua:20`): `mock_base.lua` sets `LIBKA0S_FADE_MODE = "instant"`.
The kit moves with the library in one commit.

## Re-pins owed

`grep -rn 'KIT_VERSION\|MODULES\|Kit.VERSION\|HEADER_MINOR' tests --include='*.lua'` outside `_kit` prints
nothing: no suite here pins a moved minor or the kit revision. Nothing to re-pin.

## Contract delta (3g)

- **Library windows' `IsShown` is logical** (DebugLog 25 `D:IsShown()`, WaypointArrow 5 `arrow:IsShown()`,
  PerfPanel 15 `IsPanelShown`): false from the start of a fade-out. Host reads checked:
  `grep -rn 'IsShown' modules core settings` finds no Item Search site that reads a library window's
  `IsShown` right after hiding it (`modules/Diagnostics.lua:25` reads the Item Search window's own, through
  `NS.Window.IsShown`). Under the kit's instant mode every suite is unchanged.
- **Every show of a routed frame must go through the fader** (WidgetsFade minor 1 header): binding on the
  Item Search window once FF-2 routes it, not before. Library windows route themselves.
- **Blockers:** none.

## Unrecorded vendored tags (3h)

Every vendored tag since the horizon has a bundle (v1.133.0 at `2026-12-14-v1.133.0`). No span bundle.

## The icon declaration (3i)

`CLAUDE.md:47` `LibKa0s icons: all (icon browser).` (IS-7's heading-icon browser) is kept. `all` covers every
library-drawn mark. The tag's `tools/prune-icons.lua` keeps every icon and removes only the undeclared
`media/sounds/callout` pack (no `LibKa0s sounds:` line). README credits unchanged (all three sets ship).

## Tests that assume the whole icon folder (3j)

None new: the suites' icon reads are the declared catalog's, unchanged since v1.133.0.
