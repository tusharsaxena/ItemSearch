Delta: LibKa0s v1.140.1 -> v1.141.0

Item IS-TOY-1 of Ka0sAddonsCommonTasks `docs/2026-12-24-IS_TOYS/`: the re-vendor that carries LK-TOY-1
(`ForeverDB.IsToy`) into Item Search for IS-TOY-2 (toys in Still need). The owner ruled on 2026-12-24
that v1.141.0 goes into Item Search alone; the other addons pick it up at the next collection-wide
re-vendor. This is a non-interactive run: no adoption interview was held and no issue was filed. The
run is on the branch `feat/2026-12-24-is-toys`.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.140.1 (MIT).

Base: **v1.140.1**, from the provenance line. v1.141.0 has no tag yet: the source is the head of
LibKa0s's `feat/2026-12-24-is-toys` (`93ce128f`, LK-TOY-REC), whose payloads equal the release commit
`e26471e9` (LK-TOY-REL: v1.141.0); `git diff --stat e26471e9 93ce128f` touches only the release record.

    git -C ../LibKa0s diff --stat df4c0da9 93ce128f -- LibKa0s testkit
    -> LibKa0s/ForeverDB.lua      | 313 +++-------
       LibKa0s/ForeverDBSpots.lua | 324 +++++++++ (new)
       LibKa0s/LibKa0sForever.xml |   1 +

Because the tag is not cut, the vendor-sync cases that compare against the tag SKIP until it is
(`./../LibKa0s cannot resolve v1.141.0`); they pass again once the owner's go-ahead cuts it.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| ForeverDB.lua | `LibKa0s-ForeverDB-1.0`, 10 | `LibKa0s-ForeverDB-1.0`, 11 |
| ForeverDBSpots.lua | absent | new secondary on the ForeverDB major, minor 1 |
| LibKa0sForever.xml | | lists ForeverDBSpots.lua |
| every other file | unchanged | unchanged |

No cross-major skew. The testkit is byte-identical between the two (kit revision unchanged).

## 3d. Diffs

After the copy and the prune, `diff -rq --strip-trailing-cr ../LibKa0s/LibKa0s libs/LibKa0s` shows only
`Only in ../LibKa0s/LibKa0s/media/sounds: callout`, and `diff -rq ../LibKa0s/testkit tests/_kit` is empty.

## 3e. Consumption map

ForeverDB is looked up once, by `core/ForeverDBSetup.lua` (NS.ForeverDB). `WorldToMap` and `Spots`
moved to ForeverDBSpots.lua unchanged; the file loads from `LibKa0sForever.xml`, which the TOC and the
test loader already read, so every caller keeps its answers.

## 3g. Contract delta

ForeverDB 11.4.3.1 (`docs/api/ForeverDB/version-11.4.3.1-docs.md:20`): `IsToy(itemID)` is new, true or
false, never nil, and `false` when ForeverDB is unavailable (Degradation, line 1110). Blocker: the
library-absent stand-in in `core/ForeverDBSetup.lua` lacked the member, which
`tests/test_surface_parity.lua` caught ("IsToy is missing"). The stand-in now answers `false`, in this
commit.

## 3i. Icon declaration

`LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` are kept. The prune removed the 362
callout sound files the copy brought back and no icons.
