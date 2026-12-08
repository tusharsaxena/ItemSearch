# 01 — Current state: Ka0s Item Search (2026-12-08)

## The run

- **Repo kind: Addon.** `ItemSearch.toc` sits at the root; `dev-copilot-profile` reported
  `profile=wow kind=addon`; `standards/ADDONS.md:25` carries the row. The addon rule set binds: every
  section and the whole `AUDIT.md` playbook.
- **Standard: v2.127.0 (2026-12-07)**, read from the **sibling checkout** `../WowAddonStandards` at
  `969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f`. It passed both provably-current checks:
  `git status --porcelain` printed nothing, and `git rev-parse HEAD` equals
  `git ls-remote origin refs/heads/master` (`969d90b…`). No network copy was fetched, so the third
  check (`diff -rq` against a fetched copy) had nothing to compare. Read: `AUDIT.md`,
  `standards/STANDARDS.md` (index and the v2.127.0 changelog entry), the v2.123.0–v2.126.0 entries
  of `standards/CHANGELOG.md`, the 32 section files the Sections list links (read in full where a
  check needed them: `line-endings`, `packaging`, `lint`, `slash-commands`, `clients`,
  `events-frames-taint`, `options-ui`, `skinning`, `documentation`, `localization`,
  `library-stack`, `forever-quirks`), and `standards/ADDONS.md`.
- **Tree audited:** `0f302d6` on `feat/2026-12-08-collection-sweep`, clean (`git status --porcelain`
  empty at the start of the run). 33 commits since the previous bundle's tree `a08a514`.
- **Folder.** `docs/audits/2026-12-08/` did not exist; no earlier bundle was touched.
- **Prefix `IS-`**, reused. The previous runs filed `IS-01` to `IS-25`; this run measures each open
  one again from the tree and assigns new findings from `IS-26`.
- **Roster row** (`ADDONS.md:25`): Clients `Forever`; launcher entries `Enabled · Locked · Test mode ·
  Show window (the Item Search window)`; skin picker preview `test`; sim `none`.
- **Issues filed by this run: none.** The run is read-only. Adoption items it found are collated in
  `02_DEVIATIONS.md` → *Adoption items*, for the owner to review, rather than raised as issues.

## What the previous bundle's findings came to

Measured again today, not carried over:

