# Settings rework 2026-12-09: lead approval

**Decision: approve-amended.** The run lead's delegate made this call for the owner, under the owner ruling in
`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/00_PLAN.md`. Phase 2b may proceed with the proposal in
`02_PROPOSAL.md` plus the amendments below.

## Why

- **It fixes a real MUST, not a taste.** options-ui-§7 (`standards/standards/options-ui.md:172`) says a `subgroup`
  "MUST NOT restate its tab's name, stems included". The code confirms all four strays: *Sections shown* and
  *Section order* under *Sections* (`settings/ItemSearchRows.lua:267, 279`), *Window* under *Item Search window*
  (`:298`), *Waypoints* under *Waypoints* (`:335`) and *Waypoint arrow* under *Waypoints*
  (`settings/ItemSearchArrowRows.lua:112`). Leaving them is a finding at the next audit. That means
  "no change" is not an option.
- **It makes things easier to find.** *Contents* tells a player that the tab covers what Item Search shows, for the
  tooltip and the window alike. The old *Sections* label claimed the three filter rows for the tooltip alone (D-2).
  The two new dependent-row tails follow options-ui-§21, *Dependent rows* (`options-ui.md:559`), and say why
  *Waypoints* or *Waypoint pins* can seem to do nothing.
- **Every schema path stays.** No row changes page or tab and no default changes, so there is no migration. The
  only order change is `window.pins` before `waypoints`, both under the same heading. The arrow rows key their
  `shownWhen` to the `waypoints` value, not to where it sits, so they still follow the selector.
- **Muscle memory costs nothing.** The addon has not shipped (`## Version: 0.1.0`, no CurseForge release). The tab
  count, the page order, every page's Defaults set and every location string in `locales/` stay as they are.
- **It is not churn.** The proposal declines the larger moves: a one-row *Data* heading, splitting the filter rows
  out, renaming the library's words. What is left is the smallest set of changes that clears the MUST.

## Amendments

1. **Retire the orphaned locale keys.** After the rename, nothing reads `L["Sections"]` (`locales/enUS.lua:440`),
   `L["Window"]` (`:618`) or `L["Waypoint arrow"]` (`:599`). The grep finds no other caller. Remove them in the
   same commit that adds `L["Contents"]`, `L["Opening and data"]`, `L["Map pins"]` and `L["Arrow look"]`. Keep
   `L["Waypoints"]`: the tab and the selector row still use it.
2. **Use the exact parent label in the new tails.** *Waypoint pins* ends " Needs Enable the Item Search window
   (Item Search > Item Search window)." and *Waypoints* ends " Needs Waypoint pins.". Copy the strings as written
   in the proposal, with ASCII ` > ` and nothing else.
3. **Open decisions:**
   - (1) **Contents** for the tab label.
   - (2) **Opening and data** for the window heading.
   - (3) **Yes:** fix S-1's stale header comment (`modules/ItemSearchTipBadge.lua:10`) in the same change. The fix
     touches only the comment.
4. **The strip-order case asserts the §7 clause.** Phase 2b's new strip-order case for the Item Search page also
   checks that no row's `subgroup` contains its tab's name or a stem of it, with its `-- red under:` comment. S-3
   proposes this. It turns a rule that two passes missed into a guard.
5. **S-2 goes upstream as reported.** File the options-ui-§13 / §22 gap for P4. Do not change the Waypoints tab for
   it here.
