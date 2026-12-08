# Settings rework 2026-12-09: proposal

Phase 2a of `/dev-copilot:wow-settings-rework`. It was checked against standard v2.128.0 and LibKa0s v1.129.0. The
inventory and diagnosis are in `01_INVENTORY.md`. **Status: proposed and not yet approved.** Phase 2b waits for the
owner's approval.

The proposal is small on purpose. The 2026-11-29 reorg already put each decision on one page and each surface on
its own tab. What is left is a set of headings, one tab label and two tooltips.

## 1. What is confusing now

| # | Row(s) | Tab now | What they change | The problem |
|---|---|---|---|---|
| D-1a | the *Sections shown* and *Section order* headings | Sections | the tooltip block | Both headings restate the tab's stem (options-ui-§7 MUST) |
| D-1b | the *Window* heading over *Enable the Item Search window* and *Load ForeverDB (Full)* | Item Search window | the window, and its data source | The heading restates the tab's stem |
| D-1c | the *Waypoints* heading over *Waypoints* and *Waypoint pins*, and the *Waypoint arrow* heading | Waypoints | the drawer choice, the pins, the arrow's look | The first heading repeats the tab name word for word; the second restates its stem |
| D-2 | *Only professions you know*, *Hide the other faction's vendors*, *Record vendor prices* | Sections | the tooltip **and** the window (`ItemSearchWindow.lua:228, 235`; `ItemSearchPrices.lua:47`) | The tab label reads as the tooltip's, so a player asking about the window does not look here |
| D-3 | *Waypoints*, *Waypoint pins* | Waypoints | waypoints, which only the window's pins set (`ItemSearchWaypoint.lua:3`) | Neither tooltip names the row it needs. The pins switch is declared after the choice that depends on it |

## 2. The proposed layout

**These stay as they are:** the landing page; General (Master controls | Skin | Keybindings); Keep or Sell
(Prices | Scoring | Weights | Unwanted types); Profiles. The page order and every page title stay. Page keys
and schema paths are untouched.

### Item Search page (key `itemSearch`): Item tooltip | **Contents** | Badge | Item Search window | Waypoints

| Tab | Subsection | Rows, in strip order | Change |
|---|---|---|---|
| Item tooltip | none | Add Item Search to item tooltips | stays |
| | Display | Comparison tooltips too, Rows per section, Show the key hint, Only while holding Shift, Separator line, Show recipe skill levels | stays |
| | Text size | Item Search label, Section headings, Rows and reasons | stays |
| **Contents** (was *Sections*) | Sections shown | the seven section switches, Hide completed quests | tab relabeled (D-1a, D-2) |
| | Section order | `tooltip.order` (skipRender) plus the drag list (afterSubgroup hook, key unchanged) | stays |
| | Filters and data | Only professions you know, Hide the other faction's vendors, Record vendor prices | stays; the new tab label no longer claims them for the tooltip |
| Badge | In the tooltip | Show the badge, Explain the badge | stays |
| | Look | Font size, Font flags, Use the skin's colors, five color pairs | stays |
| Item Search window | **Opening and data** (was *Window*) | Enable the Item Search window (solo), Load ForeverDB (Full) | heading renamed (D-1b) |
| | Bars | Bar color, Use class color, Use the skin's color | stays |
| Waypoints | **Map pins** (was *Waypoints*) | **Waypoint pins**, then **Waypoints** | heading renamed; the two rows swap so the parent leads (D-1c, D-3) |
| | **Arrow look** (was *Waypoint arrow*) | the arrow's five look rows | heading renamed, through the host's `subgroup` argument to `WP.SettingsRows` (D-1c) |
| | Arrow text | the arrow's twelve text rows | stays |
| | Arrow position | X offset, Y offset, Lock the arrow, Reset position | stays |

**What moves.** No row moves to another tab or page. Six things change:
- One tab label: `L["Sections"]` becomes `L["Contents"]`.
- Three subgroup labels: *Window* becomes *Opening and data*, *Waypoints* becomes *Map pins* and *Waypoint arrow*
  becomes *Arrow look*.
- One declaration order: `window.pins` now comes before `waypoints`.
- Two tooltip tails:
  - *Waypoints* gains " Needs Waypoint pins." (same subsection, so no location).
  - *Waypoint pins* gains " Needs Enable the Item Search window (Item Search > Item Search window)."
    (options-ui-§21, *Dependent rows*).

**The rules each change fixes:**
- D-1 and D-2: options-ui-§7, *A `subgroup` MUST NOT restate its tab's name*.
- D-2: the guideline that a surface's tab holds only rows that change that surface.
- D-3: options-ui-§21, *Dependent rows*.

## 3. Why it stays inside the standard

