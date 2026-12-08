# 01 — Findings: Ka0s Item Search, full-repo review (2026-12-08)

**Verdict: minor issues.** Nothing blocks a release. Every suite is green and lint is clean. This pass found two functional gaps in what the tooltip shows. The verdict badge and the Auctionator price judge the base item, never the hovered link (F-001). ForeverDB_Full loaded by another addon is never noticed until Item Search's own window asks (F-002). There is one live cross-addon split: Ka0s TradeCraft and Loot History ship a newer ForeverDB minor that takes over Item Search's reads (F-003). The teardown path also has a design hazard (F-004). The rest are Low.

**Resolved scope:** the whole repository (`all` directive). Repository `/mnt/d/Profile/Users/Tushar/Documents/GIT/ItemSearch`, branch `feat/2026-12-08-collection-sweep`, HEAD `0f302d6`, clean tree. All authored Lua was in scope: `core/`, `modules/`, `settings/`, `defaults/`, `locales/`, and `tests/` without `tests/_kit/`. So were `tools/seeds/`, the TOC, `Bindings.xml`, `.pkgmeta`, `.luacheckrc` and the docs. The 33 commits since the last review's HEAD `a08a514` got the closest reading: the TooltipBlock port (TB-IS), HeaderButtons (HB-IS), the v1.124.0 and v1.124.1 re-vendors, the settings reorg and the short window title. `libs/` and `tests/_kit/` are vendored, so only their descriptor and stub seams were reviewed. The frozen bundles `docs/reviews/2026-11-28/` and `docs/reviews/2026-11-28-2/` were read for context and not touched.

Profile: `dev-copilot-profile` printed `profile=wow kind=addon`. `scripts/roster_clients.py ItemSearch` printed `forever`, so every Lua run used `KA0S_KIT_CLIENT=forever` (`tests/client_pin.lua` enforces the same).

Standards cross-check: sibling checkout `../WowAddonStandards` at `969d90b`, **v2.127.0 (2026-12-07)**. It passed all three checks: `git status --porcelain` empty, `HEAD` equal to `git ls-remote origin refs/heads/master`, and no fetched copy to diff against.

## Measurement run

Every suite ran today (2026-12-08) from the repo root through `~/.claude/dev-copilot/bin/ka0s-bounded`, except pytest, which ran under `timeout 300`. Output went to the session scratchpad and nothing was written into the repo. `git status --short` was empty afterwards.

