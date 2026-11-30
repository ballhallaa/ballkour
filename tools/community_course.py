"""Adds a community course: one sent from ballkour.com (Submit your course, under Make your
own) that a moderator approved there. It becomes one of Ballkour's courses, with its own
number, folder in src/courses/ and in-game top 10 in leaderboards/, so it gets a board,
runs and ratings like the others.

Its files are live data, like the in-game top 10s, so they go on the leaderboard-data
branch, at the same paths as in the code (src/courses/<n>-<name>/, leaderboards/<n>-<name>.opy).
ballkour.com's Get code and the leaderboard bot read those paths from there first, and the
rest from main, and the bot lists it from its line in community/courses.json there.
.github/workflows/community-course.yml runs it when a moderator approves one (the website
starts that workflow), then commits what it wrote to leaderboard-data:

    python3 tools/community_course.py add <id> --data <leaderboard-data checkout>

It writes the course here first, in this checkout, so it's compiled with this engine, then
copies it to the leaderboard-data checkout.

The submission is on the leaderboard-data branch: its line in community/courses.json (name,
author, map, difficulty, its number and folder name, which the website picked as it was
approved) and its Export Course in community/exports/<hash>.txt, which the website already
cut down to the export's own lines. Only numbers from the export make it into the course files, the same
as tools/editor.py import, and the name and author come from the website's form, checked
there and again here.

--no-compile skips compiling it (OverPy needs Node.js), which the workflow never does: a
course that doesn't compile, or is over Workshop's element limit, isn't added.
"""

import argparse
import json
import re
import shutil
import sys
import unicodedata
from pathlib import Path
from types import SimpleNamespace

from course_import import (
    CHECKPOINTS_TEMPLATE,
    DEFAULT_COLORS,
    ELEMENT_LIMIT,
    HINTS_TEMPLATE,
    ROOT,
    gamemode_setting,
    latest_export,
    opy_string,
    parse_export,
    set_bots,
    set_point,
    write_course,
)
from overpy import SRC, compile_files

LEADERBOARDS = ROOT / "leaderboards"
# The same checks as the website's (COURSE_TEXT_OK in ballkour.com's cloudflare/worker.js):
# letters in any language (with their accents), numbers, spaces and a little punctuation, so
# nothing in them can be read as OverPy (quotes, backslashes, # comments, {placeholders},
# macro names with _)
TEXT_PUNCTUATION = " .,:;!?'’&()+/-"


def text_ok(text):
    return (
        1 <= len(text) <= 40
        and any(c.isalnum() for c in text)
        and all(
            c.isalnum()
            or unicodedata.category(c).startswith("M")
            or c in TEXT_PUNCTUATION
            for c in text
        )
    )


ID_RE = re.compile(r"^\d{1,9}$")
EXPORT_RE = re.compile(r"^[0-9a-f]{32}$")
SLUG_RE = re.compile(r"^(\d{1,3})-[^\W_](?:[\w-]{0,60}[^\W_])?$")
DIFFICULTIES = ("easy", "medium", "hard", "expert")


def difficulty_ok(d):
    """ "" (not given), one of DIFFICULTIES, or a Progressive course's: where it starts and
    where it ends up, the second harder than the first ("easy-hard"), as the website checks.
    """
    if d == "" or d in DIFFICULTIES:
        return True
    parts = d.split("-")
    return (
        len(parts) == 2
        and parts[0] in DIFFICULTIES
        and parts[1] in DIFFICULTIES
        and DIFFICULTIES.index(parts[1]) > DIFFICULTIES.index(parts[0])
    )


