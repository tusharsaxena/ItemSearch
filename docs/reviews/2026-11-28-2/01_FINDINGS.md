# 01 — Findings: Ka0s Item Search, full-repo review, second pass (2026-11-28)

**Verdict: minor issues.** Nothing blocks. All suites are green. The new tooltip-polish code (text sizes, badge look, lines cache) is well tested. This pass found two design defects in it: perf buckets that nest without saying so, and a font restore that pins the client's tooltip font strings. One cross-addon hazard is still live, carried over from the first pass. The rest is stale comments and docs.

**Resolved scope:** whole addon (empty directive: the WoW default). Repository `/mnt/d/Profile/Users/Tushar/Documents/GIT/ItemSearch`, branch `master`, HEAD `a08a514`, clean tree. All authored Lua was in scope: `core/`, `modules/`, `settings/`, `defaults/`, `locales/`, and `tests/` without `tests/_kit/`. So were `tools/seeds/`, the TOC and `Bindings.xml`. The 37 commits since the first pass's HEAD `9d11bbe` were read line by line: the LibKa0s v1.120.0 re-vendor, the lazy verdict instance, the tooltip polish T1–T4 and the badge's no-outline default. `libs/` and `tests/_kit/` are vendored, so only their descriptor and stub seams were reviewed. This bundle sits beside the frozen `docs/reviews/2026-11-28/`, which was not touched.

Profile: `dev-copilot-profile` printed `profile=wow kind=addon`. `scripts/roster_clients.py ItemSearch` answers *"addon ItemSearch is not in the roster"*, because it reads the sibling `WowAddonStandards` checkout. That checkout is on local commits `b83f039` (v2.122.2), not origin/master `1647801`. The **network** `ADDONS.md` does list Ka0s Item Search with Clients `Forever`. So every Lua run used `KA0S_KIT_CLIENT=forever`, which `tests/client_pin.lua` also enforces.

Standards cross-check: network fetch of `WowAddonStandards@master`, **v2.122.0 (2026-11-28)**: `STANDARDS.md`, the 32 section files it links, and `ADDONS.md`. The sibling was not used because its HEAD does not match the remote.

## Measurement run

Every suite ran today (2026-11-28) from the repo root through `~/.claude/dev-copilot/bin/ka0s-bounded`. Output went to the session scratchpad, and nothing was written into the repo. `git status --short` was empty after every run.

