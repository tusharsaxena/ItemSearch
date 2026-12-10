# Candidates: LibKa0s v1.130.1 -> v1.131.0

Sources, in the command's order: `git -C ../LibKa0s log --oneline v1.130.1..v1.131.0` (eight commits), the
`## v1.131.0 — 2026-12-10` block of the tag's `CHANGELOG.md`, and the API documents of the three majors
whose minor moved: `docs/api/TooltipBlock/version-3-docs.md` against `version-2-docs.md`,
`docs/api/Perf/version-18.1.1.14-docs.md` against `version-17.1.1.14-docs.md`, and the Options document
`version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.13.3.1.2.5.2-docs.md` against its predecessor. 3g found no
blocker that stops the copy (`01_DELTA.md`).

## A. Delivered on the copy (no host change)

- **Perf 18, `(no bucket fired)`** (CHANGELOG `### An empty bucket table says so (PF-LK-01)`; Perf document
  header line 15): the report prints `(no bucket fired)` under an empty bucket table. This addon's
  20261210-122253 capture is one of the two that prompted it (its ANALYSIS.md action 4). Delivered.
- **OptionsSkinPicker 13 / OptionsSkinPickerQueue 3, the client default on a close** (CHANGELOG
  `### A skin picker closed with no choice leaves the client's default skin (PF-LK-04)`; Options document
  lines 24-31): delivered, and inert here, because `NS.SkinChoice` always answers a skin
  (`core/SkinSetup.lua:188-190`, falling back to `NS.DEFAULT_SKIN` = `Skin:DefaultSkin()`,
  `core/SkinSetup.lua:20`). A first-run close already leaves WoW Forever applied.

## B. Host change required

- **TooltipBlock 3, `spec.perfParent`** (CHANGELOG `### The tooltip block's bracket states where it ran
  (PF-LK-02)`; TooltipBlock document lines 29-46, 155). Files: `modules/ItemSearchTip.lua`,
  `tests/test_perf.lua`. Recommendation: adopt, as the run's item PF-IS-01. Because this addon's block can
  run at top level (a hover) or inside `windowRender` (a scan tooltip inside the window's verdict), a static
  `perfParent` would mis-state one of them; the adoption is a host perf facade passing the parent that was
  open on entry, with Guard's own third argument ignored (the document allows a facade `Note` that ignores
  it, line 155). Blast radius: additive (a facade table and two upvalue saves in `IST.OnTooltip`).

## C. Whole-module adoption

None new in this range (no major added). The unconsumed majors did not move and were weighed in earlier
bundles; nothing in this release changes a premise behind those.
