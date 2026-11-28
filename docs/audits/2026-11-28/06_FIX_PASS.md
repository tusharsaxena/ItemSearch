# Fix pass — 2026-11-28 standards audit

What each deviation of this bundle came to in the F1 fix pass on `feat/2026-11-27-itemsearch-split`.
Gate on every commit: 0 failed on both kit profiles, luacheck 0/0, `pytest tools/seeds` 12 passed.

| ID | Outcome | Commit |
|---|---|---|
| IS-01 ForeverDB loads at login, not on first use (`clients-§11`) | open for the owner: either a change to load on the first hover or window open, or a register row ratifying the "a few seconds after login" ruling. Not fixed: either choice is the owner's | — |
| IS-01.1 README and performance.md describe the login load | open with IS-01: they describe today's behavior correctly, and change with whatever IS-01 becomes | — |
| IS-02 `disabledIf` on the arrow's color rows (`options-ui-§17`) | rejected: anti-pattern #74 is a color row grayed while its class-color companion is on, when its alpha is still read. Here the dim holds while TomTom draws the waypoint, and Item Search's arrow, so every part of the swatch, is not drawn at all; the gray is true, and options-ui-§22 keeps `disabledIf` for a row that only matters while a condition holds. If the owner reads §17's sentence as absolute, the library's own `useSkinColors` dim on the same rows is the larger instance (upstream) | — |
| IS-03 README angle-bracket placeholder | fixed | IS-F1.9 `e9b3d85` |
| IS-04 README omits the General page's Keybindings tab | fixed | IS-F1.9 `e9b3d85` |
| IS-05 slash-dispatch.md lacks `search`; "20 commands" | fixed | IS-F1.9 `e9b3d85` |
| IS-06 TOC lines silent on shared-event rows | fixed | IS-F1.8 `6ef130d` |
| IS-07 conformance step 8 presses one binding | fixed: both buttons, disabled and under the perf hold | IS-F1.7 `9c6217a` |
| IS-08 the ForeverDB stub's parity claim | fixed: the case exists now | IS-F1.2 `04778bb` |
| IS-09 forever-quirks.md's scaffold-era sentence | fixed: the two open probes listed | IS-F1.9 `e9b3d85` |
| IS-10 undated hand counts in the hub | fixed: a rule with a dated count; the cap census points at RESULTS.md | IS-F1.9 `e9b3d85` |
| IS-11 `.pytest_cache` not in `.pkgmeta` | fixed | IS-F1.9 `e9b3d85` |
| IS-12 `docs/seed-research/` not in documentation-§3's frozen list | upstream (the standard) | — |
| IS-13 v1.119.0 not tagged; vendor sync skips | open: G1 cuts the tag, then the two cases run | — |
| IS-14 real creature names in test mode's sample data | open for the owner (keep, or rename to invented names) | — |
| IS-15 §11's declaration and Retail test for a Forever-only addon | upstream (the standard) | — |
| IS-16 61 `dw`-prefixed private fields | partly: the `dw.tipRule` comment and the `ctx.dwSection*` fields renamed (IS-F1.4 `d1afe90`); the rest is left for the owner to pick a prefix (`is` reads as a boolean predicate: `isOpen`, `isHot`) | IS-F1.4 `d1afe90` |
