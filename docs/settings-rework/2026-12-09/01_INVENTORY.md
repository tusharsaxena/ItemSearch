# Settings rework 2026-12-09: inventory and diagnosis

Phase 1 of `/dev-copilot:wow-settings-rework`, run read-only on `feat/2026-12-09-addon-polish`.

- **Standard:** v2.128.0 (2026-12-08), fetched from `tusharsaxena/WowAddonStandards` master: `STANDARDS.md`
  and its `options-ui`, `skinning`, `preview-mode`, `launcher`, `savedvariables`, `localization`, `testing`,
  `documentation` and `anti-patterns` sections.
- **Library:** LibKa0s v1.129.0, vendored (`CLAUDE.md` provenance line).
- **Earlier work this builds on:** the settings reorg of 2026-11-29
  (`docs/superpowers/plans/2026-11-29-settings-reorg.md`). It predates the `docs/settings-rework/` store, so this is
  the store's first bundle. That reorg made the current layout: Item Search page tabs Item tooltip | Sections |
  Badge | Item Search window | Waypoints, the Comparison page renamed Keep or Sell with a Prices tab, and the
  duplicate Keybindings tab dropped. This bundle does not redo those calls. It re-checks the result against
  v2.128.0 and the vendored renderer.
- **Register:** `docs/ARCHITECTURE.md` -> `## Documented deviations` holds R-1 (`launcher-§6`, the run-time
  Ctrl-Alt-S default). No row touches the panel layout.
- **Fresh audit:** `docs/audits/2026-12-08/02_DEVIATIONS.md` has no options-ui layout finding. IS-32 (register
  rows R-2/R-3 retired by v2.124.0) and IS-36 (a playbook wording gap about `classColorSource`) touch settings
  rows. Neither is about where a row sits.

## 1.1 The row inventory

The row declarations are in `settings/General.lua`, `settings/ItemSearchRows.lua`, `settings/ItemSearchArrowRows.lua` and
`settings/Pages.lua`, with defaults from `defaults/Profile.lua`. The order below is declaration order, which is
strip order (section 1.2).

### Page `general` (title General), `settings/General.lua`

| Path | Tab (`group`) | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|
| `enabled` | Master controls | none | bool | composed | `NS.SyncEnabledHold` (core) | the whole addon |
| `scale` | Master controls | none | number | composed | `NS.Window.ApplySettings` | the Item Search window |
| `alpha` | Master controls | none | number | composed | `NS.Window.ApplySettings` | the Item Search window |
| `locked` | Master controls | none | bool | composed | `NS.Window.ApplySettings` | the Item Search window |
| `state.debugConsole` | Master controls | none | bool | session, composed | `NS.DebugLog:ConsoleCheckbox()` | the debug console |
| `global.minimap.shown` | Master controls | none | bool | composed, inverted onto `minimap.hide` | `NS.Launcher:SetShown` | the minimap button |
| `state.testMode` | Master controls | none | bool | session, composed | `NS.IsTestMode` / `NS.ToggleTestMode` (`modules/TestMode.lua`) | the window and the tooltip (placeholder data) |
| (button) Reset position, Reset all settings | Master controls | none | hook | composer's `masterTail` afterGroup | `NS.Window.ResetPosition`, `ITEMSEARCH_RESET_ALL` | the window position, the profile |
| `skin.source`, `skin.skin`, `skin.ignorePanel`, `skin.ignoreFonts`, `skin.font`, `skin.texture`, `skin.outline`, `skin.pickerSeen` | Appearance (host tab labeled Skin) | none | mixed | skipRender | `NS.ApplySkin*` (`core/SkinSetup.lua`) | every skinned surface |

- **Host tabs:** `H.AppearanceTab` (key `Appearance`, label *Skin*, `before = "Keybindings"`), then
  `H.KeybindingsTab` over `NS.BINDINGS` (two bindings), last, with one `intro` line (owner ruling R11).
- **Defaults:** `confirmResetAll` with `H.ResetAllTooltip(H.KEYBINDS_UNCHANGED)`.
- **No sim mode row:** Item Search ships no simulator. **No General visibility row:** the window opens only on request.

