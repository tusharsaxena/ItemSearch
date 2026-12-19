# Addendum: the v1.136.0 tag moved (NS-FIX-3)

The files 01 to 05 in this bundle record the re-vendor of v1.136.0 as it stood at NS-IS-00 (13cfcc8).
They are frozen. This addendum records what happened afterwards.

- **Why the tag moved.** The owner's in-game smoke of 2026-12-18 reported a freeze of 5 to 7 seconds
  when the Item Search key (Ctrl-Alt-S) was pressed over a creature, plus a stutter of about a second
  on the first tooltip after a `/reload`. Measured offline over the real ForeverDB data, the largest
  avoidable part was the creature reverse indexes being rebuilt over ForeverDB_Full in one frame
  (about 926 ms and 115 MB). The `drops` index alone held 1.67 million pairs as small tables. The
  library fixed this in NS-FIX-2 (LibKa0s f3b977a6, e8655982 and 7f940a2a): it added
  `PrepareIndexesStep(budgetMs)` and packed each `drops` and `skins` pair into one number. The
  v1.136.0 tag was still local and had never been pushed, so it was moved from 0f8475b6 to 7f940a2a.
  No new version was cut.
- **What arrived.** Two files changed in the payload: `libs/LibKa0s/ForeverDB.lua` (the shell's
  private kit gained `availableNow`, and the item -> quests index can build as a step) and
  `libs/LibKa0s/ForeverDBCreatures.lua` (the stepped build, the opt-in rule, the packed entries and
  `IndexStatus()`'s new fields plus its second value). `tests/_kit/` did not change. The LibStub minors did not
  change either: ForeverDB stays at 7, and the creature file stays at 1.
- **Pruning kept.** As before, `media/sounds/callout` is the only path in the tag's payload that Item
  Search does not carry. The CLAUDE.md provenance line still reads v1.136.0.
- **Stand-in.** The library-absent ForeverDB stand-in in `core/ForeverDBSetup.lua` gains
  `PrepareIndexesStep`, which answers `false, "missing"`. `IndexStatus` answers its second value
  there too. `tests/test_surface_parity.lua` checks both.
- **Adopted.** Item Search now steps the builds once a frame, in the same item (NS-FIX-3, in
  `modules/NPCSearch.lua`). No production path builds the indexes in one go any more.