MAIN_TEMPLATE = """#!include "../../VERSION"
#!include "../../game-settings.opy"
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../minify.js"

# A community course: sent from ballkour.com and approved by a moderator there
# (tools/community_course.py)
# The grapple's cooldown, in %: none, as Movement: Grapple Use also clears what's left of it
#!define GRAPPLE_COOLDOWN 0
#!define COURSE_ID {n}
#!define COURSE_NAME {name}
# Who made the course, credited under BALLKOUR.COM
#!define COURSE_AUTHOR {author}
settings courseSettings({mode})

#!include "../../declarations.opy"

#!optimizeStrict
# Fewer elements for a little more server work (OverPy)
#!optimizeForSize
#!rulePrefix "Course"
#!include "../../../leaderboards/{slug}.opy"
#!include "checkpoints.opy"
#!include "hints.opy"
#!include "../../ballkour.opy"
"""
# Players start on team 2 (the export's team), right after game-settings.opy's team 1
TEAM_2 = """# Players start on team 2, the map's other spawn
#!allowMacroRedeclaration
#!define PLAYER_TEAM Team.2
#!define TEAM_NUMBER 2
#!define TEAM_SLOTS "team1Slots": 0, "team2Slots": 12
"""
GAME_SETTINGS_INCLUDE = '#!include "../../game-settings.opy"\n'
# The in-game top 10, empty: the leaderboard bot fills it in (game-boards.mjs)
LEADERBOARD_TEMPLATE = """#!mainFile "../src/courses/{slug}/{slug}.opy"

rule "Leaderboard":
    # Not in editor builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []
"""
# Each map's flag on the boards, the same as the website's (MAP_FLAGS in index.html and
# cloudflare/worker.js): Skirmish's maps, the deathmatch maps (played in Team Deathmatch),
# and the Practice Range
MAP_FLAGS = {
    "aatlis": "🇲🇦",
    "antarcticPeninsula": "🇦🇶",
    "blackForest": "🇩🇪",
    "blackForestWinter": "🇩🇪",
    "blizzWorld": "🇺🇸",
    "blizzWorldWinter": "🇺🇸",
    "busan": "🇰🇷",
    "castillo": "🇲🇽",
    "chateauGuillard": "🇫🇷",
    "chateauGuillardHalloween": "🇫🇷",
    "circuitRoyal": "🇲🇨",
    "colosseo": "🇮🇹",
    "dorado": "🇲🇽",
    "ecopointAntarctica": "🇦🇶",
    "ecopointAntarcticaWinter": "🇦🇶",
    "eichenwalde": "🇩🇪",
    "eichenwaldeHalloween": "🇩🇪",
    "esperanca": "🇵🇹",
    "grimsvotn": "🇮🇸",
    "hanamura": "🇯🇵",
    "hanamuraWinter": "🇯🇵",
    "hanaoka": "🇯🇵",
    "havana": "🇨🇺",
    "hollywood": "🇺🇸",
    "hollywoodHalloween": "🇺🇸",
    "horizonLunarColony": "🌙",
    "ilios": "🇬🇷",
    "iliosLighthouse": "🇬🇷",
    "iliosRuins": "🇬🇷",
    "iliosWell": "🇬🇷",
    "junkertown": "🇦🇺",
    "kanezaka": "🇯🇵",
    "kingsRow": "🇬🇧",
    "kingsRowWinter": "🇬🇧",
    "lijiangControlCenter": "🇨🇳",
    "lijiangControlCenterLny": "🇨🇳",
    "lijiangGarden": "🇨🇳",
    "lijiangGardenLny": "🇨🇳",
    "lijiangNightMarket": "🇨🇳",
    "lijiangNightMarketLny": "🇨🇳",
    "lijiangTower": "🇨🇳",
    "lijiangTowerLny": "🇨🇳",
    "malevento": "🇮🇹",
    "necropolis": "🇪🇬",
    "neonJunction": "🇯🇵",
    "nepal": "🇳🇵",
    "nepalSanctum": "🇳🇵",
    "nepalShrine": "🇳🇵",
    "nepalVillage": "🇳🇵",
    "newJunkCity": "🇦🇺",
    "newQueenStreet": "🇨🇦",
    "numbani": "🇳🇬",
    "oasis": "🇮🇶",
    "oasisCityCenter": "🇮🇶",
    "oasisGardens": "🇮🇶",
    "oasisUniversity": "🇮🇶",
    "paraiso": "🇧🇷",
    "paris": "🇫🇷",
    "petra": "🇯🇴",
    "practiceRange": "🎯",
    "rialto": "🇮🇹",
    "route66": "🇺🇸",
    "runasapi": "🇵🇪",
    "samoa": "🇼🇸",
    "shambaliMonastery": "🇳🇵",
    "suravasa": "🇮🇳",
    "templeOfAnubis": "🇪🇬",
    "throneOfAnubis": "🇪🇬",
    "volskaya": "🇷🇺",
    "watchpointGibraltar": "🇬🇮",
    "workshopChamber": "🛠️",
    "workshopExpanse": "🛠️",
    "workshopExpanseNight": "🛠️",
    "workshopGreenScreen": "🛠️",
    "workshopIsland": "🛠️",
    "workshopIslandNight": "🛠️",
}


def submission(data, sub_id):
    """The approved submission's line in community/courses.json, checked."""
    if not ID_RE.fullmatch(sub_id):
        sys.exit(f"{sub_id!r} isn't a submission's id")
    listed = json.loads((data / "community" / "courses.json").read_text("utf-8"))
    entry = next(
        (c for c in listed.get("courses", []) if str(c.get("id")) == sub_id), None
    )
    if not entry:
        sys.exit(f"No submission {sub_id} in community/courses.json")
    if entry.get("status") != "approved":
        sys.exit(f"Submission {sub_id} is {entry.get('status')}, not approved")
    slug = str(entry.get("slug", ""))
    m = SLUG_RE.fullmatch(slug)
    if not m or int(m[1]) != entry.get("n"):
        sys.exit(f"Submission {sub_id} has no number and folder to go in ({slug!r})")
    for key in ("name", "author"):
        if not text_ok(str(entry.get(key, ""))):
            sys.exit(f"Submission {sub_id}'s {key} has characters it can't")
    if not EXPORT_RE.fullmatch(str(entry.get("export", ""))):
        sys.exit(f"Submission {sub_id} has no export")
    if entry.get("map") not in MAP_FLAGS:
        sys.exit(f"Submission {sub_id}'s map {entry.get('map')!r} isn't one we know")
    if not difficulty_ok(str(entry.get("difficulty", ""))):
        sys.exit(
            f"Submission {sub_id}'s difficulty {entry.get('difficulty')!r} isn't one"
        )
    return entry


