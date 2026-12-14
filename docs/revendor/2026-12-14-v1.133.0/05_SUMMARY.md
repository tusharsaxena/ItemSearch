# Summary: LibKa0s v1.132.0 -> v1.133.0

- **Tag:** v1.132.0 -> v1.133.0 (a local tag). The base is the CLAUDE.md provenance line, agreeing with the
  last payload commit `7b90112`. One minor moved: DebugLogWindow 5 -> 6. Kit revision 75, unchanged.
- **Step 0 and span:** this addon `ok`; no unrecorded tag, no span bundle.
- **Delivered on the copy:** the debug console's minimize mark and fold (LK-139), smoke DIAG-5.
- **Contract blockers:** none. **Re-pins:** none (no suite pins the console's title bar or the minor).
- **Icons:** `LibKa0s icons: all (icon browser).` kept; the prune removed only the undeclared sound pack's
  362 files; committed media unchanged. README credits unchanged.
- **Adopted / declined:** nothing offered; MIN-IS is the M6 rollout's own item.
- **Gates** (`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`;
  `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`): 564 passed, 0 failed, 1 skipped (565 total);
  luacheck 0/0 in 108 files.
