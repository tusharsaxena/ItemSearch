Delta: LibKa0s v1.124.1 -> v1.129.0

The payload is the LibKa0s tag `v1.129.0` (annotated tag `a47890cf`, commit `1e8cca11`; pushed,
`git -C ../LibKa0s ls-remote --tags origin v1.129.0` prints `refs/tags/v1.129.0`), taken with
`git -C ../LibKa0s archive v1.129.0 LibKa0s testkit tools`, never the working tree. This is item `RV-ItemSearch`
of the collection sweep `Ka0sAddonsCommonTasks/docs/2026-12-08-COLLECTION_SWEEP/` (milestone M6), and it also
settles `IS-37` (ForeverDB minor 5 or later in Item Search's own payload). The run's item register pre-decides the
mandated adoptions (`01_SPEC.md` §6), so `03_DECISIONS.md` records them as decided, with no interview. Written
before the copy.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-02-v1.124.1`, states base v1.124.0 on line 1. The re-vendor commit that
vendored v1.124.1 is `7df790a` ("RV1241-IS: Re-vendor LibKa0s v1.124.1"), and `git show 7df790a^:CLAUDE.md` names
v1.124.0. It agrees, so no correction is owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` -> line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `7df790a`, and `git show 7df790a:CLAUDE.md` names v1.124.1.
  The two walks agree.
- `diff -rq` of `git -C ../LibKa0s archive v1.124.1 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit` prints
  only the undeclared icons and `media/sounds/callout` (no `LibKa0s sounds:` line, so no pack ships). The kit matches
  exactly. Base: **v1.124.1**.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.124.1 minors
(the `old` column below). The line and the bytes agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.124.1..v1.129.0` lists 69 commits over five releases: v1.125.0, v1.126.0
(Feed and WidgetsHeader, for Loot History), v1.127.0 (ForeverDB minor 5, the new `LibKa0s-Recipes-1.0`, kit 69 and
70, for Ka0s TradeCraft), v1.128.0 (the kit's `afterSuite`, the glow keys, kit 71) and v1.129.0 (the sweep's
release: issues #122, #127, #128, #131, #132, #133, the `LIB-*` items, LibKa0s's own findings, kit 72).
`git -C ../LibKa0s diff --stat v1.124.1 v1.129.0 -- LibKa0s testkit` (code and kit only, media aside): 56 files
changed, 3727 insertions, 610 deletions.

## Per-file minors that moved (3c)

The loop over the tag's `LibKa0s/LibKa0s.xml` (the command's 3c), files whose constant changed:

| File | old (v1.124.1) | new (v1.129.0) |
|---|---|---|
| `Core.lua` | `MINOR` 20 | `MINOR` 21 |
| `CorePixel.lua` | `PIXEL_MINOR` 2 | `PIXEL_MINOR` 3 |
| `TooltipBlock.lua` | `MINOR` 1 | `MINOR` 2 |
| `Lifecycle.lua` | `MINOR` 3 | `MINOR` 4 |
| `Bus.lua` | `MINOR` 2 | `MINOR` 3 |
| `Schema.lua` | `MINOR` 3 | `MINOR` 4 |
| `ForeverDB.lua` | `MINOR` 4 | `MINOR` 6 |
| `Recipes.lua` | (new) | `MINOR` 2 |
| `RecipesForever.lua` | (new) | `DATA_MINOR` 1 |
| `GatherNodes.lua` | (new) | `GATHER_MINOR` 1 |
| `Verdict.lua` | `MINOR` 3 | `MINOR` 4 |
| `VerdictSettings.lua` | `SETTINGS_MINOR` 2 | `SETTINGS_MINOR` 3 |
| `Toast.lua` | `MINOR` 4 | `MINOR` 5 |
| `Feed.lua` | `MINOR` 4 | `MINOR` 5 |
| `FeedModel.lua` | `MODEL_MINOR` 6 | `MODEL_MINOR` 8 |
| `FeedRow.lua` | `ROW_MINOR` 5 | `ROW_MINOR` 8 |
| `FeedRowFit.lua` | `FIT_MINOR` 2 | `FIT_MINOR` 3 |
| `FeedPreview.lua` | `PREVIEW_MINOR` 2 | `PREVIEW_MINOR` 3 |
| `CalloutSettings.lua` | `SETTINGS_MINOR` 6 | `SETTINGS_MINOR` 7 |
| `Charts.lua` | `MINOR` 3 | `MINOR` 4 |
| `Skin.lua` | `MINOR` 18 | `MINOR` 19 |
| `SkinAce.lua` | `ACE_MINOR` 9 | `ACE_MINOR` 10 |
| `Widgets.lua` | `MINOR` 31 | `MINOR` 32 |
| `WidgetsDragHandle.lua` | `DRAG_MINOR` 18 | `DRAG_MINOR` 19 |
| `WidgetsCopyWindow.lua` | `COPY_MINOR` 7 | `COPY_MINOR` 8 |
| `WidgetsHeader.lua` | `HEADER_MINOR` 3 | `HEADER_MINOR` 4 |
| `WidgetsDragPlace.lua` | `PLACE_MINOR` 2 | `PLACE_MINOR` 3 |
| `Export.lua` | (new) | `MINOR` 1 |
| `ExportWindow.lua` | (new) | `WINDOW_MINOR` 1 |
| `DebugLog.lua` | `MINOR` 23 | `MINOR` 24 |
| `DebugLogDiagnostics.lua` | `DIAG_MINOR` 15 | `DIAG_MINOR` 17 |
| `DebugLogGates.lua` | `GATES_MINOR` 1 | `GATES_MINOR` 2 |
| `Slash.lua` | `MINOR` 23 | `MINOR` 24 |
| `Launcher.lua` | `MINOR` 11 | `MINOR` 12 |
| `Options.lua` | `MINOR` 39 | `MINOR` 40 |
| `OptionsWidgets.lua` | `WIDGETS_MINOR` 46 | `WIDGETS_MINOR` 47 |
| `OptionsAppearance.lua` | `APPEARANCE_MINOR` 7 | `APPEARANCE_MINOR` 8 |
| `OptionsSkinPickerQueue.lua` | `QUEUE_MINOR` 1 | `QUEUE_MINOR` 2 |
| `OptionsMedia.lua` | `MEDIA_MINOR` 4 | `MEDIA_MINOR` 5 |
| `OptionsIconChooser.lua` | `CHOOSER_MINOR` 1 | `CHOOSER_MINOR` 2 |
| `IconBrowser.lua` | `BROWSER_MINOR` 3 | `BROWSER_MINOR` 4 |
| `IconBrowserLease.lua` | (new) | `LEASE_MINOR` 1 |
| `Perf.lua` | `MINOR` 16 | `MINOR` 17 |
| `Sim.lua` | `MINOR` 6 | `MINOR` 7 |
| `SimPanel.lua` | `SIM_PANEL_MINOR` 11 | `SIM_PANEL_MINOR` 12 |
| `SimPanelRender.lua` | `RENDER_MINOR` 4 | `RENDER_MINOR` 5 |

No file is behind the tag after the copy (no cross-major skew). Five files are new: `Recipes.lua`,
`RecipesForever.lua`, `GatherNodes.lua` (the new `LibKa0s-Recipes-1.0`), `Export.lua` and `ExportWindow.lua` (the new
`LibKa0s-Export-1.0`), plus `IconBrowserLease.lua` (the #128 peel of IconBrowser). `tests/loader.lua` reads
`libs/LibKa0s/LibKa0s.xml`, so the harness loads them with no hand-typed list to extend.

## Both diffs (3d)

Before the copy, against the tag: content differs in every moved file above (the gap is the whole range), plus the
undeclared icons and `media/sounds/callout` the declaration keeps out. No `Only in libs/LibKa0s` file outside
those (nothing removed upstream survives here). After the copy and before the prune, both directions with and
without `--strip-trailing-cr` must be empty; after the prune, only `Only in <scratch>/LibKa0s/media/icons` and
`media/sounds` lines. The results are in `05_SUMMARY.md`.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'`, with every `libs/` and `tests/` path
left out, counts lookup sites of Bus 1, Compat 1, Core 1, DebugLog 1, Env 1, ForeverDB 1, Launcher 1, Lifecycle 1,
Media 1, Options 1, Perf 1, Pool 1, Schema 1, Skin 2, Slash 1, Tooltip 1, TooltipBlock 2, Verdict 3,
WaypointArrow 1 and Widgets 2 (each major is reached through its one `core/*Setup.lua` seam).

Majors in the payload with **no** lookup: `LibKa0s-Recipes-1.0` (new at v1.127.0; the mandated adoption IS-46 /
ISS-IS8), `LibKa0s-Export-1.0` (new at v1.129.0), and the older Callout, Charts, Feed, IconBrowser, Item, Role,
Sim and Toast, which this addon has never consumed and which this range does not change the premise of. The two
new ones feed Step 5.

Correction, written in the same run (RV-ItemSearch, bundle-decisions commit): the first version of this section,
in commit `71210c6`, filtered with `grep -v '/libs/'`, which kept the `libs/...` paths `grep -r .` prints without a
leading `./`, so it counted the library's own internal lookups (Core 56, Skin 39, ...). The figures above are
the addon's own.

## Kit revision (3f)

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua` -> 72 against 68. Both payloads
move in one commit, which satisfies the pairing rule by construction (revision 11 or later with v1.9.0 or later).
New kit members in the range: revision 69 (`mock_foreverdb.lua` gains an ore, 990110, and ForeverDB_Full rows),
70 (`mock_recipes.lua`), 71 (`Kit.run{ afterSuite = }`, case bodies dropped once run), 72 (`Kit.flushNotes`,
`M.__hooks()` / `M.__fireHooks()`, a cheaper `M.__fire`).

## Contract delta (3g)

The majors read are the moved ones this addon looks up: Core, Lifecycle, Bus, Schema, Verdict, Skin, Widgets,
DebugLog, Slash, Launcher, Options, Perf, TooltipBlock and ForeverDB. Each
CHANGELOG block's *What a consumer owes* line (`git -C ../LibKa0s show v1.129.0:CHANGELOG.md`, `## v1.125.0` to
`## v1.129.0`) and the per-major API documents' *What changed* sections were read for surfaces that kept their
shape and changed their behavior:

