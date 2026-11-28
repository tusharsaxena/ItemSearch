# 02 — Proposed changes (HLD + LLD), second pass 2026-11-28

Standard resolved: **Ka0s WoW Addon Standard v2.122.0 (2026-11-28)**, network fetch of `WowAddonStandards@master` (`STANDARDS.md`, its 32 linked sections, `ADDONS.md`). The sibling checkout was not used: its HEAD `b83f039` (local v2.122.2) is not origin/master `1647801`.

Findings are `F-001`..`F-008` in `01_FINDINGS.md`. Changes are `C-1`..`C-7`. Nothing here targets `libs/` or `tests/_kit/`.

## HLD — themes

### T1. Make the perf record say what nests in what (F-001, F-004)

**Rationale.** The four buckets are declared flat, but the verdict's two buckets run inside the tooltip and window buckets (probe: `gear.rebuild , tooltipBlock` in one hover). performance-§3 MUSTs a declared `within` and an observed parent at the recording call. The same seam has the per-call `NS.Perf` lookups and the metatable `on` accessor that performance-§2 rules out, so one change fixes both.

**Design.** One addon-owned piece of state, `perfParent`, holds the bucket whose Shape A bracket is open now. It is set only when the bracket took a stamp (`if t0 then perfParent = "tooltipBlock" end`) and cleared on the same exit. The verdict host's `perf.Note` passes `perfParent or false` as the observed parent: a key when inside a bracket, `false` at top level, the three states LibKa0s-Perf minor 15+ records. The descriptor declares `within = "tooltipBlock"` for `evaluate` and `gear.rebuild`, the dominant parent. The record then shows *observed inside tooltipBlock and windowRender* or *and at top level*, as performance-§3 asks of a sometimes-nested bucket, instead of claiming a single containment.

**Alternatives rejected.**
- *Delete nothing, add only `within`.* That leaves the containment *declared, unobserved*. performance-§3 says not to stop at a declaration nothing confirms.
- *Switch the two brackets to Shape B (`Perf.Open`/`Close`) so the library infers the parent.* performance-§2: Shape B MUST NOT be used on a hot path whose dormant cost must be one boolean test, and the tooltip post call is that path. The library also does not infer a parent from the bracket stack (`libs/LibKa0s/Perf.lua:683-684`).
- *Patch `libs/LibKa0s/Verdict.lua:248` to pass a parent.* That is a vendored file (library-stack-§5). It is not needed either, because the host's `Note` is the addon's own.

**Trade-off.** One module-level upvalue write per bracket, made only while capture is on. Dormant cost is unchanged.

### T2. Size the tooltip's lines through font objects, never `SetFont` on the client's strings (F-002)

**Rationale.** Under the client rule the module itself relies on (a string-level `SetFont` beats any font object; kit revision 50), restoring with `SetFont` pins every resized line for the session. A pinned line ignores later changes to `GameTooltipText`.

**Design.** `NS.ItemSearchTipFonts` owns three font objects (label, heading, body). Each is made once with `CreateFont` and repainted when a size setting, the skin or the base font moves. Each takes the base object's face and flags at the role's size. `ISTF.Apply` records the string's **font object** on first touch and calls `fs:SetFontObject(roleObject)`. `ISTF.Restore` calls `fs:SetFontObject(recorded)` and nothing else. No client string ever gets an explicit font. A string whose first reading shows an explicit font already (another addon's) is left alone, so its owner keeps control.

**Alternatives rejected.**
- *Keep `SetFont` and restore by `SetFont(nil)`.* There is no client contract for clearing a string-level font, so this would be built on guesswork.
- *Drop the text-size feature.* It is an owner ruling (2026-11-28).

**Trade-off.** Three named globals from `CreateFont` (as `ItemSearchBadgeFont` already is). One extra condition: a font object's base face must be read from `GameTooltipText` (or the string's recorded object) when the role object is repainted.

**Standards.** The text-size feature resizes `GameTooltip`'s own line strings. That sits beside anti-patterns #107 (*a Blizzard shared frame … `GameTooltip` itself … restyled*), and `docs/ARCHITECTURE.md` → *Documented deviations* has no row for it. C-2 keeps the same surface, so it adds no new deviation. The existing feature is **flagged for the owner** per CLAUDE.md: either add a register row `| anti-patterns #107 | … |` or take a standard change upstream. This review does not add the row itself.

### T3. Keep the evidence and the docs describing today's code (F-005, F-006, F-007, F-004's comments)

Small, mechanical: the offline scenario uses the tooltip double the suites already use, and three stale texts are corrected.

### T4. Test mode follows the window's refusal (F-008)

`NS.ToggleTestMode` answers the window's refusal instead of turning the mode on beside it, as `preview-mode` already has it refuse while stood down and in combat.

## Upstream change-set (separate)

### U-1 — `F-003`: one `DIAG_MINOR` shipped with two payloads

