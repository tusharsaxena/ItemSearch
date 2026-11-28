# 02 — Deviations: Ka0s Item Search (2026-11-28)

Audited against standard **v2.121.0** (roster row from the v2.121.1 worktree; no rule applied here
differs between the two). Prefix **`IS-`**, first assignment. Grades follow AUDIT.md step 5: impact,
not rule strength. Evidence ids (`E-…`) resolve in `03_EVIDENCE.md`.

## Tally

| Basis | High | Medium | Low | Info | Total |
|---|---:|---:|---:|---:|---:|
| **Headline (roots only)** | 0 | 1 | 10 | 5 | **16** |
| Including `derived from` dependents | 0 | 1 | 11 | 5 | **17** |
| **MUST failures, roots only** | 0 | 1 | 8 | 0 | **9** |
| MUST failures, including dependents | 0 | 1 | 9 | 0 | **10** |

Recorded (ratified) deviations, excluded from every count above: **1** (R-1, `launcher-§6`).

## Recorded deviations (accepted, not counted)

| ID | Rule | What | Register row | Decided | Status |
|---|---|---|---|---|---|
| R-1 | `launcher-§6` (*No default key*, *Labels*) | The Item Search key gets Ctrl-Alt-S at run time, once per character, only while the key is free; its label is the noun "Item Search" | `docs/ARCHITECTURE.md:199` | 2026-11-27 | Evidence resolves; re-check trigger not fired. Stands. |

## Root deviations

