#!/usr/bin/env python3
"""Manage the hint routes compiled into each course (src/courses/<course>/hints.opy).

They're recorded with the course maker's Record Hints and come in with the course it logs
(see tools/course_maker.py). This deletes a course's hints on some CPs or all of them, or shows
which CPs have one:
       python3 tools/hints.py remove <course> <cp>...
       python3 tools/hints.py clear <course>
       python3 tools/hints.py status [course]...
Then recompile the course (OverPy: Compile).

The courses here are copies of the live-data branch's (tools/pull_courses.py), so remove and
clear only change this computer's copy: the game's courses are changed on ballkour.com, with a
new export in their Edit form.
"""

import argparse
import math
import re
import sys

from overpy import compile_files, courses, find_course

ELEMENT_LIMIT = 32768
CPS_PER_RULE = 10
# Stands in for the anchor of an action that isn't a grapple
NO_ANCHOR = (0.0, 0.0, 0.0)

# One block's routes: hintData[b] = hintPack([...]), on one line or spread over several
DATA_RE = re.compile(r"hintData\[(\d+)\] = hintPack\(\s*\[(.*?)\]\s*\)", re.S)
COMMENT_RE = re.compile(r"#[^\n]*|/\*.*?\*/")
VECT_RE = re.compile(r"vect\(([^,]+),([^,]+),([^)]+)\)")
RULE_RE = re.compile(r'^rule "(.*?)(?: \(CPs \d+-\d+\))?":\s*$', re.M)
CP_RE = re.compile(r"^\s*vect\(", re.M)
NUMBER_RE = re.compile(r"-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?")
LOG_LINE_RE = re.compile(r"\bhint (\d+) (start|points?|action|end)\b(.*)")


def hints_path(course):
    return course.with_name("hints.opy")


def parse_vects(text):
    return [tuple(float(c) for c in v) for v in VECT_RE.findall(text)]


def read_hints(path):
    """Returns the rules' name and {cp: (points, times, actions, anchors)}, where
    anchors[j] is where actions[j] grappled to, or None."""
    name = "Hint Routes"
    hints = {}
    text = path.read_text() if path.exists() else ""
    if m := RULE_RE.search(text):
        name = m[1]
    for m in DATA_RE.finditer(COMMENT_RE.sub("", text)):
        block, rest = int(m[1]), parse_vects(m[2])
        cp = block * CPS_PER_RULE
        # Each CP in turn, its vect(keyframes, actions, anchors) saying how long it is
        while rest:
            header, rest = rest[0], rest[1:]
            keyframes, action_count, anchor_count = (int(c) for c in header)
            time_vects = math.ceil(keyframes / 3)
            size = keyframes + time_vects + action_count + anchor_count
            if size > len(rest) or anchor_count not in (0, action_count):
                sys.exit(
                    f"{path}: CP {cp} in hintData[{block}] doesn't match its"
                    " vect(keyframes, actions, anchors)"
                )
            route, rest = rest[:size], rest[size:]
            points = route[:keyframes]
            if points:
                times = [
                    t for v in route[keyframes : keyframes + time_vects] for t in v
                ][:keyframes]
                actions = route[keyframes + time_vects :][:action_count]
                anchors = [
                    None if a == NO_ANCHOR else a
                    for a in route[len(route) - anchor_count :]
                ]
                hints[cp] = points, times, actions, anchors or [None] * action_count
            cp += 1
    return name, hints


def fmt(number, places):
    text = f"{number:.{places}f}".rstrip("0").rstrip(".")
    return "0" if text == "-0" else text


def vects(values):
    return ", ".join(f"vect({', '.join(fmt(c, 2) for c in v)})" for v in values)


def pack(points, times, actions, anchors):
    """The route as hintData stores it (see the comments write_hints adds)."""
    anchors = [a or NO_ANCHOR for a in anchors] if any(anchors) else []
    padded = list(times) + [0] * (-len(times) % 3)
    time_vects = [tuple(padded[k : k + 3]) for k in range(0, len(padded), 3)]
    return [
        (len(points), len(actions), len(anchors)),
        *points,
        *time_vects,
        *actions,
        *anchors,
    ]


