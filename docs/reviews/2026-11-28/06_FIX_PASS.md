# Fix pass — 2026-11-28 review

What each finding of this bundle came to in the F1 fix pass on `feat/2026-11-27-itemsearch-split`
(after `IS-F1: re-vendor LibKa0s branch HEAD`, `d6e0364`). Gate on every commit: 0 failed on both
kit profiles, luacheck 0/0, `pytest tools/seeds` 12 passed.

| Finding | Outcome | Commit |
|---|---|---|
| F-001 test mode's canned facts survive a stand-down | fixed, test first: the stand-down always runs the off edge | IS-F1.1 `30b9c33` |
| F-002 no parity case for the ForeverDB and Verdict stubs | fixed: the ForeverDB stub against the library's whole surface, the Verdict stand-ins against the members the addon reaches | IS-F1.2 `04778bb` |
| F-003 a warm hover rebuilds everything | partly fixed: `IST.Options()` refills one table (Warm 6088.6 to 5384.6 B/iter, Cold 17113.3 to 16409.3, one run). The lines cache is not taken: the live facts are a fresh table per read, so no identity key is safe, and the rebuild rate is unmeasured in the client. Waits on a `/is perf` capture's `tooltipBlock` bucket | IS-F1.3 `00895f2` |
| F-004 two unreleased "v1.119.0" payloads | open, upstream: LibKa0s's to resolve (whichever branch merges second takes the next minor and `DIAG_MINOR` 14), then a whole re-vendor here | — |
| F-005 names left from the move | fixed: `is.tipRule`, the badge setting's label, `ctx.isSection*`, "the section rows" | IS-F1.4 `d1afe90` |
| F-006 dead `ItemVerdict` stub member | fixed with F-002 | IS-F1.2 `04778bb` |
| F-007 diagnostics moves the state | fixed, test first: `IS.PeekState()`, which the report reads | IS-F1.5 `b5d5248` |
| F-008 timers left after a close | fixed, test first: the retry chain checks a generation a close or a hide moves; `ISW.Close` cancels the debounce. The debounce half was already canceled by the frame's OnHide in the client | IS-F1.6 `28c177e` |
| F-009 step 6 never counts SavedVariables writes | fixed | IS-F1.7 `9c6217a` |
