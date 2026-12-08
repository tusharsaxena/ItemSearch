# 03 — Smoke tests (in-client), 2026-12-08 review

Headless suites already ran in Step 0 (see `01_FINDINGS.md`). Re-run them once after the changes land, as a single pre-flight line: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `python3 -m pytest -q tools/seeds`.

## Pre-flight

- WoW Forever client (interface 16001), ForeverDB installed. ForeverDB_Full installed for C-02. Pawn and Auctionator for C-01. TomTom for C-05. Ka0s TradeCraft for C-02 and U-01.
- `/console scriptErrors 1`. Turn the debug console on with `/is debug on`.
- Start each test from a fresh `/reload`, out of combat.

## C-01: the badge judges the hovered link

- **Setup:** Pawn and Auctionator loaded, the badge on. Two variants of one item id in your bags (two random-suffix drops of the same base item), or a link to one in chat. If WoW Forever has no such items, record "not applicable on this client" and close F-001 as no-impact.
- **Steps:** 1. Hover variant A and note the badge word and score. 2. Hover variant B. 3. Shift-click each into chat and compare Pawn's own tooltip values.
- **Expected:** A and B can show different badge scores, each matching the item hovered. The Auction line follows the variant's price when Auctionator has scanned it.
- **Pass / Fail:** Pass if each badge follows its own variant. Fail if both show one identical score while Pawn scores them differently.

## C-02: ForeverDB_Full loaded by another addon

- **Setup:** Item Search with `/is set fullDB never`, and Ka0s TradeCraft enabled. Item Search's window not yet opened this session.
- **Steps:** 1. Hover an item whose drop source has a map spot only in Full, and note the Drops / Quests right-side zones. 2. Open TradeCraft's Recipe tree, which loads Full. 3. Hover the same item again (move off, then on).
- **Expected:** After step 2, the debug console shows `ForeverDB_Full already loaded by another addon`, and step 3's block shows Full's zones and rows. `/is diagnostics` shows `full=loaded`, and Item Search itself loaded nothing (no `ForeverDB_Full loaded: … MB` line of its own).
- **Pass / Fail:** Pass if step 3 differs from step 1 where Full adds data and the console line is present. Fail if step 3 matches step 1.

## C-03: isolated teardown

Not reproducible in client without a planted fault. The headless case covers it. In client, check only that `/is disable` then `/is enable` behaves as before: the window closes, then `/is show` opens it again.

## C-04: no client check (comment only).

## C-05: TomTom declines

- **Setup:** TomTom loaded, the waypoint method TomTom.
- **Steps:** Pin a spot in a map TomTom cannot place, if one exists. Otherwise pin a normal spot.
- **Expected:** A declined pin prints "No waypoint: this map takes none here." A normal pin still prints "Waypoint set: …".
- **Pass / Fail:** Pass if no "Waypoint set" line appears without a TomTom arrow.

## C-06: diagnostics counts

- **Steps:** `/is diagnostics`.
- **Expected:** The search section shows `prices: entries=<n> cap=5000` and `learned: recipes=<n>`.
- **Pass / Fail:** Pass if both lines appear with numbers.

## U-01: after the re-vendor (cross-addon)

- **Steps:** Load Item Search, TradeCraft and Loot History together. `/is diagnostics` and `/tc diagnostics` (or TradeCraft's own verb). Type each roster addon's root and confirm it reaches its own addon. Open Settings, then AddOns, and confirm each addon appears exactly once.
- **Expected:** Every addon reports the same LibKa0s running line (ForeverDB 5). No Lua errors.
- **Pass / Fail:** Pass if the minors agree and every root reaches its owner.

## Regression suite

- `/reload` cleanly. A fresh SavedVariables login populates defaults.
- `ADDON_LOADED` → `PLAYER_LOGIN` → `PLAYER_ENTERING_WORLD` with no errors.
- Hover 10 items in bags, with the block drawing from the second hover onwards (the first hover asks the load).
- `/is search linen`: the window lists matches, and Enter shows the first.
- Enter and leave combat with the window open, and with test mode on (combat ends it).
- `/is disable`: tooltips show no block and the window closes. `/is enable` brings it back.
- Profile switch in the Profiles page: the badge's look follows the new profile.

## Performance spot-check (U-02)

After the TooltipBlock re-vendor, take `/is perf` per the two-arm protocol: the clean arm first, suspend as the second, hovering items held over a bag for each window. Record it with `/dev-copilot:wow-perf-analysis` as `docs/perf-analysis/<YYYYMMDD-HHMMSS>/`. Read the `tooltipBlock` bucket, not the frame-time delta.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-01 | | | |
| C-02 | | | |
| C-03 | | | headless case only |
| C-04 | n/a | n/a | comment |
| C-05 | | | |
| C-06 | | | |
| C-07 | n/a | n/a | test split, headless |
| U-01 | | | |
| U-02 | | | |
