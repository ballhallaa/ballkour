#!/usr/bin/env python3
"""Find loops that can repeat without a wait, which close the server ("excessive Workshop
script load").

  python3 tools/loops.py                    check every course, to play and to edit
  python3 tools/loops.py <course>...        only these
  python3 tools/loops.py --ref <tag>        check the engine as it was at a tag or commit
  python3 tools/loops.py --all              list the allowed loops too, with why

It compiles the courses and follows each rule's actions the way Overwatch runs them, looking
for a way back around with no Wait on it: from a While's start back to it, or from a rule's
start to a loop() (Loop, Loop If, or Loop If Condition Is True). It doesn't read what the
conditions say, only that they could go either way.

Wait Until doesn't count as a wait, as it goes straight on when what it waits for is true
already. That's how 2026.12.30-beta.02 closed servers: Restart Checkpoint Timer waited until the
ball had left the start ring, then looped while its conditions, which read positions only every
0.08 s, still had it inside. A subroutine counts only if every way through it waits, one that
returns early included. For loops aren't listed, as they end by themselves.

Some loops can't go around forever even so, because they count to an end, or because what lets
them past one Wait Until holds them at the next. Those are in ALLOWED, with the reason. Read a
loop through before adding it there. Where the reason isn't certain, give the loop a wait()
instead: it costs next to nothing.

The courses are the copies from tools/pull_courses.py, with --ref too.
"""

import argparse
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from overpy import SRC, compile_files, courses, find_course, find_overpy

ROOT = SRC.parent
# +no-minify keeps the variables' names, for the loops this prints. Neither tag changes what
# the rules do otherwise.
BUILDS = {"to play": "+no-minify", "to edit": "+course-maker+no-minify"}
# Compilers at once, at about 0.5 GB of memory each
WORKERS = 4

# Loops that have a way around with no Wait but can't take it forever: the rule, While or
# loop(), how many of them it has (one more is listed again), and why they're safe
ALLOWED = [
    (
        "Match: Fence Breaker",
        "While",
        2,
        "The inner one counts to 144 and waits after every 3. The outer one runs it from 0"
        " each time and takes a point off its list, which has 3 at most.",
    ),
    (
        "Checkpoint: Add Effect Slots",
        "While",
        2,
        "Each pass adds 1 to the count it goes up to: the most orbs and objects a CP has.",
    ),
    (
        "Movement: Bhopping",
        "loop()",
        1,
        "It loops only with the ball off the ground, and starts by waiting until it's on"
        " the ground, which can't both be true in one tick.",
    ),
    (
        "Controls: HUD Input",
        "While",
        1,
        "To play, a pass waits until Ultimate is let go of, which ends the loop. To edit, it"
        " waits until the language keys are held, then until they aren't, or for 1 s.",
    ),
    (
        "Spectator: Watch Input",
        "While",
        1,
        "A pass with no wait has just run the held keys' input and marked it done. The next"
        " one reads the same keys, so it isn't ready and waits.",
    ),
    (
        "FAQ: Open",
        "While",
        1,
        "A pass gets past its first Wait Until in the same tick only with Melee or a fire"
        " held, and then waits until that's let go of. Closed, it ends.",
    ),
    (
        "FAQ: Open",
        "loop()",
        1,
        "The While before it ends only with the page at 0, and the rule needs it above 0."
        " Opened again since, it goes back into the While, which waits (above).",
    ),
    (
        "Course Maker: Wheel",
        "While",
        1,
        "It runs only in Grab or repeat mode, and calls that mode's subroutine, whose own"
        " loop then runs at least once and waits at the end of every pass.",
    ),
    (
        "Course Maker: Wheel",
        "loop()",
        1,
        "It loops only if Interact is held as read right then (Loop If with the buttons"
        " spelled out), and the rule's first While then runs and waits.",
    ),
    (
        "Course Maker: Step Route",
        "While",
        1,
        "The inner one: each pass adds 1 to the stops taken, up to 2 a tick. The outer one"
        " waits.",
    ),
    (
        "Course Maker: Live Edits",
        "While",
        1,
        "Each pass goes one CP on, up to the last. An edit can only move it back during one"
        " of its waits.",
    ),
    (
        "Course Maker: Choose",
        "While",
        1,
        "Paste's: each pass goes one on in the clipboard, which it doesn't add to.",
    ),
]

RULE_RE = re.compile(r'^(disabled )?rule\s*\(\s*"(.*)"\s*\)')
ACTION_RE = re.compile(r"^([A-Z][A-Za-z ]*?)\s*(?:\((.*)\))?;$")
LOOPS = ("Loop", "Loop If", "Loop If Condition Is True")
FORS = ("For Global Variable", "For Player Variable")
# Where a rule's or subroutine's actions end
EXIT = -1


