# Execution plan: LibKa0s v1.133.0 -> v1.134.0

1. **FF-1: re-vendor LibKa0s v1.134.0.** Copy `libs/LibKa0s/` and `tests/_kit/` whole from the archive, run
   the tag's `tools/prune-icons.lua`, roll `CLAUDE.md:46` and `docs/ARCHITECTURE.md`'s vendored version, give
   the degraded Options stub `FadeRows` (`tests/test_surface_parity.lua` reads the live surface), restamp the
   vendored Forever quirks block to standard v2.133.0 (content unchanged), write this bundle. Gate: Forever
   suite and luacheck.
2. **FF-2: the fade.** Characterization cases first (`tests/test_item_search_fade.lua`, the kit's live mode
   and FadeStep); then the Window tab rows (`general.fade`, `general.fadeIn`, `general.fadeOut`), the
   defaults, `W.RegisterFade`, and the Item Search window's open and close through the fader with the opacity
   setting as its resting alpha.
3. **FF-3: the folded marker.** The fold takes `spec.marker` (mode "test" while test mode is on, the word
   `L["Test mode"]`, the strip kept hidden); the title suffix goes; the fold case reads the marker.
