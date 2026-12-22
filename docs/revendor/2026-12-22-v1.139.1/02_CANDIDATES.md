# Candidates: LibKa0s v1.139.0 -> v1.139.1

**Class A (delivered on the copy):** WidgetsSearchBox 2. The box sets its insets only when they move and
treats a same-text re-fire as no change, so the client's `OnTextChanged` from `SetTextInsets` no longer
loops once a frame. For Item Search: the type-ahead timer (re-armed by each `ISW.SetQuery`) now runs
about 0.25 s after the last key, and the caret blinks.

**Class B / C:** none. The release adds no member and no module.
