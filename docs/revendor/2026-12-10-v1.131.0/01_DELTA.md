Delta: LibKa0s v1.130.1 -> v1.131.0

The payload is the LibKa0s tag `v1.131.0` (annotated tag `503b26c7`, commit `1eb4f011`), a **local** tag
cut on the library's run branch and not yet pushed (`git -C ../LibKa0s ls-remote --tags origin v1.131.0`
prints nothing; it is pushed only at the run's finalize). It is taken with
`git -C ../LibKa0s archive v1.131.0 LibKa0s testkit tools`, never the working tree. This is the
ItemSearch re-vendor of the 2026-12-10 perf findings remediation (Ka0sAddonsCommonTasks
`docs/2026-12-10-PERF_FINDINGS_REMEDIATION/`, item PF-RV-IS, branch `feat/2026-12-10-perf-findings`). No
owner is present: the run's brief decides the adoption interview (adopt only what the run needs, decline
the rest, no GitHub writes). The provenance line currently names v1.130.1, so this is a new re-vendor,
not a refresh. Written before the copy.

## Step 0 (this addon)

The roster-wide pre-flight (`/dev-copilot:wow-revendor-libka0s` Step 0, run from this repo's root) prints
`ok` for all 21 addons. For this addon: the newest single-tag bundle, `2026-12-10-v1.130.1`, states base
v1.130.0 on line 1, and the commit that vendored v1.130.1 is `85ca8d6`, whose parent's `CLAUDE.md` names
v1.130.0. It agrees, so no correction is owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` -> line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.1 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `85ca8d6`, whose `CLAUDE.md` names v1.130.1. The two
  walks agree.
- `diff -rq` of `git -C ../LibKa0s archive v1.130.1 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit`
  prints only the undeclared icons and `media/sounds/callout` (no `LibKa0s sounds:` line). The kit matches
  exactly. Base: **v1.130.1**.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.130.1
minors (TooltipBlock 2, OptionsSkinPicker 12, OptionsSkinPickerQueue 2, Perf 17). The line and the bytes
agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.130.1..v1.131.0` lists eight commits: the v1.130.1 merge (`86dfe54f`),
PF-LK-01 (`247cee3e`), PF-LK-02 (`075790de`, review fix `7b1687f1`), PF-LK-04 (`75db4188`, review fix
`889da520`) and the PF-LK-03 release and record (`034cfdcb`, `1eb4f011`). Inside the two payloads
`git -C ../LibKa0s diff --stat v1.130.1 v1.131.0` touches `LibKa0s/Perf.lua`, `LibKa0s/TooltipBlock.lua`,
`LibKa0s/OptionsSkinPicker.lua` and `LibKa0s/OptionsSkinPickerQueue.lua`. No payload file is added or
removed, no major is new, no `NEEDS_*` floor rises, `media/` does not change, and the kit stays at
revision 74 (byte-identical).

## Per-file minors that moved (3c)

The loop over the tag's `LibKa0s/LibKa0s.xml`, printing only files whose constant differs:

| File | Old | New |
|---|---|---|
| `TooltipBlock.lua` | `MINOR = "LibKa0s-TooltipBlock-1.0", 2` | 3 |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 12` | 13 |
| `OptionsSkinPickerQueue.lua` | `QUEUE_MINOR = 2` | 3 |
| `Perf.lua` | `MINOR = "LibKa0s-Perf-1.0", 17` | 18 |

No file is behind after the whole-folder copy, so there is no cross-major skew.

## Both diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s`, media aside: the four files above.
- `diff -rq --strip-trailing-cr <scratch>/testkit tests/_kit` and the byte diff: empty.
- `Only in <scratch>/LibKa0s/media/icons…` and `…/media/sounds: callout`: the undeclared icons and sound
  pack, the declaration working. No `Only in libs/LibKa0s` line: nothing was removed upstream.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests --exclude-dir=docs`:
Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes,
Schema, Skin, Slash, Tooltip, TooltipBlock, Verdict, WaypointArrow, Widgets (21 majors, unchanged). All
three moved majors (TooltipBlock, Options, Perf) are consumed, so 3g reads all three.

## Kit revision, and the pairing rule (3f)

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua` -> 74 on both sides. Both
payloads move whole in one commit, so the pairing rule holds by construction. No suite here pins
`KIT_VERSION` or a `MODULES.*` minor (`grep -rn 'KIT_VERSION\|MODULES\.' tests --include='*.lua' | grep -v '/_kit/'`
prints nothing), so no re-pin is owed.

## Contract delta (3g)

- **Perf 17 -> 18** (`docs/api/Perf/version-18.1.1.14-docs.md`, header line 15): `P.FormatReport` prints
  `(no bucket fired)` under an empty bucket table. No member, argument or record field moves. No suite here
  pins a report's line count (`grep -rn 'FormatReport' tests --include='*.lua' | grep -v _kit` prints
  nothing). Delivered on the copy.
