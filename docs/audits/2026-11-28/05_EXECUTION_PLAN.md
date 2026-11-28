# 05 — Execution plan: Ka0s Item Search (2026-11-28)

Ordered, checkable steps for the remediation engagement. Each step names its deviation ID(s) from
`02_DEVIATIONS.md` (16 roots, 17 with the one dependent; 9 root MUST failures). Green gate after every
step: `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` (0 failed),
`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `python3 -m pytest -q tools/seeds`.
Regenerate `docs/test-cases.md` and the README `[tests]` badge whenever the case count moves.

## Sprint 1 — the one runtime decision

- [ ] **S1.1 (IS-01)** Owner chooses Option A (load on first ask) or Option B (register row + upstream
      note), per `04_TECHNICAL_DESIGN.md`.
- [ ] **S1.2 (IS-01, Option A)** `modules/ItemSearch.lua`: remove the login arm; add the first-ask path
      from the tooltip post call (deferred one frame) and the window's first open; keep the combat wait.
      Tests: "login loads nothing", "first hover asks once", "combat defers the ask". Perf scenario for
      the first-hover path.
- [ ] **S1.2′ (IS-01, Option B)** Add the `clients-§11` row to `docs/ARCHITECTURE.md` →
      `## Documented deviations`; file the WowAddonStandards note.
- [ ] **S1.3 (IS-01.1)** README "How it works" bullet 1, `docs/performance.md` Budget,
      `core/ForeverDBSetup.lua:9-10` and the `modules/ItemSearch.lua` header updated to whichever option
      landed.

## Sprint 2 — tests that can go red

- [ ] **S2.1 (IS-02)** Add the "no color row carries `disabledIf`" case (red first), then narrow the
      wrap in `settings/ItemSearchArrowRows.lua` (or move the subgroup to `shownWhen`). Tooltip line on
      the three color rows.
- [ ] **S2.2 (IS-07)** `tests/test_disabled.lua` step 8: press both binding buttons, disabled and under
      the perf hold alone, with a `-- red under:` comment.
- [ ] **S2.3 (IS-08)** `tests/test_surface_parity.lua`: ForeverDB (and Verdict) parity cases; confirm
      `core/ForeverDBSetup.lua:15` now states a fact.

## Sprint 3 — docs and annotations (one commit per file group)

- [ ] **S3.1 (IS-03, IS-04)** README Usage paragraph (`README.md:26`): bare search argument; name
      General → Keybindings. De-AI pass on the edit.
- [ ] **S3.2 (IS-05)** `docs/slash-dispatch.md` gains the `search` row; `docs/ARCHITECTURE.md:160`
      trigger cell written as a rule or dated figure.
- [ ] **S3.3 (IS-10)** `docs/ARCHITECTURE.md:203-205` census sentence dated, pointing at
      `RESULTS.md`'s band table.
- [ ] **S3.4 (IS-09)** `docs/forever-quirks.md` own section rewritten (open probes with "assumed").
- [ ] **S3.5 (IS-06)** `ItemSearch.toc` comments at `:109`, `:116-117`, `:134-135` name the
      `NS.FEATURE_EVENTS` appends (or rule them Conventional with the reason); optional loadorder pin.
- [ ] **S3.6 (IS-11)** `.pkgmeta` ignores `.pytest_cache`.
- [ ] **S3.7 (IS-16)** Fix the `dw.tipRule` comment (`modules/ItemSearchTip.lua:116`); schedule the
      `.dw*` field renames with each file's next feature touch.

## Sprint 4 — release gate

- [ ] **S4.1 (IS-13)** LibKa0s v1.119.0 tagged (IS-G1); `git -C ../LibKa0s fetch --tags`; suite shows
      both `test_vendor_sync` cases **PASS** (not SKIP).
- [ ] **S4.2** Fresh automated-test bundle at HEAD (`bash tests/_kit/run-automated-tests.sh` through
      `ka0s-bounded`), clean tree; its `ANALYSIS.md` carries `## Preview and simulation data` (the
      release re-look, preview-mode), since the addon has a test mode.
- [ ] **S4.3** `dev-copilot:sync-docs` run; then the release.

## Owner rulings and upstream notes (no code)

- [ ] **O.1 (IS-14)** Keep or rename the real creature names in test mode's canned set.
- [ ] **O.2 (IS-12)** Upstream: documentation-§3's frozen-store list gains the clients-§10 seed
      bundle store.
- [ ] **O.3 (IS-15)** Upstream: clients-§11's gate and Retail-profile test, read for a `Forever` row.
- [ ] **O.4 (IS-01, if Option B)** Upstream: a sanctioned deferred warm-load shape for data addons.
