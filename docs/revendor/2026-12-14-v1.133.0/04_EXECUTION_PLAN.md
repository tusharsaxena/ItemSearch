# Execution plan: LibKa0s v1.132.0 -> v1.133.0

1. **RV133-IS: re-vendor LibKa0s v1.133.0.** Copy `libs/LibKa0s/` and `tests/_kit/` whole from the archive,
   run the tag's `tools/prune-icons.lua`, roll `CLAUDE.md:46` to v1.133.0, roll `docs/ARCHITECTURE.md`'s
   vendored version, add smoke DIAG-5, write this bundle. Gate: Forever suite and luacheck.
2. **MIN-IS** (separate commits, the M6 rollout): the Item Search window takes `spec.minimize` and one
   `W.Fold`.
