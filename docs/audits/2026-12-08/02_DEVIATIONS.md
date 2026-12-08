# 02 — Deviations: Ka0s Item Search (2026-12-08)

Audited against standard **v2.127.0** (sibling checkout `../WowAddonStandards` at `969d90b`, provably
current), tree `0f302d6`. Prefix **`IS-`**, reused; new findings from `IS-26`. Grades follow AUDIT.md
step 5: impact, not rule strength. Evidence ids (`E-…`) resolve in `03_EVIDENCE.md`.

## Tally

Basis: the headline counts one row per **root** below; the second line adds the one `derived from`
dependent (IS-26.1). Recorded (ratified) deviations and the *Adoption items* list carry no grade and
count nowhere.

| Basis | High | Medium | Low | Info | Total |
|---|---:|---:|---:|---:|---:|
| **Headline (roots only)** | 0 | 2 | 6 | 4 | **12** |
| Including `derived from` dependents | 0 | 2 | 7 | 4 | **13** |
| **MUST failures, roots only** | 0 | 2 | 5 | 0 | **7** |
| MUST failures, including dependents | 0 | 2 | 6 | 0 | **8** |

The one non-MUST graded root is IS-33 (a SHOULD). The four Info rows name no failed MUST.

Recorded (ratified) deviations, excluded from every count: **1** standing (R-1). Two more rows sit in
the register and are stale (IS-32).

## Recorded deviations (accepted, not counted)