- **Options (OptionsSkinPicker 13, OptionsSkinPickerQueue 3)** (`docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.13.3.1.2.5.2-docs.md`
  lines 24-31): a player's close of the skin picker settles a store whose `spec.get` answers no skin on
  `Skin:DefaultSkin()`. This addon's `get` is `NS.SkinChoice` (`core/SkinSetup.lua:188-190`), which always
  answers a skin: the stored one, else `NS.DEFAULT_SKIN`, itself `Skin:DefaultSkin()`
  (`core/SkinSetup.lua:20`); the profile default is the same (`defaults/Profile.lua:100`). So the settle
  never fires here and the close already left WoW Forever applied (this addon is Forever-only). The host's
  own close, `NS.HideSkinPicker` -> `O.HideSkinPicker` (`core/SkinSetup.lua:240-247`), settles nothing, as
  the document states (line 28). Nothing owed.
- **TooltipBlock 2 -> 3** (`docs/api/TooltipBlock/version-3-docs.md` lines 29-46, 155): `Guard` now calls
  `perf.Note(perfKey, ms, perfParent)`, `perfParent` defaulting to `false` (observed at top level). This
  addon's block passes `perf = Perf` (`modules/ItemSearchTip.lua:175-177`), and `NS.Perf.Note` takes the
  third argument, so after the copy every `tooltipBlock` note claims top level. That is true for a hover,
  but the block can also run inside `windowRender` (a scan tooltip's post call inside the window's verdict
  panel; `tests/test_perf.lua`, "a bracket puts back the parent it found"), and the document says such a
  host MUST name its parent (line 39-46). A static `perfParent` cannot express a parent that depends on the
  caller, so the fix is a host facade that passes the bracket open when the hover began. It is the run's
  own item **PF-IS-01**, committed straight after this re-vendor on the same branch, so it is recorded here
  and resolved there rather than in the re-vendor commit (the run's `items.tsv` splits the two). Between
  the two commits nothing breaks: the only effect is a capture's placement reading for a nested call.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit`
  prints nothing.

### Blockers

None that stops the copy. The TooltipBlock parent claim above is resolved by PF-IS-01.

## Unrecorded vendored tags (3h)

The listing (`docs/revendor` horizon 2026-11-28): vendored `v1.119.0 v1.120.0 v1.124.0 v1.124.1 v1.129.0
v1.130.0 v1.130.1`, recorded the same. `grep -vxF -f recorded.txt vendored.txt` prints nothing, so no span
bundle is written.

## The icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` -> line 47, the next non-blank line after the provenance line.
  Kept as is (28 names). Decided by the run: nothing adopted draws a new catalog name.
- (b) The provenance sentence ends its line; no split is owed.
- `media/` does not change in this range, so the README `## Credits` (Open Iconic, Phosphor, Game-icons
  `help` by Sbed) stay. The owner's in-client smoke stays the backstop for a name the host forgot to
  declare (hand lists have drifted before: KickCD `tests/test_mediasetup.lua:28`, WhatGroup
  `tests/test_mediasetup.lua:19`).

## Tests that assume the whole icon folder (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` -> one site,
`tests/test_tip_marks.lua:30`, which opens eight named icons, every one declared. Not a blocker.

## Dead stub mirrors, README provenance, lint scope

- `grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.
- `grep -n -i 'bundles \[LibKa0s' README.md` prints nothing.
- `.luacheckrc:6` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/` and
  `tests/_kit/`. The re-vendor commit touches no file luacheck reads beyond `CLAUDE.md` (not Lua); PF-IS-01's
  files (`modules/`, `tests/`) are inside the checked set.
