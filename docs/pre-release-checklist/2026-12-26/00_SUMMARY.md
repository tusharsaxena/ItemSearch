# Search Master: pre-release check, 2026-12-26

- Standard: v2.142.0
- HEAD: 370eb26 on master (re-read after the bump's complexity fix; see 01_CHECKLIST.md)
- Last tag: 2.1.0-release (2026-12-17, cut as Ka0s Item Search), 181 commits since (163 without merges)
- Run as `/dev-copilot:bump-version` Step 0b, `interface=120107` (owner-confirmed; Search Master is Forever-only, so it has no Retail slot); B4, B12 and B15 owed to the bump's later steps

Verdict: ready

Proposed version: 3.0.0 (major, set by 84ab055, the rename: `/is` and `/itemsearch` removed with no alias, saved
data renamed with no migration; see 03_VERSION.md). The owner confirms it.

Next: releasing-§4 step 4, `/dev-copilot:bump-version 3.0.0`; then the merge and push, then
`/dev-copilot:wow-update-curseforge-project apply` (B14), then a re-run of this check.

Blockers: 10 passed / 0 blocking / 4 owed (B4, B12, B14, B15) / 1 n/a (B7) / 0 not evaluated.
B11 is recorded as waived by the owner for this release (2026-12-26 ruling naming Search Master).
Warnings raised: 2 (W1, W2); W3 and W4 passed.
