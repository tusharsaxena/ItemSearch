# Summary: LibKa0s v1.130.1 -> v1.131.0

- **Tag:** v1.130.1 -> v1.131.0 (a local tag, pushed at the run's finalize). The base is the CLAUDE.md
  provenance line (3a), agreeing with the last payload commit `85ca8d6`. Minors moved: TooltipBlock 2 -> 3,
  OptionsSkinPicker 12 -> 13, OptionsSkinPickerQueue 2 -> 3, Perf 17 -> 18; no skew after the whole-folder
  copy. Kit revision 74 on both sides (unchanged).
- **Step 0 and span:** all 21 roster addons `ok`; no correction owed. No unrecorded vendored tag (3h), so no
  span bundle.
- **Delivered on the copy (class A):** Perf 18 prints `(no bucket fired)` under an empty bucket table (this
  addon's 20261210-122253 report was one of the two that read as a cut-off paste). The skin picker's close
  default (PF-LK-04) is inert here: `NS.SkinChoice` always answers a skin, `Skin:DefaultSkin()` when none is
  stored, so a first-run close already leaves WoW Forever applied.
- **Contract blockers (3g):** none that stops the copy. TooltipBlock 3's Guard claims top level by default,
  which mis-states a scan tooltip filled inside `windowRender`; resolved by PF-IS-01 in the next commit.
- **Icons:** the `LibKa0s icons:` line kept (28 names); no provenance split. The prune of the whole-catalog
  copy removed the undeclared icons and the 362 files of the undeclared `media/sounds/callout` pack, the
  same set as at v1.130.1; `media/` did not change in this range, so the committed tree under `libs/media`
  is unchanged. README credits unchanged; no README provenance line; no dead stub mirror.
- **Refresh files:** none.
- **Adopted:** B1, TooltipBlock 3's observed parent, as PF-IS-01 (a host perf facade, not the static
  `perfParent`).
- **Declined:** nothing, so no issue is owed (this run makes no GitHub writes in any case).
- **Skipped or unreached:** none.
- **Gates** after the copy (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`;
  `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`): luacheck 0/0 in 105
  files; 551 passed, 0 failed, 1 skipped (552 total), the count `docs/test-cases.md` already states. No
  file outside `libs/`, `tests/_kit/` and the frozen stores is over the 1500-line cap.
