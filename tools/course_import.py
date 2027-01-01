"""Turns the course the in-game course maker logs into a course: its OverPy files, and its
Workshop code to paste. Used by tools/course_maker.py (import and new), which explains the
workflow.

The course maker logs the whole course to the Inspector log as the match starts, then each edit
(src/engine/course-maker/export.opy), and latest_export plays the edits onto it, so an import
needs nothing else: not the course's earlier files. It goes into my-courses/<name>/, made from
scratch the first time. One of Ballkour's courses (an export with its number) is changed on
ballkour.com instead, with its Edit form.
"""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from types import SimpleNamespace

import hints as hint_tool
from inspector_log import LOG_NAME_RE, WORKSHOP_LOG_DIRS, read_text
from overpy import SRC, compile_files, find_overpy
from translations import write_packed_labels

ROOT = SRC.parent
MY_COURSES = ROOT / "my-courses"
# The lines are read as builds from before 2026-12-31 logged them, "editor export cp ..." and so
# on, which older logs and the courses' saved exports have. Newer builds' go through
# old_lines first.
EXPORT_RE = re.compile(r"\beditor export (\w+)\b ?(.*?)\s*$")
# The lobby finder's Start, Set, and Reset (src/engine/lobby-finder.opy): the course's number, the
# lobby's spot (a vector, or 0 for the usual one), its angle, its tilt, then the course's
# name
LOBBY_RE = re.compile(
    r"\beditor lobby (-?\d+) (\([^()]*\)|0) (-?[\d.]+) (-?[\d.]+) ?(.*?)\s*$"
)
NUMBER_RE = re.compile(r"-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?")
# Workshop's element limit, past which a paste is refused
ELEMENT_LIMIT = 32768
# Values within this are the same: the log prints 2 decimals
SAME = 0.006
# How often the Hint Recorder takes a point, in seconds (Hint Recorder: Record Route)
RECORD_STEP = 0.1
# A goal orb's kind in the course maker's export, which keeps them with the objects (OBJECT_ORB)
OBJECT_ORB = 12
# A bounce pad's kind, gone (2026-12-20): an older log's are left out
OBJECT_BOUNCE_PAD = 9


# The course maker's cp, last, and object lines since 2026-12-29
# (src/engine/course-maker/export.opy)
NEW_LINES = {
    "cp": re.compile(
        r"(\d+ \([^()]*\)) \(([^\s(),]+), ([^\s(),]+), ([^\s(),]+)\)"
        r" ([^\s()]+ [^\s()]+ \([^()]*\)) (\([^()]*\))"
    ),
    "last": re.compile(
        r"(\([^()]*\) [^\s()]+) ([^\s()]+) \(([^\s(),]+), ([^\s(),]+), ([^\s(),]+)\)"
    ),
    "object": re.compile(r"(\d+ \d+) ([^\s()]+) (\([^()]*\))"),
}


def full_line(m):
    """An export's line (an EXPORT_RE match) as builds from before 2026-12-29 logged it, which
    is how the rest here reads it. Three kinds of line had numbers nothing used any more: a
    0 between the grapples and the piledriver (shield bounces), with the rules on their own,
    two zeroes after the last CP's ring color (light shafts), and an object's size again (a
    bounce pad's strength). ballkour.com's course-maker/import.js does the same (exportLine), so an
    unchanged course's lines stay the same as the ones it has saved."""
    new = m[1] in NEW_LINES and NEW_LINES[m[1]].fullmatch(m[2])
    if not new:
        return m
    if m[1] == "cp":
        start, grapples, piledriver, rules, rings, colors = new.groups()
        line = f"{start} ({grapples}, 0.00, {piledriver}) {rings} {float(rules):g} {colors}"
    elif m[1] == "last":
        start, color, grapples, piledriver, rules = new.groups()
        # One reset to the course's is null, should the log ever have it as a word
        color = color if NUMBER_RE.fullmatch(color) else 0
        line = (
            f"{start} ({float(color):.2f}, 0.00, 0.00) ({grapples}, 0.00, {piledriver})"
            f" {float(rules):g}"
        )
    else:
        start, size, location = new.groups()
        line = f"{start} {size} {size} {location}"
    return EXPORT_RE.search(f"editor export {m[1]} {line}")


# A line of a build from 2026-12-31 on: its time in the match, a letter, and the rest
# (src/engine/course-maker/export.opy lists them)
SHORT_RE = re.compile(r"(\s*(?:\[[^\]]*\]\s*)*)([a-z@+-])(?: (.*?))?\s*")
_N = r"-?\d+(?:\.\d+)?"
_V = f"{_N},{_N},{_N}"
# The ones that are an older line written shorter: its first words, and what's after them
SHORT_LINES = {
    "s": ("export start", rf"\d+ {_V} {_V} \d+"),
    "d": ("export defaults", rf"\d+ {_V} {_V} \d+"),
    "c": ("export cp", rf"\d+ {_V} {_V} {_N} {_N} {_V} {_V}"),
    "f": ("export last", rf"{_V} {_N} {_N} {_V}"),
    "o": ("export object", rf"\d+ \d+ {_N} {_V}"),
    "l": ("export lobby", rf"(?:0|{_V}) {_N} {_N}"),
    "t": ("export team", _N),
    "p": ("export point", _N),
    "e": ("export end", _N),
}
# The ones with a name, which are the same but for their first word. The lobby finder's l had
# the course's number and name too until January 2027 (user: a lot for one line). Now it logs
# the same n as the course maker, once, then an l like the course's own above for each lobby.
# Its n doesn't come after an s, which tells the two apart (finder in old_lines), and its l is
# put back together with it.
NAMED_LINES = {
    "n": "export course",
    "b": "export author",
    "@": "export map",
    "g": "export mode",
    "m": "maker",
    "l": "lobby",
}
# A log's first line (src/engine/match.opy), which started with "Welcome to" until January 2027
FIRST_LINE_RE = re.compile(
    r"\s*(?:\[[^\]]*\]\s*)*(?:Welcome to |ballkour\.com/source-code\s*$)"
)
HINT_START_RE = re.compile(r"(\d+) (\d+) (\d+) ")
# A point, <time> <location>, or an action, <start, end, kind> <where a grapple landed, or 0>
HINT_ITEM_RE = re.compile(f"({_V}|{_N}) ({_V}|0)")
HINT_ITEMS_RE = re.compile(
    rf"(?:{_N} {_V}|{_V} (?:{_V}|0))(?: (?:{_N} {_V}|{_V} (?:{_V}|0)))*"
)
# How many points a hint's line had
OLD_LINE_POINTS = 5


