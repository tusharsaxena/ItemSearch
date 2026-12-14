# Candidates: LibKa0s v1.132.0 -> v1.133.0

Source: the `## v1.133.0 — 2026-12-14` block of the tag's `CHANGELOG.md` and
`docs/api/DebugLog/version-24.17.2.6-docs.md`.

## A. Delivered on the copy (no host change)

- **DebugLogWindow 6, the debug console's minimize mark and fold** (LK-139, LibKa0s#139, ruling D9): `/is
  debug` opens a console that folds to its title bar. The CHANGELOG says a consumer owes nothing to adopt.
  Smoke DIAG-5.

## B. Host change required

None from this tag. The Item Search window's own fold (the standalone-windows rule, STD-31) is the M6 item
MIN-IS, built on WidgetsHeader 5 (`spec.minimize`, `W.Fold`), which arrived in v1.132.0 and was deferred there
(that bundle's B3).
