# Search Master: owed before the release, 2026-12-26

No blocker is open: every blocker is pass or n/a, and B11 is waived by the owner for this release.

## The owner, in game

- B11 (waived by the owner for this release): a later in-game capture by performance-§7 with item and creature
  hovers, since the tooltip fills (modules/NPCSearchTip.lua, modules/ItemSearchTip.lua, ItemSearchTipIcons.lua,
  libs/LibKa0s/TooltipBlock.lua) changed after docs/perf-analysis/20261210-122253. Recorded with
  `/dev-copilot:wow-perf-analysis`. It does not hold this release.

## The owner, a decision

- The tag: `3.0.0-release` on master's head, only on the owner's ask (releasing-§4 step 8), after this record commit
  is pushed on the owner's ask.
- Read the warnings: W1 (13 older smoke checks not cleared: WINDOW-5, IS-21, IS-25, IS-29 to IS-38), W2 (4 open
  enhancements: #20, #19, #12, #1).
