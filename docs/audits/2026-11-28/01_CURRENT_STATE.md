# 01 — Current state: Ka0s Item Search (2026-11-28)

First audit of this repository. Deviation prefix assigned: **`IS-`**.

## What was audited, and against what

| Item | Value |
|---|---|
| Repository | `ItemSearch` (Ka0s Item Search), branch `feat/2026-11-27-itemsearch-split`, HEAD `9d11bbe`, tree clean |
| Kind | **Addon** (`dev-copilot-profile`: `profile=wow`, `kind=addon`, `reason=toc:## Interface`); confirmed against the roster: the repo has a `.toc` and a row in `ADDONS.md`'s addon table. The addon rule set (every section) was used. |
| Standard | **v2.121.0 (2026-11-25)**, network fetch of `AUDIT.md`, `standards/STANDARDS.md` and all 32 section files from `raw.githubusercontent.com/tusharsaxena/WowAddonStandards/master`. |
| Roster row | Not on `master` yet. Read from the WowAddonStandards worktree `.worktrees/WowAddonStandards-itemsearch` (branch `feat/2026-11-27-itemsearch-split`, commit `7b99af2`, v2.121.1 2026-11-28), `standards/ADDONS.md:25`: Clients **`Forever`**; launcher entries **Enabled · Locked · Test mode · Show window (the Item Search window)**; skin picker preview **`test`**; Sim mode **none**. |
| Delta v2.121.0 → v2.121.1 | `diff -rq` of the worktree's `standards/standards/` against the fetched copy: only `library-stack.md` and `open-evolutions.md` differ (the LibKa0s major/file inventory gains `LibKa0s-Verdict-1.0`). No rule this audit applies changed; the findings are measured against v2.121.0 and hold at v2.121.1. |
| Sibling LibKa0s | `../LibKa0s` is on `feat/2026-11-27-feed` and has **no `v1.119.0` tag**. The tag the addon names is pre-release; the vendored payloads were diffed against the LibKa0s worktree `.worktrees/LibKa0s-itemsearch` at `110e02be` (branch `feat/2026-11-27-itemsearch-split`, "IS-B4: v1.119.0's release record"). |

## Snapshot, section by section

**Layout (layout).** The modular tree `core/ defaults/ settings/ locales/ modules/`, `media/logos/` only
(no private fonts or textures). 99 authored `.lua` files (`git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`).
Nothing over the 1500-line cap; five files in the 1000–1500 band (`03_EVIDENCE.md` E-CAP). The hub
carries `### Files over the 1500-line cap` under `## Documented deviations` ("Nothing is over the cap
today"), and the kit's `test_layout_cap` is declared by path (`tests/run.lua:156`). The generator
`tools/seeds/{seeds,recipes}.py` sits under `tools/`, is in no load list and is `.pkgmeta`-ignored;
its output `core/RecipeReagentsForever.lua` is loaded by the TOC, so it is authored-cap data and is
under the cap (1025). Root `Bindings.xml` beside the TOC, not in the TOC or `.pkgmeta`.

**TOC (toc-file, clients-§9).** `## Interface: 16001`, `## AllowLoadGameType: camelot`,
`## ExcludeLoadGameType: standard` (`ItemSearch.toc:1-3`) — the Forever shape exactly. `## IconTexture`
names `media\logos\itemsearch.logo.128.tga` (`:8`), whose header reads type 2, 128×128, 32 bpp.
`X-Curse-Project-ID` absent with a comment saying it is unpublished (`:15`) — compliant.
`## OptionalDeps` names ForeverDB, ForeverDB_Full, Auctionator, Pawn, TomTom, EllesmereUI (`:10`);
no `## Dependencies`. `libs\LibKa0s\LibKa0s.xml` once, after Ace3 (`:30`). Load-bearing lines are
annotated, with a blanket "Conventional unless marked LOAD-BEARING" at `:41` (see IS-06).

**Clients (clients).** No `WOW_PROJECT_*`, `IsRetail`, `ClientKey() == "retail"` or `clients = { "retail" }`
in the addon's own code; one `GetBuildInfo` read in `core/CompatSearch.lua:274` (a version string, no
comparison). Suite green under `KA0S_KIT_CLIENT=forever` and pinned Forever by `tests/client_pin.lua`.
README (`README.md:8`) and `docs/ARCHITECTURE.md:16-20` record why it is Forever-only.
`docs/smoke-tests.md:37` carries the not-listed-on-Retail check (INSTALL-2).

