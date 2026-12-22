# Decisions: LibKa0s v1.137.0 -> v1.138.0

Pre-decided by Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/` (the owner's rulings R1-R18
in `inputs/OWNER_DECISIONS.md` and `04_EXECUTION_PLAN.md` M2). No interview was held, and no GitHub
issue was filed.

| # | Decision | Where |
|---|---|---|
| B1 Icon crop API | adopt: this run | IR-IS-ADOPT (icon crop sites, §1.4) and IR-IS-T3 (item icons) |
| B2 TooltipBlock roles | adopt: this run | IR-IS-T5 (R16) |
| B3 Shared waypoints | adopt: this run | IR-IS-ADOPT (#141 with the settings migration, R14) |
| B4 WithdrawLoad | adopt: this run | IR-IS-ADOPT (#155 withdraw) |
| B5 IndexReady, "Indexing..." | adopt: this run | IR-IS-W2 (also the in-game half of blocker 2 in `01_DELTA.md`) |
| B6 ItemSources kinds, ItemSourceCounts | adopt: this run | IR-IS-W6 (lazy tabs, counts first) |
| B7 ReorderPool, IsDragging | adopt: this run | IR-IS-ADOPT (#161) |
| B8 KeepProbe / ViewSwitch | adopt: this run | IR-IS-ADOPT (#160 check) |
| B9 stepReports | deferred, out of scope | not in this run's Item Search items |
| B10 Recipes StartIndexing | deferred, out of scope | the bundle names TradeCraft for #158 |
| C1 VirtualBand | deferred, out of scope | the bundle names Drop Watcher and Character Ledger |
| C2 Export job | deferred, out of scope | Item Search exports nothing |
