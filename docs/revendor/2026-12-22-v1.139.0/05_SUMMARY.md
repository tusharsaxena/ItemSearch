# Summary: LibKa0s v1.138.0 -> v1.139.0

- **Tag:** v1.138.0 -> v1.139.0 (local tag, `d4f23162`), base from the CLAUDE.md provenance line; kit
  revision 81 unchanged. 8 files moved a minor or are new (`01_DELTA.md` 3c: TooltipBlock 5,
  TooltipBlockRoles 2, WidgetsReorder 9, WidgetsReorderPool 2, WidgetsVirtualBand 2, ExportWindow 4,
  ExportChat 1 new, OptionsTabbed 6); no cross-major skew; no span bundle and no base correction.
- **Declarations:** `LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` kept; no sounds
  line. The prune removed the 362 callout sound files the copy brought back (none declared) and no icon;
  the Forever data files stay. The TOC keeps `libs\LibKa0s\LibKa0sForever.xml`. No provenance split, no
  README credit change (every set still ships), no dead stub mirror (`__releaseChrome` absent).
- **Delivered free (class A):** the tooltip role fonts survive another addon's `OnShow` (FU-LK-TIPFONT,
  the creature tooltip header under EllesmereUI); the band's re-entrant redraw fix (FU-LK-VB).
- **Blockers, fixed in the re-vendor commit:** the degraded Options stub gains `KeepOwn` and `KeepDefer`
  (surface parity); the `reportDiagnostics` bytes ceiling moves from 317,300 to 325,000 (measured
  318,605, the library's payload), recorded in `docs/performance.md`.
- **Adopted:** none. **Declined:** none. B1-B3 and C1 deferred, out of scope; no issue filed
  (non-interactive run).
- **Gate:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 867 passed, 0 failed, 1 skipped (868);
  `luacheck .` 0 warnings / 0 errors in 146 files; `tests/perf.lua` exit 0; the 1500-line cap holds
  (largest `tests/test_item_search_window.lua`, 1455).
