# Test and sim mode re-look 2026-12-09: plan

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`. Files 01 to 03 are frozen from the approval below; only the
ledger at the end of this file moves.

## Approval

**Decision: approve.** The owner ruled that this run executes the audit's fix list, and the run lead approved it on
the owner's behalf, under the owner ruling in `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/00_PLAN.md`.
The lead's brief: drop a row only if it is wrong or not worth its cost, and say why here.

The owner's answers to `03_FIX_LIST.md`'s open decisions, as the lead gave them:

1. **TS-2:** the full canned verdict inputs, one item per word. TS-2b is not taken, so IS-24 keeps its sign-off.
2. **TS-8:** deferred, as recommended.
3. **TS-13:** taken. It is one suite case, and it pins a state nothing pins today.
4. **TS-1 to TS-7, TS-9 to TS-12:** all taken.

Claude's own calls in `03_FIX_LIST.md` stand: no state words for `/is test`, the overflow tuned to the default
window size, every new creature and vendor named `Sample …` (ItemSearch#2), every new item a real Forever id with
invented sources.

## Claude's calls made while executing

- **The Vendor and Hold words move to items no recipe uses.** `03_FIX_LIST.md` put Vendor on Mild Spices and
  Hold on Peacebloom. The recipe table the canned set reads (LibKa0s-Recipes-1.0, Forever) uses Mild Spices in 27
  Cooking recipes and Peacebloom in 13 Alchemy and Herbalism ones. The verdict's crafting part adds up to 50 for
  known recipes and 10 for each one you could learn, so a cook's Mild Spices reads Hold and an alchemist's
  Peacebloom reads Keep. That breaks TS-2's own test ("the five words must not move"). The five words go to items
  the table never names as a reagent:
  - **Keep:** Light Leather (2318). A quest in your log needs it (+60). Recipes only add, so it stays Keep.
  - **Hold:** Tough Jerky (117). A quest you could pick up needs it (+35), and no vendor sells it.
  - **Auction:** Greater Shadow Protection Potion (13459). No vendor buys it, and it has a canned auction price.
    It is the long-named item TS-7 asks for.
  - **Vendor:** Ruined Pelt (4865). It is poor quality, so the cap holds it at 15, and a vendor buys it.
  - **Toss:** Broken Fang (7073). It is poor quality, no vendor buys it, it has no auction price, and the
    confidence is High.
  Mild Spices keeps TS-5's three vendors, and Peacebloom keeps its quest. Their words are the character's, as
  before.
- **Light Leather carries every Quests role.** It has one quest that needs it in your log, one at minimum level 60
  (*too high*), one that rewards it and one it starts. TS-3 and TS-4 then share one item, and the Keep word is
  unchanged by the start quest's +50.
- **The quest state is canned for canned quests only.** Test mode answers every canned quest's state: `log` for
  the Keep quest and `todo` for the rest. The live quest log never holds an invented id. A real quest id still
  reads the live log.
- **TS-9 and TS-13 pass before any code change.** Both are suite-only cases that pin what the code already
  does, so neither is additive. Their `-- red under:` comments name the change that would turn them red.
- **TS-13 found that the picker's close hands back the earlier state.** *Reset all settings* re-arms the
  first-run picker, and the picker's preview turns test mode on. Closing the picker leaves test mode off if it
  was off before the reset, and on if it was on.
- **The quality spread comes from two more items.** These are Tigerseye (818, green) and Small Glimmering Shard
  (10978, blue). They hold TS-6's new kinds: the rare and rare-elite drops and the Mithril Deposit vein for
  Tigerseye, and the container, the crate and the fishing node for the shard. The two gray items are Ruined Pelt
  and Broken Fang. That makes eleven items, against the list's five rows.
- **The container is a real item, Ornate Bronze Lockbox (4632).** The canned reader names it so the row is not
  *Item 4632*. It is not a match: `SearchItems` lists only the eleven.
- **Item currency on Forever.** The shipped Forever recipe table names Light Leather, Tigerseye and Small
  Glimmering Shard as reagents, and Greater Shadow Protection Potion as a recipe's product. Tough Jerky (117),
  Ruined Pelt (4865), Broken Fang (7073) and Ornate Bronze Lockbox (4632) are not in it, and cannot be checked
  offline. WINDOW-7 and WINDOW-8 read every new item's icon and name in game. A blank icon there is a P1
  currency fix.
- **The held count covers every canned item.** With it, the verdict panel shows for whichever match is clicked.
- **TS-13 pins today's behavior.** *Reset all settings* re-arms the first-run picker, whose preview is test mode.
  The case asserts what the code does now, with no behavior change.

## Rows left for later

- **TS-8 (the gear and collectible parts):** deferred. A test-mode stand-in for the verdict engine's judge would
  shadow a library answer. `K` and `M:IS-13` cover both with live items.
- **TS-2b:** not needed, because TS-2 is taken.

## Ledger

| Row | Status | Commit |
|---|---|---|
| TS-1 | done | aba7762 |
| TS-2 | done | b782165 |
| TS-3 | done | b782165 |
| TS-4 | done | b782165 |
| TS-5 | done | b782165 |
| TS-6 | done | b782165 |
| TS-7 | done | b782165 |
| TS-8 | deferred | |
| TS-9 | done | b782165 |
| TS-10 | done | this commit |
| TS-11 | done | this commit |
| TS-12 | done | this commit |
| TS-13 | done | b782165 |
