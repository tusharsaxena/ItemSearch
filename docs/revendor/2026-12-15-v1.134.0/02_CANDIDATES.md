# Candidates: LibKa0s v1.133.0 -> v1.134.0

Source: the `## v1.134.0 — 2026-12-15` block of the tag's `CHANGELOG.md`,
`docs/api/Widgets/version-32.4.7.19.3.8.8.9.6.2.3.1.1-docs.md` and
`docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.9.14.3.1.2.5.2-docs.md`.

## A. Delivered on the copy (no host change)

- **The library windows fade** (DebugLog 25, WidgetsCopyWindow 9, ExportWindow 2, PerfPanel 15,
  WaypointArrow 5; IconBrowser 5 and OptionsSkinPicker 14 fade in only): `/is debug`'s console, the copy
  window, the perf panel, the waypoint arrow, the heading-icon browser and the first-run skin picker fade
  with the library defaults until the host registers its config (B1), and with Item Search's Window tab
  after it.

## B. Host change required

- **B1. The window fade (WidgetsFade 1, OptionsAppearance 9; LibKa0s#98).** `W.RegisterFade`, the three
  `O.FadeRows` rows on a General > Window tab, defaults in `defaults/`, and the Item Search window's show and
  hide through the fader with its opacity setting as the resting alpha. Additive. Plan calls C1-C5, C8.
- **B2. The fold's mode marker (WidgetsHeader 6).** The Item Search window hand-builds its folded test-mode
  word as a title suffix (`modules/ItemSearchWindow.lua` `paintTitle`, "Item Search - Test mode"). Replaces
  host code. Plan call C6.
