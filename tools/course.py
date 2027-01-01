"""Adds a course: one published from ballkour.com (Submit your course, under Make
your own; until December 2026, a moderator approved each one there first). It becomes one of
Ballkour's courses, with its own number, folder in src/courses/, and in-game top 10 in
leaderboards/, so it gets a board, runs, and ratings like the others. And writes one again
once whoever sent it, or an admin, has changed it there.

Its files are live data, like the in-game top 10s, so they go on the live-data
branch, at the same paths as in the code (src/courses/<n>-<name>/, leaderboards/<n>-<name>.opy).
ballkour.com's Get code and Ballkyrie read those paths from there first, and the
rest from main, and the bot lists it from its line in courses.json there.
.github/workflows/course.yml runs it when one is published (the website starts that
workflow), then commits what it wrote to live-data:

    python3 tools/course.py add <id> --data <live-data checkout>

and with update, when its name, maker, map, layout, lobby, or hints changed on the website: its files are
written again in place, from its line (it keeps the folder it was sent with, so its links stay
where they are), and its in-game top 10 stays as it is. Every course is on that list, Ballkour's
first ones (1-15) too, whose files were made by hand, so update only changes what the line says:
COURSE_NAME and COURSE_AUTHOR in its main file, its map in its courseSettings, and with an export,
its layout (checkpoints.opy and hints.opy, as tools/course_maker.py import writes them, a hint
with the same route keeping its keyframes) and where players start (its control point and team). One of
1-15 without an export (its first layout, or a new one undone) gets the layout it was made with
back, from original/ in its folder. A lobby on its line (moved with the lobby finder, in its Edit
form on the website) goes over the layout's own, in checkpoints.opy. Its text hints (written in
its Edit form, each on a CP) go in hint-texts.opy, which its main file includes after hints.opy,
or neither without any:

    python3 tools/course.py update <id> --data <live-data checkout>

and with delete, once it was archived or deleted there (its line says "deleted"): its folder goes
in retired/ on the live-data checkout, and its in-game top 10 comes off. Its runs are already on a
legacy board, or off every board (the website moved them). It can be restored on the website, any
time when it's archived, and for 90 days when it was deleted completely ("purged"), and update
then takes its folder back out of retired/. Once a deleted one can't be, the website takes "back"
off its line and runs delete again, which takes its folder and its export off for good:

    python3 tools/course.py delete <id> --data <live-data checkout>

It writes the course here first, in this checkout, so it's compiled with this engine, then
copies it to the live-data checkout.

The submission is on the live-data branch: its line in courses.json (name,
author, map, difficulty, its number and folder name, which the website picked as it was
published) and its export in exports/<hash>.txt, which the website already
cut down to the export's own lines, with the course maker's edits played onto it. Only numbers
from the export make it into the course files, the same
as tools/course_maker.py import, and the name and author come from the website's form, checked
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
    set_point,
    write_course,
    write_lobby,
)
import hints as hint_tool
from overpy import SRC, compile_files

LEADERBOARDS = ROOT / "leaderboards"
# Where an archived or deleted course's folder is on live-data until it's restored
RETIRED = "retired"
# The same checks as the website's (COURSE_NAME_OK and COURSE_TEXT_OK in ballkour.com's
# cloudflare/worker.js): letters in any language (with their accents), numbers, spaces, and a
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
EXPORT_RE = re.compile(r"^[0-9a-f]{32}$")
# A course's game mode settings, and the map it names first (update)
SETTINGS_RE = re.compile(r"^settings courseSettings\((.*)\)$", re.M)
MAP_RE = re.compile(r'"enabledMaps": \[\{?"(\w+)"')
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


# Text hints, from the course's Edit form on the website (its line's "hintTexts": [{"cp",
# "text"}], see cleanHintTexts in ballkour.com's worker.js): the same characters as its name,
# and line breaks. The game shows a CP's hint as a HUD text under the course's credit while hints
# are on, which doesn't wrap, so the lines are broken here: at HINT_LINE characters, where it
# stays well inside the screen (2026-12-18 labs), never inside a word, which is why a word is
# up to HINT_WORD. The website breaks them the same way (hintLines in its course-maker/import.js),
# for Preview changes.
HINT_MOST = 200
HINT_LINE = 70
HINT_WORD = 30
HINT_CHAR_RE = re.compile(r"[^\W_]|[ .,:;!?'’&()+/-]")
HINT_TEXTS = "hint-texts.opy"
HINTS_INCLUDE = '#!include "hints.opy"\n'
HINT_TEXTS_INCLUDE = f'#!include "{HINT_TEXTS}"\n'
# Hints per rule, so no one rule gets too big to paste
HINTS_PER_RULE = 25


def hint_lines(text):
    """A hint's text as the game shows it: each of its lines' words, broken into lines of up
    to HINT_LINE characters, with no blank lines (they make the text taller)."""
    lines = []
    for line in text.split("\n"):
        row = ""
        for word in line.split():
            if row and len(row) + 1 + len(word) > HINT_LINE:
                lines.append(row)
                row = word
            else:
                row = f"{row} {word}" if row else word
        if row:
            lines.append(row)
    return lines


def hint_ok(text):
    lines = hint_lines(text)
    words = [w for line in lines for w in line.split()]
    return (
        bool(lines)
        and len("\n".join(lines)) <= HINT_MOST
        and all(len(w) <= HINT_WORD for w in words)
        and all(
            HINT_CHAR_RE.fullmatch(c) or unicodedata.category(c).startswith("M")
            for c in "".join(words)
        )
    )


def hints_of(entry, cps):
    """The line's text hints as [(cp, lines)] by CP, checked: a CP the course has, before its
    last (a hint is for the jump from it), once each."""
    hints = entry.get("hintTexts") or []
    if not isinstance(hints, list):
        sys.exit(f"Submission {entry.get('id')}'s hints aren't a list")
    out = {}
    for hint in hints:
        cp = hint.get("cp") if isinstance(hint, dict) else None
        text = hint.get("text") if isinstance(hint, dict) else None
        if not isinstance(cp, int) or isinstance(cp, bool) or not 0 <= cp < cps - 1:
            sys.exit(f"Submission {entry.get('id')} has a hint on CP {cp!r}, which it hasn't")
        if cp in out:
            sys.exit(f"Submission {entry.get('id')} has two hints on CP {cp}")
        if not isinstance(text, str) or not hint_ok(text):
            sys.exit(f"Submission {entry.get('id')}'s hint on CP {cp} isn't one it can have")
        out[cp] = hint_lines(text)
    return sorted(out.items())


def write_hint_texts(main, hints):
    """The text hints into hint-texts.opy, which the main file includes after hints.opy, or
    neither without any."""
    path = main.with_name(HINT_TEXTS)
    text = main.read_text("utf-8").replace(HINT_TEXTS_INCLUDE, "")
    if not hints:
        path.unlink(missing_ok=True)
        main.write_text(text, "utf-8")
        return
    if HINTS_INCLUDE not in text:
        sys.exit(f"{main.name} doesn't include hints.opy, which its hint texts go after")
    main.write_text(
        text.replace(HINTS_INCLUDE, HINTS_INCLUDE + HINT_TEXTS_INCLUDE, 1), "utf-8"
    )
    rules = []
    for start in range(0, len(hints), HINTS_PER_RULE):
        block = hints[start : start + HINTS_PER_RULE]
        last = block[-1][0]
        cps = ", ".join(str(cp) for cp, _ in block)
        # Each line as OverPy reads it, with "\n" between them
        texts = "".join(
            '        "' + "\\n".join(opy_string(line)[1:-1] for line in lines) + '",\n'
            for _, lines in block
        )
        # The first block sets them, the others add on (the rules run in this order)
        cps_to = "hintTexts[0] = " if start == 0 else "hintTexts[0] = hintTexts[0].concat("
        texts_to = "hintTexts[1] = " if start == 0 else "hintTexts[1] = hintTexts[1].concat("
        end = "" if start == 0 else ")"
        rules.append(
            f'rule "Hint Texts (CPs {block[0][0]}-{last})":\n'
            + (
                "    # Written by tools/course.py from the course's Edit form on ballkour.com,\n"
                "    # where its maker changes them. hintTexts[0]: the CPs with a text hint, and\n"
                "    # hintTexts[1]: each one's text, its lines broken at 70 characters.\n"
                if start == 0
                else ""
            )
            + f"    {cps_to}[{cps}]{end}\n"
            + f"    {texts_to}[\n{texts}    ]{end}\n"
        )
    path.write_text(f'#!mainFile "{main.name}"\n\n\n' + "\n\n".join(rules), "utf-8")


MAIN_TEMPLATE = """#!include "../../VERSION"
#!include "../../game-settings.opy"
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../minify.js"

