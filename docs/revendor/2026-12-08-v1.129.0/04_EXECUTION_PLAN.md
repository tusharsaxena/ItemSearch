# 04 — Execution plan

Gate before every commit: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` 0/0,
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` 0 failed (the pytest seed gate
until C1's last step retired it), every authored file under 1,500 lines; `docs/test-cases.md` and the README badge
regenerated whenever the case count moves; smoke rows added with `Result:` blank.

| Step | Files | Test first | The assertion that proves it | Commit |
|---|---|---|---|---|
| B1 | `settings/ItemSearchRows.lua`, `locales/enUS.lua`, `tests/test_item_search_settings.lua`, `tests/test_schema.lua` | three Waypoints cases, red on the string tooltip | the tooltip function answers the sentence plus "Now: TomTom." / "Now: Item Search's arrow." per resolution | one |
| B2 | `settings/ItemSearchPage.lua` | `T.flushNotes` over all five tabs, red on Sections | no text child flush on a non-text, non-spacer sibling (this instance's Options as the spacer oracle) | one |
| C1.1 | `tests/test_recipes_seam.lua` | characterization on the local table | Linen Cloth's spell set; 49 nodes' profession and skill by name | one |
| C1.2 | `core/RecipesSetup.lua`, TOC, `tests/run.lua`, parity | seam cases | `NS.Recipes` is the live major; the stand-in's empty forms; surface parity | one |
| C1.3 | the model, learner, diagnostics, tests | the characterization stays green | no write to the library's records or lists; 1294289 pruned; the diagnostics line | one (plus a badge fix-up) |
| C1.4 | deletions and the doc ripple | the suite without the old files | 534 green, no seed gate | one |
| B3 | `settings/Slash.lua` | disabled 7b, red on `/is hide` and the lock write | one capture line per feature verb, no SavedVariables write | one |
