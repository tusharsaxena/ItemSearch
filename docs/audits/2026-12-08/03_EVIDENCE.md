# 03 — Evidence: Ka0s Item Search (2026-12-08)

Every command below was run on 2026-12-08 against tree `0f302d6` (clean), from the repo root, with the
output pasted as printed (ANSI color codes dropped). Every `file:line` was re-read before it was
written, and the quoted text is what is there. Scope is stated per census. The Lua files are CRLF on
disk, so a pipeline ending in `grep -x` or `$` strips `\r` first.

## Standard source

```
$ git -C ../WowAddonStandards status --porcelain          # (nothing)
$ git -C ../WowAddonStandards rev-parse HEAD
969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f
$ git -C ../WowAddonStandards ls-remote origin refs/heads/master
969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f	refs/heads/master
$ head -1 ../WowAddonStandards/standards/STANDARDS.md
# Ka0s WoW Addon Standard (v2.127.0, 2026-12-07)
```

## E-TESTS — headless suite, lint, seeds

```
$ KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua
…
521 passed, 0 failed, 1 skipped, 522 total            (exit 0)
  SKIP  diagnostics contract: an addon that opts out lands the report and leaves logging off — this addon
        keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on;
        the case above holds it

$ KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua --list > <scratch>/list.md
$ diff <(tr -d '\r' < <scratch>/list.md) <(tr -d '\r' < docs/test-cases.md)    # (empty: SAME)

$ ~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 105 files             (exit 0)

$ python3 -m pytest -q tools/seeds -p no:cacheprovider
12 passed in 0.35s
```

`README.md:6` — `![Tests](https://img.shields.io/badge/Tests-521%2F521_passing-green)`, equal to the
inventory's Total. `tests/_kit/framework.lua:20` — `Kit.VERSION = 68`. Kit suites declared in
`tests/run.lua:307-314`: `test_eol`, `test_layout_cap`, `test_lizard_sighted`, `test_skin_values`,
`test_skin_switch`, `test_client_globals`, `test_toc_paths`, each `dir = "tests/_kit/"`.

## E-LINT — IS-30, the top-level ignore

`.luacheckrc:6` — `exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }`
`.luacheckrc:7` — `ignore = { "212/self", "212/event" }`
`.luacheckrc:40-42` — `files["tests/"] = { globals = { "_G.IS_TEST", "_G.ItemSearchDB", "_G.ItemSearchPerfDB" }, }`

What the blanket suppresses: the same config with line 7 removed, written to the scratchpad, run with
`--config` over the same tree (scope: everything `luacheck .` reads, i.e. the tracked tree minus
`exclude_files`):

```
$ grep -v '^ignore = ' .luacheckrc > <scratch>/luacheckrc.noignore
$ ~/.claude/dev-copilot/bin/ka0s-bounded luacheck --config <scratch>/luacheckrc.noignore .
    core/Database.lua:16:12: (W212) unused argument self
    core/Database.lua:20:12: (W212) unused argument self
    core/ItemSearch.lua:108:15: (W212) unused argument self
    core/ItemSearch.lua:172:15: (W212) unused argument self
    core/ItemSearch.lua:193:15: (W212) unused argument self
Total: 5 warnings / 0 errors in 105 files
```

`lint.md:44` — "**MUST NOT** carry a top-level `ignore` at all (v2.127.0). **A top-level `ignore` is a
blanket whatever codes it names** …".

## E-CX — complexity, watch list (IS-23)

```
$ ~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
ItemSearch 0.1.0 — automated tests — 20261208-010431
  complexity  pass  — 0 warnings (fun rate 0.00), 21555 NLOC / 2809 funcs, avg NLOC 7.1, avg CCN 2.6 (max 15), avg tokens 95.7 (recorded, non-gating)
  verdict: green
  record:  newest bundle 20261128-015157 measured da73c74, 73 commit(s) behind HEAD — its figures describe a tree this one is no longer
```

Manifests (`python3` reading each `manifest.json`): `20261128-003221` release `0.1.0`, blindFiles 0,
crashedFiles 0; `20261128-015157` release `null`, blindFiles 0, crashedFiles 0. The release bundle's
`ANALYSIS.md:69-73` carries `## Preview and simulation data`, "**Answer:** Current", the files reviewed.

