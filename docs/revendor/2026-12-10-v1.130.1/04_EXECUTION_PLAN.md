# Execution plan: LibKa0s v1.130.0 -> v1.130.1

Gate before the commit, in the foreground: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` at 0/0, and
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` with 0 failed (the Forever
profile is the only one, `tests/client_pin.lua`); the 1500-line cap; `docs/test-cases.md` regenerated and the
README badge moved if the count moves; `git check-attr eol` (CRLF here) on every file written.

## Commit 1: the re-vendor (the only commit)

Both payloads whole from the tag (in effect `tests/_kit/`'s three changed files; `libs/LibKa0s/` is already
the tag's bytes), the provenance line rolled to v1.130.1 (the icon line kept), the prune, and this whole
bundle (`01` to `05`). No 3g or 3j blocker, no dead stub mirror, no README credit change.

No candidate is adopted, so there is no candidate commit.
