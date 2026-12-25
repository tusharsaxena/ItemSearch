# CLAUDE.md — Ka0s Search Master

**Ka0s WoW addon.** Adheres to the **Ka0s WoW Addon Standard** —
https://github.com/tusharsaxena/WowAddonStandards

## Standards compliance (read first)

This repo is built to the **Ka0s WoW Addon Standard** (URL above). All development here — features,
refactors, doc changes — MUST conform to it. The standard is the source of truth for layout, TOC
shape, the Ace substrate, schema-driven settings, slash/prefix conventions, locales, Compat,
tests/lint, and doc structure.

**If a change would deviate from the standard, STOP and flag the deviation explicitly.** Do not
silently deviate and do not silently "fix" to match. Surface it and let the user decide which of
two things it is:

1. **An accepted deviation** — this addon intentionally differs; record it as a row in
   `docs/ARCHITECTURE.md` -> `## Documented deviations`, shaped
   `| Rule | What differs | Why | Decided | Re-check trigger |`, where Rule is the `filename-§N`
   reference. That register is the single home: a deviation not in it is not ratified.
2. **A change to the standard itself** — the standard's definition should evolve; the update
   belongs upstream in the WowAddonStandards repo, after which this addon conforms to the new rule.

When in doubt, treat standard conformance as a hard requirement and ask.

Start here, then read the docs:

- **`docs/ARCHITECTURE.md`** — module map, settings schema, message bus, slash surface, event
  wiring, taint notes, known limitations, documented deviations. What this addon actually is.
- **`docs/testing.md`** — how to verify: the headless harness, lint, and the green commit gate.
- Topic detail in `docs/` as needed (`scope.md`, `module-map.md`, `schema.md`, `settings-panel.md`,
  `data-flow.md`, `common-tasks.md`, `debug.md`, `forever-quirks.md`, `smoke-tests.md`, …),
  registered in `docs/ARCHITECTURE.md` -> `## Documentation map`.
- **`DEPENDENCIES.md`** — the toolchain contract: what to install to build, run, test or release.

Folder `SearchMaster`, slash `/sm` and `/searchmaster`, saved data `SearchMasterDB` and
`SearchMasterPerfDB`. Renamed from Ka0s Item Search on 2026-12-25 (ItemSearch#11); the `ItemSearch*` and
`NPCSearch*` feature modules keep their names, and nothing migrates (`docs/schema.md`).

**WoW Forever only** (roster Clients `Forever`, clients-§9): ForeverDB, the data source Search Master
reads, exists only on WoW Forever. The suite runs under the Forever kit profile only, pinned in-repo
by `tests/client_pin.lua`, so a bare run is Forever too. Green gate before every commit:
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed; clients-§6), the same with `--jobs auto`
(every suite stands on its own; `docs/testing.md` -> Suite order and `--jobs`),
and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0). Search Master owns no seed data: the
recipe table and the gathering nodes are LibKa0s-Recipes-1.0's (ItemSearch#8), gated in LibKa0s. The kit bounds the suite on load;
`luacheck` loads no kit, so it runs through the bounded runner (testing-§15). Never edit `libs/` or
`tests/_kit/` (vendored; re-vendor instead). Never auto-stage/commit/push and never bump the version
without an explicit instruction.

Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.142.0 (MIT).
LibKa0s icons: all (icon browser).
LibKa0s forever: yes.
