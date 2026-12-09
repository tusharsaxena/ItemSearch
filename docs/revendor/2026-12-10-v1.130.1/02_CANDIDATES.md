# Candidates: LibKa0s v1.130.0 -> v1.130.1

Sources, in the command's order: `git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` (four commits), the
`## v1.130.1 — 2026-12-10` block of the tag's `CHANGELOG.md`, and the `Since` markers of every API document
whose major moved a minor. No library major moved, so the only document read is
`docs/api/testkit/version-74-docs.md` against `version-73-docs.md`. 3g found no blocker (`01_DELTA.md`).

## A. Delivered on the copy (no host change)

- **Kit revision 74, the runner's perf-row predicate** (CHANGELOG `### The runner reads perf rows wider than
  five columns (SF-LIB, KC-AT-1)`; testkit document lines 36-49): `run-automated-tests.sh` now counts and
  tables scenario rows wider than five columns. This addon's `tests/perf.lua:147` prints five, so its next
  automated-tests run renders the same `## Perf` table byte for byte (document line 48-49). Delivered, with
  no visible effect here.

## B. Host change required

None. The release block states "No payload file changes, no major is new, and no `NEEDS_*` floor rises", and
the testkit document (lines 19-21) states "no public member moves". There is no new descriptor field, public
surface, row type or seam to call.

## C. Whole-module adoption

None new in this range (no major added). The unconsumed majors (Callout, Charts, Export, Feed, IconBrowser,
Item, Role, Sim, Toast and the rest) did not move and were weighed in earlier bundles; nothing in this release
changes a premise behind those.