| Suite | Result | Command |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 105 files | `ka0s-bounded luacheck .` |
| Headless suite (Forever) | **pass**: 521 passed, 0 failed, 1 skipped, 522 total. The skip is the kit's `diagnostics contract: an addon that opts out …` case; this addon keeps the default. | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua` |
| `--list` inventory | **pass**: identical to the committed `docs/test-cases.md` (CR-stripped `diff`: 0 lines) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua --list > <scratch>/list.txt` |
| Seed contract | **pass**: 12 passed | `timeout 300 python3 -m pytest -q -p no:cacheprovider tools/seeds` |
| Offline perf | **ran** (ms / api / bytes per iteration): windowRenderOff 0.0250 / 4.0 / 1656.2 · windowRenderOn 0.0217 / 6.0 / 1656.9 · settingsRead 0.0007 / 0 / 0 · itemSearchTipCold 0.3696 / 0 / 22299.9 · itemSearchTipWarm 0.2571 / 0 / 7259.5 · tooltipFillOnly 0.0052 / 0 / 544.7 · itemSearchTipAsk 0.0315 / 0 / 448.6 | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/perf.lua` |
| Complexity (sighted, kit rev 68) | **pass**: 0 warnings, max CCN 15, 21555 NLOC / 2809 functions. No blind or crashed files reported. | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | not applicable (no root `Makefile`) | — |
| Vendor sync | **pass**. In-suite, `test_vendor_sync` passes. By hand: `git -C ../LibKa0s archive v1.124.1 LibKa0s testkit` into scratch, then `diff -rq --strip-trailing-cr`. `libs/LibKa0s` differs only by the pruned `media/icons/**` (CLAUDE.md's `LibKa0s icons:` list) and `media/sounds/callout`, with 0 differing files. `tests/_kit` is identical. | as shown |
| Cross-addon, class 1 (slash) | **clean**: 40 roots over the 21 roster addons, no duplicate token, no raw `SLASH_*` in any TOC load list. Item Search claims `is` and `itemsearch`. | the overlay's two loops, TOC-load-list scope, `$@` derived from `WowAddonStandards/standards/ADDONS.md` (21 rows) |
| Cross-addon, class 2 (minors) | **split, mid-sweep**: 2 distinct lines. 19 addons at v1.124.1 (Item Search among them; `ForeverDB:4 Feed:4`, no Recipes). TradeCraft (v1.127.0) and LootHistory (v1.128.0) print `Feed:5 ForeverDB:5 Recipes:1`. See **F-003**. | the overlay's class-2 loop; provenance tags from each `CLAUDE.md` |
| Cross-addon, class 3 (bytes) | **no same-minor byte split**. Against AbsorbTracker (v1.124.1), only LootHistory and TradeCraft differ (`DebugLogDiagnostics.lua`, `Feed.lua`, `FeedModel.lua`, …). The file minors moved with them (`DIAG_MINOR` 15 → 16; `git -C ../LibKa0s grep '^local [A-Z_]+_MINOR'` at v1.124.1 against v1.128.0), so this is a version split, not an in-place edit. | `diff -rq AbsorbTracker/libs/LibKa0s <A>/libs/LibKa0s`, plus the per-file minor grep |
| Cross-addon, class 4 (`## Interface:`) | **clean**: Retail slot `120105` only, Forever slot `16001` only. Item Search is `16001` with `AllowLoadGameType: camelot` / `ExcludeLoadGameType: standard`. | the overlay's class-4 loop |

Committed artifacts compared with today's run:

- `docs/automated-tests/RESULTS.md` and its newest bundle `20261128-015157` are **stale**: the runner reports *"measured da73c74, 73 commit(s) behind HEAD"*. The bundle has 448 cases / 445 passed / 3 skipped; today has 522 / 521 / 1. It has 2588 functions; today has 2809. It lists 5 files in the band; today has 6 (below). Max CCN 15 and 0 warnings agree. The record is regenerated at release, so this is stale, not wrong.
- `docs/test-cases.md` agrees with today's `--list`.
- The README `[tests]` badge `521/521` agrees.
- `docs/performance.md`'s tooltip figures (COLD 22297–22300, WARM 7257–7260, FILL ONLY 545, ASK 449 bytes) agree with today's 22299.9 / 7259.5 / 544.7 / 448.6.

layout-§1 on-notice band (1000–1500 lines), default scope. The command `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | tr '\n' '\0' | xargs -0 wc -l | awk '$2!="total" && $1>=1000'` covers the 105 tracked authored Lua files and finds 6: `tests/test_item_search_tip.lua` 1392, `modules/ItemSearchTip.lua` 1279, `tests/test_item_search_window.lua` 1249, `modules/ItemSearchWindow.lua` 1149, `modules/ItemSearchModel.lua` 1106, and `core/RecipeReagentsForever.lua` 1025 (generated). None is over 1500. See F-009.

Line endings, as an observation only (the audit owns this check). `git ls-files --eol` gives `w/crlf` 415, `w/-text` 100 and `w/lf` 4. A CR-count against LF-count sweep over the tracked `*.lua`, `*.md`, `*.toc` and `*.xml` files outside the frozen stores found 0 stragglers.

---

## Medium

### F-001: The verdict badge and the Auctionator price judge the base item, never the hovered item's own link `[correctness]`

- **Where:** `modules/ItemSearchTip.lua:1217`, `local itemID = TipBlock.ItemID(data)`. The post call keeps only the id and drops the rest of the link. `modules/ItemSearchVerdict.lua:816`, `local info = NS.Compat.ItemInfoByID(itemID)`, which is `C_Item.GetItemInfo(itemID)` (`core/CompatSearch.lua:257-258`), so `info.link` is the base item's link. `:829`, `item.auctionPrice = rule.on and NS.Compat.AuctionPrice(info.link, itemID) or nil`. `:833`, `item.gear, item.newCollect = judgeOf(info.link)`. `:905`, `local e = memo[itemID]`, so the memo holds one answer per id.
- **Problem:** The engine and Auctionator both get a link built from the id alone. Any random-suffix, enchant, item-level or bonus data in the hovered item's own link (`data.hyperlink`) never reaches them, and every variant of one id shares one memo entry. Pawn scores the suffixless base item, and Auctionator prices it. `core/CompatSearch.lua:646-647` says the link read *"tells item levels and suffixes apart"*. Its only caller passes a link that carries neither.
- **Impact:** The badge can say Toss, Vendor or Keep for the wrong stats. It can also show the base item's auction price rather than the variant's. That contradicts the seam's own promise at `core/VerdictSetup.lua:6-7`: *"the one Ka0s Drop Watcher judges your loot with, so the two addons answer the same item the same way"*. Drop Watcher judges the dropped item, not a rebuilt base link.
- **Reachability:** Any player with the badge on (the default) who hovers an item whose own link carries more than its id. Whether WoW Forever 1.60.1 produces such links (random-suffix gear in particular) is **unverified** in this repo. Neither `docs/forever-quirks.md` nor any test mentions suffixes, so this is graded Medium, not High.
- **Coverage:** No case hovers an item whose link differs from its base link. `tests/test_item_search_verdict.lua` judges by id throughout, so the gap is a missing case, not a sleeping one.

### F-002: ForeverDB_Full loaded by another addon is never noticed until Item Search's own window asks for it `[correctness]` `[cross-addon]`

- **Where:** `modules/ItemSearch.lua:185-191`. `IS.TryFull` resets on `status == "loaded"` only after `if not full.asked or IS.FullPolicy() ~= "window" … then return false end`. There are three callers: `IS.WantFull` (the window's open, `:206-209`), `IS.TryLoad` (`:151`) and the regen handler (`:421`). The header at `:36-37` claims more: *"When another addon already loaded Full, the same reset runs once, with no load of ours."*
- **Problem:** `onFull` (`:166-179`) is the one place that empties the per-item cache and the spot memo when Full arrives. Nothing reaches it when another addon loads Full: no `ADDON_LOADED` row, and no check from the tooltip path. It is reached late on the window's next first open with `fullDB = "window"`, and never with `fullDB = "never"`.
- **Impact:** Item Search's caches keep facts read from the base slice for the rest of the session: each item's static facts (`IS.Kept`) and the spot memo (`modules/ItemSearchModel.lua:726`). Items hovered after the load read Full, because the library answers from Full once it is in. So one session shows two answers for the same kind of question, depending on when an item was first hovered. The quest-giver zones and the ranking by your zone use spots, which minor 4 already reads from Full. Once a minor-5 copy wins (F-003), the drop, skinning and vendor rows do too.
- **Reachability:** Any player running Item Search with Ka0s TradeCraft, whose Recipe tree loads ForeverDB_Full on its first open (`TradeCraft/defaults/Profile.lua:32`, `TradeCraft/core/Bus.lua:74`), if they hover items before Item Search's window has had its first open of the session. With `fullDB = "never"`, every session.
- **Coverage:** `tests/test_item_search_prices.lua:266-326` loads Full only through Item Search's own window. No case loads Full from outside.

### F-003: TradeCraft and Loot History vendor ForeverDB minor 5, which takes over Item Search's minor-4 reads in a shared session `[cross-addon]`

- **Where:** Class 2 above. Item Search, `libs/LibKa0s/` at v1.124.1, has `ForeverDB:4`. `TradeCraft/libs/LibKa0s/` (v1.127.0) and `LootHistory/libs/LibKa0s/` (v1.128.0) have `ForeverDB:5`, plus `Recipes:1`, `Feed:5` and `DebugLogDiagnostics` 16.
- **Problem:** LibStub admits the higher minor whatever the load order. Item Search loads first alphabetically, then LootHistory's or TradeCraft's minor 5 upgrades the shared `LibKa0s-ForeverDB-1.0`. In minor 5, `ItemSources`, `SkinnedFrom`, `VendorPrice` and `VendorPriceAt` read ForeverDB_Full's rows whenever Full is loaded, and `ItemSources` gains `origin` and `vendorInfo` (LibKa0s `CHANGELOG.md` at v1.128.0, line 46). Item Search's suite only ever ran minor 4.
- **Impact:** In those sessions Item Search runs library code its own gate never exercised. Combined with F-002, its source rows switch silently from base to Full partway through the session. The minor-5 notes say `vendors` keeps its id form for Item Search, so nothing is expected to raise. The concern is the untested path and the F-002 staleness, not a crash.
- **Reachability:** Any player running Item Search together with TradeCraft or LootHistory, every session (I loads before L and T, and the higher minor wins).
- **Fix direction:** Re-vendor LibKa0s v1.128.0 or later into Item Search as its own commit (`/dev-copilot:wow-revendor-libka0s`), never an edit under `libs/`. That re-vendor also brings `LibKa0s-Recipes-1.0`, which now carries the WoW Forever recipe table, its generator and `GatherNodes`, which Item Search still keeps as `core/RecipeReagentsForever.lua`, `core/GatherNodes.lua` and `tools/seeds/recipes.py`. Adopting it is the re-vendor's call. If the re-vendor declines, record that in the owner's adoption-declines collation in the documentation, not as an issue (owner instruction, 2026-12-08).

### F-004: One raising teardown step leaves the addon half-stood-down while the latch reads down `[error-handling]` `[design]`

- **Where:** `core/ItemSearch.lua:56-58`, `local function runAll(list) for _, fn in ipairs(list) do fn() end end`, called first in `NS.StandDown` (`:136-145`), ahead of `addon:UnregisterAllEvents()`, `addon:CancelAllTimers()` and `NS.BusStandDown()`. `NS.STAND_DOWN` has 8 steps in 8 files, two of them library calls (`NS.VerdictEngine:StandDown()`, `block:ReleaseAll()`).
- **Problem:** The latch records `down` before it calls the host (`libs/LibKa0s/Lifecycle.lua:133-139`, *"`down` is updated BEFORE the callback is invoked"*). If one step raises, the latch reads down while every game event, timer and bus receiver is still live. The same file handles this risk for events: `addon:OnSharedFeatureEvent` (`:44-54`) runs each handler under `pcall` and raises the first error after the loop. The teardown gets no such isolation.
- **Impact:** This is the half-alive state `slash-commands-§7` exists to prevent. A disabled addon keeps hearing `PLAYER_REGEN_DISABLED`, merchant and trade-skill events, and `/is enable` cannot recover it, because the latch is already down.
- **Reachability:** Nobody today: no step is known to raise. It becomes any player who disables the addon or starts a `/is perf` capture, as soon as any step, or a library update behind one, starts raising. Capped at Medium.

## Low

### F-005: OnEnable's comment says nothing takes the tooltip hook down; the stand-down unhooks it `[naming]`

- **Where:** `core/ItemSearch.lua:200-201`, *"installed once a session; it reads the switch and the stand-down on every tooltip, so nothing here takes it down."* That contradicts `modules/ItemSearchTip.lua:5-7` (*"unhooked by a stand-down and hooked again by a stand-up"*) and the code at `:1272-1279`, which since TB-IS calls `TipBlock.UnhookType("Item", postCall)` on stand-down.
- **Impact:** A reader of the lifecycle entry point gets the pre-port model and may "fix" the teardown back to a draw gate.
- **Reachability:** A comment; no runtime effect.

### F-006: A TomTom waypoint TomTom refused is announced as set `[correctness]`

- **Where:** `core/CompatSearch.lua:486-487`, `local ok = pcall(tt.AddWaypoint, …); return ok == true`. Only a raise counts as failure. A `nil` return from `AddWaypoint` is reported as success, and `ISW.SetPin` then prints *"Waypoint set: …, shown by TomTom."*
- **Impact:** One misleading chat line when TomTom declines the point.
- **Reachability:** A player with TomTom chosen as the waypoint method who pins a spot TomTom declines. Whether TomTom's `AddWaypoint` returns nothing on a declined point was **not verified** against TomTom's source here.

### F-007: The tooltip block's warm hover cost sits in the library's `LineFont` `[upstream]` `[perf]`

- **Where:** LibKa0s, `LibKa0s/TooltipBlock*.lua` (`block:LineFont`). `docs/performance.md:53-60` records that at TB-IS a warm hover rose from about 0.12 to about 0.21 ms on the double, and a probe placed the added time in `LineFont`'s repeated font reads. Today's run: WARM 0.2571 ms and 7259.5 B against FILL ONLY 0.0052 ms and 544.7 B (same run).
- **Impact:** Small per-hover CPU on every item tooltip refill. The in-client `tooltipBlock` capture that would decide whether it matters has not been recorded (`docs/perf-analysis/` holds no capture).
- **Reachability:** Any player with the tooltip block on, every item hover. The size of the effect is unmeasured in the client.
- **Fix direction:** In LibKa0s: trim `LineFont`'s font reads, bump the TooltipBlock minor, then re-vendor here. Not a local edit.

### F-008: The diagnostics report omits the two account-wide stores that grow `[observability]`

- **Where:** `modules/Diagnostics.lua`, `search(out)`. It reports ForeverDB's state, Full, the recipe build and the key. It does not report `db.global.prices` (capped at `C.ITEM_SEARCH.PRICE_CAP = 5000`, `core/Constants.lua:210`) or `db.global.learnedRecipes`.
- **Impact:** A report from a player with a slow merchant open or a bloated SavedVariables file cannot show how close the price store is to its cap, or how many learned recipes it carries.
- **Reachability:** Only a developer or player reading `/is diagnostics`.

### F-009: `tests/test_item_search_tip.lua` is 108 lines under the layout-§1 cap and growing `[tests]` `[maintainability]`

- **Where:** 1392 lines today (band census above), up from 1318 at the 2026-11-28 second pass.
- **Impact:** The next tooltip feature that adds its cases here crosses 1500. Splitting along an existing seam (sizes and fonts against sections and rows) is cheaper now than at the cap.
- **Reachability:** Maintainers only; no runtime effect.

## Upstream and cross-addon findings, grouped

- **F-003** `[cross-addon]`: TradeCraft (v1.127.0) and LootHistory (v1.128.0) against the 19 addons at v1.124.1, Item Search among them. Remedy: re-vendor in each lagging consumer.
- **F-007** `[upstream]`: LibKa0s, TooltipBlock `LineFont`. Remedy: fix upstream, bump the minor, re-vendor.
- F-002 is a local fix (Item Search's own `modules/ItemSearch.lua`) whose trigger is cross-addon.

## Measured non-findings (recorded so the next pass need not re-derive them)

- **Disabled state (slash-commands-§7):** `tests/test_disabled.lua` asserts on the mock's registration set (`regSet()` empty, step 2-3). Step 6 fires every baseline event and proves each reached a handler through `M.__fireUnconditional`. Step 8 drives Left and Right clicks and both binding buttons. Step 10 runs `T.assertLatchHoldOrder`. Steps 2-3, 6, 8, 9 and 10 carry `-- red under:` comments. The tooltip hook's unhook is covered by `tests/test_item_search_tip_block.lua:182`.
- **Degradation stubs:** `test_surface_parity` holds the ForeverDB stub to the library's whole surface (`tests/test_surface_parity.lua:77-78`). The `NS.Perf` stub covers every member the addon reads: `on`, `Note`, `OnCommand` (`git ls-files '*.lua' | grep -vE '^(libs/|tests/)' | xargs grep -ohE 'NS\.Perf[.:][A-Za-z_]+|\bPerf[.:][A-Za-z_]+' | sort | uniq -c`).
- **Perf buckets:** all four declared buckets are reached. `windowRender` and `tooltipBlock` are bracketed in the addon. `gear.rebuild` and `evaluate` come through `host.perf`, `within = "tooltipBlock"`, with the observed parent passed per note.
- **Taint / secret values:** the post call reads `data` through `TipBlock.ItemID` only, never another line's text. Client reads go through `plainString` / `plainNumber` / `IsSecret`. No `hooksecurefunc` on Blizzard functions, and no Blizzard handler driven from addon code (`grep -nE 'hooksecurefunc|SecureHook|_OnClick\(|_Hide\(|_Show\('` over authored source: 0 hits). `SetBinding` runs only out of combat, and the runtime default key is a ratified deviation (`docs/ARCHITECTURE.md:231`).
- **Client detection:** the only `GetBuildInfo` read is `Compat.ClientBuild` (`core/CompatSearch.lua:274-275`), which stamps learned recipes. No client decision reads it, and no `WOW_PROJECT_*` appears outside Compat.
- **Frame layering:** the only literal strata call is `C.LAYERS.STRATA.WINDOW` (`modules/ItemSearchWindow.lua:636`) with `SetToplevel(true)` (`:637`). Levels go through `C.LAYERS.LEVEL.*`.
- **Single write path:** no direct `db.profile.x = y` in authored non-test source (`grep -nE 'db\.profile[.%[][^=]*=[^=]'`: 0 hits).
