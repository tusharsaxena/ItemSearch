Delta: LibKa0s v1.134.0 -> v1.135.0

The payload is the LibKa0s tag `v1.135.0` (annotated tag `9a7e646f`, commit `ec4c6d03`), a **local** tag cut on
the library's run branch `feat/2026-12-16-owner-feedback-r8b` and not yet pushed. It is taken with
`git -C ../LibKa0s archive v1.135.0 LibKa0s testkit tools`, never the working tree. This is the Item Search
re-vendor of owner feedback round 8b (Ka0sAddonsCommonTasks `docs/2026-12-15-OWNER_FEEDBACK_ROUND8/`, items
R8B-RV1 and R8B-GRIP, branch `feat/2026-12-16-owner-feedback-r8b`). No owner is present and no adoption
interview is held: the run's grip brief (`plan-data/grip-brief.md`) decides. Written before the copy.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-15-v1.134.0`, states base v1.133.0 on line 1, and the commit that
vendored v1.134.0 (`00ad1b6`, FF-1) has a parent `CLAUDE.md` naming v1.133.0. It agrees; no correction is owed.

## Base (3a) and actual version (3b)

- `CLAUDE.md:46`: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.134.0 (MIT).`
- `diff -rq --strip-trailing-cr` of the v1.134.0 archive against `libs/LibKa0s` and `tests/_kit`, the
  undeclared `media/sounds` pack aside, prints nothing: the payload is v1.134.0's. Base: **v1.134.0**.

## What arrived

`git -C ../LibKa0s log --oneline v1.134.0..v1.135.0`: R8B-LK1 `c6f27cd2` (a locked window hides its resize
grip), R8B-LK2 `07386942` and `ec4c6d03` (the release and its record). `git diff --stat v1.134.0 v1.135.0 --
LibKa0s testkit tools`: 4 files (`Core.lua`, `OptionsComposeMaster.lua`, `Widgets.lua`, `WidgetsHeader.lua`).
No payload file added or removed, no major new, no `NEEDS_*` floor raised.

## Per-file minors that moved (3c)

| File | Old | New |
|---|---|---|
| `Core.lua` | 21 | 22 |
| `Widgets.lua` | 32 | 33 |
| `WidgetsHeader.lua` | `HEADER_MINOR = 6` | 7 |
| `OptionsComposeMaster.lua` | `MASTER_MINOR = 3` | 4 |

No file is behind: no cross-major skew.

## Consumption map (3e)

Item Search consumes every moved major: `LibKa0s-Core-1.0` (`core/CoreSetup.lua:11`, `NS.MakeResizable` at
`:91`, the window's corner grip `modules/ItemSearchWindow.lua:646`), `LibKa0s-Widgets-1.0` (`W.Fold` at
`modules/ItemSearchWindow.lua:756`, `W.Footer` through `core/WidgetsSetup.lua`) and `LibKa0s-Options-1.0`
(the composed Master controls' *Lock frame* row, `settings/General.lua`).

## Kit revision and pairing (3f)

`Kit.VERSION` stays **76**; `tests/_kit/` is byte-identical to v1.134.0's.

## Re-pins owed

`grep -rn 'Stop the frame\|HEADER_MINOR\|MASTER_MINOR\|Core 21\|Widgets 32' tests --include='*.lua'` outside
`_kit` prints nothing: no suite pins a moved minor or the old *Lock frame* sentence. Nothing to re-pin.
`tests/test_surface_parity.lua:8` compares the NS members `core/CoreSetup.lua` publishes, not the Core
library table, and Item Search publishes no `SyncResizeGrips`, so the degraded stub owes nothing
(`NS.MakeResizable` degrades to no grip, `core/CoreSetup.lua:36`).

## Contract delta (3g)

- **Lock frame tooltip** now reads "Stop the frame being dragged or resized." Item Search's composed row
  (not `lockIsPreview`) shows the new sentence. Accurate once R8B-GRIP lands.
- **`W.Footer`'s right inset follows the grip's shown state** (Widgets 33). Item Search never calls
  `foot:SetGrip` (the degraded footer's no-op at `core/WidgetsSetup.lua:175` aside), so its footer only
  changes once the grip hides under the lock (R8B-GRIP).
- **`W.Fold` with no `gripShown`** keeps a locked Core 22 grip hidden on expand (WidgetsHeader 7). Item
  Search's fold passes no `gripShown` (`modules/ItemSearchWindow.lua:758`), so nothing to delete.
- **Blockers:** none. Without `isLocked` every grip behaves as minor 21's.

## Unrecorded vendored tags (3h)

Every vendored tag since the horizon has a bundle (v1.134.0 at `2026-12-15-v1.134.0`). No span bundle.

## The icon declaration (3i)

`CLAUDE.md:47` `LibKa0s icons: all (icon browser).` is kept. The tag's `tools/prune-icons.lua` keeps every
icon and removes only the undeclared `media/sounds/callout` pack (362 files, never committed). README credits
unchanged.

## Tests that assume the whole icon folder (3j)

None new.
