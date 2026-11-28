# 03 — Evidence: Ka0s Item Search (2026-11-28)

Every `file:line` below was re-read at HEAD `9d11bbe` and the quoted text is what is there. Every
count carries its command and its scope. Paths are relative to the repo root unless stated.

## E-RUN — the gate, run through the bounded runner

```
$ ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua
450 passed, 0 failed, 3 skipped, 453 total          (exit 0)
$ KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua
450 passed, 0 failed, 3 skipped, 453 total          (exit 0)
$ ~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 99 files            (exit 0)
$ ~/.claude/dev-copilot/bin/ka0s-bounded python3 -m pytest -q tools/seeds
12 passed in 0.34s
```

The three skips (both profiles, lines 380, 381, 398 of the run output):
- `SKIP libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles — LibKa0s v1.119.0 is not tagged yet in ./../LibKa0s (pre-tag until IS-G1) — the vendored payload was NOT compared`
- `SKIP tests/_kit is the test kit that shipped with that release — LibKa0s v1.119.0 is not tagged yet …`
- `SKIP diagnostics contract: an addon that opts out lands the report and leaves logging off — this addon keeps the default …`

`.luacheckrc:6`: `exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }`
— the test tree is linted; `ignore = { "212/self", "212/event" }` (`:7`). Kit revision:
`tests/_kit/framework.lua:20` `Kit.VERSION = 65`.

## E-VENDOR — Ka0s-owned library drift (library-stack-§7, anti-patterns #45/#48)

`../LibKa0s` (on `feat/2026-11-27-feed`) carries tags up to `v1.118.0`; `git -C ../LibKa0s tag -l 'v1.11[89]*'`
prints only `v1.118.0`. The provenance tag is therefore pre-release, and the diff ran against the
library worktree that holds its release record:

```
$ LW=../.worktrees/LibKa0s-itemsearch   # HEAD 110e02be "IS-B4: v1.119.0's release record …", clean
$ diff -r $LW/LibKa0s libs/LibKa0s | grep -v 'media/icons'
Only in …/LibKa0s-itemsearch/LibKa0s/media/sounds: callout
$ diff -r $LW/LibKa0s libs/LibKa0s | grep 'media/icons' | grep -v '^Only in …/LibKa0s-itemsearch'
(nothing)
$ diff -r $LW/testkit tests/_kit
(nothing)
```

Scope: both whole folders. The only non-icon line is the voice pack the addon does not declare (no
`LibKa0s sounds:` line = `none`), which is the sound subset working. No `differ` line, no
`Only in libs/…` line.

Provenance and icons (`CLAUDE.md:46-47`):
- `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.119.0 (MIT).`
- `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, dash, gi:help, info, lock, move, ph:arrow-fat-up, … unlock, volume-high.` (28 names)
- `grep -n 'Bundles \[LibKa0s\]' README.md` → none. Library-inventory heading grep → none.
  `grep -n 'WoW_Addon_Standard' README.md` → `README.md:5:![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)` (bare).
- `find libs/LibKa0s/media/icons -type f` → 28 `.tga` files matching the 28 names one-for-one, plus
  `CREDITS.txt`, `LICENSE-open-iconic.txt`, `phosphor/LICENSE-phosphor.txt`,
  `game-icons/LICENSE-game-icons.txt`, `game-icons/AUTHORS.txt`. `libs/LibKa0s/media/sounds` absent.
- Library-drawn names covered: `close`, `copy`, `clear` (debug console, `core/DebugLogSetup.lua:94`
  `addonName = addonName`), `info`.

## E-LE — line endings (line-endings)

```
(a) test -f .gitattributes                     → present
(b) grep -n '^\* text=auto eol=\(crlf\|lf\)$'  → 26:* text=auto eol=crlf
(c) grep -nE '^\*\.(sh|py) text eol=lf$'       → 36:*.sh text eol=lf / 37:*.py text eol=lf
(d) grep -c ' binary$'                         → 20
(e) the byte-counting check over git ls-files -z (the prompt's form, verbatim) → 0
body: tr -d '\r' < .gitattributes | head -84 | diff <canonical client-bound body from line-endings-§5> - → empty; file is 84 lines (no appendix)
```

Scope: (e) is the whole tracked set, no exclusions (466 tracked files).

## E-PKG — packaging

