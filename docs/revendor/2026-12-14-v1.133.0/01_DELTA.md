Delta: LibKa0s v1.132.0 -> v1.133.0

The payload is the LibKa0s tag `v1.133.0` (annotated tag `3607ab4c`, commit `07813e50`), a **local** tag cut on
the library's run branch and not yet pushed (`git -C ../LibKa0s ls-remote --tags origin v1.133.0` prints
nothing). It is taken with `git -C ../LibKa0s archive v1.133.0 LibKa0s testkit tools`, never the working tree.
This is the ItemSearch re-vendor of the M6 minimize rollout (Ka0sAddonsCommonTasks
`docs/2026-12-13-ISSUE_BATCH/M6_MINIMIZE_ROLLOUT.md`, item RV133-IS, branch `feat/2026-12-13-issue-batch`).
No owner is present and no adoption interview is held: the run's brief decides. Written before the commit.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-13-v1.132.0`, states base v1.131.1 on line 1, and the commit that
vendored v1.132.0 (`7b90112`) has a parent `CLAUDE.md` naming v1.131.1. It agrees; no correction is owed.

## Base (3a) and actual version (3b)

- `CLAUDE.md:46`: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.132.0 (MIT).`
- `git log -1 -- libs/LibKa0s tests/_kit` -> `7b90112` (RV-IS), whose `CLAUDE.md` names v1.132.0.
- `diff -rq --strip-trailing-cr` of the v1.133.0 archive against `libs/LibKa0s` and `tests/_kit`, the
  undeclared `media/sounds` pack aside, prints one file: `DebugLogWindow.lua`. Base: **v1.132.0**.

## What arrived

`git -C ../LibKa0s log --oneline v1.132.0..v1.133.0`: four commits, all LK-139 (`183b1cdf` characterization,
`cd765532` the fold, `39231f1e` the release, `07813e50` the record). `git diff --stat v1.132.0 v1.133.0 --
LibKa0s testkit tools`: `LibKa0s/DebugLogWindow.lua` only. No payload file added or removed, no major new,
no `NEEDS_*` floor raised.

## Per-file minors that moved (3c)

| File | Old | New |
|---|---|---|
| `DebugLogWindow.lua` | `WINDOW_MINOR = 5` | 6 (`LibKa0s-DebugLog-1.0` key 24.17.2.6) |

## Consumption map (3e)

Item Search consumes `LibKa0s-DebugLog-1.0` (`core/DebugLogSetup.lua:8`), so the console's new mark reaches
it on the copy.

## Kit revision and pairing (3f)

`Kit.VERSION = 75` on both sides; the kit is unchanged and moves with the library in one commit.

## Re-pins owed

`grep -rn 'titleBarOffsets\|DebugLogWindow\|MODULES\.' tests --include='*.lua'` outside `_kit` prints
nothing: no suite here pins the console's title-bar offsets, order, minimum width or the DebugLogWindow
minor. Nothing to re-pin (unlike Bank Ledger's and Panel Master's `tests/test_libka0s.lua` and Loot History's
`tests/test_libka0s_releases.lua`).

## Contract delta (3g)

DebugLogWindow 6: the console's title bar is Copy, Clear, minimize, settings, close, and one `W.Fold` folds it
to its title bar for the session (no saved state, every session opens expanded). Additive; nothing in Item
Search reads the console's buttons or frame fields. **Blockers:** none.

## Unrecorded vendored tags (3h)

Every vendored tag since the horizon has a bundle (v1.132.0 at `2026-12-13-v1.132.0`). No span bundle.

## The icon declaration (3i)

`CLAUDE.md:47` `LibKa0s icons: all (icon browser).` (IS-7's heading-icon browser) is kept. The minimize and
expand marks are in the catalog, so `all` covers them. The tag's `tools/prune-icons.lua` kept every icon and
removed the 362 files of the undeclared `media/sounds/callout` pack (no `LibKa0s sounds:` line); the committed
`media/` tree is unchanged. README credits unchanged.