| Suite | Result | Command |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 103 files | `ka0s-bounded luacheck .` |
| Headless suite (Forever) | **pass**: 485 passed, 0 failed, 1 skipped, 486 total. The skip is the kit's `diagnostics contract: an addon that opts out …` case; this addon keeps the default. | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua` |
| `--list` inventory | **pass**: identical to the committed `docs/test-cases.md` (CR-stripped `diff`: 0 lines). Totals: 485, Skipped 1. | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua --list > <scratch>/list.md` |
| Seed contract | **pass**: 12 passed | `timeout 300 python3 -m pytest -q tools/seeds -p no:cacheprovider` |
| Offline perf | **ran**, bytes per iteration: windowRenderOff 6.0 api / 1824.8 B, windowRenderOn 8.0 / 1824.9, settingsRead 0 / 0, itemSearchTipCold 0 / 16408.7, itemSearchTipWarm 0 / 1368.0, itemSearchTipAsk 0 / 448.6 | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/perf.lua` |
| Complexity (sighted, kit rev 67) | **pass**: 0 warnings, max CCN 15, 20865 NLOC / 2715 functions. No blind or crashed files reported. | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | not applicable (no root `Makefile`) | — |
| Vendor sync | **pass**. In-suite, `test_vendor_sync` runs and passes all 3 cases. By hand against the tag the provenance line names: `git -C ../LibKa0s archive v1.120.0 LibKa0s testkit` into scratch, then `diff -rq libs/LibKa0s <scratch>/LibKa0s` shows only the pruned `media/icons/**` (CLAUDE.md's `LibKa0s icons:` list) and `media/sounds/callout`, with 0 differing files. `diff -rq tests/_kit <scratch>/testkit` is empty. The sibling `../LibKa0s` working tree is on `feat/2026-11-27-feed` and was not used as the reference. | as shown |
| Cross-addon, class 1 (slash) | **clean**: 36 roots over the 19 reachable roster addons, no duplicate token, and no raw `SLASH_*` in any TOC load list. Item Search claims `is` and `itemsearch`. The network roster row `SkillMaster` has no folder on disk (renamed Character Ledger locally), so that addon was not measured. | the overlay's two loops, TOC-load-list scope, `$@` from the network `ADDONS.md` |
| Cross-addon, class 2 (minors) | **split, mid-sweep**: 5 distinct lines. Provenance tags: v1.113.0 ×14, v1.114.0 ×2 (BankLedger, OutfitterReborn), v1.117.0 (CharacterLedger), v1.119.0 (LootHistory), v1.120.0 ×2 (DropWatcher, ItemSearch). Item Search and Drop Watcher print identical lines. See **F-003**. | the overlay's class-2 loop |
| Cross-addon, class 3 (bytes) | **one live split.** Against AbsorbTracker (v1.113.0), no file with the same minor and different bytes. Against LootHistory, `DebugLogDiagnostics.lua` carries `DIAG_MINOR = 13` in both copies, and the bytes differ after CR-normalization (**F-003**). Against DropWatcher, identical apart from icon pruning and `media/sounds`. | `diff -rq ItemSearch/libs/LibKa0s <A>/libs/LibKa0s`, plus `diff <(tr -d '\r' < …)` |
| Cross-addon, class 4 (`## Interface:`) | **clean**: Retail slot `120105` only, Forever slot `16001` only. Item Search is `16001` with `AllowLoadGameType: camelot` / `ExcludeLoadGameType: standard`. | the overlay's class-4 loop |

Committed artifacts compared with today's run:

- `docs/automated-tests/RESULTS.md` and its newest bundle `20261128-015157` (`manifest.json`: `"sha": "da73c74…"`, started `2026-11-28T01:51:57+05:30`). The runner reports it **40 commits behind HEAD**. Its counts are 448 cases / 445 passed / 3 skipped and 2588 functions; today's are 486 / 485 / 1 and 2715. Its windowRender bytes are 2720.8; today's are 1824.8. It counts 5 band files; today there are 6 (below). Max CCN 15 and 0 warnings agree. The record is stale, not wrong, and it is regenerated at release.
- `docs/test-cases.md`: agrees with today's `--list`.
- README `[tests]` badge `485/485`: agrees.
- `docs/performance.md`: its tooltip figures (16409 Cold, 1368 Warm, 449 Ask) agree with today's 16408.7 / 1368.0 / 448.6.
- `docs/testing.md` lines 47–49 still describe the vendor-sync cases as a declared skip with "470 passed and 3 skipped against the inventory's 472". Stale: **F-006**.

layout-§1 on-notice band (1000–1500), default scope, `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | tr '\n' '\0' | xargs -0 wc -l | awk '$2!="total" && $1>=1000'`, which covers 103 tracked authored Lua files: `modules/ItemSearchTip.lua` 1342, `tests/test_item_search_tip.lua` 1318, `modules/ItemSearchWindow.lua` 1130, `tests/test_item_search_window.lua` 1113, `modules/ItemSearchModel.lua` 1106 and `core/RecipeReagentsForever.lua` 1025 (generated). That is **6** files, none over 1500. `RESULTS.md` says 5; the new member is `tests/test_item_search_tip.lua`, which grew with the tooltip-polish tests.

Scratch probes, outside the repo, built on the suite's own loader (`tests/loader.lua`), the search mock, the kit's ForeverDB fake and `tests/mock_tooltip_data.lua`, back F-001, F-002 and F-005. Their output is quoted in those findings.

---

## Medium

### F-001: Verdict perf buckets run inside the tooltip and window buckets, and the record cannot tell `[perf]`

- **Where:**
  - `core/PerfSetup.lua:29-34`: `buckets = { { key = "windowRender" }, { key = "tooltipBlock" }, { key = "gear.rebuild" }, { key = "evaluate" } }`. No bucket declares a `within`.
  - `modules/ItemSearchTip.lua:1327`: `local t0 = NS.Perf.on and debugprofilestop()`, then `pcall(onTooltip, …)`, which runs `NS.ItemSearchVerdict.For` → `IVD.ClientFacts` → `judgeOf` → `v:Judge`.
  - `modules/ItemSearchWindow.lua:876` (`local t0 = NS.Perf.on and debugprofilestop()`) and `:880` (`VP().Paint(frame, shownItem, m)`): the verdict panel's breakdown judges inside `windowRender`.
  - `libs/LibKa0s/VerdictGear.lua:311-314` (`gear.rebuild`) and `:455-457` (`evaluate`) note through `libs/LibKa0s/Verdict.lua:248` (`self.host.perf.Note(key, debugprofilestop() - t0)`), which passes no parent.
  - `core/VerdictSetup.lua:128`: `Note = function(key, ms) NS.Perf.Note(key, ms) end`, which passes no parent either.
- **Problem:** `gear.rebuild` and `evaluate` run inside `tooltipBlock` (a hover on gear whose verdict memo missed, and the lazy first gear read since LibKa0s#108) and inside `windowRender` (the verdict panel). They also run at top level (gear events). The descriptor declares no nesting, and no call site passes the observed parent, though LibKa0s-Perf minor 15+ takes one (`P.Note(key, ms, parentKey)`). Measured today with a scratch probe: one hover of an equippable item recorded `gear.rebuild , tooltipBlock`, so the child closed inside the parent.
- **Impact:** a `/is perf` report prints the four buckets as disjoint siblings. A reader summing `tooltipBlock` and `evaluate` counts the verdict's time twice. performance-§3 MUSTs that nesting is declared with `within` and that a sometimes-nested bucket passes its parent or `false`.
- **Reachability:** anyone who runs `/is perf` (a documented verb) and reads the report. That is the owner today: ItemSearch#5's smoke still owes a `tooltipBlock` capture (`docs/performance.md`). There is no gameplay effect.
- **Coverage asleep:** `tests/test_perf.lua:24-38` reaches `gear.rebuild` and `evaluate` by direct calls (`:31` `NS.VerdictEngine:RefreshGear("perf", true)`, `:32` `NS.VerdictEngine:JudgeFacts({…})`), not through a hover. Its `P.Note` stand-in (`:28`) drops the third argument, so nothing could catch the nesting.

### F-002: The font restore pins the client's tooltip line strings, so a later tooltip font change misses those lines `[design]`

- **Where:**
  - `modules/ItemSearchTipFonts.lua:134`: `fs:SetFont(face, size, flags)` (the size change, on `GameTooltipTextLeft<n>` / `TextRight<n>`).
  - `modules/ItemSearchTipFonts.lua:145-146`: `fs:SetFont(st.face[k], st.size[k], st.flags[k])`, then `if obj … then fs:SetFontObject(obj) end` (the restore).
  - The model the module's own header cites (`:19-21`, "the client lets a font set with SetFont beat a font object (the kit's FontString, revision 50)"): `tests/_kit/mock_paint.lua:215-218`, "SetFontObject keeps a face the string was given with SetFont … the client lets that string-level font beat any font object".
- **Problem:** the restore puts the original values back with an explicit `SetFont`. Under the client rule the module itself cites, that string-level font then beats the line's font object for the rest of the session. After the first block, every line string Item Search resized carries its own explicit font, frozen at the values the font object had then. Lines the block never had to change (already at the role's size) stay unpinned, so a tooltip ends up mixed.
- **Impact:** anything that later changes the tooltip's font object (`GameTooltipText` or the shopping tooltips' objects) stops reaching those lines. That covers a tooltip-skin addon applying a font live (EllesmereUI is in `## OptionalDeps`) or a profile or font switch in such an addon. Measured today with a scratch probe on `tests/mock_tooltip_data.lua`'s double, which models this rule: after one hover and a clear, the line font object went 12 → 18. Lines 1, 2, 5 and 11 followed it to 18, and the other **9 of 13** lines stayed at 12.
- **Reachability:** a player who hovers an item and later, in the same session, changes the tooltip font through another addon or the client. Cosmetic only, nothing is lost. **Unverified in the client**: this rests on the kit's revision-50 model of `SetFont` beating `SetFontObject`, which the module's own design relies on.
- **Coverage asleep:** `tests/test_item_search_tip.lua:1131` ("every font string the block sized is put back on a clear and on a hide") checks the size and the font object after the restore (`:1144`, `GetFontObject() == base`). It never changes the object afterwards, so a pinned string passes.
- **Standards note (flagged, not graded):** resizing `GameTooltip`'s own line strings sits beside anti-patterns #107's *"a Blizzard shared frame (… `GameTooltip` itself …) restyled"*. The text-size feature is an owner ruling (2026-11-28), but `docs/ARCHITECTURE.md` → *Documented deviations* has no row for it. Per CLAUDE.md, this is surfaced for the owner to decide: an accepted deviation row, or a change to the standard. The fix proposed in `02` keeps the same surface and adds no new deviation.