| Check | Section | Result |
|---|---|---|
| Landing page | options-ui-§5 | Untouched |
| General page, Master controls first, canonical set | options-ui-§15, anti-pattern #68 | Untouched; composed by `H.MasterControls` |
| Keybindings tab: last on General, one intro line | options-ui-§20, anti-pattern #98 | Untouched |
| Profiles page | options-ui-§3 | Untouched |
| Tab strip | options-ui-§13, anti-pattern #69 | Five tabs on Item Search and four on Keep or Sell, both under eight. Every row keeps a `group`. Each tab holds at least two lines (Waypoints holds one while TomTom is chosen; see the trade-offs). Each page's Defaults stays page-wide, and no row changes page, so neither Defaults tooltip changes. The active tab stays session state |
| Subsection headings | options-ui-§7, anti-pattern #71 | This is the fix. No new heading restates a tab name or stem. The unheaded master switch on Item tooltip stays. No one-row subsection is created: *Opening and data* and *Map pins* hold two rows each |
| Load-on-demand threshold | options-ui-§4 | Four sub-pages counting Profiles (General, Item Search, Keep or Sell, Profiles), under five. No page is added |
| Labels | options-ui-§21 | Every new label is sentence case and joins two subjects with "and" (*Opening and data*). The one location string added uses ASCII ` > `. No location string names a renamed tab or heading: `grep ' > ' locales/` returns three hits, and none names *Sections*, *Window*, *Waypoints* as a heading, or *Waypoint arrow* |
| Hidden sections | options-ui-§22 | The arrow's `shownWhen` stays on every arrow row. *Map pins* is not a selector-picked group and is always shown |
| Class-color companion | options-ui-§17 | The Bars subsection is untouched |
| Reorder list | options-ui-§18, anti-pattern #75 | The Section order drag list is untouched. Its afterSubgroup key is `Settings.ITEM_SEARCH_SECTION_ORDER`, whose value does not change |
| Skin tab | skinning-§3 | Untouched |
| Test mode switch | preview-mode, options-ui-§15 | Untouched |
| Default keys | launcher-§6 | Untouched (register row R-1 stands) |
| Defaults | savedvariables-§2 | No path moves and no default changes; no migration |
| Case inventory and badge | testing-§5 | Phase 2b adds one strip-order case, which moves the count, so `docs/test-cases.md` and the README badge are regenerated |
| Doc homes | documentation-§3 | `docs/settings-panel.md` holds the layout. `docs/smoke-tests.md` PANEL-1 is rewritten |

No change needs a register row and nothing goes upstream.

## 4. The trade-offs

- **Relabel the tab, or rename two headings?** Keeping *Sections* would mean renaming *Sections shown* and
  *Section order* to bare headings such as *Shown* and *Order*. Those are terse, and they would leave D-2 in place.
  *Contents* answers the player's question, "what does Item Search show me?", for both surfaces at once.
  **Chosen:** relabel the tab. The cost is one tab name players have seen since 2026-11-29, but nothing has shipped
  yet (`## Version: 0.1.0`, no CurseForge release), so no player has learned it.
- **Unheaded window switch, or a renamed heading?** *Enable the Item Search window* could lead its tab unheaded, as
  the tooltip switch does. *Load ForeverDB (Full)* would then sit under a one-row *Data* heading, which breaks
  options-ui-§7's one-row-merge SHOULD (the 2026-11-29 reorg declined that shape for the same reason). **Chosen:**
  keep the two rows together under *Opening and data*.
- **Library drop-in words.** The arrow's subsection names are host arguments (`subgroup`, `textSubgroup`,
  `positionSubgroup`), so renaming *Waypoint arrow* to *Arrow look* is a host change and not an override. No
  library-owned label changes. **Cross-addon consistency:** Skill Master shows the same blocks. If it names its look
  block *Waypoint arrow*, the two addons will now differ there. That is allowed, and it is said here.
- **Waypoints with TomTom chosen.** The arrow's blocks hide (options-ui-§22), which leaves *Map pins* as one line.
  options-ui-§13's two-line floor is a SHOULD, and the standard does not say whether lines a selector hides count
  toward it. **Chosen:** leave the tab alone, because it is two lines in its default state (Automatic). The silence
  is filed as a standard gap for P4.
- **Defaults.** No row changes page, so each page's Defaults resets the same set as before. The badge's cheap
  cosmetic rows stay off Keep or Sell, whose Defaults wipes every spec's weights.
- **Test churn.** `tests/test_item_search_settings.lua`'s `ROWS` table pins tab and subsection per row (`:19-82`).
  Four labels and one row order change there. Phase 2b adds a strip-order case for the Item Search page, with a
  `-- red under:` comment. Any case that opens a tab by name (`openPage(NS, "Sections")`) moves to `"Contents"`.
- **Smoke records.** PANEL-1 (the layout row) is rewritten and owes a new sign-off. IS-40's step path
  (*Item Search → Sections → Section order*) becomes *Item Search → Contents → Section order*. IS-27 and IS-39 keep
  their *Waypoints* paths and their sign-offs. No Result: is filled.

## 5. Side findings

These are reported only. Nothing is changed without the owner's word.

- **S-1.** `modules/ItemSearchTipBadge.lua:10`'s header comment places the badge's look at "Item tooltip > Badge".
  Since 2026-11-29 it has been the Badge tab's *Look* subsection. This is a comment-only stale location. Phase 2b
  would correct it with the settings files' header comments if the owner agrees.
- **S-2.** Upstream, for the standard: options-ui-§13's two-line floor is silent on lines that options-ui-§22's
  `shownWhen` hides. This is filed as a gap row for P4, not worked around.
- **S-3.** A possible kit case, not needed here: the stem-restating clause of options-ui-§7 could be checked
  mechanically by comparing each row's `subgroup` with its `group`. The clause survived one reorg and one audit
  because nothing tests it. Phase 2b's strip-order case can assert it for this page. A collection-wide kit
  helper would be a LibKa0s question.

## 6. Open decisions

Each comes with a recommendation. Everything else above is Claude's call.

1. **The tab label for the old *Sections* tab.** Recommended: **Contents**. Alternatives: keep *Sections* and
   rename its headings *Shown* / *Order* (this leaves D-2); or *What it shows*.
2. **The heading over the window's switch and ForeverDB (Full).** Recommended: **Opening and data**.
   Alternative: the switch leads unheaded and *Load ForeverDB (Full)* sits under a one-row *Data* heading, a
   one-row-merge SHOULD miss.
3. **S-1:** fix the stale comment in the same commit? Recommended: **yes** (comment-only).
