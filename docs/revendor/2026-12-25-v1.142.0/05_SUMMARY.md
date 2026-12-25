# Summary: LibKa0s v1.141.0 -> v1.142.0

- **Base:** v1.141.0 from the provenance line (agrees with `2bf64d4`, IS-TOY-1). Tag v1.142.0 pushed
  (`5c3c73b7`). No span bundle, no base correction.
- **Minors:** Callout 8->9, CalloutSettings 7->8, Toast 5->6, Feed 5->6, FeedModel 9->10,
  FeedInput 3->4, WaypointArrow 5->6, WaypointArrowSettings 3->4. Kit 81 unchanged. No file added or removed.
- **For free (class A):** nothing visible. The arrow stays at full opacity because no `alpha` path is set.
- **Blocker:** none in code. One test, the arrow-defaults loop in `tests/test_item_search_settings.lua`,
  was narrowed to the keys Item Search has paths for. Fixed in this commit.
- **Declarations:** `LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` kept; the prune
  removed the 362 callout sound files the copy brought back (no sounds line). TOC lines unchanged.
- **Credits:** unchanged (Open Iconic, Phosphor, Game-icons all still ship). No dead stub mirrors.
- **Adopted:** none. **Deferred:** Arrow opacity, to the next settings coverage pass. No issues filed.
- **Gate:** see the PRR2-LK commit report (Retail and Forever kits, luacheck 0 / 0, perf exit 0).
