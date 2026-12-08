# Settings rework 2026-12-09: plan

Phase 2b of `/dev-copilot:wow-settings-rework`, run on `feat/2026-12-09-addon-polish` (the run's own
branch; the command's `feat/<date>-settings-rework` branch is not created, per the run's fences).
Checked against standard v2.128.0 and LibKa0s v1.129.0. `01_INVENTORY.md`, `02_PROPOSAL.md` and
`APPROVAL.md` are frozen; only the ledger below moves.

## The approved layout

`02_PROPOSAL.md` §2, unchanged, plus the amendments in `APPROVAL.md`:

- Item Search page, tab *Sections* relabeled **Contents** (`L["Contents"]`).
- Item Search window tab, heading *Window* renamed **Opening and data**.
- Waypoints tab, heading *Waypoints* renamed **Map pins**, with `window.pins` now declared before
  `waypoints`; heading *Waypoint arrow* renamed **Arrow look** (the host's `subgroup` argument to
  `WP.SettingsRows`).
- Two dependent-row tails (options-ui-§21): *Waypoint pins* ends " Needs Enable the Item Search
  window (Item Search > Item Search window)." and *Waypoints* ends " Needs Waypoint pins.".
- No row changes page or tab, no schema path moves, no default changes, no migration.

## The owner's answers (through `APPROVAL.md`)

1. The tab is labeled **Contents**.
2. The window heading is **Opening and data**.
3. **Yes**, S-1's stale header comment (`modules/ItemSearchTipBadge.lua:10`) is fixed in the same
   change, comment only.
4. The new strip-order case also asserts options-ui-§7's stem clause, with a `-- red under:` comment.
5. S-2 goes upstream as a gap for P4; the Waypoints tab is not changed for it.
6. `L["Sections"]`, `L["Window"]` and `L["Waypoint arrow"]` are retired in the commit that adds the new
   keys; `L["Waypoints"]` stays.

## Claude's calls

- **Where the Waypoints tail sits.** The tooltip is a function that ends with "Now: <who>.". The tail
  is appended after it, as its own key `L["Needs Waypoint pins."]`, so the rendered tooltip ends with
  " Needs Waypoint pins." as the amendment words it.
- **The Waypoint pins tail** is folded into that row's tooltip key, so its old key is replaced in
  `locales/enUS.lua`, in key order.
- **The stem test.** A stem is each word of four letters or more in the tab's name, cut to its first
  five letters (`waypo`, `secti`, `windo`); the case fails if any subgroup on the tab contains one.
- **Smoke rows.** PANEL-1 is rewritten. IS-40's path moves to *Contents*. IS-27 names the renamed
  *Arrow look* block and the new Map pins order; IS-39 says the tooltip closes on the tail after
  "Now: ...". No `Result:` is filled, and none of these rows carried a sign-off.
- **A second case** pins both tails (options-ui-§21), so the badge moves by two cases, 535 to 537.

## Side findings left alone

- **S-2** is in the run's gap file (`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/
  gaps/ItemSearch.md`), already written for P4; no second row.
- **S-3**'s collection-wide kit helper is a LibKa0s question and is not filed from here; this page's
  case covers the addon.

## Ledger

| Step | What | Status | Commit |
|---|---|---|---|
| 1 | Plan (this file) | done | SR commit |
| 2 | Rows: tab label, three headings, pins before waypoints | done | SR commit |
| 3 | Hooks: none move (Section order's key and the arrow hooks keep their values) | done, no change | n/a |
| 4 | Duplicates: none | done, no change | n/a |
| 5 | Words: four new headings, two tails, three keys retired, header comments, S-1 comment | done | SR commit |
| 6 | Tests: ROWS, tab names, strip-order and stem case, tails case, Waypoints tooltip cases; inventory and badge regenerated (537) | done | SR commit |
| 7 | Docs: settings-panel, module-map, testing suite row, smoke rows PANEL-1, IS-27, IS-39, IS-40 | done | SR commit |
| 8 | Gate: luacheck 0/0, `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever` 537 passed, 0 failed, 1 skipped | done | SR commit |
| 9 | Finish: report | done | n/a |
