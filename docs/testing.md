# Testing — Ka0s Item Search

## The headless suite

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua        # serial
KA0S_KIT_CLIENT=forever lua tests/run.lua --list # the case inventory, written to docs/test-cases.md
```

**Forever profile only** (clients-§6, clients-§9): this is a `Forever` addon, so every run, the commit
gate included, is the Forever profile. `tests/client_pin.lua` pins it in-repo, so a bare
`lua tests/run.lua` runs as Forever too, and `KA0S_KIT_CLIENT=retail` raises rather than test a client
the addon does not ship on.

The harness is the vendored LibKa0s testkit in `tests/_kit/` (never edited; a kit problem is fixed
upstream and re-vendored). `tests/run.lua` loads `libs/LibKa0s/LibKa0s.xml`'s files and the TOC's
files into one shared mocked environment (over `tests/wow_mock.lua`, a thin extender of the kit's base
mock), runs `OnInitialize`, and declares every suite: the addon's own under `tests/` and the kit's
(`test_diagnostics_contract`, `test_eol`, `test_prose`, `test_layout_cap`, `test_lizard_sighted`,
`test_skin_values`, `test_skin_switch`, `test_client_globals`) by directory.

**Two environments.** The scaffold's suites (schema, slash, window chrome, launcher, keybinds, perf,
parity, disabled, diagnostics) read the shared one (`T.NS`, `T.mocks`). The Item Search suites, moved
from Ka0s Drop Watcher (DropWatcher#19), build a FRESH instance per case through `T.newAddon`,
`T.bootAddon` and `T.enableAddon` (`tests/loader.lua` over `tests/wow_mock_search.lua`, the item,
tooltip, gear and clock surfaces they read), so no file-local state leaks between cases. They drive
ForeverDB through the kit's fake (`tests/_kit/mock_foreverdb.lua`, invented data, never a ForeverDB
row) and the item tooltip through `tests/mock_tooltip_data.lua`, a TooltipDataProcessor double.

| Suite | Covers |
|---|---|
| `test_item_search`, `test_recipe_reagents`, `test_item_search_rank`, `test_item_search_sources` | the model, ForeverDB's first-use load, the cache, the learner; the recipe table's load; the ranking and caps; gathering and test-named sources |
| `test_item_search_prices`, `test_item_search_auction` | recorded vendor prices; the Auction or Vendor answer and its settings |
| `test_item_search_tip`, `test_item_search_verdict` | the tooltip block and its separator; every section row's bullet; the label, heading and body sizes (`tooltip.labelSize`, `.headingSize`, `.bodySize`) and every changed font put back on the clear and the hide; the split Vendor and Auction price lines; the held tooltip's lines cache (`modules/ItemSearchTipCache.lua`: a refill reuses the lines, each input that moves rebuilds them); the badge, its memo and its breakdown; the verdict host (`core/VerdictSetup.lua`): one row per event `lib.EventsFor("forever")` lists, none with the library absent, and no `host.reads` (LibKa0s#111) |
| `test_item_search_badge` | the verdict badge's look (`modules/ItemSearchTipBadge.lua`): its size and flags, the skin's colors or each verdict's text and background swatches, the Badge rows and their ranges, the pill and the room the tooltip keeps for it following the size and outline, the tooltip's and the verdict panel's badge from the same settings, a profile switch building it from the new profile |
| `test_item_search_key` | the key's press; Ctrl-Alt-S once per character on a free key (R11); a key that runs something else left alone (Review Focus 3); the hint's Ctrl, Alt, Shift order |
| `test_tip_marks`, `test_row_tooltip`, `test_tooltip_placement` | a tooltip line's shapes; where each tooltip opens; the placement sweep over the window |
| `test_item_search_window`, `test_item_search_tabs`, `test_item_search_panel`, `test_item_search_round7` | the window, its tabs and cells, the verdict panel, the round 7 fixes |
| `test_item_search_settings` | the Item Search page, its five tabs and its section order list; the Keep or Sell page, its Prices rows and LibKa0s-Verdict-1.0's section (R10) |
| `test_no_foreverdb` | Review Focus 1: ForeverDB absent, failing or loading late |
| `test_test_mode` | test mode's canned set, sample tooltip and edges; every canned creature an invented "Sample" name (ItemSearch#2) |
| `test_locale` | localization-§3 both ways: every routed `L[...]` key is in `locales/enUS.lua`, and every key there is read by the addon's or the library's files (LibKa0s-Verdict-1.0 labels through the host's `L`) |

Three suites are named by the
rules that mandate them: `test_surface_parity` (testing-§8, every degradation stub against a real
library-absent load from `tests/degraded_env.lua`), `test_vendor_sync` (testing-§11, delegating to the
kit, which compares both payloads against the tag CLAUDE.md's provenance line names; a ref the sibling
`../LibKa0s` cannot resolve, or a sibling that is absent, registers as a declared skip carrying its
reason, never a pass, LibKa0s#110) and `test_disabled` (slash-commands-§7's ten steps). The counts
live in [test-cases.md](test-cases.md) alone.

Several kit suites read `git ls-files`, so a new file must be staged before it is checked.

**A kit limit, owed upstream (LibKa0s testkit).** `T.keybindThroughTab` presses the key into the
mock the framework exposed (`Kit.__exposedMock`, set once from the shared environment in
`tests/run.lua`) and takes no mock of its own. The Keybindings-tab case of
`tests/test_item_search_settings.lua` drives a fresh instance, so it swaps that private field for
its own mock around the press and restores it after. That ties the case to kit internals: a kit
revision that renames the field breaks it. The fix belongs in the kit (an optional mock argument to
`keybindThroughTab`); once a re-vendor brings it, the case passes its mock and drops the swap.
Filed upstream as LibKa0s#115 (audit 2026-11-28-2, IS-25).

## Seeds

```sh
python3 -m pytest -q tools/seeds   # the recipe table's generator and its gate (no network)
```

The gate regenerates `core/RecipeReagentsForever.lua` from the bundle its header names and requires
the shipped bytes to match ([validate-seeds.md](validate-seeds.md)).

## Lint

```sh
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .   # 0 warnings / 0 errors
```

`tests/` is linted; only `libs/`, `tests/_kit/` and the frozen stores are excluded (`.luacheckrc`).
The kit bounds the suite on load; `luacheck` loads no kit, so it runs through the bounded runner
(testing-§15).

## The green commit gate

All of these, green, before every commit (testing-§4):

```sh
lua tests/run.lua                                  # pinned to the Forever profile: the same run as below
KA0S_KIT_CLIENT=forever lua tests/run.lua          # 0 failed
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .  # 0 warnings / 0 errors
python3 -m pytest -q tools/seeds                   # 0 failed
```

| Suite | What it is | Checkpoint |
|---|---|---|
| lint | `luacheck .` | gates every commit and the tag |
| tests | the headless suite, Forever profile | gates every commit and the tag |
| seeds | `python3 -m pytest -q tools/seeds` | gates every commit and the tag |
| perf | the offline scenarios (`tests/perf.lua`: the window's repaint off and on, a settings read, the tooltip block's cold and warm hover on the tooltip double, and the same fill with the block off) | recorded on every run, never fails one and never gates a commit; the tag needs it passing |
| complexity | `lizard` over the kit's sighted shadow | recorded on every run, never fails one and never gates a commit; the tag needs it passing with zero functions above CCN 15 |

The full four-suite record is `tests/_kit/run-automated-tests.sh --release X.Y.Z` at release
([automated-tests/README.md](automated-tests/README.md)).

## Also

- [test-cases.md](test-cases.md) — the generated inventory, the authoritative pass count behind the
  README's tests badge. Regenerate it, and the badge, whenever the suite changes.
- [smoke-tests.md](smoke-tests.md) — the in-game checks, run on WoW Forever.
