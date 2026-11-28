# 05 — Execution plan: Ka0s Item Search (2026-11-28, second run)

The hand-off to the remediation pass. Gate on every commit (`CLAUDE.md`):
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`
(0/0), `python3 -m pytest -q tools/seeds` (0 failed). A step that adds or renames a case regenerates
`docs/test-cases.md` and the README badge in the same commit (testing-§5). Today's figures: 485 passed,
1 skipped, 486 total. No version bump, staging, commit or push without the owner's word.

Six Low roots and three Info rows, from `02_DEVIATIONS.md`. No High or Medium.

## Sprint 0 — the owner's rulings (no code)

- [ ] **O-1 (IS-17).** Pick (A) widen register row 2 to the three text-size rows, or (B) compose a Font
      block per element (`04_TECHNICAL_DESIGN.md`). The recommendation is (A).
- [ ] **O-2 (IS-18).** Pick: add *Use class color* beside *Bar color* (the default), or record a register
      row that rules the drop-chance bars a meaning color.

## Sprint 1 — settings vocabulary (IS-19, IS-20)

- [ ] **S1.1 (IS-19).** In `locales/enUS.lua`, `modules/ItemSearchVerdictTips.lua` (the auction help line) and
      `modules/ItemSearchWaypoint.lua` (the arrow tooltip's settings line), change `Settings › Item Search ›
      Item tooltip › Auction prices` to `Item Search > Item tooltip > Auction prices`, and `Settings › Item
      Search › Waypoints` to `Item Search > Waypoints`. Change keys and values together. Grep `tests/` for the
      old text.
- [ ] **S1.2 (IS-20).** In `locales/enUS.lua` and `settings/ItemSearchRows.lua` (the Auction prices sliders),
      change *Auction house cut %* to *Auction house cut (%)* and *Auction must beat vendor by %* to *Auction
      must beat vendor by (%)*. Update `docs/settings-panel.md`'s Auction prices row.
- [ ] **S1.3.** Gate; `tests/test_locale.lua` green both ways. One commit, `IS-19, IS-20`.

## Sprint 2 — Bar color's companion (IS-18, after O-2)

- [ ] **S2.1.** In `defaults/Profile.lua`, add `window.barClassColor = false`.
- [ ] **S2.2.** In `settings/ItemSearchRows.lua` (the `bars` subgroup), add `classColorSource = "player"` on
      `window.barColor`, then the *Use class color* row directly after it, then *Use the skin's color*.
      No `disabledIf` on the swatch. Update the swatch's tooltip ("not read while Use class color is on,
      except for its opacity").
- [ ] **S2.3.** In `modules/ItemSearchWindow.lua` (`readOpts` and `barColor`), resolve class, then skin, then
      swatch, through the library's class-color resolver, keeping the stored alpha.
- [ ] **S2.4.** Add cases for the row order and declaration (`tests/test_item_search_settings.lua`) and for the
      precedence, including an unresolvable class (`tests/test_item_search_window.lua`). Regenerate the
      inventory and the badge.
- [ ] **S2.5.** Update `docs/settings-panel.md`'s Bars row and `docs/schema.md`'s window block. Add a smoke
      line in `docs/smoke-tests.md` (class color on a hunter shows green bars). Gate. One commit, `IS-18`.
      (If O-2 chose the register row: write that row instead, citing `options-ui-§17`, and skip S2.1-S2.4.)

## Sprint 3 — the documents (IS-17, IS-21, IS-22)

- [ ] **S3.1 (IS-17, O-1 = A).** In `docs/ARCHITECTURE.md` `## Documented deviations` row 2, name
      `tooltip.labelSize`, `.headingSize` and `.bodySize` in *What differs*, give the reason (the tooltip's own
      face, sizes only), keep the Decided date or add today's for the widening, and widen the re-check trigger.
      If O-1 = B, open a plan instead: it is a feature.
- [ ] **S3.2 (IS-21).** Rewrite `docs/testing.md`'s `test_vendor_sync` sentence as a rule with no counts. Run
      `dev-copilot:sync-docs` over `docs/`.
- [ ] **S3.3 (IS-22).** Write `docs/revendor/2026-11-28-v1.120.0/` with `01_DELTA.md` (line 1
      `Delta: LibKa0s v1.119.0 -> v1.120.0`) and `05_SUMMARY.md`. Update the hub's "exist today" sentence. Then
      re-run AUDIT.md's re-vendor check: the unrecorded list must be empty.
- [ ] **S3.4.** Gate. One commit, `IS-17, IS-21, IS-22`.

## Sprint 4 — upstream and the release record (IS-23, IS-24, IS-25; Info)

- [ ] **S4.1 (IS-24).** File a WowAddonStandards issue on the options-ui-§5 / §21 case conflict over
      "Slash Commands", and add the IS-17 size-only font shape to the same harvest note.
- [ ] **S4.2 (IS-25).** File the LibKa0s testkit issue (`T.keybindThroughTab` mock argument) and cite its number
      in `docs/testing.md`'s kit-limit paragraph.
- [ ] **S4.3 (IS-23).** At the 0.1.0 release, run `tests/_kit/run-automated-tests.sh --release 0.1.0`. Rule on
      `tests/test_item_search_tip.lua`'s band row and replace `modules/ItemSearchTip.lua`'s "peel next" in the
      Disposition column.

## Done when

- `02_DEVIATIONS.md`'s six Low roots are each fixed, or have a register row the owner signed.
- The gate is green with the inventory and the badge in step.
- AUDIT.md's re-vendor check prints nothing.
- The next audit finds IS-17 to IS-22 closed. IS-23 closes at the release; IS-24 and IS-25 close when their
  upstream issues are filed and cited.
