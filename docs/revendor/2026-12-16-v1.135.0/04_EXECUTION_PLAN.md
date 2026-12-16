# Execution plan: LibKa0s v1.134.0 -> v1.135.0

1. **R8B-RV1: re-vendor LibKa0s v1.135.0.** Copy `libs/LibKa0s/` and `tests/_kit/` whole from the archive,
   run the tag's `tools/prune-icons.lua`, roll `CLAUDE.md:46`, `docs/ARCHITECTURE.md` and `docs/testing.md`'s
   vendored version, restamp the vendored Forever quirks block to standard v2.134.0 (content unchanged), write
   this bundle. Gate: Forever suite and luacheck.
2. **R8B-GRIP: the locked grip.** Characterization cases first (locked: grip hidden and a press refused;
   unlock: shown; fold and expand while locked: hidden; lock while closed then open: hidden); then
   `isLocked` on the window's `NS.MakeResizable` and `grip:Sync()` in `applyLook`.