def widen(text):
    """A short line's numbers as the log prints them: 14,4.88,-107.30 is (14.00, 4.88,
    -107.30)."""

    def vector(m):
        parts = (n if "." in n else f"{n}.00" for n in m[0].split(","))
        return f"({', '.join(parts)})"

    return re.sub(_V, vector, text)


def old_lines(lines):
    """A log's lines with those of builds from 2026-12-31 on as older builds logged them, to
    the letter, so a course's saved export doesn't change with them. The others are left as
    they are. ballkour.com's course-maker/import.js does the same (oldLines)."""
    # The hint being logged: its CP, how many points and actions it has, and those so far
    out, hint = [], None
    # The letter before, and the lobby finder's course, its number and name, in its log
    last, finder = "", None
    for line in lines:
        m = SHORT_RE.fullmatch(line)
        if not m:
            # Another game's log starts
            if FIRST_LINE_RE.match(line):
                last, finder = "", None
            out.append(line)
            continue
        time, kind, rest = m[1], m[2], m[3] or ""
        add = lambda text: out.append(f"{time}editor {text}")  # noqa: E731
        course = kind == "n" and last != "s" and re.fullmatch(r"(-?\d+) (.+)", rest)
        last = kind
        if course:
            finder = course.groups()
            continue
        if kind != "l":
            finder = None
        if finder and re.fullmatch(SHORT_LINES["l"][1], rest):
            add(f"lobby {finder[0]} {widen(rest)} {finder[1]}")
        elif kind in SHORT_LINES and re.fullmatch(SHORT_LINES[kind][1], rest):
            add(f"{SHORT_LINES[kind][0]} {widen(rest)}")
        elif kind in NAMED_LINES and rest:
            add(f"{NAMED_LINES[kind]} {rest}")
        elif kind == "x" and re.fullmatch(r"\d+", rest):
            add(f"cleared {rest} False")
        elif kind == "x" and not rest:
            add("cleared none")
        elif kind in "+-" and re.fullmatch(r"\d+", rest):
            add(f"export shift {rest} {kind.strip('+')}1")
        elif kind == "h" and re.fullmatch(r"\d+ 0", rest):
            hint = None
            add(f"export hint {rest[:-2]} none")
        elif kind == "h" and (hint or HINT_START_RE.match(rest)):
            # A hint's first line has its CP and counts ahead of its points
            if start := HINT_START_RE.match(rest):
                cp, points, actions = start.groups()
                hint = cp, (int(points), int(actions)), ([], [])
                add(f"export hint {cp} start {points}")
                rest = rest[start.end() :]
            cp, counts, found = hint
            if not HINT_ITEMS_RE.fullmatch(rest):
                hint = None
                continue
            for a, b in HINT_ITEM_RE.findall(rest):
                # An action has its start, end, and kind first, a point only its time
                found["," in a].append(f"{widen(a)} {widen(b)}")
            if (len(found[0]), len(found[1])) == counts:
                for i in range(0, counts[0], OLD_LINE_POINTS):
                    points = " ".join(found[0][i : i + OLD_LINE_POINTS])
                    add(f"export hint {cp} points {points}")
                for action in found[1]:
                    add(f"export hint {cp} action {action}")
                add(f"export hint {cp} end")
                hint = None
        else:
            out.append(line)
    return out


def numbers(text):
    return [float(n) for n in NUMBER_RE.findall(text)]


def abilities_of(values):
    """A CP's (grapples, 0, piledriver) from its logged abilities. The 0 was its shield
    bounces, gone (2026-12-20), which an older log can still have."""
    grapples, _, piledriver = (int(round(a)) for a in values)
    return grapples, 0, piledriver


def close(a, b):
    if isinstance(a, tuple):
        return all(abs(x - y) <= SAME for x, y in zip(a, b))
    return abs(a - b) <= SAME


def inspector_logs(file=None):
    """The file given, else every Inspector log, newest first."""
    if file:
        return [Path(file)]
    # A set, as ~/.steam/steam can link to the same folder
    return sorted(
        {
            log.resolve()
            for folder in WORKSHOP_LOG_DIRS
            for log in Path(folder).expanduser().glob("*.txt")
            if LOG_NAME_RE.fullmatch(log.name)
        },
        key=lambda log: log.name,
        reverse=True,
    )


VECTOR_RE = re.compile(r"\([^()]*\)")
# The course's lines in their order, after start (src/engine/course-maker/export.opy)
HEADER_KINDS = ("course", "author", "map", "mode", "team", "point", "lobby")
# A hint's lines the importers read (points lines, or point lines from builds before
# 2026-12-21's)
HINT_STEPS = ("point", "points", "action")


class LiveCp:
    """One CP as the log has it: its cp or last line, its objects' lines (with their
    kind, object or an older export's orb), and its hint's lines (start to end), each
    without its CP number."""

    def __init__(self):
        self.row, self.objects, self.hint = None, [], None