| ID | Section | Grade | MUST? | Description | Fix direction |
|---|---|---|---|---|---|
| IS-01 | `clients-§11` | **Medium** | MUST | ForeverDB (~12 MB) is loaded from a login-event path: `PLAYER_ENTERING_WORLD` arms a 5 s timer whose callback calls the adapter's `Available()`, then warms two indexes — on every login, whether or not the player ever hovers an item or opens the window. §11: "MUST load it only when a feature first asks, never at login … no file-load, OnInitialize, OnEnable or login-event path makes a lookup." No register row ratifies the owner's "a few seconds after login" ruling. | Either move the first `Available()` to the first feature ask (first tooltip post call with an item / first window open, combat-deferred as today), or record the owner ruling as a register row and raise the "warm load after login" case upstream (WowAddonStandards) since hover-time loading of 12 MB is a visible hitch. |
| IS-02 | `options-ui-§17` (anti-pattern #74) | Low | MUST | `settings/ItemSearchArrowRows.lua` wraps **every** row LibKa0s-WaypointArrow-1.0 composes with a `disabledIf` (dimmed while TomTom draws), including its three color rows (Far, Near, text color). A color row MUST NOT carry `disabledIf`. | Skip `row.type == "color"` in the wrap (keep the dim on the other rows) and say it in the color rows' tooltip, or hide the whole arrow subgroup with `shownWhen` while TomTom draws (options-ui-§22). |
| IS-03 | `documentation-§1` | Low | MUST | The README carries an angle-bracket placeholder, `` `/is search <name or id>` `` (`README.md:26`), which CurseForge strips (players read `/is search`). | Write it bare: `` `/is search name or id` `` (or "`/is search` followed by a name or an id"). De-AI pass on the edit. |
| IS-04 | `launcher-§6` (*Documented*) | Low | MUST | README Usage names Options → Keybindings → Ka0s Item Search and "the Item Search settings page", but not the second place the rule names, the General page's Keybindings tab (which exists, `settings/General.lua:145`). | Name General → Keybindings in the same sentence (the Item Search page's tab may stay as a third place). |
| IS-05 | `documentation-§5`, `documentation-§3` (Tier 2 `slash-dispatch.md`) | Low | MUST | `docs/slash-dispatch.md`'s verb table omits `search`, and the hub's Conditional row reads "20 commands in `NS.COMMANDS`"; the table has **21** rows (`settings/Slash.lua:32-64`). | Add the `search` row (handler, "refused" while disabled) and correct the trigger cell, as a rule rather than a bare count ("eight or more: 21 at <date>"). |
| IS-06 | `toc-file-§5` | Low | MUST | Three `modules/` lines whose files append handlers to `NS.FEATURE_EVENTS` on **shared** events — `ItemSearchLearn.lua` (`TRADE_SKILL_SHOW`, `PLAYER_REGEN_ENABLED`), `ItemSearchVerdict.lua` and `ItemSearchVerdictPanel.lua` (`QUEST_LOG_UPDATE`, `BAG_UPDATE_DELAYED`, …) — are annotated only for their file-scope reads; none names the TOC-ordered table it appends to or what must come first. The dispatcher runs shared rows in append order. | Annotate each line ("appends NS.FEATURE_EVENTS rows on shared events; dispatcher order = TOC order"), as `modules\ItemSearch.lua` and `core\VerdictSetup.lua` already do — or, if the owner rules the order irrelevant, mark them *Conventional* with that reason. |
| IS-07 | `slash-commands-§7` (*The conformance test*, step 8) | Low | MUST | `tests/test_disabled.lua` step 8 presses only the Show-window binding button (`NS.Window.__toggleButton`); the second binding (the Item Search key button) is pressed while disabled only outside the conformance suite (`tests/test_item_search_key.lua:140`) and is never pressed under the `perf` hold alone. | Add `NS.Window.__keyButton` (or its equivalent) to step 8's loop, disabled and under the perf hold alone, asserting the same one-line refusal and zero writes/shows. |
| IS-08 | `performance-§1` (stub coverage), `testing-§12` | Low | — | `core/ForeverDBSetup.lua:15` says "tests/test_surface_parity.lua holds it to the live surface"; no such case exists. The stub is complete today (E-STUB), so nothing crashes, but a new adapter member would go unguarded. Same gap for the Verdict, Tooltip, WaypointArrow, Pool, Env, Media and Skin stubs, none of which has a parity case. | Add `T.assertSurfaceParity(loadDegraded().ForeverDB, "LibKa0s-ForeverDB-1.0", {"MODULES","__reset"})` (and the Verdict instance stub), or correct the comment. |
| IS-09 | `documentation-§5` | Low | MUST | `docs/forever-quirks.md`'s own section still reads "The scaffold makes no client call of its own beyond the window, the key binding and the library seams" — written at the IS-C2 scaffold; the ported feature now publishes 49 compat shims and the hub records an unmeasured Forever behavior (auction deposits assumed, `docs/ARCHITECTURE.md:137-138`). | Rewrite the own section: list the Forever-specific reads the port relies on (deposits assumed, localized node names) as open probes with the build, or say "none measured yet" without the stale scaffold claim. |
| IS-10 | `documentation-§5` (SHOULD), `documentation-§6` | Low | SHOULD | Undated hand counts in the live hub: the cap census "about 1380 lines" / "about 1100 each" / "1025" (`docs/ARCHITECTURE.md:203-205`; measured 1386/1106/1119/1025) and the "20 commands" trigger cell. The census's "nearest" list also omits `tests/test_item_search_window.lua` (1087), which the cap binds. | Write counts as a rule or a dated figure ("as measured on 2026-11-28"); point at `docs/automated-tests/RESULTS.md`'s band table rather than restating it. |
| IS-13 | `documentation-§2` item 6, `library-stack-§7`, `testing-§11` | Low | MUST | The provenance line names **LibKa0s v1.119.0**, a tag not yet cut in the library (`../LibKa0s` has `v1.118.0`; the release record sits on the itemsearch branch). `tests/test_vendor_sync.lua` therefore **skips** both byte-identity comparisons. The payload matches the pre-tag tree (E-VENDOR), so nothing drifts today, but the gate is not measuring. | Cut LibKa0s v1.119.0 (plan step IS-G1) before the addon's release; re-run the suite and confirm both vendor-sync cases pass, not skip. |
| IS-11 | `packaging` | Info | — | Check (b) prints `UNACCOUNTED — .pytest_cache`: an untracked, self-ignored directory the seed gate's `pytest` writes at the repo root. The packager builds from git, so nothing ships; the check still names it. | Add `.pytest_cache` to `.pkgmeta`'s ignore list with a "dev-only: pytest cache" comment, or run pytest with `-p no:cacheprovider` in the gate line. |
| IS-12 | `documentation-§3` (frozen-store list) | Info | — | The hub names `docs/seed-research/<date>-<flavor>/` as frozen and out of the map (`docs/ARCHITECTURE.md:191`), but documentation-§3's upstream list of frozen stores does not include it, though clients-§10 creates such bundles under `docs/`. The repo's reading is sensible; the standard has a gap. | Upstream: add the clients-§10 seed bundle store to documentation-§3's list (harvest note). No addon change. |
| IS-14 | `preview-mode` (sample data), `clients-§10` | Info | — | Test mode's shipped canned reader uses real creature names ("Riverpaw Scout", "Old Murk-Eye", with their real levels and elite rank) against invented ids (`modules/TestMode.lua:41-44`), documented in the file header (`:11-12`). clients-§10 describes a fixture as using "made-up names"; preview-mode's rules bind sample *people*. Not graded as a breach. | Owner ruling: keep (game facts, invented ids) or rename to obviously invented creatures. |
| IS-15 | `clients-§11` vs `clients-§9`/`clients-§6` | Info | — | §11 asks a ForeverDB feature to carry `clients = { "forever" }` and a Retail-profile absence test; a Forever-only addon is TOC-gated, runs its suite Forever-only (§6) and "SHOULD NOT read the client" (§9). Item Search follows §9 (no declaration, `docs/ARCHITECTURE.md:53-56`), which this audit reads as compliant. | Upstream: state that a `Forever` row's TOC gate satisfies §11's gate and its Retail test. |
| IS-16 | `naming-cheatsheet` (hygiene) | Info | — | 61 Drop Watcher-era `dw`-prefixed private frame fields (`.dwHot`, `.dwTip`, `.dwSectionList`, …) in 5 files, and a stale comment naming the token `dw.tipRule` (`modules/ItemSearchTip.lua:116`) where the owner tokens are `is.*`. | Rename opportunistically (`.isHot` or plain names) with the next touch of each file; fix the comment. |

