# Tooltip polish (2026-11-28)

**Owner request (2026-11-28, with a screenshot of the tooltip):**

1. Use the bullet under the Item Search section (the `·` reason bullet) for every section's rows.
2. Reduce the main text font by 1px (not the header text). Make this and all tooltip font sizes configurable.
3. Split the Vendor ... auction row into separate lines (line 1: vendor price x, line 2: auction price y) and remove the commentary (including the auction cut). Do this for all verdict text, in the tooltip and in the Item Search window.
4. Give the badge font an outline. Make the badge text configurable: font color, font flags, background colors per verdict type, etc.

**Branch:** `feat/2026-11-28-tooltip-polish` (Item Search only). Push when done; no merge without the owner's go-ahead.

## Decisions (Claude's calls)

- **Font sizes** are absolute point sizes on the Tooltip settings page:
  - "Item Search" label: 14, the current 12 + 2.
  - Section headings (Drops from, Crafting, ...): 12.
  - Body text: 11, which is 1 less than the client's 12.
  - The face and flags stay the tooltip's own.
  - Each enlarged or shrunk font string is put back on tooltip clear and hide, like the label. Client tooltip lines are reused, so nothing may leak into another addon's or the client's lines.
- **Verdict price lines:** `Vendor: <money>` and `Auction: ~<money>`, each on its own line. When there is no vendor price, the Vendor line is left out. No mention of cut, deposit or "no vendor buys it". The same strings appear in the window's verdict panel. Other reason lines lose their trailing commentary only where they explain the auction math.
- **Badge** (Tooltip settings, a Badge group):
  - Font size: default 10, the current BADGE.FONT.
  - Font flags: None / Outline / Thick outline, default Outline.
  - For each verdict (Keep, Hold, Auction, Vendor, Toss), a text color and a background color. The defaults are today's colors.
  - The window's verdict panel badge uses the same settings.

## Ledger

| Task | What | Status | Commit |
|---|---|---|---|
| T1 | Bullets on every section's rows; label / heading / body font size settings, restored on clear | done | c3386c2 |
| T2 | Verdict price lines split and stripped of commentary, tooltip and window | done | a0e09e0 |
| T3 | Badge outline + per-verdict text/background colors, font size/flags settings, tooltip and window | done | a64eac1 |
| T4 | Docs, smoke rows, test-cases/badge, gate, push | done (push left to the owner: this run does not push) | this commit (T4 close-out) |
