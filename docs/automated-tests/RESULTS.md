# Automated test results

<!-- Regenerated whole by tests/_kit/run-automated-tests.sh on every run. -->
<!-- This file is OVERWRITTEN IN PLACE — the git history of this one path is the trend line. -->
<!-- Everything here is generated EXCEPT the watch list's Disposition column. -->

One row per run. The frozen evidence for each is in the dated folder beside this file;
the analysis of a given run is its `ANALYSIS.md`.

**`lint` and `tests` gate the run and gate the commit** (`testing-§4`).
**`perf` and `complexity` never fail a run and never block a commit** — they are recorded,
read and compared, not thresholded (`performance-§9`, `performance-§10`).

**The tag is gated on all four suites at `pass`, plus zero functions above CCN 15**
(`automated-tests-§3`, *The release gate*), evaluated by `/dev-copilot:bump-version` from the
`manifest.json` the release run writes — not by this script, whose exit code is unchanged.

A `skip` is a suite that did not run at all. It is never a pass, and at the release gate it is
**NOT EVALUATED** rather than passed: install the tool and re-run. A `—` is a suite that was
not selected, which is a different fact again.

The **Tests** cell reads `passed/skipped/total`.

**Commit** is the short sha the run measured and **Tree** is whether that tree was clean at the
time. Both are read from git by the runner; neither is ever typed. A **dirty** row measured bytes
that no sha can bring back, so it is kept as an experiment honestly labeled rather than dropped —
and a release record is refused outright on a dirty tree, so no release row can be one.

A row reading `unknown` in both cells was recorded before the runner emitted them. That is what
the record holds about those runs — it is not `clean`, and it is not reconstructed from git
archaeology, for the same reason a skip is never a pass (`automated-tests-§4`).

| Run | Commit | Tree | Version | Lint w/e | Files | Tests | Perf | NLOC | Funcs | Avg NLOC | Avg CCN | Max CCN | CCN warn | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| [`20261217-221938`](20261217-221938/) | `cb5be58` | clean | 2.0.0 → 2.1.0 | 0/0 | 111 | 593/1/594 | pass | 22732 | 3067 | 6.8 | 2.6 | 15 | 0 | **green** |
| [`20261210-233442`](20261210-233442/) | `4257667` | clean | 0.1.0 → 2.0.0 | 0/0 | 105 | 552/1/553 | pass | 21411 | 2915 | 6.7 | 2.6 | 15 | 0 | **green** |
| [`20261210-023109`](20261210-023109/) | `27c0aac` | clean | 0.1.0 | 0/0 | 105 | 551/1/552 | pass | 21388 | 2911 | 6.7 | 2.6 | 15 | 0 | **green** |
| [`20261209-220459`](20261209-220459/) | `1c83666` | clean | 0.1.0 | 0/0 | 105 | 550/1/551 | pass | 21366 | 2909 | 6.7 | 2.6 | 15 | 0 | **green** |
| [`20261209-191216`](20261209-191216/) | `1efb0ef` | clean | 0.1.0 | 0/0 | 105 | 549/1/550 | pass | 21309 | 2895 | 6.7 | 2.6 | 21 | 1 | **green** |
| [`20261128-015157`](20261128-015157/) | `da73c74` | clean | 0.1.0 | 0/0 | 99 | 445/3/448 | pass | 19840 | 2588 | 7.0 | 2.6 | 15 | 0 | **green** |
| [`20261128-003221`](20261128-003221/) | `fba9863` | clean | 0.1.0 → 0.1.0 | 0/0 | 43 | 129/3/132 | pass | 2688 | 493 | 4.2 | 1.9 | 12 | 0 | **green** |

## Test suite

**594 cases** — 593 passed, 0 failed, 1 skipped. The generated inventory
[`20261217-221938/test-cases.md`](20261217-221938/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **553 → 594** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 111 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**7 scenarios** from `tests/perf.lua`; the measurements are in
[`20261217-221938/perf.json`](20261217-221938/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `windowRenderOff` | 1000 | 0.01667 | 4.0 | 1656.2 |
| `windowRenderOn` | 1000 | 0.01719 | 6.0 | 1656.9 |
| `settingsRead` | 10000 | 0.00046 | 0.0 | 0.0 |
| `itemSearchTipCold` | 1000 | 0.45648 | 0.0 | 25587.9 |
| `itemSearchTipWarm` | 1000 | 0.21958 | 0.0 | 8523.3 |
| `tooltipFillOnly` | 1000 | 0.00457 | 0.0 | 544.7 |
| `itemSearchTipAsk` | 1000 | 0.02129 | 0.0 | 0.6 |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261217-221938`](20261217-221938/) — **this run's measurement, not its diff.** Max CCN **15** across 3067
functions, **0** of them warned on; 5 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/ItemSearchModel.lua` | 1198 | accepted — the pure model as it moved from Drop Watcher; split by concern if it reaches 1250. Carried forward at the 2.1.0 release run (`20261217-221938`): 1117 → 1198 (IS-9's quest relations), under its trigger; second release run in the band (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `modules/ItemSearchTip.lua` | 1305 | peeled — the badge pill moved to `modules/ItemSearchTipBadge.lua`; 1281 → 1291 from PF-IS-01's bracket note; split by concern if it reaches 1400. Carried forward at the 2.1.0 release run (`20261217-221938`): 1291 → 1305 (IS-7 heading icons, IS-9 quest lines), under its trigger; second release run in the band (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `modules/ItemSearchWindow.lua` | 1357 | **trigger fired at the 2.1.0 release run (`20261217-221938`)**: 1156 → 1357 (the fold MIN-IS +160, the fade FF-2, the folded marker FF-3, the grip lock R8B-GRIP), past the 1250 that was to split the right pane. The split is owed before the next release; second release run in the band (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `tests/test_item_search_tip.lua` | 1271 | accepted — case count, not tangle; split by concern (badge, block, ask) if it reaches 1400. Carried forward at the 2.1.0 release run (`20261217-221938`): 1194 → 1271 (IS-9's quest-line cases), under its trigger; in the band since the 2.0.0 release run, so not newly crossed; second release run in the band (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `tests/test_item_search_window.lua` | 1250 | accepted — case count, not tangle. Carried forward at the 2.1.0 release run (`20261217-221938`): 1249 → 1250; second release run in the band (2.0.0, 2.1.0). Still no split trigger of its own |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

