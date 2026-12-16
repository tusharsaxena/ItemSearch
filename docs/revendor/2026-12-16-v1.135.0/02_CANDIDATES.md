# Candidates: LibKa0s v1.134.0 -> v1.135.0

Source: the `## v1.135.0 — 2026-12-16` block of the tag's `CHANGELOG.md` and `docs/api/Core/version-22.3-docs.md`.

## A. Delivered on the copy (no host change)

- **The *Lock frame* row's tooltip** (OptionsComposeMaster 4): "Stop the frame being dragged or resized."

## B. Host change required

- **B1. A locked window hides its resize grip (Core 22, WidgetsHeader 7, Widgets 33).** The Item Search
  window's corner grip (`modules/ItemSearchWindow.lua:646`) still resizes while the `locked` setting is on;
  only the title-bar drag reads the lock (`:387`). Pass `isLocked` reading `NS.GetSetting("locked")`, and
  sync the grip in `applyLook` (`:683`), which every lock route reaches through `ISW.ApplySettings`.
