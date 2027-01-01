#!/usr/bin/env python3
"""Copies every course from the live-data branch into this checkout, so it compiles here
(VS Code's OverPy: Compile, tools/course_maker.py, tools/hints.py status): each course's folder
(src/courses/<n>-<name>/) and its in-game top 10 (leaderboards/<n>-<name>.opy, and Paraíso's
.json board).

    python3 tools/pull_courses.py

The courses are only on live-data, where ballkour.com adds and changes them (see course.yml), so
both folders are git-ignored copies here. A change made in them stays on this computer: to change
a course, use its Edit on ballkour.com. Run this again for the newest: it fetches live-data first
and replaces the copies, so a course that's gone from live-data goes from here too.
"""

import re
import shutil
import subprocess
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BRANCH = "live-data"
REF = f"refs/remotes/origin/{BRANCH}"
# A course's in-game top 10 (live-data's leaderboards/ also has runs.json, history.json and the like)
BOARD = re.compile(r"^leaderboards/\d+-[^/]+\.(opy|json)$")


def git(*args, **kwargs):
    return subprocess.run(["git", *args], cwd=ROOT, check=True, **kwargs)


def main():
    # A branch from before the courses moved has them in git: replacing them would delete them there
    tracked = git("ls-files", "src/courses", "leaderboards", capture_output=True, text=True).stdout
    if tracked.strip():
        sys.exit(
            "This branch still has the courses in git (from before they moved to live-data):"
            " switch to develop or main first"
        )
    print(f"Fetching {BRANCH}...")
    git("fetch", "--quiet", "origin", f"+{BRANCH}:{REF}")
    listed = git(
        "ls-tree", "-r", "-z", "--name-only", REF, "--", "src/courses", "leaderboards",
        capture_output=True,
    ).stdout.decode("utf-8").split("\0")
    paths = [p for p in listed if p.startswith("src/courses/") or BOARD.match(p)]
    if not paths:
        sys.exit(f"No courses on {BRANCH}")

    # The old copies go, so a course deleted on ballkour.com goes from here too
    shutil.rmtree(ROOT / "src" / "courses", ignore_errors=True)
    boards = ROOT / "leaderboards"
    if boards.is_dir():
        for f in boards.iterdir():
            if BOARD.match(f"leaderboards/{f.name}"):
                f.unlink()

    # The files as git has them (the translations stay links to src/translations/)
    archive = subprocess.Popen(
        ["git", "archive", "--format=tar", REF, "--", *paths], cwd=ROOT, stdout=subprocess.PIPE
    )
    with tarfile.open(fileobj=archive.stdout, mode="r|") as tar:
        tar.extractall(ROOT, filter="tar")
    if archive.wait():
        sys.exit("git archive failed")
    courses = sorted({p.split("/")[2] for p in paths if p.startswith("src/courses/")}, key=lambda s: int(s.split("-")[0]))
    print(f"Copied {len(courses)} courses from {BRANCH} into src/courses/ and leaderboards/: {', '.join(courses)}")


if __name__ == "__main__":
    main()
