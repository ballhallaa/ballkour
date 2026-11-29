"""Finds the courses and compiles them with OverPy: the VS Code extension's compiler, or
without VS Code, OverPy from npm, installed into tools/.overpy on first use (needs Node.js)."""

import glob
import json
import os
import re
import shutil
import subprocess
import sys
import unicodedata
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"
# OverPy from npm, for computers without the VS Code extension: the version the courses are
# written against, installed on first use
NPM_OVERPY = Path(__file__).with_name(".overpy")
NPM_OVERPY_VERSION = "9.7.21"

# A course is the file in its folder that pulls in the engine
COURSE_RE = re.compile(r'^#!include "\.\./\.\./ballkour\.opy"', re.M)
COMPILE_SCRIPT = """
const [overpyPath, ...files] = process.argv.slice(1);
const overpy = require(overpyPath), fs = require("fs"), path = require("path");
const write = (text) => process.stdout.write(text);
console.log = console.error;
overpy.readyPromise.then(async () => {
    const results = [];
    for (const file of files) {
        try {
            const { result, nbElements } = await overpy.compile(
                fs.readFileSync(file, "utf8"), "en-US", path.dirname(file) + "/", path.basename(file)
            );
            results.push({ result, nbElements });
        } catch (error) {
            results.push({ error: String(error.message ?? error) });
        }
    }
    write(JSON.stringify(results));
});
"""


def courses(src=SRC):
    return sorted(
        p for p in src.glob("courses/*/*.opy") if COURSE_RE.search(p.read_text())
    )


def fold(text):
    """Lowercase without accents, so "paraiso" matches "Paraíso"."""
    decomposed = unicodedata.normalize("NFKD", text.lower())
    return "".join(c for c in decomposed if not unicodedata.combining(c))


def find_course(name):
    path = Path(name)
    if path.is_file():
        return path.resolve()
    # A bare number is the course's ID, so 3 is 3-paraíso and not also 13-neon-junction
    if name.isdigit():
        matches = [p for p in courses() if p.stem.split("-")[0] == name]
    else:
        matches = [p for p in courses() if fold(name) in fold(p.stem)]
    if len(matches) != 1:
        names = ", ".join(p.stem for p in courses())
        sys.exit(f"'{name}' should match exactly one course: {names}")
    return matches[0]


def find_overpy(install=False):
    """OverPy's compiler (overpy.js): the VS Code extension's, else the one from npm in
    tools/.overpy, installed first if install is set. None if there's none (or no Node.js
    to run it)."""
    if not shutil.which("node"):
        return None
    found = glob.glob(
        os.path.expanduser("~/.vscode*/extensions/zezombye.overpy-*/npm/overpy.js")
    )
    if found:
        return max(found, key=os.path.getmtime)
    npm = NPM_OVERPY / "node_modules" / "overpy" / "overpy.js"
    if not npm.exists() and install and shutil.which("npm"):
        print(f"Installing OverPy {NPM_OVERPY_VERSION} from npm into {NPM_OVERPY}...")
        subprocess.run(
            [
                "npm",
                "install",
                "--prefix",
                str(NPM_OVERPY),
                "--no-audit",
                "--no-fund",
                f"overpy@{NPM_OVERPY_VERSION}",
            ],
            check=True,
            shell=os.name == "nt",
        )
    return str(npm) if npm.exists() else None


def compile_files(paths, install=False):
    """Compiles each file, returning {"result", "nbElements"} or {"error"} for each.

    Returns None if Node.js or OverPy isn't installed (see find_overpy).
    """
    overpy = find_overpy(install)
    if not overpy:
        return None
    result = subprocess.run(
        ["node", "-e", COMPILE_SCRIPT, overpy] + [str(p) for p in paths],
        capture_output=True,
        text=True,
    )
    if result.returncode:
        raise RuntimeError(f"OverPy compiler crashed: {result.stderr.strip()}")
    return json.loads(result.stdout)
