# 03 — Decisions

Decided by the run's register and its lead, not by interview (01_SPEC.md §6, the owner's rulings in 00_PLAN.md:
"Re-vendor adoptions: the lead decides", "Declines: no GitHub issue"). Every decline is a row in
Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/plan-data/declines/ItemSearch.md`, collated into the run's
`DECLINES.md` for the owner's review. No GitHub issue was filed.

| Candidate | Outcome | Source | Commit |
|---|---|---|---|
| B1 function tooltip on `waypoints` | adopt | mandated (ISS-LK133) | `296e32d` |
| B2 `gapBelow` under Section order's help | adopt | mandated (ISS-LK127) | `025e794` |
| B3 Slash `isPerfHeld` | adopt | lead (clear win: a write under the perf hold) | `3977787` |
| C1 `LibKa0s-Recipes-1.0` | adopt | mandated (IS-46 + ISS-IS8) | `8a45acb`, `eee066f`, `36cb853`, `578572f`, `fd9be5b` |
| B4 function tooltip on `fullDB`, `auction.*` | decline (two rows) | issue-LK-133.md | declines register |
| B5 `O.SkinNoticeArm` | decline, not applicable | 01_SPEC.md §6 (only addons with `NOTICE_RETRY`) | declines register |
| B6 `O.Section{ gapAbove }` | decline, no site | lead | declines register |
| B7 `CreateMediaPicker` | decline, not applicable | lead | declines register |
| B8 `Core.PixelStop` / `pixelStopAt` | decline | lead | declines register |
| B9 `place.width` | decline, not applicable | lead | declines register |
| B10 `btn:SetTint` | decline | lead | declines register |
| B11 `unchangedSuffix` | decline, not applicable | lead | declines register |
| B12 `Skin.Escape` | decline, not applicable | lead | declines register |
| B13 kit `__hooks` / `__fireHooks` | decline | lead | declines register |
| B14 kit `afterSuite` | decline | lead | declines register |
| C2 `LibKa0s-Export-1.0` | decline | lead | declines register |

## Notes

- **IS-43** (LIB-IS-43's addon side) is not a candidate but this addon's own finding: the re-measure is
  committed (`51cf877`). The in-client `tooltipBlock` capture needs the game and is recorded as an exception
  in the run's `plan-data/exceptions/ItemSearch.tsv`.
- **C1's order effect.** The library's `ByReagent` is ascending spell where the old table was file order. Every
  on-screen list re-sorts (rank, then name, then id), so only the unranked `facts.crafting` order moved; the
  fixture case is renamed to say so.
- **C1's data delta.** The library's table is wowf 1.60.1.71139 (2,494 recipes) against Item Search's 70938
  (2,493): Centaur Hoofwarmers (1294289) is new, and a learned entry for it is pruned on the first session (a
  case pins it).
