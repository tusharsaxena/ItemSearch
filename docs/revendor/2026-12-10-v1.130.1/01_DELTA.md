Delta: LibKa0s v1.130.0 -> v1.130.1

The payload is the LibKa0s tag `v1.130.1` (annotated tag `871239e8`, commit `0fb3ee3e`; pushed,
`git -C ../LibKa0s ls-remote --tags origin v1.130.1` prints `refs/tags/v1.130.1`), taken with
`git -C ../LibKa0s archive v1.130.1 LibKa0s testkit tools`, never the working tree. This is the
ItemSearch re-vendor of the 2026-12-10 side-findings pass (branch `feat/2026-12-10-side-findings`). No owner
is present: the run lead decides the adoption interview on the owner's behalf. Written before the copy.

## Step 0 (this addon)

The roster-wide pre-flight (`/dev-copilot:wow-revendor-libka0s` Step 0, run from this repo's root) prints
`ok` for all 21 addons. For this addon: the newest single-tag bundle, `2026-12-09-v1.130.0`, states base
v1.129.0 on line 1. The re-vendor commit that vendored v1.130.0 is `ffcc7e9` ("LG: Re-vendor LibKa0s
v1.130.0"), and `git show ffcc7e9^:CLAUDE.md` names v1.129.0. It agrees, so no correction is owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` -> line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `ffcc7e9`, and `git show ffcc7e9:CLAUDE.md` names
  v1.130.0. The two walks agree. `git log --format='%h %s' ffcc7e9..HEAD -- CLAUDE.md` lists nothing.
- `diff -rq` of `git -C ../LibKa0s archive v1.130.0 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit`
  prints only the undeclared icons and `media/sounds/callout` (no `LibKa0s sounds:` line, so no pack ships).
  The kit matches exactly. Base: **v1.130.0**.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.130.0
minors. The line and the bytes agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` lists four commits: the v1.130.0 merge (`97540632`), kit
revision 74 (`67f4cb8f`), the v1.130.1 release (`8fbfb952`) and its release record (`0fb3ee3e`).
`git -C ../LibKa0s diff --stat v1.130.0 v1.130.1` touches, inside the two payloads, only
`testkit/README.md`, `testkit/framework.lua` and `testkit/run-automated-tests.sh`. Nothing under `LibKa0s/`
changes: no payload file is added, removed or edited, no major is new, no `NEEDS_*` floor rises, and `media/`
does not change.

## Per-file minors that moved (3c)

The loop over the tag's `LibKa0s/LibKa0s.xml` (the command's 3c), printing only files whose constant differs
between `libs/LibKa0s/` and the tag, prints **nothing**. No LibStub minor moved, so there is no cross-major
skew before or after the copy.

## Both diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s` and the byte diff `diff -rq`, media aside:
  both empty. The library payload is already the tag's.
- `diff -rq --strip-trailing-cr <scratch>/testkit tests/_kit` and `diff -rq`: `README.md`, `framework.lua`,
  `run-automated-tests.sh` differ (kit 73 -> 74). Content and bytes agree (`git check-attr eol` answers
  `crlf` for `libs/` and `tests/_kit/`, and the extract is CRLF from the library's own attributes).
- `Only in <scratch>/LibKa0s/media/icons…` and `…/media/sounds: callout`: the undeclared icons and the
  undeclared sound pack. That is the declaration working, not drift. No `Only in libs/LibKa0s` line: nothing
  was removed upstream.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests --exclude-dir=docs --exclude-dir=_dev`:
Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes,
Schema, Skin, Slash, Tooltip, TooltipBlock, Verdict, WaypointArrow, Widgets (21 majors, unchanged from the
v1.130.0 bundle). No major moved in this range, so the intersection 3g reads is empty on the library side.

## Kit revision, and the pairing rule (3f)

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua` -> 74 at the tag, 73 here.
A consumer taking LibKa0s v1.9.0 or newer takes kit revision 11 or later in the same commit; both payloads
move whole in one commit, so it holds by construction. No suite in this addon pins `KIT_VERSION` or any
`MODULES.*` minor (`grep -rn 'KIT_VERSION\|Kit.VERSION\|MINOR\|MODULES\.' tests --include='*.lua' | grep -v '/_kit/'`
prints nothing), so the re-pin the release block names ("a suite pinning `KIT_VERSION` 73 re-pins 74") is not
owed here.

## Contract delta (3g)

No library major moved a minor, so no Options, Perf or other library API document is read. The one document
that moved is the kit's: `docs/api/testkit/version-74-docs.md` at v1.130.1 (lines 19-21: "no file is added or
removed, no kit suite is added, removed or renamed, and no public member moves. One file changes,
`run-automated-tests.sh`"), superseding `version-73-docs.md`. Its *What a consumer owes* (lines 62-67) is the
whole-folder copy and a `KIT_VERSION` re-pin this addon does not carry.

The changed surface is the runner's perf-row predicate (lines 36-49): a five-field row with an integer second
field counts and tables as through revision 73, and "a five-column table renders byte for byte as it did
through revision 73". This addon's `tests/perf.lua:147` prints exactly five columns (`scenario`, `iters`,
`ms/iter`, `api/iter`, `bytes/iter`), and `docs/automated-tests/RESULTS.md:65` tables those five. Nothing this
addon hands the runner changes shape or timing.

`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit`
prints nothing.

### Blockers

None.

## Unrecorded vendored tags (3h)

The listing (`docs/revendor` horizon 2026-11-28): vendored `v1.119.0 v1.120.0 v1.124.0 v1.124.1 v1.129.0
v1.130.0`, recorded the same six. `grep -vxF -f recorded.txt vendored.txt` prints nothing, so no span bundle
is written.

## The icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` -> line 47, the next non-blank line after the provenance line.
  Kept as is (28 names): `chevron-down, chevron-up, clear, close, confirm, copy, dash, gi:help, info, lock,
  move, ph:arrow-fat-up, ph:arrows-down-up, ph:check-fat, ph:coins, ph:funnel, ph:gavel, ph:hourglass,
  ph:lock, ph:map-pin, ph:question, ph:trash, reset, settings, sort-down, sort-up, unlock, volume-high.`
- (b) The provenance sentence ends its line; no split is owed.
- `media/` does not change in this range and nothing is adopted, so the declaration and the README
  `## Credits` (Open Iconic, Phosphor, Game-icons `help` by Sbed) stay as they are. The owner's in-client
  smoke stays the backstop: a pruned icon resolves to a path and draws blank, and the gate cannot see a name
  the host forgot to declare (hand lists have drifted before: KickCD `tests/test_mediasetup.lua:28`, WhatGroup
  `tests/test_mediasetup.lua:19`).

## Tests that assume the whole icon folder (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` -> one site,
`tests/test_tip_marks.lua:30`, which opens eight named icons, every one declared. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

## README provenance

`grep -n -i 'bundles \[LibKa0s' README.md` prints nothing; no leftover line to remove.

## Lint scope

`.luacheckrc:6` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/` and
`tests/_kit/`. Nothing outside those two payloads changes in this re-vendor, so 0/0 covers every file the
commit touches that luacheck reads.