- **Owning repo:** LibKa0s (`https://github.com/tusharsaxena/LibKa0s`).
- **File:** `LibKa0s/DebugLogDiagnostics.lua` (`local DIAG_MINOR = 13`).
- **Fix:** release the Feed work (branch `feat/2026-11-27-feed`) as a tag whose `DebugLogDiagnostics.lua` takes **`DIAG_MINOR = 14`**, its running-majors list naming both Verdict and Feed. Then Loot History re-vendors that tag whole (its provenance line moves off the untagged "v1.119.0" payload).
- **Re-vendor here:** Item Search re-vendors the whole `libs/LibKa0s/` and `tests/_kit/` from that tag as its own commit, moves the CLAUDE.md provenance line, and keeps the `LibKa0s icons:` subset. `test_vendor_sync` holds it.
- **Not a local edit.** No change in this repo until the tag exists.

## LLD — per change

### C-1 (F-001, F-004) — observed parents and declared nesting

Files: `core/PerfSetup.lua`, `core/VerdictSetup.lua`, `modules/ItemSearchTip.lua`, `modules/ItemSearchWindow.lua`, `ItemSearch.toc` (comment only), `docs/performance.md`, `tests/test_perf.lua`.

`core/PerfSetup.lua`, descriptor:

```lua
buckets = {
    { key = "windowRender" },
    { key = "tooltipBlock" },
    -- the verdict engine's, inside the hover's or the repaint's bracket, or at top level (a gear event)
    { key = "gear.rebuild", within = "tooltipBlock" },
    { key = "evaluate",     within = "tooltipBlock" },
},
```

plus, published beside `NS.Perf` (both the live and the stub branch):

```lua
NS.PerfParent = { key = false }   -- the open Shape A bracket's key, false at top level
```

`modules/ItemSearchTip.lua` (and the same shape in `ISW.Refresh`), with the load-time upvalues performance-§2 requires:

```lua
local Perf, PerfParent = NS.Perf, NS.PerfParent      -- file scope, after core/PerfSetup.lua
...
local t0 = Perf.on and debugprofilestop()
if t0 then PerfParent.key = "tooltipBlock" end
local ok, wrote = pcall(onTooltip, tip, data)
busy = false
if t0 then PerfParent.key = false; Perf.Note("tooltipBlock", debugprofilestop() - t0) end
```

`core/VerdictSetup.lua`: keep the host's own `Note`, now passing the parent. Replace the `__index` accessor with a plain field kept in step with the capture:

```lua
host.perf = { on = false, Note = function(key, ms) NS.Perf.Note(key, ms, NS.PerfParent.key) end }
-- `on` mirrors NS.Perf.on: set by the Perf descriptor's onChange hook (core/PerfSetup.lua), which
-- the library calls when the capture's state moves (libs/LibKa0s/Perf.lua `publishState`).
```

Risk: `onChange` must fire on capture start and stop. `publishState` is called on state changes, but the implementer must **verify** it covers start, stop and the suspend arm. If it does not, keep the accessor (documented as the one exception), not a second mechanism. The window's bracket must restore `PerfParent.key` on the early return at `ISW.Refresh`'s `if not (frame and frame:IsShown()) then return end`. That return precedes the stamp today, so the order stays. Shared state: `PerfParent` is a table field rather than a reassigned upvalue, so one table read stays the cost.

Comments: `ItemSearch.toc:63` becomes `# LOAD-BEARING: NS.Perf and NS.PerfParent, file-scope upvalues in modules\ItemSearchTip.lua and modules\ItemSearchWindow.lua.` `core/PerfSetup.lua:6` stays true once the upvalues exist.

Tests: `tests/test_perf.lua` gains one case. A hover of an equippable item with a cold verdict memo and capture on records a `P.Note` stand-in that keeps its **third** argument, and asserts `gear.rebuild` or `evaluate` arrived with parent `"tooltipBlock"`. A direct `RefreshGear` arrives with `false`. `-- red under:` a host `Note` that drops the parent. This **adds one case**: `docs/test-cases.md` and the README `[tests]` badge move 485 → 486 in the same change (testing-§7).

`docs/performance.md`'s bucket table gains the `within` column and the mixed-parent note.

### C-2 (F-002) — role font objects

Files: `modules/ItemSearchTipFonts.lua`, `tests/test_item_search_tip.lua`.

Sketch:

```lua
local roles = {}   -- label / heading / body -> a CreateFont object, made once
local function roleFont(role, size, base)        -- base: the string's recorded font object
    local obj = roles[role]
    if not obj then obj = CreateFont("ItemSearchTip" .. role .. "Font"); roles[role] = obj end
    local face, _, flags = ISTF.PlainFont(base or GameTooltipText)
    if face and (obj.__size ~= size or obj.__face ~= face) then obj:SetFont(face, size, flags); obj.__size, obj.__face = size, face end
    return obj
end

function ISTF.Apply(tip, fs, size)        -- record the font OBJECT; never SetFont a client string
    ... local own = fs:GetFontObject() ...
    fs:SetFontObject(roleFont(roleOf(size), size, own))
end

function ISTF.Restore(tip)                 -- SetFontObject(recorded) only
```

