# Second-pass fixes (2026-11-28)

**Owner request (2026-11-28):** run `/dev-copilot:wow-standards-audit` and `/dev-copilot:review`, collate every action item, then spec, plan and execute all of them. Upstream items are filed as issues in the repo that owns them.

**Sources:**
- `docs/audits/2026-11-28-2/`: IS-17 to IS-25.
- `docs/reviews/2026-11-28-2/`: F-001 to F-008, changes C-1 to C-7, U-1.
- Both bundles are frozen once committed. The earlier `docs/audits/2026-11-28/` and `docs/reviews/2026-11-28/` bundles stay untouched.

**Branch:** `fix/2026-11-28-second-pass`.
- Commit at each ledger row and push at the milestones (M1, M2, M3).
- No merge without the owner's go-ahead, and no version bump.
- After the merge, delete this run's branch (local and origin), stashes and worktrees.

**Gate on every commit:**
- `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed).
- `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0).
- `python3 -m pytest -q tools/seeds` (0 failed).
- A commit that adds a case regenerates `docs/test-cases.md` (`lua tests/run.lua --list`) and the README `[tests]` badge in the same commit.
- Authored files are CRLF (see `.gitattributes`).

## Owner rulings (asked up front, 2026-11-28)

| # | Question | Ruling |
|---|---|---|
| O-1 | F-008: test mode while the window is switched off | **Refuse on every surface.** The verb, the launcher entry and the Master-controls box refuse alike, the box stays unticked, and the refusal prints once (review C-6). |
| O-2 | Anti-patterns #107: the text-size feature resizes GameTooltip's own line strings | **Register a deviation row** in `docs/ARCHITECTURE.md` -> `## Documented deviations`. The scope is size only, through Item Search's own font objects, restored on clear and hide. Also file an upstream note asking the standard to rule on reversible size-only touches. |
| O-3 | IS-17: size-only text-size rows against options-ui-§16 | **Widen register row R-2** to name `tooltip.labelSize`, `tooltip.headingSize` and `tooltip.bodySize`, and file a harvest note upstream. No code change. |
| O-4 | IS-18: *Bar color* has no class-color companion (options-ui-§17) | **Add *Use class color*** (`window.barClassColor`, default off) directly after the swatch, and declare `classColorSource = "player"` on the swatch. Precedence is class, then skin, then swatch, and the stored alpha holds under every mode. |

## Claude's calls

- **F-002 fix shape:** review C-2 as designed (role font objects, `SetFontObject` only). It is unverified in the client, so it gets a smoke row in `docs/smoke-tests.md` for the owner.
- **F-001 / F-004:** review C-1 as designed (load-time `NS.Perf` upvalue, a plain boolean gate, `perfParent` passed as the observed parent, `within = "tooltipBlock"` declared).
- **IS-20 wording:** the bare `%` labels become `Auction house cut (%)` and `Auction must beat vendor by (%)`, as the audit gives them.
- **IS-22:** the re-vendor bundle is written by hand, `01_DELTA.md` and `05_SUMMARY.md`, from the tags in `../LibKa0s`.
- **IS-21 / F-006:** one fix (they are the same stale paragraph).
- **F-003 / U-1:** an upstream issue only. The re-vendor here waits for the LibKa0s tag (out of this run).
- **IS-23:** out of this run. It is the release's automated-test run, and there is no version bump without the owner's word.

## Upstream issues to file

| Repo | Item | Subject | Issue |
|---|---|---|---|
| LibKa0s | F-003 / U-1 | `DebugLogDiagnostics.lua` `DIAG_MINOR = 13` shipped with two payloads (Item Search vs Loot History); Feed release at `DIAG_MINOR = 14` | [LibKa0s#113](https://github.com/tusharsaxena/LibKa0s/issues/113) (existing, reused) |
| LibKa0s | IS-25 | `T.keybindThroughTab` optional mock argument (so consumers drop the `Kit.__exposedMock` swap) | [LibKa0s#115](https://github.com/tusharsaxena/LibKa0s/issues/115) |
| WowAddonStandards | IS-24 | options-ui-§5 "Slash Commands" heading vs options-ui-§21 sentence case | [WowAddonStandards#23](https://github.com/tusharsaxena/WowAddonStandards/issues/23) |
| WowAddonStandards | IS-17 + R-2 | options-ui-§16 has no name for a size-only font row drawn in another frame's face (harvest note) | [WowAddonStandards#24](https://github.com/tusharsaxena/WowAddonStandards/issues/24) |
| WowAddonStandards | O-2 | anti-patterns #107: does a reversible, size-only resize of GameTooltip's own lines count as "restyled"? | [WowAddonStandards#25](https://github.com/tusharsaxena/WowAddonStandards/issues/25) |

## Ledger

| Task | What | Findings | Status | Commit |
|---|---|---|---|---|
| T0 | Commit both bundles and this plan | — | done | 49f6d16 |
| T1 | Perf: observed parents, declared `within`, load-time upvalue, comments; +1 case | F-001, F-004 | done (landed inside T10: the subagent was denied commit) | f8e52ab |
| T2 | Tooltip sizes through role font objects; +1 case; smoke row | F-002 | done (landed inside T10: the subagent was denied commit) | f8e52ab |
| T3 | Deviation rows: new AP #107 row, R-2 widened | O-2, IS-17 | done | 5c373f8 |
| T4 | Test mode refuses while the window is off; +1 case | F-008 | done | e09520a |
| — | **M1: push** | | folded into M3 (the workflow ran T1..T10 unattended) | |
| T5 | Settings vocabulary (`>` paths, `(%)` labels) | IS-19, IS-20 | done | f7cfd7a |
| T6 | Bar color's *Use class color* companion; cases; docs; smoke row | IS-18 | done | 2a607a6 |
| T7 | Offline warm hover on the tooltip double, `tooltipFillOnly` row | F-005 | done | 213b8f6 |
| T8 | Docs: testing.md vendor-sync paragraph, VerdictSetup header, revendor bundle, ARCHITECTURE hub sentence | F-006/IS-21, F-007, IS-22 | done | 9742f06 |
| — | **M2: push** | | folded into M3 | |
| T9 | Upstream issues filed (table above); numbers cited in docs | F-003, IS-24, IS-25, O-2, IS-17 | done | b55a62b |
| T10 | Independent review of the branch diff; fix confirmed findings | F1, F2, C-1, C-2, C-3, TD-1..TD-4 | done | f8e52ab |
| — | **M3: push; await owner go-ahead to merge** | | pushed; awaiting go-ahead | |
| T11 | After merge: delete branch (local + origin), stashes, worktrees from this run | — | pending | |

**History note:** T7, T8 and T9 were committed while T1 and T2 sat uncommitted in the working tree, so those three revisions do not pass the gate on their own; f8e52ab and every later revision do.

**Resume rule:** take the first row not `done`. Check `git log` against the Commit column before redoing anything.
