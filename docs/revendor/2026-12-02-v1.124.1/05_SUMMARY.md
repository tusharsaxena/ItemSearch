# Summary: LibKa0s v1.124.0 -> v1.124.1

- **Moved:** from v1.124.0 (the base, read from the CLAUDE.md provenance line) to the tag v1.124.1 (`2189d2e0`,
  pushed). The kit stays at revision 68. Eight private minors moved: WidgetsDragPlace 1 -> 2, Feed 3 -> 4,
  FeedModel 5 -> 6, FeedRow 4 -> 5, FeedRowFit 1 -> 2, FeedInput 2 -> 3, FeedPreview 1 -> 2 and Callout 6 -> 7. The
  new keys are Widgets 31.4.7.18.3.8.8.7.3.2.2, Feed 4.6.5.2.3.2 and Callout 7.1.1.6. No file was added or removed,
  no member changed and no `NEEDS_*` floor rose.
- **Copied:** both payloads, whole, from `git -C ../LibKa0s archive v1.124.1 LibKa0s testkit tools`. Before the
  prune, `diff -r --strip-trailing-cr` was empty for both payloads, and so was the byte diff. The tag's
  `tools/prune-icons.lua` then cut `media/icons/` back to the declaration (33 files, the same as before). It also
  removed the 362 sound files, because the addon has no `LibKa0s sounds:` line. After the prune, the only
  differences from the extract are the undeclared icons and `media/sounds/callout`.
- **Provenance:** `CLAUDE.md:46` now says v1.124.1. The `LibKa0s icons:` line is kept unchanged (28 names), and no
  README credit changed. The same version moved in the current-state doc lines `docs/ARCHITECTURE.md:51`,
  `docs/module-map.md:73` and `docs/testing.md:15`.
- **What reached the addon for free (class A):** the secret-first number readers. Item Search looks up Widgets but
  wires no place spec, and it looks up neither Feed nor Callout. So the fix only hardens code the addon carries.
- **Blockers:** none (3g, 3j). **Span bundle:** none (3h: every vendored tag is already recorded). **Base
  correction:** none.
- **Candidates, adoptions, declines:** none, because the release adds no surface.
- **Test pins:** none moved. No test pins an exact Widgets, Feed or Callout minor or key.
- **Gate:** `ka0s-bounded luacheck .` 0 warnings / 0 errors in 105 files.
  `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 519 passed, 0 failed, 1 skipped (520 total).
  `python3 -m pytest -q tools/seeds` 12 passed. No Lua file outside `libs/` is over 1,500 lines (the largest is
  `tests/test_item_search_tip.lua` at 1,392). The totals did not change, so `docs/test-cases.md` and the README badge
  (519/519) stay as they are.