## Derived dependents (excluded from the headline tally)

| ID | Derived from | Section | Grade | MUST? | Description | Fix direction |
|---|---|---|---|---|---|---|
| IS-01.1 | IS-01 | `documentation-§1` item 6 / `clients-§11` (`docs/performance.md` records first-use load) | Low | MUST | README "How it works" ("ForeverDB loads a few seconds after you log in … a tooltip or a search never loads it", `README.md:40`) and `docs/performance.md`'s Budget ("loads once, five seconds after login", `:40`) describe the login load as the design; §11 requires `performance.md` to record the data addon's *first-use* load. | Rewrite both in the same change that closes IS-01 (or that records its register row). |

No dependent graduates: IS-01.1 is doc-only, lower-graded than its root, and not reachable apart from it.

## Compliance confirmed (no entry)

Line endings (body byte-identical, 0 strays, gate present); packaging (a)/(c); vendoring whole and
diff-clean; icon subset exact and credited; no sounds; disabled state is a real stand-down through
one latch with two holds, suite steps 1–6, 9, 10 green with `-- red under:` on 3, 6, 10; slash
surface per v2.57.0 (every reserved verb live, `skin` and feature verbs refused on one line, perf
hold answers its own line); diagnostics (one row, no alias, live while disabled); launcher (one
object, four entries per column, brand label, closure-backed minimap row); key bindings (category,
no default attribute, Keybindings tab last on General, defaults tooltip ends with
`KEYBINDS_UNCHANGED`); close wrapper; frame layering; skinning adoption and preview mode `test`;
tooltip placers; display characters within the safe set; Tier 1/Tier 2 docs and the four-table map;
forever-quirks block byte-identical to v2.121.0; complexity sighted, 0 warnings.
