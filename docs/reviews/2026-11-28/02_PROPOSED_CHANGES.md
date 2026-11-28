# 02 — Proposed changes: Ka0s Item Search (review 2026-11-28)

**Standard:** Ka0s WoW Addon Standard **v2.121.0 (2026-11-25)**, fetched over the network from `tusharsaxena/WowAddonStandards@master` (`STANDARDS.md` plus the 32 linked section files). The sibling checkout was rejected because it is not at origin/master. Every change below was checked against it. None introduces a deviation, and none needs a new `## Documented deviations` row.

Finding IDs refer to `01_FINDINGS.md`.

## HLD — themes

### T1. One stand-down step owns test mode's cleanup, unconditionally (F-001)

Test mode's teardown currently has two halves that disagree. `NS.StandDown` clears `NS.State.testMode` first. Then `TMODE`'s `STAND_DOWN` step decides whether to clean up from `active`/`shownTip`, two flags that track the window and the tooltip, not the canned reader. The cleanup that matters (emptying the per-item cache and the spot memo) has to follow **whether test mode was on**, and it must run whatever the window did.

- *Chosen:* `NS.StandDown` records `local wasTest = NS.IsTestMode()` before clearing, and announces the edge to the module directly: `NS.TestMode.StandDown(wasTest)`. Alternatively, the `TMODE` step runs `IS.Invalidate(); IS.ForgetSpots()` unconditionally, which is cheap: it empties two tables. The unconditional form is simpler and has no ordering dependency, so it is the recommendation.
- *Rejected:* making `IS.State()` move `lastState` while in test mode. That spreads test-mode awareness into the state machine and still misses a stand-down that happens while the state string is unchanged.
- *Rejected:* refusing `NS.ToggleTestMode` when the window is switched off. preview-mode lets test mode cover the tooltip block on its own, so a refusal there would be a behavior change that needs the owner's ruling. Instead, the toggle's line is made honest: if the window refuses, test mode still starts and says so once. See the LLD; flagged as an owner call.
- Load-bearing standard: slash-commands-§7 (stand-down is total and stand-up rebuilds from current state) and preview-mode (session-only, nothing canned survives).

### T2. Hold every degradation stub to the live surface (F-002)

testing-§8 asks for stub parity on a genuine library-absent load. The kit's `T.assertSurfaceParity` already does this for eight majors. Extend the same suite with ForeverDB (the library's reader against `NS.ForeverDB` on the degraded load) and Verdict (the major's kernel and an instance's method set against `stubLib()`/`stubEngine()`).

- *Rejected:* a hand-written member list in the test. That is the stub checked against itself, which testing-§12 counts as a test that cannot fail.
- Moves the pass count by +2 (two new cases). `docs/test-cases.md` and the README `[tests]` badge move in the same change (testing-§5).

### T3. Make a warm tooltip rebuild cheap (F-003)

The never-twice mark is reset by `OnTooltipCleared`, which is correct: the client clears before it refills. The fix is to make the refill cheaper, not to skip it.

- *Chosen, in this order, each measured by `itemSearchTipWarm`:*
  1. `IST.Options()` fills one module-level table in place, the way `IAU.Rule()` already does, instead of returning a new one.
  2. Keep the last `lines` array per `(itemID, options generation, verdict answer identity, me signature)`, and re-paint from it when nothing moved. The paint already takes a prebuilt array.
- *Rejected:* skipping a refill for the same item after a clear. The client's clear removed our lines, so skipping would leave a tooltip with no block (the bug R4-DW-06 fixed).
- *Rejected:* a per-hover `collectgarbage`. It costs more than the garbage.
- Proof: today's `itemSearchTipWarm` is **6088.6 B/iter**. The target is a measured drop in the same scenario, in one run. The in-client confirmation is a `/is perf` capture's `tooltipBlock` bucket (03 smoke S-3).
- performance-§9: this is offline evidence only. No new gate.

### T4. Tidy the move's leftovers (F-005, F-006, F-007, F-008, F-009)

These are small, independent edits: comments and private names, the dead stub member, a pure-read diagnostics call, cancelling two window timers on close or stand-down, and one more assertion in `test_disabled` step 6.

## Upstream change-set (separate — no edit under `libs/` or `tests/_kit/` in this repo)

### U-1 (F-004). LibKa0s: re-number one of the two v1.119.0 lines before either ships

