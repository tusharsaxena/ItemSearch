# 04 — Technical design: Ka0s Item Search (2026-11-28, second run)

The six Low findings are small. None touches the runtime's shape: two are settings vocabulary in
`locales/enUS.lua` and `settings/ItemSearchRows.lua`, one adds a settings row with its resolver, one is
an owner ruling plus a register row, and two are documents. The three Info rows need a release run and
two upstream notes. Keep the order in `05_EXECUTION_PLAN.md`: the owner's rulings first, because two
fixes depend on them.

## IS-17 — the tooltip's text sizes (`options-ui-§16`)

**Decision for the owner.** Either:

- **(A) Ratify it.** Widen register row 2 (`docs/ARCHITECTURE.md:218`) so its *What differs* cell also
  names `tooltip.labelSize`, `tooltip.headingSize` and `tooltip.bodySize`: three size-only rows, because the
  block's text is drawn in the tooltip's own face (`modules/ItemSearchTipFonts.lua` changes only the size
  and puts every font back on a clear or a hide). The reason is the one R-2 already gives for the badge,
  and so is the re-check trigger ("the standard adding a pill or badge font shape"). Widen it to "a
  size-only font shape for text drawn in another frame's face". No code change.
- **(B) Conform.** Give each element a composed `O.FontGroup` (face, size, color with class color, flags,
  shadow). That means painting a tooltip's lines in a face and color of the addon's own. The block would
  then stop matching the item lines above it, which is what the owner's ruling avoided. It is also a
  paint path `ItemSearchTipFonts` does not have today.

(A) is the recommendation. Either way, send an upstream harvest note to WowAddonStandards: R-2 and IS-17
are the same shape twice, and options-ui-§16 has no name for it.

## IS-18 — Bar color's class-color companion (`options-ui-§17`)

- **Schema** (`settings/ItemSearchRows.lua`, the `bars` subgroup): keep `window.barColor`, add
  `classColorSource = "player"` to it, and insert `M.bool("window.barClassColor", W.barClassColor,
  L["Use class color"], …)` as the row **directly after** the swatch, so it lands in the right-hand column.
  *Use the skin's color* (`window.barFromSkin`) moves to the next line. Do not put `disabledIf` on the swatch:
  under class color its alpha is still read (anti-pattern #74).
- **Defaults** (`defaults/Profile.lua`): `barClassColor = false` (§17: default off for a new companion).
- **Resolver** (`modules/ItemSearchWindow.lua`, `barColor(o)`, and `readOpts` at `:96-99`): the order is the
  player's class color while `barClassColor` is on and it resolves, then the skin's `text.accent` while
  `barFromSkin`, then the stored swatch. Use `NS.Core`'s / the library's `ClassColor("player")` (one
  resolver, §17), not a fifth private copy. The stored alpha applies under every mode. The bars are drawn
  with `SetColorTexture(r, g, b)` today (`modules/ItemSearchGrid.lua:374`), so carry `a` through if the swatch
  stores one.
- **Tooltips**: the swatch's tooltip says it is not read while *Use class color* is on, except for its
  opacity.
- **Tests**: a case in `tests/test_item_search_settings.lua` (row order, `classColorSource`), and one in
  `tests/test_item_search_window.lua` for the precedence (class over skin over swatch, and an
  unresolvable class falling through to the skin's color). `tests/test_locale.lua` will need the new key.
- **Risk**: a migration is not needed, because a new key with a default stores nothing until the player sets
  it. `Kit.skinValues` needs no new row (a class color is not a skin color).

**Alternative**: if the owner rules the drop-chance bars a meaning color (one fixed hue meaning "drop
chance"), record a register row under `options-ui-§17` instead. The palette exemption does not reach a
single color, so the row is needed.

## IS-19 and IS-20 — settings vocabulary (`options-ui-§21`)

One pass over `locales/enUS.lua` and the three Lua call sites. Change each key and its value together,
because the addon keys strings by their English text:

| Today | New |
|---|---|
| `Auction when this beats the vendor price by over %d%%. Settings › Item Search › Item tooltip › Auction prices changes these.` | `Auction when this beats the vendor price by over %d%%. Item Search > Item tooltip > Auction prices changes these.` |
| `Open Settings › Item Search › Waypoints, where the arrow's look, text and position are set.` | `Open Item Search > Waypoints, where the arrow's look, text and position are set.` |
| `Auction house cut %` | `Auction house cut (%)` |
| `Auction must beat vendor by %` | `Auction must beat vendor by (%)` |

Also grep `tests/` for the four old strings (any case quoting them moves with them) and `docs/settings-panel.md`
for the two labels. Per §21, a rename greps `core/`, `modules/`, `locales/` and `settings/`. The
`tests/test_locale.lua` round trip catches a key changed on one side only.

## IS-21 — testing.md (`documentation-§5`)

Rewrite `docs/testing.md:44-49`'s parenthesis as a rule with no counts: `test_vendor_sync` delegates to the
kit, which compares both payloads against the tag the provenance line names, and a ref the sibling cannot
resolve registers as a skip with its reason (LibKa0s#110), never a pass. Then run the `dev-copilot:sync-docs`
skill once over `docs/`, the routine §5 names.

## IS-22 — the re-vendor store (`audit-review-history`)

Run `/dev-copilot:wow-revendor-libka0s`'s bundle step for the delta already landed, or write the two stable
members by hand: `docs/revendor/2026-11-28-v1.120.0/01_DELTA.md` (line 1
`Delta: LibKa0s v1.119.0 -> v1.120.0`; what arrived, from `git -C ../LibKa0s log v1.119.0..v1.120.0`) and
`05_SUMMARY.md` (what the I1 commits did: `c4e6768`, `b5ffec9`, `d7eafc1`, `476c38a`, LibKa0s#108 and #111). The
store is frozen from then on. The hub already names `docs/revendor/<date>-v<tag>/` frozen
(`docs/ARCHITECTURE.md:206-208`); update its "exist today" sentence (`:209-211`) to include the store.

## IS-23 — the automated-test record (Info)

There is nothing to design. At the 0.1.0 release, `tests/_kit/run-automated-tests.sh --release 0.1.0` writes
the record. The owner then rules on `tests/test_item_search_tip.lua` (1318, new to the band) and replaces
`modules/ItemSearchTip.lua`'s "peel next" disposition (the peel is done).

## IS-24, IS-25 — upstream (Info)

- **IS-24**: a WowAddonStandards issue: options-ui-§5's "Slash Commands" heading and §21's sentence-case MUST
  disagree. Either exempt the landing heading by name in §21 or change §5 to "Slash commands" and the
  library's landing default with it. The addon changes nothing until the standard rules.
- **IS-25**: a LibKa0s issue asking for an optional mock argument to `T.keybindThroughTab`. Cite the issue
  number in `docs/testing.md:53-60`. Once a re-vendor brings the argument,
  `tests/test_item_search_settings.lua` drops its `Kit.__exposedMock` swap.
