Delta: LibKa0s v1.119.0 -> v1.120.0

The payload is the LibKa0s tag `v1.120.0` (merge `26e9ee7b`, "v1.120.0, the Item Search split's
follow-ups"). Commit `c4e6768` ("I1: re-vendor LibKa0s v1.120.0") copied both payloads whole into
`libs/LibKa0s/` and `tests/_kit/` from the release branch at `05f424ee` before the tag was cut,
and rolled the provenance line. It wrote no bundle. This one is written after the fact, on
2026-11-28, by task T8 of `docs/superpowers/plans/2026-11-28-second-pass-fixes.md` (audit
`docs/audits/2026-11-28-2/`, IS-22). The adoption was the issue-fix run's own (tasks I1), so there
was no interview and no GitHub issue.

## Base
- `CLAUDE.md` before the copy (`git show c4e6768^:CLAUDE.md`, line 46): `Bundles
  [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.119.0 (MIT).`
- The payload at `c4e6768^` is v1.119.0's: `diff -rq --strip-trailing-cr` of
  `git -C ../LibKa0s archive v1.119.0 LibKa0s testkit` against it prints only the icons the
  declaration prunes. `d6e0364` (a pre-tag branch HEAD) sits under the v1.119.0 line, not a tag of
  its own.
- v1.119.0 was vendored at birth (`58e7d55`), not re-vendored, so there was no store before this
  bundle. v1.120.0 is the one re-vendored tag, and this bundle records it: no span bundle and no
  base correction.

## What arrived
`git -C ../LibKa0s log --oneline v1.119.0..v1.120.0`:
```
26e9ee7b Merge feat/2026-11-28-issue-fixes: v1.120.0, the Item Search split's follow-ups (#107 #108 #109 #110 #111)
05f424ee L6: v1.120.0's release record (bundle 20261128-140211, ANALYSIS, RESULTS row, release-notes lines)
df1b9704 L6: v1.120.0 release record
85d8b374 L5: docs/validate-seeds.md gains the retail-classes and forever-classes flavors (LibKa0s#109)
eccd4616 L5: the class-list seed contract, tools/seeds/classseeds.py (LibKa0s#109)
197783ad L4: the read seam: a Verdict host names only its own reads, Sim:Cover wraps the rest (LibKa0s#111)
100af8bc L3: kit revision 67, vendor-sync skips a tag the sibling cannot resolve (LibKa0s#110)
7d6e17de L2: StandUp{ lazy = true } defers the first gear read to the first ask (LibKa0s#108)
3ef9d86d L1: the weight slider runs -5..20 and stretches to a stored weight (LibKa0s#107)
```
`git -C ../LibKa0s diff --stat 05f424ee v1.120.0 -- LibKa0s testkit` is empty: the branch the copy
came from carries the tag's payload byte for byte.

## Per-file minors that moved
```
Verdict.lua          MAJOR "LibKa0s-Verdict-1.0", MINOR 1 -> 3  (#108 lazy stand-up, #111 read seam)
VerdictGear.lua      GEAR_MINOR 1 -> 2                          (#108 the first gear read deferred)
VerdictSettings.lua  SETTINGS_MINOR 1 -> 2                      (#107 weight slider -5..20)
Sim.lua              MAJOR "LibKa0s-Sim-1.0", MINOR 5 -> 6      (#111 Sim:Cover)
```
`git -C ../LibKa0s diff --stat v1.119.0 v1.120.0 -- LibKa0s testkit` lists seven files: the four
above and `testkit/README.md`, `testkit/framework.lua`, `testkit/vendor_sync.lua` (+194 / -44). No
file added or removed, and `LibKa0s.xml` is unchanged.

## The library issues
- **LibKa0s#107:** the Comparison page's weight slider runs -5..20 and stretches to a stored weight
  outside that range (`VerdictSettings.lua`).
- **LibKa0s#108:** `StandUp{ lazy = true }` defers the first gear read to the first ask, which reads
  quietly; a gear event before it still announces (`Verdict.lua`, `VerdictGear.lua`).
- **LibKa0s#110:** kit revision 67: the vendor-sync cases skip a tag the sibling `../LibKa0s`
  cannot resolve, instead of failing (`testkit/vendor_sync.lua`).
- **LibKa0s#111:** the read seam: a Verdict host names only its own reads, and `Sim:Cover` wraps
  the engine's other reads while a simulation runs (`Verdict.lua`, `Sim.lua`).
- **LibKa0s#109:** the class-list seed contract, in the library's `tools/seeds/classseeds.py`.
  `tools/` is not a vendored payload, and Item Search keeps no class-list seeds (its own seed
  contract is the recipe table, `tools/seeds/recipes.py`), so nothing of it reaches this repo.

## Diffs
`diff -rq` (with and without `--strip-trailing-cr`) of the tag's `LibKa0s/` against `c4e6768`'s
`libs/LibKa0s/`, and of its `testkit/` against `tests/_kit/`, is empty apart from the icon and
sound files the prune removes. `c4e6768` touches nothing under `libs/LibKa0s/media/`: the
`LibKa0s icons:` line (CLAUDE.md:47, 28 names) is kept, and the prune leaves the 28 declared icons.
No payload file has moved since (`git diff --stat c4e6768 HEAD -- libs tests/_kit` is empty).

## Kit
`Kit.VERSION` 66 -> 67 (LibKa0s#110). Both payloads moved in the one commit, `c4e6768`, so the
pairing rule holds by construction. Until the tag was cut, `test_vendor_sync`'s payload cases were
a declared skip (the ref did not resolve); with the tag cut they pass.

## Consumption
`grep -rnoE 'LibStub\("LibKa0s-(Verdict|Sim)-1\.0", true\)'` outside `libs/` and `tests/_kit/`:
`core/Constants.lua:224`, `core/VerdictSetup.lua:39`, `defaults/Profile.lua:10`. Item Search
consumes `LibKa0s-Verdict-1.0` (the verdict engine behind the badge and the window's verdict panel,
and the Comparison page's `V.Settings`). It has no simulator and never looks up
`LibKa0s-Sim-1.0`, so Sim 6 reaches nothing here. The testkit is the harness.

## Contract notes
- Verdict minor 3: a host's `reads` name only what the host answers itself. Item Search answers
  none, so the read table goes (`d7eafc1`).
- Verdict minor 3 / VerdictGear 2: `StandUp{ lazy = true }` is opt-in; the old eager stand-up
  still works, so nothing broke at the copy. Adopted in `476c38a`.
- `grep -rn KIT_VERSION tests --exclude-dir=_kit` finds nothing, and no suite here pins a minor,
  so the copy re-pinned nothing. `tests/test_vendor_sync.lua` calls `VendorSync.register` bare.

### Blockers
None.
