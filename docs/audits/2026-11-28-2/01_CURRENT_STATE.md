# 01 — Current state: Ka0s Item Search (2026-11-28, second run)

## The run

- **Repo kind: Addon** (`ItemSearch.toc` at the root; `dev-copilot-profile` reported `profile=wow kind=addon`,
  and `standards/ADDONS.md`'s in-scope table carries the row). The addon rule set binds: every section
  and the whole `AUDIT.md` playbook.
- **Standard: v2.122.0 (2026-11-28)**, read from a **network fetch** of
  `https://raw.githubusercontent.com/tusharsaxena/WowAddonStandards/master` (`AUDIT.md`,
  `standards/STANDARDS.md`, the 32 section files its Sections list links, `standards/ADDONS.md`).
  The sibling `../WowAddonStandards` checkout was **not** used: its `HEAD` is `b83f039` while
  `origin/master` is `1647801`, so it fails the "provably current" test.
- **Tree audited:** `a08a514` on `master`, clean (`git status` empty at the start of the run).
- **Folder.** `AUDIT.md` says only that a same-day re-run either appends to today's folder or starts
  tomorrow's. Appending would edit the frozen `docs/audits/2026-11-28/` bundle (committed in `2df19cf`,
  plan since executed), and tomorrow's date would be false, so this run lands in
  `docs/audits/2026-11-28-2/`, the caller's fallback. Nothing in the first bundle was edited.
- **Prefix `IS-`**, reused. The first run filed `IS-01` to `IS-16` (+ `IS-01.1`); this run measured each
  again from the tree and assigns new findings from `IS-17`.
- **Roster row** (`ADDONS.md:25`): Clients `Forever`; launcher entries `Enabled · Locked · Test mode ·
  Show window (the Item Search window)`; skin picker preview `test`; sim column `none`.

## What the first run's findings came to

Measured again today, not carried over:

