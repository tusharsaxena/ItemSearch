# Summary: LibKa0s v1.130.0 -> v1.130.1

- **Tag:** v1.130.0 -> v1.130.1. The base is the CLAUDE.md provenance line (3a), agreeing with the last payload
  commit `ffcc7e9`. No file moved a LibStub minor (`01_DELTA.md`, 3c), so there is no cross-major skew; the
  library payload was already the tag's bytes. Kit revision 73 -> 74 (`README.md`, `framework.lua`,
  `run-automated-tests.sh`), moved in the same commit.
- **Step 0 and span:** all 21 roster addons `ok`; no correction owed here. No unrecorded vendored tag (3h), so
  no span bundle.
- **Delivered on the copy (class A):** kit 74's runner counts and tables perf rows wider than five columns.
  This addon prints five (`tests/perf.lua:147`), so its Perf table renders the same as before.
- **Contract blockers (3g):** none.
- **Icons:** the `LibKa0s icons:` line kept (28 names); no provenance split. The prune of the whole-catalog
  copy kept 33 files under `media/icons/` (16 Open Iconic, 11 Phosphor, 1 Game-icons TGA, plus the license
  and credit files) and removed the other 5809 TGAs (209 Open Iconic, 1423 Phosphor, 4177 Game-icons), and
  the 362 files of the undeclared `media/sounds/callout` pack (no `LibKa0s sounds:` line). `media/` did not
  change in this range, so the committed tree under `libs/` is unchanged. README credits unchanged; no README
  provenance line; no dead stub mirror.
- **Refresh files:** none.
- **Adopted:** nothing. The release adds no library surface (`02_CANDIDATES.md`).
- **Declined:** nothing, so no issue is owed (this run makes no GitHub writes in any case).
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`; `KA0S_KIT_CLIENT=forever
  ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`, the Forever profile being this addon's only one,
  and a bare run, pinned to Forever by `tests/client_pin.lua`): luacheck 0/0 in 105 files; 550 passed,
  0 failed, 1 skipped (551 total), the same in both runs. The count did not move (550), so `docs/test-cases.md`
  (Total 550) and the README badge (550/550) stand. No file outside `libs/`, `tests/_kit/` and the frozen
  stores is over the 1500-line cap.
