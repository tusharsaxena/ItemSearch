# 02 — Proposed changes (2026-12-08 review)

Standard resolved: **Ka0s WoW Addon Standard v2.127.0 (2026-12-07)**, read from the sibling checkout `../WowAddonStandards` at `969d90b`. That checkout is clean and equal to `origin/master`. Every change below was checked against it.

## HLD — themes

### T1. Judge what is hovered, not what the id rebuilds (F-001)

The tooltip's post call already has the hovered item's link (`data.hyperlink`). The badge and the Auctionator read should get that link wherever it is a plain string. They fall back to the base link only when the hovered one is absent or secret. The memo keys on the link actually judged, so two variants of one id no longer share an answer.

- *Alternative rejected:* resolve suffix stats inside Item Search and adjust the base verdict. That re-implements the verdict engine's input side beside `LibKa0s-Verdict-1.0`, which is the forking anti-pattern (`anti-patterns`; library-stack-§7 bar 1). The engine already accepts a link, so give it the right one.
- *Trade-off:* one memo entry per distinct link rather than per id. That is still bounded by what a player hovers in a session, the same growth the per-id memo already has.
- The window's verdict panel stays id-based: the window shows an item by id, and no variant is in hand there. Say so in `docs/known-limitations.md` (or in its Documentation-map row if the file is not yet triggered).

### T2. Notice ForeverDB_Full, whoever loads it (F-002; prepares for F-003)

Add one `NS.FEATURE_EVENTS` row, `ADDON_LOADED`. When its argument is `ForeverDB_Full`, and ForeverDB's base is already loaded, it runs the existing `onFull(false)` reset once. Add a stand-up step that runs the same check against `FDB.FullStatus() == "loaded"`, so a load that happened while the addon stood down is picked up. Neither path ever loads anything, so `fullDB = "never"` keeps its meaning: *never load*. It never meant *never notice*. Correct the header at `modules/ItemSearch.lua:36-37` to say what the code then does.

- *Alternative rejected:* polling `FullStatus()` per hover. That puts a per-hover read on the tooltip's perf ceiling, and nothing polls per frame today (`docs/performance.md`, *Budget*).
- *Alternative rejected:* folding Full's status into `IS.State()`'s state key. The state is a ForeverDB-base concept the diagnostics and the footer read, and mixing Full in changes what `"loaded"` means to every caller.

### T3. Isolate the teardown steps (F-004)

`runAll` gets the same shape `addon:OnSharedFeatureEvent` already has. Each step runs under `pcall`, a raise is logged to `NS.Debug("Init", …)`, the loop finishes, and the first error is raised again once `UnregisterAllEvents`, `CancelAllTimers` and `BusStandDown` have run. The stand-up uses the same helper, for symmetry.

- *Alternative rejected:* a second "emergency" teardown. That is the parallel-StandDown anti-pattern `slash-commands-§7` warns about.

### T4. Small corrections (F-005, F-006, F-008)

These are comment truth, an honest waypoint line, and two counts in the diagnostics report.

### T5. Re-vendor and upstream (F-003, F-007): see the upstream change-set below.

## Upstream change-set (lands outside this repo)

| ID | Finding | Owning repo / file | Change | Minor bump | Then, here |
|---|---|---|---|---|---|
| U-01 | F-003 | LibKa0s, already released (v1.127.0 ForeverDB minor 5, Recipes minor 1; v1.128.0) | none needed upstream | — | **Re-vendor LibKa0s v1.128.0 or later** into `libs/LibKa0s/` and `tests/_kit/` as its own commit via `/dev-copilot:wow-revendor-libka0s`, with a `docs/revendor/<date>-v1.128.0/` bundle. Update CLAUDE.md's provenance line and kit revision, `docs/testing.md`'s kit line, the test count and the README badge in the same change. The re-vendor decides whether to adopt `LibKa0s-Recipes-1.0` in place of `core/RecipeReagentsForever.lua`, `core/GatherNodes.lua` and `tools/seeds/recipes.py`. A decline goes into the owner's adoption-declines collation in the documentation, not into an issue (owner instruction, 2026-12-08). |
| U-02 | F-007 | LibKa0s, `LibKa0s/TooltipBlock*.lua`, `block:LineFont` | read the string's and the object's font once per refill touch, not per call | TooltipBlock minor +1 | re-vendor, then re-run `tests/perf.lua` and compare WARM minus FILL ONLY within one run |

No entry in this document targets a path under `libs/` or `tests/_kit/`.

## LLD — per change

### C-01 (F-001): pass the hovered link through the badge

- **Files:** `modules/ItemSearchTip.lua` (`onTooltip`), `modules/ItemSearchVerdict.lua` (`IVD.For`, `IVD.ClientFacts`), `tests/test_item_search_verdict.lua`, `tests/test_item_search_tip.lua` or `tests/test_item_search_tip_block.lua`.
- **Sketch:**

```lua
-- modules/ItemSearchTip.lua onTooltip, after itemID
local link = Compat.PlainLink(data)          -- data.hyperlink when a plain string (IsSecret-guarded), else nil
local verdict = o.badge and NS.ItemSearchVerdict.For(itemID, facts, me, link) or nil

-- modules/ItemSearchVerdict.lua
function IVD.For(itemID, facts, me, link)
    local key = link or itemID
    local e = memo[key]
    ...
    local item, cached = IVD.ClientFacts(itemID, facts, clientScratch, link)
    ...
    memo[key] = e
end
-- IVD.ClientFacts(itemID, facts, into, link): `local judged = link or info.link`, used for
-- NS.Compat.AuctionPrice(judged, itemID) and judgeOf(judged).
```

