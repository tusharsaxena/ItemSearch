# Execution plan: LibKa0s v1.131.1 -> v1.132.0

Gate before each commit: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` at 0/0, and
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` with 0 failed (the Forever
profile is the only one, `tests/client_pin.lua`); the 1500-line cap; `docs/test-cases.md` regenerated when
the count moves; new files refreshed from git afterwards (`git rm --cached <f> && git checkout -- <f>`, CRLF
here).

## Commit 1: RV-IS, the re-vendor

Both payloads whole from the tag, the provenance line rolled to v1.132.0 (the icon line kept), the prune,
this bundle (`01` to `05`) and the v1.131.1 span bundle. No 3g or 3j blocker, no dead stub mirror, no
README credit change, nothing to re-pin.

## Commit 2: RV-IS, the real-name check over test mode (candidate B1)

`tests/test_test_mode.lua` gains "test mode: never draws the player's real name or realm": the addon
enabled with no ForeverDB, then `T.assertNoRealName(m, fn)` around test mode turning on (the window, its
strip and the sample tooltip). A positive control inside asserts the guard answers the sentinel, so the
case cannot pass with the guard off. Item Search caches neither `UnitName` nor `CreateFrame` at file load,
so installing after the load is sound. `docs/test-cases.md` regenerated, the README test badge moved, and
smoke rows WINDOW-9 and DIAG-4 added with empty Results.

## Commit 3: RV-IS, this repo's LibKa0s#135 rows

IS-SD-1, IS-SD-2 and IS-SD-3 as `03_DECISIONS.md` lists them: comments, one Known Limitations line, no
behavior change.