| ID | Rule | What | Register row | Decided | Status |
|---|---|---|---|---|---|
| R-1 | `launcher-§6` (*No default key*, *Labels*) | The Item Search key gets Ctrl-Alt-S at run time, once per character, only while the key is free; its label is the noun "Item Search" | `docs/ARCHITECTURE.md:231` | 2026-11-27 | **Stands.** Trigger not fired: no smoke report of the key taking a bound key (smoke IS-2 passed, ItemSearch#5), and `launcher.md` has not changed since v2.113.0. The same row covers the AUDIT options-ui (k) grep hit, `SetBinding` / `SaveBindings` (the one-time default, not a key editor, so not anti-pattern #98). E-R1 |
| ~~R-2~~ | `options-ui-§16`, `skinning-§6`, `skinning-§9` | The badge's and the block's size-only font rows | `docs/ARCHITECTURE.md:232` | 2026-11-28 | **Trigger fired** (v2.124.0, WowAddonStandards#24 closed). Not a recorded deviation any more: see IS-32. |
| ~~R-3~~ | `skinning-§7` (anti-pattern #107) | The size-only resize of `GameTooltip`'s own lines | `docs/ARCHITECTURE.md:233` | 2026-11-28 | **Trigger fired** (v2.124.0, WowAddonStandards#25 closed). Not a recorded deviation any more: see IS-32. |

## Root deviations

| ID | Section | Grade | MUST? | Description | Fix direction |
|---|---|---|---|---|---|
| IS-26 | `slash-commands-§7` (*Every timer, ticker and `OnUpdate` is canceled*, v2.127.0) | Medium | MUST | Seven `C_Timer.After` one-shots in five functions return no handle, so the stand-down cannot cancel them and each can wake after it: `modules/ItemSearch.lua:128` and `:130` (warm the adapter's indexes), `:151` (`IS.TryFull`), `:244` (the hover's deferred load); `modules/ItemSearchVerdictPanel.lua:290` (the breakdown retry) and `:405` (the panel's repaint throttle); `modules/ItemSearchWindow.lua:1005` (the uncached-item retry). Each body re-checks state, and the window's own comment says why it has to (`:997`, "C_Timer.After cannot be canceled"); v2.127.0 makes that the finding "whatever its body checks". The 2026-11-28 bundles cleared the same sites under the earlier text. | Arm each on a cancelable handle (`C_Timer.NewTimer`, or `NS.addon:ScheduleTimer`, which `CancelAllTimers` already takes at `core/ItemSearch.lua:143`) and cancel it in the owning module's `STAND_DOWN` step; the two zero-delay chains can share one module-level handle each. |
| IS-27 | `clients-§11` (*`ForeverDB_Full` only on the view's open*, v2.126.0) | Medium | MUST | `full.asked` is set by every window open (`IS.WantFull`, `modules/ItemSearch.lua:206-209`, called from `modules/ItemSearchWindow.lua:1024` and `:1077`) and never cleared (the stand-down clears `full.waitCombat` alone, `:431`). When that open could not load the base addon — test mode, where `IS.Ask` returns before loading (`:240`) — the next **tooltip hover** loads the base a frame later (`:244`, `deferredLoad`), and `IS.TryLoad` then schedules `IS.TryFull` (`:151`), which calls `LoadFull()` (`:197`). So a hover loads ForeverDB_Full (some 80 MB, `README.md:40`). The first-run skin picker previews in test mode (`core/SkinSetup.lua:228`, through `NS.ToggleTestMode`, `core/ItemSearch.lua:96-98`), so the path is reachable on a fresh install's first session. The file's own header says "The tooltip never asks for it" (`modules/ItemSearch.lua:34-35`). | Make the Full request belong to the open: clear `full.asked` when the window closes (or when test mode opened it), and have `IS.TryLoad` schedule `TryFull` only when the window is shown (`ISW.IsShown()`), else leave Full to the next open. Pin with a case: test-mode open, test mode off, hover, assert `LoadFull` not called. |
| IS-28 | `events-frames-taint-§10` (anti-pattern #131) | Low | MUST | A row's shift-click (`ISG.LinkItem`, `modules/ItemSearchGrid.lua:92-101`) calls `Compat.LinkInChat` (`core/Compat.lua:136-147`), which, with no chat box open, drives Blizzard's `ChatFrameUtil.OpenChat` (else `ChatFrame_OpenChat`). That function writes Blizzard frame fields under the addon's taint: `editBox.desiredCursorPosition`, `editBox.text`, `editBox.setText` (wow-ui-source `live`, E-HOOK10). Whether a protected path later reads them (a `/target` or `/cast` typed in that box) is **not confirmed**; filed as AUDIT.md's mechanical check reads it, graded latent. | Confirm in the client first (smoke: shift-click a row with no chat open, then type a secure slash command such as `/target player` in that box, in and out of combat). If blocked, insert only into an already-open box (`InsertLink`) and otherwise print "open chat first", or leave the link to the player's own shift-click. If clean, record the measurement in `docs/forever-quirks.md`'s own section and close this. |
| IS-29 | `packaging` (*ignore every root doc that is not for players*, v2.127.0) | Low | MUST | `.pkgmeta`'s `ignore:` list (`.pkgmeta:5-17`) has no `CLAUDE.md` and no `DEPENDENCIES.md`, so a packaged build would ship the agent brief and the toolchain contract. Packaging check (a) prints both (E-PKG). The v2.127.0 changelog names this addon among the three owing the two lines. Unpublished (`ItemSearch.toc:15`), so no download carries them yet. | Add `  - CLAUDE.md` and `  - DEPENDENCIES.md`, each with the template's reason comment. |
| IS-30 | `lint` (*MUST NOT carry a top-level `ignore`*, v2.127.0) | Low | MUST | `.luacheckrc:7` reads `ignore = { "212/self", "212/event" }` at the top level. Removed, the same run reports **5** warnings, all `W212 unused argument self`: `core/Database.lua:16,20` and `core/ItemSearch.lua:108,172,193` (E-LINT). | Delete line 7; add `files["core/Database.lua"] = { ignore = { "212/self" } }` and `files["core/ItemSearch.lua"] = { ignore = { "212/self" } }`, or drop the unused receivers. Re-run `luacheck .` to 0/0. |
| IS-31 | `documentation-§3` (Tier 2 `docs/forever-probes.md`, v2.127.0), `forever-quirks-§1` | Low | MUST | Clients is `Forever` and the addon carries unanswered probes, so `docs/forever-probes.md` is owed; it is absent and the `## Documentation map` has no row for it (neither *Present* nor *Not applicable*, `docs/ARCHITECTURE.md:188-201`). The own section of `docs/forever-quirks.md` carries the probes inline instead (`:322-334`), against `forever-quirks-§1`'s "cites the sheet". Of its three, two are unanswered (auction deposits `:328`, localized node names `:330`); the third (the first-use `LoadAddOn` raising no `ADDON_ACTION_BLOCKED`, `:331-334`) still reads "*Measured:* not yet" although smoke IS-4, which checks exactly that, passed on 2026-11-28 (`docs/smoke-tests.md:95-101`). | Write `docs/forever-probes.md` in the documentation-§3 shape (what to run, what to read, the code's safe default, an owner-only `Result:` line) for the two open probes; record IS-4's answer (its duration still unmeasured, if the owner keeps that as a probe); replace the inline list with a pointer; add the map row under Conditional. |
| IS-32 | `audit-review-history` (register rows: trigger fired, cited rule changed) | Low | MUST | Register rows R-2 (`docs/ARCHITECTURE.md:232`) and R-3 (`:233`) name their own re-check triggers, "the standard adding a size-only font shape" (WowAddonStandards#24) and "the standard ruling on reversible size-only touches of a shared frame" (WowAddonStandards#25). Both fired with v2.124.0: `options-ui.md:468` names the size-only row and says a register row ratifying one "retires at the addon's next audit", and `skinning.md:121` makes the reversible size-only resize not a restyle. Both issues are closed (E-REGISTER). The rows now assert live deviations that are not. | Delete both rows (the register is not frozen). Say once, beside the register, that v2.124.0 settled them. Owner note, not a finding: the badge also offers per-verdict text colors under one *Use the skin's colors* companion (`docs/ARCHITECTURE.md:232`), and §16's size-only bound says a row set offering a color takes the whole block; those swatches read as a per-verdict palette (`options-ui-§17`'s exemption), which is how the changelog could retire R-2 by name. If the owner reads them as the badge font's color instead, R-2 narrows to that part rather than retiring. |
| IS-33 | `documentation-§3` (*The shape of `docs/superpowers/`*) | Low | SHOULD | The one store file newer than the previous audit, `docs/superpowers/plans/2026-11-29-settings-reorg.md`, is a plan whose `<topic>` matches no spec (there is no `docs/superpowers/specs/`). Reported once, as v2.127.0 asks; it is history from here on. | No rename (the store is never renamed). The next piece of work writes `specs/<date>-<topic>-design.md` beside its plan. |
| IS-23 | `automated-tests-§4`, anti-pattern #51 | Info | — | Recurs. The newest record, `20261128-015157`, measured `da73c74`, **73** commits behind HEAD. Since then `tests/test_item_search_tip.lua` (1392 lines) is in the 1000–1500 band with no watch-list row, and `modules/ItemSearchTip.lua` (1279, down from 1390) still carries "peel next" for a peel already done (`modules/ItemSearchTipBadge.lua`). The checkpoint is the release and 0.1.0 is unreleased, so not a deviation. | At the release, `bash tests/_kit/run-automated-tests.sh --release 0.1.0`; rule on the new band row and the ItemSearchTip disposition then. |
| IS-34 | `localization-§5` (prose under `docs/`) | Info | — | Two frozen stores written since the previous audit spell British: `reorganisation` and `reorganise` (`docs/superpowers/plans/2026-11-29-settings-reorg.md:1,3`), `behaviour` (`docs/revendor/2026-12-01-v1.124.0/03_DECISIONS.md:54`, `04_EXECUTION_PLAN.md:11`). Both stores are frozen, so there is nothing to edit; no live doc and no shipped string has a hit (E-SPELL). | None to the files. The writers of the next bundle use US spelling. |
| IS-35 | `slash-commands-§7` (callback registrations, v2.127.0) | Info | — | Upstream question, not graded against the addon. The three AceDB profile callbacks (`core/ItemSearch.lua:176-187`) are a `CallbackHandler` registry that offers an unregister, which the new bullet reads onto literally ("another addon's or a `CallbackHandler` registry"). They answer the player's own profile switch, copy and reset, which must keep working while disabled (the profile carries `enabled`), and every addon in the collection keeps the same three. | Harvest note for WowAddonStandards: name the AceDB profile callbacks as setup that stays registered, like the slash dispatcher. |
| IS-36 | `options-ui-§17` vs `AUDIT.md` step 4 (c) | Info | — | Upstream wording gap. AUDIT.md (c) says "both rows carry `classColorSource`"; `options-ui.md:495` says the intent is "declared on the row". The addon declares it on the swatch (`settings/ItemSearchRows.lua:319`) and not on the `Use class color` bool (`:321`). The standard wins on what to check, so nothing is filed. | Harvest note: align the playbook with §17 (or §17 with the playbook). |

## Derived dependents (excluded from the headline tally)

| ID | Derived from | Section | Grade | MUST? | Description | Fix direction |
|---|---|---|---|---|---|---|
| IS-26.1 | IS-26 | `slash-commands-§7` (conformance step 4), `testing-§12` | Low | MUST | `tests/test_disabled.lua` step 4 (`:85-91`) and step 1's `T_on` (`:67-70`) count only a synthetic `ScheduleTimer(function() end, 5)` the test arms itself; none of the addon's own timers is armed before the disable, and the kit's timer mock does not count `C_Timer.After`. So the step goes green against the IS-26 shape and cannot go red for it. It does not graduate: same root cause, lower grade. | Once IS-26 lands, arm the real timers before the disable (a hover's deferred load, a panel event, an uncached item) and assert the module handles are canceled, with a `-- red under:` comment naming the `C_Timer.After` regression. |

## Adoption items (collated for owner review; no issue filed)

Owed at adoption or at the next re-vendor, so they carry no grade and count nowhere. Collected here
for one read rather than raised as issues.

| Item | Rule | State today | When it is owed |
|---|---|---|---|
| `LibKa0s-Recipes-1.0` in place of `core/RecipeReagentsForever.lua` (build 70938) and `core/GatherNodes.lua` | `library-stack-§7` (v2.127.0: a shape moved into the library from a host is owed by its source addon **at adoption**; its frozen copy is not #47 until then) | Not adopted. Already tracked as ItemSearch#8 (open, `state:triaged`), filed before this run. | At adoption, on the owner's schedule. |
| Re-vendor LibKa0s v1.124.1 to v1.128.0 | `library-stack-§5`, `testing-§15` (kit revision 71, `Kit.run{ afterSuite = fn }`) | Four tags behind the sibling (`../LibKa0s` at `v1.128.0-1`). A scheduling question, not compliance: both diffs are clean against the tag `CLAUDE.md` names. | At the next re-vendor (`/dev-copilot:wow-revendor-libka0s`). |
| Report seam (`D:Report`, LibKa0s#79) | `debug-logging-§15`, `library-stack-§7` | No host multi-line report found (`grep ':Report('` empty; diagnostics, `list` and `perf` are the library's). Nothing to move. | Only if a host report is added. |
| `Sim.Sample` named sample people (LibKa0s#104) | `preview-mode` rule 6 | No named sample person in the addon's code (`grep '"(Sample\|Mock)[a-z]+'` empty); test mode's creatures are invented `Sample …` names on items. | Not applicable today. |
| `LibKa0s-Glow-1.0`, `LibKa0s-Sim-1.0` | `library-stack-§7` | Not used; the roster's sim column is `none`. A non-adopter is not a finding. | Not owed. |

## Compliance confirmed (no entry)

Line endings (body byte-identical to the canonical CRLF body, 0 of 519 tracked files astray,
`test_eol` green); packaging (b) and (c); vendoring whole and diff-clean against v1.124.1, icon subset
exact, no sounds; provenance and icons lines in `CLAUDE.md`, none in README; README (H1, bare badge, no
logo, no inventory, no font text, no numbered list, skin verb, Reporting a bug, credits for all three
icon sets); Tier 1 docs, the four-table map with no orphan and no dangling row, no retired or
non-canonical filename, hub shape; Forever quirks block byte-identical to v2.127.0; `clients-§9` TOC
shape; the base addon's first-use load (`clients-§11`); bus constants and casing; `SafeRegisterEvent`;
no Blizzard-frame hook in the addon's code; no chat sent as the player (`events-frames-taint-§11`); no
client probe, so no `probe` verb owed; disabled state a real stand-down through one latch with two
holds, every event, message, AceTimer and `C_Timer.NewTimer` undone, the tooltip block unhooked, all ten
conformance steps present with `-- red under:` on 3, 6 and 10; slash surface per v2.57.0; diagnostics one
row, live while disabled, on the library; the four setup sites pass the `debug` sink; launcher (one
object, four entries, brand label, closure-backed minimap row); both key bindings; close wrapper; frame
layering; skinning adoption, preview mode `test`, test strip, library footer, `HeaderButtons`; tooltip
placement through `LibKa0s-Tooltip-1.0`; bar color class-color companion and `FollowColor` ladder;
size-only font rows; display characters in the safe set; `options-ui-§21` vocabulary; write paths named;
lint config excludes only `tests/_kit/` of the test tree; complexity sighted, 0 warnings, max CCN 15;
test badge equals the generated inventory; re-vendor store complete.
