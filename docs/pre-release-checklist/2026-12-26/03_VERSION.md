# Search Master: version proposal, 2026-12-26

- Base: 2.1.0 (the TOC `## Version:` at 2.1.0-release, when the file was ItemSearch.toc; the helper's
  `version.at_tag` is null because SearchMaster.toc did not exist at the tag)
- Proposed: **3.0.0, major**. The owner confirmed it, and the bump (6840a4e) wrote it.

## Level read from the commits (releasing-§3)

The helper proposed minor (2.2.0). These are the commits that set it:

| Commit | Level | Reason |
|---|---|---|
| 7230f20 | minor (helper) | README Usage sub-sections. Docs only, so this commit alone would not set minor |
| 9826e10 | minor | IS16-2: Include world-drop recipes setting (adds `stillNeedWorld`) |
| 64d7e8e | minor | IS15-2: Hide common turn-in quests and the Always hide / Never hide lists (adds `hideCommon`) |
| 289cb05 | minor | LN-AD: announce load-time indexing (adds `announceLoad`) |
| 0616e4a | minor | FU-IS-SECTLIST: one Sections drag list (adds `sectionOrder`) |
| bb92f0a | minor | NS-IS-05/06: Creatures settings page, the npc verb (adds `auctionColumn`, `searchItems`) |
| ff64e60 | minor | NS-IS-03: the window as one browser (adds `searchNPCs`) |
| 8f28156 | minor | NS-IS-02: the creature tooltip block (adds `creatures`) |

**Raised to major** by **84ab055** "SMR-01 + SMR-02: Search Master: TOC, logos, saved data, global names, bindings and
/sm /searchmaster":

- **A slash verb removed with no alias.** At the tag, settings/Slash.lua registered `is` and `itemsearch`. At HEAD,
  settings/Slash.lua registers only `sm` and `searchmaster`, so `/is` and `/itemsearch` are gone.
- **Stored settings renamed with no migration step carrying them.** The TOC's SavedVariables were `ItemSearchDB,
  ItemSearchPerfDB` and are now `SearchMasterDB, SearchMasterPerfDB`. A player's settings and recorded prices are
  not read; they start on defaults. This was ruled deliberate (design ruling R5, docs/ARCHITECTURE.md, docs/schema.md),
  and the README FAQ gives the manual rename, but it is still a breaking change. The old key bindings are carried
  over (b838be8).

The schema steps 3 to 6 carry their values (B10), so they are not breaking. `window.auctionColumn` was added and
retired after the tag, so `proposal.flags` is empty. The commits after the morning run (fd89e7b, e06b1f5, d2605ed,
d010406, ba2c3a0) are docs, smoke rulings and test-mode data fixes, 370eb26 is a complexity refactor with no
behavior change, and 6840a4e is the version itself: patch or none.

Highest level found: major, so 2.1.0 becomes 3.0.0.