Watch list (`docs/automated-tests/RESULTS.md:96-100`): four rows *accepted*, one *peel next*
(`modules/ItemSearchTip.lua | 1390`). `git log --oneline -- docs/automated-tests/RESULTS.md` prints two
commits (`9bef859`, `91dd3a4`), so no *accepted* row has been carried by three runs.

Band drift, default census scope (tracked authored `.lua`, `libs/` and `tests/_kit/` excluded; 105 files):

```
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l | sort -n | tail -7
    969 tests/test_item_search_verdict.lua
   1025 core/RecipeReagentsForever.lua
   1106 modules/ItemSearchModel.lua
   1149 modules/ItemSearchWindow.lua
   1249 tests/test_item_search_window.lua
   1279 modules/ItemSearchTip.lua
   1392 tests/test_item_search_tip.lua
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | wc -l
105
```

None over 1500. `docs/ARCHITECTURE.md:254` — "Nothing is over the cap." `tests/test_item_search_tip.lua`
has no watch-list row.

## E-EOL — line endings

```
$ test -f .gitattributes && echo present                                    present
$ tr -d '\r' < .gitattributes | grep -n '^\* text=auto eol=\(crlf\|lf\)$'   26:* text=auto eol=crlf
$ tr -d '\r' < .gitattributes | grep -nE '^\*\.(sh|py) text eol=lf$'        36:*.sh text eol=lf
                                                                             37:*.py text eol=lf
$ tr -d '\r' < .gitattributes | grep -c ' binary$'                          20
$ wc -l < .gitattributes                                                    84
$ tr -d '\r' < .gitattributes | diff - <line-endings.md:164-247, the client-bound body>    (empty: IDENTICAL)
```

Working-tree census, scope the whole tracked set (519 files, `git ls-files | wc -l`), run as AUDIT
writes it in the agent brief (NUL-separated):

```
$ git ls-files -z | xargs -0 sh -c 'for p do … done' sh 2>/dev/null | tr -cd "\0" | wc -c
0
```

## E-PKG — packaging (IS-29)

`.pkgmeta:5-17` — the `ignore:` list: `.luacheckrc`, `.pkgmeta`, `.gitignore`, `.gitattributes`, `docs`,
`tests`, `tools`, `.pytest_cache`, `media/logos/*.png`, `media/logos/*.jpg`, `_dev`, `"*.bak"`.

```
$ bash -s <<'EOF'   # AUDIT.md's (a), (b), (c), verbatim
(a)
NOT IGNORED — CLAUDE.md
NOT IGNORED — DEPENDENCIES.md
(b)
(c)
EOF
```

`packaging.md:46` — "**MUST** ignore every root doc that is not for players — **`CLAUDE.md` and
`DEPENDENCIES.md`** (v2.127.0)". `ItemSearch.toc:15` — `# X-Curse-Project-ID: not published on CurseForge yet`.

Generators: `git ls-files '*.py' '*.sh' | grep -v -e '^libs/' -e '^tests/_kit/'` →
`tools/seeds/recipes.py`, `tools/seeds/seeds.py`, `tools/seeds/test_recipes.py` (all under `tools/`).
Root files tracked outside the folders: `.gitattributes .gitignore .luacheckrc .pkgmeta Bindings.xml
CLAUDE.md DEPENDENCIES.md ItemSearch.toc LICENSE README.md`.

## E-VENDOR, E-ICONS — the vendored library

`CLAUDE.md:46` — `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).`
`CLAUDE.md:47` — `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, dash, gi:help, info, lock, move, ph:arrow-fat-up, ph:arrows-down-up, ph:check-fat, ph:coins, ph:funnel, ph:gavel, ph:hourglass, ph:lock, ph:map-pin, ph:question, ph:trash, reset, settings, sort-down, sort-up, unlock, volume-high.`
`grep -n 'Bundles \[LibKa0s\]' README.md` — no hit.

