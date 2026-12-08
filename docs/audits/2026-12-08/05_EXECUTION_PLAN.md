# 05 — Execution plan: Ka0s Item Search (2026-12-08)

Ordered, checkable steps for the remediation engagement, keyed to `02_DEVIATIONS.md`. Gate after every
step, as `CLAUDE.md` writes it: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed),
`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `python3 -m pytest -q tools/seeds`. When a
case is added, regenerate `docs/test-cases.md` (`lua tests/run.lua --list > docs/test-cases.md`) and the
README badge with it.

Counts carried from `02_DEVIATIONS.md`: **12 roots** (Medium 2, Low 6, Info 4), **13 with the one
dependent**; **7 MUST failures** among the roots, 8 with the dependent.

## Sprint 1 — config (no runtime change)

- [ ] **S1.1 (IS-29)** Add `CLAUDE.md` and `DEPENDENCIES.md` to `.pkgmeta`'s `ignore:` with their reason
      comments. Check: AUDIT.md's packaging (a) prints nothing.
- [ ] **S1.2 (IS-30)** Delete `.luacheckrc:7`; add the per-file `212/self` stanzas for
      `core/Database.lua` and `core/ItemSearch.lua` (or drop the five unused receivers). Check:
      `luacheck .` 0 warnings / 0 errors in 105 files.

## Sprint 2 — the Full load and the timers (runtime)

- [ ] **S2.1 (IS-27)** Write the failing case first: test-mode open, test mode off, hover, next frame →
      base loaded, `LoadFull` not called; then a window open → `LoadFull` called once. Confirm it is red.
- [ ] **S2.2 (IS-27)** Gate `IS.TryLoad`'s `TryFull` scheduling on the window being shown; clear
      `full.asked` on `ISW.Close` and in the `STAND_DOWN` step; leave the combat retry alone. S2.1 green.
- [ ] **S2.3 (IS-26)** Replace the seven `C_Timer.After` sites with handles (`C_Timer.NewTimer` or
      `NS.addon:ScheduleTimer`), each canceled in its module's `STAND_DOWN` step (a new step in
      `modules/ItemSearchVerdictPanel.lua`; `ISW.Close` for the window's retry). Check:
      `grep -rn 'C_Timer.After' core modules settings` prints comments only.
- [ ] **S2.4 (IS-26.1)** Make `tests/test_disabled.lua` steps 1 and 4 arm the addon's own timers before
      the disable and assert they are canceled, with a `-- red under:` comment; confirm the step goes red
      when one site is put back to `C_Timer.After` (check whether the kit's mock counts `C_Timer.After`;
      if not, note it for LibKa0s rather than patching `tests/_kit/`).
- [ ] **S2.5** Sync `docs/data-flow.md` (the stand-down's timer list, the Full load) and
      `docs/performance.md`'s Full paragraph with S2.2–S2.3.

## Sprint 3 — docs and the register

- [ ] **S3.1 (IS-31)** Write `docs/forever-probes.md` (auction deposits, localized node names; owner-only
      `Result:` lines). Record smoke IS-4's answer in `docs/forever-quirks.md`'s own section and replace
      the inline probe list with a pointer to the sheet. Add the Conditional row to the hub's map.
      Check: every `.md` under `docs/` outside the frozen stores has exactly one map row.
- [ ] **S3.2 (IS-32)** Delete register rows R-2 and R-3 (`docs/ARCHITECTURE.md:232-233`) and add the
      one-sentence "settled upstream by v2.124.0" note beside the register, unless the owner rules the
      badge's per-verdict colors are its font color (then narrow R-2 instead).

## Sprint 4 — owner in-client (blocks IS-28's code)

- [ ] **S4.1 (IS-28)** Add the chat-link smoke check to `docs/smoke-tests.md` and ask the owner to run it
      on WoW Forever (row shift-click with chat closed, then `/target player` in that box, in and out of
      combat). The agent never fills the `Result:`.
- [ ] **S4.2 (IS-28)** On the result: clean → cite it in `docs/forever-quirks.md`'s own section; blocked
      → make `Compat.LinkInChat` insert only into an open box and print a line otherwise, with a suite
      case and a README update.

## At the 0.1.0 release (not part of this remediation)

- [ ] **R.1 (IS-23)** `bash tests/_kit/run-automated-tests.sh --release 0.1.0` from a clean tree; rule on
      `tests/test_item_search_tip.lua`'s band row and replace `modules/ItemSearchTip.lua`'s "peel next".

## No action in this repo

- **IS-33, IS-34** — frozen stores; the next spec/plan pair follows the shape and US spelling.
- **IS-35, IS-36** — upstream harvest notes for WowAddonStandards.
- **Adoption items** (`02_DEVIATIONS.md` → *Adoption items*): collated there for the owner's review,
  not raised as issues by this run. `LibKa0s-Recipes-1.0` is already tracked as ItemSearch#8; the
  re-vendor to `LibKa0s v1.128.0` is the next `/dev-copilot:wow-revendor-libka0s` run.