## Medium — upstream / cross-addon (not landed in this repo)

### F-003: Item Search and Loot History ship `DebugLogDiagnostics.lua` at one minor with different bytes `[cross-addon]` `[upstream]`

- **Where:** `libs/LibKa0s/DebugLogDiagnostics.lua:50`, `local DIAG_MINOR = 13`, in **ItemSearch** (v1.120.0, byte-identical to the tag) and in **LootHistory** (provenance "v1.119.0"). After CR-normalization the copies differ at `:51-52` (minor 13 "names LibKa0s-Verdict-1.0" vs "names LibKa0s-Feed-1.0"), `:92` and `:95` (the running-majors list: `"ForeverDB", "Verdict", "Glow", "Toast", "Callout"` vs `"ForeverDB", "Glow", "Toast", "Feed", "Callout"`). The tagged `v1.119.0` has no `Feed*.lua` (`git -C ../LibKa0s ls-tree --name-only v1.119.0 LibKa0s/` lists Verdict, no Feed). So Loot History's payload is not the tag its provenance line names.
- **Problem:** this is the first pass's F-004 still live: two payloads ship one file minor. The fix pass recorded it as "open, upstream". Item Search's move to v1.120.0 did not settle it, because v1.120.0 keeps `DIAG_MINOR = 13` and Loot History has not re-vendored.
- **Impact:** LibStub-style pairing loads whichever copy comes first, and the other is refused at an equal minor (`:64`, `if lib.__diagMinor and lib.__diagMinor >= DIAG_MINOR`). Alphabetically ItemSearch loads before LootHistory, so Loot History's diagnostics report runs Item Search's copy. Its identity header names Verdict and leaves out Feed.
- **Reachability:** any player on WoW Forever running Ka0s Item Search and Ka0s Loot History together. ItemSearch loads first alphabetically, so Loot History's diagnostics report gets Item Search's `DebugLogDiagnostics`. Today the visible effect is the diagnostics header alone. The hazard covers any later divergence at this minor.
- **Fix direction:** upstream, never a local edit. LibKa0s releases the Feed work at the next minor with `DIAG_MINOR` 14, and Loot History re-vendors a tag. Item Search re-vendors the whole folder when it next bumps. Nothing under `libs/` here changes.

