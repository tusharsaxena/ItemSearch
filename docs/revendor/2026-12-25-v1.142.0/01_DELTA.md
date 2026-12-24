Delta: LibKa0s v1.141.0 -> v1.142.0

Item B2 of the pre-release remediation round 2 (2026-12-25), on `feat/2026-12-25-pre-release-remediation-2`.
The owner pre-approved the pre-release check's remediations. This is a non-interactive, payload-only run:
no adoption interview was held, nothing new was adopted and no GitHub issue was filed. The new
surfaces are listed in `02_CANDIDATES.md` as deferred to the addon's next settings coverage pass.

## Step 0. Pre-flight (this addon)

    head -1 docs/revendor/2026-12-24-v1.141.0/01_DELTA.md
    -> Delta: LibKa0s v1.140.1 -> v1.141.0
    git show 2bf64d4^:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'
    -> ... v1.140.1

`2bf64d4` (IS-TOY-1) is the v1.141.0 re-vendor; the base the bundle states matches. No correction owed.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.141.0 (MIT).
    c=$(git log -1 --format=%H -- libs/LibKa0s tests/_kit)   # 2bf64d4 IS-TOY-1
    git show "$c:CLAUDE.md" | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'
    -> ... v1.141.0

The two agree. Base **v1.141.0**. The tag v1.142.0 is pushed
(`git -C ../LibKa0s ls-remote --tags origin v1.142.0` -> `fbbd6953 refs/tags/v1.142.0`; commit
`5c3c73b7`). The payload was taken with
`git -C ../LibKa0s archive v1.142.0 LibKa0s testkit tools | tar -x`.

    git -C ../LibKa0s diff --stat v1.141.0 v1.142.0 -- LibKa0s testkit tools
    -> LibKa0s/Callout.lua               | 53 ++++++++++++++++++++++++++++-------
       LibKa0s/CalloutSettings.lua       | 22 ++++++++++++++-
       LibKa0s/Feed.lua                  |  8 +++++-
       LibKa0s/FeedInput.lua             | 12 ++++++--
       LibKa0s/FeedModel.lua             |  7 ++++-
       LibKa0s/Toast.lua                 | 59 +++++++++++++++++++++++++++++++++++----
       LibKa0s/WaypointArrow.lua         | 25 +++++++++++++++--
       LibKa0s/WaypointArrowSettings.lua | 17 +++++++++--
       8 files changed, 177 insertions(+), 26 deletions(-)

No file added or removed; `testkit/` and `tools/` did not move.

## 3b. Actual version

Before the copy the payload matched v1.141.0 exactly:
`diff -rq <v1.141.0 extract>/LibKa0s libs/LibKa0s` printed only
`Only in .../media/sounds: callout` (the sounds prune), and `diff -rq <extract>/testkit tests/_kit`
printed nothing. Claim and bytes agree.

## 3c. Per-file minor delta (files whose minor moved; every other file unchanged)

| File | old | new |
|---|---|---|
| Callout.lua | `LibKa0s-Callout-1.0`, 8 | 9 |
| CalloutSettings.lua | `SETTINGS_MINOR` 7 | 8 |
| Toast.lua | `LibKa0s-Toast-1.0`, 5 | 6 |
| Feed.lua | `LibKa0s-Feed-1.0`, 5 | 6 |
| FeedModel.lua | `MODEL_MINOR` 9 | 10 |
| FeedInput.lua | `INPUT_MINOR` 3 | 4 |
| WaypointArrow.lua | `LibKa0s-WaypointArrow-1.0`, 5 | 6 |
| WaypointArrowSettings.lua | `SETTINGS_MINOR` 3 | 4 |

Command: Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml`. No cross-major skew.

## 3d. Diffs

After `cp -r`, before the prune: `diff -rq --strip-trailing-cr <extract>/LibKa0s libs/LibKa0s` and
`diff -rq <extract>/testkit tests/_kit` both empty. After the prune the only difference is
`Only in <extract>/LibKa0s/media/sounds: callout` (no `LibKa0s sounds:` line, so no pack ships).

## 3e. Consumption map

Item Search looks up `LibKa0s-WaypointArrow-1.0` (`core/Database.lua`, `modules/ItemSearchWaypoint.lua`).
It looks up none of `LibKa0s-Callout-1.0`, `LibKa0s-Toast-1.0` or `LibKa0s-Feed-1.0`:

    grep -rlnE 'LibKa0s-(Callout|Toast|Feed)-1.0' --include='*.lua' . | grep -vE '^\./(libs|tests/_kit)/'
    -> (nothing)

## 3f. Kit revision

    grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua
    -> 81 and 81

The kit did not move. Both payloads are still copied whole, together (the pairing rule).

## 3g. Contract delta

Only WaypointArrow moved among the majors Item Search consumes. Read
`docs/api/WaypointArrow/version-6.4.1-docs.md` against `version-5.3.1-docs.md` at the tags:
the change is additive (the `alpha` setting, `ALPHA_MIN`/`ALPHA_MAX`/`ALPHA_STEP`, the Arrow opacity row).
Line 27: "A host whose `paths` names no `alpha` draws no row." Line 33: "What a consumer owes at its
re-vendor: nothing in code unless it adopts."

Item Search's `WP.PATHS` (`modules/ItemSearchWaypoint.lua:50`) is a hand list that names no `alpha`,
so `ConfigureFrom` reads the default 1 (today's draw) and `SettingsRows` builds no row. No test pins
`MODULES.WaypointArrow` 5 or `WaypointArrowSettings` 3 (`grep -rn 'WaypointArrow' tests/*.lua`).

**Blockers:** one test, no code. `tests/test_item_search_settings.lua` ("the defaults are the
spec's") walked every key of `Arrow.DEFAULTS` and asserted the profile default under `arrow.` equals
it. The new `alpha` key has no Item Search path, row or default, so the case went red after the copy
(`alpha (expected 1, got nil)`, 972 passed / 1 failed). Fixed in this commit: the loop now checks the
keys Item Search names a path for (a `FromSkin` companion rides its base's path) and asserts that a
key with no path has no default. It still goes red if a pathed key loses its default or drifts
from the library's value. Adding `arrow.alpha = 1` instead would have created a default that nothing
reads; that belongs with the deferred adoption (`02_CANDIDATES.md`).

## 3h. Unrecorded tags

Step 3h's listing printed nothing: every vendored tag has a bundle. No span bundle.

## 3i. Icons

`LibKa0s icons: all (icon browser).` kept (the Section icons browser offers the whole catalog). The
prune kept every icon. `tests/test_tip_marks.lua:30` opens declared icons only; no whole-catalog loop.

## 3k. Forever

`LibKa0s forever: yes.` kept (850 hits for `ForeverDB|Recipes|GatherNodes` outside `libs/`). Nothing
pruned. `ItemSearch.toc:30-31` keeps `libs\LibKa0s\LibKa0sForever.xml` directly after
`libs\LibKa0s\LibKa0s.xml`.
