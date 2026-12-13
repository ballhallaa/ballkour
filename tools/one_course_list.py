#!/usr/bin/env python3
"""One list of courses: writes every course into courses.json on a live-data checkout: the ones
published on ballkour.com (community/courses.json until now) and Ballkour's courses 1-15, as lines
like theirs, and copies 1-15's folders there. The exports move from community/exports/ to exports/.
The old files stay as they are until the switch is done (the site and the bot read them till then).

    python3 tools/one_course_list.py --game <game repo checkout of main, before the switch> --data <live-data checkout> \
        [--private <ballkour-private checkout>]

A one-time move (December 2026): it comes out again once the switch is done.

Each line comes from the game's tools/leaderboard-bot/courses.json, with what was changed on
ballkour.com (own-courses.json on live-data) on top: name, Made by (author) and its tagged makers,
map, difficulty, description, video, a new layout (export, cps, hints, hinted, shape, elements),
and its edits, undo and redo. Its id is its number. Its Discord and code bits stay on it as data:
by and remaker (where they aren't its author), channel, legacyChannel, assistedChannel,
legacyCode, beta, code, broken, and file (where it isn't leaderboards/<slug>.opy).

An undo or redo step's "was" from own-courses.json left out a field that was still courses.json's
own; here it says it, so the line stands on its own. A layout that was still the game's own has no
export: each folder keeps that layout in original/ (checkpoints.opy, hints.opy), for an undo back
to it.

Folders: main's src/courses/<slug>/, with live-data's files from earlier changes on top, plus
original/. The translations stay links. In-game top 10s already on live-data stay as they are; a
missing one is copied from main.

With --private, the ballkour-private checkout's courses.json gets a line for each of 1-15 that had
makers who could change it ("own", Senimar on 8-15): its first maker is its sender, so they can
still change it. A line already there stays as it is. 1-5 had none, so only admins change them.
"own" stays, as today's site still reads it until the switch; the switched Worker leaves it out the
next time it writes the file (dumpPrivateCourses).

Runs again just as well (it writes the same thing), to pick up changes made in between. It only
writes the checkouts: committing and pushing them is up to you.
"""

import argparse
import json
import re
import shutil
import unicodedata
from pathlib import Path

FIELDS = ["name", "author", "makers", "map", "difficulty", "description", "video"]
LAYOUT = ["export", "cps", "hints", "hinted", "shape", "elements"]
WIRING = ["channel", "legacyChannel", "assistedChannel", "legacyCode", "beta", "code", "broken"]
# Which keys of a line each changed field is kept in (FIELD_KEYS in the site's cloudflare/worker.js)
FIELD_KEYS = {"name": ["name"], "author": ["author", "makers"], "map": ["map"], "layout": LAYOUT,
              "difficulty": ["difficulty"], "description": ["description"], "video": ["video"]}


def cps_in(text):
    """checkpoints.opy → its checkpoints, less the start (cpsIn in the Worker)"""
    at = text.find("cps = hintPack(")
    if at < 0:
        return 0
    end = text.find("\n    )", at)
    rows = len(re.findall(r"^[ \t]*vect\(", text[at: end if end >= 0 else None], re.M))
    return max(0, rows - 1)


def hinted_in(text):
    """hints.opy → the checkpoints with a route (hintedIn in the Worker)"""
    every = len(re.findall(r"/\* CP \d+ \*/[ \t]*$", text, re.M))
    none = len(re.findall(r"^[ \t]*vect\(0, 0, 0\),?[ \t]*/\* CP \d+ \*/[ \t]*$", text, re.M))
    return every - none


