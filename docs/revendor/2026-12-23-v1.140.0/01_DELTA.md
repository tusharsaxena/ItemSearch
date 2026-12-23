Delta: LibKa0s v1.139.1 -> v1.140.0

Item LN-RV-ItemSearch of Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`: the re-vendor that
carries LN-LK-01 (the load-time announcer, the owner's request of 2026-12-23) into Item Search. A
non-interactive run: no adoption interview, no issue filed. The one adoption the run's brief names (the
announcer host, `LN-AD-ItemSearch`) is its own commit after this one.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-22-v1.139.1/01_DELTA.md` line 1 states `v1.139.0 -> v1.139.1`; the provenance
line at the parent of the v1.139.1 re-vendor (`0209936`) named v1.139.0. Result: `ok`. No base
correction. (Run for this addon only; the other roster addons are re-vendored by their own items.)

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.139.1 (MIT).

Before the copy, `diff -rq --strip-trailing-cr` against `git archive v1.139.1 LibKa0s testkit` was clean
apart from `media/sounds` (never shipped: no `LibKa0s sounds:` line). Base: **v1.139.1**.

    git -C ../LibKa0s log --oneline v1.139.1..v1.140.0
    -> 2aebed8f LN-LK-REC: v1.140.0's release record (...)
       afe69995 LN-LK-REL: v1.140.0
       2025ef26 LN-LK-01: the load-time announcer (Stepper 2, ForeverDBLoad 3, ForeverDBCreatures 4, Recipes 4)
       72fe34e7 Merge branch 'feat/2026-12-22-ir-followups' (...)
       d82d0b14 SD-FU: sync docs with the IR follow-ups (...)
    diff -rq --strip-trailing-cr <v1.139.1 extract> <v1.140.0 extract>   # LibKa0s and testkit
    -> LibKa0s/ForeverDBCreatures.lua, ForeverDBLoad.lua, Recipes.lua, Stepper.lua differ (nothing else;
       testkit identical)

The tag is local only (`v1.140.0`, commit `2aebed8f`; not pushed).

## 3b. Actual version

The vendored minors before the copy were v1.139.1's (Stepper 1, ForeverDBCreatures 3, ForeverDBLoad 2,
Recipes 3). Line and bytes agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `Stepper.lua` | `MINOR = 1` | `MINOR = 2` |
| `ForeverDBCreatures.lua` | `CREATURES_MINOR = 3` | `CREATURES_MINOR = 4` |
| `ForeverDBLoad.lua` | `LOAD_MINOR = 2` | `LOAD_MINOR = 3` |
| `Recipes.lua` | `MINOR = 3` | `MINOR = 4` |

Every other file is byte-identical. No cross-major skew. Keys: ForeverDB 10.3.2 -> 10.4.3, Recipes
3.2.1 -> 4.2.1, Stepper 1 -> 2.

## 3d. Diffs

After the copy, `diff -rq --strip-trailing-cr` of both payloads against the extract: empty. After the
prune the only difference is `media/sounds` (362 files removed, none declared). Icons: `all (icon
browser)`, nothing pruned.

## 3e. Consumption

Item Search looks up Stepper (`modules/ItemSearch.lua`, `modules/NPCSearch.lua`), ForeverDB
(`core/ForeverDBSetup.lua`) and Recipes (`core/RecipesSetup.lua`): all four moved files are consumed.
Its steppers: the creature index stepper (`modules/NPCSearch.lua`, `PrepareIndexesStep`) and the
recipe idle job (`modules/ItemSearch.lua` `IS.StartRecipeIndex`, `R.StartIndexing`, name
`ItemSearch-recipes`, no `announce` field).

## 3f. Kit revision

81 at both tags; the payloads move together.

## 3g. Contract delta

The ForeverDB 10.4.3 and Recipes 4.2.1 documents, *What changed at this version*: "No member is added
or removed, and every answer is unchanged"; each seam reads only `Announce:Active()` with no host
registered. Stepper 2 adds members and two optional descriptor fields; `New` raises only on an
`announce`/`host` that is not a non-empty string, which Item Search never passes. Item Search keeps no
Stepper stub checked by `Kit.assertSurfaceParity`, and no suite pins the four minors. **Blockers: none.**

One measured side effect, not a contract: the perf ceilings `isLoadFrame1` and `tipHoverLoadFrame`
went over on bytes (6,720 / 4,900 and 5,760 / 4,000; 4,800 and 3,840 at the parent commit, the
library's change alone, three runs the same). Re-measured in this commit (`tests/perf_budgets.lua`).

## 3h. Unrecorded tags

None: every tag the addon vendored has a bundle.

## 3i / 3j. Declarations and whole-folder tests

`LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` kept. `tests/test_tip_marks.lua:30`
opens declared icon files only (all are declared).
