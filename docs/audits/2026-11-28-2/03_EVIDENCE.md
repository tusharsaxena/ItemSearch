# 03 — Evidence: Ka0s Item Search (2026-11-28, second run)

Tree `a08a514`, clean. Every `file:line` below was re-read in this run, after the findings were written,
and is quoted beside its citation. Every count has its command, its output and its scope. Line numbers
count `\n` in the working tree (the files are CRLF; `grep -n` and `sed -n` agree).

## Standard source

```
git -C ../WowAddonStandards rev-parse HEAD                      -> b83f039c41ec2bf0a97e4974d0a08eb925d6ea58
git -C ../WowAddonStandards ls-remote origin refs/heads/master  -> 1647801c32cddbd8585b358d243d977cda8590b2
```

They differ, so the sibling is not provably current; the run used a network fetch (`curl -fsSL
--connect-timeout 10 --max-time 30 --retry 3`) of `AUDIT.md`, `standards/STANDARDS.md`,
`standards/ADDONS.md` and the 32 section files the Sections list links (all 32 fetched, none failed).
`STANDARDS.md:1`: `# Ka0s WoW Addon Standard (v2.122.0, 2026-11-28)`.

## Gates

**E-TESTS.** `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` → exit 0,
last line `485 passed, 0 failed, 1 skipped, 486 total`. The one skip:
`SKIP  diagnostics contract: an addon that opts out lands the report and leaves logging off — this addon
keeps the default (Kit.diagnostics.enablesLogging is not false)…`. Vendor sync:
`PASS  libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles`,
`PASS  tests/_kit is the test kit that shipped with that release`,
`PASS  the automated-test runner is recorded executable (100755)`.

**E-INVENTORY.** `… lua tests/run.lua --list` (bounded, exit 0), CR-stripped, `diff` against
`docs/test-cases.md` → identical. Its Totals: `| Skipped | 1 |`, `| **Total** | **485** |`.
`README.md:6`: `![Tests](https://img.shields.io/badge/Tests-485%2F485_passing-green)`.

**E-LINT.** `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` → `Total: 0 warnings / 0 errors in 103 files`,
exit 0. Scope: `.luacheckrc:6`
`exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }`; of the
test tree only `tests/_kit/` is excluded. `ignore = { "212/self", "212/event" }` (`:7`). The harness global is in
`files["tests/"]` (`:40`).

**E-SEEDS.** `python3 -m pytest -q -p no:cacheprovider tools/seeds` → `12 passed in 0.30s`.

**E-COMPLEXITY.** `~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle`
(verbatim from AUDIT.md step 6), exit 0:

```
complexity  pass  — 0 warnings (fun rate 0.00), 20865 NLOC / 2715 funcs, avg NLOC 7.0, avg CCN 2.6 (max 15), avg tokens 96.4 (recorded, non-gating)
verdict: green
record:  newest bundle 20261128-015157 measured da73c74, 40 commit(s) behind HEAD — its figures describe a tree this one is no longer
```

Newest bundle's `manifest.json`: `"blindFiles": 0`, `"crashedFiles": 0`, `"release": null`. The older
`20261128-003221` carries `"release": "0.1.0"`; its `ANALYSIS.md:69` holds `## Preview and simulation data`
with `**Answer:** Current`. `git tag` prints nothing. Kit: `tests/_kit/framework.lua:20` `Kit.VERSION = 67`;
`test_lizard_sighted` declared (`tests/run.lua:308`).

## IS-17 — text sizes without the Font block

- `settings/ItemSearchRows.lua:144` — `M.slider("tooltip.labelSize", T.labelSize, F.MIN, F.MAX, 1, L["Item Search label"],`
- `settings/ItemSearchRows.lua:146` — `M.slider("tooltip.headingSize", T.headingSize, F.MIN, F.MAX, 1, L["Section headings"],`
- `settings/ItemSearchRows.lua:149` — `M.slider("tooltip.bodySize", T.bodySize, F.MIN, F.MAX, 1, L["Rows and reasons"],`
- Rule, `options-ui-§16`: "Wherever an addon lets the player set a font for an element, the setting carries at
  least the Font block's six rows: face, size, color with its class-color companion (§17), flags and shadow."
