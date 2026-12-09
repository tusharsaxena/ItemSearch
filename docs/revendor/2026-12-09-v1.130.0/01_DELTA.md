Delta: LibKa0s v1.129.0 -> v1.130.0

The payload is the LibKa0s tag `v1.130.0` (annotated tag `aef8b29e`, commit `b59690cd`; pushed,
`git -C ../LibKa0s ls-remote --tags origin v1.130.0` prints `refs/tags/v1.130.0`), taken with
`git -C ../LibKa0s archive v1.130.0 LibKa0s testkit tools`, never the working tree. This is the
ItemSearch re-vendor of the 2026-12-09 addon polish (Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/`,
P4 follow-up). No owner is present: the run lead's rulings decide the adoption interview (adopt every
candidate `GAPS.md` names for ItemSearch in a consumer list, plus any other whose value clearly beats its
cost; decline the rest with a reason here). Written before the copy.

## Step 0 (this addon)

The roster-wide pre-flight (`/dev-copilot:wow-revendor-libka0s` Step 0, run from this repo's root) prints
`ok` for all 21 addons. For this addon: the newest single-tag bundle, `2026-12-08-v1.129.0`, states base
v1.124.1 on line 1. The re-vendor commit that vendored v1.129.0 is `71210c6` ("RV-ItemSearch + IS-37:
re-vendor LibKa0s v1.129.0"), and `git show 71210c6^:CLAUDE.md` names v1.124.1. It agrees, so no
correction is owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` -> line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.129.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `71210c6`, and `git show 71210c6:CLAUDE.md` names
  v1.129.0. The two walks agree. `git log --format='%h %s' 71210c6..HEAD -- CLAUDE.md` lists one later
  commit, `fd9be5b` (the recipe-table retirement), which leaves the provenance line alone.
- `diff -rq` of `git -C ../LibKa0s archive v1.129.0 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit`
  prints only the undeclared icons and `media/sounds/callout` (no `LibKa0s sounds:` line, so no pack
  ships). The kit matches exactly. Base: **v1.129.0**.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.129.0
minors (the `old` column below). The line and the bytes agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.129.0..v1.130.0` lists 26 commits, one release: v1.130.0, the LG work
list of the 2026-12-09 addon polish (LG-01 to LG-13 and LG-REL). `git -C ../LibKa0s diff --stat v1.129.0
v1.130.0 -- LibKa0s testkit`: 18 files changed, 506 insertions, 82 deletions. No payload file is added or
removed, no major is new, no `NEEDS_*` floor rises, and `media/` does not change.

## Per-file minors that moved (3c)

The loop over the tag's `LibKa0s/LibKa0s.xml` (the command's 3c), files whose constant changed:

| File | old (v1.129.0) | new (v1.130.0) | Consumed here |
|---|---|---|---|
| `Callout.lua` | `MINOR` 7 | `MINOR` 8 | no |
| `WaypointArrow.lua` | `MINOR` 3 | `MINOR` 4 | yes (`modules/ItemSearchWaypoint.lua:34`) |
| `Options.lua` | `MINOR` 40 | `MINOR` 41 | yes (`settings/OptionsSetup.lua:16`) |
| `OptionsWidgets.lua` | `WIDGETS_MINOR` 47 | `WIDGETS_MINOR` 48 | yes (Options) |
| `OptionsFlow.lua` | `FLOW_MINOR` 3 | `FLOW_MINOR` 4 | yes (Options) |
| `OptionsHeader.lua` | `HEADER_MINOR` 1 | `HEADER_MINOR` 2 | yes (Options) |
| `OptionsCompose.lua` | `COMPOSE_MINOR` 21 | `COMPOSE_MINOR` 22 | yes (Options) |
| `OptionsComposeMaster.lua` | `MASTER_MINOR` 1 | `MASTER_MINOR` 2 | yes (`settings/General.lua:44`, `H.MasterControls`) |
| `Sim.lua` | `MINOR` 7 | `MINOR` 8 | no |
| `SimPanel.lua` | `SIM_PANEL_MINOR` 12 | `SIM_PANEL_MINOR` 13 | no |
| `SimPanelRender.lua` | `RENDER_MINOR` 5 | `RENDER_MINOR` 6 | no |

`Schema.lua` and `SimTimeline.lua` change in comments only; their minors stay. No file is behind the tag after
the copy, so there is no cross-major skew.

## Both diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s`, media aside: the thirteen files above
  (`Callout`, `Options`, `OptionsCompose`, `OptionsComposeMaster`, `OptionsFlow`, `OptionsHeader`,
  `OptionsWidgets`, `Schema`, `Sim`, `SimPanel`, `SimPanelRender`, `SimTimeline`, `WaypointArrow`) differ,
  which is the release itself. No `Only in libs/LibKa0s` line: nothing was removed upstream.
- `diff -rq <scratch>/testkit tests/_kit`: `README.md`, `framework.lua`, `prose_lists.lua`,
  `prose_selftests.lua`, `secrets.lua` differ (kit 72 -> 73).
- Bytes: both sides carry CRLF (`git check-attr eol` answers `crlf` for `libs/` and `tests/_kit/`; the
  extract is CRLF from the library's own attributes), so the byte reading matches the content reading.
- `Only in <scratch>/LibKa0s/media/icons…` and `…/media/sounds: callout`: the undeclared icons and the
  undeclared sound pack. That is the declaration working, not drift.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`:
Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes,
Schema, Skin, Slash, Tooltip, TooltipBlock, Verdict (three sites: `core/VerdictSetup.lua:40`,
`defaults/Profile.lua:10`, `core/Constants.lua:229`), WaypointArrow, Widgets. Of the majors that moved, this
addon consumes **Options** (all six moved files) and **WaypointArrow**; it does not consume **Callout** or
**Sim**, so their contract changes are not read here (3g's intersection).

## Kit revision, and the pairing rule (3f)

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua` -> 73 at the tag, 72 here.
A consumer taking LibKa0s v1.9.0 or newer takes kit revision 11 or later in the same commit; both payloads
move whole in one commit, so it holds by construction. No suite in this addon pins `KIT_VERSION` or any
`MODULES.*` minor (`grep -rn 'KIT_VERSION\|Kit.VERSION\|MINOR\|MODULES\.' tests --include='*.lua' | grep -v '/_kit/'`
prints nothing), so no re-pin is owed.

## Contract delta (3g)

Read: `diff` of `docs/api/Options/version-40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2-docs.md` at
v1.129.0 against `docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md` at
v1.130.0, and `docs/api/WaypointArrow/version-4.3-docs.md`. Host-supplied members:
`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing (this
addon hands nothing to an `__Attach*` seam); the seams it supplies are the Options descriptor
(`settings/OptionsSetup.lua:17-54`), the `MasterControls` spec and its bound rows (`settings/General.lua:44-95`),
the library-absent Options stub (`settings/OptionsSetup.lua:56-106`) and the WaypointArrow descriptor.

### Blockers

1. **OptionsComposeMaster 2: the composed Test mode row now declares `default = false`** (new document, *What
   changed at this version, too: Reset all settings ends test mode (`LG-03`)*; old document: the `testModePath`
   bullet, `sessionOnly` with no default). No signature moved. Reset all settings now calls the row's bound
   `set(false)`, so test mode ends on the reset (options-ui-§15). The bound set at `settings/General.lua:89`
   takes a value (`if (v and true or false) ~= NS.IsTestMode() then NS.ToggleTestMode() end`), so it is
   correct against the new contract. What is wrong the moment the bytes land is one case written against the
   old one: `tests/test_test_mode.lua:422-437` expects that, with test mode on before the reset, the re-armed
   skin picker's close hands test mode back **on**. Under minor 2 the reset ends test mode first, the picker
   then previews through it and its close hands back the post-reset state, **off**. That is the standard's
   behavior (options-ui-§15: Reset all settings ends test mode), so the fix is the test, in the copy commit:
   it now asserts off after the picker's close, whatever the state before, and says why. Measured in a
   scratch copy with the v1.130.0 payload: red as written (`on before the reset: the picker's close hands
   back the state before (expected true, got false)`).
2. **Options 41 publishes `O.RefuseInCombat`** (new document, *The instance surface*, row
   `RefuseInCombat(kind, subject[, subject2])`, **O41**). An addition, but the kit's surface-parity case
   (`parity: the Options stub carries every helper the degraded build can reach`) compares the library-absent
   stub with the live instance and goes red the moment it lands: `RefuseInCombat is missing (live: function)`
   (measured in the scratch copy). The fix is one stub line in `settings/OptionsSetup.lua`
   (`H.RefuseInCombat = function() return false end`: no library, no combat lock to refuse by), in the copy
   commit. Adopting the call itself is candidate C3 in `02_CANDIDATES.md`.

### Read and clear

- **OptionsFlow 4, the stray-row report** (new document, *a row with no subgroup after a subsection is
  reported (`LG-09`)*): a page carrying a drawn no-subgroup row after a subsection now raises a Lua error
  report when opened. A probe over `NS.Schema` under the v1.130.0 payload, rows taken per page and group in
  registration order (the order `O.RenderRows` walks), skipping `skipRender` rows, finds **0** strays across
  the eleven groups of the General, Item Search and Comparison pages. Nothing to fix.
- **OptionsCompose 22** (`needs`, the skin-tooltip wording): this addon composes no `ColorPair`,
  `PositionBlock`, `FontGroup`, `BorderGroup` or `BarGroup`, and no test or smoke row quotes the old wording
  (`grep -rn "Skin tab" tests docs`, frozen stores aside, prints nothing).
- **OptionsHeader 2, OptionsWidgets 48**: additive (`spec.layout`, `opts.parent`); unchanged without them.
  This addon calls neither `O.PageHeader` nor `O.Section` with them.
- **WaypointArrow 4**: `sampleStrip` unset is byte-for-byte minor 3's behavior; this addon never calls
  `ShowSample` (`modules/ItemSearchWaypoint.lua`), and no test stubs the arrow instance, so no stub owes
  `SampleStrip`.

## Unrecorded vendored tags (3h)

The listing (`docs/revendor` horizon 2026-11-28): vendored `v1.119.0 v1.120.0 v1.124.0 v1.124.1 v1.129.0`,
recorded the same five. `grep -vxF -f recorded.txt vendored.txt` prints nothing, so no span bundle is written.

## The icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` -> line 47, the next non-blank line after the provenance line.
  Kept as is: `chevron-down, chevron-up, clear, close, confirm, copy, dash, gi:help, info, lock, move,
  ph:arrow-fat-up, ph:arrows-down-up, ph:check-fat, ph:coins, ph:funnel, ph:gavel, ph:hourglass, ph:lock,
  ph:map-pin, ph:question, ph:trash, reset, settings, sort-down, sort-up, unlock, volume-high.`
- (b) The provenance sentence ends its line; no split is owed.
- `media/` does not change in this range, and no adopted candidate draws a new catalog name, so the
  declaration and the README `## Credits` (Open Iconic, Phosphor, Game-icons `help` by Sbed) stay as they are.
  The owner's in-client smoke stays the backstop: a pruned icon resolves to a path and draws blank, and the gate
  cannot see a name the host forgot to declare (hand lists have drifted before: KickCD
  `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`).

## Tests that assume the whole icon folder (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` -> one site,
`tests/test_tip_marks.lua:30`, which opens eight named icons (`dash` and seven `ph:` names), every one declared.
Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

## Lint scope

`.luacheckrc:6` excludes `libs/`, `tests/_kit/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/` and `_dev/`.
The seam files (`settings/`, `core/`, `modules/`, `tests/*.lua`) are inside the checked set, so 0/0 reads as a
clean adoption.
