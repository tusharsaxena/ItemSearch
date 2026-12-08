# Common tasks — Ka0s Item Search

## Add a setting

- Add its default to `defaults/Profile.lua`.
- Add one row to the page file that owns it (`settings/General.lua` for General,
  `settings/ItemSearchRows.lua` for the Item Search page, through `NS.Settings.RowMakers`) with
  `path`, `page`, `group`, `type`, `label`, a desc or tooltip, `default` (read from `NS.defaults`) and
  `onChange`. Its `group` is its tab and its `subgroup` the heading inside that tab; keep a subgroup's
  rows together (`docs/settings-panel.md` lists every tab). The Keep or Sell page's Prices rows are
  `settings/ItemSearchRows.lua`'s; its other six rows are LibKa0s-Verdict-1.0's: change them in LibKa0s.
- Give the label and desc `enUS` keys in `locales/enUS.lua`.
- Run the suite: `test_schema` checks the path resolves against the defaults and carries a group.

## Add a slash verb

- Append a `{name, L["desc"], function(rest) ... end}` triple to `NS.COMMANDS` in `settings/Slash.lua`.
- A feature verb is refused while disabled by the dispatcher; add nothing for that.
- Add its desc to `locales/enUS.lua`; `test_disabled` step 7 will check its refusal line.

## Add a bus message

- Add the constant to `NS.MSG` in `core/Bus.lua` with its sender and payload in a comment.
- Send with `NS.bus:SendMessage(NS.MSG.X, ...)`; subscribe on a target from `NS.NewBusTarget()`.
- Add its row to `ARCHITECTURE.md`'s Message Bus table and to `test_bus`.

## Add a game event

- Append a `{ "EVENT_NAME", "OnMyHandler" }` row to `NS.FEATURE_EVENTS` at your module's file scope
  and define `function NS.addon.OnMyHandler(_, event, ...)`. The dispatcher (`core/ItemSearch.lua`)
  registers it on enable and every stand-up, shares an event two rows declare, and the stand-down
  takes it down. A teardown or rebuild step goes on `NS.STAND_DOWN` / `NS.STAND_UP`.

## Refresh the recipe table

- Re-vendor LibKa0s (`/dev-copilot:wow-revendor-libka0s`). The recipe table and the gathering nodes
  are LibKa0s-Recipes-1.0's (ItemSearch#8); a newer table is refreshed in LibKa0s, by its own
  seed contract, and arrives here with the tag. `/is diagnostics` names the build and count it carries.

## Add a locale string

- Add `L["The English text"] = true` to `locales/enUS.lua` and use `L["The English text"]` at the call
  site. The key is the English string, in US spelling (localization-§5).

## Add a perf bucket

- Declare it in `core/PerfSetup.lua`'s `buckets`, bracket the code with
  `local t0 = Perf.on and debugprofilestop()` / `if t0 then Perf.Note("key", debugprofilestop() - t0) end`,
  and extend `tests/test_perf.lua` so the bucket is shown to be reached.

## Re-vendor LibKa0s

- `/dev-copilot:wow-revendor-libka0s`: copy `LibKa0s/` and `testkit/` whole from the tag, move the
  `Bundles` line in `CLAUDE.md` in the same commit, prune the icons with the tag's
  `tools/prune-icons.lua`, and write the `docs/revendor/<date>-v<tag>/` bundle.