```
$ git -C ../LibKa0s archive v1.124.1 LibKa0s testkit | tar -x -C <scratch>/lk
$ diff -r <scratch>/lk/LibKa0s libs/LibKa0s | wc -l                      5810
$ diff -r <scratch>/lk/LibKa0s libs/LibKa0s | grep -v '^Only in .*/media/icons' | grep -v media/sounds   (empty)
$ diff -r <scratch>/lk/LibKa0s libs/LibKa0s | grep media/sounds
Only in <scratch>/lk/LibKa0s/media/sounds: callout
$ diff -r <scratch>/lk/testkit tests/_kit                                 (empty, exit 0)
$ git -C ../LibKa0s describe --tags HEAD                                  v1.128.0-1-ge61a8c7c
```

`find libs/LibKa0s/media/icons -type f`: the 28 declared `.tga` files plus `CREDITS.txt`,
`LICENSE-open-iconic.txt`, `phosphor/LICENSE-phosphor.txt`, `game-icons/LICENSE-game-icons.txt`,
`game-icons/AUTHORS.txt`; no `Only in libs/…` line in the diff, so nothing addon-only. Names the addon
passes (`Icon("…")`, `icon = "…"`, `mark = "…"` over `core modules settings`, CR stripped):
`confirm dash gi:help info lock move ph:arrow-fat-up ph:arrows-down-up ph:check-fat ph:coins ph:funnel
ph:gavel ph:hourglass ph:lock ph:question ph:trash reset`, every one declared.

## E-REVENDOR

AUDIT.md's walk, verbatim, horizon `2026-11-28`:

```
vendored: v1.119.0 v1.120.0 v1.124.0 v1.124.1
recorded: v1.119.0 v1.120.0 v1.124.0 v1.124.1
unrecorded: (none; grep exit 1)
```

Bundles: `2026-11-28-v1.120.0`, `2026-12-01-v1.119.0-v1.119.0` (line 1 `Delta: LibKa0s v1.119.0 -> v1.119.0
(span: v1.119.0)`, a back-fill), `2026-12-01-v1.124.0`, `2026-12-02-v1.124.1`.

## E-REGISTER, E-R1 — the register (IS-32)

