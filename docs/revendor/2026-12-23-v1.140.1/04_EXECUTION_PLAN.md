# Execution plan: LibKa0s v1.140.0 -> v1.140.1

1. `LN-RV2-ItemSearch`, one commit:
   - both payloads, with the callout sounds pruned, and the provenance line moved to v1.140.1;
   - `tests/test_announce.lua` re-pinned to no start line and one end line;
   - the docs, tooltip and smoke row DIAG-7 updated to describe the end line alone;
   - `docs/test-cases.md` regenerated (only the renamed case changes). The count is unchanged, so the
     README badge stays at 922.
