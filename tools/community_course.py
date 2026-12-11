"""Adds a community course: one published from ballkour.com (Submit your course, under Make
your own; until December 2026, a moderator approved each one there first). It becomes one of
Ballkour's courses, with its own number, folder in src/courses/ and in-game top 10 in
leaderboards/, so it gets a board, runs and ratings like the others. And writes one again
once whoever sent it, or an admin, has changed it there.

Its files are live data, like the in-game top 10s, so they go on the live-data
branch, at the same paths as in the code (src/courses/<n>-<name>/, leaderboards/<n>-<name>.opy).
ballkour.com's Get code and the leaderboard bot read those paths from there first, and the
rest from main, and the bot lists it from its line in community/courses.json there.
.github/workflows/community-course.yml runs it when one is published (the website starts that
workflow), then commits what it wrote to live-data:

    python3 tools/community_course.py add <id> --data <live-data checkout>

and with update, when its name, maker, map or layout changed on the website: its files are
written again from its line and its export, as add writes them, in the same folder (it keeps
the name it was sent with, so its links stay where they are), and its in-game top 10 stays as
it is:

    python3 tools/community_course.py update <id> --data <live-data checkout>

and with delete, once it was deleted there (its line says "deleted"): its folder, its in-game
top 10 and its export come off the live-data checkout. Its runs are already on a legacy board
(the website moved them there), and it stays on the website, retired:

    python3 tools/community_course.py delete <id> --data <live-data checkout>

and with own, once an admin changed one of Ballkour's own courses (1–15) on the website: its
line in own-courses.json on live-data. A new layout names its export (in community/exports/, like a
community course's), which goes into the course's checkpoints.opy and hints.opy, as
tools/editor.py import writes one of Ballkour's courses (its team and settings stay as its file
has them). A new name or Made by goes into its main file (COURSE_NAME, COURSE_AUTHOR), and a new
map into its courseSettings (say once Overwatch drops the map it was on). They're
copied to live-data at the same paths as in the code, where Get code reads them first, so it has
them within minutes, with no release. The copy on main stays as it was. Each file only goes there
while it's not the same as main's, so a change to it on main still reaches players otherwise.
.github/workflows/own-course.yml runs it, with the course's number:

    python3 tools/community_course.py own <n> --data <live-data checkout>

It writes the course here first, in this checkout, so it's compiled with this engine, then
copies it to the live-data checkout.

The submission is on the live-data branch: its line in community/courses.json (name,
author, map, difficulty, its number and folder name, which the website picked as it was
published) and its Export Course in community/exports/<hash>.txt, which the website already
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
    course_point,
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
# The same checks as the website's (COURSE_NAME_OK and COURSE_TEXT_OK in ballkour.com's
# cloudflare/worker.js): letters in any language (with their accents), numbers, spaces and a
# little punctuation, so nothing in them can be read as OverPy (quotes, backslashes, # comments,
# {placeholders}, macro names with _). A course's name is up to 25 characters, and its maker's
# up to 100 (user, 2026-12-10).
TEXT_PUNCTUATION = " .,:;!?'’&()+/-"
TEXT_MOST = {"name": 25, "author": 100}


def text_ok(text, most):
    return (
        1 <= len(text) <= most
        and any(c.isalnum() for c in text)
        and all(
            c.isalnum()
            or unicodedata.category(c).startswith("M")
            or c in TEXT_PUNCTUATION
            for c in text
        )
    )


ID_RE = re.compile(r"^\d{1,9}$")
# One of Ballkour's own courses, by number (own)
N_RE = re.compile(r"^\d{1,3}$")
# The changes to Ballkour's own courses made on the website, on live-data (own)
OWN_FILE = "own-courses.json"
EXPORT_RE = re.compile(r"^[0-9a-f]{32}$")
# One of Ballkour's own courses' game mode settings, and the map it names first (own)
OWN_SETTINGS_RE = re.compile(r"^settings courseSettings\((.*)\)$", re.M)
OWN_MAP_RE = re.compile(r'"enabledMaps": \[\{?"(\w+)"')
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

# A community course: published from ballkour.com (tools/community_course.py)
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
    """The submission's line in community/courses.json, checked: a course that's published
    ("approved", as the ones moderators approved before December 2026 are)."""
    if not ID_RE.fullmatch(sub_id):
        sys.exit(f"{sub_id!r} isn't a submission's id")
    listed = json.loads((data / "community" / "courses.json").read_text("utf-8"))
    entry = next(
        (c for c in listed.get("courses", []) if str(c.get("id")) == sub_id), None
    )
    if not entry:
        sys.exit(f"No submission {sub_id} in community/courses.json")
    if entry.get("status") != "approved":
        sys.exit(f"Submission {sub_id} is {entry.get('status')}, not published")
    slug = str(entry.get("slug", ""))
    m = SLUG_RE.fullmatch(slug)
    if not m or int(m[1]) != entry.get("n"):
        sys.exit(f"Submission {sub_id} has no number and folder to go in ({slug!r})")
    for key in ("name", "author"):
        if not text_ok(str(entry.get(key, "")), TEXT_MOST[key]):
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


def write_files(entry, data, board_text):
    """Writes the course's folder here, from its line and its export, and its in-game top 10
    (board_text) beside the others, so it compiles with this checkout's engine."""
    slug = entry["slug"]
    folder = SRC / "courses" / slug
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
    (LEADERBOARDS / f"{slug}.opy").write_text(board_text, "utf-8")
    set_bots(main, export.cps)
    write_course(main, export, SimpleNamespace(tolerance=0.5, max_gap=1.0))
    # Its translations, as the other courses have them: links to the shared ones
    for po in sorted((SRC / "translations").glob("*.po")):
        (folder / f"{slug}.{po.stem}.po").symlink_to(f"../../translations/{po.name}")
    print(
        f"Course {entry['n']} {entry['name']} by {entry['author']}:"
        f" {len(export.cps) - 1} CPs, {len(export.hints)} hints, in {folder.relative_to(ROOT)}"
    )
    return folder, main


