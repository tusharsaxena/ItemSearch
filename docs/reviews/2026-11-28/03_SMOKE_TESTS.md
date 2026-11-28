# 03 — In-client smoke tests: Ka0s Item Search (review 2026-11-28)

These are for what only the game client can verify. Lint, the headless suite, the offline perf scenarios and the complexity run already ran headless (see the measurement block in `01_FINDINGS.md`).

**Headless pre-flight, after the changes land (one line):** `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and `python3 -m pytest -q tools/seeds`.

## Pre-flight (in client)

- Client: **WoW Forever** (interface 16001). The addon must not appear in the AddOns list on Retail. That is a clients-§6 smoke check; confirm it once on a Retail login.
- Installed: Ka0s Item Search from this branch and ForeverDB (plus ForeverDB_Full for S-3). For S-4, also Ka0s Drop Watcher and Ka0s Loot History from their current branches.
- `/console scriptErrors 1` before testing. Keep BugSack or the default error frame visible.
- Character: any level 5+ character near a vendor, with Tailoring or Mining for the crafting rows.

## Per-change tests

### S-1: C-1, test mode leaves nothing canned behind after a stand-down

- **Setup:** fresh session. `/is set window.enabled false` (echoes `window.enabled = false`).
- **Steps:**
  1. `/is test`. Expect the "window is switched off" line and test mode on (see the owner call in C-1).
  2. Hover a **Linen Cloth** in your bags, or link one with `/run print(select(2, C_Item.GetItemInfo(2589)))` and hover the link. The block shows "Test data: these sources are made up" and made-up drops (Riverpaw Scout).
  3. `/is disable`, then `/is enable`.
  4. Hover Linen Cloth again.
- **Expected:** step 4 shows Linen Cloth's real ForeverDB sources, or no Drops from section if ForeverDB has none. No "Riverpaw Scout" and no invented creature names.
- **Pass / Fail:** pass if no canned source appears after step 3. Today's build fails this, per the headless repro.
- Repeat with `/is perf start` / `/is perf stop` in place of disable and enable (the perf hold uses the same stand-down).

### S-2: C-2, degraded install

- **Setup:** rename `libs/LibKa0s` to `libs/LibKa0s.off` in the installed copy only (never in the repo). `/reload`.
- **Steps:** hover five items, `/is`, `/is show`, `/is diagnostics`.
- **Expected:** one "LibKa0s library is missing" line per stub, no Lua error and no tooltip block. `/is show` answers.
- **Pass / Fail:** zero Lua errors. Restore the folder afterwards.

### S-3: C-3, warm-hover cost (performance spot-check)

- **Setup:** ForeverDB loaded (wait 5 s after login, out of combat). Default profile.
- **Steps:** run the standard two-arm capture: `/is perf` for the workflow, clean arm first, then the suspend arm, no `/reload` between arms. During each arm, hold the pointer over the same bag item for 30 s, then over five different items for 5 s each.
- **Expected:** read the **`tooltipBlock` bucket figures**, not the frame-time delta, before and after C-3. Record each capture as a frozen `docs/perf-analysis/<YYYYMMDD-HHMMSS>/` bundle via `/dev-copilot:wow-perf-analysis`.
- **Also confirm the premise:** with `/is debug on`, a held hover should re-enter the post call several times a second (the header's "about five times"). If it does not, F-003 shrinks accordingly.
- **Pass / Fail:** the `tooltipBlock` count or ms per call is lower in the after capture than in the before capture, and the block still repaints on every client refresh (no blink, no missing block).

### S-4: U-1, cross-addon load (only after the LibKa0s re-number and re-vendor)

- **Setup:** Drop Watcher, Item Search and Loot History all enabled.
- **Steps:** `/dw diagnostics`, `/is diagnostics`, `/lh diagnostics`, then open each debug console's report.
- **Expected:** each identity header lists both `Verdict` and `Feed` among the running majors.
- **Also, the cross-addon slash smoke:** type `/is`, `/itemsearch`, `/dw` and `/lh`, and confirm each reaches its own addon. Open Settings → AddOns and confirm each Ka0s addon appears exactly once, and each multi-page addon's pages once each.
- **Pass / Fail:** all three headers list both majors; every root reaches its own addon.

### S-5: C-4 to C-8, regression only

There is nothing player-visible to test for these. Cover them with the regression suite below.

## Regression suite

1. `/reload` cleanly, with no errors. Login: the ForeverDB load happens about 5 s after `PLAYER_ENTERING_WORLD`, out of combat (`/is diagnostics` → `foreverDB: state=loaded`).
2. Hover items in bags, chat links and the loot window. The block, badge, separator line and key hint are drawn once and do not blink.
3. Ctrl-Alt-S over an item opens the window on it. With nothing hovered it toggles the window.
4. Enter combat with the window open and test mode on. Test mode ends, the window test mode opened closes, and there is no error. Leave combat.
5. Visit a vendor, close, and search an item it sells. The Sold by tab shows the recorded price.
6. `/is disable`: the window closes, no block on hover, the launcher's left-click opens the panel, and right-click shows *Enabled* live with the rest grayed. `/is enable` restores everything.
7. Switch profile (Profiles page), then switch back. The settings follow the profile and there is no error.
8. Open the settings panel and toggle every row on the General, Item Search and Comparison pages at least once. Reorder the tooltip sections by dragging. Try Defaults on each page.

## Taint-specific tests

None. No taint findings were raised. The tooltip post call writes only to tooltips that `Compat.TooltipWritable` admits.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-1 / S-1 | | | |
| C-2 / S-2 | | | |
| C-3 / S-3 | | | |
| U-1 / S-4 | | | |
| C-4..C-8 / regression | | | |