`docs/ARCHITECTURE.md:229` — `| Rule | What differs | Why | Decided | Re-check trigger |`
`:231` — R-1, `launcher-§6, *No default key* and *Labels*`; trigger "A smoke report of the key taking a
bound key, or the standard ruling on runtime default keys".
`:232` — R-2, `options-ui-§16, skinning-§6 and skinning-§9`; trigger "The standard adding a size-only
font shape for text drawn in another frame's face (… asked upstream as WowAddonStandards#24) …".
`:233` — R-3, `skinning-§7 (anti-patterns #107)`; trigger "The standard ruling on reversible size-only
touches of a shared frame (WowAddonStandards#25) …".

```
$ gh issue view 24 -R tusharsaxena/WowAddonStandards --json state,title
CLOSED options-ui-§16: name a size-only font row for text drawn in another frame's face
$ gh issue view 25 -R tusharsaxena/WowAddonStandards --json state,title
CLOSED anti-patterns #107: does a reversible, size-only resize of GameTooltip lines count as "restyled"?
$ git -C ../WowAddonStandards log --oneline -1 -- standards/standards/launcher.md
1ccd401 STD-02: v2.113.0: rules for LibKa0s v1.105.0's surfaces, owed at adoption
```

`options-ui.md:468` — "**A size-only font row, for text drawn in a host frame's face (v2.124.0).** … A
register row ratifying such a row as a deviation from the bullet above retires at the addon's next
audit." `skinning.md:121` — "A reversible, size-only resize of those lines, through the addon's own
font objects and restored on clear and hide, is not a restyle (anti-pattern #107, options-ui-§16's
size-only font row)."

## E-ISSUES

```
$ gh issue list --state all --limit 200 --json number,title,state,labels
8  OPEN    enhancement,state:triaged,severity:low     Adopt LibKa0s-Recipes-1.0 in place of the local recipe and gather-node tables
7  OPEN    enhancement,state:untriaged,severity:medium Tooltip: an icon selector like Quick Comms' for the tooltip's icons
6  CLOSED  enhancement,state:done,severity:low        Verdict host: register events from lib.EventsFor instead of the hand-kept EVENTS list
5  CLOSED  state:done,severity:medium                 Run the owed in-game smoke checks IS-1..IS-18 on a WoW Forever client
4  CLOSED  enhancement,state:done,severity:low        Tooltip: lines cache for a held item, after an in-client /is perf tooltipBlock capture (review F-003)
3  CLOSED  enhancement,state:done,severity:low        Rename the remaining Drop Watcher-era dw-prefixed private fields (audit IS-16)
2  CLOSED  enhancement,state:done,severity:low        Test mode: keep or rename the real creature names in the canned sample data (audit IS-14)
1  OPEN    enhancement,state:triaged,severity:low     Item Search on Retail: find an equivalent data source
$ ls docs/pending      → No such file or directory
```

No `state:will-not-do`, so no decline lacks a register row. No `[status]` prefix.

## E-TIMERS — IS-26 and IS-26.1

Scope: the TOC-derived load list (59 authored `.lua`, `libs/` excluded), the runtime scope.

```
$ loadlist | xargs grep -nE 'C_Timer\.(After|NewTimer|NewTicker)|ScheduleTimer|ScheduleRepeatingTimer|SetScript\("OnUpdate"'
modules/ItemSearch.lua:128:    C_Timer.After(0, function()
modules/ItemSearch.lua:130:        C_Timer.After(0, function() FDB.SearchItems("zz", 1) end)
modules/ItemSearch.lua:151:        if full.asked then C_Timer.After(0, IS.TryFull) end
modules/ItemSearch.lua:244:        C_Timer.After(0, deferredLoad)
modules/ItemSearchLearn.lua:90:    pending.timer = C_Timer.NewTimer(C.ITEM_SEARCH.LEARN_DELAY, function()
modules/ItemSearchPrices.lua:185:    pending = C_Timer.NewTimer(C.ITEM_SEARCH.PRICE_DEBOUNCE, IP.Visit)
modules/ItemSearchVerdictPanel.lua:290:    C_Timer.After(C.ITEM_SEARCH.VERDICT.RETRY, function() repaint() end)
modules/ItemSearchVerdictPanel.lua:405:    C_Timer.After(P.THROTTLE, repaint)
modules/ItemSearchWindow.lua:931:    searchTimer = C_Timer.NewTimer(C.ITEM_SEARCH.DEBOUNCE, runSearch)
modules/ItemSearchWindow.lua:997:-- close, a stand-down) ends the chain: C_Timer.After cannot be canceled, so each step checks the
modules/ItemSearchWindow.lua:1005:    C_Timer.After(WIN.LOAD_RETRY, function()
settings/OptionsSetup.lua:49:    scheduleTimer = function(fn, delay) return NS.addon:ScheduleTimer(fn, delay) end,
```

Seven `C_Timer.After` sites (`:997` is a comment). The three `NewTimer` handles are canceled
(`modules/ItemSearchLearn.lua:119`, `modules/ItemSearchPrices.lua:195`, `modules/ItemSearchWindow.lua:1087`
inside `ISW.Close`, the window's `STAND_DOWN` step at `:1149`); AceTimer by `addon:CancelAllTimers()`
(`core/ItemSearch.lua:143`). `core/SkinSetup.lua` has no `C_Timer`, `NOTICE_RETRY` or
`MaybeShowSkinNotice` (grep empty).

`slash-commands.md:216` — "**The one-shot `C_Timer.After` retry is the shape that breaks this most
often** (v2.127.0): `C_Timer.After` returns no handle, so a callback armed through it cannot be canceled
and wakes after a stand-down whatever the addon does. A callback that can fire after a stand-down
**MUST** be armed on a cancelable timer …".

The conformance suite's timer steps: `tests/test_disabled.lua:67` — `NS.addon:ScheduleTimer(function() end, 5)`;
`:69` — `local T_on, F_on = #M.__timers(), shownTop()`; `:85-91` — step 4 arms the same synthetic
`ScheduleTimer`, disables, and asserts `#M.__timers() == 0`. No addon timer is armed before the
disable in either step.

## E-FULL — IS-27

- `modules/ItemSearch.lua:34-35` — "… The tooltip never / asks for it (its perf ceilings)."
- `:151` — `if full.asked then C_Timer.After(0, IS.TryFull) end` (inside `IS.TryLoad`, after a load succeeds)
- `:187` — `if not full.asked or IS.FullPolicy() ~= "window" or not (load.done and load.ok) then return false end`
- `:197` — `local ok, reason = FDB.LoadFull()`
- `:206-209` — `function IS.WantFull()` / `full.asked = true` / `return IS.TryFull()`
- `:240` — `if not IS.Wanted() or (NS.IsTestMode and NS.IsTestMode()) then return false end` (in `IS.Ask`)
- `:244` — `C_Timer.After(0, deferredLoad)` (the hover's `IS.Ask(true)`, `modules/ItemSearchTip.lua:1210`)
- `:429-432` — the `STAND_DOWN` step clears `load.waitCombat`, `load.deferred`, `full.waitCombat`; never `full.asked`.
- `modules/ItemSearchWindow.lua:1024` and `:1077` — `IS.WantFull()` before `IS.Ask()` in `ShowItem` and `Open`.
- `core/ItemSearch.lua:96-98` — test mode on: `openedForTest = not NS.Window.IsShown()` / `if openedForTest then NS.Window.Show() end`.
- `core/SkinSetup.lua:228` — the picker preview's `enter = function() if not NS.IsTestMode() then NS.ToggleTestMode() end end`.
- `README.md:40` — "ForeverDB (Full), if installed, loads the first time you open the window in a session, never in combat (it is large, some 80 MB …)".
- `clients.md:191` — "A tooltip hover, a bag update, a login path, a file load and any other event handler **MUST NOT** call `LoadFull()` …".

By reading; no suite case exercises *open in test mode, leave test mode, hover*.

## E-HOOK10 — IS-28 and the hook census

Hook census, scope `core modules settings`: every `HookScript` hit is on an addon- or library-built frame
(`core/WidgetsSetup.lua:111-114`, `modules/Chrome.lua:93-96,159-160,313-314`,
`modules/ItemSearchGrid.lua:270-271,305-308,486-487`, `modules/ItemSearchWindow.lua:384,604`); no
`hooksecurefunc`. The tooltip hook is `modules/ItemSearchTip.lua:1265` — `installed = TipBlock.HookType("Item", postCall)`,
unhooked at `:1274` in the `STAND_DOWN` step (`:1272`).

The chat path:

- `modules/ItemSearchGrid.lua:100` — `return Compat.LinkInChat(link) == true` (in `ISG.LinkItem`, `:92`).
- `core/Compat.lua:140-143` — `local util = ChatFrameUtil and ChatFrameUtil.OpenChat` / `local open = util or ChatFrame_OpenChat` / `if type(open) == "function" then` / `open(link)`.
- `wow-ui-source@440c243e015489ff216f2f57a92530ee10643c2d` (`live`, read 2026-12-08):
  `Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:448` — `function ChatFrameUtil.OpenChat(text, chatFrame, desiredCursorPosition)`;
  `:489` — `ChatFrameUtil.ActivateChat(editBox);`; `:490` — `editBox.desiredCursorPosition = desiredCursorPosition;`;
  `:493` — `editBox.text = text;`; `:494` — `editBox.setText = 1;`. `live` is Retail; WoW Forever draws
  Retail's UI, but its own export was not available to this run.

Chat sent as the player: `grep -rnE 'SendChatMessage|macrotext' --include='*.lua' core modules settings` — no hit.

## E-PROBES — IS-31

- `documentation.md:299` — "`docs/forever-probes.md` | the roster's **Clients** value includes **Forever** **and** the addon carries at least one **unanswered** WoW Forever probe …".
- `ls docs/forever-probes.md` — absent; `grep -n forever-probes docs/ARCHITECTURE.md` — no hit.
- `docs/forever-quirks.md:322-324` — "None measured yet. … three of the readings they rest on are open probes, / not findings, until someone measures them in game:"; `:328` — "it. *Measured:* not yet." (deposits); `:330` — "node's skill (smoke IS-16). *Measured:* not yet."; `:334` — "the Retail behavior of an out-of-combat `LoadAddOn` (smoke IS-4). *Measured:* not yet."
- `docs/smoke-tests.md:95` — "**IS-4. Nothing at login; the first use loads it, and a first use in combat waits (clients-§11).**"; `:98` — "item → no block and no Lua error or `ADDON_ACTION_BLOCKED`; …"; `:101` — "… Result: pass (owner sign-off 2026-11-28, ItemSearch#5)".
- Vendored block: `docs/forever-quirks.md:10` — `<!-- BEGIN VENDORED: forever quirks catalog v2.127.0 (source: WowAddonStandards) -->`; lines 11-317 (CR stripped) diff empty against `standards/standards/forever-quirks.md` (307 lines each); `:318` — `<!-- END VENDORED -->`.

## E-SUPERPOWERS — IS-33

```
$ git ls-files docs/superpowers
docs/superpowers/plans/2026-11-28-second-pass-fixes.md
docs/superpowers/plans/2026-11-28-tooltip-polish.md
docs/superpowers/plans/2026-11-29-settings-reorg.md
$ git log --since='2026-11-28 23:59' --name-status --format='%h %ad' --date=short -- docs/superpowers | grep -E '^[AMR]' | sort -u
A	docs/superpowers/plans/2026-11-29-settings-reorg.md
```

## E-DOCS, E-SPELL

Live docs (tracked `.md`, frozen stores excluded: `docs/audits`, `docs/reviews`, `docs/revendor`,
`docs/superpowers`, `docs/seed-research`, `docs/automated-tests/<run>`, `docs/perf-analysis/<run>`):
25 files, `libs/` and `tests/_kit/` READMEs among them.

```
$ <live docs> | xargs grep -nE '[A-Za-z_/]+\.(lua|toc|xml|md|py):[0-9]+' | wc -l
0
$ <live docs> | xargs grep -niwE 'colour|grey|behaviour|centre|cancelled|organis(e|ed|ation)|reorganis(e|ation)|…'   (no hit)
$ git ls-files core modules settings locales | xargs grep -niwE 'colour|grey|behaviour|centre|cancelled|reorganis(e|ation)'   (no hit)
$ git ls-files docs/superpowers docs/revendor | xargs grep -nioE '\b(colour|grey|behaviour|centre|cancelled|reorganis[a-z]*|organis[a-z]*)\b'
docs/revendor/2026-12-01-v1.124.0/03_DECISIONS.md:54:behaviour
docs/revendor/2026-12-01-v1.124.0/04_EXECUTION_PLAN.md:11:behaviour
docs/superpowers/plans/2026-11-29-settings-reorg.md:1:reorganisation
docs/superpowers/plans/2026-11-29-settings-reorg.md:3:reorganise
```

Map coverage: the 20 `.md` under `docs/` outside the frozen stores each have one row in the four
tables (`docs/ARCHITECTURE.md:174-226`); every row names an existing file. Hub sections by line:
Overview 6-39, Module Map 40-72, Settings Schema 73-97, Message Bus 98-107, Slash Commands 108-115,
Event Subscriptions 116-140, Taint Notes 141-153, Known Limitations 154-173, Documentation map 174-226,
Documented deviations 227-257.

## E-BUS, E-GLYPH, E-VOCAB, E-LOGO, E-MISC

```
$ grep -rnE '(Send|Register)Message\("Ka0s_' --include='*.lua' . | grep -v -e '/libs/' -e '/tests/_kit/'    (no hit)
$ grep -rnoE '"Ka0s_[A-Za-z]+_[A-Za-z0-9_]+"' --include='*.lua' . | grep -v -e '/libs/' -e '/tests/_kit/'
./core/Bus.lua:58:"Ka0s_ItemSearch_TestModeChanged"
./core/Bus.lua:61:"Ka0s_ItemSearch_GearChanged"
./tests/test_bus.lua:7:"Ka0s_ItemSearch_TestModeChanged"
$ grep -rnE 'WOW_PROJECT_|GetBuildInfo' --include='*.lua' core modules settings
core/CompatSearch.lua:270: (comment) / :274 / :275  local version, build = GetBuildInfo()
$ grep -rn 'SetFrameStrata("' --include='*.lua' core modules settings                        (no hit)
$ grep -rnE 'SetFrameLevel\([0-9]' --include='*.lua' core modules settings                    (no hit)
$ grep -rn 'MakeCloseButton(' --include='*.lua' . | grep -v '/libs/' | grep -v '/tests/'
./core/CoreSetup.lua:99:    return lib.MakeCloseButton(parent, onClick, addonName)
./modules/ItemSearchWindow.lua:313:        local close = NS.MakeCloseButton(bar, function() ISW.Close() end)
$ grep -rn 'DevTools_Dump' --include='*.lua' core modules settings                           (no hit)
$ grep -rnE 'SetOwner\(' --include='*.lua' core modules settings
modules/Chrome.lua:67 / modules/ItemSearchGrid.lua:76 / modules/TestMode.lua:136 / modules/ItemSearchWaypoint.lua:130 — all "ANCHOR_NONE"
$ grep -rnP '[^\x00-\x7F]' --include='*.lua' core modules settings locales   (string literals only)
  · – — × …  (e.g. modules/ItemSearchCells.lua:54 local DASH = "–"; modules/ItemSearchView.lua:102 "ForeverDB: loading…")
$ grep -rnE '\((in px|in seconds|sec|s)\)' settings core modules locales     (code hits only: num(s.id), Debug "(s)" plurals; no label)
$ grep -rnE '"[^"]*\bMax [a-z]' / 'label *= *"[^"]*[Aa]lpha' / '(group|subgroup|label) *= *"[^"]* & '   (no hit)
$ grep -rnE '\-> |›|▸|General > Master' settings core modules locales --include='*.lua'   (comments only)
$ python3 -c "<read 18-byte TGA header>" media/logos/itemsearch.logo.128.tga
type 2 w 128 h 128 bpp 32
```

`locales/enUS.lua:88` — `L["Auction house cut (%)"] = true`; `:89` — `L["Auction must beat vendor by (%)"] = true`.
`settings/ItemSearchRows.lua:319` — `label = L["Bar color"], startsLine = true, validate = M.isColor, classColorSource = "player",`;
`:321` — `M.bool("window.barClassColor", W.barClassColor, L["Use class color"],`.
`modules/ItemSearchWindow.lua:164` — `local r, g, b, a = NS.FollowColor(stored, o.barClassColor, "player", o.barFromSkin, NS.SkinColor, "text.accent")`.
`options-ui.md:495` — "… the intent **MUST** be declared on the row (`classColorSource = "player" | "unit"`) …".

## E-DISABLED — the stand-down and the conformance suite

Load-list census (59 files):

```
$ loadlist | xargs grep -nE 'Register(Unit)?Event|RegisterMessage|RegisterBucketEvent'
core/CoreSetup.lua:43-56   (the degraded SafeRegister twins)
core/ItemSearch.lua:130:        NS.SafeRegisterEvent(addon, event, method, NS.rejectedEvents)
modules/ItemSearchVerdictPanel.lua:423:    target:RegisterMessage(NS.MSG.GEAR_CHANGED, …)
modules/TestMode.lua:185:    TMODE.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, …)
$ loadlist | xargs grep -nE 'RegisterCallback|EventRegistry|AddTooltipPostCall|HookType|UnhookType|hooksecurefunc'
core/ItemSearch.lua:176, :180, :184   db.RegisterCallback(addon, "OnProfileChanged" | "OnProfileCopied" | "OnProfileReset", …)
modules/ItemSearchTip.lua:1265, :1266, :1274, :1278   TipBlock.HookType / UnhookType
```

`core/ItemSearch.lua:136-145` — `NS.StandDown`: `runAll(NS.STAND_DOWN)`, `NS.Window.StandDown()`,
`NS.HideSkinPicker()`, `addon:UnregisterAllEvents()` (`:142`), `addon:CancelAllTimers()` (`:143`),
`NS.BusStandDown()` (`:144`). `core/Bus.lua:28-29` — `t:UnregisterAllEvents()` / `t:UnregisterAllMessages()`.
`core/LifecycleSetup.lua:64-73` — `NS.HOLD_DISABLED = lib.HOLD_DISABLED`, `NS.HOLD_PERF = lib.HOLD_PERF`,
`NS.Lifecycle = lib:New({ … standDown, standUp, print, debug … })`.

`tests/test_disabled.lua` against slash-commands-§7's ten steps:

| Step | Line | What asserts it |
|---|---|---|
| 1 baseline | `:63-74` | `assertTrue(#R_on > 0, …)` `:65`; `T_on` from a synthetic timer `:67-70` (IS-26.1) |
| 2 disable through the seam | `:47`, `:76-83` | `local function disable() NS.SetByPath("enabled", false) end` |
| 3 registration set empty | `:76-83` | `assertEqual(#regSet(), 0, …)`; `-- red under:` at `:77` |
| 4 no timer | `:85-91` | synthetic timer only (IS-26.1) |
| 5 frames hidden | `:93-110` | every `F_on` frame `__shown` false; `Show` refused |
| 6 unconditional fires | `:112-145` | `PLAYER_REGEN_DISABLED` by name `:123`; `-- red under:` `:124`; `reached >= 1` per event `:137-138` |
| 7 slash surface | `:146-218` | the live list incl. `perf`, `get`, `set`, `list`, `reset`, `resetall`; the perf-hold line `:192-200` |
| 8 launcher and key | `:219-279` | `OnClick(nil, "LeftButton")` `:228`, `"RightButton"` `:236`, the binding buttons disabled `:259` and under the perf hold `:266-278` |
| 9 re-enable | `:281-297` | `-- red under:` an `NS.StandUp` that skips `ApplySettings` `:288` |
| 10 the latch | `:299-308` | `-- red under:` `:300`; `lifecycle = NS.Lifecycle, perfHold = NS.HOLD_PERF` `:304` |

The tooltip block's unhook is pinned outside this file: `tests/test_item_search_tip_block.lua:182` —
`test("tip block: a stand-down takes the block down at once and unhooks it; a stand-up hooks it again", …)`;
`:193` — `assertEqual(#(TBL.__hooks.Item or {}), 0, "unhooked: a stood-down addon runs nothing on a hover")`.

## E-SLASH, E-LAUNCHER, E-DEBUG

`settings/Slash.lua:31` — `NS.COMMANDS = {`; 21 rows to `:64` (`{"version", …}`), closing `:65`.
`:34` — `{"skin", …}` after `config`; `:44` — `{"enable", L["Turn the addon on"], function() setAndEcho("enabled", true) end},`;
`:45-46` — `disable` → `setAndEcho("enabled", false)`; `:60` — `{"diagnostics", …}`; `:134` — `debug = function(tag, message) NS.Debug(tag, "%s", message) end,`.
`grep -rnI 'probe' --include='*.lua' core modules settings` — comment and helper hits only
(`core/CoreSetup.lua:18-19` `probeConcat`; `core/CompatSearch.lua:16,191-192,411` comments); no verb.
`core/LauncherSetup.lua:45` — `NS.Launcher = lib:New({`; `:48` — `label   = NS.Constants.BRAND,`; `:53-60` — the
four entries' accessor and toggle pairs; `:65-66` — `debug`, `debugAtEnable`.
`Bindings.xml:3` — `<Binding name="CLICK ItemSearchToggleWindow:LeftButton" category="BINDING_HEADER_ITEMSEARCH"/>`;
`:5` — `<Binding name="CLICK ItemSearchKey:LeftButton" category="BINDING_HEADER_ITEMSEARCH"/>`.
`grep -rniE '"(diag|dump|dx)"' settings core modules` — `modules/Diagnostics.lua:6` `local TAG = "Diag"` (a debug tag, not an alias).
`grep -n 'SetEnabled' settings/*.lua core/*.lua modules/*.lua` — only the DebugLog stub (`core/DebugLogSetup.lua:11,39,73`).
