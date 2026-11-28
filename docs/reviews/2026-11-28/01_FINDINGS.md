# 01 — Findings: Ka0s Item Search, full-repo review (2026-11-28)

**Verdict: minor issues.** Nothing blocks the branch. One real correctness bug: invented test-mode sources can outlive test mode and show as real data. There is one cross-addon hazard on unreleased LibKa0s branches, and the rest is test-evidence and naming drift from the move out of Drop Watcher.

**Resolved scope:** `all`. That is the whole repository at `/mnt/d/Profile/Users/Tushar/Documents/GIT/ItemSearch`, branch `feat/2026-11-27-itemsearch-split`, HEAD `9d11bbe`, clean tree. The authored Lua is reviewed in full: `core/`, `modules/`, `settings/`, `defaults/`, `locales/`, `tests/` minus `tests/_kit/`, plus `tools/seeds/`, the TOC and `Bindings.xml`. `libs/` and `tests/_kit/` are vendored and reviewed only through the descriptor and stub seams. The docs were read as evidence only.

Profile: `dev-copilot-profile` printed `profile=wow kind=addon`. `scripts/roster_clients.py ItemSearch` answers *"addon ItemSearch is not in the roster"*. The addon is not in `ADDONS.md`'s In-scope table yet. Its CLAUDE.md and TOC declare it Forever-only (clients-§9), so every Lua run used `KA0S_KIT_CLIENT=forever`.

Standards cross-check: network fetch of `WowAddonStandards@master`, **v2.121.0 (2026-11-25)**: `STANDARDS.md` plus the 32 section files it links, and `ADDONS.md`. The sibling checkout was not used: it is on `feat/2026-11-27-lh-farm-standard` at `b83f039`, not origin/master `e23dcd5`.

## Measurement run

All suites ran today (2026-11-28) from the repo root, through `~/.claude/dev-copilot/bin/ka0s-bounded`, with output in the session scratchpad. Nothing was written into the repo.

