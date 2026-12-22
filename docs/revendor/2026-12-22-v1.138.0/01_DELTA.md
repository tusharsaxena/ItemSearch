Delta: LibKa0s v1.137.0 -> v1.138.0

Item IR-RV-ItemSearch of Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/` (M2, the Item
Search redesign's re-vendor). A non-interactive run: no interview, no issue filed; adoption happens in
this run's IR-IS items.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-20-v1.137.0/01_DELTA.md` line 1 states `v1.136.0 -> v1.137.0`; the provenance
line at the parent of the v1.137.0 re-vendor (`18f36b4`) named v1.136.0:

    git show 18f36b4^:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'
    -> Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.136.0

Result: `ok`. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.137.0 (MIT).

Cross-check: the last payload commit is `18f36b4` (PL-RV-ItemSearch: re-vendor LibKa0s v1.137.0), and
its CLAUDE.md names v1.137.0; no CLAUDE.md commit since. The payload before this copy matched
`git archive v1.137.0 LibKa0s testkit` file for file (`diff -rq`), apart from `media/sounds/callout`,
which the addon never shipped (no `LibKa0s sounds:` line means none). Base: **v1.137.0**.

    git -C ../LibKa0s log --oneline v1.137.0..v1.138.0        # 22 commits
    git -C ../LibKa0s diff --stat v1.137.0 v1.138.0 -- LibKa0s testkit
    -> 42 files changed, 4992 insertions(+), 1255 deletions(-)

The tag is local only (`v1.138.0` at `7ad5fbc1`; `git ls-remote --tags origin v1.138.0` prints nothing).

## 3b. Actual version

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR ...' libs/LibKa0s/*.lua` before the copy gave the v1.137.0
minors (for example TooltipBlock 3, Widgets 34, ForeverDB 8, Recipes 2). The line and the bytes agreed.

## 3c. Per-file minor delta (files in the tag's LibKa0s.xml and LibKa0sForever.xml that moved)

| File | old | new |
|---|---|---|
| CoreIcon.lua | (new) | ICON_MINOR 1 |
| TooltipBlock.lua | 3 | 4 |
| TooltipBlockRoles.lua | (new) | ROLES_MINOR 1 |
| FeedModel.lua | 8 | 9 |
| FeedRow.lua | 8 | 9 |
| WaypointArrowProvider.lua | (new) | PROVIDER_MINOR 1 |
| SkinPaintExtras.lua | 19 | 20 |
| SkinPaintTitle.lua | (new) | TITLE_MINOR 1 |
| SkinPaintControls.lua | 21 | 22 |
| SkinEUI.lua | 5 | 6 |
| Widgets.lua | 34 | 35 |
| WidgetsReorder.lua | 7 | 8 |
| WidgetsAutocomplete.lua | 8 | 9 |
| WidgetsHeader.lua | 7 | 8 |
| WidgetsReorderPool.lua | (new) | POOL_MINOR 1 |
| WidgetsVirtualBand.lua | (new) | BAND_MINOR 1 |
| Export.lua | 1 | 2 |
| ExportWindow.lua | 2 | 3 |
| DebugLog.lua | 26 | 27 |
| DebugLogDiagnostics.lua | 18 | 19 |
| Options.lua | 42 | 43 |
| OptionsFlow.lua | 4 | 5 |
| OptionsIdSuggest.lua | 2 | 3 |
| OptionsIdList.lua | 9 | 10 |
| OptionsTabbed.lua | 4 | 5 |
| OptionsScroll.lua | 14 | 15 |
| OptionsNav.lua | 7 | 8 |
| OptionsIconChooser.lua | 2 | 3 |
| IconBrowserWindow.lua | 3 | 4 |
| ForeverDB.lua | 8 | 10 |
| ForeverDBCreatures.lua | 2 | 3 |
| ForeverDBLoad.lua | 1 | 2 |
| Recipes.lua | 2 | 3 |
| RecipesForever.lua | 1 | 2 |

    for f in $(git -C ../LibKa0s show v1.138.0:LibKa0s/LibKa0s.xml | grep -oE 'file="[^"]+\.lua"' | cut -d'"' -f2) \
             $(git -C ../LibKa0s show v1.138.0:LibKa0s/LibKa0sForever.xml | grep -oE 'file="[^"]+\.lua"' | cut -d'"' -f2); do
      ... old: grep the vendored file; new: git show v1.138.0:LibKa0s/$f ...; done

Every other file is at its v1.137.0 minor. No file was behind its old minor: no cross-major skew.