def write_main(main, entry, export):
    point = getattr(export, "point", 0)
    mode = gamemode_setting(
        export, SimpleNamespace(map=entry["map"], mode=None), current=None, point=point
    )
    text = MAIN_TEMPLATE.format(
        n=entry["n"],
        name=opy_string(entry["name"]),
        author=opy_string(entry["author"]),
        mode=mode,
        slug=entry["slug"],
    )
    if getattr(export, "team", 0) == 2:
        text = text.replace(GAME_SETTINGS_INCLUDE, GAME_SETTINGS_INCLUDE + TEAM_2, 1)
    text = set_point(text, point)
    main.write_text(text, "utf-8")


def add(args):
    data = Path(args.data)
    entry = submission(data, args.id)
    slug = entry["slug"]
    folder = SRC / "courses" / slug
    board = LEADERBOARDS / f"{slug}.opy"
    # Not a number either side has already: the code's courses, or a community course
    for root in (ROOT, data):
        courses = root / "src" / "courses"
        if courses.is_dir() and any(
            p.name.split("-")[0] == str(entry["n"]) for p in courses.iterdir()
        ):
            sys.exit(f"{root.name}'s src/courses/ already has a course {entry['n']}")
        if (root / "leaderboards" / board.name).exists():
            sys.exit(f"{root.name}'s leaderboards/{board.name} already exists")

    lines, _ = latest_export(data / "community" / "exports" / f"{entry['export']}.txt")
    export = parse_export(lines)
    for i, default in enumerate(DEFAULT_COLORS):
        export.defaults.setdefault(3 + i, default)

    folder.mkdir(parents=True)
    main = folder / f"{slug}.opy"
    write_main(main, entry, export)
    (folder / "checkpoints.opy").write_text(
        CHECKPOINTS_TEMPLATE.format(main=main.name), "utf-8"
    )
    (folder / "hints.opy").write_text(HINTS_TEMPLATE, "utf-8")
    board.write_text(LEADERBOARD_TEMPLATE.format(slug=slug), "utf-8")
    set_bots(main, export.cps)
    write_course(main, export, SimpleNamespace(tolerance=0.5, max_gap=1.0))
    # Its translations, as the other courses have them: links to the shared ones
    for po in sorted((SRC / "translations").glob("*.po")):
        (folder / f"{slug}.{po.stem}.po").symlink_to(f"../../translations/{po.name}")
    print(
        f"Course {entry['n']} {entry['name']} by {entry['author']}:"
        f" {len(export.cps) - 1} CPs, {len(export.hints)} hints, in {folder.relative_to(ROOT)}"
    )
    if not args.no_compile:
        check_compiles(main)
    # Onto leaderboard-data, at the same paths (the translations stay links)
    shutil.copytree(folder, data / "src" / "courses" / slug, symlinks=True)
    (data / "leaderboards").mkdir(exist_ok=True)
    shutil.copy2(board, data / "leaderboards" / board.name)
    print(f"Copied to {data}: src/courses/{slug}/ and leaderboards/{board.name}")


def check_compiles(main):
    """Exits unless the course compiles and pastes (Workshop's element limit)."""
    results = compile_files([main], install=True)
    if results is None:
        sys.exit(
            "Compiling needs Node.js and npm, which installs OverPy (or --no-compile)"
        )
    result = results[0]
    if "error" in result:
        sys.exit(f"{main.stem} doesn't compile: {result['error']}")
    elements = result["nbElements"]
    if elements > ELEMENT_LIMIT:
        sys.exit(
            f"{main.stem} is {elements:,} elements, over Workshop's {ELEMENT_LIMIT:,}"
        )
    print(f"{main.stem} compiles: {elements:,} elements")


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(required=True)
    add_parser = commands.add_parser("add", help="add an approved community course")
    add_parser.add_argument("id", help="the submission's id (community/courses.json)")
    add_parser.add_argument(
        "--data", required=True, help="a checkout of the leaderboard-data branch"
    )
    add_parser.add_argument(
        "--no-compile", action="store_true", help="only write the files"
    )
    add_parser.set_defaults(run=add)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