**Libraries (library-stack).** Ace3, LibStub, CallbackHandler, LibSharedMedia, LibDataBroker, LibDBIcon,
and LibKa0s **v1.119.0** (provenance line `CLAUDE.md:46`, icons line `CLAUDE.md:47`, no sounds line =
`none`). `diff -r` of both payloads against the LibKa0s itemsearch worktree is empty outside the
declared icon subset and the undeclared `media/sounds/callout` pack (E-VENDOR). The 28 declared icons
are exactly the 28 `.tga` files present. Setup files consume, never hand-roll: Core (`core/CoreSetup.lua:12`),
DebugLog (`core/DebugLogSetup.lua:8`, descriptor `addonName` at `:94`), Lifecycle (`core/LifecycleSetup.lua:7`),
Perf (`core/PerfSetup.lua:8`), Options (`settings/OptionsSetup.lua:16`), Slash (`settings/Slash.lua:6`),
Launcher, Media, Skin, Bus, Widgets, Pool, Env, ForeverDB (`core/ForeverDBSetup.lua:17`),
Verdict (`core/VerdictSetup.lua:38`), Tooltip and WaypointArrow. Each has a library-absent branch;
`tests/test_surface_parity.lua` holds Core, DebugLog, Options, Slash, Launcher, Lifecycle, Bus,
Schema, Perf and Widgets stubs to the live surface. The ForeverDB stub answers every live member
(checked by hand, E-STUB) but has no parity case although its header says it does (IS-08).

**Architecture / events (architecture, events-frames-taint).** One AceAddon; every game event is a
`NS.FEATURE_EVENTS` row registered once through `NS.SafeRegisterEvent` (`core/ItemSearch.lua:122`),
the rejected-name list surfaced in `[Init]` and diagnostics. Two bus messages, declared once in
`core/Bus.lua:58,61` (PascalCase tails); no literal `Ka0s_` at a call site. No `hooksecurefunc` in
addon code; `HookScript` only on the addon's own frames and on tooltips' `OnHide` /
`OnTooltipCleared` / `OnSizeChanged` scripts. The tooltip block is one `TooltipDataProcessor` post call.

**Settings (options-ui, savedvariables, architecture-§5).** One schema (`settings/Schema.lua`), single
write seam `NS.SetByPath`. Pages: General (Master controls composed by `H.MasterControls`, then Skin,
then Keybindings, `settings/General.lua:44-59,143-146`), Item Search, Comparison (Verdict's drop-in
section), Profiles. `omit = { visibility = true }`; Test mode present; no Sim mode (no simulator).
Minimap row is closure-backed onto `global.minimap.hide`. Named non-setting state is listed with its
writers in `docs/schema.md:69-82`. One color row of the addon's own (`window.barColor`) with a
*Use the skin's color* companion; the WaypointArrow composer's color rows are wrapped with a
`disabledIf` (IS-02).

**Slash (slash-commands).** `/is`, `/itemsearch`; 21 `NS.COMMANDS` rows (`settings/Slash.lua:32-64`),
`enable`/`disable` write `enabled` through the seam, `diagnostics` one row, `debug` routes through
`DebugVerb` (diagnostics first). No `diag`/`dump` alias; only alias `options = config`.

**Disabled state (slash-commands-§7).** One latch with two named holds (`NS.HOLD_DISABLED`,
`NS.HOLD_PERF`, `core/LifecycleSetup.lua:59-65`), the enable row driving it through
`NS.SyncEnabledHold` (`:24-26`). The stand-down unregisters every event and cancels every AceTimer
(`core/ItemSearch.lua:134-135`), tears down the bus targets (`core/Bus.lua:28`), and each module's
`NS.STAND_DOWN` step cancels its own `C_Timer.NewTimer` (`modules/ItemSearch.lua:389`,
`ItemSearchLearn.lua:89`, `ItemSearchPrices.lua:179`, `ItemSearchWindow.lua:612`). The few
uncancellable `C_Timer.After` one-shots (e.g. `modules/ItemSearchVerdictPanel.lua:292,407`) re-check
that the window is shown before painting (`:395`). `tests/test_disabled.lua` walks all ten steps and
is green (step 8 gap: IS-07). Launcher descriptor passes exactly the four column entries
(`core/LauncherSetup.lua:54-61`), label `NS.Constants.BRAND`.

**Key bindings (launcher-§6, options-ui-§20).** `Bindings.xml` two `CLICK` lines, category
`BINDING_HEADER_ITEMSEARCH`, no `default`, Show window first. The second (Item Search key) receives a
run-time default Ctrl-Alt-S once per character (`core/CompatSearch.lua:636`), the **ratified** register
row `docs/ARCHITECTURE.md:199` (recorded deviation R-1, below).

**Debug / diagnostics (debug-logging).** Console wired through the library with `addonName`;
`/is diagnostics` and `/is debug diagnostics` both reach `RunDiagnostics`; the kit's
`test_diagnostics_contract` is declared; README `## Reporting a bug` is verbatim.

