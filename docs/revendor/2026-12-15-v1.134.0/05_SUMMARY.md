# Summary: LibKa0s v1.133.0 -> v1.134.0

- **Tag:** v1.133.0 -> v1.134.0 (a local tag). The base is the CLAUDE.md provenance line, agreeing with the
  last payload commit `bd66f12`. Eleven minors moved and one file is new (WidgetsFade 1). Kit revision 75 -> 76.
- **Step 0 and span:** this addon `ok`; no unrecorded tag, no span bundle.
- **Delivered on the copy:** the library windows' fade (debug console, copy window, perf panel, waypoint
  arrow; icon browser and skin picker in only).
- **Contract blockers:** none. **Re-pins:** none. The degraded Options stub gains `FadeRows` (surface parity).
- **Icons:** `LibKa0s icons: all (icon browser).` kept; the prune removed only the undeclared sound pack's
  362 files; committed media unchanged. README credits unchanged.
- **Adopted:** B1 the fade (FF-2) and B2 the fold's marker (FF-3), by the run's plan. Declined: none.
- **Gates** (`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`;
  `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`): 578 passed, 0 failed, 1 skipped (579 total);
  luacheck 0/0 in 109 files.