- `Compat.PlainLink` goes in `core/CompatSearch.lua` beside the other plain readers. That keeps the secret-value rule in one file (`docs/forever-quirks.md`; the Compat file's own *THE RULES* header).
- **Risk:** the lines cache (`modules/ItemSearchTipCache.lua`) keys on the verdict table's identity, so a per-link memo entry changes the key correctly with no change there. The comment at `core/CompatSearch.lua:646-647` becomes true.
- **Tests:** +2 cases. A hover whose `data.hyperlink` differs from the base link judges the hovered link (assert on the engine double's recorded argument). Two variants of one id keep two memo answers. The pass count moves 521 → 523, and `docs/test-cases.md` and the README badge move in the same commit (testing-§7).
- **Standards:** no new deviation. Respects `anti-patterns` (no local verdict engine) and the secret-value rule.

### C-02 (F-002): notice an outside ForeverDB_Full load

- **Files:** `modules/ItemSearch.lua`, `tests/test_item_search_prices.lua`.
- **Sketch:**

```lua
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ADDON_LOADED", "OnItemSearchAddonLoaded" }

local function noticeFull()
    if full.done or not (load.done and load.ok) then return end
    if NS.ForeverDB.FullStatus() == "loaded" then onFull(false) end
end

function NS.addon.OnItemSearchAddonLoaded(_, _, name)
    if name == "ForeverDB_Full" then noticeFull() end
end
NS.STAND_UP[#NS.STAND_UP + 1] = noticeFull
-- TryLoad: after a successful base load, call noticeFull() as well (Full may have come first).
```

- Correct the header at `:36-37`: *"When another addon loads Full (ADDON_LOADED), or had loaded it before ours, the same reset runs once, with no load of ours, whatever `fullDB` says."*
- **Risk:** `ADDON_LOADED` fires for every addon load, so the handler compares one string and returns. That is not a hot path. The new row must be in the registration set test_disabled step 2-3 empties, and it will be, because it is an `NS.FEATURE_EVENTS` row.
- **Tests:** +2 cases. With `fullDB = "never"`, a Full loaded by the fake from outside, followed by `ADDON_LOADED`, empties `IS.Kept` and moves `IS.SpotsGeneration()`, and `fake.fullLoads` stays 0. A Full already loaded before the base's first load is noticed by `TryLoad`. Both carry `-- red under:` comments (testing-§12). The count moves with C-01 (523 → 525, if they land together).
- **Standards:** clients-§11 holds: nothing loads, and only a reset runs. Events register through the one `NS.FEATURE_EVENTS` list (`slash-commands-§7`).

### C-03 (F-004): pcall-isolated teardown

- **File:** `core/ItemSearch.lua`.
- **Sketch:**

```lua
local function runAll(list, label)
    local first
    for i, fn in ipairs(list) do
        local ok, err = pcall(fn)
        if not ok then
            NS.Debug("Init", "%s step %d raised: %s", label, i, NS.SafeToString(err))
            if first == nil then first = err end
        end
    end
    return first
end

function NS.StandDown()
    NS.State.testMode = false
    openedForTest = false
    local err = runAll(NS.STAND_DOWN, "stand-down")
    NS.Window.StandDown()
    NS.HideSkinPicker()
    addon:UnregisterAllEvents()
    addon:CancelAllTimers()
    NS.BusStandDown()
    if err ~= nil then error(err, 0) end
end
```

- **Tests:** +1 case in `tests/test_disabled.lua` or `tests/test_loadorder.lua`. A planted raising `NS.STAND_DOWN` step still leaves `regSet()` empty, and the error still reaches the caller. Remove the planted step afterwards. `-- red under:` the current `runAll`.
- **Standards:** this is the single latch, made robust. No second teardown path (`slash-commands-§7`).

### C-04 (F-005): fix the OnEnable comment

- **File:** `core/ItemSearch.lua:200-201` → *"installed once a session; the stand-down unhooks it and the stand-up hooks it again (modules/ItemSearchTip.lua)."* No test.

### C-05 (F-006): count a nil `AddWaypoint` as declined

- **File:** `core/CompatSearch.lua:486-487` → `local ok, uid = pcall(…); return ok == true and uid ~= nil`.
- Verify against TomTom's `AddWaypoint` return before landing (F-006 is unverified). If TomTom always returns a uid, drop C-05.
- **Tests:** +1 case on the TomTom double (an `AddWaypoint` that returns nil gives `SetPin` → nil and the "No waypoint: this map takes none here." line).

### C-06 (F-008): two counts in the diagnostics `search` section

- **File:** `modules/Diagnostics.lua`. Add `prices: entries=%d cap=%d` (from `NS.ItemSearchPrices.Count`) and `learned: recipes=%d`, both read under the local `read` helper.
- **Tests:** extend the existing diagnostics case in `tests/test_item_search_prices.lua:328` with the new line. No count change if it is an added assertion rather than a new case.

### C-07 (F-009): split `tests/test_item_search_tip.lua` before the cap

- Move the sizes and fonts cases into `tests/test_item_search_tip_fonts.lua`. The case count is unchanged. `docs/test-cases.md` regroups under the new file heading and is regenerated with `--list` in the same commit. Optional; schedule it with the next tooltip feature.

## Expected watch-list movement (for the next release's regeneration to confirm)

C-01 adds a branch to `IVD.For` and `IVD.ClientFacts`, and C-03 adds one to `runAll`. Neither should approach CCN 15. Today's max is 15, with 0 warnings.