- **E-R2**, `docs/ARCHITECTURE.md:218`: the row opens "The verdict badge's font is set by two plain rows on the
  Item tooltip tab's Badge group, Font size (`tooltip.badgeSize` …) and Font flags (`tooltip.badgeFlags` …)". It
  names no `tooltip.labelSize`, `headingSize` or `bodySize`.

## IS-18 — Bar color has no class-color companion

- `settings/ItemSearchRows.lua:287` — `M.add(M.with(bars, { path = "window.barColor", type = "color", default = W.barColor,`
- `settings/ItemSearchRows.lua:290` — `M.bool("window.barFromSkin", W.barFromSkin, L["Use the skin's color"],`
- `grep -n 'classColor' settings/*.lua` → no hit in the addon's settings files (the arrow's composed rows are the
  library's).
- Resolver: `modules/ItemSearchWindow.lua:157-164`, `local function barColor(o)`: skin's `text.accent` while
  `barFromSkin`, else the stored swatch; no class rung.
- First run: `docs/audits/2026-11-28/01_CURRENT_STATE.md:65-66` — "One color row of the addon's own
  (`window.barColor`) with a *Use the skin's color* companion" (snapshotted, not graded).

## IS-19 — location strings use `›`

```
grep -rn '›' --include='*.lua' core modules settings locales | grep -vE '^\S+:[0-9]+:\s*--'
```

Scope: the addon's shipped Lua (`core`, `modules`, `settings`, `locales`); comments dropped. Output, 4 hits:

- `modules/ItemSearchVerdictTips.lua:227` — `lines[#lines + 1] = L["Auction when this beats the vendor price by over %d%%. Settings › Item Search › Item tooltip › Auction prices changes these."]`
- `modules/ItemSearchWaypoint.lua:160` — `or L["Open Settings › Item Search › Waypoints, where the arrow's look, text and position are set."],`
- `locales/enUS.lua:93` and `locales/enUS.lua:354` — the two keys.

Rule, `options-ui-§21`: "Location strings (MUST). '<Page> > <Tab>[ > <Subsection>]', with ASCII ' > ' (never '->' or a
triangle glyph)".

## IS-20 — bare `%` units

- `settings/ItemSearchRows.lua:129` — `M.slider("auction.cut", AD.cut, 0, A.CUT_MAX, 1, L["Auction house cut %"],`
- `settings/ItemSearchRows.lua:132` — `M.slider("auction.margin", AD.margin, 0, A.MARGIN_MAX, 1, L["Auction must beat vendor by %"],`
- `locales/enUS.lua:88` — `L["Auction house cut %"] = true`; `:89` — `L["Auction must beat vendor by %"] = true`.
- Rule, `options-ui-§21`: "Units (MUST). Pixels are '(px)'. Time is '(seconds)' … Otherwise '(%)' …".

## IS-21 — testing.md's stale vendor-sync sentence

- `docs/testing.md:46-49` — "`test_vendor_sync` (testing-§11, delegating to the kit; its two cases are a declared
  skip, never a pass, while `../LibKa0s` cannot resolve the tag CLAUDE.md's provenance line names, kit revision 67,
  so before v1.120.0 is cut a run reads 470 passed and 3 skipped against the inventory's 472)".
- Against E-TESTS: both cases pass and the run reads 485 / 1 / 486. `git -C ../LibKa0s tag -l 'v1.12*'` →
  `v1.12.0`, `v1.120.0`.

## IS-22 — the v1.120.0 re-vendor has no bundle (E-REVENDOR)

