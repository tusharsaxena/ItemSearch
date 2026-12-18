Delta: LibKa0s v1.135.0 -> v1.136.0

The payload is the LibKa0s tag `v1.136.0` (annotated tag `af203356`, commit `5784a3c9`), a **local** tag cut on
the library's run branch `feat/2026-12-18-npc-search` and not yet pushed. It is taken with
`git -C ../LibKa0s archive v1.136.0 LibKa0s testkit`, never the working tree. This is the Item Search
re-vendor of the NPC Search run (Ka0sAddonsCommonTasks `docs/2026-12-18-NPC_SEARCH/`, item NS-IS-00, branch
`feat/2026-12-18-npc-search`, ItemSearch#10). No owner is present and no adoption interview is held: the
run's spec (`03_SPEC.md` §3-§5) decides, and adopting the new creature lookups is the rest of the run
(NS-IS-01 onward).

The copy was begun by an earlier builder of this item that a PC crash interrupted before it committed. Its
uncommitted tree was read and checked against the tag before this bundle was written (see *Base*), so the
bundle records the copy as found and verified, not as re-done.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-16-v1.135.0`, states base v1.134.0 on line 1, and the commit that
vendored v1.135.0 (`eefbc0c`, R8B-RV1) has a parent `CLAUDE.md` naming v1.134.0. It agrees; no correction is owed.

## Base (3a) and actual version (3b)

- Before this item, `CLAUDE.md:47` read `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.135.0 (MIT).`
  Base: **v1.135.0**.
- After the copy, `diff -rq --strip-trailing-cr` of the v1.136.0 archive against `libs/LibKa0s` and
  `tests/_kit` prints only `Only in .../LibKa0s/media/sounds: callout`: the undeclared sound pack, which Item
  Search has never carried and keeps out, as on master. The payload is v1.136.0's.

## What arrived

`git -C ../LibKa0s log --oneline v1.135.0..v1.136.0`: NS-LK-01 `30d203be` (the ForeverDB creature lookups),
NS-LK-REL `290b2484` and `5784a3c9` (the release and its record). `git diff --stat v1.135.0 v1.136.0 --
LibKa0s testkit tools`: 5 files (`ForeverDB.lua`, `ForeverDBCreatures.lua` new, `LibKa0s.xml`,
`testkit/framework.lua`, `testkit/mock_foreverdb.lua`). One payload file added (`ForeverDBCreatures.lua`,
loaded by `LibKa0s.xml` directly after `ForeverDB.lua`), none removed, no major new, no `NEEDS_*` floor raised.

## Per-file minors that moved (3c)

| File | Old | New |
|---|---|---|
| `ForeverDB.lua` | 6 | 7 |
| `ForeverDBCreatures.lua` | (new) | `CREATURES_MINOR = 1`, paired on the shell's minor |

The key the library's docs name is **7.1** (`docs/api/ForeverDB/version-7.1-docs.md`). No file is behind:
no cross-major skew.

## Consumption map (3e)

Item Search consumes the moved major: `LibKa0s-ForeverDB-1.0` through `core/ForeverDBSetup.lua`
(`NS.ForeverDB`), read by `modules/ItemSearch.lua` (the gate and first-use load), the item model and
`modules/Diagnostics.lua:52` (`FullCost`). Nothing reaches a 7.1 member yet; NS-IS-01 onward does.

## Kit revision and pairing (3f)

`Kit.VERSION` moves **76 -> 77** (`tests/_kit/framework.lua`), in the same commit as the library, as the
pairing rule requires (both payloads are copied whole, so this holds by construction). Revision 77 only
adds invented fixture rows to `tests/_kit/mock_foreverdb.lua` for the creature tables; every earlier answer
is unchanged.

## Re-pins owed

- `grep -rn -i 'minor\|1\.135' tests/*.lua` (outside `_kit`) finds no suite pinning `ForeverDB` 6 or kit 76.
  `tests/perf.lua:150` names "minor 6's ItemSources" in a comment explaining a measured ceiling; it pins
  nothing and stays true of the measurement it describes.
- **Surface parity.** `tests/test_surface_parity.lua:79` holds the library-absent ForeverDB stand-in
  (`core/ForeverDBSetup.lua`) to the live library's whole surface, so minor 7.1's fourteen members are owed
  there. The stand-in gains them with the all-absent answers of the library's *Degradation* section
  (`version-7.1-docs.md`): `DropsOf`, `SkinsInto`, `VendorItems` -> `{}, nil`; `QuestsOf`, `SearchNPCs`,
  `SearchQuests` -> `{}`; `PrepareIndexes` -> `false, "missing"`; `IndexStatus` -> `{}`; `Services`, `Rare`,
  `Money`, `ItemPrice`, `Trains`, `QuestInfo` -> nil. Its header now cites `version-7.1-docs.md`.

## Contract delta (3g)

- **ForeverDB minor 7** adds no public member and moves no answer; it publishes the private `lib.__fdbKit`
  readers the new file uses and makes `__reset()` forget the creature indexes too.
- **Blockers:** none. Every member Item Search reaches answers as minor 6's did.

## Unrecorded vendored tags (3h)

Every vendored tag since the horizon has a bundle (v1.135.0 at `2026-12-16-v1.135.0`). No span bundle.

## The icon declaration (3i)

`CLAUDE.md:48` `LibKa0s icons: all (icon browser).` is kept. No icon moved between the tags; the only
difference from the archive is the undeclared `media/sounds/callout` pack, kept out as before. README
credits unchanged.

## Tests that assume the whole icon folder (3j)

None new.
