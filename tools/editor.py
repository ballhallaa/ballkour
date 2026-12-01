#!/usr/bin/env python3
"""Ballkour's course editor: make a course in-game, then turn it into Workshop code.

Needs Python 3 and Node.js (https://nodejs.org). The first compile installs OverPy from npm
into tools/.overpy, unless VS Code's OverPy extension is there. No VS Code needed.

Making a course:
  1. Once: in Overwatch, Options > Gameplay > General, turn on "Enable Workshop Inspector
     Log File". The import reads what the editor logs there.
  2. A new course: python3 tools/editor.py new --name "My Course" --author You --map paraiso
     makes my-courses/my-course/ and its editor build, my-course (editor).txt there (copied
     to the clipboard). Add --team 2 to start on the map's other spawn, or --point 2 for a Control map's second point. Paste it in Workshop > Workshop Settings > Paste Settings, and
     host. A new course starts blank, in Freemode: Checkpoints > Place Start
     places your start where you aim, then Place End your finish. One of Ballkour's courses:
     compile it with +editor on the end of src/VERSION (e.g. 2026.11.17-beta.00+editor).
     Editor builds start you straight on CP 0, without the lobby, the run's end, the
     scorecard, spectating or the FAQ. Ultimate + Ability 1, which spectates in other builds, is Freecam there:
     you fly as Jetpack Cat in Freemode, through walls, and leaving it drops Wrecking
     Ball on the walkable spot nearest you, still in Freemode. It works while Select holds
     something too.
  3. Hold Interact and press Crouch for the editor's wheel, and keep holding Interact.
     Turn toward an option and click Primary Fire to pick it (on Defaults, Secondary
     Fire picks too, a step up); a group opens its own wheel. Picking the middle goes back a page. Let go of Interact to close it. Orbs and objects go where you
     aimed as you opened the wheel. Undo (far left) and Redo (far right) are on every
     page: they take back or bring back an edit, a hint recorded included, up to 100.
     With the wheel closed, Select stays on until Melee + Reload (Done). Melee and Interact are their modifiers, so on its
     own every key is the game's (the ball grapples and shield bounces, the cat boosts,
     Reload resets the CP); hold the modifier first. Melee doesn't punch meanwhile.
       Select        Marks what's nearest your crosshair in green: this CP's ring, its
                     end ring, one of its orbs or an object. Interact +
                     Primary Fire selects it, locked where it keeps its exact spot.
                     Unlocked (Melee + Secondary Fire), it follows your crosshair (rings
                     dropped onto what's under it).
                     Hold Interact to edit it: Secondary / Primary Fire move it farther /
                     closer (unlocked), or the way you look / the other way (locked).
                     Rings slide along the ground, and lock as you edit them.
                     Interact + Jump + fire: bigger / smaller. Interact + Ability 2 + fire:
                     stronger / weaker (bounce pads). Melee + Jump
                     resets size and strength to what a new one gets (shown once
                     either differs).
                     Melee tapped on its own places it, Melee + Reload (Discard)
                     puts it back. Reload held alone resets the CP meanwhile. With
                     Ultimate held it ignores these, so Ultimate + Interact turns
                     Freemode on or off and keeps holding. Aimed inside
                     a CP's ring, away from its middle, it takes the ring; the middle
                     is left to what's on it. Then it marks the next.
                     Melee + Ability 2 deletes what's marked or held, no need to
                     select it first: a CP's ring deletes the CP, its end ring goes
                     back onto the next CP's start, a goal orb or object is removed.
       Checkpoints   Place Start (a new CP after this one, which you go onto),
                     Place End (where this CP's jump lands), Colors (this CP's own ring,
                     end ring and end ring light shaft colors, stepped like the Defaults'
                     below, Course Default among them for the course's; Melee puts one
                     back to it) and
                     Abilities: Grapples and Shield Bounces each
                     open a page of how many each attempt gets (0 to 5, then
                     Unlimited) and the cooldown between them (0 to 5 s), Primary
                     Fire a step less, Secondary Fire a step more, wrapping around
                     at either end; Piledriver turns on and off.
                     Bhops steps 0 to 5, then Unlimited, and Freewalk steps Off, On
                     (the ground is always safe), Grapple/Fireball (safe at 15+ m/s
                     or grappling; it gives the grapple Unlimited if it had none) and
                     Fireball (safe at 15+ m/s), Primary Fire a step back, Secondary
                     Fire a step on.
                     Place Start and Place End close the wheel and hold the ring as adding
                     an object does: it follows your crosshair, Interact + fire moves
                     it, Interact + Jump + fire sizes it, Melee + Secondary Fire locks
                     it, Melee places it and Melee + Reload cancels. Select
                     moves, sizes, deletes and resets them after.
       Record Hints  On, completing a CP saves the path you took as its hint, as with
                     tools/hints.py.
       Objects       Add Goal Orb (the orbs a CP needs grabbed), Anti-Orb, Anti-Grapple
                     Orb (the grapple can't be fired into it or through it), Bounce Pad
                     and Freewalk Cloud at aim. Select
                     removes them (Melee + Ability 2). Adds hold the new one like
                     Select, unlocked: Melee places it and hands
                     you another the same, Melee + Ability 2 removes the goal
                     orb or object marked red meanwhile, Melee + Reload (Done)
                     stops, throwing away only the unplaced one. On the last CP too,
                     for the jump to the CP you add next: Export Course keeps them,
                     and only editor builds load them until that CP exists.
       Defaults      What each new one gets, on two pages: Objects (orb sizes, bounce
                     pad size and strength) and Checkpoints (CP ring, end
                     ring, and the grapples and shield bounces with their cooldowns,
                     which Place Start gives the CP it adds). Primary Fire a step
                     less, Secondary Fire a step more, past the most back to the
                     least and the other way round. A third page, Colors, has the
                     course's CP Ring, End Ring and Light Shaft (on the end ring;
                     Rainbow is None there) colors, every CP's without its own at
                     once: Primary Fire the color before, Secondary Fire the next.
                     Players start on these and can pick their own in the lobby.
       Export Course Logs the whole course as it is now, for the import below. Wait
                     for "Course exported". Export again after more edits: only the
                     newest export counts, and Undo doesn't change one already made.
  4. Import the newest export:
       python3 tools/editor.py import
     It needs nothing else, so it works on any computer: the export is the whole course
     (CPs, orbs, objects, hints), the map, mode and team it was made on, and its name.
     It writes the course's OverPy files (one of Ballkour's goes back into src/courses/,
     any other into my-courses/<name>/), then compiles <name>.txt to play (copied to the
     clipboard), <name> (editor).txt to keep editing and <name> (lobby finder).txt to find its
     lobby (below), beside a course of the editor's and in builds/ for one of Ballkour's.
       --name, --author   rename it or credit someone else
       --map, --mode      the map's or mode's settings key, if the export's isn't found
       --team      1 or 2: the team players start on, in place of the
                   export's. Team 2 starts at the map's other spawn.
       --point     1, 2 or 3: on a Control map (Ilios, Nepal, ...), the control point
                   the course is on, in place of the export's
       --cp-color, --end-color   the course's CP ring and end ring colors, in place of
                   the export's (Defaults): white, yellow, lime-green, green, turquoise,
                   aqua, sky-blue, blue, violet, purple, rose, red, orange, gray, black,
                   rainbow, color-cycle
       --shaft-color   the end ring's light shaft's, the same but none for rainbow
       --opy       only write the OverPy files, to compile in VS Code yourself
       file        an Inspector log to read, instead of the newest with an export
  5. Where the lobby goes: host <name> (lobby finder).txt (or compile one of Ballkour's courses with
     +lobby-finder on the end of src/VERSION). You start in the sky where the lobby is, flying as
     Freecam's Jetpack Cat (Secondary Fire held is faster, Ability 2 slows it down).
     Interact shows or hides the lobby's main page, which follows you: it's where your
     eyes are, toward the way you face, up and down too. Primary Fire sets the lobby there,
     Reload goes back to the usual spot, 100 m above CP 0, at the usual height up. Ability 1 shows the lobby as players will, as Wrecking
     Ball held there (again: back to the cat). Then
       python3 tools/editor.py lobby
     writes the newest one into the course's checkpoints.opy and compiles its builds again.
       --opy       only write the OverPy files
       file        an Inspector log to read, instead of the newest with a lobby set
"""

