#!/usr/bin/env python3
"""Check or fix black formatting in the OverPy sources.

  python3 tools/format.py            show what black would change
  python3 tools/format.py --fix      apply it
  python3 tools/format.py file...    only check these files

Black only reads Python, so OverPy-only lines (rule headers, annotations like
@Condition, globalvar/playervar/subroutine, macros, x++) are swapped for Python of the
same width, formatted, then swapped back. The trailing commas black adds are taken out
again, since OverPy rejects them after a function's last argument. Strings split one
per line (like a HUD text with a line per row) get a comment while black runs, since
black otherwise joins them back onto one line whenever they fit.

By default this checks src/ except the courses (src/courses/), whose cps tables are laid out
by hand and whose hint files are generated (see tools/hints.py), and the macro in
src/game-settings.opy.

Needs black on the PATH (sudo pacman -S python-black, or pipx install black). Written
against black 26.10.1: black's style changes a little each year. --fix also needs node
and the OverPy VS Code extension, because it compiles every course before and after and
only writes the changes if the compiled output is the same.

It also checks the course maker's labels (src/engine/course-maker/labels.opy): editorText is
one array, each label at its index, with a "# index name" comment naming its L_* macro (or "unused"). One
whose comment doesn't match its place, or whose macro has another value, fails the check,
as the wheel would show the wrong label.
"""

import argparse
import difflib
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from overpy import SRC, compile_files, courses
from translations import PACKED_LABELS, packed_labels

RULE_RE = re.compile(r"^rule\b")
ANNOTATION_RE = re.compile(r"^(\s*)@(\w+) (.*)$")
DECLARATION_RE = re.compile(r"^(globalvar|playervar|subroutine)\b")
MACRO_RE = re.compile(r"^macro (\w+)(\(?)")
INCREMENT_RE = re.compile(r"^(\s*\S.*?)(\+\+|--)$")
# Python stand-ins for those lines, the same width wherever black could wrap them
RULE_STANDIN_RE = re.compile(r"^def _rule_(\d+)\(\):$")
DECLARATION_STANDIN = "#!_"
MACRO_STANDIN = "_MACR_"
INCREMENT_STANDIN_RE = re.compile(r"^(.*?) [+-]= 1  # _(\+\+|--)$")
STRING_LINE_RE = re.compile(r'^\s*"(?:[^"\\]|\\.)*"$')
SPLIT_STRING_MARKER = "  # _split"
CLOSING_RE = re.compile(r"^\s*[)\]}]")
TRAILING_COMMA_RE = re.compile(r",(\s*#.*)?$")


def to_python(source):
    """Returns the source with OverPy-only lines swapped out, and what was swapped."""
    lines, rules, annotations = [], [], {}
    for line in source.split("\n"):
        if RULE_RE.match(line):
            lines.append(f"def _rule_{len(rules)}():")
            rules.append(line)
        elif m := ANNOTATION_RE.match(line):
            # "@Condition " and "_Conditi = " are the same width
            alias = "_" + m[2][:-2]
            annotations[alias] = m[2]
            lines.append(f"{m[1]}{alias} = {m[3]}")
        elif DECLARATION_RE.match(line):
            lines.append(DECLARATION_STANDIN + line)
        elif m := MACRO_RE.match(line):
            standin = ("def " if m[2] else "") + MACRO_STANDIN
            lines.append(standin + line[len("macro ") :])
        elif m := INCREMENT_RE.match(line):
            lines.append(f"{m[1]} {m[2][0]}= 1  # _{m[2]}")
        else:
            lines.append(line)
    # Black can't join a line that ends in a comment onto the next one
    is_string = [bool(STRING_LINE_RE.match(line)) for line in lines]
    for i, line in enumerate(lines):
        if is_string[i] and (
            (i > 0 and is_string[i - 1]) or (i + 1 < len(lines) and is_string[i + 1])
        ):
            lines[i] = line + SPLIT_STRING_MARKER
    return "\n".join(lines), (rules, annotations)


