# Decisions: LibKa0s v1.136.0 -> v1.137.0

Pre-decided by Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/` (the owner's rulings in
its `00_OVERVIEW.md` and `04_EXECUTION_PLAN.md` M4). No interview was held, and no GitHub issue was filed.

| # | Decision | Where |
|---|---|---|
| B1 SearchBox clear mark and debounce | adopt: PL-R-ItemSearch | the owner's ruling: the box's "x" replaces the addon's own clear controls |
| B2 ForeverDB scheduler | adopt: PL-R-ItemSearch | the owner's ruling: ForeverDB loads idle after login, once a session, shared |
| B3 DebugLogTiming | adopt: PL-R-ItemSearch | as far as `01_AUDIT.md` section 5 asks; otherwise deferred, out of scope for this run |
| B4 stepReports / CancelReport | adopt: PL-R-ItemSearch | report verbs (performance-§13) |
| B5 VirtualList / LoadingState | adopt: PL-R-ItemSearch | where `01_AUDIT.md` section 5 names a list or a wait |
| B6 Options keep / ViewSwitch / fontPreload | adopt: PL-R-ItemSearch | settings pages are in scope for budgets |
| B7 perf_budget.lua | adopt: PL-R-ItemSearch | a budget scenario per window |
| C1 Stepper | adopt: PL-R-ItemSearch | stepped work <= 5 ms a step |

Anything the audit does not name for Item Search: deferred, out of scope for this run.
