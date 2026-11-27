#!/usr/bin/env python3
"""tools/seeds/seeds.py — Ka0s Item Search's seed tool: the shared wago.tools plumbing and the CLI.

Item Search ships one generated seed, WoW Forever's recipe-reagent table
(core/RecipeReagentsForever.lua), whose generator is the sibling tools/seeds/recipes.py. This file
holds what that generator shares with any seed tool: the build pin (the builds API), the per-build
download cache (always with `?build=`: without it wago.tools serves the PTR, clients-§10), the
repo's CRLF writer and the command line, which hands the `recipes` subcommand to recipes.main.

    python3 tools/seeds/seeds.py recipes status|derive|apply|check|crosscheck ...

The procedure is docs/validate-seeds.md. Moved from Ka0s Drop Watcher (DropWatcher#19), whose
seeds.py also carries its class seed lists; Item Search has none.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
RESEARCH = REPO / "docs" / "seed-research"

BUILDS_URL = "https://wago.tools/api/builds"
CSV_URL = "https://wago.tools/db2/{table}/csv?build={build}"

USER_AGENT = "ka0s-itemsearch-seed-validation"
DOWNLOAD_CHUNK = 1 << 20
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
NEWLINE = "\r\n"  # .gitattributes pins the working tree CRLF (`* text=auto eol=crlf`)


def log(msg: str) -> None:
    print(msg, file=sys.stderr, flush=True)


def write_repo_text(path: Path, text: str) -> None:
    """Write a text file with CRLF terminators, as bytes (the repo is pinned eol=crlf)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(text.replace("\r\n", "\n").replace("\n", NEWLINE).encode("utf-8"))


def write_json(path: Path, doc) -> None:
    write_repo_text(path, json.dumps(doc, indent=1, sort_keys=True, ensure_ascii=False) + "\n")


def http_get(url: str, accept: str = "*/*"):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": accept})
    try:
        return urllib.request.urlopen(req, timeout=300)
    except urllib.error.HTTPError as err:
        raise SystemExit("HTTP %s fetching %s: %s" % (err.code, url, err.reason))
    except urllib.error.URLError as err:
        raise SystemExit("Could not reach %s: %s (a new run needs network access)" % (url, err.reason))


def live_build(product: str) -> str:
    """The newest build of `product` on the builds API (newest first per product)."""
    data = json.load(http_get(BUILDS_URL, accept="application/json"))
    builds = data.get(product) or []
    if not builds:
        raise SystemExit("The builds API lists no '%s' build; pass --build." % product)
    return builds[0]["version"]


def fetch_table(table: str, build: str, cache_dir: Path) -> tuple[Path, str]:
    """`(cached CSV, provenance)`: the table of `build`, streamed into the cache once. Always with
    `?build=`: without it the site serves the PTR (clients-§10)."""
    cache_dir.mkdir(parents=True, exist_ok=True)
    dest = cache_dir / ("%s-%s.csv" % (table, build))
    if dest.exists():
        return dest, "cache"
    url = CSV_URL.format(table=table, build=build)
    tmp = dest.with_suffix(".csv.part")
    log("  %-22s fetching %s" % (table, url))
    with http_get(url, accept="text/csv") as response, tmp.open("wb") as handle:
        served = response.headers.get("Date", "")
        shutil.copyfileobj(response, handle, DOWNLOAD_CHUNK)
    tmp.replace(dest)
    return dest, served


def as_int(value) -> int:
    try:
        return int(value or 0)
    except ValueError:
        return int(float(value))


def _date(value: str) -> str:
    if not DATE_RE.match(value):
        raise argparse.ArgumentTypeError("a date is YYYY-MM-DD; got %r" % value)
    return value


def parse_args(argv):
    parser = argparse.ArgumentParser(description="Re-validate Ka0s Item Search's seed data against a wago.tools build.",
                                     epilog="The procedure is docs/validate-seeds.md.")
    parser.add_argument("--repo", type=Path, default=REPO, help=argparse.SUPPRESS)
    parser.add_argument("--tool-dir", type=Path, default=HERE, help=argparse.SUPPRESS)
    parser.add_argument("--cache-dir", type=Path, default=HERE / ".cache", help="the per-build download cache")
    sub = parser.add_subparsers(dest="command", required=True)
    import recipes  # the recipe-reagent table's generator, a sibling this tool drives
    recipes.add_parser(sub)
    return parser.parse_args(argv)


def main(argv=None) -> int:
    args = parse_args(argv)
    import recipes
    return recipes.main(args)


if __name__ == "__main__":
    sys.exit(main())
