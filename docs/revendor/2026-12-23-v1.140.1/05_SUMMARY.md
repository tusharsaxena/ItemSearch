# Summary: LibKa0s v1.140.0 -> v1.140.1

- **Tag:** v1.140.0 -> v1.140.1 (local tag, commit `7f201247`). The base comes from the CLAUDE.md
  provenance line. Kit revision 81 is unchanged. The only minor that moved is Stepper 2 -> 3. There is
  no cross-major skew, no span bundle and no base correction.
- **Declarations:** `LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` are kept. The
  prune removed the 362 callout sound files and no icons. No README credit changed and no dead stub
  mirror was found.
- **Delivered free (class A):** the load-time notice is now the `Indexing done: ...` line alone, with
  no start line.
- **Blockers:** none in host code. One suite pin was re-pinned in the re-vendor commit:
  `tests/test_announce.lua`, which now asserts 0 start lines and 1 end line. Every document that named a
  start line was updated (the tooltip, `docs/settings-panel.md`, smoke DIAG-7). The setting is
  unchanged.
- **Adopted:** nothing. **Declined:** none, and no issue was filed. Deferred: none needed.
- **Gate:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 922 passed, 0 failed, 1 skipped (923).
  `luacheck .` 0 warnings / 0 errors in 153 files. `tests/perf.lua` exit 0. The 1500-line cap holds.
  Owner smoke DIAG-7 is owed.