def add(args):
    data = Path(args.data)
    entry = submission(data, args.id)
    slug = entry["slug"]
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

    folder, main = write_files(entry, data, LEADERBOARD_TEMPLATE.format(slug=slug))
    if not args.no_compile:
        check_compiles(main)
    # Onto live-data, at the same paths (the translations stay links)
    shutil.copytree(folder, data / "src" / "courses" / slug, symlinks=True)
    (data / "leaderboards").mkdir(exist_ok=True)
    shutil.copy2(board, data / "leaderboards" / board.name)
    print(f"Copied to {data}: src/courses/{slug}/ and leaderboards/{board.name}")


def update(args):
    data = Path(args.data)
    entry = submission(data, args.id)
    slug = entry["slug"]
    live = data / "src" / "courses" / slug
    if not live.is_dir():
        sys.exit(f"{data.name} has no src/courses/{slug} to update: add it first")
    # Its in-game top 10 as it is on live-data, which the bot keeps up to date
    live_board = data / "leaderboards" / f"{slug}.opy"
    board_text = (
        live_board.read_text("utf-8")
        if live_board.exists()
        else LEADERBOARD_TEMPLATE.format(slug=slug)
    )
    # Written fresh here, so nothing of the old layout is left in it
    here = SRC / "courses" / slug
    if here.exists():
        shutil.rmtree(here)
    folder, main = write_files(entry, data, board_text)
    if not args.no_compile:
        check_compiles(main)
    shutil.rmtree(live)
    shutil.copytree(folder, live, symlinks=True)
    print(f"Copied to {data}: src/courses/{slug}/ (its top 10 stays as it is)")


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


def own(args):
    data = Path(args.data)
    n = args.n
    if not N_RE.fullmatch(n):
        sys.exit(f"{n!r} isn't a course's number")
    listed = json.loads((data / OWN_FILE).read_text("utf-8"))
    entry = listed.get("courses", {}).get(n)
    if not isinstance(entry, dict):
        sys.exit(f"No course {n} in {OWN_FILE}")
    export_hash = str(entry.get("export", ""))
    if export_hash and not EXPORT_RE.fullmatch(export_hash):
        sys.exit(f"Course {n}'s export in {OWN_FILE} isn't one")
    for key in ("name", "author"):
        if key in entry and not text_ok(str(entry[key]), TEXT_MOST[key]):
            sys.exit(f"Course {n}'s {key} in {OWN_FILE} has characters it can't")
    if "map" in entry and entry["map"] not in MAP_FLAGS:
        sys.exit(f"Course {n}'s map {entry['map']!r} in {OWN_FILE} isn't one we know")
    folders = [
        p
        for p in (SRC / "courses").iterdir()
        if p.is_dir() and p.name.split("-")[0] == n
    ]
    if len(folders) != 1:
        sys.exit(
            f"Course {n} isn't one of Ballkour's own (src/courses/ has {len(folders)})"
        )
    folder = folders[0]
    slug = folder.name
    main = folder / f"{slug}.opy"
    live = data / "src" / "courses" / slug
    files = (main.name, "checkpoints.opy", "hints.opy")
    # main's copy of each, to tell whether live-data needs its own
    originals = {name: (folder / name).read_text("utf-8") for name in files}
    # Its checkpoints and hints as players have them now: live-data's, from an earlier change, or
    # else the game's own. A hint with the same route in the export keeps its keyframes.
    for name in ("checkpoints.opy", "hints.opy"):
        if (live / name).exists():
            shutil.copy2(live / name, folder / name)
    if export_hash:
        lines, _ = latest_export(data / "community" / "exports" / f"{export_hash}.txt")
        export = parse_export(lines)
        for i, default in enumerate(DEFAULT_COLORS):
            export.defaults.setdefault(3 + i, default)
        set_bots(main, export.cps)
        write_course(main, export, SimpleNamespace(tolerance=0.5, max_gap=1.0))
        print(
            f"Course {n}: {len(export.cps) - 1} CPs, {len(export.hints)} hints,"
            f" in {folder.relative_to(ROOT)}"
        )
    # Its name and who made it, as the game shows them, where they were changed
    text = main.read_text("utf-8")
    for key, macro in (("name", "COURSE_NAME"), ("author", "COURSE_AUTHOR")):
        if key in entry:
            text = re.sub(
                rf"^#!define {macro} .*$",
                lambda _, value=str(
                    entry[key]
                ): f"#!define {macro} {opy_string(value)}",
                text,
                flags=re.M,
            )
    # Its map, where it was changed: the map's own mode (Skirmish, or Team Deathmatch on a
    # deathmatch map), as a community course's, on the control point it's on. A variant the
    # file named (a time of day) goes with the map it was for.
    settings = OWN_SETTINGS_RE.search(text)
    if "map" in entry and settings:
        named = OWN_MAP_RE.search(settings[1])
        if not named or named[1] != entry["map"]:
            mode = gamemode_setting(
                SimpleNamespace(map="", mode=""),
                SimpleNamespace(map=entry["map"], mode=None),
                current=None,
                point=course_point(text),
            )
            text = (
                text[: settings.start()]
                + f"settings courseSettings({mode})"
                + text[settings.end() :]
            )
            print(f"Course {n}: on {entry['map']} now")
    main.write_text(text, "utf-8")
    if not args.no_compile:
        check_compiles(main)
    live.mkdir(parents=True, exist_ok=True)
    copied, dropped = [], []
    for name in files:
        if (folder / name).read_text("utf-8") != originals[name]:
            shutil.copy2(folder / name, live / name)
            copied.append(name)
        elif (live / name).exists():
            (live / name).unlink()
            dropped.append(name)
    print(
        f"Copied to {data}: src/courses/{slug}/ ({', '.join(copied) or 'nothing'})"
        + (f", took off {', '.join(dropped)} (the same as main's)" if dropped else "")
    )


