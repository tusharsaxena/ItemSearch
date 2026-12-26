# Search Master: owed before the release, 2026-12-26

## The owner, in game

- B11 (waived by the owner for this release): a later in-game capture by performance-§7 with item and creature
  hovers, since the tooltip fills (modules/NPCSearchTip.lua, modules/ItemSearchTip.lua, ItemSearchTipIcons.lua,
  libs/LibKa0s/TooltipBlock.lua) changed after docs/perf-analysis/20261210-122253. Recorded with
  `/dev-copilot:wow-perf-analysis`.

## The owner, a decision

- Confirm the version: 3.0.0 proposed (major), see 03_VERSION.md.
- Read the warnings: W1 (13 older smoke checks not cleared: WINDOW-5, IS-21, IS-25, IS-29 to IS-38), W2 (4 open
  enhancements: #20, #19, #12, #1).

## The bump

- B4 (the four-suite battery), B12 (the version named everywhere) and B15 (the test and sim re-look):
  `/dev-copilot:bump-version 3.0.0`.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` once the bump commit is on master and pushed
  (releasing-§4 step 6), then a re-run of this check.