- **ForeverDB minor 5** (`docs/api/ForeverDB/version-5-docs.md`): while ForeverDB_Full is loaded, `ItemSources`,
  `SkinnedFrom`, `VendorPrice` and `VendorPriceAt` read Full's rows. `vendors` keeps its id form, which is what
  Item Search indexes. Item Search already ran this minor in a session with Ka0s TradeCraft or Loot History (IS-37),
  and IS-38 made its own load notice Full loaded by another addon. Not a blocker; the suite under the kit's
  revision 69 fixture is the check.
- **ForeverDB minor 6** (`docs/api/ForeverDB/version-6-docs.md`): `Available()` answers `false, "combat"` in combat.
  Item Search never asks in combat: `IS.TryLoad` (`modules/ItemSearch.lua`, the `NS.Compat.InCombatLockdown()`
  branch before `NS.ForeverDB.Available()`) defers the load to the combat's end. Not reachable, not a blocker.
- **OptionsWidgets minor 47** (`docs/api/Options/version-40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2-docs.md`,
  *Function tooltips*): a row's `tooltip` may be a function. String tooltips draw byte for byte as before; only an
  adopter's own tests that hard-code `type(row.tooltip) == "string"` move (the ISS-LK133 adoption).
- **TooltipBlock minor 2** (`docs/api/TooltipBlock/version-2-docs.md`): `block:LineFont` reads each font once. No
  member, argument or answer changes (LIB-IS-43, this addon's own finding IS-43).
- **Kit revision 69**: `mock_foreverdb.lua`'s fixture grows (an ore, 990110, and Full rows). A host case that counts
  the fixture's items moves with it; the gate after the copy is the check.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit`
  finds no site, so no host-supplied member's call site can have moved under it.

### Blockers

None found by the reads above. Any red case at the post-copy gate is fixed in the re-vendor commit and named in
`05_SUMMARY.md`.

## Span (3h)

The command's listing (horizon 2026-11-28) gives vendored v1.119.0, v1.120.0, v1.124.0, v1.124.1 and recorded the
same four. `grep -vxF -f recorded.txt vendored.txt` is empty: no span bundle is owed.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 47, the next non-blank line after the provenance line. Kept as is
(28 names). Nothing in the range adds a library-drawn icon on a surface this addon wires (Export's `spreadsheet`
is drawn only for an Export adopter). The prune is the tag's `tools/prune-icons.lua`; no `LibKa0s sounds:` line,
so no voice pack ships. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop for a name the host forgot.

## Tests that assume the whole icon folder (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` -> one site,
`tests/test_tip_marks.lua:30`, which opens only declared names (`dash`, `phosphor/lock`, ...). Not a blocker.