def folder_of(root, n):
    found = [p for p in (root / "src" / "courses").iterdir() if p.is_dir() and p.name.split("-")[0] == str(n)]
    if len(found) != 1:
        raise SystemExit(f"course {n}: {len(found)} folders in {root}/src/courses")
    return found[0]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--game", required=True)
    parser.add_argument("--data", required=True)
    parser.add_argument("--private")
    args = parser.parse_args()
    game, data = Path(args.game), Path(args.data)

    listed = json.loads((game / "tools" / "leaderboard-bot" / "courses.json").read_text("utf-8"))["courses"]
    own_file = data / "own-courses.json"
    own = json.loads(own_file.read_text("utf-8")).get("courses", {}) if own_file.exists() else {}
    old_file = data / "community" / "courses.json"
    community = json.loads(old_file.read_text("utf-8")) if old_file.exists() else {"lastId": 0, "courses": []}
    others = [c for c in community.get("courses", []) if isinstance(c, dict)]
    list_file = data / "courses.json"
    # Their layouts, where the site and course.py look for them now
    old_exports = data / "community" / "exports"
    if old_exports.is_dir():
        (data / "exports").mkdir(exist_ok=True)
        for f in old_exports.glob("*.txt"):
            if not (data / "exports" / f.name).exists():
                shutil.copy2(f, data / "exports" / f.name)
    taken = {c.get("n") for c in others} | {str(c.get("id")) for c in others}
    lines = []
    for c in listed:
        n = c["n"]
        if n in taken or str(n) in taken:
            raise SystemExit(f"course {n}: community/courses.json already has a course with its number or id")
        src = folder_of(game, n)
        slug = unicodedata.normalize("NFC", src.name)
        o = own.get(str(n), {}) if isinstance(own.get(str(n)), dict) else {}
        base = {"name": c["name"], "author": c.get("credit") or c.get("by") or "Anonymous", "map": c.get("map", "")}

        # The folder: main's, live-data's changed files on top, and the game's own layout in original/
        live = data / "src" / "courses" / slug
        kept = {}
        if live.is_dir():
            for f in live.iterdir():
                if f.is_file() and not f.is_symlink():
                    kept[f.name] = f.read_text("utf-8")
            shutil.rmtree(live)
        shutil.copytree(src, live, symlinks=True)
        for name, text in kept.items():
            (live / name).write_text(text, "utf-8")
        (live / "original").mkdir(exist_ok=True)
        for name in ("checkpoints.opy", "hints.opy"):
            shutil.copy2(src / name, live / "original" / name)
        # Its in-game top 10, and a .json board's .opy beside it (Paraíso, 8), which names its main file
        board = c.get("file") or f"leaderboards/{slug}.opy"
        for each in {board, re.sub(r"\.json$", ".opy", board)}:
            if not (data / each).exists() and (game / each).exists():
                (data / each).parent.mkdir(exist_ok=True)
                shutil.copy2(game / each, data / each)

        line = {"id": str(n), "status": "approved", "n": n, "slug": slug}
        for k in FIELDS:
            v = o.get(k) if k in o else base.get(k)
            if v not in (None, "", []):
                line[k] = v
        line["flag"] = o.get("flag") if o.get("map") else c.get("flag", "🏁")
        if o.get("export"):
            for k in LAYOUT:
                if k in o:
                    line[k] = o[k]
        else:
            line["cps"] = cps_in((live / "checkpoints.opy").read_text("utf-8"))
            line["hinted"] = min(line["cps"], hinted_in((live / "hints.opy").read_text("utf-8")))
        for k in ("at", "edits"):
            if k in o:
                line[k] = o[k]
        # Undo and redo steps, with what was still courses.json's said
        for how in ("undo", "redo"):
            steps = []
            for s in o.get(how, []) if isinstance(o.get(how), list) else []:
                was = dict(s.get("was") or {})
                for field in s.get("changed", []):
                    if field in base and field not in was:
                        was[field] = base[field]
                steps.append({**s, "was": was})
            if steps:
                line[how] = steps
        if c.get("by") and c["by"] != line.get("author"):
            line["by"] = c["by"]
        if c.get("remaker"):
            line["remaker"] = c["remaker"]
        for k in WIRING:
            if k in c:
                line[k] = c[k]
        if c.get("file") and c["file"] != f"leaderboards/{slug}.opy":
            line["file"] = c["file"]
        lines.append(line)
        print(f"course {n} {line['name']}: {line.get('cps')} CPs, {'export ' + line['export'][:7] if line.get('export') else 'its own layout'}"
              f"{', ' + str(len(line.get('undo', []))) + ' undo' if line.get('undo') else ''}")

    courses = sorted(lines + others, key=lambda c: c.get("n") or 0)
    last = max([int(community.get("lastId") or 0)] + [int(c["id"]) for c in courses if str(c.get("id", "")).isdigit()])
    # One course a line, like the Worker writes it (dumpList)
    body = ",\n".join("    " + json.dumps(c, ensure_ascii=False, separators=(",", ":")) for c in courses)
    list_file.write_text(f'{{\n  "lastId": {last},\n  "courses": [' + (f"\n{body}\n  " if courses else "") + "]\n}\n", "utf-8")
    print(f"Wrote {len(courses)} courses into {list_file} ({len(lines)} of them 1-15, lastId {last})")
    if args.private:
        senders(Path(args.private) / "courses.json")


def senders(path):
    """1-15's makers who could change them ("own") become their senders."""
    data = json.loads(path.read_text("utf-8"))
    courses = data.get("courses") or {}
    for n, own in sorted((data.get("own") or {}).items(), key=lambda x: int(x[0])):
        makers = [m for m in (own or {}).get("makers") or [] if re.fullmatch(r"\d{17,20}", str(m))]
        if makers and n not in courses:
            courses[n] = {"sender": makers[0]}
            print(f"course {n}: sender {makers[0]}")
    ids = sorted(courses, key=int)
    compact = {"ensure_ascii": False, "separators": (",", ":")}
    body = ",\n".join(f"    {json.dumps(i)}: {json.dumps(courses[i], **compact)}" for i in ids)
    own = data.get("own")
    path.write_text('{\n  "courses": {' + (f"\n{body}\n  " if ids else "") + "}"
                    + (f',\n  "own": {json.dumps(own, **compact)}' if own else "") + "\n}\n", "utf-8")
    print(f"Wrote {len(ids)} senders into {path}")


if __name__ == "__main__":
    main()
