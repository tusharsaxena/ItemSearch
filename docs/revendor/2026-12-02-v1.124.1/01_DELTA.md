Delta: LibKa0s v1.124.0 -> v1.124.1

The payload is the LibKa0s tag `v1.124.1` (merge `2189d2e0`, "v1.124.1, secret-safe number readers"; pushed,
`git -C ../LibKa0s ls-remote --tags origin v1.124.1` prints `refs/tags/v1.124.1`), taken with
`git -C ../LibKa0s archive v1.124.1 LibKa0s testkit tools`. This is item `RV1241-IS` of the hotfix run
`Ka0sAddonsCommonTasks/docs/2026-12-02-LIBKA0S_V1_124_1_HOTFIX/`. The release changes private number readers only,
so this bundle has no candidates and no decisions: `01_DELTA.md` and `05_SUMMARY.md` only. Written before the copy.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-01-v1.124.0`, states base v1.120.0 on line 1. The re-vendor commit that
vendored v1.124.0 is `d8a52d6` ("RV124-IS: Re-vendor LibKa0s v1.124.0"), and `git show d8a52d6^:CLAUDE.md` names
v1.120.0. It agrees, so no correction is owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` → line 46: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` → `d8a52d6`, and `git show d8a52d6:CLAUDE.md` names v1.124.0.
  `git log d8a52d6..HEAD -- CLAUDE.md` shows no later roll. The two walks agree.
- `diff -rq` of `git -C ../LibKa0s archive v1.124.0 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit` prints
  only the undeclared icons and `media/sounds` (no `LibKa0s sounds:` line, so no pack ships). The kit matches
  exactly. Base: **v1.124.0**.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.124.0 minors
(WidgetsDragPlace 1, Feed 3, FeedModel 5, FeedRow 4, FeedRowFit 1, FeedInput 2, FeedPreview 1, Callout 6). The line
and the bytes agree.

## What arrived

`git -C ../LibKa0s log --oneline v1.124.0..v1.124.1`:

```
2189d2e0 Merge fix/2026-12-02-dragplace-secret-compare: v1.124.1, secret-safe number readers
b295f4e9 v1.124.1: Address review findings
e9592d61 v1.124.1: Every payload number reader asks issecretvalue first
19b18d98 WidgetsDragPlace 2: Ask issecretvalue before comparing a placed number
80dcfc93 Merge feat/2026-12-01-revendor-libka0s-v1-124: sync docs for the v1.124.0 re-vendor (SD124-LK)
a6e79c76 SD124-LK: Sync docs for the v1.124.0 re-vendor
```

`git -C ../LibKa0s diff --stat v1.124.0 v1.124.1 -- LibKa0s testkit`: 8 files, +63 / -18, all under `LibKa0s/`
(`Callout.lua`, `Feed.lua`, `FeedInput.lua`, `FeedModel.lua`, `FeedPreview.lua`, `FeedRow.lua`, `FeedRowFit.lua`,
`WidgetsDragPlace.lua`). No file added or removed; `testkit/` unchanged.

## Per-file minors that moved (3c)

From the loop over the tag's `LibKa0s.xml` (only rows whose constant changed):

```
Feed.lua              "LibKa0s-Feed-1.0" 3 -> 4
FeedModel.lua         MODEL_MINOR 5 -> 6
FeedRow.lua           ROW_MINOR 4 -> 5
FeedRowFit.lua        FIT_MINOR 1 -> 2
FeedInput.lua         INPUT_MINOR 2 -> 3
FeedPreview.lua       PREVIEW_MINOR 1 -> 2
Callout.lua           "LibKa0s-Callout-1.0" 6 -> 7
WidgetsDragPlace.lua  PLACE_MINOR 1 -> 2
```

Version keys: Widgets **31.4.7.18.3.8.8.7.3.2.2**, Feed **4.6.5.2.3.2**, Callout **7.1.1.6**. No `NEEDS_*` floor
rises. No file is behind (no cross-major skew).

## Both diffs (3d)

Before the copy, content against v1.124.1 differs only in the eight files above, plus the undeclared icons and
`media/sounds` as in 3a. Re-run after the copy and before the prune (see `05_SUMMARY.md`).

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'` outside `libs/` and `tests/`: the addon
looks up Widgets (`core/WidgetsSetup.lua`, `settings/ItemSearchPage.lua`). It looks up neither Feed nor Callout.

## Kit revision (3f)

`grep -n 'Kit.VERSION'` → 68 in both the extract and `tests/_kit/framework.lua`. Both payloads move together, as
the pairing rule requires (revision 11 or later with LibKa0s v1.9.0 or later); here the kit bytes do not change.

## Contract delta (3g)

Majors read: Widgets (moved, consumed). Feed and Callout moved but are not consumed.
`diff` of `docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.1-docs.md` (v1.124.0) against
`version-31.4.7.18.3.8.8.7.3.2.2-docs.md` (v1.124.1) changes the header table (WidgetsDragPlace **2**, shipped in
v1.124.1, supersedes 31.4.7.18.3.8.8.7.3.2.1) and adds one section, "the place spec reads a secret without comparing
it": "No member, field or default changes", and "What a consumer owes at its re-vendor: nothing in code". The members
JSON differs only in its version key and the WidgetsDragPlace minor. Item Search is not one of the six place-spec
hosts named there. **No blockers.**

## Span (3h)

```
vendored: v1.119.0 v1.120.0 v1.124.0
recorded: v1.119.0 v1.120.0 v1.124.0
unrecorded: (none)
```

Nothing to back-fill.

## Icons (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` → line 47, the next non-blank line under the provenance line, 28 names. Kept as
it stands; the release adds and removes no icon.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` →
`tests/test_tip_marks.lua:30`, which reads eight declared marks (`dash`, `phosphor/lock`, ...). It does not loop
the catalog. Not a blocker.

## Pins to move

- Tests: none pins an exact Widgets, WidgetsDragPlace, Feed or Callout minor or version key.
- Docs stating the bundled version as current: `CLAUDE.md:46`, `docs/ARCHITECTURE.md:51`, `docs/module-map.md:73`,
  `docs/testing.md:15`. `docs/smoke-tests.md:343` and the test comments naming v1.124.0 record the v1.124.0
  adoptions and stay.
