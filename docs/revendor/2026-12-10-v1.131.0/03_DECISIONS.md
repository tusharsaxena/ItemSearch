# Decisions: LibKa0s v1.130.1 -> v1.131.0

No owner is present. The run's brief (Ka0sAddonsCommonTasks `docs/2026-12-10-PERF_FINDINGS_REMEDIATION/`,
items PF-RV-IS and PF-IS-01) decides on the owner's behalf: adopt only what the run needs (the delta is
PF-LK-01/02/04) and record every other candidate as declined here. The run makes no GitHub writes, so a
decline the command would file as an issue is recorded here instead and listed in the run's report.

| # | Candidate | Decision | Source | Reason |
|---|---|---|---|---|
| B1 | TooltipBlock 3 `perfParent` (the tooltip bucket's observed parent) | **adopt** (PF-IS-01) | run `items.tsv` PF-IS-01 | the 2026-12-10 capture's tooltip bucket placement was unobservable; a host facade states the real parent |

Class A items (Perf 18's empty-table line, the skin picker's close default) are delivered, not offered.
There is no other class B or C candidate in this range, so nothing is declined and no issue is owed. No
candidate was left unreached.
