# Analysis — 20261128-003221

- **Addon:** Ka0s Item Search 0.1.0
- **Verdict:** green
- **Commit:** fba9863 (master, clean tree)
- **Previous run:** none — this is the first

## Headline

The scaffold's first record is green on all four suites under the Forever kit profile (pinned by
`tests/client_pin.lua`): lint 0/0, 129 of 132 cases passed with three skips, three offline perf
scenarios recorded, and no function above CCN 12. Nothing to act on; this run is the baseline every
later bundle diffs against. It is not a release record: `v0.1.0` is tagged only after the Item
Search port lands and a later release run is green.

## Suites

| Suite | Status | Result | Artifact | Moved since none |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 43 files | [`lint.txt`](lint.txt) | first run |
| tests | pass | 129 passed, 3 skipped, 0 failed, 132 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | first run |
| perf | pass | 3 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | first run |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | first run |

| Metric | Value |
|---|---|
| Total NLOC | 2688 |
| Functions | 493 |
| Avg NLOC / function | 4.2 |
| Avg CCN | 1.9 |
| Max CCN | 12 (`W.Render`, `modules/Window.lua`) |
| Avg tokens / function | 34.1 |
| Warnings (CCN > 15) | 0 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |

The three skips: the kit's diagnostics-contract case for an addon that opts out of the report
turning logging on (this addon keeps the default, so it does not apply), and `test_vendor_sync`'s two
payload cases. LibKa0s v1.119.0 was vendored from its release branch before the tag exists, so the
suite's probe (`v1.119.0:LibKa0s/Core.lua`) answers nothing and the comparison is a declared skip
until the tag is cut; the runner's 100755 case runs and passes. A skip is not a pass at the release
gate, so the tag waits on the LibKa0s tag and a re-run.

`W.Render`'s CCN of 12 is `and`/`or` defaulting on the mode word and body line, not branching.
`windowRenderOff` (0.00059 ms, 0 api calls per iteration) against `settingsRead` (0.00052 ms) is the
zero-overhead evidence for the gated perf bracket (performance-§9).

## What moved

First run — nothing to diff against; every figure above is a baseline reading.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2026-11-28, by hand (scaffold record, not a tag)
- **Files reviewed:** test mode in `core/ItemSearch.lua` and its strip and sample line in
  `modules/Window.lua`; there is no simulator (design ruling R7)
- **Commits since the previous release touching them:** none — no previous release
- **Note:** test mode marks the window and shows one sample line; the canned item set and its
  verdicts arrive with the Item Search port.

## Actions

- Re-run after LibKa0s v1.119.0 is tagged, so `test_vendor_sync` compares the payloads, and drop the
  suite's pre-tag `probe` opt.