def from_python(python, swapped):
    rules, annotations = swapped
    lines = python.split("\n")
    for i, line in enumerate(lines):
        if m := RULE_STANDIN_RE.match(line):
            line = rules[int(m[1])]
        elif (m := re.match(r"^(\s*)(_\w+) = (.*)$", line)) and m[2] in annotations:
            line = f"{m[1]}@{annotations[m[2]]} {m[3]}"
        elif line.startswith(DECLARATION_STANDIN):
            line = line[len(DECLARATION_STANDIN) :]
        elif m := INCREMENT_STANDIN_RE.match(line):
            line = m[1] + m[2]
        else:
            line = re.sub(rf"^(def )?{MACRO_STANDIN}", "macro ", line)
        line = line.removesuffix(SPLIT_STRING_MARKER)
        if i + 1 < len(lines) and CLOSING_RE.match(lines[i + 1]):
            line = TRAILING_COMMA_RE.sub(r"\1", line)
        lines[i] = line
    return "\n".join(lines)


def run_black(sources):
    """Formats each source, returning the results and black's error for each, if any."""
    black = shutil.which("black")
    if not black:
        sys.exit(
            "black isn't installed: sudo pacman -S python-black, or pipx install black"
        )
    with tempfile.TemporaryDirectory() as tmp:
        files = [Path(tmp, f"{i}.py") for i in range(len(sources))]
        for file, source in zip(files, sources):
            file.write_text(source)
        result = subprocess.run(
            [black, "--quiet", "--skip-magic-trailing-comma", *map(str, files)],
            capture_output=True,
            text=True,
            # Keeps black from caching the throwaway files
            env={**os.environ, "BLACK_CACHE_DIR": tmp},
        )
        errors = [None] * len(sources)
        for m in re.finditer(r"cannot format .*?(\d+)\.py: (.*)", result.stderr):
            errors[int(m[1])] = m[2]
        if result.returncode and not any(errors):
            sys.exit(f"black failed: {result.stderr.strip()}")
        return [file.read_text() for file in files], errors


def check_compiled_output(changed):
    """Exits unless every course compiles exactly the same with the changed files."""
    names = [course.relative_to(SRC) for course in courses()]
    # Tagged for every dev-only feature (declarations.opy), so their code is checked too.
    # +course-maker leaves the lobby, FAQ, and spectating out, so it gets builds of its own.
    tag_sets = ("+inspector+load+stats", "+course-maker")
    builds = [(tags, name) for tags in tag_sets for name in names]
    with tempfile.TemporaryDirectory() as tmp:
        files = {"before": [], "after": []}
        for tags in tag_sets:
            for when in files:
                copy = Path(tmp, tags.replace("+", "_"), when)
                shutil.copytree(SRC, copy)
                version = copy / "VERSION"
                version.write_text(
                    re.sub(r'"([^"+]*)[^"]*"', rf'"\1{tags}"', version.read_text())
                )
                if when == "after":
                    for file, text in changed.items():
                        (copy / file.relative_to(SRC)).write_text(text)
                files[when] += [copy / n for n in names]
            # The courses include their leaderboards from beside src/, which both copies share
            shutil.copytree(
                SRC.parent / "leaderboards",
                Path(tmp, tags.replace("+", "_"), "leaderboards"),
            )
        results = compile_files(files["before"] + files["after"])
    if results is None:
        sys.exit(
            "--fix needs node and the OverPy VS Code extension, to check that the"
            " compiled output doesn't change"
        )
    for (tags, name), old, new in zip(builds, results, results[len(builds) :]):
        name = f"{name} ({tags})"
        if "error" in old:
            sys.exit(f"{name} doesn't compile even before formatting: {old['error']}")
        if "error" in new:
            sys.exit(
                f"Nothing changed: {name} doesn't compile after formatting: {new['error']}"
            )
        if new["result"] != old["result"]:
            diff = difflib.unified_diff(
                old["result"].split("\n"),
                new["result"].split("\n"),
                "before",
                "after",
                n=1,
                lineterm="",
            )
            sys.exit(
                f"Nothing changed: {name} compiles differently after formatting:\n"
                + "\n".join(list(diff)[:40])
            )


EDITOR = SRC / "engine/course-maker/labels.opy"
LABEL_RE = re.compile(r"#\s*(\d+)\s+(\S.*?)\s*$")