| ID | Today |
|---|---|
| IS-01 / IS-01.1 (`clients-§11`, login load) | **Closed.** The login event loads nothing (`modules/ItemSearch.lua:414-417`); the first ask is `IS.Ask` (`:238-249`), deferred a frame from a hover. README and `docs/performance.md` describe first-use load. |
| IS-02 (`options-ui-§17`, arrow `disabledIf`) | **Closed, compliant** under v2.122.0's new MAY (a color row wholly unread while a condition holds). |
| IS-03, IS-04, IS-05, IS-09, IS-10, IS-11 | **Closed** (README `:26`; `docs/slash-dispatch.md:13`; hub `:178` dated count; `docs/forever-quirks.md` own section; `.pkgmeta:13`). |
| IS-06 (`toc-file-§5`) | **Closed**: the three shared-event lines name the ordered table and what comes first (`ItemSearch.toc:109-124,150-154`). |
| IS-07 (conformance step 8) | **Closed**: both binding buttons, disabled and under the perf hold (`tests/test_disabled.lua:256-278`). |
| IS-08 (ForeverDB stub parity) | **Closed**: `tests/test_surface_parity.lua:74`, `:78`. |
| IS-12, IS-15 | **Closed upstream** by v2.122.0 (documentation-§3's list names `docs/seed-research/<date>-<flavor>/`; clients-§11 reads a `Forever` row's TOC gate as its registration gate). |
| IS-13 (provenance tag not cut) | **Closed**: `../LibKa0s` carries `v1.120.0`; both vendor-sync cases pass (not skip). |
| IS-14 (real creature names) | **Closed** (ItemSearch#2): invented `Sample …` names on invented ids (`modules/TestMode.lua:42-44`). |
| IS-16 (`dw`-prefixed fields) | **Closed** (ItemSearch#3): pinned by the `hygiene:` case in `tests/test_loadorder.lua`. |

## Section by section

**Layout (`layout`).** `core/`, `defaults/`, `modules/`, `settings/`, `locales/`, `media/logos/`,
`libs/`, `tests/`, `tools/seeds/`, `Bindings.xml` at the root. 59 authored `.lua` files on the TOC
load list; none over the 1500-line cap (largest `modules/ItemSearchTip.lua`, 1342). The census
heading `### Files over the 1500-line cap` reads "Nothing is over the cap" (`docs/ARCHITECTURE.md:237-242`)
and the kit's `test_layout_cap` passes. The three Python files are under `tools/seeds/`, outside the
TOC and test load lists, and `.pkgmeta`-ignored (`tools`, `.pkgmeta:12`).

**TOC (`toc-file`, `clients-§9`).** `## Interface: 16001`, `## AllowLoadGameType: camelot`,
`## ExcludeLoadGameType: standard` (`ItemSearch.toc:1-3`). `## IconTexture` names
`media\logos\itemsearch.logo.128.tga` (`:8`); its header reads type 2 (uncompressed), 128 x 128, 32 bpp.
`## OptionalDeps` names ForeverDB, ForeverDB_Full, EllesmereUI, Auctionator, Pawn, TomTom (`:10`); no
`## Dependencies`. No `X-Curse-Project-ID`; the comment in its place says the addon is not published
(`:15`), which is compliant. LibKa0s is one line, `libs\LibKa0s\LibKa0s.xml`, after Ace3 (`:30`).
Every load-bearing line is annotated, including the shared-event appenders.

**Libraries (`library-stack`).** Ace3, LibStub, CallbackHandler, LibSharedMedia, LibDataBroker, LibDBIcon
and LibKa0s v1.120.0 vendored whole. `diff -r` of the tag's ship folder and testkit against `libs/LibKa0s/`
and `tests/_kit/` is empty outside `media/icons/` (5809 `Only in <tag>` lines for undeclared icons) and
`media/sounds/` (the `callout` pack, undeclared; no sounds line means `none`). The 28 declared icons
and the three sets' attribution files are present, and nothing else (E-VENDOR). Wired majors: Core, Env,
Media, Skin, Bus, Schema, Widgets, Pool, Lifecycle, Perf, DebugLog, Slash, Options, Launcher, Compat,
ForeverDB, Verdict, Tooltip, WaypointArrow. Every setup file looks the major up with
`LibStub("LibKa0s-<Module>-1.0", true)` and carries a library-absent branch; Tooltip and
WaypointArrow are guarded per call (`modules/RowTooltip.lua:34-40`, `modules/ItemSearchWaypoint.lua:86`).

**Clients (`clients`).** No Retail branch, no `WOW_PROJECT_*` read, no `clients = { "retail" }` in the
addon's own code; the one `GetBuildInfo` read is a version string for the diagnostics
(`core/CompatSearch.lua:270-276`). The suite runs Forever only, pinned by `tests/client_pin.lua`.
`clients-§11`: the ForeverDB global grep finds nothing; ForeverDB is in `## OptionalDeps` only;
it loads on a feature's first ask, never at login; the tooltip row says it needs ForeverDB
(`settings/ItemSearchRows.lua`, `tooltip.enabled`'s tooltip); `docs/performance.md:52-55` records the size
(some 12 MB) and the first-use load. Seeds: `docs/seed-research/2026-11-26-forever-recipes-gathering/`
pins `wowf` `1.60.1.70938`; its ForeverDB cross-check carries counts only.

**Patterns (`architecture`, `events-frames-taint`).** One AceAddon (`core/ItemSearch.lua`); every event a
`NS.FEATURE_EVENTS` row registered through `NS.SafeRegisterEvent` with rejected names collected
(`core/ItemSearch.lua:122`); two bus messages declared once as constants, PascalCase on the wire
(`core/Bus.lua:58,61`), no literal at a call site. The tooltip block is one
`TooltipDataProcessor.AddTooltipPostCall` (`core/CompatSearch.lua:350-360`); the addon's hooks are
`HookScript` on its own frames and on the tooltip's `OnHide` / `OnTooltipCleared`
(`modules/ItemSearchTip.lua:1258-1264`), both present in the UI source (E-HOOK). No `hooksecurefunc`.

**Settings (`options-ui`, `savedvariables`, `architecture-§5`).** One schema, one write seam
(`NS.SetByPath`). Pages: landing (library `BuildLandingPage`), General (Master controls composed, then Skin,
then Keybindings last, `settings/General.lua:44,144-145`), Item Search (Item tooltip, Item Search window,
Waypoints, Keybindings), Comparison (Verdict's drop-in section), Profiles. Since the first run the Item
tooltip tab gained a *Text size* subgroup (three size sliders) and a *Badge* subgroup (size, flags, *Use the
skin's colors* and ten per-verdict swatches) (`settings/ItemSearchRows.lua:140-200`). The badge's font
rows are a ratified deviation (register row 2); the three text sizes are not (IS-17). The one host color
row outside a palette, `window.barColor`, has a *Use the skin's color* companion and no *Use class color*
(IS-18). Named non-setting state and its writers are in `docs/schema.md`'s Writers table.

**Slash (`slash-commands`).** `/is`, `/itemsearch`; 21 `NS.COMMANDS` rows (`settings/Slash.lua:31-65`);
`enable`/`disable` write `enabled` through the seam; one `diagnostics` row; `debug` routes through
`DebugVerb`. No alias for the report.

**Disabled state (`slash-commands-§7`).** One latch with two holds (`core/LifecycleSetup.lua:59-60`); the
stand-down runs every module's step, hides the window, unregisters every event, cancels every AceTimer and
stands the bus down (`core/ItemSearch.lua:126-136`). The census's cancellable timers (`C_Timer.NewTimer`
in Learn, Prices and the window's search debounce) are canceled in their `STAND_DOWN` steps. Four
`C_Timer.After` one-shots cannot be canceled; each re-checks state when it fires and writes nothing
(the verdict panel's `repaint` returns unless the window shows, `modules/ItemSearchVerdictPanel.lua:390-396`;
the window's retry checks its generation, `modules/ItemSearchWindow.lua:986-991`). The conformance
suite walks all ten steps (E-DISABLED).

**Launcher (`launcher`).** One LibKa0s-Launcher object; label `NS.Constants.BRAND`; the four menu entries
the roster lists, each on its verb's handler (`core/LauncherSetup.lua:45-67`). Two bindings in
`Bindings.xml` on plain `AnyDown` buttons (`modules/Window.lua:77-93`), `category="BINDING_HEADER_ITEMSEARCH"`,
no `default`; the run-time default key is register row 1.

**Debug (`debug-logging`).** DebugLog descriptor passes `name` and `addonName` (`core/DebugLogSetup.lua:93-94`);
diagnostics live while disabled; the kit's diagnostics contract passes (its opt-out case is the one declared
skip).

**Frame layering, skinning, preview.** `C.LAYERS` (`core/Constants.lua:26-36`); the window is the only movable
frame, `SetToplevel(true)` (`modules/ItemSearchWindow.lua:630`). Skins adopted (`core/SkinSetup.lua:331`),
preview mode `test` (`:224-225`) as the roster records. Test strip docked to the title bar.

**Tests and lint.** `KA0S_KIT_CLIENT=forever lua tests/run.lua` (bounded): **485 passed, 0 failed,
1 skipped, 486 total**; the regenerated `--list` equals `docs/test-cases.md` byte for byte, and the README
badge reads 485/485. `luacheck .` (bounded): **0 warnings / 0 errors in 103 files**; `exclude_files` is
`libs/`, three frozen doc stores, `_dev/` and `tests/_kit/`; the harness global sits in `files["tests/"]`.
`python3 -m pytest -q tools/seeds`: **12 passed**. Kit revision 67.

**Performance and complexity (`performance`, `automated-tests`).** Four buckets, each bracketed;
`docs/perf-analysis/README.md` present, no in-game capture yet. The sighted complexity suite: **0 warnings,
max CCN 15, 2715 functions, 20865 NLOC**, `blindFiles` 0 and `crashedFiles` 0 in the newest bundle. The newest
record (`20261128-015157`, `da73c74`) is 40 commits behind HEAD (IS-23).

**Packaging (`packaging`).** `.pkgmeta` ignores every dev entry; check (b) prints only `.git`; (c) prints
nothing. `Bindings.xml` is not ignored and not in the TOC.

**`.gitattributes` (`line-endings`).** Present; pin `* text=auto eol=crlf` (`:26`), the kind's pin
(the repo ships a TOC); `*.sh` and `*.py` carve-outs (`:36-37`); 20 `binary` lines. The first 84 lines
equal `line-endings-§5`'s client-bound canonical body exactly; nothing follows them. The working-tree
census counts **0** files disagreeing with the pin; the kit's `test_eol` gate passes.

**Root doc set.** README: bare standard badge, no logo image, no library inventory, no font text, no
numbered list, `/is skin` in Usage, `## Reporting a bug` verbatim between Troubleshooting and Issues,
binding and both places to set it named, Forever-only line, credits for Open Iconic, Phosphor and the one
Game-icons mark. `CLAUDE.md`: the six stub parts in order, provenance line and icons line at `:46-47`.
`DEPENDENCIES.md`: Lua 5.1, luacheck, lizard, ka0s-bounded, python3 and pytest.

**`docs/`.** Tier 1 complete. Tier 2: `slash-dispatch.md` (21 verbs), `forever-quirks.md` (Forever;
vendored block byte-identical to v2.122.0's section, stamped v2.121.0, the catalog unchanged since),
`compat-layer.md` (49 shims), `debug.md`, `profiles.md`, `perf-analysis/README.md` present;
`message-bus.md` (2 messages), `known-limitations.md` (Known Limitations is 19 lines, heading excluded), `taint.md`
(Taint Notes is 11 lines) and `midnight-quirks.md` (Forever) recorded *Not applicable*. The four-table map
covers every live `.md` under `docs/` exactly once. No retired or non-canonical filename. Hub 242 lines.
`docs/testing.md` still describes the vendor-sync skip of before v1.120.0 was cut (IS-21). No
`docs/revendor/` store exists although the v1.120.0 re-vendor landed (IS-22).

**Register and issues.** `## Documented deviations` holds two rows (`docs/ARCHITECTURE.md:217-218`); both
stand (02). `gh issue list --state all`: six issues, #1 open `state:triaged`, #2-#6 closed `state:done`;
no `state:will-not-do`, no `[status]` prefix, no `docs/pending/`.