```
git log --format='%h %ad %s' --date=iso -- libs/LibKa0s tests/_kit  (tag read from CLAUDE.md at each commit)
c4e6768 v1.120.0 2026-11-28 14:12:50 +0530 I1: re-vendor LibKa0s v1.120.0
d6e0364 v1.119.0 2026-11-28 05:44:32 +0530 IS-F1: re-vendor LibKa0s branch HEAD
2d18b9a v1.119.0 2026-11-28 01:18:26 +0530 IS-C3.1: Item Search's code, the verdict seam and the model's suites
58e7d55 v1.119.0 2026-11-28 00:32:05 +0530 IS-C2: scaffold Ka0s Item Search (NEW_ADDON steps 1-5, 6a; Forever-only)
ls docs/revendor   -> ls: cannot access 'docs/revendor': No such file or directory
```

Scope: every commit touching either payload, whole history (the repo's first commit is `c29ba91`, the same day).
Vendored tags: v1.119.0, v1.120.0. Recorded tags: none. Vendored at birth (`58e7d55`): v1.119.0, not a
re-vendor. Unrecorded re-vendored tags: **1** (v1.120.0). No row in `## Documented deviations`
(`docs/ARCHITECTURE.md:213-218`) names the store.

## IS-23 — the record is behind the tree

- E-COMPLEXITY's `record:` line (40 commits behind).
- `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l | awk '$1>=1000'` (scope: `layout-§1`'s
  denominator, tests included, vendored excluded):
  `1025 core/RecipeReagentsForever.lua`, `1106 modules/ItemSearchModel.lua`, `1113 tests/test_item_search_window.lua`,
  `1130 modules/ItemSearchWindow.lua`, `1318 tests/test_item_search_tip.lua`, `1342 modules/ItemSearchTip.lua`.
- `docs/automated-tests/RESULTS.md`'s band table lists five files; `tests/test_item_search_tip.lua` is not among them,
  and `modules/ItemSearchTip.lua` reads `1390 | peel next — the badge pill …`.
- Watch list dispositions: four *accepted*, one *peel next*; `git log --oneline -- docs/automated-tests/RESULTS.md`
  shows two runs (`9bef859`, `91dd3a4`), so no entry has three consecutive release runs (anti-pattern #53 not met).

## IS-24 — the landing heading

- `settings/General.lua:16` — `heading = L["Slash Commands"],`
- `options-ui-§5` (fetched `options-ui.md:115`): "a **"Slash Commands"** section heading"; its example (`:125`)
  `heading = NS.L["Slash Commands"],`. `options-ui-§21`: "Case (MUST). Sentence case for … subsection and grid
  headings …".

## IS-25 — the unfiled kit issue

- `docs/testing.md:53-60` — "**A kit limit, owed upstream (LibKa0s testkit).** `T.keybindThroughTab` presses the key
  into the mock the framework exposed … No LibKa0s issue is filed for it yet."

## Register and issues

**E-R1.** `docs/ARCHITECTURE.md:217` — `| launcher-§6, *No default key* and *Labels* | The Item Search key's binding
(`CLICK ItemSearchKey:LeftButton`, Bindings.xml's second row) gets a default key at run time: Ctrl-Alt-S …| 2026-11-27 |
A smoke report of the key taking a bound key, or the standard ruling on runtime default keys |`. Its evidence ids
resolve: `tests/test_item_search_key.lua` exists; smoke IS-2 is in `docs/smoke-tests.md` and was signed off
(`a08a514`, ItemSearch#5, closed `state:done`). The key-editor grep:

```
grep -rnE 'Create\("Keybinding"\)|SetBinding\(|SaveBindings|KeybindListener' --include='*.lua' . | grep -vE '^(\./)?(libs|tests)/'
core/CompatSearch.lua:627: (a doc comment)
core/CompatSearch.lua:632:    if not (type(SetBinding) == "function" and type(SaveBindings) == "function"
core/CompatSearch.lua:636:    if not SetBinding(key, command) then return false end
core/CompatSearch.lua:637:    SaveBindings(GetCurrentBindingSet())
```

The one caller is `IK.TryDefaultKey` (`modules/ItemSearchKey.lua:100`), which refuses in combat (`:104`).

**E-ISSUES.** `gh issue list --state all --limit 200 --json number,title,state,labels,url`:

```
6 CLOSED ['enhancement','state:done','severity:low']  Verdict host: register events from lib.EventsFor …
5 CLOSED ['state:done','severity:medium']             Run the owed in-game smoke checks IS-1..IS-18 …
4 CLOSED ['enhancement','state:done','severity:low']  Tooltip: lines cache for a held item …
3 CLOSED ['enhancement','state:done','severity:low']  Rename the remaining Drop Watcher-era dw-prefixed private fields (audit IS-16)
2 CLOSED ['enhancement','state:done','severity:low']  Test mode: keep or rename the real creature names … (audit IS-14)
1 OPEN   ['enhancement','state:triaged','severity:low'] Item Search on Retail: find an equivalent data source
```

No `state:will-not-do`; no `[status]` prefix; `ls docs/pending` → no such directory.

## Compliance evidence

**E-VENDOR.** `git -C ../LibKa0s archive v1.120.0 LibKa0s testkit | tar -x` into scratch, then
`diff -r <scratch>/LibKa0s libs/LibKa0s` → exit 1 with 5810 lines: 5809 `Only in <scratch>/LibKa0s/media/icons…`
and `Only in <scratch>/LibKa0s/media/sounds: callout`; no `differ`, no `Only in libs/…`.
`diff -r <scratch>/testkit tests/_kit` → exit 0, empty. `find libs/LibKa0s/media/icons -type f` → 33 files: the 28
declared icons (`CLAUDE.md:47`), `CREDITS.txt`, `LICENSE-open-iconic.txt`, `phosphor/LICENSE-phosphor.txt`,
`game-icons/LICENSE-game-icons.txt`, `game-icons/AUTHORS.txt`. `ls libs/LibKa0s/media/sounds` → empty; no sounds line.
`CLAUDE.md:46` — `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.120.0 (MIT).`;
`grep -n 'Bundles \[LibKa0s\]' README.md` → nothing.

**E-EOL.** CR-stripped copy of `.gitattributes`: `:26` `* text=auto eol=crlf`; `:36` `*.sh text eol=lf`;
`:37` `*.py text eol=lf`; `grep -c ' binary$'` → 20; `wc -l` → 84. `head -n 84` diffed against
`line-endings-§5`'s client-bound body (fetched `line-endings.md:164-247`) → identical; `tail -n +85` → 0 lines.
The playbook's working-tree command (whole tracked set, no exclusions) → `0`. Kit: `PASS  eol: every tracked file
carries the terminator .gitattributes declares for it`.

**E-PKG.** The playbook's (a)/(b)/(c) loops over a CR-stripped `.pkgmeta`: (a) prints nothing; (b) prints only
`UNACCOUNTED — .git`; (c) prints nothing. `grep -n Bindings ItemSearch.toc .pkgmeta` → nothing.

**E-TGA.** `media/logos/itemsearch.logo.128.tga` header: `type 2 w 128 h 128 bpp 32`.

**E-CLIENTS.**

```
grep -rnE '_G\.ForeverDB|_G\[.ForeverDB.\]|(^|[^-A-Za-z0-9_"])ForeverDB *(\.[A-Za-z_]|\[)|LoadAddOn\(.ForeverDB' \
  --include='*.lua' --exclude-dir=libs --exclude-dir=tests .
```

Five hits, all `NS.ForeverDB.<member>` (the library adapter, the allowed shape): `modules/ItemSearch.lua:89,144,170`,
`modules/ItemSearchWindow.lua:862,865`, `settings/ItemSearchRows.lua:281`. None reads a `ForeverDB` global.
`modules/ItemSearch.lua:414` — `-- The login event loads nothing (clients-§11); it is the key's one-time default.`;
`:415` — `function NS.addon.OnItemSearchWorld()`. `ItemSearch.toc:10` names ForeverDB under `## OptionalDeps`.

**E-HOOK.** `wow-ui-source@ab5cb850a3f65e742959e379c4689353a2f4549f` (`live`, read 2026-11-28):
`Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:199` —
`function TooltipDataProcessor.AddTooltipPostCall(tooltipType, func)`;
`Interface/AddOns/Blizzard_GameTooltip/Mainline/GameTooltip.xml:31` — `<OnTooltipCleared>`. The addon's uses:
`core/CompatSearch.lua:358` — `tdp.AddTooltipPostCall(item, fn)`; `modules/ItemSearchTip.lua:1262` —
`tip:HookScript("OnHide", clearMark)`; `:1264` — `tip:HookScript("OnTooltipCleared", clearMark)`. Both are
presence-guarded at the call (`type(tdp.AddTooltipPostCall) == "function"`; `type(tip.HookScript) ~= "function"`), and
`live` is Retail: the Forever client's own export was not available to this run.

**E-DISABLED.** Load-list census (the TOC-derived list, 59 files, `libs/` excluded):

```
loadlist | xargs grep -nE 'Register(Unit)?Event|RegisterMessage|RegisterBucketEvent'   (comments dropped)
core/ItemSearch.lua:122:        NS.SafeRegisterEvent(addon, event, method, NS.rejectedEvents)
modules/ItemSearchVerdictPanel.lua:423:    target:RegisterMessage(NS.MSG.GEAR_CHANGED, …)
modules/TestMode.lua:182:    TMODE.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, …)
(+ the CoreSetup degraded twins, core/CoreSetup.lua:37-74)
```

Undone by `core/ItemSearch.lua:134` `addon:UnregisterAllEvents()`, `:135` `addon:CancelAllTimers()`, `:136`
`NS.BusStandDown()` (the two bus targets are tracked, `core/Bus.lua:28`). Cancellable timers canceled in
`STAND_DOWN` steps (`modules/ItemSearchLearn.lua:119`, `modules/ItemSearchPrices.lua:195`,
`modules/ItemSearchWindow.lua:1068`). The uncancellable `C_Timer.After` one-shots re-check on fire, e.g.
`modules/ItemSearchVerdictPanel.lua:393` — `if not (W and W.IsShown()) then return end`.
Suite, `tests/test_disabled.lua`: step 1 `:65` (`R_on` non-empty), `:70-71` (`T_on`, `F_on`); step 2 `:47`
(`NS.SetByPath("enabled", false)`); step 3 `:77` (red under), `:81`; step 4 `:89`; step 5 `:102-107`; step 6 `:123`
(`PLAYER_REGEN_DISABLED` by name), `:124` (red under), `:131-133`, `:137-138` (`__fireUnconditional` ≥ 1 per event);
step 7 `:156-201` (every `NS.COMMANDS` row, both diagnostics forms, the bare `/is`, the perf line); step 8 `:228-278`
(left, right with four checkboxes, both binding buttons disabled and under the perf hold); step 9 `:281-297`; step 10
`:300` (red under), `:303` `T.assertLatchHoldOrder`.

**E-STUBS.** `tests/test_surface_parity.lua` cases at `:8, 20, 25, 36, 40, 44, 48, 52, 58, 74, 78` (Core, DebugLog,
Options, Slash, Launcher, Lifecycle, Bus, Schema, Perf and Widgets, ForeverDB, Verdict) and `:93`, the real degraded load.
Env, Media, Pool, Skin, Tooltip, WaypointArrow and Compat have no parity case; Tooltip and WaypointArrow are guarded per
call, and the rest are covered by `:93`'s library-absent load completing.

**E-LANG.** `grep -rnoP '[^\x00-\x7F]+' --include='*.lua' core modules settings locales`, distinct characters in code
strings: `·`, `×`, `–`, `—`, `•`, `…`, `›`, all in `localization-§7`'s safe set; `§`, `─` and the one `−`
(`modules/ItemSearchCells.lua:810`) are in comments. The kit's glyph guard is called at `tests/test_item_search_tip.lua:564` and `:604` (`T.assertGlyphSafe`, the quest marks and the block); the window suites build their strings without it, which the SHOULD does not reach while the suite calls the guard at all.