## Low

### F-004: Both perf brackets look up `NS.Perf` on every call, and two comments claim an upvalue that does not exist `[perf]` `[naming]`

- **Where:**
  - `modules/ItemSearchTip.lua:1327` / `:1330` and `modules/ItemSearchWindow.lua:876` / `:884`: `NS.Perf.on`, `NS.Perf.Note(…)`.
  - `core/VerdictSetup.lua:127-129`: `host.perf = setmetatable({ Note = … }, { __index = function(_, k) if k == "on" then return NS.Perf and NS.Perf.on end end })`.
  - `ItemSearch.toc:63`: `# LOAD-BEARING: NS.Perf, a FILE-SCOPE upvalue in modules\Window.lua.` `grep -n Perf modules/Window.lua` finds nothing.
  - `core/PerfSetup.lua:6`: `-- LOAD-BEARING: before any module that takes local Perf = NS.Perf as a load-time upvalue.` `grep -rn 'local Perf' modules` finds nothing.
- **Problem:** performance-§2 MUSTs the load-time upvalue (`local Perf = NS.Perf`) for the gate, and a plain boolean field rather than a metatable `__index` accessor. Here the brackets look up `NS.Perf` on every call. The verdict host's `on` is an `__index` function, which `methods:PerfStart` (`libs/LibKa0s/Verdict.lua:239-240`) calls on every judge and gear rebuild. The two comments describe a shape the code does not have.
- **Impact:** one extra hash lookup per hover and window repaint, plus one metamethod call per judge. That is negligible next to the work. The bigger cost is that the comments mislead the next editor about load order.
- **Reachability:** every item hover and window repaint, at a cost below measurement. The comment defect has no runtime effect.

