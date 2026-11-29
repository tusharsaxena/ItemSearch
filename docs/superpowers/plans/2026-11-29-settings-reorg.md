# Settings reorganisation (2026-11-29)

**Owner request (2026-11-29):** reorganise the settings pages and tabs so they are easier to understand, without breaking the standard. The owner approved the proposal as written.

**Branch:** `feat/2026-11-29-settings-reorg`.
- Gate on the commit: tests, luacheck and seed tests, as CLAUDE.md lists them.
- No merge without the owner's go-ahead.

## Layout

**Unchanged:**
- **Landing:** options-ui-§5.
- **General:** Master controls | Skin | Keybindings (§15, §20).
- **Profiles:** last.

**Item Search page** (key `itemSearch`), tabs: Item tooltip | Sections | Badge | Item Search window | Waypoints

| Tab | Rows |
|---|---|
| Item tooltip | *Add Item Search to item tooltips* leads unheaded (§7 master switch). *Display*: Comparison tooltips too, Rows per section, Show the key hint, Only while holding Shift, Separator line, Show recipe skill levels. *Text size*: the three sliders. |
| Sections | *Sections shown*: the seven switches and Hide completed quests, then the Section order drag list. *Filters and data*: Only professions you know, Hide the other faction's vendors, Record vendor prices. |
| Badge | *In the tooltip*: Show the badge, Explain the badge. *Look*: Font size, Font flags, Use the skin's colors, the five color pairs. |
| Item Search window | *Window*: Enable the Item Search window, Load ForeverDB (Full). *Bars*: unchanged. |
| Waypoints | unchanged. |

The page's second Keybindings tab is dropped. General > Keybindings already holds the key, and no ruling put the duplicate there (it came over from Drop Watcher's port, `2d18b9a`).

**Keep or Sell page** (renamed from Comparison; the key stays `comparison`), tabs: Prices | Scoring | Weights | Unwanted types
- **Prices:** the four auction rows, moved from Item tooltip > Auction prices.
- The page is registered even without the Verdict library, so the Prices tab survives on its own.

## Claude's calls

- **Schema paths are unchanged.** Only `page`, `group` and `subgroup` move, so no SavedVariables migration is needed.
- **Window tab:** Load ForeverDB (Full) stays in the *Window* subsection beside the switch. A one-row *Data* subsection would break §7's one-row-merge SHOULD.
- **Dependent rows now on another tab** carry `(Item Search > Item tooltip)` after their *Needs ...* sentence (§21).
- **Location string:** `Item Search > Item tooltip > Auction prices` becomes `Keep or Sell > Prices`.
- **Not in this change:** the Waypoints tab's arrow rows dim while waypoints resolve to TomTom, instead of hiding (§22). That is the design spec's §9 choice, because `shownWhen` cannot read the runtime resolution, but it has no register row. It is flagged for the owner.

## Ledger

| Task | What | Status | Commit |
|---|---|---|---|
| R1 | Rows, pages, locale, tests, docs, smoke row; gate; commit | done | (this commit) |
| R2 | Push; await owner go-ahead to merge; delete branch after merge | pending | |
