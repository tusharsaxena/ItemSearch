# 04 — Technical design: Ka0s Item Search (2026-11-28)

Remediation design for the deviations in `02_DEVIATIONS.md`, keyed by ID. The addon is close to
born-compliant; one finding touches runtime behavior (IS-01), the rest are documentation, test or
annotation work. Nothing here touches `libs/` or `tests/_kit/`.

## IS-01 (+ IS-01.1) — ForeverDB loaded at login (`clients-§11`, Medium)

**The decision comes first, and it is the owner's.** The login-time load is a deliberate owner ruling
(Item Search spec §2, quoted at `modules/ItemSearch.lua:5`), and it trades a 12 MB login-time load for
a hitch-free first hover. The standard says the opposite and holds no carve-out. Two shapes close it:

**Option A — conform (load on first ask).**
- `modules/ItemSearch.lua`: drop `IS.Arm()` from `OnItemSearchWorld`; drop the `NS.STAND_UP` arm.
  Add `IS.Ask()` that does what the timer callback does today (`IS.TryLoad()`, combat-deferred via the
  existing `load.waitCombat` + `OnItemSearchRegen`).
- Call sites for the first ask: the tooltip post call (`modules/ItemSearchTip.lua`'s `IST.OnTooltip`,
  on the first item tooltip whose block would draw) and the window's first open
  (`modules/ItemSearchWindow.lua`, next to `IS.WantFull`). The tooltip ask must be the first-hover
  load only; afterwards `IS.State()` is "loaded" and nothing reloads.
- The first hover then shows a "loading" line or nothing (the State machine already has `"loading"`),
  and the block appears on the next hover once indexes have warmed over the following frames.
- Risk: a ~12 MB load inside a tooltip post call can hitch one frame; defer it with
  `C_Timer.After(0, IS.TryLoad)` from the post call so the tooltip itself is never blocked.
  The `windowRender`/`tooltipBlock` brackets measure the hitch; add a perf scenario for "first hover,
  load pending".
- Tests: replace the "login arms the timer" cases with "login loads nothing" (assert `Available` not
  called after `PLAYER_ENTERING_WORLD` + timers fired) and "first hover asks once, combat waits".
- Docs (IS-01.1): README "How it works" first bullet, `docs/performance.md` Budget, the header of
  `modules/ItemSearch.lua` and `core/ForeverDBSetup.lua:9-10`.

**Option B — ratify and raise upstream.** Add a `## Documented deviations` row:
`| clients-§11 | ForeverDB loads 5 s after login, out of combat, while the tooltip block or window is on | owner ruling, Item Search spec §2: a first hover must not hitch | <date> | the standard rules on a deferred post-login warm load, or a perf capture shows the login load costs more than the hover hitch |`
and file a WowAddonStandards note proposing a sanctioned "deferred warm load" shape (login + N s,
out of combat, only while the consuming feature is switched on), since every ForeverDB consumer will
meet the same trade-off. IS-01.1 then becomes a doc touch-up only (performance.md states the
warm-load cost as the first-use figure).

Either way the change lands in one commit with its tests and docs.

## IS-02 — `disabledIf` on the arrow's color rows (`options-ui-§17`, Low)

`settings/ItemSearchArrowRows.lua:111-118`: inside the loop, keep the library's own `disabledIf` as is
for `row.type == "color"` (the library composes none on those) and apply `dimmed(...)` only to the
other types. Add to the three color rows' tooltip "Not read while TomTom draws the way." The
cleaner alternative, if the owner prefers it, is a `shownWhen` on the whole *Waypoint arrow* subgroup
(options-ui-§22): rows that describe the arrow are not drawn while the Waypoints choice resolves to
TomTom. Test: extend `tests/test_item_search_settings.lua` with "no color row on the Item Search page
carries `disabledIf`" (iterate `NS.SchemaRuntime` rows; red under the current wrap).

## IS-03, IS-04 — README (`documentation-§1`, `launcher-§6`, Low)

One README edit, then the de-AI pass:
- `README.md:26`: `` `/is search <name or id>` `` → `` `/is search` followed by an item name or id ``.
- Same paragraph: "…pick your own under Options, Keybindings, Ka0s Item Search, on the General
  page's Keybindings tab, or on the Item Search settings page."
