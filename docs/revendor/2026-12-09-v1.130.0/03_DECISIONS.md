# Decisions: LibKa0s v1.129.0 -> v1.130.0

No owner is present. The run lead's rulings decide each candidate: adopt every candidate `GAPS.md` names for
ItemSearch in a consumer list, plus any other whose value clearly beats its cost; decline the rest with a reason
here. This run makes no GitHub writes, so a decline the command would file as an issue is recorded here, and as
a row in Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/ItemSearch.md` only when it
is worth tracking. None of the declines below is: each is a surface this addon does not reach.

Order: fixes a live defect, then closes a recorded gap, then new capability; ties by smallest blast radius.

| # | Candidate | Decision | Source | Reason |
|---|---|---|---|---|
| C3 | `O.RefuseInCombat` on the Reset all settings confirmation | **adopt** | run-lead ruling (value beats cost) | options-ui-§2 MUST owed from this re-vendor (anti-pattern #132); a mid-combat accept writes past the lock today; two lines |
| C1 | *Reset all settings ends test mode* case | **adopt** | run-lead ruling (named in G-11) | pins LG-03, which fixed a live options-ui-§15 defect on the copy; a test only |
| C2 | `docs/settings-rework/` in the Documentation map | **adopt** | run-lead ruling (named in G-23) | the store exists and documentation-§3 names it frozen; one sentence |
| C4 | WaypointArrow `sampleStrip` | **decline (never, while no arrow sample)** | run-lead ruling (named in G-20) | nothing calls `ShowSample`; G-20's own consumer note says no follow-up unless an arrow test mode is added, in which case it uses `sampleStrip` from day one. Not tracked |
| C5 | OptionsCompose `needs` | **decline (never)** | run-lead ruling | no composed group in this addon. Not tracked |
| C6 | `PageHeader{ layout }`, `Section{ parent }` | **decline (never)** | run-lead ruling | no page band, no bespoke editor. Not tracked |
| C7 | `T.installSecretValue` | **decline (not now)** | run-lead ruling | a fresh per-case mock with nothing to restore; optional cleanup with no behavior change. Not tracked |

No candidate was left unreached.