def write_hints(path, name, hints):
    comments = [
        "    # Written by tools/course_maker.py import: record routes with the course maker instead of editing by hand.",
        "    # hintData[b]: the routes from cps[10b] to cps[10b + 10] as one vector array, which",
        "    # hintPack (src/hint-pack.js) packs into one string, 2 symbols a number, and Hints:",
        "    # Decompress Routes unpacks. One line per CP, its number in a /* */ comment, as",
        "    # the script reads what's inside hintPack's brackets as JavaScript, which a # comment",
        "    # breaks. Per CP, the route to the next one: vect(keyframe count,",
        "    # action count, anchor count), then its keyframe positions, interpolated in time during",
        "    # playback; seconds into the route of each keyframe, three to a vector; vect(startTime,",
        "    # endTime, action) in seconds into the route, action indexing hintColors; and where each",
        "    # action grappled to, or vect(0, 0, 0) if it isn't a grapple (none if nothing grapples).",
        "    # A CP without a hint is vect(0, 0, 0).",
    ]
    lines = []
    for first in range(0, max(hints, default=0) + 1, CPS_PER_RULE):
        chunk = [cp for cp in sorted(hints) if first <= cp < first + CPS_PER_RULE]
        if not chunk:
            continue
        if lines:
            lines += ["", ""]
        lines.append(f'rule "{name} (CPs {first}-{first + CPS_PER_RULE - 1})":')
        if len(lines) == 1:
            lines += comments
        lines += [f"    hintData[{first // CPS_PER_RULE}] = hintPack(", "        ["]
        # Up to the block's last hint: Decompress Routes reads the rest as having none. The
        # CP's number as a /* */ comment: hintPack's script reads the brackets as JavaScript.
        for cp in range(first, chunk[-1] + 1):
            route = vects(pack(*hints[cp])) if cp in hints else "vect(0, 0, 0)"
            comma = "," if cp < chunk[-1] else ""
            lines.append(f"            {route}{comma}  /* CP {cp} */")
        lines += ["        ]", "    )"]
    if not lines:
        lines = [f'rule "{name}":', *comments, "    hintData = []"]
    path.parent.mkdir(exist_ok=True)
    path.write_text("\n".join(lines) + "\n")


def spline_point(points, times, i, t):
    """Where the game puts the orb at time t between keyframes i and i + 1: a cubic Hermite
    spline whose velocity at each keyframe comes from its neighbours."""
    last = len(points) - 1
    h = times[i + 1] - times[i]
    s = (t - times[i]) / h

    def velocity(k):
        a, b = max(k - 1, 0), min(k + 1, last)
        return [
            (pb - pa) * h / (times[b] - times[a])
            for pa, pb in zip(points[a], points[b])
        ]

    weights = (
        2 * s**3 - 3 * s**2 + 1,
        3 * s**2 - 2 * s**3,
        s**3 - 2 * s**2 + s,
        s**3 - s**2,
    )
    terms = (points[i], points[i + 1], velocity(i), velocity(i + 1))
    return [sum(w * term[c] for w, term in zip(weights, terms)) for c in range(3)]


def worst_miss(points, times, kept):
    """How far the spline through the kept keyframes strays from the recording, and where."""
    keys, key_times = [points[k] for k in kept], [times[k] for k in kept]
    worst, worst_k, segment = 0, None, 0
    for k in range(len(points)):
        while segment < len(kept) - 2 and times[k] > key_times[segment + 1]:
            segment += 1
        miss = math.dist(points[k], spline_point(keys, key_times, segment, times[k]))
        if miss > worst:
            worst, worst_k = miss, k
    return worst, worst_k


def simplify(points, times, tolerance, max_gap):
    """Adds the sample the spline misses most until every sample is within tolerance, then
    drops the keyframes it can do without. Returns (points, times)."""
    # A spline can't pass two places at once: of samples sharing a time, keep the last.
    unique = [
        k for k in range(len(times)) if k + 1 == len(times) or times[k + 1] > times[k]
    ]
    points, times = [points[k] for k in unique], [times[k] for k in unique]
    kept = [0]
    for k in range(1, len(points)):
        if times[k] - times[kept[-1]] > max_gap and k - 1 > kept[-1]:
            kept.append(k - 1)
    if kept[-1] != len(points) - 1:
        kept.append(len(points) - 1)
    while (miss := worst_miss(points, times, kept))[0] > tolerance:
        if miss[1] in kept:
            break
        kept = sorted(kept + [miss[1]])
    dropped = True
    while dropped:
        dropped = False
        for k in kept[1:-1]:
            i = kept.index(k)
            trial = kept[:i] + kept[i + 1 :]
            if (
                times[trial[i]] - times[trial[i - 1]] <= max_gap
                and worst_miss(points, times, trial)[0] <= tolerance
            ):
                kept, dropped = trial, True
    return round_vects(points[k] for k in kept), [round(times[k], 2) for k in kept]


def round_vects(values):
    return [None if v is None else tuple(round(c, 2) for c in v) for v in values]


def cp_entry(values, cp):
    """An exported per-CP array, or [] for CPs never set (which export as 0)."""
    value = values[cp] if cp < len(values) else []
    return value if isinstance(value, list) else []