- **Owning repo:** LibKa0s. Branches `feat/2026-11-27-itemsearch-split` (Verdict) and `feat/2026-11-27-feed` (Feed).
- **File:** `LibKa0s/DebugLogDiagnostics.lua` (`DIAG_MINOR`, the `MAJORS` list), plus `LibKa0s.xml` and the release notes.
- **Fix:** whichever branch merges second is rebased on the first. It takes the next release number (v1.120.0) and bumps `DIAG_MINOR` to **14**, with `MAJORS` listing both `"Verdict"` and `"Feed"` in `tests/majors.lua` order.
- **Re-vendor:** then copy the whole folder into **every** consumer of that release (ItemSearch, DropWatcher, LootHistory) as its own commit, and update each `CLAUDE.md` provenance line. Never edit `libs/LibKa0s/DebugLogDiagnostics.lua` in place in any of them.
- **This addon's exit:** a `Re-vendor LibKa0s v1.120.0` commit here, with `test_vendor_sync` running rather than skipping once the tag exists.

## LLD — per change

### C-1 (F-001). Test mode's stand-down empties the canned cache unconditionally

- **File:** `modules/TestMode.lua`, the `STAND_DOWN` step (`:173-175`).

  ```lua
  -- before
  NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
      if active or shownTip then TMODE.OnChanged(false) end
  end
  -- after
  NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
      -- The canned reader may have filled the per-item cache even with no window or tooltip up
      -- (the window switched off): empty it whatever was on screen, so no canned source
      -- survives into the stand-up (slash-commands-§7, preview-mode).
      TMODE.OnChanged(false)
  end
  ```

  `OnChanged(false)` already invalidates, forgets the spots, hides the sample tooltip only if it was shown, and clears the window only if `active`. Calling it unconditionally is idempotent.
- **Owner call (flag, do not decide):** `core/ItemSearch.lua:89-90`. When `NS.Window.Show()` refuses, test mode is on with only the tooltip block. Either keep that, with one extra line "Test mode is on for the item tooltip; the window is switched off.", or refuse the toggle. Both comply with preview-mode. Pick one and record the ruling.
- **Test (new case, +1):** `tests/test_test_mode.lua`, "test mode: a stand-down with the window switched off leaves nothing canned in the cache". Set `window.enabled=false`, `ToggleTestMode()`, `IS.Get(TM.FIRST)`, `SetByPath("enabled", false)`, `SetByPath("enabled", true)`, then assert `#IS.Get(TM.FIRST).drops == 0`. Add `-- red under: the STAND_DOWN step's "if active or shownTip" guard` (it reproduces red today: 3 drops).
- **Risk:** none known. A redundant `ForgetSpots` on every stand-down costs one table.

### C-2 (F-002). Two parity cases and a corrected header

- **File:** `tests/test_surface_parity.lua`, two new cases (+2):
  - `parity: the ForeverDB stand-in carries the library reader's whole surface`: `T.assertSurfaceParity(loadDegraded().ForeverDB, "LibKa0s-ForeverDB-1.0")`, with `Kit.setSurfaceSource` in `tests/run.lua` gaining `["LibKa0s-ForeverDB-1.0"] = mocks.LibStub("LibKa0s-ForeverDB-1.0", true)`.
  - `parity: the Verdict stand-ins carry every member the addon reaches`: the degraded `NS.Verdict` against the major, and the degraded `NS.VerdictEngine` against a live `V:New(host)` instance. Use the kit's allow-list argument for library members the addon never reaches, as the Options case does.
- **File:** `core/ForeverDBSetup.lua:15`. The comment becomes true once the case exists; leave the text alone.
- **Counts:** +2 cases. Regenerate `docs/test-cases.md` with `--list` and move the README badge in the same commit (testing-§5).
- **Risk:** if the live surface has members the stub lacks, the new case goes red. That would be a real F-002 instance: fix the stub, never the test.

### C-3 (F-003). Options filled in place; the block's lines kept per hover key