### F-005: The offline tooltip scenarios never reach the paint-time code the tooltip polish added `[perf]` `[tests]`

- **Where:** `tests/perf.lua:83-88`. The scenario's tooltip is `local tip = { lines = 0 }` with `AddLine`, `AddDoubleLine`, `GetName`, `IsShown` and `HookScript` only: no `NumLines`, `CreateTexture` or `CreateFontString`. `:94` measures `itemSearchTipWarm` on it.
- **Problem:** with no `NumLines`, `lineCount` answers nil (`modules/ItemSearchTip.lua:1183` `lineCount`). With no `CreateTexture` or `CreateFontString`, neither the rule, the badge nor the columns are made. So `sizeLine` / `ISTF.Apply` / `ISTF.Restore`, `claimRule`, `claimBadge` and `claimColumn` never run in the measured hover. `docs/performance.md`'s "WARM measured 1368 bytes … the item's live facts alone" is true of that double, but it says nothing about the paint path that `modules/ItemSearchTipFonts.lua:27-30` claims allocates nothing.
- **Evidence:** a scratch probe on `tests/mock_tooltip_data.lua`'s full double measured a warm hover (block on, `IST.Lines` built 0 times in 1000 hovers) at 10841.3 B/iter, with the block switched off at 546.5. With `ISTF.Apply` and `ISTF.Restore` stubbed out, `ClearLines`+`Paint` fell from 9328.0 to 5744.0 B/iter. That 3584 B difference equals the double's own `SetFont` cost for 32 calls (3584.0 B/iter measured alone). So the font path probably allocates nothing itself, but the gate's scenario does not show it.
- **Reachability:** only the offline perf evidence. The shipped paint path is probably fine (above), but the number on record does not cover it.

### F-006: `docs/testing.md` still describes vendor sync as a declared skip, with pre-release counts `[tests]` `[docs]`

- **Where:** `docs/testing.md:47-49`: "its two cases are a declared skip, never a pass, while `../LibKa0s` cannot resolve the tag … so before v1.120.0 is cut a run reads 470 passed and 3 skipped against the inventory's 472".
- **Problem:** v1.120.0 is tagged (`26e9ee7b`, 2026-11-28). Today the suite has 3 vendor-sync cases, and all pass (`libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles`, …). The run reads 485 passed / 1 skipped / 486. The text also says "two cases" where the inventory lists three.
- **Impact:** a reader who trusts it expects skips that no longer happen, and a count that no longer exists.
- **Reachability:** a doc. No runtime effect.