import argparse
import re

import course_import

# Objects' codes (cpObjects), as in src/declarations.opy: kind and size in one number,
# (kind + OBJECT_CODE_KINDS * size * OBJECT_SIZE_STEPS) / 100, which fits hintPack's ±1230
# up to 100 m
OBJECT_CODE_KINDS = 14
OBJECT_SIZE_STEPS = 20
# A boop-practice bot spot's code in cpObjects (declarations.opy's OBJECT_BOT)
OBJECT_BOT = -1
# The kinds whose value is their size: anti-orb, anti-grapple orb, freewalk cloud. The
# bounce pad has its strength there.
SIZE_VALUE_KINDS = {0, 11, 13}
VECT_RE = re.compile(r"vect\(([^,()]+),([^,()]+),([^,()]+)\)")
NO_ORB = (0.0, 0.0, 0.0)
# The last CP's abilities when its cps line has none (Checkpoint: Expand Data): a new CP's,
# any grapples, a shield bounce and the piledriver
LAST_ABILITIES = (7, 1, 1)
# The blocks Expand Data unpacks, in the order checkpoints.opy has them, with the comment
# each gets when the import adds it
BLOCKS = {
    "cps": None,
    "cpExtraOrbs": (
        "# More orbs, for checkpoints with several: the checkpoint's number, then the orb. All of a",
        "# checkpoint's orbs have to be grabbed, in any order.",
    ),
    "cpSizes": (
        "# Sizes past cpDefaults: vect(checkpoint, cpSize, nextCpSize), 0 keeps the default",
    ),
    "cpLandings": (
        "# Landings away from a checkpoint, as pairs: vect(checkpoint, 0, 0), then where the jump to",
        "# it lands. Clearing it there teleports the player to the checkpoint.",
    ),
    "cpRules": (
        "# Checkpoint rules: vect(checkpoint, rules, 0), rules adding up the freewalk (2",
        "# Grapple/Fireball, 4 On, 6 Fireball) and 8 * ((bhops + 7) % 8) (0 to 5 bhops, 7 for any",
        "# number)",
    ),
    "cpObjects": (
        "# Other objects, as pairs: vect(checkpoint, value, code), then where it is. The code is",
        "# (kind + 14 * size * 20) / 100. Kinds: 0 anti-orb, 9 bounce pad, 11 anti-grapple orb,",
        "# 13 freewalk cloud. The value is a bounce pad's strength, or the others' size. Code -1 is",
        "# a boop-practice bot's spot.",
    ),
    "cpDefaults[7]": (
        "# Checkpoints' own colors: vect(checkpoint, which, color), which 0 its ring, 1 its end ring,",
        "# 2 its end ring's light shaft, and color the color's index in cpDefaults' + 1.",
    ),
}


