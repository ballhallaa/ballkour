"""Finds and reads the Workshop Inspector log files, which the course maker logs the course to as
it's edited (tools/course_maker.py import)."""

import re


LOG_NAME_RE = re.compile(r"Log-\d{4}(-\d\d){5}\.txt")
WORKSHOP_LOG_DIRS = [
    "~/.local/share/Steam/steamapps/compatdata/2357570/pfx/drive_c/users/steamuser/Documents/Overwatch/Workshop",
    "~/.steam/steam/steamapps/compatdata/2357570/pfx/drive_c/users/steamuser/Documents/Overwatch/Workshop",
    "~/Documents/Overwatch/Workshop",
]


def read_text(path):
    data = path.read_bytes()
    if data[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return data.decode("utf-16")
    return data.decode("utf-8-sig", errors="replace")
