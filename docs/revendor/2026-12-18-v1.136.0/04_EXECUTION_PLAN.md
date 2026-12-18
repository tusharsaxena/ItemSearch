# Execution plan: LibKa0s v1.135.0 -> v1.136.0

1. **NS-IS-00: re-vendor LibKa0s v1.136.0.** Copy `libs/LibKa0s/` and `tests/_kit/` whole from the archive
   (the undeclared `media/sounds/callout` pack kept out), roll `CLAUDE.md:47`, `docs/ARCHITECTURE.md`,
   `docs/module-map.md` and `docs/testing.md`'s vendored version and kit revision, extend the ForeverDB
   stand-in (`core/ForeverDBSetup.lua`) with the 7.1 members' all-absent answers so surface parity holds,
   write this bundle. Gate: Forever suite (plain and `--jobs auto`) and luacheck.
2. **NS-IS-01 onward: adopt the creature lookups**, as the run's execution plan orders them (the creature
   model, the NPC tooltip, the NPC window, settings, test mode and docs), each with its characterization
   tests first.
