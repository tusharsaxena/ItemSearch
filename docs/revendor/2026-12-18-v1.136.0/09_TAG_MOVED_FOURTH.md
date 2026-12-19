# Addendum: the v1.136.0 tag moved a fourth time (NS-FIX-14)

The files 01 to 08 in this bundle are frozen. This addendum records the fourth move of the local tag.

- **Why the tag moved.** Offline over one creature's 577 drops (7444), a cold `IS.BadgeFacts` took
  308 ms, and `ItemSources` was 303 ms of it: it built and sorted 365,655 drop rows only for the item's
  vendors (docs/performance.md, NS-FIX-9 and NS-FIX-10). LibKa0s NS-FIX-11 (b9ec5b07, release record
  92169fc9) adds `ItemVendors(itemID)`, an item's vendors alone (LibKa0s#151). The v1.136.0 tag was
  still local and had never been pushed, so it was moved from 3fe65d11 to 92169fc9. No new version was
  cut.
- **What arrived.** One payload file changed, `libs/LibKa0s/ForeverDB.lua`: the new member, which
  answers `{ vendors, vendorInfo, origin }` from the same reader as `ItemSources`' fields of those names,
  or nil when the item has no vendor or ForeverDB is unavailable. It reads `vend`, `vendx` and `vp`
  only. The LibStub minors did not change: ForeverDB stays at 7 (docs/api/ForeverDB/version-7.1-docs.md).
  `tests/_kit/` did not change (kit revision 77).
- **Pruning kept.** `media/sounds/callout` is still the only path in the tag's payload that Item Search
  does not carry. The CLAUDE.md provenance line still reads v1.136.0, and `LibKa0s icons: all` is
  unchanged.
- **Stand-in.** The library-absent ForeverDB stand-in in `core/ForeverDBSetup.lua` gains `ItemVendors`,
  which answers nil. `tests/test_surface_parity.lua` checks it. Test mode's canned reader
  (`modules/TestMode.lua`) answers it from its canned sources' vendors, nil for an item no canned vendor
  sells.
- **Adopted.** The badges' lighter facts (`IS.BadgeStatic`, `modules/ItemSearchModel.lua`) read an
  item's vendors from `ItemVendors` in place of `ItemSources` (NS-FIX-14's next commit). The full item
  view keeps `ItemSources`, which it reads for the drops too.