class LiveCourse:
    """The course a log's newest export starts, with the edits the live export logged after
    it played onto it (src/engine/course-maker/export.opy): each edit's defaults line, the CPs it
    changed, and a shift line for a CP that came in or went out."""

    def __init__(self):
        self.header, self.cps, self.open = {}, [], {}
        # Whether it has no start or finish placed yet (blankCps), from the whole course's
        # end line and each edit's defaults line, as older builds' start lines had another
        # number where blankCps goes
        self.blank = False

    def cp(self, rest):
        n, _, tail = rest.partition(" ")
        i = int(float(n))
        if not 0 <= i < len(self.cps):
            raise ValueError(f"CP {i} isn't in the course")
        return i, tail

    def apply(self, kind, rest, whole):
        if kind in ("start", "defaults"):
            if kind == "defaults" and int(numbers(rest)[0]) != len(self.cps) - 1:
                raise ValueError(
                    f"{len(self.cps) - 1} as the last CP, the game {int(numbers(rest)[0])}"
                )
            self.header["start"] = rest
            if kind == "defaults":
                self.blank = len(numbers(rest)) > 7 and numbers(rest)[7] > 0
        elif kind == "end":
            self.blank = bool(numbers(rest)) and numbers(rest)[0] > 0
        elif kind in HEADER_KINDS:
            self.header[kind] = rest
        elif kind == "cp":
            n, _, tail = rest.partition(" ")
            if whole:
                # The whole course's CPs come in order, then the last
                while len(self.cps) <= int(float(n)):
                    self.cps.append(LiveCp())
            i, tail = self.cp(rest)
            self.cps[i].row, self.cps[i].objects = ("cp", tail), []
        elif kind == "last":
            if whole:
                self.cps.append(LiveCp())
            last = self.cps[-1]
            last.row, last.objects = ("last", rest), []
        elif kind in ("object", "orb"):
            i, tail = self.cp(rest)
            self.cps[i].objects.append((kind, tail))
        elif kind == "hint":
            # By the number its lines carry, as a CP can come in or go out between them
            n, step, tail = (rest.split(" ", 2) + ["", ""])[:3]
            if step == "start":
                i, _ = self.cp(rest)
                self.open[n] = (self.cps[i], [f"start {tail}"])
            elif step in HINT_STEPS and n in self.open:
                self.open[n][1].append(f"{step} {tail}")
            elif step == "end" and n in self.open:
                cp, hint = self.open.pop(n)
                cp.hint = hint + ["end"]
            elif step == "none":
                i, _ = self.cp(rest)
                self.cps[i].hint = None
                self.open.pop(n, None)
        elif kind == "shift":
            at, step = (int(float(v)) for v in numbers(rest)[:2])
            if not 0 <= at <= len(self.cps) - (step < 0):
                raise ValueError(f"a shift at CP {at} of {len(self.cps)}")
            if step > 0:
                self.cps.insert(at, LiveCp())
            else:
                del self.cps[at]

    def export(self):
        """The course as one export's lines, as Export Course logged it: a CP made the last
        or no longer the last by an edit has its line written over as the other."""
        if len(self.cps) < 2 or "start" not in self.header:
            raise ValueError("it has no checkpoints")
        if any(cp.row is None for cp in self.cps):
            raise ValueError("a CP that came in was never logged")
        defaults = numbers(self.header["start"])
        start = f"{len(self.cps) - 1} " + self.header["start"].partition(" ")[2]
        lines = [f"start {start}"]
        lines += [f"{k} {self.header[k]}" for k in HEADER_KINDS if k in self.header]
        for i, cp in enumerate(self.cps):
            kind, tail = cp.row
            vectors, scalars = VECTOR_RE.findall(tail), VECTOR_RE.sub(" ", tail).split()
            if (kind == "last") == (i == len(self.cps) - 1):
                lines.append(f"cp {i} {tail}" if kind == "cp" else f"last {tail}")
            elif kind == "cp":
                # cp: location, abilities, ring, end ring, landing, rules, colors
                color = f"({numbers(vectors[3])[0]}, 0.00, 0.00)"
                lines.append(
                    f"last {vectors[0]} {scalars[0]} {color} {vectors[1]} {scalars[2]}"
                )
            else:
                # last: location, ring, its ring color, abilities, rules. Its end ring at
                # the course's size, and its jump landing on the next CP's ring.
                next_loc = VECTOR_RE.findall(self.cps[i + 1].row[1])[0]
                color = f"({numbers(vectors[1])[0]}, 0.00, 0.00)"
                lines.append(
                    f"cp {i} {vectors[0]} {vectors[2]} {scalars[0]} {defaults[3]}"
                    f" {next_loc} {scalars[1]} {color}"
                )
            lines += [f"{kind} {i} {tail}" for kind, tail in cp.objects]
            if cp.hint and i < len(self.cps) - 1:
                lines += [f"hint {i} {line}" for line in cp.hint]
        lines.append("end")
        return [EXPORT_RE.search(f"editor export {line}") for line in lines]


# A maker's line, in place of the author's in a code from ballkour.com (game-settings.opy's
# MAKER_LINES): who they are on the site, or - for a name without a tag, then their name
MAKER_RE = re.compile(r"\beditor maker (?:-|\d{54}) (.+?)\s*$")


def with_author(lines):
    """The export's lines (EXPORT_RE matches, see full_line), with an author line in place of
    the makers' after a course line. Codes from before the makers took its place (December
    2026) logged only those tagged, ahead of the start line, so those are skipped."""
    out, names = [], []
    for line in old_lines(lines):
        if m := MAKER_RE.search(line):
            if out and out[-1][1] == "course":
                names.append(m[1])
        elif m := EXPORT_RE.search(line):
            if names:
                several = f"{', '.join(names[:-1])}, & {names[-1]}"
                author = " & ".join(names) if len(names) < 3 else several
                out.append(EXPORT_RE.search(f"editor export author {author}"))
                names = []
            out.append(full_line(m))
    return out


def replay_export(lines):
    """The course the newest complete export in lines starts, with the edits logged
    after it, as one export's lines (EXPORT_RE matches) from start to end; None without
    one. Raises ValueError if the edits don't add up, BlankCourse for no start or finish."""
    matches = with_author(lines)
    found, current = None, None
    for i, m in enumerate(matches):
        if m[1] == "start":
            current = i
        elif m[1] == "end" and current is not None:
            found, current = (current, i), None
    if not found:
        return None
    edits = []
    for m in matches[found[1] + 1 :]:
        # The start of an export that never ended: what came before it is the course
        if m[1] == "start":
            break
        edits.append(m)
    course = LiveCourse()
    for m in matches[found[0] : found[1] + 1]:
        course.apply(m[1], m[2], whole=True)
    for m in edits:
        course.apply(m[1], m[2], whole=False)
    if course.blank:
        raise BlankCourse
    # With no edits, the export as it is, as older builds' exports have their own lines
    return course.export() if edits else matches[found[0] : found[1] + 1]


class BlankCourse(Exception):
    """The course has no start or finish placed yet (blankCps)."""