def delete(args):
    data = Path(args.data)
    if not ID_RE.fullmatch(args.id):
        sys.exit(f"{args.id!r} isn't a submission's id")
    listed = json.loads((data / "community" / "courses.json").read_text("utf-8"))
    entry = next(
        (c for c in listed.get("courses", []) if str(c.get("id")) == args.id), None
    )
    if not entry:
        sys.exit(f"No submission {args.id} in community/courses.json")
    if entry.get("status") != "deleted":
        sys.exit(f"Submission {args.id} is {entry.get('status')}, not deleted")
    slug = str(entry.get("slug", ""))
    m = SLUG_RE.fullmatch(slug)
    if not m or int(m[1]) != entry.get("n"):
        sys.exit(f"Submission {args.id} has no folder ({slug!r})")
    gone = []
    folder = data / "src" / "courses" / slug
    if folder.is_dir():
        shutil.rmtree(folder)
        gone.append(f"src/courses/{slug}/")
    board = data / "leaderboards" / f"{slug}.opy"
    if board.exists():
        board.unlink()
        gone.append(f"leaderboards/{board.name}")
    # Its export, unless another course still has the same one (its layout sent again, as a new
    # course, or given to one of Ballkour's own)
    export = str(entry.get("export", ""))
    own_file = data / OWN_FILE
    owned = (
        json.loads(own_file.read_text("utf-8")).get("courses", {})
        if own_file.exists()
        else {}
    )
    shared = any(
        c is not entry and c.get("export") == export and c.get("status") != "deleted"
        for c in listed.get("courses", [])
    ) or any(isinstance(c, dict) and c.get("export") == export for c in owned.values())
    file = data / "community" / "exports" / f"{export}.txt"
    if EXPORT_RE.fullmatch(export) and not shared and file.exists():
        file.unlink()
        gone.append(f"community/exports/{file.name}")
    print(
        f"Course {entry['n']} {entry.get('name')}: took off {', '.join(gone) or 'nothing (already gone)'}"
    )


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(required=True)
    add_parser = commands.add_parser("add", help="add a published community course")
    add_parser.add_argument("id", help="the submission's id (community/courses.json)")
    add_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    add_parser.add_argument(
        "--no-compile", action="store_true", help="only write the files"
    )
    add_parser.set_defaults(run=add)
    update_parser = commands.add_parser(
        "update", help="write a community course's files again, once it's changed"
    )
    update_parser.add_argument(
        "id", help="the submission's id (community/courses.json)"
    )
    update_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    update_parser.add_argument(
        "--no-compile", action="store_true", help="only write the files"
    )
    update_parser.set_defaults(run=update)
    delete_parser = commands.add_parser(
        "delete", help="take a deleted community course's files off live-data"
    )
    delete_parser.add_argument(
        "id", help="the submission's id (community/courses.json)"
    )
    delete_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    delete_parser.set_defaults(run=delete)
    own_parser = commands.add_parser(
        "own", help="write a new layout of one of Ballkour's own courses onto live-data"
    )
    own_parser.add_argument("n", help="the course's number (own-courses.json)")
    own_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    own_parser.add_argument(
        "--no-compile", action="store_true", help="only write the files"
    )
    own_parser.set_defaults(run=own)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
