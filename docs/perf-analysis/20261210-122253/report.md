# Capture — 20261210-122253

What the client printed, copied out of the debug console after `/is perf finish`. The report, the
run log and the dump line are unedited. The report ends at the bucket table's header row: no bucket
fired during the recorded windows, so the library printed no bucket rows and no `(buckets nest: …)`
footer. The JSON record the summary was built from is beside it in [`dump.json`](dump.json).

## The report

```
12:22:53 | [Perf] capture: 2026-12-10 12:20  (ItemSearch, schema 2, v0.1.0)
12:22:53 | [Perf] who:       Traxex-, level 48 Hunter Hunter
12:22:53 | [Perf] where:     Desolace
12:22:53 | [Perf] group:     solo
12:22:53 | [Perf] active:       46.0s    9429 frames   205.0 fps    4.88 ms/frame
12:22:53 | [Perf] suspended:    37.4s    6272 frames   167.9 fps    5.96 ms/frame
12:22:53 | [Perf] delta:                                                   -1.08 ms/frame
12:22:53 | [Perf]
12:22:53 | [Perf] bucket            calls   total ms       ms/s    max ms
```

## The run log

The capture's provenance (`performance-§7`): both arms combat-gated, arm B genuinely suspended, no
`/reload` between them. Kept with the client's own `HH:MM:SS | [Tag]` prefixes.

```
12:20:56 | [Perf] run started — 2026-12-10 12:20
12:20:56 | [Perf] who:       Traxex-, level 48 Hunter Hunter
12:20:56 | [Perf] where:     Desolace
12:20:56 | [Perf] group:     solo
12:20:56 | [Perf] perf run STARTED — 2026-12-10 12:20
12:20:58 | [Perf] experiment A armed (addon active) — waiting for combat
12:21:03 | [Perf] Experiment A RECORDING — combat started
12:21:49 | [Perf] Experiment A ENDED — 46.0s, 9429 frames, 205.0 fps
12:21:51 | [Perf] addon SUSPENDED — inert
12:21:51 | [Perf] experiment B armed (addon SUSPENDED) — waiting for combat
12:22:03 | [Perf] Experiment B RECORDING — combat started
12:22:40 | [Perf] Experiment B ENDED — 37.4s, 6272 frames, 167.9 fps
12:22:53 | [Perf] run finished — A 46.0s / 9429 frames, B 37.4s / 6272 frames
12:22:53 | [Perf] addon RESUMED — events and frames restored
12:22:53 | [Perf] perf run FINISHED — saved; `Report` or `Dump` in the panel to read it, `/reload` to flush it to SavedVariables
```

## The dump line

```
12:22:53 | [Perf] {"addon":"ItemSearch","buckets":{},"context":{"character":"Traxex","class":"Hunter","group":"solo","level":48,"realm":"","spec":"Hunter","subZone":"","zone":"Desolace"},"fps":{"active":{"avgFps":204.9872,"frames":9429,"msPerFrame":4.8784,"seconds":45.9980},"deltaMsPerFrame":-1.0767,"suspended":{"avgFps":167.9250,"frames":6272,"msPerFrame":5.9550,"seconds":37.3500}},"interface":16001,"label":"2026-12-10 12:20","schema":2,"source":"ingame","timestamp":1796885573,"version":"0.1.0"}
```