def latest_export(file=None):
    """The course as the newest Inspector log with one leaves it (the file given, else
    the newest log), as one export's lines from start to end, and the log it's in. The
    course maker logs the whole course as the match starts, then each edit
    (src/engine/course-maker/export.opy); builds from before 2026-12-19 logged it at each Export
    Course."""
    for log in inspector_logs(file):
        try:
            found = replay_export(read_text(log).splitlines())
        except BlankCourse:
            sys.exit(
                f"{log.name}: the course has no start and finish yet. In the course maker, place"
                " them first (Checkpoints > Place Start, then Place End)."
            )
        except (ValueError, IndexError) as e:
            sys.exit(
                f"{log.name}: the course's edits don't add up ({e}). Host the course's"
                " course maker build again: it logs the whole course as the match starts."
            )
        if found:
            return found, log
    where = file or "any Workshop Inspector log"
    sys.exit(
        f"No course in {where}. In its course maker build, turn on Options > Gameplay >"
        ' General > "Enable Workshop Inspector" and "Enable Workshop Inspector Log File",'
        " then pick Misc. > Log Course on the course maker's wheel (no need to restart the"
        " match): the course maker logs the course there, then each edit."
    )


def parse_export(lines):
    """The export as a course: cps as tools/course_maker.py's read_cps gives them, the
    defaults, hint recordings, and what it says about itself."""
    export = SimpleNamespace(
        defaults={},
        course_id=-1,
        name="",
        author="",
        map="",
        mode="",
        team=0,
        point=0,
        lobby=None,
    )
    cp_lines, orbs, objects, hint_text, last = {}, {}, {}, [], None
    for m in lines:
        kind, rest = m[1], m[2]
        if kind == "start":
            values = numbers(rest)
            # The sizes (cpDefaults[0] to [2]), then the ring colors ([3] and [4]) and the
            # end ring's light shaft's ([5])
            export.defaults = {i: round(v, 2) for i, v in enumerate(values[1:4])}
            export.defaults |= {3 + i: int(v) for i, v in enumerate(values[4:7])}
        elif kind == "course":
            course_id, _, name = rest.partition(" ")
            export.course_id = int(float(course_id)) if course_id else -1
            export.name = name.strip()
        elif kind in ("author", "map", "mode"):
            setattr(export, kind, rest.strip())
        elif kind == "team":
            export.team = int(float(rest))
        elif kind == "point":
            export.point = int(float(rest))
        elif kind == "lobby":
            # Its spot (a vector, or 0 for the usual one above CP 0), its angle, and its tilt
            values = numbers(rest)
            spot = tuple(round(c, 2) for c in values[:3]) if len(values) > 4 else None
            export.lobby = (spot, round(values[-2], 2), round(values[-1], 2))
        elif kind == "cp":
            values = numbers(rest)
            cp_lines[int(values[0])] = values[1:]
        elif kind == "orb":
            # A goal orb's line, as exports wrote them until 2026-11-26: location, size
            values = numbers(rest)
            orbs.setdefault(int(values[0]), []).append(
                (tuple(round(c, 2) for c in values[1:4]), round(values[4], 2))
            )
        elif kind == "object" and len(numbers(rest)) < 7:
            # One without a location (no vector), which no object is: Record Goal Orbs
            # saved its undo step's CP number as one until 2026-11-25. Left out.
            print(f"skipped a broken object on CP {int(numbers(rest)[0])}: {rest.strip()}")
        elif kind == "object" and int(numbers(rest)[1]) == OBJECT_ORB:
            # A goal orb, which the course maker keeps with the objects: kind, size, strength,
            # location
            values = numbers(rest)
            orbs.setdefault(int(values[0]), []).append(
                (tuple(round(c, 2) for c in values[4:7]), round(values[2], 2))
            )
        elif kind == "object" and int(numbers(rest)[1]) == OBJECT_BOUNCE_PAD:
            # Bounce pads are gone (2026-12-20), so an older log's are left out
            print(f"skipped a bounce pad on CP {int(numbers(rest)[0])}")
        elif kind == "object":
            values = numbers(rest)
            # kind, size, strength (its size again, once a bounce pad's), location
            objects.setdefault(int(values[0]), []).append(
                (
                    int(values[1]),
                    round(values[2], 2),
                    tuple(round(c, 2) for c in values[4:7]),
                    round(values[3], 2),
                )
            )
        elif kind == "hint":
            hint_text.append("hint " + rest)
        elif kind == "last":
            last = numbers(rest)
    if last is None or not cp_lines:
        sys.exit("The export is missing its checkpoints; export the course again")
    defaults = export.defaults
    locs = [tuple(round(c, 2) for c in cp_lines[i][:3]) for i in sorted(cp_lines)]
    locs.append(tuple(round(c, 2) for c in last[:3]))
    cps = []
    for i in sorted(cp_lines):
        values = cp_lines[i]
        size, end_size = round(values[6], 2), round(values[7], 2)
        landing = tuple(round(c, 2) for c in values[8:11])
        cps.append(
            {
                "loc": locs[i],
                "abilities": abilities_of(values[3:6]),
                "orbs": [
                    (pos, 0.0 if close(orb_size, defaults.get(1, 1)) else orb_size)
                    for pos, orb_size in orbs.get(i, [])
                ],
                "size": None if close(size, defaults.get(0, 0)) else size,
                "end_size": None if close(end_size, defaults.get(2, 0)) else end_size,
                "landing": None if close(landing, locs[i + 1]) else landing,
                "rules": int(round(values[11])) if len(values) > 11 else 0,
                "objects": objects.get(i, []),
                # Its own ring, end ring, and light shaft colors (CP_COLOR_SLOT), each a
                # ringColors index + 1, 0 for the course's
                "colors": tuple(int(round(v)) for v in values[12:15])
                if len(values) > 14
                else (0, 0, 0),
            }
        )
    last_size = round(last[3], 2)
    cps.append(
        {
            "loc": locs[-1],
            "size": None if close(last_size, defaults.get(0, 0)) else last_size,
            "end_size": None,
            # Its own ring color; it has no end
            "colors": (int(round(last[4])), 0) if len(last) > 4 else (0, 0),
            # Orbs and objects placed for its next CP's jump before that CP exists, which
            # only course maker builds load (Checkpoint: Expand Data)
            "orbs": [
                (pos, 0.0 if close(orb_size, defaults.get(1, 1)) else orb_size)
                for pos, orb_size in orbs.get(len(cp_lines), [])
            ],
            "objects": objects.get(len(cp_lines), []),
            # Its abilities and rules (freewalk...), for its next CP's jump, which only course
            # maker builds load, or None from an export made before them
            "abilities": abilities_of(last[7:10]) if len(last) > 9 else None,
            "rules": int(round(last[10])) if len(last) > 10 else 0,
        }
    )
    export.cps = cps
    export.hints = list(hint_tool.recordings_from_log("\n".join(hint_text)))
    return export