### Page `itemSearch` (title Item Search), `settings/ItemSearchRows.lua` + `settings/ItemSearchArrowRows.lua`

64 schema rows (`tests/test_item_search_settings.lua:19-82` pins them in this order).

| Path | Tab | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|
| `tooltip.enabled` | Item tooltip | none (master switch) | bool | solo | `modules/ItemSearchTip.lua`, `modules/ItemSearch.lua` (`IS.Refresh`) | the tooltip block, and whether ForeverDB loads |
| `tooltip.comparison`, `tooltip.rows`, `tooltip.hint`, `tooltip.shiftOnly`, `tooltip.header`, `tooltip.craftSkill` | Item tooltip | Display | bool, number | `disabledIf` block off | `modules/ItemSearchTip.lua:903-904`, `ItemSearchTipCache.lua` | the tooltip block |
| `tooltip.labelSize`, `tooltip.headingSize`, `tooltip.bodySize` | Item tooltip | Text size | number | `disabledIf` block off | `modules/ItemSearchTipFonts.lua` | the tooltip block |
| `tooltip.sections.drops` … `.also` (7) | Sections | Sections shown | bool | `disabledIf` block off; tail names `Item Search > Item tooltip` | `modules/ItemSearchTip.lua` | the tooltip block |
| `tooltip.hideCompleted` | Sections | Sections shown | bool | `disabledIf` block off or Quests off | `modules/ItemSearchTip.lua` | the tooltip block |
| `tooltip.order` | Sections | Section order | map | skipRender, drawn by the afterSubgroup hook (ReorderList) | `modules/ItemSearchTip.lua` | the tooltip block |
| `myProfessionsOnly` | Sections | Filters and data | bool | none | `modules/ItemSearch.lua:391`, `ItemSearchTip.lua:905`, `ItemSearchWindow.lua:228` | **the tooltip and the window** (a filter) |
| `hideOtherFaction` | Sections | Filters and data | bool | none | `modules/ItemSearch.lua:398`, `ItemSearchTip.lua:618`, `ItemSearchWindow.lua:235` | **the tooltip and the window** (a filter) |
| `recordPrices` | Sections | Filters and data | bool | none | `modules/ItemSearchPrices.lua:47` | **a data source** (the window's Sold by and the tooltip) |
| `tooltip.badge`, `tooltip.reasons` | Badge | In the tooltip | bool | `disabledIf` block off (badge: tail names the location) | `modules/ItemSearchTip.lua:791-796, 903-904` | the tooltip block |
| `tooltip.badgeSize`, `tooltip.badgeFlags`, `tooltip.badgeColorsFromSkin`, `tooltip.badgeColors.<look>.text/.background` (10) | Badge | Look | number, string, bool, color | swatches `disabledIf` skin colors on | `modules/ItemSearchTipBadge.lua` | **the tooltip's pill and the window's verdict panel** (tooltips say both) |
| `window.enabled` | Item Search window | Window | bool | solo | `modules/ItemSearchWindow.lua` (`W.Available`) | the window |
| `fullDB` | Item Search window | Window | string | `disabledIf` window off or Full missing | `modules/ItemSearch.lua` (`IS.TryFull`) | a data source (the window's zones and pins) |
| `window.barColor`, `window.barClassColor`, `window.barFromSkin` | Item Search window | Bars | color, bool | `classColorSource = "player"` on the swatch | `modules/ItemSearchWindow.lua` | the window |
| `waypoints` | Waypoints | Waypoints | string | selector for the arrow rows' `shownWhen`; function tooltip | `modules/ItemSearchWaypoint.lua` (`WP.Method`) | the waypoint drawer |
| `window.pins` | Waypoints | Waypoints | bool | none | `modules/ItemSearchWindow.lua:103, 817` | the window's map pins, and through them every waypoint |
| `arrow.style`, `arrow.useSkinColors`, `arrow.farColor`, `arrow.nearColor`, `arrow.scale` | Waypoints | Waypoint arrow | mixed | library rows; `shownWhen` auto/arrow; dimmed while TomTom draws | `modules/ItemSearchWaypoint.lua` (the library's arrow) | Item Search's arrow |
| `arrow.font` … `arrow.distanceUnits` (12) | Waypoints | Arrow text | mixed | as above | as above | Item Search's arrow |
| `arrow.x`, `arrow.y`, `arrow.lock`, (button) Reset position | Waypoints | Arrow position | mixed | as above; Reset position is the library's afterSubgroup hook | as above | Item Search's arrow |

- **Host hooks:** `afterSubgroup` = `{ ["Section order"] = ISP.SectionOrder }` merged with
  `NS.Settings.ITEM_SEARCH_ARROW_HOOKS` (`settings/Pages.lua:32-37`). `beforeClear = ISP.Park`, and the same
  render with its park on a tab click (`opts.rerender`). No host tabs.
- **Defaults tooltip** (`settings/Pages.lua:28`): "the item tooltip's block, its sections, filters and their
  order, the badge, the Item Search window, the waypoints and Item Search's arrow". It matches the page's rows.
- **Library drop-ins:** the arrow's three blocks come from `WP.SettingsRows` (LibKa0s-WaypointArrow-1.0's
  WaypointArrowSettings). The host supplies its `page`, `group`, `subgroup`, `textSubgroup`, `positionSubgroup`
  and its words (`WORDS`, `settings/ItemSearchArrowRows.lua:42-81`), so all three subsection names belong to the host.

### Page `comparison` (title Keep or Sell), `settings/ItemSearchRows.lua` + `settings/Pages.lua`

| Path | Tab | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|
| `auction.enabled`, `auction.duration`, `auction.cut`, `auction.margin` | Prices | none (one subject) | bool, number | `disabledIf` Auctionator missing (and comparison off) | `modules/ItemSearchAuction.lua` | a decision (Auction or Vendor) |
| `comparison.scorer`, `comparison.sidegradeBand`, `comparison.compareOwned`, `comparison.heirloomProtect` | Scoring | none | mixed | library rows (`VerdictSettings.lua:187-195`) | `core/VerdictSetup.lua`, the Verdict major | a decision (the verdict) |
| `comparison.weights` | Weights | none | map | skipRender, the library's editor host tab | the Verdict major | a decision (costly user data) |
| `comparison.undesired` | Unwanted types | none | map | skipRender, the library's editor host tab | the Verdict major | a decision |

- **Host tabs:** `VS.Tabs(H, NS.COMPARISON_SPEC)`, keyed by the map rows' groups, so each takes its group's
  place. The page registers without the Verdict major too, and then draws Prices alone (`settings/Pages.lua:68-70`).
- **Defaults tooltip:** names auction prices, scoring, every spec's weights and unwanted types.

### Page Profiles, `settings/Profiles.lua`

AceDBOptions through AceConfigDialog (options-ui-§3), with no flow-engine rows.

### Duplicates and location strings

- **Duplicates:** none. The second Keybindings tab went in the 2026-11-29 reorg; `git log -S` on the helper was
  read then (`2d18b9a`, a port carry-over and not a ruling).
- **Location strings** (`grep ' > ' locales/`):
  - `locales/enUS.lua:92` *Keep or Sell > Prices changes these.* (the window's verdict tips).
  - `:311` *Needs Add Item Search to item tooltips (Item Search > Item tooltip).* (the dependent-row tail).
  - `:360` *Open Item Search > Waypoints, where the arrow's look, text and position are set.* (the arrow's menu).

  All three resolve against the current layout.

## 1.2 The renderer's rules, read from LibKa0s v1.129.0

- **Tab order:** `partition` in `libs/LibKa0s/OptionsTabbed.lua:45-56` collects groups in declaration order across
  every row of the page. TOC order therefore decides: `settings/ItemSearchRows.lua` loads before
  `settings/Pages.lua` (`ItemSearch.toc:182,190`), so Prices leads Keep or Sell. The order of the
  `M.Collect` calls (`settings/ItemSearchRows.lua:358-365`) decides the Item Search strip.
- **Host tabs:** `collectTabs` (`:93-113`). A host tab keyed by a group takes that group's place. Any other host
  tab goes before the tab its `before` names, or last.
- **Subsection headings:** `startSubgroup` (`libs/LibKa0s/OptionsFlow.lua:107-112`) draws a heading whenever
  `row.subgroup` differs from the previous row's. A subgroup that comes back after another draws twice. It runs
  before the `skipRender` check, so a skipRender row such as `tooltip.order` still opens its heading.
- **Rows with no `subgroup`:** these draw no heading (`startSubgroup` returns early). `startGroup` resets the tracker
  at each group boundary (`:80-92`), so a row with no subgroup that leads a tab draws there unheaded. That is how the
  `tooltip.enabled` master switch works.
- **Hooks:** `endSubgroup` (`:181-192`) fires once per group and name after the block's last row, a skipRender
  row included, and before `endGroup`. Rows dropped by `shownWhen` are removed before the loop (`:350`), so a
  hidden block's hook does not fire. That is why choosing TomTom hides the arrow's Reset position.

## 1.3 Diagnosis

The 2026-11-29 reorg fixed the large problems: the verdict inputs are on one page, there is one Keybindings tab,
and the page no longer collides with *Comparison tooltips too*. Three problems remain. One is new in what it
asks of the layout (D-1), and two are minor.

- **D-1. Four subsection headings restate their tab's name, stems included (options-ui-§7, MUST).** The rule
  says "A `subgroup` **MUST NOT** restate its tab's name, stems included". The 2026-11-29 layout predates the
  close reading of that clause, and the 2026-12-08 audit's label greps did not test it (`03_EVIDENCE.md:364`).
  - *Sections* tab > **Sections shown** and **Section order** (`settings/ItemSearchRows.lua:267, 262`).
  - *Item Search window* tab > **Window** (`:298`).
  - *Waypoints* tab > **Waypoints** (`:335`) and **Waypoint arrow** (`settings/ItemSearchArrowRows.lua:112`).

  A player reads *Waypoints* twice in a row and *Window* under *Item Search window*, and learns nothing from the
  second heading.
- **D-2. A tab named for a surface holds rows that reach two surfaces.** The *Sections* tab is otherwise the
  tooltip block's (every *Sections shown* row dims with the block off and names its location). Its *Filters and
  data* subsection (`myProfessionsOnly`, `hideOtherFaction`, `recordPrices`) shapes the tooltip **and** the
  Item Search window, and the rows stay live with the block off. The subsection name and the tooltips already
  say which surfaces they reach, which is the guideline's shared-subsection shape. The trouble is the tab
  label: *Sections* reads as "the tooltip's sections", so a player looking for "why does the window hide
  Horde vendors?" does not look there.
- **D-3. Two dependent rows do not say what they need.**
  - *Waypoints* (`waypoints`) does nothing while *Waypoint pins* is off, because the window's pins are the
    waypoint module's one caller (`modules/ItemSearchWaypoint.lua:3`, `ItemSearchWindow.lua:817`).
  - *Waypoint pins* (`window.pins`) does nothing while *Enable the Item Search window* is off. That parent is on
    another tab.

  Neither tooltip says so (options-ui-§21, *Dependent rows*, SHOULD). The pins switch is also declared
  after the drawer choice that depends on it.

**Checked and fine:**
- **Decision inputs:** every input to the badge's word is on Keep or Sell. `recordPrices` feeds the window's
  Sold by prices (`modules/ItemSearch.lua:350`), not the verdict.
- **Collisions:** no remaining name collisions (the page is *Keep or Sell*; *Comparison tooltips too* stands alone).
- **Tab sizes:** no overloaded tab. Item Search has five tabs, Keep or Sell four and General three, against
  options-ui-§13's ceiling of eight.
- **Page names:** no page is named for a code module.
- **Badge's look:** it stays on Item Search, away from Keep or Sell's weight-wiping Defaults. That was the
  2026-11-29 call, and it still holds (section 1.1, the Defaults tooltips).