class Rule:
    """A rule's or subroutine's actions, and which can come after each."""

    def __init__(self, name):
        self.name = name
        self.disabled = False
        self.subroutine = None
        # (name, what's in its brackets), the name None for one that only sets something
        self.actions = []

    def link(self):
        """Works out self.after: the actions that can come straight after each."""
        # For each If its Else Ifs, Else, and End, and for each loop its End. OverPy leaves
        # the Ends at the end of a rule out, so those are the end of the actions.
        count = len(self.actions)
        self.end, branch, loop_of = {}, {}, {}
        blocks, loops = [], []

        def close(at):
            markers = blocks.pop()
            for i, marker in enumerate(markers):
                self.end[marker] = at
                branch[marker] = markers[i + 1] if i + 1 < len(markers) else at
            if loops and loops[-1] == markers[0]:
                loops.pop()

        for at, (name, _) in enumerate(self.actions):
            if name in ("If", "While", *FORS):
                blocks.append([at])
                if name != "If":
                    loops.append(at)
            elif name in ("Else If", "Else"):
                blocks[-1].append(at)
            elif name == "End":
                loop = loops[-1] if loops else None
                if blocks[-1][0] == loop:
                    loop_of[at] = loop
                close(at)
            elif name in ("Break", "Continue"):
                loop_of[at] = loops[-1]
        while blocks:
            if self.actions[blocks[-1][0]][0] != "If":
                raise ValueError(f"{self.name}: a loop with no End")
            close(count)

        def go(at):
            # Into an Else or Else If from the branch above it is out of the whole If
            while at < count and self.actions[at][0] in ("Else If", "Else"):
                at = self.end[at]
            return at if at < count else EXIT

        def jump(at):
            return at if at < count else EXIT

        self.start = go(0)
        self.after = []
        for at, (name, value) in enumerate(self.actions):
            if name in ("If", "Else If"):
                after = [go(at + 1), jump(branch[at])]
            elif name in ("While", *FORS):
                after = [go(at + 1), go(self.end[at] + 1)]
            elif name == "End" and at in loop_of:
                after = [loop_of[at]]
            elif name == "Break":
                after = [go(self.end[loop_of[at]] + 1)]
            elif name == "Continue":
                after = [loop_of[at]]
            elif name in ("Skip", "Skip If"):
                skipped = value.rpartition(",")[2].strip()
                if not skipped.isdigit():
                    raise ValueError(f"{self.name}: can't follow {name}({value})")
                after = [go(at + 1 + int(skipped))]
                if name == "Skip If":
                    after.append(go(at + 1))
            elif name == "Abort":
                after = [EXIT]
            elif name == "Loop":
                after = []
            else:
                after = [go(at + 1)]
            self.after.append(after)


def read_rules(text):
    """The compiled script's rules. A compiled action or condition is always one line."""
    rules, section = [], None
    # Not splitlines(), as the compressed strings have control characters it splits at
    for line in text.split("\n"):
        line = line.strip()
        if m := RULE_RE.match(line):
            rules.append(Rule(m[2]))
            rules[-1].disabled = bool(m[1])
        elif line in ("event {", "conditions {", "actions {"):
            section = line.split()[0]
        elif line == "}":
            section = None
        elif section == "event" and rules[-1].subroutine == "":
            rules[-1].subroutine = line.rstrip(";")
        elif section == "event" and line == "Subroutine;":
            rules[-1].subroutine = ""
        elif section == "actions" and line and not line.startswith("disabled "):
            m = ACTION_RE.match(line)
            rules[-1].actions.append((m[1], m[2] or "") if m else (None, line))
    rules = [rule for rule in rules if not rule.disabled]
    for rule in rules:
        rule.link()
    return rules


def find_loops(text):
    """Returns (rule, While or loop(), its line) for each loop that can repeat with no Wait."""
    rules = read_rules(text)
    if not any(name in LOOPS for rule in rules for name, _ in rule.actions):
        raise ValueError("found no loops at all, so the script wasn't read right")
    subroutines = {rule.subroutine: rule for rule in rules if rule.subroutine}
    waiting = {}

    def waits(at, rule):
        name, value = rule.actions[at]
        if name == "Wait":
            return True
        return name == "Call Subroutine" and always_waits(value)

    def reach(rule, starts, inside=None):
        """The actions there's a way to from starts with no Wait, only through inside."""
        reached, todo = set(), list(starts)
        while todo:
            at = todo.pop()
            if at in reached or (inside and at not in inside):
                continue
            reached.add(at)
            if at != EXIT and not waits(at, rule):
                todo += rule.after[at]
        return reached

    def always_waits(name):
        if name not in waiting:
            # One that calls itself doesn't count
            waiting[name] = False
            rule = subroutines.get(name)
            waiting[name] = bool(rule) and EXIT not in reach(rule, [rule.start])
        return waiting[name]

    found = []
    for rule in rules:
        from_start = reach(rule, [rule.start])
        for at, (name, value) in enumerate(rule.actions):
            line = f"{name}({value})" if value else name
            if name in LOOPS and at in from_start:
                found.append((rule.name, "loop()", line))
            elif name == "While":
                body = range(at, rule.end[at] + 1)
                # Back at the While from the first action in it
                if at in reach(rule, [rule.after[at][0]], body):
                    found.append((rule.name, "While", line))
    return found


