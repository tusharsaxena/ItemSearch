# Summary: LibKa0s v1.119.0 -> v1.120.0

- **Moved:** v1.119.0 (base, from the CLAUDE.md provenance line) to the tag v1.120.0. Minors:
  Verdict 1 -> 3, VerdictGear 1 -> 2, VerdictSettings 1 -> 2, Sim 5 -> 6; kit revision 66 -> 67
  (`01_DELTA.md`). No span bundle and no base correction.
- **Written late:** the re-vendor commit `c4e6768` carried no bundle. The 2026-11-28 second audit
  filed that as IS-22, and this bundle closes it (task T8 of
  `docs/superpowers/plans/2026-11-28-second-pass-fixes.md`).
- **Copied before the tag:** `c4e6768` took the payload from the release branch at `05f424ee`;
  the tag's payload is the same bytes, so the vendor-sync cases, a declared skip until the tag
  was cut (kit revision 67, LibKa0s#110), pass now.
- **Reached the addon for free:** LibKa0s#107 (the weight slider's range, on the Comparison page
  drawn from `V.Settings`) and LibKa0s#110 (the vendor-sync skip). LibKa0s#109 lives in the
  library's `tools/` and reaches nothing here; Sim 6 (`Sim:Cover`) is unconsumed.
- **Contract blockers:** none, and no re-pin (`01_DELTA.md`, *Contract notes*).
- **Icons:** the `LibKa0s icons:` line kept; the prune left the 28 declared icons. No README credit
  changed.
- **Adopted** (decided by the issue-fix run, tasks I1; no interview, no issue):
  - `c4e6768` I1: the re-vendor itself, with the provenance line rolled in CLAUDE.md,
    `docs/ARCHITECTURE.md` and `docs/module-map.md`.
  - `b5ffec9` I1: the verdict host's event rows come from `lib.EventsFor("forever")`, one
    `NS.FEATURE_EVENTS` row per listed event, and the library-absent stand-in registers none
    (ItemSearch#6). Two cases.
  - `d7eafc1` I1: the verdict host passes no `reads` (LibKa0s#111). Item Search has no simulator
    and no role store, so the `NS.Compat` table it handed the instance goes and every read is the
    library's own. One case.
  - `476c38a` I1: the instance stands up lazily, so the first gear read waits for the first hover
    or window ask, as ForeverDB's first-use load does (LibKa0s#108). One case.
- **Declined:** none. **Unreached:** `Sim:Cover` (no simulator here).
