# 02 — Deviations: Ka0s Item Search (2026-11-28, second run)

Audited against standard **v2.122.0** (network fetch, `master` at `1647801`), tree `a08a514`. Prefix
**`IS-`**, reused; new findings from `IS-17`. Grades follow AUDIT.md step 5: impact, not rule strength.
Evidence ids (`E-…`) resolve in `03_EVIDENCE.md`.

## Tally

Basis: one row per root deviation below. No finding has a `derived from` dependent this run, so the
two totals are equal; both are stated because the rule asks for both.

| Basis | High | Medium | Low | Info | Total |
|---|---:|---:|---:|---:|---:|
| **Headline (roots only)** | 0 | 0 | 6 | 3 | **9** |
| Including `derived from` dependents | 0 | 0 | 6 | 3 | **9** |
| **MUST failures, roots only** | 0 | 0 | 6 | 0 | **6** |
| MUST failures, including dependents | 0 | 0 | 6 | 0 | **6** |

Recorded (ratified) deviations, excluded from every count above: **2** (R-1, R-2).
Closed since the first 2026-11-28 bundle: all of IS-01 to IS-16 and IS-01.1 (`01_CURRENT_STATE.md`).

## Recorded deviations (accepted, not counted)

| ID | Rule | What | Register row | Decided | Status |
|---|---|---|---|---|---|
| R-1 | `launcher-§6` (*No default key*, *Labels*) | The Item Search key gets Ctrl-Alt-S at run time, once per character, only while the key is free; its label is the noun "Item Search" | `docs/ARCHITECTURE.md:217` | 2026-11-27 | Stands. Trigger not fired (smoke IS-2 signed off, ItemSearch#5; `launcher-§6` unchanged in v2.122.0). The same row is what covers the AUDIT options-ui (k) grep hit, `SetBinding` / `SaveBindings` in `core/CompatSearch.lua:636-637` (the default-key write, out of combat, client store, nothing kept in SavedVariables but the `char.keyDefaulted` flag); it is the one-time default, not a key editor, so it is not anti-pattern #98. E-R1 |
| R-2 | `options-ui-§16`, `skinning-§6`, `skinning-§9` | The verdict badge's font is two plain rows (Font size, Font flags with no *From skin*), not the composed Font block; its colors are per verdict under one *Use the skin's colors* companion | `docs/ARCHITECTURE.md:218` | 2026-11-28 | Stands. Trigger not fired; the cited rules are unchanged in v2.122.0. Note that it names the badge only, which is why IS-17 is open. E-R2 |

## Root deviations

| ID | Section | Grade | MUST? | Description | Fix direction |
|---|---|---|---|---|---|
| IS-17 | `options-ui-§16` (*Every font setting is the whole block*) | Low | MUST | The Item tooltip tab's *Text size* subgroup sets three fonts' sizes alone: *Item Search label* (`tooltip.labelSize`), *Section headings* (`tooltip.headingSize`), *Rows and reasons* (`tooltip.bodySize`) (`settings/ItemSearchRows.lua:144-150`). §16 MUSTs the six-row Font block wherever an addon lets the player set a font for an element. Register row R-2 ratifies the same shape for the badge only, so these three are unratified. | Owner's choice, as for R-2: widen R-2 (or add a row) to name the three text-size rows, with the same reason (the block's text is drawn in the tooltip's own face, so only the size is the addon's), or compose a Font block per element. Upstream note: a "size-only, face owned by another frame" shape recurs (R-2 and this), and the standard has no name for it. |
| IS-18 | `options-ui-§17` | Low | MUST | `window.barColor` (*Bar color*, the drop-chance bars in DROPS FROM) has *Use the skin's color* beside it and no *Use class color* companion, and the row declares no `classColorSource` (`settings/ItemSearchRows.lua:287-291`). It is one color for one surface, not a palette, so §17's only exemption does not reach it. The first run's snapshot named this row and did not grade it. | Add `window.barClassColor` (default off), `classColorSource = "player"`, as the row next to the swatch, and resolve class, then skin, then swatch in `barColor` (`modules/ItemSearchWindow.lua:157-164`); or record a register row if the owner rules the bars a meaning color. |
| IS-19 | `options-ui-§21` (*Location strings*) | Low | MUST | Two shipped strings write a settings location with `›` rather than ASCII ` > `: "Settings › Item Search › Item tooltip › Auction prices changes these." (`modules/ItemSearchVerdictTips.lua:227`, `locales/enUS.lua:93`) and "Open Settings › Item Search › Waypoints, …" (`modules/ItemSearchWaypoint.lua:160`, `locales/enUS.lua:354`). | Rewrite both as `Item Search > Item tooltip > Auction prices` and `Item Search > Waypoints` (the rule's `<Page> > <Tab>[ > <Subsection>]`), keys and values together; the locale suite holds the two sides in step. |
| IS-20 | `options-ui-§21` (*Units*) | Low | MUST | Two slider labels carry a bare `%`: *Auction house cut %* and *Auction must beat vendor by %* (`settings/ItemSearchRows.lua:129,132`; `locales/enUS.lua:88-89`). §21: "Otherwise '(%)'". | *Auction house cut (%)*, *Auction must beat vendor by (%)*; update `docs/settings-panel.md`'s Auction prices row and any case that quotes the label. |
| IS-21 | `documentation-§5` | Low | MUST | `docs/testing.md:44-49` says the vendor-sync suite's two cases "are a declared skip … so before v1.120.0 is cut a run reads 470 passed and 3 skipped against the inventory's 472". v1.120.0 is cut; both cases pass, and today's run reads 485 passed, 1 skipped, 486 total. | Drop the parenthesis: the suite delegates to the kit and resolves the provenance tag; say a ref the sibling cannot resolve registers as a skip with its reason, as a rule rather than with counts. |
| IS-22 | `audit-review-history` (re-vendor bundle MUST) | Low | MUST | The repo vendored two tags, v1.119.0 (born with it, `58e7d55`) and v1.120.0 (re-vendored in `c4e6768`, "I1: re-vendor LibKa0s v1.120.0"). No `docs/revendor/` store exists and no register row explains its absence, so v1.120.0 is a re-vendor with no record. Unrecorded tags: **1** (E-REVENDOR). Reading of the horizon: "a repo with no store yet is measured from its next re-vendor" names the re-vendor that opens the store, and a repo born after the convention has no earlier history it could exempt. `d6e0364` (a pre-tag branch HEAD under the v1.119.0 line) is counted under v1.119.0, not as a second tag. | Write `docs/revendor/2026-11-28-v1.120.0/` (`01_DELTA.md` with `Delta: LibKa0s v1.119.0 -> v1.120.0` on line 1, and `05_SUMMARY.md`, which the I1 commits and `docs/superpowers/` already reason) via `/dev-copilot:wow-revendor-libka0s`, or a register row saying why not. |
| IS-23 | `automated-tests-§4`, anti-pattern #51 | Info | — | The newest automated-test record, `20261128-015157`, measured `da73c74`, 40 commits behind HEAD. Since then `tests/test_item_search_tip.lua` (1318 lines) entered the 1000–1500 band without a watch-list row, and `modules/ItemSearchTip.lua` left its "peel next" disposition behind (1390 to 1342, the badge moved to `modules/ItemSearchTipBadge.lua`). The checkpoint is the release and 0.1.0 is unreleased, so this is not a deviation yet. | Re-run `tests/_kit/run-automated-tests.sh --release 0.1.0` at the release; rule on the new band entry and the ItemSearchTip disposition then. |
| IS-24 | `options-ui-§5` vs `options-ui-§21` (*Case*) | Info | — | Upstream. options-ui-§5 MUSTs the landing page's **"Slash Commands"** heading (and its worked example passes `heading = NS.L["Slash Commands"]`), while §21's *Case* MUST asks for sentence case on every subsection and grid heading. The addon follows §5 (`settings/General.lua:16`), as every addon in the collection does. Not graded against the addon. | Harvest note for WowAddonStandards: exempt the landing heading in §21 by name, or change §5 to "Slash commands". |
| IS-25 | `testing` (kit problems are fixed upstream) | Info | — | `docs/testing.md:53-60` records a kit limit (`T.keybindThroughTab` takes no mock, so the Keybindings-tab case in `tests/test_item_search_settings.lua` swaps the kit's private `Kit.__exposedMock`) and says "No LibKa0s issue is filed for it yet." An upstream fix that nobody has filed has no owner. | File the LibKa0s issue (an optional mock argument to `keybindThroughTab`) and cite its number in `docs/testing.md`. |

## Derived dependents (excluded from the headline tally)

None. IS-19 and IS-20 are both `options-ui-§21` but are separate MUST bullets with separate fixes, so
neither derives from the other. IS-17 is related to R-2 but does not derive from it: R-2 is accepted, and
a dependent of an accepted root would graduate anyway.

## Compliance confirmed (no entry)

Line endings (body byte-identical to the canonical CRLF body, 0 strays, `test_eol` green); packaging
(a), (b), (c); vendoring whole and diff-clean against the v1.120.0 tag, icon subset exact, no sounds;
provenance and icons lines in `CLAUDE.md`, none in README; README (bare badge, no logo, no inventory, no
font text, no numbered list, skin verb, Reporting a bug verbatim, credits for all three icon sets);
Tier 1 / Tier 2 docs and the four-table map; Forever quirks block byte-identical to v2.122.0's section;
`clients-§9` TOC shape, `clients-§11` first-use load; bus constants; `SafeRegisterEvent`; hooks present in
the UI source; disabled state a real stand-down through one latch with two holds, all ten conformance
steps covered with `-- red under:` on 3, 6 and 10; slash surface per v2.57.0; diagnostics one row, live
while disabled; launcher (one object, four entries, brand label, closure-backed minimap row); both key
bindings (category, no default, `AnyDown` plain buttons, `Kit.assertBindingsXml`); close wrapper; frame
layering; skinning adoption and preview mode `test`; `options-ui-§17` (d): the badge swatches and the arrow
rows are wholly unread while dimmed (v2.122.0 MAY); display characters within the safe set; write paths
named; lint 0/0 over a config that excludes only `tests/_kit/` of the test tree; complexity sighted,
0 warnings, max CCN 15; test badge equals the generated inventory.