**Skinning / layering / windows.** `Skin:RegisterOwner(addonName, …)` at `core/SkinSetup.lua:331`,
owner tokens `is.*`, preview `mode = "test"` (`:224-225`, matching the roster's `test`).
`C.LAYERS` in `core/Constants.lua:33`; one relative `SetFrameLevel` off the window base
(`modules/ItemSearchWindow.lua:361`); `SetToplevel(true)` (`:628`). Header marks via
`HeaderButtons` (lock · settings · close; `modules/ItemSearchWindow.lua:297-306`), close through the
one wrapper (`core/CoreSetup.lua:89`); footer is `W.Footer` (`modules/ItemSearchWindow.lua:558`);
test strip docked under the title bar. Every tooltip owned at `ANCHOR_NONE` and placed by the
library placers (`tests/test_tooltip_placement.lua` source guard).

**Tests / lint (testing, lint).** Retail-profile and Forever-profile runs both 450 passed / 0 failed /
3 skipped; `luacheck` 0/0 over 99 files; `pytest tools/seeds` 12 passed (E-RUN). The three skips: the
two vendor-sync comparisons (tag not cut, IS-13) and the diagnostics opt-out case (the addon keeps the
default). `.luacheckrc` excludes `libs/` and `tests/_kit/` only among code trees; harness global in
`files["tests/"]`. Kit revision 65.

**Performance (performance).** Harness wired (`core/PerfSetup.lua`), four buckets documented in
`docs/performance.md`, offline scenarios recorded. `docs/perf-analysis/README.md` present, no captures.

**Automated tests (automated-tests).** Runner vendored; `docs/automated-tests/{README,RESULTS}.md`
present; newest bundle `20261128-015157` measured `da73c74`, 3 commits behind HEAD, `release: null`.
Today's sighted complexity run: 0 warnings, max CCN 15, 0 blind, 0 crashed. Watch list: one run old,
four `accepted`, one `peel next` — no #53 exposure. No retired `docs/complexity.md`.

**Line endings (line-endings).** `.gitattributes` present; body is byte-identical to the canonical
client-bound 84-line file (pin `* text=auto eol=crlf`, both shebang carve-outs, 20 `binary` lines); 0
tracked files disagree with the pin. Kit `test_eol` declared and green.

**Packaging (packaging).** `.pkgmeta` ignores every named dev entry including `tools`; no false claims.
On disk only, `.pytest_cache/` (untracked, self-ignored) is not accounted for (IS-11).

**Root docs (documentation-§1/§2/§7).** README: H1, four badges (no published badge — unpublished),
bare standard badge, Forever-only sentence and reason, Usage names `/is skin`, How it works, FAQ,
Troubleshooting with the report row, Reporting a bug verbatim, Issues, Version History, Credits
(Open Iconic, Phosphor and Game-icons credited, with author, license and modified statement). No logo
image, no library inventory, no font text, no numbered list. One angle-bracket placeholder (IS-03).
`CLAUDE.md` is a stub with the compliance section, gate line, provenance and icons lines.
`DEPENDENCIES.md` present.

**docs/ (documentation-§3).** Tier 1 all six present. Tier 2: `slash-dispatch.md` (21 commands),
`forever-quirks.md` (vendored block stamped v2.121.0, byte-identical to the standard), `debug.md`,
`profiles.md`, `perf-analysis/README.md`, `compat-layer.md` (49 shims) present; `midnight-quirks.md`,
`message-bus.md` (2 messages), `known-limitations.md` (12 lines), `taint.md` (8 lines) *Not applicable*
with triggers. `## Documentation map` has the four tables; every one of the 20 tracked live `.md`
files is registered exactly once, no dangling row. Hub 205 lines. No retired or non-canonical names.

## Register read (audit-review-history)

- **`docs/ARCHITECTURE.md` → `## Documented deviations`**: one row (R-1 below).
- **Issue store** (`gh issue list --state all`): one issue, #1 "Item Search on Retail: find an
  equivalent data source", `state:triaged`, `severity:low`. No `state:will-not-do`; no `[status]`
  prefix; no `docs/pending/LEDGER.md`.
- **Root `CLAUDE.md`**: no accepted-deviation note outside the pointer to the register.
- **`docs/scope.md`**: read; no deviation recorded there.

**R-1 (recorded, not counted).** `launcher-§6`, *No default key* and *Labels*: the Item Search key gets
Ctrl-Alt-S at run time, once per character, only while the key runs nothing; its label is a noun.
Decided 2026-11-27. Evidence resolves: Drop Watcher `docs/superpowers/specs/2026-11-27-itemsearch-split-design.md:32`
(R11) and Ka0sAddonsCommonTasks `docs/2026-11-25-ITEM_SEARCH/03_SPEC.md` both exist. Re-check trigger
("a smoke report of the key taking a bound key, or the standard ruling on runtime default keys") has
not fired: no smoke has been run and launcher-§6 still reads *No default key*. The `SetBinding(` hit
the options-ui-§20 grep returns (`core/CompatSearch.lua:636`) is this row's behavior, not a key
editor, and is not filed under anti-pattern #98.

## Checks not run, and why

- **events-frames-taint-§9 hook lookup**: not run. The addon hooks no Blizzard *function*; its
  `HookScript` targets are tooltip script handlers. No WoW Forever UI-source export or pinned
  `wow-ui-source` ref for 1.60.1 is on this machine, so no `wow-ui-source@<sha>` citation could be made.
- **`lizard` by hand**: deliberately not run; the sighted runner was run instead (E-COMPLEXITY).
- **In-client behavior** (tooltip placement, skins, the key, layering): owner's smoke, never the audit's.