def copy_engine(ref, to):
    """Copies src/ and leaderboards/ to a folder, the engine as it was at ref if there's one."""
    if ref:
        archive = to / "engine.tar"
        result = subprocess.run(
            ["git", "archive", "--format=tar", "-o", str(archive), ref, "src"],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        if result.returncode:
            sys.exit(f"Can't read {ref}: {result.stderr.strip()}")
        with tarfile.open(archive) as tar:
            tar.extractall(to, filter="tar")
        shutil.rmtree(to / "src" / "courses", ignore_errors=True)
        shutil.copytree(SRC / "courses", to / "src" / "courses", symlinks=True)
    else:
        shutil.copytree(SRC, to / "src", symlinks=True)
    shutil.copytree(ROOT / "leaderboards", to / "leaderboards")


def compile_builds(names, ref):
    """Compiles each course, to play and to edit: yields (course, build, Workshop script)."""
    # Installed first, not by each of the compilers at once
    if not find_overpy(install=True):
        sys.exit("Compiling needs Node.js and npm, which installs OverPy")
    with tempfile.TemporaryDirectory() as tmp:
        engine = Path(tmp, "engine")
        engine.mkdir()
        copy_engine(ref, engine)
        jobs = []
        for build, tags in BUILDS.items():
            # Its own copy, translations included (not links), as OverPy writes to them
            copy = Path(tmp, build.replace(" ", "-"))
            shutil.copytree(engine, copy)
            version = copy / "src" / "VERSION"
            version.write_text(
                re.sub(r'"([^"+]*)[^"]*"', rf'"\1{tags}"', version.read_text())
            )
            jobs += [(build, c) for c in courses(copy / "src") if c.stem in names]
        # Some to each compiler, as starting one takes a moment
        parts = [part for part in (jobs[i::WORKERS] for i in range(WORKERS)) if part]
        with ThreadPoolExecutor(WORKERS) as pool:
            results = pool.map(lambda part: compile_files([c for _, c in part]), parts)
            for part, compiled in zip(parts, results):
                for (build, course), result in zip(part, compiled):
                    if "error" in result:
                        sys.exit(
                            f"{course.stem} ({build}) doesn't compile: {result['error']}"
                        )
                    yield course.stem, build, result["result"]


def where(builds, checked):
    """Which of the checked builds a loop is in, in words."""
    texts = []
    for build in BUILDS:
        names = [name for name, b in builds if b == build]
        if names:
            every = len(names) == sum(b == build for _, b in checked)
            names.sort(key=lambda name: int(name.split("-")[0]))
            texts.append(f"{build}: {'every course' if every else ', '.join(names)}")
    return "; ".join(texts)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "courses", nargs="*", metavar="course", help="course file or part of its name"
    )
    parser.add_argument("--ref", help="the engine as it was at this tag or commit")
    parser.add_argument(
        "--all", action="store_true", help="list the allowed loops too, with why"
    )
    args = parser.parse_args()
    if not courses():
        sys.exit("No courses here: run python3 tools/pull_courses.py first")
    names = {c.stem for c in ([find_course(c) for c in args.courses] or courses())}

    allowed = {(rule, kind): (count, why) for rule, kind, count, why in ALLOWED}
    checked, listed, fine = set(), defaultdict(set), defaultdict(set)
    for name, build, text in compile_builds(names, args.ref):
        checked.add((name, build))
        found = defaultdict(list)
        for rule, kind, line in find_loops(text):
            found[rule, kind].append(line)
        for key, lines in found.items():
            # With one more than allowed, any of them may be the new one
            ok = len(lines) <= allowed.get(key, (0,))[0]
            for line in lines:
                (fine if ok else listed)[*key, line].add((name, build))

    if args.all:
        for (rule, kind, line), builds in sorted(fine.items()):
            print(f"Allowed: {rule}\n  {line[:200]}\n  {where(builds, checked)}")
            print(f"  {allowed[rule, kind][1]}\n")
    for (rule, kind, line), builds in sorted(listed.items()):
        print(
            f"Can repeat with no wait: {rule}\n  {line[:200]}\n  {where(builds, checked)}"
        )
        if (rule, kind) in allowed:
            print(
                f"  ALLOWED has {allowed[rule, kind][0]} of these in this rule, not more"
            )
        print()
    # Only with everything checked, as some are in some courses or builds only
    if not args.courses and not args.ref:
        seen = {key[:2] for key in (*fine, *listed)}
        for key in allowed:
            if key not in seen:
                print(f"No longer needed in ALLOWED: {key[0]} ({key[1]})\n")

    print(
        f"{len(checked)} builds checked. Loops that can repeat with no wait: {len(listed)},"
        f" and {len(fine)} allowed"
    )
    if listed:
        sys.exit("Give each a wait() on every way around (see this file's top)")


if __name__ == "__main__":
    main()