# Published from ballkour.com (tools/course.py)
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
# The in-game top 10, empty: Ballkyrie fills it in (game-boards.mjs)
LEADERBOARD_TEMPLATE = """#!mainFile "../src/courses/{slug}/{slug}.opy"

rule "Leaderboard":
    # Not in course maker builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes, then a # discord: ID comment to link the player
    lb = []
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way, with
    # assistedLbRunInfo(rank, date, link) for its runs' info in loadRunInfo
    assistedLb = []
"""
# Each map's flag on the boards, the same as the website's (MAP_FLAGS in index.html and
# cloudflare/worker.js): Skirmish's maps, the deathmatch maps (played in Team Deathmatch),
# and the Practice Range. A new one goes in ballkyrie/route-ideas.mjs too, for its post
# on Discord.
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
    "midtown": "🇺🇸",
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


def submission(data, sub_id, needs_export=True):
    """The course's line in courses.json, checked: a course that's published
    ("approved", as the ones moderators approved before December 2026 are). A new one needs
    its export; one of Ballkour's first courses (1-15) has none until its layout is changed."""
    if not ID_RE.fullmatch(sub_id):
        sys.exit(f"{sub_id!r} isn't a submission's id")
    listed = json.loads((data / "courses.json").read_text("utf-8"))
    entry = next(
        (c for c in listed.get("courses", []) if str(c.get("id")) == sub_id), None
    )
    if not entry:
        sys.exit(f"No submission {sub_id} in courses.json")
    if entry.get("status") != "approved":
        sys.exit(f"Submission {sub_id} is {entry.get('status')}, not published")
    slug = str(entry.get("slug", ""))
    m = SLUG_RE.fullmatch(slug)
    if not m or int(m[1]) != entry.get("n"):
        sys.exit(f"Submission {sub_id} has no number and folder to go in ({slug!r})")
    for key in ("name", "author"):
        if not text_ok(str(entry.get(key, "")), TEXT_MOST[key]):
            sys.exit(f"Submission {sub_id}'s {key} has characters it can't")
    export = str(entry.get("export", ""))
    if (needs_export or export) and not EXPORT_RE.fullmatch(export):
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
    lines, _ = latest_export(data / "exports" / f"{entry['export']}.txt")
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
    LEADERBOARDS.mkdir(exist_ok=True)
    (LEADERBOARDS / f"{slug}.opy").write_text(board_text, "utf-8")
    write_course(main, export, SimpleNamespace(tolerance=0.5, max_gap=1.0))
    write_hint_texts(main, hints_of(entry, hint_tool.cp_count(main)))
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
    # Not a number either side has already: the code's courses, or the list's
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
    """Writes a course's files again from its line, in place: Ballkour's first courses (1-15)
    were made by hand, so nothing is written from the template, only what the line says.
    Its in-game top 10 stays as it is."""
    data = Path(args.data)
    entry = submission(data, args.id, needs_export=False)
    slug = entry["slug"]
    live = data / "src" / "courses" / slug
    # One that was archived or deleted, and restored on the website: its folder is still set aside
    aside = data / RETIRED / slug
    if aside.is_dir():
        if live.is_dir():
            shutil.rmtree(aside)
        else:
            live.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(aside, live)
            print(f"Back from {RETIRED}/{slug}/")
    if not live.is_dir():
        sys.exit(f"{data.name} has no src/courses/{slug} to update: add it first")
    # Its files as they are on live-data, here, so it's compiled with this engine
    here = SRC / "courses" / slug
    if here.exists():
        shutil.rmtree(here)
    shutil.copytree(live, here, symlinks=True)
    # And its in-game top 10, which its main file includes (an empty one if it has none yet)
    board = data / "leaderboards" / f"{slug}.opy"
    LEADERBOARDS.mkdir(exist_ok=True)
    (LEADERBOARDS / board.name).write_text(
        board.read_text("utf-8") if board.exists() else LEADERBOARD_TEMPLATE.format(slug=slug),
        "utf-8",
    )
    main = here / f"{slug}.opy"
    text = main.read_text("utf-8")
    was_point = course_point(text)
    export = None
    if entry.get("export"):
        # Its layout from its export. A hint with the same route in it keeps its keyframes.
        lines, _ = latest_export(data / "exports" / f"{entry['export']}.txt")
        export = parse_export(lines)
        for i, default in enumerate(DEFAULT_COLORS):
            export.defaults.setdefault(3 + i, default)
        # Where players start: the export's control point and team
        point = getattr(export, "point", 0)
        text = set_point(text, point)
        text = text.replace(TEAM_2, "")
        if getattr(export, "team", 0) == 2:
            text = text.replace(GAME_SETTINGS_INCLUDE, GAME_SETTINGS_INCLUDE + TEAM_2, 1)
    else:
        # Its first layout, made by hand (one of 1-15 whose new layout was undone): kept in original/.
        # Where players start was the new one's, and theirs are all on team 1, on no control point.
        text = set_point(text.replace(TEAM_2, ""), 0)
        for name in ("checkpoints.opy", "hints.opy"):
            if (here / "original" / name).exists():
                shutil.copy2(here / "original" / name, here / name)
    # Its name and who made it, as the game shows them
    for key, macro in (("name", "COURSE_NAME"), ("author", "COURSE_AUTHOR")):
        text = re.sub(
            rf"^#!define {macro} .*$",
            lambda _, value=str(entry[key]): f"#!define {macro} {opy_string(value)}",
            text,
            flags=re.M,
        )
    # Its map, once it changed (or the control point players start on did): the map's own mode
    # (Skirmish, or Team Deathmatch on a deathmatch map), on that point. A variant the file named (a
    # time of day) goes with the map it was for, so it's kept until then.
    settings = SETTINGS_RE.search(text)
    if settings:
        named = MAP_RE.search(settings[1])
        if not named or named[1] != entry["map"] or course_point(text) != was_point:
            mode = gamemode_setting(
                export or SimpleNamespace(map="", mode=""),
                SimpleNamespace(map=entry["map"], mode=None),
                current=None,
                point=course_point(text),
            )
            text = (
                text[: settings.start()]
                + f"settings courseSettings({mode})"
                + text[settings.end() :]
            )
    main.write_text(text, "utf-8")
    if export:
        write_course(main, export, SimpleNamespace(tolerance=0.5, max_gap=1.0))
        print(
            f"Course {entry['n']}: {len(export.cps) - 1} CPs, {len(export.hints)} hints,"
            f" in {here.relative_to(ROOT)}"
        )
    # Its lobby, where the lobby finder moved it on the website, over the layout's own
    lobby = lobby_of(entry.get("lobby"))
    if lobby:
        write_lobby(here / "checkpoints.opy", lobby)
        print(f"Course {entry['n']}: its lobby {'at ' + str(lobby[0]) if lobby[0] else 'at the usual spot'}")
    # Its text hints, on whatever layout it has now (the website moves them to a new one's CPs)
    hints = hints_of(entry, hint_tool.cp_count(main))
    write_hint_texts(main, hints)
    if hints:
        print(f"Course {entry['n']}: text hints on CPs {', '.join(str(cp) for cp, _ in hints)}")
    if not args.no_compile:
        check_compiles(main)
    shutil.rmtree(live)
    shutil.copytree(here, live, symlinks=True)
    print(f"Copied to {data}: src/courses/{slug}/ (its top 10 stays as it is)")


