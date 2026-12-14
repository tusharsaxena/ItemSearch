Delta: LibKa0s v1.131.1 -> v1.132.0

The payload is the LibKa0s tag `v1.132.0` (annotated tag `438b3a2b`, commit `0c70eaf4`), a **local** tag
cut on the library's run branch and not yet pushed (`git -C ../LibKa0s ls-remote --tags origin v1.132.0`
prints nothing; it is pushed only at the run's finalize). It is taken with
`git -C ../LibKa0s archive v1.132.0 LibKa0s testkit tools`, never the working tree. This is the
ItemSearch re-vendor of the 2026-12-13 issue batch (Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/`,
item RV-IS, branch `feat/2026-12-13-issue-batch`). No owner is present: the run's brief decides the
adoption (LibKa0s#138 where test or sim draws the player, and this repo's LibKa0s#135 rows) and records
every other candidate here instead of filing an issue. The provenance line names v1.131.1, so this is a
new re-vendor, not a refresh. Written before the copy.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-10-v1.131.0`, states base v1.130.1 on line 1. The commit that
vendored v1.131.0 is `490c37f`, and `git show 490c37f^:CLAUDE.md` names v1.130.1. It agrees, so no
correction is owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` -> line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.131.1 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `01af857` (RV-1311), whose `CLAUDE.md` names
  v1.131.1. The two walks agree.
- `diff -rq` of `git -C ../LibKa0s archive v1.131.1 LibKa0s testkit` against `libs/LibKa0s` and
  `tests/_kit` prints only the undeclared `media/` files; the kit matches exactly. Base: **v1.131.1**.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.131.1
minors (OptionsTabs 18, OptionsComposeMaster 2, WidgetsHeader 4, SkinEUI 4, Sim 8, Perf 18). The line and
the bytes agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.131.1..v1.132.0` lists ten commits: LK-138 (`173ca1e1`), LK-137
(`a5e713a3`), LK-136 (`b517dfd6`), LK-135 (`3f6c5604`), LK-FP (`8a432870`), LK-TABS (`534096c5`), LK-EUI
(`05ef2fc2`), LK-REV (`af5e44a2`) and the release and record (`9371f3da`, `0c70eaf4`).
`git -C ../LibKa0s diff --stat v1.131.1 v1.132.0 -- LibKa0s testkit` touches `LibKa0s.xml`,
`OptionsComposeMaster.lua`, `OptionsTabs.lua`, `Perf.lua`, `Sim.lua`, `SkinEUI.lua`, `WidgetsHeader.lua`,
the new `WidgetsFramePick.lua`, and in the kit `README.md`, `framework.lua` and the new `real_name.lua`.
No payload file is removed, no major is new, no `NEEDS_*` floor rises.

## Per-file minors that moved (3c)

The loop over the tag's `LibKa0s/LibKa0s.xml`, printing only files whose constant differs:

| File | Old | New |
|---|---|---|
| `OptionsTabs.lua` | `TABS_MINOR = 18` | 19 |
| `OptionsComposeMaster.lua` | `MASTER_MINOR = 2` | 3 |
| `WidgetsHeader.lua` | `HEADER_MINOR = 4` | 5 |
| `WidgetsFramePick.lua` | (new) | `FRAMEPICK_MINOR = 1` |
| `SkinEUI.lua` | `EUI_MINOR = 4` | 5 |
| `Sim.lua` | `MINOR = "LibKa0s-Sim-1.0", 8` | 9 |
| `Perf.lua` | `MINOR = "LibKa0s-Perf-1.0", 18` | 19 |

No file is behind after the whole-folder copy, so there is no cross-major skew.

## Both diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s`, media aside: the seven changed files above
  and `Only in <scratch>/LibKa0s: WidgetsFramePick.lua`.
- `diff -rq --strip-trailing-cr <scratch>/testkit tests/_kit`: `README.md`, `framework.lua`, and
  `Only in <scratch>/testkit: real_name.lua`.
- `Only in <scratch>/LibKa0s/media/…`: the undeclared icons and the sound pack, the declaration working.
  No `Only in libs/LibKa0s` line: nothing was removed upstream.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests --exclude-dir=docs`:
Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes,
Schema, Skin, Slash, Tooltip, TooltipBlock, Verdict, WaypointArrow, Widgets (21 majors, unchanged). Of the
moved majors, Options, Widgets, Skin and Perf are consumed; Sim is not.

## Kit revision, and the pairing rule (3f)

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua` -> 75 against 74. Both
payloads move whole in one commit, so the pairing rule holds by construction.

## Re-pins owed (the batch's "Every addon" list)

- Library files loaded by name: `tests/loader.lua:18` reads the file list from `libs/LibKa0s/LibKa0s.xml`
  (`Loader.xmlFiles`), so `WidgetsFramePick.lua` joins after `WidgetsDragPlace.lua` with no edit.
- `grep -rn 'KIT_VERSION\|MODULES\.\|TABS_MINOR\|MASTER_MINOR\|HEADER_MINOR\|EUI_MINOR\|lockIsPreview\|who:\|client:' tests --include='*.lua' | grep -v '/_kit/'`
  prints nothing that pins a minor, the kit revision, the Lock frame sentence or a Perf context line.
- No suite stubs the Widgets or Sim library table by name (`tests/test_test_mode.lua:410` replaces one
  member of the host's `NS.Widgets`, not the library table).
- No suite counts a Perf report's or start ack's context lines (`grep -rn 'FormatReport\|ContextLines' tests`
  prints nothing outside `_kit`).

Nothing to re-pin.

## Contract delta (3g)

- **OptionsComposeMaster 3** (`docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.8.13.3.1.2.5.2-docs.md`):
  the `lockIsPreview` *Lock frame* sentence gains "or your own content". Item Search passes no
  `lockIsPreview` (`grep -rn lockIsPreview` outside `libs/` prints nothing). Nothing owed.
- **OptionsTabs 19** (`muted`), **WidgetsHeader 5** (`spec.minimize`, `W.Fold`), **WidgetsFramePick 1**:
  opt-in additions; no existing member changes what it does.
- **SkinEUI 5**: forwards `borderInset` and `hover` to EllesmereUI's checkbox; the record keeps the
  caller's options, so no Ka0s skin's paint moves.
- **Perf 19**: the record's `context` gains `client`, and the report a `client:` line; on WoW Forever
  `character`/`realm` read Compat's `CharacterKey()`/`RealmKey()`. Additive within schema 2; no suite
  here pins the context lines. Delivered on the copy.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit`
  prints nothing.

### Blockers

None.

## Unrecorded vendored tags (3h)

The listing (`docs/revendor` horizon 2026-11-28): vendored `v1.119.0 v1.120.0 v1.124.0 v1.124.1 v1.129.0
v1.130.0 v1.130.1 v1.131.0 v1.131.1`, recorded the same less **v1.131.1** (the 2026-12-12 hotfix sweep,
`01af857`, wrote no bundle). One span bundle is written beside this one:
`docs/revendor/2026-12-13-v1.131.1-v1.131.1/`.

## The icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` -> line 47, the next non-blank line after the provenance line.
  Kept as is (28 names). Decided by the run: nothing adopted draws a new catalog name (no minimize mark,
  no frame picker here).
- (b) The provenance sentence ends its line; no split is owed.
- `media/icons` gains catalog art in this range that Item Search does not declare; the prune removes it.
  The README `## Credits` (Open Iconic, Phosphor, Game-icons `help` by Sbed) stay. The owner's in-client
  smoke stays the backstop for a name the host forgot to declare (hand lists have drifted before: KickCD
  `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`).

## Tests that assume the whole icon folder (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` -> one site,
`tests/test_tip_marks.lua:30`, which opens named icons, every one declared. Not a blocker.

## Dead stub mirrors, README provenance, lint scope

- `grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.
- `grep -n -i 'bundles \[LibKa0s' README.md` prints nothing.
- `.luacheckrc:6` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/` and
  `tests/_kit/`. The adoption commits' files (`modules/`, `tests/`) are inside the checked set.
