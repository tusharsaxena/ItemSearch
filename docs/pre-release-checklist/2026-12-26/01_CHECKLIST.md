# Search Master: pre-release checklist, 2026-12-26

Standard v2.142.0 (the title line of `standards/STANDARDS.md` fetched from raw.githubusercontent.com, master; the
sibling `WowAddonStandards` checkout is clean at 10ff37b = `git ls-remote origin master`, its STANDARDS.md identical
to the fetched one, and its section files were read).
Run as releasing-§4 step 7, after the bump (8e63edf, Release 2.2.0), the push to master and the CurseForge apply,
with `interface=120107` (owner-confirmed; no Retail slot here). The `bump` and `after bump` rows (B4's battery, B12,
B14, B15) now evaluate. Last release 2.1.0-release (2026-12-17, cut as Ka0s Item Search), 184 commits since (166
without merges). HEAD 8e63edf on master.

This run rewrites the folder whole. The earlier record (1dc579f) was of 6840a4e, the 3.0.0 release. Since then:
8e63edf (Release 2.2.0 on the owner's ruling that every addon ships as 2.2.0: TOC, `NS.version`, the test mocks'
version, the README Version History row retitled 2.2.0, the release bundle 20261226-134324 and its RESULTS.md row).

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | facts `branch`: master = default, dirty [] (record left out), ahead 0, behind 0 after `git fetch` |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:51 v1.142.0 = newest remote tag v1.142.0; byte identity proved by the commit gate (B4) |
| releasing-§2.B3 | Standard reference current | pass | three places present (SearchMaster.toc:14, README badge, CLAUDE.md:6); docs/forever-quirks.md stamped v2.142.0 = current |
| releasing-§2.B4 | Four-suite battery | pass | check: the commit gate at 8e63edf through `ka0s-bounded`, Forever-only so one kit profile (CLAUDE.md:42-45; totals below). bump: docs/automated-tests/20261226-134324/manifest.json (committed in 8e63edf, after the tag; `release` 2.2.0): lint, tests (982/0/1), perf (82/82 budgets), complexity all `pass`, complexity warnings 0, blindFiles 0, verdict green |
| releasing-§2.B5 | Interface numbers current | pass | SearchMaster.toc:1-3 `16001` with `AllowLoadGameType: camelot` / `ExcludeLoadGameType: standard`, the roster's `forever` shape; 16001 = clients-§1's table; badge Forever 1.60.1 matches (`badges_match` true); no Retail slot, so the owner's 120107 does not apply |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/forever-quirks.md (expected) stamped v2.142.0; no docs/midnight-quirks.md (not expected, none present) |
| releasing-§2.B7 | Loads clean on each client | n/a | roster Clients `forever`, not `retail+forever` |
| releasing-§2.B8 | No smoke debt since last release | pass | 220 checks new since tag, `smoke.blocking` empty (the 12 rename rows INSTALL-1..3, SLASH-1..2, WINDOW-1/2/4/6, IS-26, IS-28, IS-41 ruled passed by the owner, 2026-12-26; NS-TM-2, NS-TM-6, NS-TM-7 and WH-10 ruled passed, 2026-12-26) |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/SearchMaster --state open --label bug --label severity:critical` and `severity:high`: both `[]` |
| releasing-§2.B10 | Changed schema has upgrade test | pass | NS.SCHEMA_VERSION 2 -> 6 (core/Database.lua:6; steps 3-6); tests/test_database.lua:137 seeds a 2.1.0-shaped schema-v2 store, runs the runner and asserts v6 with values kept; it passes in B4 |
| releasing-§2.B11 | Changed hot paths have fresh capture | waived (owner) | owner waived B11 for this release (2026-12-26 ruling, Search Master named; Ka0sAddonsCommonTasks/docs/2026-12-26-RELEASE/00_PLAN.md). Would block: tooltip fills changed after the newest capture (20261210-122253, c5456d7, 2026-12-10), listed below. 8e63edf changes no Lua beyond the version (core/Namespace.lua:10) and two test mocks |
| releasing-§2.B12 | Version named everywhere | pass | SearchMaster.toc:7 `## Version: 2.2.0`; README.md:218 top Version History row `2.2.0 | 2026-12-26`; core/Namespace.lua:10 `NS.version = "2.2.0"`; tests/wow_mock.lua:21 and tests/wow_mock_search.lua:684 carry 2.2.0; no README badge carries the version; `git grep` finds no 3.0.0 outside frozen bundles |
| releasing-§2.B13 | No doc drift outside README | pass | report-only over the change since the earlier record (8e63edf): docs/automated-tests/RESULTS.md:35 row 20261226-134324 matches its manifest; Tests 982 = docs/test-cases.md:1291 Total = the gate's 982; no comment citation added; the earlier run's pass over the whole tree stands (no finding) |
| releasing-§2.B14 | CurseForge page matches repo | pass | published (SearchMaster.toc:15 id 1864875); docs/curseforge.json present at HEAD; Ka0sAddonsCommonTasks/docs/2026-12-26-RELEASE/CF_SYNC.md, second pass: the lead's `/dev-copilot:wow-update-curseforge-project apply` after the 2.2.0 push, save PUT answered 200 with the new `<td>2.2.0</td>` row, the public page shows `2.2.0  2026-12-26` at the top of Version History, name, slug and summary match (the rename's page synced 2026-12-25 evening), no other managed source changed since the 2026-12-24/25 sync. No browser opened in this run (the lead's browser ran the sync) |
| releasing-§2.B15 | Test and sim re-look | pass | docs/automated-tests/20261226-134324/ANALYSIS.md:75-88 records the re-look: Answer Refreshed, files reviewed (test mode; no simulator), docs/test-sim/2026-12-26/ (e06b1f5, d2605ed) |
| releasing-§2.B16 | README passes wow-readme check | pass | 224 lines, no finding; the only change since the earlier record's full check is the Version History row retitled 2.2.0 (README.md:218), which matches the TOC; Usage 8 sub-sections, max 232 words, total 1268 (outline below) |
| releasing-§2.W1 | Older smoke debt | warn | 13: WINDOW-5, IS-21, IS-25, IS-29 to IS-38 |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | bugs medium/low: 0; enhancements 4: #20 Check Ctrl-Alt-S and Ctrl-Alt-W over quests; #19 Reindex only when the data source changed; #12 QuestieDB as an optional data source; #1 Item Search on Retail |
| releasing-§2.W3 | Screenshots older than the look | pass | screenshots committed 2026-12-25 (showcase); newer player-file commits: 7230f20 and fd89e7b (README), e06b1f5 and d2605ed (test mode's sample data and the canned Wowhead refusal), 370eb26 (complexity refactor, no behavior change), 6840a4e and 8e63edf (the version). None changes the live look; test-mode data is never a showcase slide |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false |

The fetched releasing-§2 lists B1 to B16 and W1 to W4, matching the command's descriptions: nothing retired or stale.

## B4, the commit gate (run at 8e63edf, the tree this record describes)

Each run through `~/.claude/dev-copilot/bin/ka0s-bounded`:

- `KA0S_KIT_CLIENT=forever lua tests/run.lua`: 980 passed, 0 failed, 3 skipped, 983 total
- the same with `--jobs auto`: 980 / 0 / 3 (983)
- `luacheck .`: 0 warnings / 0 errors in 156 files

The in-tree run before this record was written (981 passed / 1 failed / 1 skipped) failed one case only, the eol test, on this record's own files rewritten with LF and not yet committed and checked out again as CRLF (done after the commit); the payload byte-identity cases (testing-§11, B2) ran and passed there. A clean clone of 8e63edf in the session scratchpad then ran green: the totals above, where the two byte-identity cases skip because the clone has no sibling `../LibKa0s` (hence 3 skipped, not 1). The gate is run once more in the addon's own tree after this record's commit.

## B11, the hot-path changes (waived by the owner)

- modules/NPCSearchTip.lua (new since the tag, NS-IS-02): a second TooltipBlock HookType for the Unit data type;
  `onUnit` fills the creature block on every creature tooltip. It runs in normal play.
- modules/ItemSearchTip.lua, ItemSearchTipIcons.lua (new), ItemSearchTipFonts.lua, ItemSearchTipBadge.lua: the
  item tooltip block's fill and its icons and fonts.
- libs/LibKa0s/TooltipBlock.lua (re-vendored v1.139.0, TooltipBlock minor 5): role fonts reapplied after another
  addon's show, on the item and unit tooltips this addon fills.
- Debug-gated, so n/a: core/DebugTiming.lua sets OnUpdate only while logging is on;
  libs/LibKa0s/DebugLogTiming.lua:209 the same.
- The owner waived B11 for this release; a later capture (item and creature hovers) stays owed in 02_OWED.md.

## B16, the README check (wow-readme check, Steps 0 to 2, read-only)

| Rule | Result | Findings |
|---|---|---|
| Section order, no logo | pass | |
| H1 (item 1) | pass | README.md:1 `# Search Master (Forever)` |
| Badge row and keep-in-sync (item 2, #59) | pass | one Forever badge 1.60.1 = TOC 16001; Tests 982/982 = docs/test-cases.md:1291 Total; standard badge bare |
| Description and clients sentence (item 3) | pass | "WoW Forever only." plus the reason sentence, before Screenshots |
| Usage: split, budgets, no lead | pass | 8 sub-sections, max 232 words (cap 300), total 1268 (cap 1500) |
| Usage: first-run path, headings, prose | pass | Getting started first |
| Usage: skin sentence | pass | `/sm skin` in Test mode and looks |
| Usage: configuration line | pass | README.md:158, `/sm` (or `/sm config`) and `/sm help` (or `/searchmaster help`) |
| How it works, FAQ, Troubleshooting | pass | `## How the search and the badge work` |
| Reporting a bug, Issues | pass | fixed text with `/sm`; tusharsaxena/SearchMaster/issues |
| Version History | pass | top row 2.2.0 (README.md:218) = TOC |
| Credits (item 12) | pass | last; Open Iconic, Phosphor, Game-icons with the authors named and the modification note |
| No library inventory, no numbered lists, no placeholders | pass | the retitled row adds none |
| README-side slash parity | pass | every player-facing NS.COMMANDS row (settings/Slash.lua:31) named; `/is` only explains the rename in the FAQ; list/get/set/reset/resetall, perf and version left to help by the owner's ruling of 2026-12-26 |
| Links resolve | pass | |
| De-AI pass | not re-run in check | no plainly generated passage noted |

Usage outline

| # | Sub-section | Words |
|---|---|---|
| — | (lead) | 0 |
| 1 | Getting started | 158 |
| 2 | The keep-or-sell badge | 125 |
| 3 | The Search Master window | 232 |
| 4 | Waypoints and the window's frame | 136 |
| 5 | Creatures | 156 |
| 6 | Creature drops | 175 |
| 7 | Wowhead links | 77 |
| 8 | Test mode and looks | 180 |
| — | (configuration line, README.md:158) | 29 |
|   | **Total** (target about 1250, cap 1500) | 1268 |
