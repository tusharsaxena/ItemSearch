# 05 — Final summary: Ka0s Item Search (review 2026-11-28)

*This summary is written as though every change in `02_PROPOSED_CHANGES.md` has been applied and every check in `03_SMOKE_TESTS.md` has passed. It is a template for the PR, not a record of work done. Fill in the bracketed figures from the real runs.*

## Headline

Item Search no longer lets test mode's made-up sources stick to real items after the addon is switched off and on again. Its two most important fallbacks, for a missing ForeverDB reader and a missing verdict engine, are now checked against the real library on every test run. The tooltip block costs less to redraw while you hold the pointer over an item. A few names and comments left over from the move out of Drop Watcher now say what the code does. A version clash between two unreleased LibKa0s builds was fixed in the library and re-vendored.

## Counts

Critical fixed: 0 · High fixed: 0 · Medium fixed: 4 (F-001, F-002, F-003, F-004) · Low fixed: 5 (F-005 to F-009).

Deferred: none planned. F-003's lines memo may be descoped to the Options change alone if checkpoint 3 finds the client does not re-enter the post call often.

## Changes by theme

### T1: Test mode leaves nothing behind (F-001; C-1)

- **What changed:** test mode's stand-down step always empties the per-item cache and the spot memo, whatever was on screen.
- **Why it mattered:** with the window switched off, a stand-down kept the canned reader's invented sources cached under real item ids (Linen Cloth, Copper Ore, Peacebloom, Mild Spices). They then showed as real tooltip data, without the test marker.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`, and `core/ItemSearch.lua` if the owner's ruling on the toggle line changes it.

### T2: Every fallback is held to the live surface (F-002, F-009; C-2, C-8)

- **What changed:** two parity cases cover ForeverDB and Verdict, and `test_disabled` step 6 also asserts no SavedVariables writes on its direct-call pass.
- **Why it mattered:** a member missing from a stub is a crash moved to library-absent installs, and nothing would have gone red.
- **Files:** `tests/test_surface_parity.lua`, `tests/run.lua`, `tests/test_disabled.lua`.

### T3: Cheaper warm hovers (F-003; C-3)

- **What changed:** the tooltip's options are read into one reused table, and an unchanged hover re-paints its kept lines.
- **Why it mattered:** the client rebuilds a held item tooltip several times a second, and each rebuild rebuilt the block (6088.6 B per warm hover offline).
- **Files:** `modules/ItemSearchTip.lua`, `tests/test_item_search_tip.lua`.

### T4: Tidy-up (F-005 to F-008; C-4 to C-7)

- **What changed:** `is.tipRule` and the Auction/Vendor wording in comments, `is`-prefixed private ctx fields, the unused `ItemVerdict` stub member removed, a pure `IS.PeekState` for diagnostics, and the window's search and retry timers ended on close.
- **Files:** `modules/ItemSearchTip.lua`, `modules/ItemSearchVerdict.lua`, `tests/test_item_search_verdict.lua`, `settings/ItemSearchPage.lua`, `core/VerdictSetup.lua`, `modules/ItemSearch.lua`, `modules/Diagnostics.lua`, `modules/ItemSearchWindow.lua`.

### Upstream: LibKa0s release numbering (F-004; U-1)

- **What changed:** LibKa0s's second-merging branch shipped as v1.120.0 with `DebugLogDiagnostics` minor 14 listing both Verdict and Feed. This repo re-vendored it whole.
- **Files here:** `libs/LibKa0s/` (re-vendor only), `tests/_kit/` (re-vendor only), `CLAUDE.md` (provenance line).

## API / behavior changes

- No slash verbs, settings paths, defaults, SavedVariables keys or key bindings change.
- Behavior: after a stand-down, no canned test-mode source survives (C-1).
- If the owner so rules, `/is test` with the window switched off prints one extra line (C-1's owner call).
- Locale: one new string only if the owner picks the extra line.

## Saved-variable / migration notes

None. `NS.SCHEMA_VERSION` stays 1.

## Deprecated-API migrations

None found or needed.

## Performance impact

`itemSearchTipWarm`: **6088.6 B/iter before** (2026-11-28 run) → **[after, same run]**. In-client `tooltipBlock` bucket: **[before capture]** → **[after capture]** (frozen `docs/perf-analysis/<stamp>/` bundles). Leave this section out if T3 is descoped.

## Test and complexity movement

- Pass count: **450 → [452 or 453]**. That is +1 for C-1 and +2 for C-2, with M4-T1's characterization case and the optional C-7 case counted as they land.
- Skipped: 3 → **1**. After the re-vendor, both vendor-sync cases run; the diagnostics opt-out skip remains.
- `docs/test-cases.md` and the README `[tests]` badge moved in each count-moving commit.
- Watch list: `modules/ItemSearchTip.lua` is expected to stay in the 1000–1500 band (or drop below it if the badge pill is peeled). The next release's regeneration confirms it; this change does not regenerate anything.

## Known follow-ups

- Register Ka0s Item Search in `WowAddonStandards/standards/ADDONS.md`'s In-scope table (Clients `Forever`). The roster tooling (`roster_clients.py`) and the cross-addon pass cannot see it until then. That is an audit and release matter, outside this review's scope.

## Verification evidence

The completed `03_SMOKE_TESTS.md` sign-off table, and the commit range `IS-R1..IS-R6` on `feat/2026-11-27-itemsearch-split`.

## Suggested PR description

```
Item Search: review fixes (docs/reviews/2026-11-28)

- Test mode's stand-down always empties the canned cache, so no invented source
  survives as real tooltip data (F-001).
- Parity cases for the ForeverDB and Verdict stand-ins; test_disabled step 6
  also asserts no SavedVariables writes on its direct-call pass (F-002, F-009).
- A warm tooltip rebuild reuses its options and lines (F-003; itemSearchTipWarm
  6088.6 -> [n] B/iter).
- Drop Watcher leftovers in names and comments, the unused ItemVerdict stub
  member, a pure state read for diagnostics, and the window's timers ended on
  close (F-005..F-008).
- Re-vendor LibKa0s v1.120.0, which resolves the two divergent v1.119.0
  payloads (F-004).

Tests: 450 -> [n] passed, 0 failed; luacheck 0/0; seeds 12 passed.
```
