# Execution plan: LibKa0s v1.129.0 -> v1.130.0

Gate before every commit, in the foreground: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` at 0/0, and
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` with 0 failed (the Forever
profile is the only one, `tests/client_pin.lua`); the 1500-line cap; `docs/test-cases.md` regenerated and the
README badge moved when the count moves; `git check-attr eol` (CRLF here) on every file written.

## Commit 1: the re-vendor

Both payloads whole from the tag, the provenance line rolled to v1.130.0 (the icon line kept), the prune, the
two 3g blocker fixes (the Options stub's `RefuseInCombat`; `tests/test_test_mode.lua`'s reset case re-stated
for OptionsComposeMaster 2), `docs/test-cases.md` and the badge at 547 (kit 73's one new prose self-test), and
this bundle's `01` to `04`.

## Commit 2: C3, `O.RefuseInCombat` on the Reset all settings confirmation

- **Characterization first:** a case that drives the composed *Reset all settings* button's press and the
  popup's `OnAccept` with the combat lock on and asserts nothing was written. Red before the code: the press
  shows the popup and the accept resets the profile.
- **Code:** `settings/General.lua`: the press asks `H.RefuseInCombat("reset", "all")` before `StaticPopup_Show`,
  the `OnAccept` asks it first; both return on true. Feature-detected (`type(H.RefuseInCombat) == "function"`)
  while an older copy can win LibStub, as the library's own document advises.
- **Proving assertion:** under the lock, no `StaticPopup_Show`, the profile value set before the accept is still
  there afterwards, no "All settings reset" line, and the library's gray notice printed once across the two
  refusals; out of combat, the press shows the popup and the accept resets.

## Commit 3: C1, *Reset all settings ends test mode*

- **Test:** the composed Test mode row carries `default = false` and `sessionOnly = true`; with test mode off,
  the row's `set(false)` leaves it off and prints nothing; with test mode on, `NS.ApplyDefault(row)` (the reset's
  per-row walk) ends it and puts the window it opened back down.
- **Proving assertion:** the row's `default`, the value read back after `ApplyDefault`, and the print count.

## Commit 4: C2, the Documentation map's frozen stores, and `05_SUMMARY.md`

- `docs/ARCHITECTURE.md`: the out-of-scope sentence names `docs/settings-rework/<date>/` beside
  `docs/test-sim/<date>/`, and its *exist today* list names both.
- The bundle's `05_SUMMARY.md`, written last.