- Also check `docs/settings-panel.md`'s launcher row names the binding (launcher-§6 *Documented*);
  it does (`docs/settings-panel.md:51`), no change.

## IS-05, IS-09, IS-10 — doc sync (`documentation-§5`, Low)

- `docs/slash-dispatch.md`: add `| \`search\` | \`NS.ItemSearchWindow\` search (opens the window on the query) | refused |`
  in declaration order (after `toggle`).
- `docs/ARCHITECTURE.md:160`: "eight or more (21 at 2026-11-28)" or "eight or more; the table is
  `settings/Slash.lua` → `NS.COMMANDS`".
- `docs/ARCHITECTURE.md:203-205`: replace the "about N lines" sentence with "Nothing is over the cap
  (measured 2026-11-28); the 1000–1500 band is `docs/automated-tests/RESULTS.md` → *Files by
  layout-§1 band*."
- `docs/forever-quirks.md` own section: drop the scaffold sentence; list as open probes, each with
  "assumed, not measured": the auction deposit rates, and the English-keyed gathering-node names on a
  localized client. Do not restate any catalog entry.
- Run `dev-copilot:sync-docs` before the release as the section asks.

## IS-06 — TOC annotations (`toc-file-§5`, Low)

Extend three comments in `ItemSearch.toc`:
- `:109` (`modules\ItemSearchLearn.lua`): "…; appends NS.FEATURE_EVENTS rows on shared events
  (TRADE_SKILL_SHOW, PLAYER_REGEN_ENABLED): the dispatcher runs a shared event's rows in TOC order."
- `:116-117` (`modules\ItemSearchVerdict.lua`) and `:134-135` (`modules\ItemSearchVerdictPanel.lua`):
  the same clause naming their shared events.
If the owner rules the order irrelevant (each row is `pcall`ed and independent), say so in the
comment instead ("Conventional for its FEATURE_EVENTS rows: order-independent, each under pcall").
`tests/test_loadorder.lua` may pin that every file that appends to `NS.FEATURE_EVENTS` carries the
token `FEATURE_EVENTS` in its TOC comment block.

## IS-07 — conformance step 8 (`slash-commands-§7`, Low)

`tests/test_disabled.lua:254`: iterate both binding buttons (`NS.Window.__toggleButton` and the key's
button, `_G[NS.Window.KEY_BUTTON]` or an exposed `NS.Window.__keyButton`), asserting while disabled:
nothing shown, one refusal line, zero writes. Repeat the second loop under the perf hold alone with
the capture line. Keep the existing `tests/test_item_search_key.lua:140` case. The `-- red under:`
comment: "a key press that skips `NS.StoodDownRefusal`".

## IS-08 — missing parity cases (`performance-§1`, Low)

`tests/test_surface_parity.lua`: add
`test("parity: the ForeverDB stand-in answers every adapter member", function() T.assertSurfaceParity(loadDegraded().ForeverDB, "LibKa0s-ForeverDB-1.0", { "MODULES", "__reset" }) end)`
and, where `loadDegraded()` exposes them, the Verdict lib and instance stubs. Then the comment at
`core/ForeverDBSetup.lua:15` is true.

## IS-13 — the untagged provenance (`documentation-§2`, Low)

No addon code change. Release ordering: cut LibKa0s v1.119.0 from the itemsearch branch (plan step
IS-G1), fetch tags into `../LibKa0s`, re-run the suite and require `test_vendor_sync`'s two cases to
**pass**, not skip, before any ItemSearch release record is written.

## Info items

- IS-11: one `.pkgmeta` line `  - .pytest_cache   # dev-only: pytest's cache from the seed gate`.
- IS-12, IS-15: upstream notes to WowAddonStandards (harvest), no addon change.
- IS-14: owner ruling; if renamed, change only `modules/TestMode.lua:41-44` and the tests that name
  the creatures.
- IS-16: opportunistic renames; the `dw.tipRule` comment fix is one line.

## Ordering constraints

- IS-01's decision gates IS-01.1 and the README edit; batch IS-03/IS-04 into the same README pass so
  the de-AI pass runs once.
- IS-13 is a release gate: it blocks the first release, not commits.
- IS-02 and IS-07 each add a falsifiable test; land each test with its fix.
