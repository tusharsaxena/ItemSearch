Delta: LibKa0s v1.138.0 -> v1.139.0

Item FU-RV-ItemSearch of Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/` (M2, the IR follow-ups'
re-vendor). A non-interactive run: no interview, no issue filed.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-22-v1.138.0/01_DELTA.md` line 1 states `v1.137.0 -> v1.138.0`; the provenance
line at the parent of the v1.138.0 re-vendor (`47df452`) named v1.137.0:

    git show 47df452^:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'
    -> Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.137.0

Result: `ok`. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.138.0 (MIT).

Cross-check: the last payload commit is `47df452` (IR-RV-ItemSearch: re-vendor LibKa0s v1.138.0), and
its CLAUDE.md names v1.138.0. Before the copy the payload matched `git archive v1.138.0 LibKa0s testkit`
(`diff -rq`), apart from `media/sounds`, which the addon never ships (no `LibKa0s sounds:` line means
none). Base: **v1.138.0**.

    git -C ../LibKa0s log --oneline v1.138.0..v1.139.0        # 9 commits
    git -C ../LibKa0s diff --stat v1.138.0 v1.139.0 -- LibKa0s testkit
    -> 9 files changed, 2153 insertions(+), 186 deletions(-)

The tag is local only (`v1.139.0` at `d4f23162`; `git ls-remote --tags origin v1.139.0` prints nothing).

## 3b. Actual version

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR ...' libs/LibKa0s/*.lua` before the copy gave the v1.138.0
minors (128 constants; for example TooltipBlock 4, WidgetsVirtualBand 1, OptionsTabbed 5). The line and
the bytes agreed.

## 3c. Per-file minor delta (files in the tag's LibKa0s.xml and LibKa0sForever.xml that moved)

| File | old | new |
|---|---|---|
| TooltipBlock.lua | 4 | 5 |
| TooltipBlockRoles.lua | 1 | 2 |
| WidgetsReorder.lua | 8 | 9 |
| WidgetsReorderPool.lua | 1 | 2 |
| WidgetsVirtualBand.lua | 1 | 2 |
| ExportWindow.lua | 3 | 4 |
| ExportChat.lua | (new) | 1 |
| OptionsTabbed.lua | 5 | 6 |

    for f in $(git -C ../LibKa0s show v1.139.0:LibKa0s/LibKa0s.xml | grep -oE 'file="[^"]+\.lua"' | cut -d'"' -f2); do ...; done

New at this tag: `ExportChat.lua` (listed in `LibKa0s.xml` after `ExportWindow.lua`). The Forever
aggregate's six files did not move. No cross-major skew.

## 3d. Both diffs

    diff -r --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s   -> empty (after the copy, before the prune)
    diff -r                     <scratch>/LibKa0s libs/LibKa0s   -> empty (before the prune)
    diff -r --strip-trailing-cr <scratch>/testkit tests/_kit     -> empty
    diff -r                     <scratch>/testkit tests/_kit     -> empty

No `Only in libs/LibKa0s` line: no file was removed upstream. After the prune the only difference is
`media/sounds/callout` (no sounds line, so none ship).

## 3e. Consumption map

    grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'

Majors looked up: Bus, Compat, Core, DebugLog, Env, ForeverDB, IconBrowser, Launcher, Lifecycle, Media,
Options, Perf, Pool, Recipes, Schema, Skin, Slash, Stepper, TooltipBlock, Tooltip, Verdict,
WaypointArrow, Widgets. Export has no lookup (Item Search exports nothing).

## 3f. Kit revision

    grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua
    -> 81 and 81

The kit did not move; both payloads still travel together (the pairing rule, kit revision 11 or later).

## 3g. Contract delta

Majors both moved and consumed: TooltipBlock (5.2), Widgets (WidgetsReorder 9, WidgetsReorderPool 2,
WidgetsVirtualBand 2), Options (OptionsTabbed 6). Read against `docs/api/TooltipBlock/version-5.2-docs.md`,
`docs/api/Widgets/version-35.4.9.19.3.8.9.9.8.2.3.1.1.1.1.1.2.2-docs.md` and
`docs/api/Options/version-43.5.48.5.7.3.10.19.6.2.4.22.4.15.8.5.8.9.15.4.1.2.6.3-docs.md`, and the tag's
CHANGELOG v1.139.0 "What a consumer owes" lines.

- TooltipBlock 5 re-asserts a held string's role font on the tooltip's `OnShow`. Item Search sets every
  held line through `block:LineFont` (`modules/ItemSearchTip.lua:1187`, `:1215`), so nothing it does is
  undone; its tooltip header and headings now keep their size under EllesmereUI's tooltip skin.
- The pool and band extensions are opt-in; `settings/ItemSearchPage.lua:123` (`W.ReorderPool`) passes
  none of the new options and behaves as at minor 1.
- No `__Attach*` member moved.

### Blockers (fixed in the re-vendor commit)

1. **Options stub parity.** `tests/test_surface_parity.lua` (`Kit.assertSurfaceParity`): "KeepDefer is missing
   (live: function); KeepOwn is missing (live: function)". The degraded Options stub in
   `settings/OptionsSetup.lua` gains `KeepOwn` (answers false) and `KeepDefer` (a part that runs its fill
   now, a no-op done), the library's own answers outside a kept body (`OptionsTabbed.lua` `O.KeepOwn`,
   `O.KeepDefer`).
2. **One perf ceiling.** `tests/perf.lua` exit 1: `reportDiagnostics` bytes 318,605 over 317,300 (three
   runs, the same figure; lines, API calls and frames unchanged). Re-pinned at 325,000 in
   `tests/perf_budgets.lua`, recorded in `docs/performance.md`.

## 3h. Unrecorded vendored tags

None: every tag vendored since the store's first bundle has a bundle (v1.138.0 the newest).

## 3i. The icon declaration

    grep -n 'LibKa0s icons:' CLAUDE.md
    -> 48: LibKa0s icons: all (icon browser).

Kept, directly under the provenance line; `LibKa0s forever: yes.` kept under it, and the TOC keeps
`libs\LibKa0s\LibKa0sForever.xml` after `libs\LibKa0s\LibKa0s.xml`. No sounds line (none ship).

## 3j. Tests that assume the whole icon folder

    grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'
    -> tests/test_tip_marks.lua:30 (reads named icons; every icon ships under `all`)

No blocker.
