# 03 — In-client smoke tests, second pass 2026-11-28

Only what needs the WoW Forever client. Headless pre-flight, re-run once the changes land:
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0),
`python3 -m pytest -q tools/seeds`.

## Pre-flight

- Client: **WoW Forever** (`## Interface: 16001`). The addon is load-gated to `camelot` and does not load on Retail.
- Addons: Ka0s Item Search, **ForeverDB** (its first-use load is the precondition for every block), Pawn (optional, so gear verdicts answer), and Auctionator (optional, for the Auction lines). For S-3, also **Ka0s Loot History**.
- One character with at least one equippable item in its bags that is not an obvious upgrade (so the verdict judges it), plus some trade goods.
- `/console scriptErrors 1`, then `/reload`. Open `/is debug` (the debug console) to read the `[Perf]` lines.

## Per-change tests

### C-1 — nested perf buckets observed (F-001, F-004)

- **Setup:** out of combat, ForeverDB loaded (hover any item once, wait a second).
- **Steps:**
  1. `/is perf`, then follow the printed workflow to start a capture's clean arm.
  2. Hover the equippable bag item, move off, and hover it again. Then hover five different items.
  3. Open the window (`Ctrl-Alt-S` on the hovered item) so the verdict panel paints. Close it.
  4. Equip and unequip any item (a gear event, top level).
  5. End the capture and print its report (`/is perf` workflow).
- **Expected:** the bucket list indents `gear.rebuild` and `evaluate` under `tooltipBlock`. The nesting notes read *observed inside tooltipBlock and windowRender* or *… and at top level*, never a bare declared and unobserved claim. No Lua error.
- **Pass / Fail:** pass when both verdict buckets carry an observed-parent note and the report never claims a single containment for a bucket the steps reached from two places.
- **Record:** save the capture as a frozen `docs/perf-analysis/<YYYYMMDD-HHMMSS>/` bundle via `/dev-copilot:wow-perf-analysis`. This is also the `tooltipBlock` capture ItemSearch#5 owes.

### C-2 — no pinned tooltip fonts (F-002)

- **Setup:** EllesmereUI, or any tooltip addon with a live tooltip font or size setting, enabled.
- **Steps:**
  1. Hover a bag item with a full Item Search block (several sections). Note the sizes: label larger, body smaller.
  2. Move off the item. In the tooltip addon, change the tooltip font size (larger) **without** `/reload`.
  3. Hover an item **with no Item Search block** (Settings › Item Search › Item tooltip › turn the block off, or Shift-only on and Shift not held) that has as many lines as step 1's tooltip.
- **Expected:** every line of the step-3 tooltip draws at the new size, including lines 3 onward, which Item Search resized in step 1.
- **Pass / Fail:** pass when no line in step 3 is stuck at the pre-change size. **Today's code is expected to fail this** (F-002); run it once before the change to confirm the finding in the client.

### C-3 — offline scenario (no in-client step)

Headless only (`KA0S_KIT_CLIENT=forever lua tests/perf.lua`): `itemSearchTipWarm` and `tooltipFillOnly` both print. Nothing to do in the client.

### C-4, C-5 — docs and comments

None in the client.

### C-6 — test mode refuses with the window off (F-008)

- **Setup:** Settings › Item Search › Window: switch the Item Search window off.
- **Steps:**
  1. Type `/is test`.
  2. Right-click the launcher and click *Test mode*.
  3. Settings › General › Master controls: tick *Test mode*.
  4. Hover Linen Cloth (2589).
- **Expected:** each surface prints one line, "Item Search's window is switched off.", and test mode stays **off**. The launcher entry and the checkbox stay unticked, and the step-4 tooltip shows real sources with no "Test data" line.
- **Pass / Fail:** pass when all three surfaces refuse and nothing turns on.
- (If the owner drops C-6 and keeps tooltip-only test mode, replace this with: the refusal line does not print when test mode does start.)

## Cross-addon (S-3, upstream U-1 / F-003)

- **Setup:** Ka0s Item Search **and** Ka0s Loot History enabled.
- **Steps:** `/lh diagnostics` (Loot History's report), then read its identity header's running-majors line. Repeat with `/is diagnostics`.
- **Expected today:** Loot History's header names `Verdict` and not `Feed`, because Item Search's `DebugLogDiagnostics` minor 13 loaded first. **Expected after U-1 and both re-vendors:** each report names the majors its own addon loads.
- **Also, as for every multi-addon session:** type `/is` and `/itemsearch` and confirm each opens Item Search. Then open Settings → AddOns and confirm Ka0s Item Search appears once, with its pages (General, Item Search, Comparison, Profiles) once each.

## Regression suite

1. `/reload` cleanly with no Lua error, and again with ForeverDB disabled (no block, no error).
2. Log in on a fresh character: defaults populate, the Ctrl-Alt-S key defaults once if unbound, and ForeverDB does **not** load at login (`/is diagnostics` → `foreverDB: state=loading`).
3. Hover a bag item, a chat link (ItemRefTooltip), a loot-window item and a comparison tooltip (with *Comparison tooltips too* on). Each shows the block once, with the badge on the right and bullets on every row.
4. Enter and leave combat with the window open, then hover an item in combat. The block shows, and no `ADDON_ACTION_BLOCKED` appears.
5. Switch skins (General › Skin), then hover. The rule, badge and bullets take the new tones. Change the Badge font size and flags and confirm the pill grows and shrinks.
6. Profile switch, copy and reset (Profiles page): the badge and the sizes follow the new profile on the next hover.
7. `/is disable`, hover an item (no block), then `/is enable` and hover again (the block returns).
8. Open every settings page and toggle each Item tooltip row once.

## Performance spot-check

The C-1 capture above is the spot-check: read the **bucket figures**, never the frame-time delta between arms. Compare `tooltipBlock`'s ms/s with and without the verdict children. Keep the capture as its frozen bundle.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-1 | | | |
| C-2 | | | before-change run expected to fail (confirms F-002) |
| C-3 | headless | | |
| C-4 | n/a | | |
| C-5 | n/a | | |
| C-6 | | | owner decision on tooltip-only test mode |
| S-3 (U-1) | | | needs Loot History |
| Regression 1-8 | | | |
