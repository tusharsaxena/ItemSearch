# Execution plan: LibKa0s v1.139.1 -> v1.140.0

1. `LN-RV-ItemSearch`: both payloads, the pruned sounds, the provenance line, and the two load-frame
   perf ceilings re-measured.
2. `LN-AD-ItemSearch`: `Stepper.Announce:Host("ItemSearch", ...)` at OnEnable (shared `foreverdb`,
   `foreverdbFull`, `creatures`, `creaturesRebuild`, `recipes`), `Unhost` at the stand-down, and the
   profile setting "Announce load-time indexing in chat" (default on). Tests first: the registration
   and its shared list, `enabled()` off for the setting, a stand-down, a perf hold and test mode, the
   default, and that the `ItemSearch-recipes` idle job adds no second line.