New at this tag: `LibKa0sForever.xml`, a second aggregate. `ForeverDB.lua`, `ForeverDBCreatures.lua`,
`ForeverDBLoad.lua`, `Recipes.lua`, `RecipesForever.lua` and `GatherNodes.lua` load from it and
`LibKa0s.xml` no longer lists them (LibKa0s#153, `library-stack-§7` *The Forever data opt-in*).

## 3d. Both diffs

    diff -r --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s   -> empty (after the copy, before the prune)
    diff -r                     <scratch>/LibKa0s libs/LibKa0s   -> empty
    diff -r --strip-trailing-cr <scratch>/testkit tests/_kit     -> empty
    diff -r                     <scratch>/testkit tests/_kit     -> empty

No `Only in libs/LibKa0s` line: no file was removed upstream. After the prune the only difference is
`media/sounds/callout` (no sounds line, so none ship).

## 3e. Consumption map

    grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v 'libs/' | grep -v 'tests/'

Env, Verdict (`core/Constants.lua`, `defaults/Profile.lua`, `core/VerdictSetup.lua`), IconBrowser, Bus,
Compat, Core, DebugLog, ForeverDB, Pool, Media, Widgets (`core/WidgetsSetup.lua`,
`settings/ItemSearchPage.lua`, `modules/Wowhead.lua`), Perf, Lifecycle, Recipes, Skin
(`core/SkinSetup.lua`, `modules/Diagnostics.lua`), Launcher, Stepper (`modules/ItemSearch.lua`,
`modules/NPCSearch.lua`), TooltipBlock (`modules/ItemSearchKey.lua`, `modules/ItemSearchTip.lua`,
`modules/NPCSearchTip.lua`), WaypointArrow (`modules/ItemSearchWaypoint.lua`), Tooltip
(`modules/RowTooltip.lua`), Options (`settings/OptionsSetup.lua`), Slash, Schema. Unconsumed majors in
the payload: Callout, Charts, Export, Feed, Glow, Item, Role, Sim, Toast (as at v1.137.0).

## 3f. Kit revision, and the pairing rule

    grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua
    -> 81 (tag) / 78 (before)

Both payloads move together in one commit (the kit-revision pairing rule, satisfied by the whole-folder
copy). Revision 80 carries the `LibKa0s forever:` declaration and `Loader.libKa0sFiles`.

## 3g. Contract delta, and the blockers

Majors both moved and consumed: TooltipBlock, Widgets, Skin, Options, DebugLog, IconBrowser, ForeverDB,
Recipes, WaypointArrow (a new file), Core (a new file). No `__Attach*` site in the addon:

    grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit   -> none

### Blockers (fixed in this bundle's commit, as far as needed to go green)

1. **The Forever aggregate.** The ForeverDB and Recipes majors no longer load from `LibKa0s.xml`
   (CHANGELOG v1.138.0, *The Forever data opt-in*, "What a consumer owes"). Without the second
   aggregate Item Search has no ForeverDB reader at all. Fixed: `LibKa0s forever: yes.` under the icons
   line in `CLAUDE.md`, `libs\LibKa0s\LibKa0sForever.xml` in `ItemSearch.toc` directly after
   `libs\LibKa0s\LibKa0s.xml`, and the runners (`tests/run.lua`, `tests/loader.lua`, `tests/perf.lua`)
   and two suites that read `LibKa0s.xml` alone (`tests/test_loadorder.lua`, `tests/test_locale.lua`)
   moved to the kit's `Loader.libKa0sFiles()`.
2. **SearchItems never builds once a host steps** (ForeverDBCreatures 3, LibKa0s#156;
   `docs/api/ForeverDB/version-9.3.2-docs.md` and `version-10.3.2-docs.md`, *The item-name index is
   stepped*, against `version-8.2.1-docs.md`'s first-use build). Item Search steps the creature indexes
   (`modules/NPCSearch.lua`), so a name search before `itemNames` is built now answers nothing; seven
   window, header-marks and fold cases went red (expected 3 matches, got 0). Fixed in the suites only:
   their setups call `PrepareIndexes()` after the load, and `tests/perf_budgets.lua` waits for
   `IndexReady("itemNames")`. **The in-game half is not fixed here**: a search typed in the first frames
   after the load shows no matches until it is typed again. The "Indexing..." note and the search again
   once ready are IR-IS-W2 of this run (adopt: this run). `IS.WarmNames`' `SearchItems("zz", 1)` warm now
   builds nothing (the stepped run builds the index); IR-IS-W2 retires it.
3. **Stub parity.** Three degraded stubs gained the new members `Kit.assertSurfaceParity` reads:
   Options `KeepProbe` (Options 43, `docs/api/Options/version-43.5.48.5.7.3.10.19.5.2.4.22.4.15.8.5.8.9.15.4.1.2.6.3-docs.md` "What a consumer owes"),
   ForeverDB `IndexReady`, `ItemSourceCounts` and `WithdrawLoad` (their *Degradation* section:
   `IndexReady()` -> `false, "missing"`, the others nil), Recipes `IndexStep`, `IndexReady` (`true, nil`
   with no data file) and `StartIndexing` (nil).
4. **Perf ceilings** (`tests/perf_budgets.lua` and `tests/perf.lua`): the library's figures moved, no
   host code; recorded in `docs/performance.md` *The LibKa0s v1.138.0 re-vendor*.

Not a blocker: `FullStatus()` may now answer `"failed"` (ForeverDB 9). `IS.TryFull` asks only
`== "loaded"` and `~= "available"`, so a failed Full is already treated as not loading this session.

## 3h. Tags vendored and never recorded

    (the audit's walk since the store's horizon 2026-11-28, plus the CLAUDE.md commits that roll the line)
    grep -vxF -f recorded.txt vendored.txt   -> empty

Nothing to back-fill; no span bundle.

## 3i. The declarations

    grep -n 'LibKa0s icons:\|LibKa0s sounds:\|LibKa0s forever:' CLAUDE.md
    -> 48: LibKa0s icons: all (icon browser).       (kept: the Section icons rows' browser, IS-7)
    -> 49: LibKa0s forever: yes.                    (new: the addon reads ForeverDB and Recipes)

No sounds line (none ship). The forever line sits directly under the icons line, as the kit's
`VendorSync.foreverDeclaration` requires where there is no sounds line. Decided by the bundle
(`04_EXECUTION_PLAN.md` M2, IR-RV-ItemSearch).

## 3j. Tests that assume the whole icon folder

    grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'
    -> tests/test_tip_marks.lua:30 (reads a declared icon's size; icons are `all`, so it stays)

None to fix.