def lobby_of(lobby):
    """A line's lobby ({"spot": [x, y, z] or null, "angle", "tilt"}, see cleanLobby in ballkour.com's
    worker.js) as write_lobby takes it, (spot or None, angle, tilt), or None without a good one."""
    if not isinstance(lobby, dict):
        return None
    num = lambda v: isinstance(v, (int, float)) and not isinstance(v, bool) and abs(v) <= 100000
    spot = lobby.get("spot")
    if spot is not None and not (isinstance(spot, list) and len(spot) == 3 and all(map(num, spot))):
        return None
    if not num(lobby.get("angle")) or not num(lobby.get("tilt")):
        return None
    return (tuple(round(float(v), 2) for v in spot) if spot else None, round(float(lobby["angle"]), 2), round(float(lobby["tilt"]), 2))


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


def for_good(entry):
    """Whether a course was deleted completely, too long ago to be restored on the website."""
    return entry.get("status") == "deleted" and bool(entry.get("purged")) and "back" not in entry


def delete(args):
    data = Path(args.data)
    if not ID_RE.fullmatch(args.id):
        sys.exit(f"{args.id!r} isn't a submission's id")
    listed = json.loads((data / "courses.json").read_text("utf-8"))
    entry = next(
        (c for c in listed.get("courses", []) if str(c.get("id")) == args.id), None
    )
    if not entry:
        sys.exit(f"No submission {args.id} in courses.json")
    if entry.get("status") != "deleted":
        sys.exit(f"Submission {args.id} is {entry.get('status')}, not deleted")
    slug = str(entry.get("slug", ""))
    m = SLUG_RE.fullmatch(slug)
    if not m or int(m[1]) != entry.get("n"):
        sys.exit(f"Submission {args.id} has no folder ({slug!r})")
    did = []
    folder = data / "src" / "courses" / slug
    aside = data / RETIRED / slug
    if folder.is_dir():
        # The links in it still work once it's moved back
        if aside.is_dir():
            shutil.rmtree(aside)
        aside.parent.mkdir(exist_ok=True)
        shutil.move(folder, aside)
        did.append(f"src/courses/{slug}/ is in {RETIRED}/ now")
    board = data / "leaderboards" / f"{slug}.opy"
    if board.exists():
        board.unlink()
        did.append(f"leaderboards/{board.name} is off")
    if for_good(entry):
        if aside.is_dir():
            shutil.rmtree(aside)
            did.append(f"{RETIRED}/{slug}/ is off")
        # Its export, unless another course has the same one (its layout sent again, as a new
        # course, or given to another course as a new layout)
        export = str(entry.get("export", ""))
        shared = any(
            c is not entry and c.get("export") == export and not for_good(c)
            for c in listed.get("courses", [])
        )
        file = data / "exports" / f"{export}.txt"
        if EXPORT_RE.fullmatch(export) and not shared and file.exists():
            file.unlink()
            did.append(f"exports/{file.name} is off")
    print(
        f"Course {entry['n']} {entry.get('name')}: {', '.join(did) or 'nothing to take off (already gone)'}"
    )


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(required=True)
    add_parser = commands.add_parser("add", help="add a course published on ballkour.com")
    add_parser.add_argument("id", help="the submission's id (courses.json)")
    add_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    add_parser.add_argument(
        "--no-compile", action="store_true", help="only write the files"
    )
    add_parser.set_defaults(run=add)
    update_parser = commands.add_parser(
        "update", help="write a course's files again, once it's changed"
    )
    update_parser.add_argument(
        "id", help="the submission's id (courses.json)"
    )
    update_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    update_parser.add_argument(
        "--no-compile", action="store_true", help="only write the files"
    )
    update_parser.set_defaults(run=update)
    delete_parser = commands.add_parser(
        "delete", help="set an archived or deleted course's files aside"
    )
    delete_parser.add_argument(
        "id", help="the submission's id (courses.json)"
    )
    delete_parser.add_argument(
        "--data", required=True, help="a checkout of the live-data branch"
    )
    delete_parser.set_defaults(run=delete)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
