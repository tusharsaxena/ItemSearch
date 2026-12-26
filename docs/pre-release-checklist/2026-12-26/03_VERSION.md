# Search Master: version proposal, 2026-12-26

- Base: 2.1.0 (the TOC `## Version:` at 2.1.0-release, when the file was ItemSearch.toc; the helper's
  `version.at_tag` is null because SearchMaster.toc did not exist at the tag)
- Proposed: **2.2.0**, by the owner's ruling. The owner confirmed it, and the bump (8e63edf) wrote it.

## The owner's ruling

The owner ruled on 2026-12-26, after the day's releases were pushed and synced: "for all of the addons, make them a
minor version increase - so they should all be on 2.2.0 now". Every roster addon ships as 2.2.0, Search Master with
them. The release made earlier today as 3.0.0 (6840a4e) was never tagged; 8e63edf re-versioned it to 2.2.0 with no
code change of its own, and the same Version History row now heads 2.2.0 (README.md:218).

## What releasing-§3 alone reads (for the record)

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

By releasing-§3 alone the level would be **raised to major** (3.0.0) by **84ab055** "SMR-01 + SMR-02: Search Master:
TOC, logos, saved data, global names, bindings and /sm /searchmaster":

- **A slash verb removed with no alias.** At the tag, settings/Slash.lua registered `is` and `itemsearch`. At HEAD,
  settings/Slash.lua registers only `sm` and `searchmaster`, so `/is` and `/itemsearch` are gone.
- **Stored settings renamed with no migration step carrying them.** The TOC's SavedVariables were `ItemSearchDB,
  ItemSearchPerfDB` and are now `SearchMasterDB, SearchMasterPerfDB`. A player's settings and recorded prices are
  not read; they start on defaults. This was ruled deliberate (design ruling R5, docs/ARCHITECTURE.md, docs/schema.md),
  and the README FAQ gives the manual rename, but it is still a breaking change. The old key bindings are carried
  over (b838be8).

The schema steps 3 to 6 carry their values (B10), so they are not breaking. `window.auctionColumn` was added and
retired after the tag, so `proposal.flags` is empty. The later commits (fd89e7b, e06b1f5, d2605ed, d010406, ba2c3a0)
are docs, smoke rulings and test-mode data fixes, 370eb26 is a complexity refactor with no behavior change, and
6840a4e and 8e63edf are the version itself: patch or none.

The owner's ruling sets 2.2.0, a minor step from 2.1.0, over releasing-§3's major: the proposal is the owner's to
confirm (releasing-§4 step 3), and the owner named 2.2.0 for every addon. The breaking change stays in the release:
the 2.2.0 Version History row (README.md:218) tells players that settings and recorded prices start fresh and points
to the FAQ for bringing the old ones across.