| ID | Today |
|---|---|
| IS-17 (`options-ui-§16`, three size-only text rows) | **Closed upstream.** v2.124.0 named the size-only font row (`options-ui.md:468`), and the three rows sit in its bounds: size alone, a label naming the text, the host's font put back. The register row that ratified them is now stale (IS-32). |
| IS-18 (`options-ui-§17`, `window.barColor`) | **Closed** (T6, `2a607a6`): *Use class color* is the next row (`settings/ItemSearchRows.lua:321`), `classColorSource = "player"` on the swatch (`:319`), and one resolver, the library's `NS.FollowColor` (`modules/ItemSearchWindow.lua:164`). |
| IS-19, IS-20 (`options-ui-§21`) | **Closed** (T5, `f7cfd7a`): the location-string grep finds no `›` in any string (E-VOCAB); the labels read `Auction house cut (%)` and `Auction must beat vendor by (%)` (`locales/enUS.lua:88-89`). |
| IS-21 (`documentation-§5`, testing.md) | **Closed**: `docs/testing.md:50-54` states the vendor-sync rule with no counts. |
| IS-22 (re-vendor bundle) | **Closed**: four bundles under `docs/revendor/`; the re-vendor walk finds 0 unrecorded tags (E-REVENDOR). |
| IS-23 (stale automated-test record) | **Recurs, Info**: now 73 commits behind (E-CX). |
| IS-24 (landing heading vs §21 case) | **Closed upstream** (v2.124.0, WowAddonStandards#23 closed). |
| IS-25 (unfiled kit issue) | **Closed**: LibKa0s#115 shipped the mock in v1.123.0; no suite swaps `Kit.__exposedMock` any more (`grep` over `tests/*.lua` finds none). |

## Section by section

**Layout (`layout`).** `core/`, `defaults/`, `modules/`, `settings/`, `locales/`, `media/logos/`,
`libs/`, `tests/`, `tools/seeds/`, `Bindings.xml` at the root. 105 tracked authored `.lua` files in
the default census scope (`git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`), 59 of them on
the TOC load list; none over 1500 lines (largest `tests/test_item_search_tip.lua`, 1392). The census
heading `### Files over the 1500-line cap` reads "Nothing is over the cap" (`docs/ARCHITECTURE.md:252-257`)
and the kit's `test_layout_cap` passes. The three Python files are under `tools/seeds/`, outside the
TOC and the test load lists, and `.pkgmeta`-ignored (`tools`, `.pkgmeta:12`). Logos: the 128 TGA is
type 2, 128 x 128, 32 bpp (E-LOGO); the PNG and JPG sources are `.pkgmeta`-ignored (`:14-15`).

**TOC (`toc-file`, `clients-§9`).** `## Interface: 16001`, `## AllowLoadGameType: camelot`,
`## ExcludeLoadGameType: standard` (`ItemSearch.toc:1-3`); `## IconTexture` names
`media\logos\itemsearch.logo.128.tga` (`:8`); `## OptionalDeps` names EllesmereUI, ForeverDB,
ForeverDB_Full, Auctionator, Pawn and TomTom (`:10`), and there is no `## Dependencies`. No
`X-Curse-Project-ID`; the comment in its place says the addon is not published (`:15`), which is
compliant. LibKa0s is one line, `libs\LibKa0s\LibKa0s.xml`, after Ace3 (`:30`). Every load-bearing
line carries its annotation, the shared-event appenders included (`:109-113`, `:119-124`, `:150-154`);
the kit's `test_toc_paths` (kit revision 68) is declared (`tests/run.lua:314`) and green.

**Libraries (`library-stack`).** Ace3, LibStub, CallbackHandler, LibSharedMedia, LibDataBroker, LibDBIcon,
and LibKa0s **v1.124.1** (`CLAUDE.md:46`). `diff -r` of the v1.124.1 tag's `LibKa0s/` and `testkit/`
against `libs/LibKa0s/` and `tests/_kit/`: the kit diff is empty; the ship diff is 5810 lines, every
one `Only in <tag>/media/icons…` (undeclared icons) except one, `Only in <tag>/media/sounds: callout`
(no sounds line, so `none`) (E-VENDOR). The 28 declared icons and the three sets' attribution files are
present and nothing else; every icon name the addon passes is declared (E-ICONS). The sibling
`../LibKa0s` is at `v1.128.0-1`; the addon being four tags behind is a scheduling question, recorded
under *Adoption items*, not a finding. Every setup file looks its major up with
`LibStub("LibKa0s-<Module>-1.0", true)` and carries a library-absent branch; `test_surface_parity`
holds each stub against a real library-absent load. New since the previous bundle: the item tooltip
block runs on `LibKa0s-TooltipBlock-1.0` (`modules/ItemSearchTip.lua:1262-1279`, TB-IS), the section
headers' marks on `HeaderButtons` (`modules/ItemSearchGrid.lua:150`).

**Clients (`clients`).** No Retail branch, no `WOW_PROJECT_*` read; the one `GetBuildInfo` read is the
diagnostics' version string (`core/CompatSearch.lua:274-275`). The suite runs Forever only, pinned by
`tests/client_pin.lua`. The reason it is Forever-only is in the README (`README.md:8`) and the hub
(`docs/ARCHITECTURE.md:16-17`). `clients-§11`: the ForeverDB-global grep finds only `NS.ForeverDB.<member>`
(the library adapter); ForeverDB is in `## OptionalDeps` only; the login event loads nothing
(`modules/ItemSearch.lua:415-417`). **`ForeverDB_Full`, under v2.126.0's new bullet, is not clean**:
`full.asked` latches on any window open and is never cleared, so a window opened while the base
addon could not load (test mode, which the first-run skin picker's preview turns on) leaves the next
tooltip hover to load Full a frame later (IS-27).

**Patterns (`architecture`, `events-frames-taint`).** One AceAddon (`core/ItemSearch.lua`); every event a
`NS.FEATURE_EVENTS` row registered through `NS.SafeRegisterEvent` with rejected names collected
(`core/ItemSearch.lua:130`); two bus messages declared once, PascalCase on the wire (`core/Bus.lua:58,61`),
no literal at a call site (E-BUS). The addon now hooks **no** Blizzard frame: the tooltip hook is the
library's `TipBlock.HookType("Item", postCall)` (`modules/ItemSearchTip.lua:1265`), and every
`HookScript` in `core/`, `modules/`, `settings/` is on a frame the addon or the library built for it.
`events-frames-taint-§10`: the one Blizzard handler the addon drives is the chat link's
`ChatFrameUtil.OpenChat` / `InsertLink` from a row's shift-click (IS-28). `events-frames-taint-§11`:
no `SendChatMessage`, `C_ChatInfo.SendChatMessage` or `macrotext` in the addon's Lua; nothing owed.

**Settings (`options-ui`, `savedvariables`, `architecture-§5`).** One schema, one write seam
(`NS.SetByPath`). Pages: landing (library `BuildLandingPage`, heading `Slash Commands`,
`settings/General.lua:16`, exempt since v2.124.0), General (Master controls composed
`settings/General.lua:44`, then Skin `:144`, then Keybindings last `:147`), Item Search (five tabs,
reorganized in `8b7cc85`), Keep or Sell (page key `comparison`, Prices then Verdict's section), Profiles.
The badge's and the block's font rows are size-only rows (`options-ui-§16`, v2.124.0). The bar color
has its class-color companion (above). The named non-setting state and its writers are in
`docs/schema.md:76-88`. The display-character greps find only characters in `localization-§7`'s safe
set (`·`, `–`, `—`, `×`, `…`) (E-GLYPH). The `options-ui-§21` vocabulary greps find no label hits (E-VOCAB).

**Slash (`slash-commands`).** `/is`, `/itemsearch`; 21 `NS.COMMANDS` rows (`settings/Slash.lua:31-65`);
`enable` / `disable` write `enabled` through the seam (`:43-45`); one `diagnostics` row (`:60`);
`debug` routes through `DebugVerb` (`:56-59`); `skin` directly after `config` (`:34`). No `probe`
verb, and no client probe ships, so v2.127.0's reserved `probe` owes nothing.

**Disabled state (`slash-commands-§7`).** One latch, two holds (`core/LifecycleSetup.lua:64-73`,
`NS.HOLD_DISABLED` / `NS.HOLD_PERF`); the stand-down runs every module's step, stops the window,
hides the skin picker, unregisters every event, cancels every AceTimer and stands the bus down
(`core/ItemSearch.lua:136-145`). The three cancelable `C_Timer.NewTimer` handles (Learn, Prices, the
window's search debounce) are canceled in their `STAND_DOWN` steps. The tooltip block's hook is
unhooked at stand-down and re-hooked at stand-up (`modules/ItemSearchTip.lua:1272-1279`), pinned by
`tests/test_item_search_tip_block.lua:182-193`. **Seven `C_Timer.After` one-shots** remain in five
functions; v2.127.0 made a one-shot that can wake after a stand-down a MUST failure whatever its body
checks (IS-26). `core/SkinSetup.lua` carries no skin-notice retry (no `C_Timer` in the file). The
AceDB profile callbacks (`core/ItemSearch.lua:176-187`) are a CallbackHandler registry the v2.127.0
callback bullet reads onto literally (IS-35, upstream note). The conformance suite walks the ten steps
(E-DISABLED); its step 4 cannot go red for the one-shot shape (IS-26.1).

**Launcher (`launcher`).** One LibKa0s-Launcher object; label `NS.Constants.BRAND`; the four menu
entries the roster lists, each on its verb's handler; `debug` and `debugAtEnable` passed
(`core/LauncherSetup.lua:45-67`). Two bindings in `Bindings.xml`, `category="BINDING_HEADER_ITEMSEARCH"`,
no `default`; the run-time default key is register row R-1.

**Debug (`debug-logging`).** DebugLog descriptor passes `name` and `addonName`; diagnostics live while
disabled (no `liveVerbs`); no `SetEnabled` around `RunDiagnostics`; the four setup sites pass the
library's `debug` sink (`settings/Slash.lua:134`, `settings/OptionsSetup.lua:53`,
`core/LauncherSetup.lua:65`, `core/LifecycleSetup.lua:72`). The kit's diagnostics contract passes; its
opt-out case is the one declared skip (E-TESTS).

**Frame layering, skinning, preview, windows.** No `SetFrameStrata("…")`; the one relative level is the
test strip over its own window (`modules/ItemSearchWindow.lua:364`); the window is the only movable
frame and calls `SetToplevel(true)` (`:637-638`). Skins adopted; preview mode `test`
(`core/SkinSetup.lua:224-229`), as the roster records. Test strip docked to the title bar (`:356`),
library footer with grip (`:561`), title-bar marks through `HeaderButtons` (`:303`). Every tooltip is
owned at `ANCHOR_NONE` and placed through `LibKa0s-Tooltip-1.0`'s placers (`modules/RowTooltip.lua:195-228`).
One close wrapper (`core/CoreSetup.lua:99`), called once (`modules/ItemSearchWindow.lua:313`). The
windows are titled `C.BRAND_SHORT` by owner decision (`docs/ARCHITECTURE.md:22-25`); no section rules
on window titles.

**Tests and lint.** `KA0S_KIT_CLIENT=forever lua tests/run.lua` (bounded): **521 passed, 0 failed,
1 skipped, 522 total**, exit 0; the regenerated `--list` equals `docs/test-cases.md` byte for byte, and
the README badge reads 521/521. `luacheck .` (bounded): **0 warnings / 0 errors in 105 files**, but over
a config with a top-level `ignore` that suppresses 5 warnings (IS-30). `exclude_files` narrows the test
tree to `tests/_kit/`; the harness global sits in `files["tests/"]`. `python3 -m pytest -q tools/seeds`:
**12 passed**. Kit revision 68.

**Performance and complexity (`performance`, `automated-tests`).** `docs/perf-analysis/README.md`
present, no in-game capture. The sighted complexity suite (`--suite complexity --no-bundle`, bounded):
**0 warnings, max CCN 15, 2809 functions, 21555 NLOC**, verdict green; the newest record
`20261128-015157` measured `da73c74`, 73 commits behind HEAD (IS-23). The watch list's *accepted*
rows have been carried by two runs, not three (no anti-pattern #53).

**Packaging (`packaging`).** `.pkgmeta` ignores every dev entry **except** `CLAUDE.md` and
`DEPENDENCIES.md`, which v2.127.0 made unconditional (IS-29). Check (b) prints nothing; (c) prints
nothing. `Bindings.xml` is not ignored and not in the TOC.

**`.gitattributes` (`line-endings`).** Present; pin `* text=auto eol=crlf` (`:26`), the kind's pin;
`*.sh` and `*.py` carve-outs (`:36-37`); 20 `binary` lines; 84 lines, byte-identical (CR stripped)
to `line-endings-§5`'s client-bound body; nothing follows it. The working-tree census counts **0** of
519 tracked files disagreeing with the pin; the kit's `test_eol` gate is declared and green.

**Root doc set.** README: H1 `# Ka0s Item Search`, bare standard badge (`:5`), no logo image, no
library inventory, no font text, no numbered list, `/is skin` in Usage (`:36`), `## Reporting a bug`
between Troubleshooting and Issues with the three bullets, binding and both places to set it
(`:26`), Forever-only line (`:8`), credits for Open Iconic, Phosphor and the one Game-icons mark
(`## Credits`). `CLAUDE.md`: provenance line `:46`, icons line `:47` directly under it, no sounds line.
`DEPENDENCIES.md`: Lua 5.1, luacheck, lizard, ka0s-bounded, python3 and pytest.

**`docs/`.** Tier 1 complete under the canonical names. Tier 2: `slash-dispatch.md` (21 verbs),
`forever-quirks.md` (vendored block byte-identical to v2.127.0's `forever-quirks.md`, stamped
v2.127.0), `compat-layer.md`, `debug.md`, `profiles.md`, `perf-analysis/README.md` present;
`message-bus.md` (2 messages), `known-limitations.md` (19 lines), `taint.md` (12 lines) and
`midnight-quirks.md` (Forever) recorded *Not applicable*. **`forever-probes.md`, Tier 2 since
v2.127.0, is neither present nor in the map, while the own section of `forever-quirks.md` carries
three probes inline, two of them unanswered** (IS-31). The four-table map covers every live `.md`
under `docs/` exactly once; no dangling row; no retired or non-canonical filename. Hub 257 lines, no
mandated section past ~60 lines. 0 present-tense in-repo `path:line` citations in live docs
(E-DOCS). `docs/superpowers/`: one file newer than the previous audit, a plan with no spec (IS-33).

**Register and issues.** `## Documented deviations` holds three rows (`docs/ARCHITECTURE.md:231-233`).
R-1 stands; the triggers of R-2 and R-3 fired with v2.124.0 (IS-32). `gh issue list --state all`:
eight issues; #1 and #8 open `state:triaged`, #7 open `state:untriaged`, #2-#6 closed `state:done`;
no `state:will-not-do`, no `[status]` prefix, no `docs/pending/`.
