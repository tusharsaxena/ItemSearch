# Search Master: pre-release checklist, 2026-12-26

Standard v2.142.0 (fetched from raw.githubusercontent.com, master; the sibling `WowAddonStandards` checkout is clean at
10ff37b = `git ls-remote origin master`).
Run as `/dev-copilot:bump-version` Step 0b with `interface=120107`: B4 owed to Step 2, B12 to Step 4, B15 to Step 1b,
B14 to after the bump is merged and pushed.
Last release 2.1.0-release (2026-12-17, cut as Ka0s Item Search), 181 commits since (163 without merges). HEAD 370eb26
on master.

This is the day's second run. The first pass at 7c68c50 (this morning) found B3, B6, B8, B11, B13 and B16. B3 and B6
were cleared by f1e0e5e, B8 by the owner's ruling (fd89e7b: the 12 rename rows ruled passed, covered by SMR-1..10)
and d010406, B13's `/is` lines and B16's Game-icons authors by fd89e7b; B11 is waived by the owner for this release.
A pass at d010406 found B13 again (the Documentation map did not name `docs/pre-release-checklist/`), cleared by
ba2c3a0. The bump's Step 2 then found 21 functions above CCN 15 (18 in addon modules, 3 in the addon's own tests);
370eb26 split each into named local helpers with no behavior change (982/0/1, perf 82/82), and the helper was re-run
there (facts.json). This record is of the tree at 370eb26, the tree the release battery 20261226-120630 measured.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | facts `branch`: master = default, dirty [] (record left out), behind 0 after `git fetch` (ahead 2: ba2c3a0, 370eb26, unpushed) |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:51 v1.142.0 = newest remote tag v1.142.0 |
| releasing-§2.B3 | Standard reference current | pass | three places present (SearchMaster.toc:14, README badge, CLAUDE.md:6); docs/forever-quirks.md:10 stamped v2.142.0 = current |
| releasing-§2.B4 | Four-suite battery | owed — Step 2 | bump-version's battery decides both halves; commit gate not run here |
| releasing-§2.B5 | Interface numbers current | pass | SearchMaster.toc:1-3 `16001` with `AllowLoadGameType: camelot` / `ExcludeLoadGameType: standard`, the roster's `forever` shape; 16001 = clients-§1:18; badge Forever 1.60.1 matches; no Retail slot, so the owner's 120107 does not apply |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/forever-quirks.md (expected) stamped v2.142.0; no docs/midnight-quirks.md (not expected, none present) |
| releasing-§2.B7 | Loads clean on each client | n/a | roster Clients `forever`, not `retail+forever` |
| releasing-§2.B8 | No smoke debt since last release | pass | 220 checks new since tag, `smoke.blocking` empty (the 12 rename rows INSTALL-1..3, SLASH-1..2, WINDOW-1/2/4/6, IS-26, IS-28, IS-41 ruled passed by the owner, 2026-12-26; NS-TM-6, NS-TM-7 and WH-10 ruled passed in d010406) |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/SearchMaster --state open --label bug --label severity:critical` and `severity:high`: both `[]` |
| releasing-§2.B10 | Changed schema has upgrade test | pass | NS.SCHEMA_VERSION 2 -> 6 (core/Database.lua:6; steps 3-6); tests/test_database.lua:137 seeds a 2.1.0-shaped schema-v2 store and asserts v6 with values kept; it must pass in B4 (Step 2) |
| releasing-§2.B11 | Changed hot paths have fresh capture | waived | owner waived B11 for this release (2026-12-26 ruling, Search Master named). Would block: tooltip fills changed after the newest capture (20261210-122253, c5456d7, 2026-12-10): the Unit tooltip fill modules/NPCSearchTip.lua (`onUnit`), the item fill modules/ItemSearchTip.lua and ItemSearchTipIcons.lua, vendored libs/LibKa0s/TooltipBlock.lua (v1.139.0 minor 5) |
| releasing-§2.B12 | Version named everywhere | owed — Step 4 | TOC and README top row still 2.1.0 |
| releasing-§2.B13 | No doc drift outside README | pass | report-only at ba2c3a0: count claims (Tests 982 = docs/test-cases.md:1291), the Documentation map against `git ls-files docs`, `/is` and `/itemsearch` now only in the rename's own rows (docs/smoke-tests.md:33, :1905; README FAQ :173), the comment citations added since SD-FIN-10 (TMODE.Objectives modules/TestModeCreatures.lua:163, TMODE.Collect modules/TestMode.lua:391, docs/test-sim/2026-12-26 resolve): no finding. The d010406 pass's one finding (map without `docs/pre-release-checklist/`) fixed in ba2c3a0. Re-read at 370eb26: it adds local helpers in twelve modules and two test files; no doc cites a line
in them outside the frozen bundles, and no doc claim moves |
| releasing-§2.B14 | CurseForge page matches repo | owed — after the bump | published (SearchMaster.toc:15 id 1864875); docs/curseforge.json present at HEAD; `/dev-copilot:wow-update-curseforge-project apply` once the bump is merged and pushed |
| releasing-§2.B15 | Test and sim re-look | owed — Step 1b | asked and recorded by bump-version |
| releasing-§2.B16 | README passes wow-readme check | pass | 223 lines, no finding; Usage 8 sub-sections, max 232 words, total 1268 (outline below) |
| releasing-§2.W1 | Older smoke debt | warn | 13: WINDOW-5, IS-21, IS-25, IS-29 to IS-38 |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | bugs medium/low: 0; enhancements 4: #20 Ctrl-Alt-S and Ctrl-Alt-W over quests, #19 Reindex only when the data source changed, #12 QuestieDB as an optional data source, #1 Item Search on Retail |
| releasing-§2.W3 | Screenshots older than the look | pass | screenshots committed 2026-12-25 (showcase); newer player-file commits: 7230f20 and fd89e7b (README), e06b1f5 and d2605ed (test mode's sample data and the canned Wowhead refusal). None changes the live look; test-mode data is never a showcase slide |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false |

The fetched releasing-§2 lists B1 to B16 and W1 to W4, matching the command's descriptions: nothing retired or stale.

## B11, the hot-path changes (waived)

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
| How it works, FAQ, Troubleshooting | pass | `## How the search and the badge work` (README.md:161) |
| Reporting a bug, Issues | pass | fixed text with `/sm`; tusharsaxena/SearchMaster/issues |
| Version History | pass | top row 2.1.0 = TOC |
| Credits (item 12) | pass | last (README.md:221); Open Iconic, Phosphor, Game-icons with the 35 authors named and the modification note |
| No library inventory, no numbered lists, no placeholders | pass | the placeholder grep finds no candidate |
| README-side slash parity | pass | every player-facing NS.COMMANDS row (settings/Slash.lua:31) named (`/sm help` and `/sm lock` wrap across README.md:158-159 and :103-104); `/is` at :173 only explains the rename; list/get/set/reset/resetall, perf and version are left to help by the owner's ruling of 2026-12-26 |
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