The final code keys by role rather than by size; the sketch is shape only. A string whose `GetFont` disagrees with its font object (an explicit font another addon set) is skipped.

Risks: (1) A role object made from `GameTooltipText`'s face must follow a skin or font change. Repaint it from `IST.ForgetLooks`, which already runs on skin switches, and on the size rows' writes. (2) The comparison tooltips' strings may carry `GameTooltipTextSmall`-class objects; recording and restoring the object keeps each one's own.

Tests: one new case. After a hover and a clear, changing `TDP.LINE_FONT`'s size reaches **every** line (`-- red under:` a restore by `SetFont`, today's code). The existing case at `tests/test_item_search_tip.lua:1131` keeps passing. **Adds one case** (with C-1: 485 → 487). `docs/test-cases.md` and the badge move in the same change.

### C-3 (F-005) — the offline warm hover on the suites' tooltip double

File: `tests/perf.lua` (the `itemSearchTipCold` / `itemSearchTipWarm` block, lines 74-99).

Replace the bare `local tip = { lines = 0 }` with `tests/mock_tooltip_data.lua`'s `tdp.tooltip("GameTooltip")` (installed in the instance's `mock` hook), and the `clear()` helper with `tdp.show`. Add a `tooltipFillOnly` row: the same fill with `tooltip.enabled = false`, so the block's share reads as Warm minus FillOnly within one run (performance-§9: compare within a run). Expected direction: Warm rises well above 1368 B because the double's own `SetFont`/`AddLine` records are counted. The figure that matters is Warm − FillOnly, and with C-2 the double's `SetFont` cost drops out. Scenarios are not test cases, so the inventory and badge do not move (testing-§7). `docs/performance.md` restates its tooltip figures from the next run. The release's automated-test run regenerates `RESULTS.md`.

### C-4 (F-006) — `docs/testing.md`

Rewrite lines 46-49's parenthesis: `test_vendor_sync` (testing-§11, delegating to the kit; three cases, each a declared skip, never a pass, while `../LibKa0s` cannot resolve the tag CLAUDE.md's provenance line names). Drop the frozen counts, and leave counts to `docs/test-cases.md` (documentation: one home for a number).

### C-5 (F-007) — `core/VerdictSetup.lua` header

Lines 31-33: "… which registers its handlers; the first gear read waits for the first hover or window ask (lazy, LibKa0s#108; see the stand-up step below); it stands down with the addon …".

### C-6 (F-008) — test mode refuses when the window does

File: `core/ItemSearch.lua` (`NS.ToggleTestMode`), `tests/test_test_mode.lua`.

```lua
if not NS.IsTestMode() and not NS.Window.IsShown() and not NS.ItemSearchWindow.Available() then
    NS.Print(NS.L["Item Search's window is switched off."])   -- the window's own refusal, once
    return false
end
```

This goes before the flip, so all three surfaces (verb, launcher entry, Master-controls box) refuse together and the checkbox stays unticked (preview-mode's *refuse on every surface alike*). Risk: the sample tooltip without the window becomes unreachable through test mode while the window is off, which is the intended reading. **Owner check:** if the owner wants tooltip-only test mode with the window off, drop C-6 and keep only a clearer line. New case in `tests/test_test_mode.lua` (`-- red under:` the flip before the refusal). **Adds one case.**

### C-7 (F-004 comments) — rolled into C-1.

## Test-count movement

C-1 +1, C-2 +1 and C-6 +1 give **485 → 488** passed (1 skip unchanged) if all three land. Each moves `docs/test-cases.md` (regenerated with `lua tests/run.lua --list`) and the README `[tests]` badge in its own commit. C-3, C-4 and C-5 move nothing.

## Standards conformance (per change)

| Change | Conformance |
|---|---|
| C-1 | performance-§2 (load-time upvalue; plain boolean gate) and performance-§3 (`within` declared; observed parent passed; mixed parents recorded rather than collapsed). Rejected: Shape B on the hover (performance-§2) and editing `libs/` (library-stack-§5). |
| C-2 | No new deviation: the same client strings are touched as today, through `SetFontObject` only. The existing surface is flagged against anti-patterns #107 for the owner (T2). Font objects come from `CreateFont`, and each string keeps a font object before any `SetText` (client-quirks: bare FontString). |
| C-3 | performance-§9: scenarios stay outside the gate, compared within one run, never counted as cases (testing-§7). |
| C-4 | documentation: counts live in the generated inventory. |
| C-5 | comments only. |
| C-6 | preview-mode: test mode refuses alike on every surface. |
| U-1 | library-stack-§5 / testing-§11: fix upstream, then a whole-folder re-vendor; never an edit in `libs/`. |

## Watch-list note for the release

C-2 adds a small `roleFont` helper and slims `ISTF.Apply`/`Restore`, so `modules/ItemSearchTipFonts.lua` stays well under the cap. C-1 adds two lines to `IST.OnTooltip` and `ISW.Refresh`, with no CCN movement expected. The next release's sighted run confirms both.