def find_block(lines, name):
    """The first and past-the-last line of `name = hintPack(...)`, with the comment lines
    right above it, or None."""
    for i, line in enumerate(lines):
        if line.strip() == f"{name} = hintPack(":
            end = i + 1
            while lines[end].strip() != ")":
                end += 1
            start = i
            while start > 0 and lines[start - 1].strip().startswith("#"):
                start -= 1
            return start, i, end + 1
    return None


def block_vects(lines, name):
    found = find_block(lines, name)
    if not found:
        return []
    text = "\n".join(lines[found[1] : found[2]])
    return [tuple(float(c) for c in v) for v in VECT_RE.findall(text)]


def fmt(number, fixed):
    """Like the file's own numbers: 2 decimals, fixed (5.00) or trimmed (5)."""
    text = f"{number:.2f}"
    if not fixed:
        text = text.rstrip("0").rstrip(".")
    return "0" if text in ("-0", "-0.00") else text


def vect(values, fixed=False):
    return f"vect({', '.join(fmt(c, fixed) for c in values)})"


def write_cps(path, cps, defaults):
    lines = path.read_text().splitlines()
    text = "\n".join(lines)
    # Unchanged vectors keep their text, new ones the style of the file's locations. The
    # same to 2 decimals, which is all hintPack() keeps in-game, so 30.354 in the file stays
    # as written when the game sends back 30.35.
    originals = {}
    number = r"\s*(-?\d+(?:\.\d+)?)\s*"
    for m in re.finditer(rf"vect\({number},{number},{number}\)", text):
        originals.setdefault(tuple(round(float(c), 2) for c in m.groups()), m[0])
    found = find_block(lines, "cps")
    fixed = bool(re.search(r"-?\d+\.\d0\b", "\n".join(lines[found[1] : found[2]])))

    def write(values, fixed=False):
        values = tuple(float(c) for c in values)
        return originals.get(tuple(round(c, 2) for c in values)) or vect(
            values, fixed and values != NO_ORB
        )

    rows = {
        "cps": [],
        "cpExtraOrbs": [],
        "cpSizes": [],
        "cpLandings": [],
        "cpRules": [],
        "cpObjects": [],
        "cpDefaults[7]": [],
    }
    for i, cp in enumerate(cps):
        last = i == len(cps) - 1
        # The line's orb has the default size, so a first orb with its own goes with the
        # rest. The last CP's line has no orb: its orbs (placed for its next CP's jump before
        # that CP exists, which only editor builds load) all go with the rest.
        orbs = cp.get("orbs", [])
        sized_first = orbs and orbs[0][1]
        in_line = orbs and not sized_first and not last
        if not last:
            line_orb = orbs[0][0] if in_line else NO_ORB
            rows["cps"].append(
                [(cp["loc"], fixed), (cp["abilities"], False), (line_orb, fixed)]
            )
        for orb, size in orbs[1 if in_line else 0 :]:
            rows["cpExtraOrbs"].append([((i, size, 0), False), (orb, fixed)])
        if last:
            # Then its abilities, which only editor builds load, unless they're the ones
            # Expand Data gives it without them (a new CP's)
            abilities = cp.get("abilities")
            rows["cps"].append(
                [(cp["loc"], fixed)]
                + (
                    [(abilities, False)]
                    if abilities and abilities != LAST_ABILITIES
                    else []
                )
            )
        elif cp["landing"] is not None:
            rows["cpLandings"].append([((i + 1, 0, 0), False), (cp["landing"], fixed)])
        if cp.get("rules"):
            rows["cpRules"].append([((i, cp["rules"], 0), False)])
        if cp.get("bot"):
            rows["cpObjects"].append([((i, 0, OBJECT_BOT), False), (cp["bot"], fixed)])
        for kind, size, pos, strength in cp.get("objects", []):
            value = size if kind in SIZE_VALUE_KINDS else strength
            code = (kind + OBJECT_CODE_KINDS * round(size * OBJECT_SIZE_STEPS)) / 100
            rows["cpObjects"].append([((i, value, code), False), (pos, fixed)])
    sizes = []
    for i, cp in enumerate(cps):
        size = cp["size"] if cp["size"] not in (None, defaults.get(0)) else 0
        end = cp.get("end_size")
        end = end if end not in (None, defaults.get(2)) else 0
        if size or end:
            sizes.append(((i, size, end), False))
    # cpSizes and the colors are 4 to a line, the rest a checkpoint or orb to a line
    rows["cpSizes"] = [sizes[k : k + 4] for k in range(0, len(sizes), 4)]
    colors = [
        ((i, which, color), False)
        for i, cp in enumerate(cps)
        for which, color in enumerate(cp.get("colors", ()))
        if color
    ]
    rows["cpDefaults[7]"] = [colors[k : k + 4] for k in range(0, len(colors), 4)]
    after = None
    for name, comment in BLOCKS.items():
        found = find_block(lines, name)
        new = [tuple(float(c) for c in v) for row in rows[name] for v, _ in row]
        if found and new == block_vects(lines, name):
            after = found[2]
            continue
        if not new:
            if found:
                del lines[found[0] : found[2]]
            continue
        indent = (
            " " * (len(lines[found[1]]) - len(lines[found[1]].lstrip()))
            if found
            else "    "
        )
        body = [f"{indent}{name} = hintPack(", f"{indent}    ["]
        body += [
            f"{indent}        {', '.join(write(v, f) for v, f in row)},"
            for row in rows[name]
        ]
        body[-1] = body[-1][:-1]
        body += [f"{indent}    ]", f"{indent})"]
        if found:
            lines[found[1] : found[2]] = body
            after = found[1] + len(body)
        else:
            body = [f"{indent}{c}" for c in comment] + body
            lines[after:after] = body
            after += len(body)
    # Expand Data only reads objects and rules (freewalk, bhops) when the
    # course has them (HAS_OBJECTS, HAS_FREEWALK)
    switches = {
        "CP_OBJECTS": any(cp.get("objects") for cp in cps[:-1]),
        "FREEWALK": any(cp.get("rules", 0) for cp in cps[:-1]),
    }
    for i, line in enumerate(lines):
        for name, on in switches.items():
            if line.startswith(f"#!define {name} "):
                lines[i] = f"#!define {name} {int(on)}"
    path.write_text("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(required=True)

    def course_options(command):
        command.add_argument(
            "--name", help="the course's name (default: what it's called)"
        )
        command.add_argument("--author", help="who made it, credited in-game")
        command.add_argument(
            "--team",
            type=int,
            choices=(1, 2),
            help="the team players start on, 2 for the map's other spawn (default: the"
            " export's, or what the course has; team 1 for a new one)",
        )
        command.add_argument(
            "--point",
            type=int,
            choices=(1, 2, 3),
            help="on a Control map, the control point the course is on (default: the"
            " export's, or what the course has; any for a new one)",
        )
        command.add_argument(
            "--opy",
            action="store_true",
            help="only write the OverPy files, without compiling them to Workshop code",
        )

    import_parser = commands.add_parser(
        "import",
        help="turn the newest Export Course into the course's files and Workshop code",
    )
    import_parser.add_argument(
        "file",
        nargs="?",
        help="Inspector log file (default: the newest one with an Export Course)",
    )
    course_options(import_parser)
    import_parser.add_argument(
        "--map",
        help="the map's settings key, e.g. watchpointGibraltar (default: the export's)",
    )
    import_parser.add_argument(
        "--mode",
        help="the game mode's settings key (default: the export's, or skirmish)",
    )
    for flag, ring, names in (
        ("--cp-color", "CP ring", course_import.RING_COLORS),
        ("--end-color", "end ring", course_import.RING_COLORS),
        ("--shaft-color", "end ring's light shaft", course_import.SHAFT_COLORS),
    ):
        import_parser.add_argument(
            flag,
            choices=names,
            help=f"the course's {ring} color (default: the export's)",
        )
    hint_options = (
        (
            "--tolerance",
            float,
            0.5,
            "max distance in meters a simplified hint may stray (default: 0.5)",
        ),
        ("--max-gap", float, 1.0, "max seconds between hint keyframes (default: 1.0)"),
    )
    for flag, kind, default, text in hint_options:
        import_parser.add_argument(flag, type=kind, default=default, help=text)
    import_parser.set_defaults(run=lambda args: course_import.import_export(args))

    lobby_parser = commands.add_parser(
        "lobby",
        help="write where the lobby finder set the lobby into its course, and compile it",
    )
    lobby_parser.add_argument(
        "file",
        nargs="?",
        help="Inspector log file (default: the newest one with a lobby set)",
    )
    lobby_parser.add_argument(
        "--opy",
        action="store_true",
        help="only write the OverPy files, without compiling them to Workshop code",
    )
    lobby_parser.set_defaults(run=lambda args: course_import.set_lobby(args))

    new_parser = commands.add_parser(
        "new", help="start a new course: a blank one, and its editor build"
    )
    course_options(new_parser)
    new_parser.add_argument(
        "--map", help="the map's settings key, e.g. watchpointGibraltar (default: any)"
    )
    new_parser.add_argument(
        "--mode", help="the game mode's settings key (default: skirmish)"
    )
    new_parser.set_defaults(run=lambda args: course_import.new_course(args))

    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