- **File:** `modules/ItemSearchTip.lua`.
  - `IST.Options()` (`:830`): replace `return { … }` with a module-level `local opts = {}`, filled field by field. Callers that keep the table (tests, `ISP.Order` through `.order`) only read it within the call. Check the call sites of `IST.Options` before landing.
  - `onTooltip` (`:1337-1358`): keep `last = { itemID, gen, verdict, linesRef }`. When the item, the options generation (bumped by any `tooltip.*` write's `onChange`, and by skin and test-mode changes) and the verdict table identity (`IVD.For` already answers the same table for an unchanged verdict) all match, call `IST.Paint(tip, last.lines, true)` without `IST.Lines`.
  - The `me` context (quest states, ranks) feeds the lines. Include `IS.Me`'s inputs that can move between rebuilds (`me.level`, the `ranks` table identity) in the key, or bump the generation on the events that already bump `IVD` (`QUEST_LOG_UPDATE`, `SKILL_LINES_CHANGED`, …).
- **Measurement:** `itemSearchTipWarm` bytes/iter before and after, in one run of `tests/perf.lua`. Expected direction: down from 6088.6. No figure is promised here.
- **Risk:** stale lines if a key input is missed. That is the reason for a characterization case first: pin today's `IST.Lines` output for a fixed facts/options/me triple, then change.
- **Complexity:** `onTooltip` gains one branch. It stays well under CCN 15. The next release regeneration should confirm `modules/ItemSearchTip.lua` stays in the 1000–1500 band and does not grow past about 1400 lines. RESULTS.md's disposition is already "peel next — the badge pill". If C-3 adds lines, peel the pill into its own module in the same milestone (layout-§1).

### C-4 (F-005). Names and comments

- `modules/ItemSearchTip.lua:29, :116, :921`: `dw.tipRule` → `is.tipRule`.
- `modules/ItemSearchTip.lua:39, :724`, `modules/ItemSearchVerdict.lua:2`, `tests/test_item_search_verdict.lua:1`: "Keep / Hold / Sell / Toss" → "Keep / Hold / Auction / Vendor / Toss", matching `locales/enUS.lua:443`.
- `settings/ItemSearchPage.lua`: `ctx.dwSectionList` → `ctx.isSectionList`, `ctx.dwSectionOrder` → `ctx.isSectionOrder` (private ctx fields; their readers in `tests/test_item_search_settings.lua:105, :221, :247` rename in the same commit). `:121` "five rows" → "the section rows".
- No pass-count movement.

### C-5 (F-006). Drop the unused kernel member

- `core/VerdictSetup.lua:46-52`: remove `ItemVerdict = none,` and change the `:11` comment to name only `Settings`.
- Land it after C-2's Verdict parity case. If the kit's parity reads the major's full surface, the case's allow-list then lists `ItemVerdict` as a library member the addon does not reach.

### C-6 (F-007). Diagnostics reads the state without moving it

- `modules/ItemSearch.lua`: split `IS.State()` into a pure `IS.PeekState()`, which computes the string, and the existing `IS.State()`, which calls the peek and then does the `lastState` bookkeeping.
- `modules/Diagnostics.lua:60`: `read(IS.PeekState)`.
- debug-logging-§14 (diagnostics read state, never act) shaped this.

### C-7 (F-008). Close and stand-down cancel the window's timers

- `modules/ItemSearchWindow.lua`: `ISW.Close()` cancels `searchTimer`.
- `retryUncached` keeps a generation counter that `ISW.Close` bumps. The `C_Timer.After` callback returns when its generation is stale. The callback cannot be cancelled, so it is fenced instead.
- slash-commands-§7: no timer survives the disable. Optional new case in `tests/test_disabled.lua` step 4: type into the box (`ISW.SetQuery("lin")`), disable, then assert `#M.__timers() == 0`. That is +1 if added.

### C-8 (F-009). Step 6 asserts no writes on the unconditional pass too

- `tests/test_disabled.lua`: after `:141`, add `assertEqual(#M.__svWrites(), 0, "SavedVariables writes by a handler fired after the stand-down")`, preceded by `-- red under: drop IS.Wanted()'s stand-down read (modules/ItemSearch.lua): IP.Visit's IP.Store writes global.prices`.
- An added assertion inside an existing case: no change to the pass count.

## Standards conformance

| Change | Conformance note |
|---|---|
| C-1 | Keeps slash-commands-§7's single latch (no second teardown path; the step stays in `NS.STAND_DOWN`) and preview-mode's "nothing canned survives". |
| C-2 | testing-§8 (parity on a real absent load, via the kit's helper rather than a hand list) and testing-§5 (inventory and badge move in the same commit). |
| C-3 | performance-§9 (offline scenario as evidence, no gate). No new perf bucket; `tooltipBlock` is already declared and bracketed (`modules/ItemSearchTip.lua:1374`). |
| C-4, C-5 | Comment and naming only. naming-cheatsheet's addon-scoped tokens (`is.*`). |
| C-6 | debug-logging-§14. |
| C-7 | slash-commands-§7 (timers cancelled at the disable). |
| C-8 | testing-§12 (a `-- red under:` comment on the negative assertion). |
| U-1 | library-stack-§5 / testing-§1 (vendored code is never patched in place; re-vendor the whole folder). |
