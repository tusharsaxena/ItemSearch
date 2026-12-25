# Candidates: LibKa0s v1.141.0 -> v1.142.0

v1.142.0 is the library's first settings coverage pass (LibKa0s#164; CHANGELOG `## v1.142.0 — 2026-12-24`).
It adds settings to four HUD widgets. None reaches Item Search by itself, because the one it uses
(the waypoint arrow) takes its paths from a hand list.

## A. Delivered on the copy

- The arrow's sample strip keeps full opacity under `alpha` (`SetIgnoreParentAlpha`). With no
  `alpha` path the arrow stays at 1, so nothing on screen changes.

## B. Host change required

- **Arrow opacity** (`alpha`): `WaypointArrow` 6 / `WaypointArrowSettings` 4.
  Evidence: `docs/api/WaypointArrow/version-6.4.1-docs.md:25-33` at v1.142.0.
  Would touch `modules/ItemSearchWaypoint.lua` (`WP.PATHS` gains `alpha = "arrow.alpha"`),
  `defaults/Profile.lua` (`arrow.alpha = 1`, a new key with no migration), the arrow rows in
  `settings/ItemSearchArrowRows.lua` (the row arrives from the library), `docs/smoke-tests.md` (a new
  row with a blank Result) and the tests.
  Additive. **Deferred** to the addon's next settings coverage pass (this run adopts nothing).

## C. Whole-module adoption

- `LibKa0s-Callout-1.0` (opacity, tag line size, fade-out duration), `LibKa0s-Toast-1.0` (opacity,
  sound channel), `LibKa0s-Feed-1.0` (opacity): Item Search uses none of these modules, so the new
  settings have no host here. Not a candidate unless a later run adopts the module.
