# Addendum: the v1.136.0 tag moved a third time (NS-FIX-8)

The files 01 to 07 in this bundle are frozen. This addendum records the third move of the local tag.

- **Why the tag moved.** The owner's `[TIMING]` log of 2026-12-19 (Forever) showed a batch of
  "score retry: gave up on [...] after 5 tries" lines after every Item Search window show, with long
  frames of 130 to 200 ms once a second before them. A gear link whose tooltip shows no stat (a
  random-suffix item's base link, a trinket or ring with only a use or equip effect) gets nil from Pawn
  for ever, and the library read that nil as "pending": the retry judged every pending link in one frame
  each second. LibKa0s NS-FIX-7 (b496e2ac, release record 3fe65d11) answers no score at once for such a
  link and bounds the retry per tick. The v1.136.0 tag was still local and had never been pushed, so it
  was moved from aa428560 to 3fe65d11. No new version was cut.
- **What arrived.** Two payload files changed: `libs/LibKa0s/VerdictScore.lua` (minor 1 -> 2) and
  `libs/LibKa0s/VerdictGear.lua` (minor 2 -> 3; `Gear.SCORE_PER_TICK` 4 links and `Gear.SCORE_BUDGET_MS`
  4 ms per tick, a link given up on is not queued again until the gear snapshot moves). The Verdict
  major's version key moved to 4.1.1.1.1.1.1.1.2.3.3; its member list did not change. `tests/_kit/` did
  not change (kit revision 77).
- **Pruning kept.** `media/sounds/callout` is still the only path in the tag's payload that Item Search
  does not carry. The CLAUDE.md provenance line still reads v1.136.0.
- **Stand-in.** No member moved, so the library-absent Verdict stand-in (`core/VerdictSetup.lua`) and
  test mode's canned facts are unchanged; `tests/test_surface_parity.lua` still passes as it was.
- **Adopted.** Nothing to adopt: the fix is inside `Judge`. Item Search's own half of the owner's freeze
  (a badge for every drop in the window's frame) is NS-FIX-8's next commit.
