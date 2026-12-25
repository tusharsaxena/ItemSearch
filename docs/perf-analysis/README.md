# Perf analysis — Ka0s Search Master

The standing store of **in-game** performance captures (performance-§8). Each capture is a frozen
bundle `docs/perf-analysis/<YYYYMMDD-HHMMSS>/`, stamped in local time from the record's own
timestamp, holding three artifacts:

- `report.md` — the report the player copied out of the client after `/sm perf finish`;
- `dump.json` — the verbatim one-line JSON capture from the same run (`SearchMasterPerfDB`; schema:
  LibKa0s-Perf-1.0's capture contract, `docs/api/Perf` in the LibKa0s repo);
- `ANALYSIS.md` — the write-up.

Bundles are produced by `/dev-copilot:wow-perf-analysis` from a real client paste, never assembled
from the offline scenarios or the source, and never edited after they are written. Offline runs live
in [`docs/automated-tests/`](../automated-tests/README.md) (automated-tests-§7).

## Taking a capture

In game: `/sm perf` shows the steps; start, play the scenario, then `/sm perf finish` and copy the
report and the dump out of the panel.

## Capture index

| Stamp | Addon version | Label | What it measured | Bundle |
|---|---|---|---|---|
| `20261210-122253` | 0.1.0 | `2026-12-10 12:20` | First in-game capture, WoW Forever (interface 16001). Solo level-48 hunter, Desolace, 46.0 s active arm: **no bucket fired** (`buckets: {}`), so **0 ms/s** accounted: no item tooltip was hovered and the window was not opened, and the addon's combat path went unexercised. Delta −1.08 ms/frame is **backwards** (suspended arm slower): the environment, not the addon. | [20261210-122253](20261210-122253/ANALYSIS.md) |