def check_editor_labels(text):
    """Returns what's wrong with labels.opy's editorText array, one line each."""
    macros = {}
    for file in sorted(SRC.rglob("*.opy")):
        for m in re.finditer(r"^macro (\w+) = (-?\d+)\s*$", file.read_text(), re.M):
            macros.setdefault(m[1], int(m[2]))
    start = text.find("    editorText = [\n")
    if start < 0:
        return ["editorText = [ not found"]
    # The array's items, split at its own commas (not ones in strings, comments, or calls),
    # each with the lines up to the end of its comma's line, where its comment goes
    i, depth, item_start, items = start + len("    editorText = ["), 0, None, []
    item_start = i
    while depth >= 0:
        c = text[i]
        if c == '"':
            i += 1
            while text[i] != '"':
                i += 2 if text[i] == "\\" else 1
        elif c == "#":
            i = text.index("\n", i) - 1
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
            # The last item, which has no comma after it (OverPy rejects one)
            if depth < 0 and text[item_start:i].strip():
                items.append(text[item_start:i])
        elif c == "," and depth == 0:
            line_end = text.index("\n", i)
            items.append(text[item_start:line_end])
            item_start = line_end
        i += 1
    problems = []
    for index, item in enumerate(items):
        labels = [
            m for line in item.split("\n") if (m := LABEL_RE.search(line.split('"')[-1]))
        ]
        line = text.count("\n", 0, text.find(item)) + 1
        if len(labels) != 1:
            problems.append(f"{line}: item {index} needs one '# {index} name' comment")
            continue
        number, name = int(labels[0][1]), labels[0][2]
        if number != index:
            problems.append(f"{line}: '# {number} {name}' is item {index}")
        elif name == "unused":
            if "null" not in item:
                problems.append(f"{line}: item {index} is marked unused but isn't null")
        else:
            try:
                value = eval(name, {"__builtins__": {}}, macros)
            except Exception:
                problems.append(f"{line}: can't work out '{name}'")
                continue
            if value != index:
                problems.append(f"{line}: {name} is {value}, but its label is item {index}")
    return problems


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("files", nargs="*", type=Path, metavar="file")
    parser.add_argument("--fix", action="store_true", help="apply black's changes")
    args = parser.parse_args()

    # And Load Labels, which tools/translations.py writes (checked below instead)
    skipped = set(SRC.glob("courses/**/*.opy")) | {
        SRC / "game-settings.opy",
        PACKED_LABELS,
    }
    files = [f.resolve() for f in args.files] or [
        p for p in sorted(SRC.rglob("*.opy")) if p not in skipped
    ]
    sources = [file.read_text() for file in files]
    translated = [to_python(source) for source in sources]
    formatted, errors = run_black([python for python, _ in translated])

    changed = {}
    for file, source, (_, swapped), python, error in zip(
        files, sources, translated, formatted, errors
    ):
        if error:
            print(
                f"{os.path.relpath(file)}: black can't parse it: {error}",
                file=sys.stderr,
            )
        elif (text := from_python(python, swapped)) != source:
            changed[file] = text
    failed = any(errors)
    # The course maker's labels, as they'll be written
    editor_text = changed.get(EDITOR) or (
        sources[files.index(EDITOR)] if EDITOR in files else None
    )
    if editor_text is not None:
        for problem in check_editor_labels(editor_text):
            print(f"{os.path.relpath(EDITOR)}:{problem}", file=sys.stderr)
            failed = True

    # Load Labels (labels-packed.opy), written from the labels and the .po files
    packed = packed_labels()
    stale = not PACKED_LABELS.exists() or PACKED_LABELS.read_text() != packed
    if stale and args.fix:
        PACKED_LABELS.write_text(packed)
        print(f"wrote {os.path.relpath(PACKED_LABELS)}")
    elif stale:
        print(
            f"{os.path.relpath(PACKED_LABELS)} is out of date: run tools/translations.py"
            " or tools/format.py --fix",
            file=sys.stderr,
        )
        failed = True

    if not args.fix:
        for file, text in changed.items():
            name = os.path.relpath(file)
            sys.stdout.writelines(
                difflib.unified_diff(
                    sources[files.index(file)].splitlines(keepends=True),
                    text.splitlines(keepends=True),
                    name,
                    f"{name} (black)",
                )
            )
        print(f"{len(changed)} of {len(files)} files would be reformatted")
        sys.exit(1 if changed or failed else 0)

    if changed:
        check_compiled_output(changed)
    for file, text in changed.items():
        file.write_text(text)
        print(f"reformatted {os.path.relpath(file)}")
    print(f"{len(changed)} of {len(files)} files reformatted")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
