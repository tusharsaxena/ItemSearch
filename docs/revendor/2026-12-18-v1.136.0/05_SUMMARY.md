# Summary: LibKa0s v1.135.0 -> v1.136.0

- **Tag:** v1.135.0 -> v1.136.0 (a local tag). The base is the CLAUDE.md provenance line. ForeverDB moved
  6 -> 7 and `ForeverDBCreatures.lua` arrived at minor 1 (key 7.1). Kit 76 -> 77.
- **Step 0 and span:** this addon `ok`; no unrecorded tag, no span bundle.
- **Crash resume:** the copy, provenance roll, doc rolls and stand-in extension were left uncommitted by an
  interrupted builder; they were read, checked byte-for-byte against the tag archive, and committed as found.
- **Delivered on the copy:** nothing player-visible.
- **Contract blockers:** none. **Re-pins:** none. **Stand-in:** the ForeverDB stand-in gains the fourteen
  7.1 members (surface parity, `tests/test_surface_parity.lua:79`).
- **Icons:** `LibKa0s icons: all (icon browser).` kept; no icon moved; the undeclared sound pack kept out.
  README credits unchanged.
- **Adopted:** B1 the creature lookups, as the rest of the NPC Search run (NS-IS-01 onward). Declined: none.
- **Gates** (`KA0S_KIT_CLIENT=forever lua tests/run.lua`, plain and `--jobs auto`;
  `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`): 593 passed, 0 failed, 1 skipped (594 total);
  luacheck 0/0 in 111 files.