def slug(name):
    """A folder name for a course name: lowercase words joined by dashes."""
    text = re.sub(r"[^\w]+", "-", name.lower(), flags=re.UNICODE).strip("-")
    return text or "new-course"


def opy_string(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


# A course made with the course maker, in my-courses/<name>/: the files an official course has in
# src/courses/ and leaderboards/, laid out the same way (see write_template)
MAIN_TEMPLATE = """#!include "../../src/VERSION"
#!include "../../src/game-settings.opy"
# Shrinks the compiled script, so it pastes faster (see minify.js)
#!postCompileHook "../../src/minify.js"

# Made with Ballkour's course maker (tools/course_maker.py import). The import rewrites the name,
# author, and settings below each time, from the export and what it's given.
# The grapple's cooldown, in %: none, as Movement: Grapple Use also clears what's left of it
#!define GRAPPLE_COOLDOWN 0
# Courses made with the course maker have no number of their own (-1, as 0 is a course)
#!define COURSE_ID -1
#!define COURSE_NAME "New Course"
# Who made the course, credited under BALLKOUR.COM and in the description
#!define COURSE_AUTHOR "Unknown"
# Its game mode and map
settings editorCourseSettings("skirmish": {"enablePerks": false})

#!include "../../src/declarations.opy"

#!optimizeStrict
# Fewer elements for a little more server work (OverPy)
#!optimizeForSize
#!rulePrefix "Course"
#!include "leaderboard.opy"
#!include "checkpoints.opy"
#!include "hints.opy"
#!include "../../src/ballkour.opy"
"""
LEADERBOARD_TEMPLATE = """#!mainFile "{main}"

rule "Leaderboard":
    # Not in course maker builds, which have no lobby or run end to show it
    @Condition isEditorOn == false

    # lb[i]: [0]name [1]time [2]mistakes
    lb = []
    # The assisted leaderboard, for runs played in Assist Mode, laid out the same way
    assistedLb = []
"""
CHECKPOINTS_TEMPLATE = """#!mainFile "{main}"
# Written by tools/course_maker.py import from the course the course maker logged.
# 1 once a checkpoint has other objects (cpObjects) or rules (cpRules:
# freewalk, bhops), which Expand Data then reads (HAS_OBJECTS, HAS_FREEWALK)
#!define CP_OBJECTS 0
#!define FREEWALK 0

rule "Checkpoints":
    # cpDefaults[i]: [0]cpSize [1]orbSize [2]nextCpSize [3]cpColor [4]nextCpColor [5]the end
    # ring's light shaft's color, the colors as indexes of ringColors (0 white, 13 gray, 15
    # Rainbow, None for the light shaft, 16 Color Cycle; Checkpoint: Load Objects)
    cpDefaults = []
    cpDefaults[0] = 2.5
    cpDefaults[1] = 1
    cpDefaults[2] = 2.5
    cpDefaults[3] = 0
    cpDefaults[4] = 16
    cpDefaults[5] = 13
    # cps is one compressed vector array, which Expand Data unpacks. Each line is a checkpoint:
    # its location, vect(grapples, 0, isPiledriverAllowed), and its
    # orb location, or vect(0, 0, 0) without an orb. The final checkpoint only has its location,
    # then its abilities for course maker builds unless they're vect(7, 0, 1).
    # Grapples: how many each attempt gets (0 to 5, 7 for any number), + 8 times the seconds
    # between them (0 to 5). The 0 was the shield bounces', gone.
    # Sizes come from cpDefaults. hintPack() keeps 2 decimals.
    cps = hintPack(
        [
            vect(0, 0, 0), vect(41, 0, 1), vect(0, 0, 0),
            vect(0, 0, 0), vect(41, 0, 1)
        ]
    )
"""
HINTS_TEMPLATE = """rule "Hint Routes":
    hintData = []
"""


def write_template(folder, name):
    """A new course's folder, with no checkpoints of its own yet."""
    folder.mkdir(parents=True)
    main = folder / f"{folder.name}.opy"
    main.write_text(MAIN_TEMPLATE.replace('"New Course"', opy_string(name)))
    (folder / "leaderboard.opy").write_text(
        LEADERBOARD_TEMPLATE.format(main=main.name)
    )
    (folder / "checkpoints.opy").write_text(CHECKPOINTS_TEMPLATE.format(main=main.name))
    (folder / "hints.opy").write_text(HINTS_TEMPLATE)
    return main


def copy_translations(main):
    """OverPy reads a course's translations beside it, as <course>.<language>.po: copies of
    the shared ones (src/translations/), which also work where symlinks don't (Windows)."""
    for po in sorted((SRC / "translations").glob("*.po")):
        shutil.copyfile(po, main.with_name(f"{main.stem}.{po.stem}.po"))


def overpy_names():
    """{map or game mode name in any language, lowercase: (kind, settings key)}, from
    OverPy's own tables, which list each map's and game mode's name in every language,
    and {("modes", map key): [its game modes' settings keys]}."""
    path = find_overpy()
    if not path:
        return {}
    names = {}
    text = Path(path).read_text(encoding="utf-8")
    for m in re.finditer(r'^    "(\w+)": \{\n((?:      .*\n)+?)    \}', text, re.M):
        body = m[2]
        if '"gamemodes"' in body:
            kind = "map"
            modes = re.search(r'"gamemodes": \[([^\]]*)\]', body)
            names[("modes", m[1])] = re.findall(r'"(\w+)"', modes[1]) if modes else []
        elif "defaultTeam1Players" in body or "defaultFfaPlayers" in body:
            kind = "mode"
        else:
            continue
        for name in re.findall(r'^      "\w\w-\w\w": "((?:[^"\\]|\\.)*)"', body, re.M):
            name = re.sub(
                r"\\(?:u([0-9A-Fa-f]{4})|x([0-9A-Fa-f]{2}))",
                lambda e: chr(int(e[1] or e[2], 16)),
                name,
            )
            names.setdefault((kind, name.lower()), m[1])
    return names


def gamemode_setting(export, args, current, point=0):
    """The course's game mode entry for courseSettings: the map and mode it was exported
    on (or --map/--mode, as settings keys), else what the course file already has, and
    the control point it's on (CONTROL_POINTS[point]), if any. Perks are off in every mode
    (a per-mode setting, so it's here, not in gameSettings)."""
    names = overpy_names()
    map_key = args.map or names.get(("map", export.map.lower()))
    mode_key = args.mode or names.get(("mode", export.mode.lower()))
    if not map_key and export.map:
        print(
            f"Couldn't tell which map \"{export.map}\" is: pass its settings key with"
            " --map (e.g. --map watchpointGibraltar)"
        )
    if not map_key:
        return current
    # The Practice Range is only in its own mode: course 5's settings, whatever the mode
    if map_key == "practiceRange":
        mode_key = "practiceRange"
    # No mode: Skirmish, which the courses use, or Team Deathmatch on a map Skirmish
    # doesn't have (Kanezaka, Petra, and the other deathmatch maps), as its two teams keep
    # each course's spawn and team slots (ballkour.com's course-maker/import.js defaultMode)
    modes = names.get(("modes", map_key), [])
    if not mode_key and "skirmish" not in modes and "tdm" in modes:
        mode_key = "tdm"
    mode_key = mode_key or "skirmish"
    if mode_key == "practiceRange":
        return (
            f'"practiceRange": {{"enabledMaps": ["{map_key}"], "spawnTrainingBots":'
            ' false, "enableTrainingPartner": false, "enablePerks": false}'
        )
    points = (
        f', "setValidControlPoints": "{CONTROL_POINTS[point]}"'
        if 0 < point < len(CONTROL_POINTS)
        else ""
    )
    return (
        f'"{mode_key}": {{"enabledMaps": ["{map_key}"]{points}, "enablePerks": false}}'
    )


# Limit Valid Control Points' settings keys, by CONTROL_POINT: a Control map's three
CONTROL_POINTS = ("all", "first", "second", "third")
# A course on a Control map's point (--point, or the export's): CONTROL_POINT defined again,
# right after game-settings.opy's 0. Courses on other maps leave it out.
POINT_LINES = """# On the map's control point {point} (tools/course_maker.py --point)
#!allowMacroRedeclaration
#!define CONTROL_POINT {point}
"""
POINT_RE = re.compile(
    r"# On the map's control point \d.*?#!define CONTROL_POINT \d+\n", re.S
)


def course_point(text):
    """The control point a course file's on (its CONTROL_POINT), 0 for none."""
    found = re.search(r"^#!define CONTROL_POINT (\d+)$", text, re.M)
    return int(found[1]) if found else 0


def set_point(text, point):
    """The course file's text, on control point `point` (0 for none)."""
    text = POINT_RE.sub("", text)
    if 0 < point < len(CONTROL_POINTS):
        lines = POINT_LINES.format(point=point)
        text = text.replace(GAME_SETTINGS_INCLUDE, GAME_SETTINGS_INCLUDE + lines, 1)
    return text


SETTINGS_RE = re.compile(r"^settings editorCourseSettings\((.*)\)$", re.M)
# A course on team 2 (--team 2): PLAYER_TEAM, TEAM_NUMBER, and the slots defined again, right after
# game-settings.opy's team 1. Team 1 courses leave it out.
TEAM_2 = """# Players start on team 2, the map's other spawn (tools/course_maker.py --team)
#!allowMacroRedeclaration
#!define PLAYER_TEAM Team.2
#!define TEAM_NUMBER 2
#!define TEAM_SLOTS "team1Slots": 0, "team2Slots": 12
"""
# However its comment puts it: courses imported until 2026-12-31 name tools/editor.py there
TEAM_2_RE = re.compile(
    r"# Players start on team 2.*\n#!allowMacroRedeclaration\n#!define PLAYER_TEAM .*\n"
    r"#!define TEAM_NUMBER .*\n#!define TEAM_SLOTS .*\n"
)
GAME_SETTINGS_INCLUDE = '#!include "../../src/game-settings.opy"\n'
def set_team(text, team):
    """The course file's text, starting players on team `team` (1 or 2)."""
    text = TEAM_2_RE.sub("", text)
    if team == 2:
        text = text.replace(GAME_SETTINGS_INCLUDE, GAME_SETTINGS_INCLUDE + TEAM_2, 1)
    return text


def update_main(main, export, args):
    """A course of the course maker's: its name, author, code, and game mode."""
    text = main.read_text()
    name = args.name or export.name
    author = args.author or export.author
    if name:
        text = re.sub(
            r"^#!define COURSE_NAME .*$",
            lambda _: f"#!define COURSE_NAME {opy_string(name)}",
            text,
            flags=re.M,
        )
    if author:
        text = re.sub(
            r"^#!define COURSE_AUTHOR .*$",
            lambda _: f"#!define COURSE_AUTHOR {opy_string(author)}",
            text,
            flags=re.M,
        )
    # --team, else the team the export was made on (none from one made before it logged it)
    team = args.team or getattr(export, "team", 0)
    if team:
        text = set_team(text, team)
    # --point, else the export's, else what the course has (an export made before it
    # logged it has none)
    point = (
        getattr(args, "point", None)
        or getattr(export, "point", 0)
        or course_point(text)
    )
    text = set_point(text, point)
    settings = SETTINGS_RE.search(text)
    mode = gamemode_setting(export, args, settings[1], point)
    text = (
        text[: settings.start()]
        + f"settings editorCourseSettings({mode})"
        + text[settings.end() :]
    )
    main.write_text(text)


def write_defaults(path, defaults):
    text = path.read_text()
    for i, value in sorted(defaults.items()):
        text, found = re.subn(
            rf"^(\s*cpDefaults\[{i}\] = )[-\d.]+\s*$",
            lambda m: f"{m[1]}{value:g}",
            text,
            flags=re.M,
        )
        # One a course made before it doesn't have yet (the light shaft's, [5]), after the
        # one before it
        if not found:
            text = re.sub(
                rf"^(\s*)cpDefaults\[{i - 1}\] = .*\n",
                lambda m: f"{m[0]}{m[1]}cpDefaults[{i}] = {value:g}\n",
                text,
                count=1,
                flags=re.M,
            )
    path.write_text(text)


# The lobby's lines in checkpoints.opy, right after cpDefaults[5]: the comment, then
# cpDefaults[9] (its spot), [6] (its angle), and [8] (its tilt), each only when set. From the
# lobby finder (set_lobby), and kept by an import (parse_export).
LOBBY_COMMENT = (
    "    # The lobby (tools/course_maker.py lobby): [9] where it holds players' eyes, 0 for\n"
    "    # 500 m above CP 0, [6] the horizontal angle they face, and [8] how many degrees\n"
    "    # lower than usual they look\n"
)
# The comment as any version wrote it, whatever height it gives.
LOBBY_COMMENT_RE = re.compile(
    re.escape(LOBBY_COMMENT).replace(re.escape("500 m"), r"\d+\ m")
)
LOBBY_LINE_RE = re.compile(r"^\s*cpDefaults\[[689]\] = .*\n", re.M)


def write_lobby(path, lobby):
    """The export's lobby (spot, angle, tilt) into checkpoints.opy, or none for the usual
    one."""
    spot, angle, tilt = lobby
    text = LOBBY_LINE_RE.sub("", LOBBY_COMMENT_RE.sub("", path.read_text()))
    lines = ""
    if spot:
        import course_maker

        lines += f"    cpDefaults[9] = {course_maker.vect(spot)}\n"
    if angle:
        lines += f"    cpDefaults[6] = {angle:g}\n"
    if tilt:
        lines += f"    cpDefaults[8] = {tilt:g}\n"
    if lines:
        text = re.sub(
            r"^\s*cpDefaults\[5\] = .*\n",
            lambda m: m[0] + LOBBY_COMMENT + lines,
            text,
            count=1,
            flags=re.M,
        )
    path.write_text(text)


def write_course(main, export, args):
    """The export into the course's files. A hint the course already has keeps its
    keyframes: an export logs them as they are in-game, already simplified, and simplifying
    them again would wear them down with every import."""
    import course_maker

    checkpoints = main.with_name("checkpoints.opy")
    write_defaults(checkpoints, export.defaults)
    # An export from before the course maker logged the lobby leaves the course's be
    if export.lobby:
        write_lobby(checkpoints, export.lobby)
    course_maker.write_cps(checkpoints, export.cps, export.defaults)
    hint_name, old_hints = hint_tool.read_hints(hint_tool.hints_path(main))
    hints = {}
    for cp, points, times, actions, anchors in export.hints:
        if cp >= len(export.cps) - 1:
            continue
        old = old_hints.get(cp)
        if old and hint_tool.same_route(old[0], points):
            hints[cp] = old
            continue
        # Recorded this session: a point every RECORD_STEP (Hint Recorder: Record Route),
        # which simplifying always leaves gaps in. Else it's already keyframes (a course
        # imported on another computer, without its hints file), kept as they are.
        if all(b - a <= RECORD_STEP * 1.5 for a, b in zip(times, times[1:])):
            points, times = hint_tool.simplify(
                points, times, args.tolerance, args.max_gap
            )
        else:
            points = hint_tool.round_vects(points)
            times = [round(t, 2) for t in times]
        hints[cp] = (
            points,
            times,
            hint_tool.round_vects(actions),
            hint_tool.round_vects(anchors),
        )
    hint_tool.write_hints(hint_tool.hints_path(main), hint_name, hints)


BUILD_KINDS = {
    "to play": ("", ""),
    "with the course maker": ("+course-maker", " (course maker)"),
    # Only for finding where the lobby goes (src/engine/lobby-finder.opy, set_lobby)
    "to find the lobby": ("+lobby-finder", " (lobby finder)"),
}


def compile_builds(main, kinds=tuple(BUILD_KINDS)):
    """The course's Workshop code: to play, with the course maker (+course-maker), and the lobby
    finder (+lobby-finder), in its own folder. From copies of src/ (and the course's folder),
    as each build sets its own VERSION."""
    # The course maker's labels up to date with the .po files first (labels-packed.opy)
    write_packed_labels()
    builds = {}
    with tempfile.TemporaryDirectory() as tmp:
        mains = []
        for tags, _ in (BUILD_KINDS[kind] for kind in kinds):
            root = Path(tmp, tags.strip("+") or "play")
            shutil.copytree(SRC, root / "src")
            version = root / "src" / "VERSION"
            version.write_text(
                re.sub(r'"([^"+]*)[^"]*"', rf'"\1{tags}"', version.read_text())
            )
            shutil.copytree(main.parent, root / "my-courses" / main.parent.name)
            mains.append(root / main.relative_to(ROOT))
        results = compile_files(mains, install=True)
    if results is None:
        sys.exit(
            "Compiling needs Node.js (https://nodejs.org) and npm, which installs OverPy"
            " the first time. Or import with --opy and compile the course in VS Code with"
            " the OverPy extension."
        )
    folder = main.parent
    for label, result in zip(kinds, results):
        suffix = BUILD_KINDS[label][1]
        if "error" in result:
            sys.exit(f"{main.stem} doesn't compile {label}: {result['error']}")
        path = folder / f"{main.stem}{suffix}.txt"
        path.write_text(result["result"])
        elements = result["nbElements"]
        warning = (
            f" - over Workshop's {ELEMENT_LIMIT:,}, it won't paste"
            if elements > ELEMENT_LIMIT
            else ""
        )
        print(f"Workshop code {label}: {path} ({elements:,} elements){warning}")
        builds[label] = path
    return builds


def copy_to_clipboard(path):
    """Copies the file's text, if this computer has a clipboard tool. Returns whether."""
    for command in (["wl-copy"], ["xclip", "-selection", "clipboard"], ["pbcopy"], ["clip"]):
        if shutil.which(command[0]):
            # wl-copy stays behind to hold the clipboard: with our output it'd keep a
            # pipe we're read through (| tail, an editor's terminal) open until the
            # clipboard changes, hanging the import
            subprocess.run(
                command,
                input=path.read_text(),
                text=True,
                check=False,
                encoding="utf-8",
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return True
    return False


# Ballkour's courses (a number of their own) are on ballkour.com, which changes them on the live-data
# branch: src/courses/ is only a copy of them here (tools/pull_courses.py), so a change written
# there would never reach the game
def on_the_site(n, what):
    sys.exit(
        f"Course {n} is one of Ballkour's courses, which are changed on ballkour.com now: {what}"
        f" (https://ballkour.com/courses/{n})"
    )


def destination(export, args):
    """Where the course's files are: my-courses/<name>/, made now if it's new (its main file)."""
    if export.course_id >= 0:
        on_the_site(export.course_id, "paste this log in its Edit form there")
    name = args.name or export.name or "New Course"
    folder = MY_COURSES / slug(name)
    main = folder / f"{folder.name}.opy"
    if not main.exists():
        main = write_template(folder, name)
        print(f"New course: {folder.relative_to(ROOT)}")
    return main


# The ring colors, in the game's order (ringColors, Checkpoint: Load Objects), by the names
# --cp-color, --end-color, and --shaft-color take; a course's are cpDefaults[3] to [5], white,
# Color Cycle, and gray unless changed. A light shaft's rainbow is none (SHAFT_COLORS).
RING_COLORS = [
    "white",
    "yellow",
    "lime-green",
    "green",
    "turquoise",
    "aqua",
    "sky-blue",
    "blue",
    "violet",
    "purple",
    "rose",
    "red",
    "orange",
    "gray",
    "black",
    "rainbow",
    "color-cycle",
]
SHAFT_COLORS = ["none" if c == "rainbow" else c for c in RING_COLORS]
# cpDefaults[3] to [5]: a white ring and a Color Cycle end ring (user, 2026-11-23) with a gray
# light shaft
DEFAULT_COLORS = (0, 16, 13)


def import_export(args):
    lines, log = latest_export(args.file)
    export = parse_export(lines)
    # The colors: the export's (DEFAULT_COLORS from one made before them), or the ones asked
    # for
    for i, default in enumerate(DEFAULT_COLORS):
        export.defaults.setdefault(3 + i, default)
    for i, (color, names) in enumerate(
        (
            (args.cp_color, RING_COLORS),
            (args.end_color, RING_COLORS),
            (args.shaft_color, SHAFT_COLORS),
        )
    ):
        if color:
            export.defaults[3 + i] = names.index(color)
    print(f"Importing the export in {log.name}: {export.name or 'a new course'}")
    main = destination(export, args)
    update_main(main, export, args)
    write_course(main, export, args)
    print(
        f"{main.stem}: {len(export.cps) - 1} CPs, {len(export.hints)} hints"
    )
    if args.opy:
        print(f"OverPy files written. Compile {os.path.relpath(main, ROOT)} with OverPy.")
        return
    copy_translations(main)
    builds = compile_builds(main)
    if copy_to_clipboard(builds["to play"]):
        print(
            "Copied the Workshop code to play to the clipboard: paste it in Workshop >"
            " Workshop Settings > Paste Settings"
        )


def new_course(args):
    """A blank course to start a new one with: its folder and its course maker build."""
    name = args.name or "New Course"
    folder = MY_COURSES / slug(name)
    if folder.exists():
        sys.exit(f"{folder.relative_to(ROOT)} already exists")
    main = write_template(folder, name)
    if args.author:
        main.write_text(
            re.sub(
                r"^#!define COURSE_AUTHOR .*$",
                lambda _: f"#!define COURSE_AUTHOR {opy_string(args.author)}",
                main.read_text(),
                flags=re.M,
            )
        )
    if args.map or args.mode or args.team or args.point:
        update_main(main, SimpleNamespace(name="", author="", map="", mode=""), args)
    print(f"New course: {folder.relative_to(ROOT)}")
    if args.opy:
        return
    copy_translations(main)
    # Only the course maker's: a blank course has nothing to play
    builds = compile_builds(main, kinds=("with the course maker",))
    if copy_to_clipboard(builds["with the course maker"]):
        print(
            "Copied the course maker build to the clipboard: paste it in Workshop > Workshop"
            " Settings > Paste Settings"
        )


def set_lobby(args):
    """The lobby finder's newest lobby (Set, Reset, or the one the course had as the match
    started) into its course's checkpoints.opy, then the course's builds again."""
    for log in inspector_logs(args.file):
        found = None
        for line in old_lines(read_text(log).splitlines()):
            if m := LOBBY_RE.search(line):
                found = m
        if found:
            break
    else:
        where = args.file or "any Workshop Inspector log"
        sys.exit(
            f"No lobby set in {where}. In the course's lobby finder, <name> (lobby finder).txt,"
            " press Primary Fire where the lobby goes, or Reload for the usual spot. If the"
            ' log setting is off, turn on Options > Gameplay > General > "Enable Workshop'
            ' Inspector Log File" first.'
        )
    course_id, spot, name = int(found[1]), found[2], found[5]
    spot = None if spot == "0" else tuple(round(c, 2) for c in numbers(spot))
    angle, tilt = round(float(found[3]), 2), round(float(found[4]), 2)
    if course_id >= 0:
        on_the_site(
            course_id,
            "paste this log under To move the lobby on ballkour.com/make-course, host the To keep"
            " editing code it makes, and pick that game's log in the course's Edit form",
        )
    main = MY_COURSES / slug(name) / f"{slug(name)}.opy"
    if not main.exists():
        sys.exit(f"No course {name!r} in my-courses/ for the lobby in {log.name}")
    write_lobby(main.with_name("checkpoints.opy"), (spot, angle, tilt))
    where = f"at {spot}" if spot else "at the usual spot"
    print(
        f"{main.stem}: the lobby {where}, facing {angle:g}, tilted down {tilt:g}"
        f" (from {log.name})"
    )
    if args.opy:
        print(f"OverPy files written. Compile {os.path.relpath(main, ROOT)} with OverPy.")
        return
    copy_translations(main)
    builds = compile_builds(main)
    if copy_to_clipboard(builds["to play"]):
        print(
            "Copied the Workshop code to play to the clipboard: paste it in Workshop >"
            " Workshop Settings > Paste Settings"
        )
