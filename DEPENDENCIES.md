# Dependencies — Ka0s Search Master

What you need installed to build, run, test or release this addon. Commands are for
**WSL2 / Ubuntu** (the collection's development environment). How to *verify* the addon once
you are set up is `docs/testing.md`; this file only covers *what to install*.

Every entry says what needs it and how that is known. Anything only plausibly required is
marked as such rather than listed as a requirement.

## Runtime (in-game) — what a player needs

- **World of Warcraft: WoW Forever** (client 1.60.x). `SearchMaster.toc` carries one `## Interface: 16001`
  line plus the Forever load-gating pair (`## AllowLoadGameType: camelot`, `## ExcludeLoadGameType: standard`),
  so Retail does not list the addon (toc-file-§3, clients-§9).
- **Nothing else.** Every library is vendored under `libs/` and committed (library-stack), so the
  player installs no separate library addon. `## OptionalDeps:` names the vendored libs for load
  ordering, not as things to download.
- **Optional: EllesmereUI.** A third-party addon, not required and not vendored. `## OptionalDeps:`
  also names it so it loads first when installed; with it present, the General page's Skin source
  can take this addon's look from EllesmereUI instead of a Ka0s skin (`core/SkinSetup.lua`).

- **Optional: ForeverDB** (strongly recommended). The WoW Forever data addon Search Master reads drop
  sources, vendors, quests and the name search from, through LibKa0s-ForeverDB-1.0
  (`core/ForeverDBSetup.lua`). Loaded by the library's shared load scheduler, never by Search Master
  itself (see Large data below). Without it the tooltip block is absent and the window searches by item id alone; nothing errors.
  On CurseForge it is a **Required Dependency** relation (`docs/curseforge.json`), so the CurseForge
  app installs it with Search Master; the TOC still lists it under `## OptionalDeps` only.
- **Optional: ForeverDB_Full.** ForeverDB's uncapped companion: more creatures' and vendors' map
  spots. Asked for only on the Search Master window's first open of a session, unless the Load
  ForeverDB (Full) setting says Never; the scheduler loads it (see Large data below).
- **Optional: Auctionator.** Its public API v1's prices, for a Sell verdict's Auction or Vendor answer
  (`core/CompatSearch.lua`'s `AuctionPrice`, under pcall).
- **Optional: Pawn.** The verdict's gear part scores with Pawn when it is loaded (LibKa0s-Verdict-1.0's
  Pawn reads); without it, your own stat weights or the item level.
- **Optional: TomTom.** A waypoint pin sets TomTom's arrow when it is loaded; otherwise Search Master's
  own arrow (LibKa0s-WaypointArrow-1.0).

- **Large data** (performance-§14). Two rows, both loaded only by `LibKa0s-ForeverDB-1.0`'s load
  scheduler (`ScheduleLoad` at the stand-up, `RequestLoad` on a use; `modules/ItemSearch.lua`'s
  `IS.Schedule` and `IS.Ask`), never by Search Master's own `LoadAddOn`, never in combat (it waits for
  combat's end), once a session and shared with every other addon that reads it:

  | Data | On disk | Memory once loaded | Load moment (setting) | Builds over it |
  |---|---|---|---|---|
  | ForeverDB | about 12 MB | about 110-130 MB (owner capture, docs/performance.md) | idle, 5 s after login, while the tooltip block or the window is on; else the next frame after a hover's, key's or window open's ask (Add Search Master to item tooltips, Enable the Search Master window) | the creature indexes and the item -> quests index, stepped (5 ms a step); the item-name index, one pass in a frame of its own (docs/performance.md, its deviation) |
  | ForeverDB_Full | about 80 MB | about 210 MB (owner capture) | on use: the window's first open, a frame after the base (Load ForeverDB (Full): When the Search Master window opens, or Never) | the creature indexes again, stepped |

  `/sm diagnostics` prints the scheduler's line (`ForeverDB load: moment=... base N ms +M MB (via)`)
  and, with debug logging on, each load writes a `[TIMING]` line with its time and memory.

All five are `## OptionalDeps:` lines (load order only); none is a `## Dependencies` line, and each
is read only behind a presence check. Ka0s Drop Watcher is neither: the two addons share nothing but
the vendored LibKa0s (library-stack-§6).

The addon's CurseForge project is 1864875: the TOC carries it as `X-Curse-Project-ID` (toc-file-§1), and
the README's published-version badge reads it.

## Development — the contributor toolchain

| Tool | Version | Needed for | Evidence |
|---|---|---|---|
| `lua5.1` (+ `luac`) | **5.1 exactly** | the headless suite, `KA0S_KIT_CLIENT=forever lua tests/run.lua` | `tests/_kit/loader.lua` uses `setfenv` |
| `luacheck` | any recent | `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`, part of the green gate | `.luacheckrc` at the repo root |
| `lizard` | any recent | the `complexity` suite of `tests/_kit/run-automated-tests.sh`, which runs it over a sanitized shadow (automated-tests-§3) | `lizard --version` |
| `git` | any recent | vendoring; the kit's eol, prose, layout-cap, skin-values, client-globals, toc-paths and vendor-sync suites read `git ls-files` or the LibKa0s checkout's tags | `tests/_kit/test_eol.lua`, `tests/_kit/vendor_sync.lua` |
| `ka0s-bounded` (dev-copilot plugin, `~/.claude/dev-copilot/bin/`) | the plugin's | runs `luacheck .` and `tests/_kit/run-automated-tests.sh` with bounds, as the green gate requires (testing-§15) | the CLAUDE.md gate line; `docs/testing.md` |
| POSIX shell + `nproc` (coreutils) | any | the commands in this file and in `docs/testing.md`; the gate's `--jobs auto` run, which launches its shards through the shell and sizes them by `nproc` (one job when it will not say), capped by `/proc/meminfo` | `tests/_kit/framework.lua` (`cpuCount` reads `nproc`, `meminfoMB` reads `/proc/meminfo`; `os.execute(":")` probes for the shell) |

**Lua 5.1 is a requirement, not a preference.** The harness sandboxes each source file with
`setfenv`, which was removed in 5.2.

```sh
# Lua 5.1 and luacheck
sudo apt-get update
sudo apt-get install -y lua5.1 luarocks
sudo luarocks install luacheck

# lizard — via pipx, NOT pip (Ubuntu 24.04 marks its Python EXTERNALLY-MANAGED, PEP 668)
sudo apt-get install -y pipx
pipx ensurepath          # then open a new shell
pipx install lizard

# verify — each of these must print a version
lua5.1 -v
luacheck --version
lizard --version
git --version
```

## Release / assets

**One entry: Pillow**, and only for **regenerating** the logos — `media/logos/searchmaster.logo.tga`
(300x300) and `searchmaster.logo.128.tga` (128x128, uncompressed 32-bit) are committed, generated by
hand from `searchmaster.logo.png` (2000x2000) with layout-§4's recipe
(`Image.open(src).convert("RGBA").resize((128, 128), Image.LANCZOS).save(out, format="TGA")`).
**None of this group is required to build, run or test the addon.**

```sh
sudo apt-get install -y python3-pil
python3 -c "import PIL; print(PIL.__version__)"
```

## Am I set up correctly?

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua             # the suite — must be green (Forever profile only)
KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs auto # the same suites in parallel shards — must be green too
# every run above is bounded by the vendored kit on load (testing-§15); KA0S_KIT_GUARD=off only under a debugger
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .     # must be 0 warnings / 0 errors
~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
                                                      # the sighted complexity report (release-time); never raw
                                                      # `lizard`, which is blind in Lua (automated-tests-§3)
```

See `docs/testing.md` for what those commands mean and when each is run.