`(a)` (run under `bash -s`): every named entry ignored — no output. `(b)` `for e in .[!.]*`:
`UNACCOUNTED — .git` (never needs a row) and `UNACCOUNTED — .pytest_cache` (**IS-11**; untracked,
`git status --short` is empty, the directory carries pytest's own `*` ignore). `(c)`: no output.
`.pkgmeta:12` `  - tools          # dev-only: the seed generator and its tests (docs/validate-seeds.md)`.
`grep -n 'Bindings' ItemSearch.toc .pkgmeta` → none. Generators: `git ls-files '*.py' '*.sh' | grep -vE '^(libs/|tests/_kit/)'`
→ `tools/seeds/recipes.py`, `tools/seeds/seeds.py`, `tools/seeds/test_recipes.py` (all under `tools/`).

## E-CAP — the 1500-line cap (layout-§1)

```
$ for f in $(git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'); do n=$(wc -l < $f); [ $n -ge 1000 ] && echo "$n $f"; done | sort -rn
1386 modules/ItemSearchTip.lua
1119 modules/ItemSearchWindow.lua
1106 modules/ItemSearchModel.lua
1087 tests/test_item_search_window.lua
1025 core/RecipeReagentsForever.lua
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | wc -l
99
```

Scope: the default denominator (authored Lua, `tests/` in, `libs/` and `tests/_kit/` out). None over
1500; the census heading exists (`docs/ARCHITECTURE.md:201`). For **IS-10**: `docs/ARCHITECTURE.md:203`
"Nothing is over the cap today. The nearest are `modules/ItemSearchTip.lua` (about 1380 lines)," and
`:204-205` ("about 1100 each", "1025") — the 1087-line test file is not named.

## E-DOCS — docs shape (documentation-§3)

- Tier 1: `ls docs` holds `scope.md module-map.md schema.md settings-panel.md data-flow.md common-tasks.md`.
- Live `.md` set: `git ls-files 'docs/*.md' | grep -v '^docs/automated-tests/[0-9]' | grep -v '^docs/seed-research/'`
  → 20 files; each appears in exactly one table of `docs/ARCHITECTURE.md:142-186`; no row names a
  missing file. Frozen stores named once at `:188-193`, including `docs/seed-research/<date>-<flavor>/`
  at `:191` (**IS-12**).
- Compat shims: `cat core/Compat*.lua | grep -cE '^\s*function\s+[A-Za-z_][A-Za-z0-9_]*\.'` → **49**
  (`compat-layer.md` required and present).
- Messages: 2 (`core/Bus.lua:58` `"Ka0s_ItemSearch_TestModeChanged"`, `:61` `"Ka0s_ItemSearch_GearChanged"`).
- `NS.COMMANDS`: `grep -cE '^\s*\{ *"[a-z]+"' settings/Slash.lua` → **21** (rows at `settings/Slash.lua:32-64`,
  `search` at `:39`). **IS-05**: `docs/ARCHITECTURE.md:160` `| \`slash-dispatch.md\` | Present | 20 commands in \`NS.COMMANDS\` |`;
  `docs/slash-dispatch.md:7-21` lists help, config, skin, show/hide/toggle, lock/unlock, test,
  enable/disable, list/get/set/reset, resetall, debug, diagnostics, perf, version — no `search`.
- `docs/forever-quirks.md:10` `<!-- BEGIN VENDORED: forever quirks catalog v2.121.0 (source: WowAddonStandards) -->`,
  `:194` `<!-- END VENDORED -->`; `sed -n 11,193p docs/forever-quirks.md | tr -d '\r' | diff - standards/standards/forever-quirks.md`
  → empty. **IS-09**: `:198` "None yet. The scaffold makes no client call of its own beyond the window, the key binding and the".
- No `midnight-quirks.md`, `complexity.md`, `file-index.md`, `conventions.md`, `docs/perf-runs/`, `docs/pending/`.
- Hub 205 lines; Known Limitations `:128-140`, Taint Notes `:118-126`.

## E-README (documentation-§1)

- `grep -nE '^[[:space:]]*[0-9]+[.)][[:space:]]' README.md` → none. `grep -inE 'font|OFL' README.md` → none.
  `grep -nE 'media/logos|<img' README.md` → none. `grep -n 'skin' README.md` → `:36` "`/is skin` opens the skin picker. …".
- **IS-03**: `README.md:26` contains `` `/is search <name or id>` ``.
- **IS-04**: `README.md:26` "…if it's taken, pick your own under Options, Keybindings, Ka0s Item Search, or on the Item Search settings page." General → Keybindings is not named; the tab exists at `settings/General.lua:145` `H.KeybindingsTab({ bindings = NS.BINDINGS }),`.
- Credits (`README.md:84-86`): Open Iconic by Waybury (MIT), Phosphor by Phosphor Icons (MIT), `help` by Sbed from Game-icons.net (CC BY 3.0, "changed from the original: rasterized and recolored white").
- Badge `Tests-450%2F450_passing` agrees with `docs/test-cases.md` `| **Total** | **450** |`.

## E-FDB — ForeverDB at runtime (clients-§11) — IS-01, IS-01.1

- `modules/ItemSearch.lua:5` "-- THE LOAD (spec §2, the owner's "a few seconds after login, out of combat"). The session's first"
- `:7` "-- C.ITEM_SEARCH.LOAD_DELAY seconds. When it fires out of combat, IS.TryLoad calls the adapter's"
- `:372` `NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_ENTERING_WORLD", "OnItemSearchWorld" }`
- `:376` `    IS.Arm()` (inside `NS.addon.OnItemSearchWorld`)
- `:213` `    load.timer = C_Timer.NewTimer(C.ITEM_SEARCH.LOAD_DELAY, function()` (in `IS.Arm`)
- `:134` `    local ok, reason = NS.ForeverDB.Available()` (in `IS.TryLoad`), followed by `warmIndexes()`
  (`:116-122`, `FDB.QuestsForItem(1)` and `FDB.SearchItems("zz", 1)` one per frame).
- `core/ForeverDBSetup.lua:9-10` "Item Search (modules/ItemSearch.lua) loads it once, a few seconds after login and out of combat".
- Register: `docs/ARCHITECTURE.md:197-199` holds one row (launcher-§6); none for clients-§11.
  Drop Watcher's register: `grep -n 'clients-§11' ../DropWatcher/docs/ARCHITECTURE.md` → none.
- IS-01.1: `README.md:40` "- ForeverDB loads a few seconds after you log in, out of combat; a tooltip or a search never loads it."; `docs/performance.md:40` "12 MB) loads once, five seconds after login, out of combat, and ForeverDB_Full (some 80 MB) only on".
- Compliant halves: the ForeverDB grep (`grep -rnE '_G\.ForeverDB|…|LoadAddOn\(.ForeverDB' --include='*.lua' --exclude-dir=libs --exclude-dir=tests .`) returns only adapter lookups (`NS.ForeverDB.Status()`, `.Available()`, `.FullCost()`, `.FullStatus()`); `ItemSearch.toc:10` lists ForeverDB in `## OptionalDeps`; no `.pkgmeta` `required-dependencies`; `tests/test_no_foreverdb.lua` covers absence; ForeverDB_Full loads only on the window's first open (`modules/ItemSearch.lua:196-199`, `IS.WantFull`).

## E-OPT — options-ui

- **IS-02**: `settings/ItemSearchArrowRows.lua:68` `local function dimmed(own)`; `:70` `        if tomtomDraws() then return true end`;
  `:117` `    row.disabledIf = dimmed(row.disabledIf)` inside `for _, row in ipairs(rows) do` (`:111`) over every
  row `WP.SettingsRows` returns. Color rows among them: `libs/LibKa0s/WaypointArrowSettings.lua:163`
  `return { type = "color", hasAlpha = false, label = word(L, "FAR"), …`, `:167` (`NEAR`), `:221`
  `fontColor = { type = "color", hasAlpha = true, startsLine = true, classColorSource = "player" },`.
- The addon's own color row has no `disabledIf`: `settings/ItemSearchRows.lua:218-219` "-- The swatch and its Use the skin's color companion on one line (options-ui-§17). No / -- `disabledIf` on either (anti-pattern #74)."
- General page: `settings/General.lua:44` `local masterRows, masterTail = H.MasterControls({`, `:51` `omit = { visibility = true },`, `:144-145` Appearance then Keybindings tabs, `:152` `defaultsTooltip = H.ResetAllTooltip(H.KEYBINDS_UNCHANGED),`.

## E-TOC — position annotations (toc-file-§5) — IS-06

Appenders to `NS.FEATURE_EVENTS` (`grep -rn 'FEATURE_EVENTS\[' --include='*.lua' core modules settings`):
`core/ItemSearch.lua:22`, `core/VerdictSetup.lua:89`, `modules/ItemSearch.lua:372-373`,
`modules/ItemSearchLearn.lua:105-107`, `modules/ItemSearchPrices.lua` (3, MERCHANT_* only, unshared),
`modules/ItemSearchVerdict.lua:923`, `modules/ItemSearchVerdictPanel.lua:416`. Shared events per the
hub's table (`docs/ARCHITECTURE.md:104-109`): `PLAYER_REGEN_ENABLED`, `TRADE_SKILL_SHOW`,
`QUEST_LOG_UPDATE`, `BAG_UPDATE_DELAYED`, `NEW_RECIPE_LEARNED`, `SKILL_LINES_CHANGED`, ….
Dispatcher: `core/ItemSearch.lua:116-124` registers `OnSharedFeatureEvent` for any event two rows share.
Annotations naming the table exist for `ItemSearch.toc:79` (`core\VerdictSetup.lua`) and `:106-107`
(`modules\ItemSearch.lua`). The three that do not:
- `ItemSearch.toc:109` `# LOAD-BEARING: takes NS.ItemSearch (above) at load; the profession window's reagent learner.`
- `ItemSearch.toc:116-117` `# LOAD-BEARING: takes NS.ItemSearch, NS.ItemSearchAuction (above), NS.Constants and NS.L at load;` / `# the Keep / Hold / Auction / Vendor / Toss badge. NS.VerdictEngine is read at call time.`
- `ItemSearch.toc:134-135` `# LOAD-BEARING: takes NS.ItemSearch, NS.ItemSearchVerdict, NS.ItemSearchGrid (above) at load and` / `# registers its GearChanged receiver on a bus target; the window's verdict panel.`

## E-DIS — the disabled state (slash-commands-§7)

Registration census over the TOC-derived load list (56 authored `.lua`; `libs/` excluded):
- registers: `core/ItemSearch.lua:122` `NS.SafeRegisterEvent(addon, event, method, NS.rejectedEvents)`;
  `modules/ItemSearchVerdictPanel.lua:425` `target:RegisterMessage(NS.MSG.GEAR_CHANGED, …)`;
  `modules/TestMode.lua:179` `TMODE.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, …)`; the SafeRegister family definitions in `core/CoreSetup.lua:37-74`.
- unregisters: `core/ItemSearch.lua:134` `    addon:UnregisterAllEvents()`, `:135` `    addon:CancelAllTimers()`;
  `core/Bus.lua:28` `t:UnregisterAllEvents()` (bus targets); per-module timer cancels at
  `modules/ItemSearch.lua:389`, `ItemSearchLearn.lua:89,119`, `ItemSearchPrices.lua:179,190,195`, `ItemSearchWindow.lua:612,909,915,954`.
- latch: `core/LifecycleSetup.lua:25` `    NS.Lifecycle:Set(NS.HOLD_DISABLED, NS.GetSetting("enabled") == false)`; holds `:59-60` / `:64-65`.

`tests/test_disabled.lua`, step by step:
1. `:63-72` baseline `R_on` non-empty (`:65`), `T_on > 0` (`:70`), `F_on` (`:71`).
2. `:47` `local function disable() NS.SetByPath("enabled", false) end` — the seam.
3. `:76-83`, `-- red under:` at `:77`, `assertEqual(#regSet(), 0, "survivors:\n  " .. joined(regSet()))` at `:81` (read from `M.__registrations()`, `:9-14`).
4. `:85-91`, `:89` `assertEqual(#M.__timers(), 0, …)`.
5. `:93-110`, every `F_on` frame hidden.
6. `:112-143`, combat entry by name `:123`, `-- red under:` `:124`, zero writes/prints/shows `:131-133`, reach `:137-138` (`M.__fireUnconditional`, `reached >= 1`).
7. `:145-200`, every `NS.COMMANDS` row through `NS.Slash:OnSlash`, both diagnostics forms `:173-182`, bare `/is` `:186-188`, perf-hold line `:192-199`.
8. `:218-276`, LeftButton `:227-229`, RightButton menu `:235-252`; binding press loop `:254` `    for _, button in ipairs({ NS.Window.__toggleButton }) do` — **IS-07**: one of the two binding buttons; the key's press while stood down is `tests/test_item_search_key.lua:140` `test("item search key: stood down, a press refuses with the one line and opens nothing", function()`, outside the suite and not under the perf hold.
9. `:278-294`, setting changed while disabled `:281`.
10. `:296-305`, `-- red under:` `:297`, `T.assertLatchHoldOrder{` `:300`.

## E-STUB — degradation stubs — IS-08

- `core/ForeverDBSetup.lua:15` "-- sources: tests/test_surface_parity.lua holds it to the live surface."
- `grep -n 'ForeverDB' tests/test_surface_parity.lua` → none. Cases present: Core (`:8`), DebugLog (`:20`), Options (`:25`), Slash (`:36`), Launcher (`:40`), Lifecycle (`:44`), Bus (`:48`), Schema (`:52`), Perf and Widgets (`:58`).
- Live ForeverDB surface (public members of `libs/LibKa0s/ForeverDB*.lua`): Available, FullCost, FullStatus, IsLoaded, Item, ItemSources, LoadFull, Meta, NPC, Object, Quest, QuestsForItem, RewardFrom, SearchItems, SkinnedFrom, Spots, StartsQuest, Status, TrainerSpells, VendorPrice, VendorPriceAt, WorldToMap (+ internals `MODULES`, `__reset`). The stub at `core/ForeverDBSetup.lua:21-49` answers all 22.

## E-CMP — complexity (automated-tests-§3/§4)

```
$ ~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
ItemSearch 0.1.0 — automated tests — 20261128-042142
  complexity  pass  — 0 warnings (fun rate 0.00), 19788 NLOC / 2583 funcs, avg NLOC 7.0, avg CCN 2.6 (max 15), …
  verdict: green
  record:  newest bundle 20261128-015157 measured da73c74, 3 commit(s) behind HEAD — its figures describe a tree this one is no longer
```

Drift against `docs/automated-tests/20261128-015157/` (row: `da73c74`, clean, NLOC 19840, 2588
funcs, max CCN 15, 0 warn; `manifest.json`: `release: null`, `blindFiles 0`, `crashedFiles 0`):
no function crossed a threshold; NLOC −52, funcs −5; no file entered the 1000–1500 band
(`ItemSearchTip.lua` 1390 → 1386). `git rev-list --count da73c74..HEAD` → 3. `tests/run.lua:157`
declares `test_lizard_sighted`. Watch list: one run, 4 `accepted`, 1 `peel next` — no entry has
carried *Accepted* for three releases (no release yet).

## E-MISC

- Close wrapper: `core/CoreSetup.lua:89` `    return lib.MakeCloseButton(parent, onClick, addonName)`; only other hit `modules/ItemSearchWindow.lua:310` `        local close = NS.MakeCloseButton(bar, function() ISW.Close() end)`.
- Strata/level: no `SetFrameStrata("`, no absolute `SetFrameLevel(<n>`; `modules/ItemSearchWindow.lua:361` `        f.strip:SetFrameLevel(f:GetFrameLevel() + C.LAYERS.LEVEL.OVERLAY)`.
- Key editor grep: `core/CompatSearch.lua:636` `    if not SetBinding(key, command) then return false end` (R-1), `:637` `SaveBindings(GetCurrentBindingSet())`. No `Create("Keybinding")`, no `KeybindListener`.
- `SettingsPanel|HideUIPanel|ToggleGameMenu|OpenToCategory` outside `libs/`/`tests/`: none.
- Display characters: `grep -rnP '[^\x00-\x7F]' --include='*.lua' core modules settings locales` (comments dropped) → `–`, `×`, `·` only (`modules/ItemSearchCells.lua:54,234,671,751,778`, `modules/ItemSearchTip.lua:398`); escapes: 17 × `\226\128\148` (`—`). All inside localization-§7's safe set.
- IS-14: `modules/TestMode.lua:43` `    [990003] = { name = "Old Murk-Eye", minLevel = 12, maxLevel = 12, faction = nil, rank = 1 },`; header `:12` "-- (Riverpaw Scout, Old Murk-Eye), set against invented ids (990001 on), not ForeverDB's."
- IS-16: `git ls-files core modules settings | xargs grep -cE '"dw\.[A-Za-z]+"|\.dw[A-Z][A-Za-z]*'` summed → 61, in 5 files (`modules/ItemSearchGrid.lua`, `ItemSearchTip.lua`, `ItemSearchVerdictPanel.lua`, `ItemSearchWindow.lua`, `settings/ItemSearchPage.lua`); `modules/ItemSearchTip.lua:116` "-- The separator's texture: the client's plain white square, tinted `dw.tipRule`."; owner tokens are `is.*` (`core/SkinSetup.lua:44-53`).
- Issues: `gh issue list --state all --limit 200 --json number,title,state,labels,url` → one: #1, OPEN, labels `enhancement`, `state:triaged`, `severity:low`.
- Register evidence for R-1: `../DropWatcher/docs/superpowers/specs/2026-11-27-itemsearch-split-design.md:32` begins `| R11 | The default key becomes **Ctrl-Alt-S** …`; `../Ka0sAddonsCommonTasks/docs/2026-11-25-ITEM_SEARCH/03_SPEC.md` exists.