### F-007: The verdict seam's header says the stand-up reads your gear; since LibKa0s#108 it does not `[naming]`

- **Where:** `core/VerdictSetup.lua:31-32`: "The instance stands up at OnEnable and at every stand-up (NS.STAND_UP), which registers its handlers and reads your gear once". Against that, `:133-135`: "Lazy (LibKa0s#108): the first gear read waits for the first hover or window ask … `StandUp({ lazy = true })`".
- **Problem:** the header contradicts the code 100 lines below it.
- **Reachability:** a comment. No runtime effect.

### F-008: Test mode starts while the window refuses to open, so one click prints a refusal and turns a mode on `[ux]`

- **Where:** `core/ItemSearch.lua:86` (`NS.State.testMode = not NS.IsTestMode()`), `:89-90` (`openedForTest = not NS.Window.IsShown()` / `if openedForTest then NS.Window.Show() end`), and `modules/Window.lua:42-44` (`NS.Print(L["Item Search's window is switched off."]) return false`).
- **Problem:** with `window.enabled = false`, `NS.ToggleTestMode` prints the window's refusal line, then answers `true` and announces test mode on. The launcher entry and the Master-controls box show it checked. The first pass noted this beside its F-001, and the fix pass did not take it up.
- **Impact:** mixed signals. The player reads "switched off" while the tooltip block now carries canned "Sample" sources under its test-data line. Nothing is stored.
- **Reachability:** a player who switched the Item Search window off (not the default) and turns test mode on (`/is test`, the launcher entry or the checkbox).

---

## Measured non-findings (recorded so the next pass need not re-derive them)

- **Lines cache key (`modules/ItemSearchTipCache.lua`).** Every input `IST.Lines` reads is in the key. The static facts' identity moves on `IS.Invalidate`. The verdict memo's generation is bumped by `QUEST_LOG_UPDATE`, `QUEST_TURNED_IN`, `SKILL_LINES_CHANGED`, `TRADE_SKILL_SHOW`, `PLAYER_LEVEL_UP`, `NEW_RECIPE_LEARNED`, `NEW_*_ADDED` and `AUCTION_HOUSE_CLOSED` (`modules/ItemSearchVerdict.lua:922-926`), which covers quest marks, ranks and known recipes. The key also holds the verdict answer's identity, the looks generation (skin, badge settings and profile switch, through `IST.ForgetLooks`: `settings/ItemSearchRows.lua:163-166` (`badgeChanged`), `core/ItemSearch.lua:158`), the key text, level, map, faction and spots reader, and the 13 options, `craftChar` included. A body-size change therefore rebuilds the crafting column's width.
- **Badge settings reach the memo** through the rows' `onChange` (`badgeChanged`), and every write goes through the seam (`settings/Schema.lua:114` runs `row.onChange` on CLI and panel writes alike). A profile switch, copy or reset calls `IST.ForgetLooks` too.
- **Locale:** `L[...]` keys used in `core/`, `modules/`, `settings/` minus those in `locales/enUS.lua` is empty (`comm -23`). Every enUS key is read by the addon or by the vendored LibKa0s through the host's `L`. `test_locale` holds both directions.
- **Verdict panel price lines:** the removed `noVendor` and `auction` tip keys have no remaining reader (`grep -n 'key = "' modules/ItemSearchVerdictPanel.lua` lists `vendor`, `net`, `noPrice`, `whyHead`, `from`, `sureHead`, `hint`, and each has an `OTHER.*` handler).
- **Zero-overhead evidence:** `windowRenderOff` 1824.8 B vs `windowRenderOn` 1824.9 B per iteration today. The dormant bracket allocates nothing.
- **Single write seam, disabled state, client detection, layering, Bindings.xml, load lists:** re-checked against the current tree. The first pass's measured non-findings still hold (`docs/reviews/2026-11-28/01_FINDINGS.md` → *Measured non-findings*). `tests/run.lua:15-18` still derives both lists (`Loader.xmlFiles`, `Loader.tocFiles`).
