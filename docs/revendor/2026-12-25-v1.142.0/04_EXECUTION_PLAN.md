# Execution plan: LibKa0s v1.141.0 -> v1.142.0

One commit, `PRR2-LK`: both payloads copied whole from the v1.142.0 archive, the sounds prune by
the tag's `tools/prune-icons.lua`, the provenance line rolled to v1.142.0 and this bundle. Nothing
adopted, so there are no candidate commits. The README credits are unchanged (every icon set
still ships). Gate: `lua tests/run.lua` (Retail kit and `KA0S_KIT_CLIENT=forever`), `luacheck .`
0 / 0, `tests/perf.lua` exit 0.
