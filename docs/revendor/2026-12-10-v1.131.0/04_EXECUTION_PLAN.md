# Execution plan: LibKa0s v1.130.1 -> v1.131.0

Gate before each commit, in the foreground: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` at 0/0, and
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` with 0 failed (the Forever
profile is the only one, `tests/client_pin.lua`); the 1500-line cap; `docs/test-cases.md` regenerated if the
count moves; every committed file refreshed from git afterwards (`rm <f> && git checkout -- <f>`, CRLF here).

## Commit 1: PF-RV-IS, the re-vendor

Both payloads whole from the tag (in effect the four changed library files; the kit is byte-identical),
the provenance line rolled to v1.131.0 (the icon line kept), the prune, and this bundle (`01` to `05`). No
3j blocker, no dead stub mirror, no README credit change.

## Commit 2: PF-IS-01, the tooltip block's observed parent (candidate B1)

- Characterization test first, in `tests/test_perf.lua`: two hovers through `IST.OnTooltip`, one with
  `NS.PerfParent.key = false` and one with `"windowRender"`, assert the `tooltipBlock` notes' third
  argument reads `false,windowRender`, and that the hover put back the outer key. Red on the re-vendored
  tree (both notes `false`, the library default).
- Code: `modules/ItemSearchTip.lua` gives the block a perf facade whose `Note` passes `tipParent`, and
  `IST.OnTooltip` sets `tipParent` to the parent open on entry and puts it back on exit and on an error.