def same_route(a, b):
    return len(a) == len(b) and all(
        abs(ca - cb) <= 0.011 for pa, pb in zip(a, b) for ca, cb in zip(pa, pb)
    )


def cp_count(course):
    """Counts the lines of the cps array, which hold one checkpoint each."""
    checkpoints = course.with_name("checkpoints.opy").read_text()
    cps = checkpoints[checkpoints.index("cps = hintPack(") :]
    return len(CP_RE.findall(cps[: cps.index("\n    )")]))


def format_ranges(numbers):
    ranges, start = [], None
    for i, n in enumerate(numbers):
        start = n if start is None else start
        if i + 1 == len(numbers) or numbers[i + 1] != n + 1:
            ranges.append(str(n) if start == n else f"{start}-{n}")
            start = None
    return ", ".join(ranges)


def compile_elements(course):
    """Compiles the course with the installed OverPy extension, if there is one."""
    results = compile_files([course])
    if results is None:
        return None
    if "error" in results[0]:
        print(f"  OverPy compile failed: {results[0]['error']}")
        return None
    return results[0]["nbElements"]


def print_status(course):
    _, hints = read_hints(hints_path(course))
    needed = cp_count(course) - 1
    missing = [cp for cp in range(needed) if cp not in hints]
    points = sum(len(route) for route, _, _, _ in hints.values())
    actions = sum(len(spans) for _, _, spans, _ in hints.values())
    anchors = sum(
        a is not None for _, _, _, cp_anchors in hints.values() for a in cp_anchors
    )
    print(
        f"{course.stem}: {needed - len(missing)}/{needed} CPs have hints,"
        f" {points} keyframes + {actions} actions + {anchors} grapple anchors"
    )
    if missing:
        print(f"  missing: {format_ranges(missing)}")
    elements = compile_elements(course)
    if elements is not None:
        warning = "  <-- over the Workshop limit!" if elements > ELEMENT_LIMIT else ""
        print(f"  workshop elements: {elements}/{ELEMENT_LIMIT}{warning}")


def recordings_from_log(text):
    """Yields (cp, points, times, actions, anchors) for the last complete recording of
    each CP in an Inspector log file."""
    recordings, current = {}, {}
    for line in text.splitlines():
        if not (m := LOG_LINE_RE.search(line)):
            continue
        cp, kind = int(m[1]), m[2]
        numbers = [float(n) for n in NUMBER_RE.findall(m[3])]
        if kind == "start":
            current[cp] = int(numbers[0]), [], [], [], []
        elif cp not in current:
            continue
        elif kind in ("point", "points"):
            # A point is <time> <location>, one a line in builds before 2026-12-21's
            if (
                not numbers
                or len(numbers) % 4
                or (kind == "point" and len(numbers) != 4)
            ):
                del current[cp]
                continue
            for i in range(0, len(numbers), 4):
                current[cp][1].append(numbers[i])
                current[cp][2].append(tuple(numbers[i + 1 : i + 4]))
        elif kind == "action":
            current[cp][3].append(tuple(numbers[:3]))
            current[cp][4].append(tuple(numbers[3:6]) if len(numbers) >= 6 else None)
        else:
            count, times, points, actions, anchors = current.pop(cp)
            if len(points) == count >= 2:
                recordings[cp] = points, times, actions, anchors
    for cp, recording in sorted(recordings.items()):
        yield cp, *recording


def remove(args):
    course = find_course(args.course)
    path = hints_path(course)
    name, hints = read_hints(path)
    for cp in args.cps:
        if hints.pop(cp, None) is None:
            print(f"CP {cp}: no hint to remove")
    write_hints(path, name, hints)
    print_status(course)


def clear(args):
    course = find_course(args.course)
    path = hints_path(course)
    name, _ = read_hints(path)
    write_hints(path, name, {})
    print_status(course)


def status(args):
    for course in [find_course(c) for c in args.courses] or courses():
        print_status(course)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    commands = parser.add_subparsers(required=True)

    remove_parser = commands.add_parser("remove", help="delete hints for CPs")
    remove_parser.add_argument("course", help="course file or part of its name")
    remove_parser.add_argument("cps", nargs="+", type=int, metavar="cp")
    remove_parser.set_defaults(run=remove)

    clear_parser = commands.add_parser("clear", help="delete every hint for a course")
    clear_parser.add_argument("course", help="course file or part of its name")
    clear_parser.set_defaults(run=clear)

    status_parser = commands.add_parser(
        "status", help="show hint coverage and element usage"
    )
    status_parser.add_argument("courses", nargs="*", metavar="course")
    status_parser.set_defaults(run=status)

    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
