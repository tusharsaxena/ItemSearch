# Candidates: LibKa0s v1.129.0 -> v1.130.0

Sources, in the command's order: `git -C ../LibKa0s log --oneline v1.129.0..v1.130.0` (26 commits), the
`## v1.130.0` block of the tag's `CHANGELOG.md` (lines 13-109), and the `Since` markers of the Options
document `docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md` against
its v1.129.0 predecessor, plus `docs/api/WaypointArrow/version-4.3-docs.md` and
`docs/api/testkit/version-73-docs.md`. The two 3g blockers (`01_DELTA.md`, *Blockers*) are in none of these
classes: both are fixed in the copy commit.

The consumer lists of Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/GAPS.md` that name ItemSearch:
G-11 (Triage row, line 23; Consumers, line 647), G-14 (line 26), G-20 (line 32; Consumers, line 1151),
G-23 (Consumers, line 1336) and G-34 (line 46). G-14 and G-34 are fix-standard rulings with no library
surface, and both record ItemSearch as already compliant with no code change (`GAPS.md:820`, `:1829`), so
they are not re-vendor candidates.

## A. Delivered on the copy (no host change)

- **LG-03, OptionsComposeMaster 2** (CHANGELOG `### Reset all settings ends test mode (LG-03)`): the composed
  Test mode row declares `default = false`, so Reset all settings now ends test mode in this addon, where
  through v1.129.0 it left it on (no `defaults.testMode` in `settings/General.lua:44-60`). A live defect
  against options-ui-§15, fixed by the bytes; C1 pins it.
- **LG-09, OptionsFlow 4**: the stray-row report. 0 strays here (`01_DELTA.md`, *Read and clear*).
- **LG-05, OptionsCompose 22 wording**: nothing composed here quotes it.
- **LG-12, kit 73 secret installers**: `Kit.expose` gains the secret helpers; this runner already threads
  `secret` and `isSecret` (`tests/run.lua:162`), unchanged.
- **LG-13, kit 73 `SKIPPED_DIRS`**: the prose gate now skips `docs/seed-research/`, `docs/test-sim/` and
  `docs/settings-rework/`, all three of which this addon keeps. No waiver here names them
  (`grep -rn 'skipDirs' tests/*.lua` prints nothing), so nothing is redundant. The kit adds one self-test case
  (547 cases, was 546).
- **LG-01, LG-02, LG-10**: Sim and Callout, majors this addon does not consume.

## B. Host change required

### C1. A *Reset all settings ends test mode* case (G-11)

- **What:** pin LG-03 in this addon's suite: the composed row carries `default = false` and `sessionOnly`, the
  bound set takes a value (with test mode off, `set(false)` does nothing and prints nothing), and a reset ends
  a test mode that was on.
- **Evidence:** CHANGELOG v1.130.0, LG-03 *What a consumer owes*: "every other `testModePath` host adds a
  *Reset all settings ends test mode* case and checks its bound set takes a value"; `GAPS.md:647`, which names
  ItemSearch.
- **Touches:** `tests/test_test_mode.lua`, `docs/test-cases.md`, the README badge.
- **Recommendation:** adopt. Named in G-11's consumer list; costs one test.
- **Blast radius:** additive (a test only).

### C2. Name `docs/settings-rework/` in the Documentation map's out-of-scope sentence (G-23)

- **What:** `docs/ARCHITECTURE.md`'s frozen-store sentence names `docs/test-sim/<date>/` but not
  `docs/settings-rework/<date>/`, which this addon keeps (`docs/settings-rework/2026-12-09/`).
- **Evidence:** CHANGELOG v1.130.0, LG-13 *What a consumer owes*: "every host keeping `docs/test-sim/` or
  `docs/settings-rework/` name both stores in its Documentation map's out-of-scope sentence"; `GAPS.md:1336`,
  which names ItemSearch; documentation-§3 (standard v2.129.0) names both stores frozen.
- **Touches:** `docs/ARCHITECTURE.md`.
- **Recommendation:** adopt. Named in G-23's consumer list; one sentence.
- **Blast radius:** additive (docs only).

### C3. `O.RefuseInCombat` on the Reset all settings confirmation (G-37)

- **What:** the General page's *Reset all settings* button opens `ITEMSEARCH_RESET_ALL`, a StaticPopup at
  `DIALOG` above the page's combat cover; neither its press (`settings/General.lua:34`, `confirmResetAll`) nor
  its `OnAccept` (`settings/General.lua:29-32`) refuses in combat. Both ask `H.RefuseInCombat("reset", "all")`
  and return having written nothing when it answers true.
- **Evidence:** Options document v41, *The instance surface*, `RefuseInCombat(kind, subject[, subject2])` (**O41**)
  and *What changed at this version, too: `O.RefuseInCombat` (`LG-07`)*; options-ui-§2, *A host confirmation is
  refused in combat too* (MUST, owed from the re-vendor of v1.130.0), anti-pattern #132. G-37's consumer list
  ("every other addon with a settings-page StaticPopup gets a sweep at re-vendor") covers ItemSearch without
  naming it.
- **Touches:** `settings/General.lua`, `tests/test_test_mode.lua` or a settings suite, `docs/test-cases.md`,
  the README badge. The `/is reset` verb opens the same popup; the verb keeps the addon's own rule (it has no
  combat refusal of its own), and the shared `OnAccept` refuses through the library either way, which is the
  same outcome for an accept that lands mid-combat.
- **Recommendation:** adopt. A MUST the addon owes from this re-vendor, closing a mid-combat accept that writes
  past the lock; two lines of code.
- **Blast radius:** additive (a refusal on a path that wrote unconditionally before).

### C4. `sampleStrip` on the waypoint arrow (G-20, LG-11)

- **What:** pass `sampleStrip` so `ShowSample` docks a TestStrip on the arrow.
- **Evidence:** `docs/api/WaypointArrow/version-4.3-docs.md`, `sampleStrip`, `SampleStrip()`; `GAPS.md:1151`:
  "ItemSearch: modules/ItemSearchWaypoint.lua uses the major but does not call ShowSample. No follow-up unless
  it adds an arrow test mode."
- **Touches:** `modules/ItemSearchWaypoint.lua`.
- **Recommendation:** decline. Nothing in this addon calls `ShowSample`, so the field would be inert
  configuration.
- **Blast radius:** additive, and unreachable.

### C5. `needs` on composed groups (G-29, LG-04)

Not applicable: this addon composes no `ColorPair`, `PositionBlock`, `FontGroup`, `BorderGroup` or `BarGroup`.
Decline.

### C6. `O.PageHeader{ layout }` (G-36, LG-06) and `O.Section(ctx, label, { parent })` (G-38, LG-08)

Not applicable: no page band, and no bespoke editor drawing its own headings. Decline.

### C7. `T.installSecretValue(mocks)` in place of a hand-set `issecretvalue` (G-22, LG-12)

- **What:** `tests/test_item_search.lua:226` sets `m.issecretvalue` on a per-case mock by hand.
- **Recommendation:** decline. It is a fresh per-case mock with nothing to restore, so the installer buys no
  correctness, and G-22 lists the change as "optional cleanup, no behavior change required".

## C. Whole-module adoption

None new in this range (no major added). The Sim, Callout, Charts, Feed, Toast and other unconsumed majors
carry no new premise in v1.130.0.