| Suite | Result | Command |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 99 files | `ka0s-bounded luacheck .` |
| Headless suite (Forever) | **pass**: 450 passed, 0 failed, 3 skipped, 453 total | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua` |
| `--list` inventory | **pass**: identical to committed `docs/test-cases.md` (`diff` of CR-stripped copies: 0 lines) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua --list > <scratch>/list.md` |
| Seed contract | **pass**: 12 passed | `timeout 300 python3 -m pytest -q tools/seeds -p no:cacheprovider` |
| Offline perf | **ran**: windowRenderOff 6.0 api / 2720.8 B; windowRenderOn 8.0 / 2720.9; settingsRead 0 / 0; itemSearchTipCold 0 / 17113.3 B; itemSearchTipWarm 0 / 6088.6 B per iteration | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/perf.lua` |
| Complexity (sighted, kit rev 65) | **pass**: 0 warnings, max CCN 15, 19788 NLOC / 2583 functions, no blind or crashed files reported | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | not applicable (no root `Makefile`) | — |
| Vendor sync | **pass, with a caveat.** In-repo `test_vendor_sync` **skips** both cases: *"LibKa0s v1.119.0 is not tagged yet"*. By hand: `diff -rq libs/LibKa0s ../.worktrees/LibKa0s-itemsearch/LibKa0s` (branch `feat/2026-11-27-itemsearch-split` @ `110e02be`) differs only by the pruned `media/icons/*` and `media/sounds/callout`. `diff -rq tests/_kit ../.worktrees/LibKa0s-itemsearch/testkit` is empty. | as shown |
| Cross-addon, class 1 (slash) | **clean**: 38 roots over the 19 rostered addons + ItemSearch (appended by hand: not rostered); no duplicate token; no raw `SLASH_*` in any TOC load list. ItemSearch claims `is`, `itemsearch`. | the overlay's two loops, TOC-load-list scope |
| Cross-addon, class 2 (minors) | **split**: 5 distinct lines. 14 addons on v1.113.0, 2 on v1.114.0, 1 on v1.117.0 and 3 on "v1.119.0", but those 3 run **two different v1.119.0 payloads** (DropWatcher + ItemSearch carry `Verdict:1`; LootHistory carries `Feed:1`). See F-004. | the overlay's class-2 loop |
| Cross-addon, class 3 (bytes) | vs LootHistory (both "v1.119.0"): `DebugLogDiagnostics.lua` and `LibKa0s.xml` differ, and the difference survives CR-normalization (F-004). vs DropWatcher: identical apart from icon pruning. | `diff -rq ItemSearch/libs/LibKa0s <A>/libs/LibKa0s` |
| Cross-addon, class 4 (`## Interface:`) | **clean**: Retail slot `120105` only; Forever slot `16001` only. ItemSearch is `16001` with `AllowLoadGameType: camelot` / `ExcludeLoadGameType: standard`, as toc-file-§3 wants for a Forever addon. | the overlay's class-4 loop |

Committed artifacts compared with today's run:

- `docs/automated-tests/RESULTS.md` / bundle `20261128-015157` (measured `da73c74`): the runner reports it **3 commits behind HEAD**. It says 2588 functions; today's run finds **2583**. Max CCN 15 and 0 warnings agree. Stale, not wrong.
- `docs/test-cases.md`: agrees with today's `--list`.
- README `[tests]` badge `450/450`: agrees (the 3 skips are left out of both numbers, as testing-§5 requires).
- `docs/performance.md`: its tooltip figures (17113 / 6089 B) agree with today's 17113.3 / 6088.6.

Files in layout-§1's 1000–1500 on-notice band. Default scope, `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | tr '\n' '\0' | xargs -0 wc -l`: `modules/ItemSearchTip.lua` 1386, `modules/ItemSearchWindow.lua` 1119, `modules/ItemSearchModel.lua` 1106, `tests/test_item_search_window.lua` 1087, and `core/RecipeReagentsForever.lua` 1025 (generated). Nothing is over 1500. This matches RESULTS.md's "5 file(s) in the 1000–1500 band".

---

## Medium

### F-001: Invented test-mode sources outlive test mode after a stand-down `[correctness]`

- **Where:**
  - `modules/TestMode.lua:174`: `if active or shownTip then TMODE.OnChanged(false) end`
  - `modules/TestMode.lua:164`: `if not W.IsShown() then return false end`
  - `core/ItemSearch.lua:129`: `NS.State.testMode = false` (inside `NS.StandDown`, before `runAll(NS.STAND_DOWN)`)
  - `modules/ItemSearch.lua:88`: `if NS.IsTestMode and NS.IsTestMode() then return "loaded" end`
- **Problem:** The stand-down step clears test mode's per-item cache only if test mode put the window or the sample tooltip up. `active` and `shownTip` are both false whenever the window could not open, and the window is switched off. In that case the per-item cache keeps the facts that the canned reader built. `IS.State()` short-circuits in test mode without moving `lastState`, so nothing on the way back up empties that cache either.
- **Impact:** The canned items are **real item ids** (Linen Cloth 2589, Copper Ore 2770, Peacebloom 2447, Mild Spices 2678) paired with invented sources. After the stand-down, hovering Linen Cloth shows made-up drops ("Riverpaw Scout 32%") as if they were real, with **no** test-data marker. This lasts until some unrelated event invalidates the cache (a recipe learned, a vendor price recorded, ForeverDB's state moving). A related point: `NS.ToggleTestMode` turns test mode on even when `NS.Window.Show()` refused ("Item Search's window is switched off"), so the player gets a refusal line and a running test mode from one click (`core/ItemSearch.lua:89-90`).
- **Reachability:** A player who has switched the window off (`window.enabled = false`, not the default) and turns on test mode (`/is test`, the launcher entry or the Master-controls box), hovers a canned item, then disables the addon or starts a `/is perf` capture (the perf hold runs the same `NS.StandDown`), then comes back up.
- **Evidence:** Reproduced headless today with a scratch script, outside the repo, on the suite's own loader and mocks. With ForeverDB missing and `window.enabled=false`: `toggle -> true windowShown=false`, `in test mode: canned drops = 3`, then disable and re-enable, then `after re-enable: drops for canned item = 3 state=failed`.
- **Coverage asleep:** `tests/test_test_mode.lua:92` ("…combat and a stand-down end it") asserts only `assertFalse(NS.IsTestMode(), "a stand-down ends it")` (`:106`) and the window's shown item. It never checks the cache. The cache case at `:63` covers only the toggle-off path.

### F-002: The ForeverDB and Verdict degradation stubs are not held to the live surface, and a comment says one is `[tests]`

- **Where:**
  - `core/ForeverDBSetup.lua:15`: `-- sources: tests/test_surface_parity.lua holds it to the live surface.`
  - `core/VerdictSetup.lua:56-68` (`stubEngine`) and `:46-52` (`stubLib`)
  - `tests/test_surface_parity.lua`: its ten cases cover Core, DebugLog, Options, Slash, Launcher, Lifecycle, Bus, Schema, Perf/Widgets and the degraded load. None covers ForeverDB or Verdict (`grep -n 'ForeverDB\|Verdict' tests/test_surface_parity.lua` prints nothing).
- **Problem:** testing-§8 asks for every degradation stub to be checked against the live surface on a real library-absent load. The two stubs this addon depends on most have no such check. The ForeverDB stub's own header claims that a check exists.
- **Impact:** Nothing is broken today. A grep of the call sites (`NS.ForeverDB`/`FDB` members: Available, FullCost, FullStatus, LoadFull, QuestsForItem, SearchItems, Status; reader members through `IS.Reader()`; engine members Judge, Signature, StandUp, StandDown; `ScorerInUse` is presence-guarded) finds every member present in the stubs. The next member the addon starts calling would crash only on a library-absent install, and no case would go red.
- **Reachability:** For now, only the test inventory. A player would be affected only after a future change adds a call that the stub lacks, on an install where LibKa0s failed to load.

### F-003: Every tooltip rebuild re-pays a 6 KB block build on a warm item `[perf]`

- **Where:**
  - `modules/ItemSearchTip.lua:1324`: `tip:HookScript("OnTooltipCleared", clearMark)`, which resets `shownOn[tip]`
  - `:1340`: `if not itemID or shownOn[tip] == itemID then return false end`
  - `:1348`: `local lines = IST.Lines(...)`
  - `:830`: `function IST.Options()`, a new table per hover
- **Problem:** The header itself says the client rebuilds an item tooltip "about five times a second" (`:34`), and every rebuild clears it first. `clearMark` resets the never-twice mark, so every rebuild rebuilds the options table, the ranked view, the line tables and their strings.
- **Impact:** Today's `tests/perf.lua` measures **6088.6 bytes per warm hover** (`itemSearchTipWarm`) and 17113.3 per cold one. At the stated refresh rate that is roughly 30 KB/s of garbage for as long as an item tooltip is held open. It is not visible as frame time on its own, but it is the addon's largest steady allocation. The memos (quest marks, skill parts, badge strings) already exist, so the remaining cost is structural rather than per-string.
- **Reachability:** Any player on the default profile with ForeverDB installed, on every item hover that is held.
- **Measurement:** offline perf scenarios `itemSearchTipWarm` / `itemSearchTipCold`, today's run. The rebuild rate is the module's own claim, not something measured here: the in-client confirmation goes to `03_SMOKE_TESTS.md`.

### F-004: Two unreleased "LibKa0s v1.119.0" payloads ship one file minor with different bytes `[cross-addon]` `[upstream]`

- **Where:**
  - `libs/LibKa0s/DebugLogDiagnostics.lua:50`: `local DIAG_MINOR = 13`
  - `:95`, the MAJORS list: `…"ForeverDB", "Verdict", "Glow", "Toast", "Callout",`
  - `../LootHistory/libs/LibKa0s/DebugLogDiagnostics.lua:50`: also `local DIAG_MINOR = 13`
  - `:95`: `…"ForeverDB", "Glow", "Toast", "Feed", "Callout",`
  - Both repos' CLAUDE.md files say `Bundles [LibKa0s](…) v1.119.0`.
- **Problem:** The `feat/2026-11-27-itemsearch-split` and `feat/2026-11-27-feed` branches of LibKa0s each cut a v1.119.0 and each bumped `DebugLogDiagnostics` to minor 13, with different content. LibStub admits only a strictly higher minor, so whichever addon loads first wins.
- **Impact:** With Drop Watcher, Item Search and Loot History all loaded, DropWatcher's copy loads first alphabetically. Loot History's `/lh diagnostics` identity header then lists Verdict and drops Feed. The live harm is cosmetic: a header line. The class is the one cross-addon pass 2 and 3 exist to catch, though: same version, same minor, different bytes, behavior decided by load order. The version label itself is ambiguous until one branch re-numbers.
- **Reachability:** Only a developer or tester running Loot History's feed-branch build in the same session as the Item Search–split builds of Drop Watcher and Item Search. None of the three is released. Repos involved: **LibKa0s** (both branches), **ItemSearch**, **DropWatcher**, **LootHistory**.
- This is **not a local edit.** Fix it in LibKa0s when the two branches merge: the later one takes v1.120.0 and `DIAG_MINOR = 14` with both majors listed. Then re-vendor the whole folder into each consumer, as its own commit.

---

## Low

### F-005: Drop Watcher leftovers in names and comments `[naming]`

- **Where:**
  - `modules/ItemSearchTip.lua:29`, `:116`, `:921`: comments name the skin token `` `dw.tipRule` ``, but the token is `is.tipRule` (`core/SkinSetup.lua:60`, painted at `modules/ItemSearchTip.lua:890`).
  - `modules/ItemSearchTip.lua:39`, `:724` and `modules/ItemSearchVerdict.lua:2`: comments name the setting "Keep / Hold / Sell / Toss". The shipped label is `L["Show the Keep / Hold / Auction / Vendor / Toss badge"]` (`locales/enUS.lua:443`).
  - `settings/ItemSearchPage.lua:144-148`, `:172-173`, `:182`: the ctx fields `dwSectionList` / `dwSectionOrder`.
  - `settings/ItemSearchPage.lua:121`: "over the five rows". There are seven sections (`IST.ORDER`).
- **Impact:** These are misleading greps and comments for the next maintainer. They have no runtime effect.
- **Reachability:** Comments and private field names only. No runtime effect.

### F-006: `NS.Verdict` stub carries a kernel member nothing calls, under a comment that says something does `[dead-code]`

- **Where:**
  - `core/VerdictSetup.lua:11`: "its pure kernel: ItemVerdict for the tooltip's arrows"
  - `:49`: `ItemVerdict = none,`
  - No first-party caller: `grep -rn ItemVerdict core modules settings` hits only these two lines.
- **Impact:** The comment describes a dependency that does not exist in this addon. The tooltip's marks are `NS.TipMarks`/`ItemSearchVerdict`, not the kernel. Readers will look for a call site that is not there.
- **Reachability:** A comment and an unused stub member. No runtime effect.

### F-007: The diagnostics report calls a reader with side effects `[design]`

- **Where:** `modules/Diagnostics.lua:60`, `read(IS.State)`, under the file's own rule at `:8`: "Read state, never act".
- **Problem:** `IS.State()` empties the per-item cache and the spot memo whenever the state it computes differs from the last one (`modules/ItemSearch.lua`, the `state ~= lastState` branch).
- **Impact:** In practice it only moves a cache that was about to move anyway. It does break the report's "never act" contract, and a diagnostics run can change what the next hover reads.
- **Reachability:** Any player who types `/is diagnostics` at the moment ForeverDB's state has just changed. Harmless in effect.

### F-008: Stand-down leaves two window timers armed `[correctness]`

- **Where:**
  - `modules/ItemSearchWindow.lua:1058-1060`: `ISW.Close` only hides the frame.
  - The search debounce (`:910`, `searchTimer = C_Timer.NewTimer(...)`) is not cancelled.
  - The uncached-item retry chain (`:981`, `C_Timer.After(WIN.LOAD_RETRY, …)`) keeps calling `ISW.Refresh()` and `IS.Get` while `shownItem` is unchanged.
- **Problem:** slash-commands-§7 wants every timer cancelled in the same turn as the disable. Both callbacks find a hidden frame and return early, so the effect is a few wasted reads. Nothing is written and nothing is shown.
- **Reachability:** Effectively nobody: it needs `/is disable` (or a perf capture start) within the search debounce, or within about four retry intervals of opening an item the client has not cached.

### F-009: `test_disabled` step 6 stops checking SavedVariables writes after the unconditional fires `[tests]`

- **Where:**
  - `tests/test_disabled.lua:137`: `reached = reached + M.__fireUnconditional(target, event)`
  - `:140-141`: re-checks printed lines and shows, but not `#M.__svWrites()`
- **Problem:** The first pass (`M.__fire`) after the stand-down proves that registration is gone. The second pass, which calls every handler directly, is where a handler without a disabled gate would write SavedVariables, for example `IP.Visit` → `IP.Store` creating `global.prices`. That pass asserts no prints and no shows, but no writes.
- **Impact:** Today the handlers do refuse: `IP.Recording` reads `IS.Wanted`, which reads the stand-down. A regression that lets one write while disabled would still be green.
- **Reachability:** Only the test inventory. The shipped code is correct.

---

## Measured non-findings (recorded so the next pass need not re-derive them)

- **Disabled state:** slash-commands-§7 holds. `NS.StandDown` unregisters every event (`addon:UnregisterAllEvents()`), cancels AceTimers, stands the bus record down and runs every module's `STAND_DOWN` step. The tooltip post call (`TooltipDataProcessor.AddTooltipPostCall`, which has no remove) is gated in its body (`IST.Active`). That is the sanctioned one-way-hook case in slash-commands-§7. `tests/test_disabled.lua` walks all ten steps and asserts registration counts on the mock's registration set.
- **Single write seam:** no `db.profile.x = y` writes outside `NS.SetByPath`. The account-wide stores (`global.prices`, `global.learnedRecipes`, `char.keyDefaulted`) are module-owned data, not settings rows.
- **Client detection:** no `WOW_PROJECT_*` and no interface-number comparisons. `Compat.ClientBuild` reads `GetBuildInfo` only to stamp learned recipes.
- **Layering:** a single `C.LAYERS` table. The window is `SetToplevel(true)`, clamped, and in `UISpecialFrames`.
- **Bindings.xml:** two `CLICK` bindings, `category="BINDING_HEADER_ITEMSEARCH"`, no `header=`, no `default=`. The runtime default key is a ratified row in `docs/ARCHITECTURE.md` → *Documented deviations*.
- **Load list:** `tests/run.lua` and `tests/perf.lua` both derive the addon's files from `Loader.tocFiles("ItemSearch.toc")`, and the library's from `LibKa0s.xml`. Every `tests/test_*.lua` on disk is in the suite list.
- **Verdict events:** the host's 12 `EVENTS` rows (`core/VerdictSetup.lua:81-85`) match the library's Forever event set exactly. `PLAYER_SPECIALIZATION_CHANGED` and `TRANSMOG_COLLECTION_UPDATED` are Retail-gated in the library.
