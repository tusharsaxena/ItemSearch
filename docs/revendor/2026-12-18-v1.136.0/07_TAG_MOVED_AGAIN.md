# Addendum: the v1.136.0 tag moved again (NS-FIX-6)

The files 01 to 06 in this bundle are frozen. This addendum records the second move of the local tag.

- **Why the tag moved.** The owner's in-game smoke of 2026-12-18 (Forever) hovered Linken's Training
  Sword (item 11133, a class 12 quest item) with "It's a Secret to Everybody" (quest 3908) in the quest
  log. Item Search read "Quest item (quest unknown)" and the verdict was Hold, the quest floor. ForeverDB
  does tie the two, but in position 18 of the quest's `qx` row, the quest's source item (the item the
  quest hands over at accept and wants back at the turn-in). The library's `QuestsForItem` reads only
  position 10, the item objectives. The library added `QuestsSourcingItem(itemID)` in NS-FIX-5 (LibKa0s
  0c238291, release record aa428560). The v1.136.0 tag was still local and had never been pushed, so it
  was moved from 7f940a2a to aa428560. No new version was cut.
- **What arrived.** One payload file changed, `libs/LibKa0s/ForeverDB.lua`: the new member, the
  `bySource` index built in the same pass as the item -> quests index, and a prequest reader fix (a `qx`
  row with position 4 but no position 3 now answers its prequest). `tests/_kit/` did not change (kit
  revision 77). The LibStub minors did not change: ForeverDB stays at 7, the creature file at 1.
- **Pruning kept.** `media/sounds/callout` is still the only path in the tag's payload that Item Search
  does not carry. The CLAUDE.md provenance line still reads v1.136.0.
- **Stand-in.** The library-absent ForeverDB stand-in in `core/ForeverDBSetup.lua` gains
  `QuestsSourcingItem`, which answers `{}`. `tests/test_surface_parity.lua` checks it. Test mode's canned
  reader (`modules/TestMode.lua`) answers it too, with no canned rows.
- **Adopted.** Item Search reads the new member beside `QuestsForItem` in the same item (NS-FIX-6, in
  `modules/ItemSearchModel.lua`), so a source item names its quest and the verdict scores it.
