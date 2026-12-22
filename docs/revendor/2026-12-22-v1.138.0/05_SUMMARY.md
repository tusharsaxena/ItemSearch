# Summary: LibKa0s v1.137.0 -> v1.138.0

- **Tag:** v1.137.0 -> v1.138.0 (local tag, `7ad5fbc1`), base from the CLAUDE.md provenance line; kit
  revision 78 -> 81. 34 files moved a minor or are new (`01_DELTA.md` 3c); no cross-major skew; no span
  bundle and no base correction.
- **Declarations:** `LibKa0s icons: all (icon browser).` kept; `LibKa0s forever: yes.` written under it;
  no sounds line. The prune removed 362 sound files (the callout packs, none declared) and no icon; the
  Forever data files stay. No provenance split, no README credit change (every set still ships), no dead
  stub mirror (`__releaseChrome` absent).
- **TOC:** `libs\LibKa0s\LibKa0sForever.xml` directly after `libs\LibKa0s\LibKa0s.xml`.
- **Delivered free (class A):** the bounded header title (#140), the 0.08 crop in library-drawn icons,
  `FullStatus() == "failed"` already handled, stepped first visits and kept bodies on the settings pages
  (#160), the kit's stepped diagnostics contract.
- **Blockers, fixed in the re-vendor commit:** the Forever aggregate (TOC, declaration, runners on
  `Loader.libKa0sFiles`); SearchItems not building once a host steps (suites and the perf budgets wait for
  the index; the in-game "Indexing..." is IR-IS-W2); stub parity (Options `KeepProbe`, ForeverDB
  `IndexReady`, `ItemSourceCounts`, `WithdrawLoad`, Recipes `IndexStep`, `IndexReady`, `StartIndexing`);
  perf ceilings re-pinned for the library's figures (`docs/performance.md`).
- **Adopted:** none in this commit; B1-B8 are adopt: this run (IR-IS-T3, T5, W2, W6, ADOPT).
- **Declined:** none. B9, B10, C1, C2 deferred, out of scope; no issue filed (non-interactive run).
- **Gate:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 816 passed, 0 failed, 1 skipped (817), the same
  with `--jobs auto` (16 shards); `luacheck .` 0 warnings / 0 errors in 144 files; `tests/perf.lua`
  exit 0 (no check over); the 1500-line cap holds (largest `modules/ItemSearchWindow.lua`, 1383).
