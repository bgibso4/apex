#!/usr/bin/env python3
"""Every module imported under apex-ios/ is classified in scripts/gateways.txt, and imported only where it may be.

Usage: check-gateways.py [ROOT [TABLE]]    ROOT: apex-ios/ (default: this script's parent's parent).
                                           TABLE: ROOT/scripts/gateways.txt

Deny by default: an import of a module the table does not list fails, with how to list it. So does an import
outside the places the table gives a module, an import of a module listed with no place yet, and any re-export
(`@_exported import`), which would hand a dependency to every module that imports the one re-exporting it.

It reads every .swift file under ROOT but build output (.build/ anywhere, build/ at the top) and scripts/ (the tools
and the lint fixtures, which are not the app), and goes by import statements alone, in any spelling a person
writes by habit. It errs on the loud side: a line shaped like an import inside a string or a block comment fails
too, and the fix is to reword that line. It cannot see: a dependency's type handed on through its gateway's own
public API; anything a free module holds (Foundation has URLSession, UserDefaults and iCloud's key-value store),
so a system reached through one has no import to hold; an import written to hide (behind a block comment, in
backticks); a folder that is a symbolic link. AGENTS.md, "Hard rules", leaves those to review.

Exit: 0 clean, 1 an import out of place, 2 the table cannot be read.
"""

import os
import re
import sys
from pathlib import Path

NAME = r"[A-Za-z_][A-Za-z0-9_]*"
# Where a statement starts, and any attributes before it (@testable, @preconcurrency, @_spi(X), …).
START = r"(?:^|;)\s*(?:@[A-Za-z_]+(?:\([^)]*\))?\s+)*"
# An import in any spelling: an access level, one symbol (import struct …), a submodule. Group 1 is the module.
IMPORT = re.compile(
    START
    + r"(?:(?:public|package|internal|fileprivate|private)\s+)?import\s+"
    + r"(?:(?:struct|class|enum|protocol|typealias|func|let|var)\s+)?"
    + rf"({NAME})"
)
REEXPORT = re.compile(START + r"@_exported(?:\s|$)")

FREE = "free"
NO_PLACE_YET = "-"


def read_table(table, root):
    """{module: "free" | "-" | [place, ...]}, or exit 2 naming the line that cannot be trusted."""

    def stop(number, message):
        print(f"error: {table}:{number}: {message}", file=sys.stderr)
        sys.exit(2)

    try:
        lines = table.read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeDecodeError) as error:
        print(f"error: the table of gateways at {table} cannot be read ({error})", file=sys.stderr)
        sys.exit(2)
    modules = {}
    for number, line in enumerate(lines, start=1):
        words = line.split()
        if not words or words[0].startswith("#"):
            continue
        module, places = words[0], words[1:]
        if not re.fullmatch(NAME, module):
            stop(number, f"{module} is not a module's name")
        if module in modules:
            stop(number, f"{module} is listed twice")
        if not places:
            stop(number, f"{module} has no place; write free, its path prefixes, or - for none yet")
        if FREE in places or NO_PLACE_YET in places:
            if len(places) > 1:
                stop(number, f"{module}: free and - stand alone on a line")
            modules[module] = places[0]
            continue
        # A place is a folder, written with its slash, or one Swift file, and it is there. Anything else would
        # let more through than the line says: a bare prefix (App also allows AppExtras/), a comment's words.
        for place in places:
            if not (place.endswith("/") and (root / place).is_dir()) and not (
                place.endswith(".swift") and (root / place).is_file()
            ):
                stop(number, f"{module}: {place} is not a folder (written with its /) or a Swift file under {root}")
        modules[module] = places
    return modules


def sources(root):
    """Every .swift file under ROOT that is the app's own, as paths relative to ROOT, in a fixed order."""
    found = []
    for folder, folders, files in os.walk(root):
        at_top = Path(folder) == root
        folders[:] = sorted(
            name for name in folders if name != ".build" and not (at_top and name in ("build", "scripts"))
        )
        found += [Path(folder, name).relative_to(root) for name in sorted(files) if name.endswith(".swift")]
    return found


def problems(root, modules):
    """One line for each import that is out of place, as the compiler would print it."""
    for file in sources(root):
        # utf-8-sig: a byte-order mark at the top of a file is not part of its first line.
        text = (root / file).read_text(encoding="utf-8-sig", errors="replace")
        for number, line in enumerate(text.splitlines(), start=1):
            if line.lstrip().startswith("//"):
                continue
            if REEXPORT.search(line):
                yield (
                    f"{file}:{number}: error: a re-export hands a dependency to every importer of this module. "
                    "Import it where it is used."
                )
            for match in IMPORT.finditer(line):
                module = match.group(1)
                where = modules.get(module)
                if where is None:
                    yield (
                        f"{file}:{number}: error: {module} is not in scripts/gateways.txt. Every imported module "
                        f'is listed there. A Swift or Apple basic any module may use: add "{module} free". A '
                        "third-party package, or a framework that reaches outside the app: add its one place and "
                        "build its gateway there, after the choice has gone to Ben (AGENTS.md, Hard rules)."
                    )
                elif where == NO_PLACE_YET:
                    yield (
                        f"{file}:{number}: error: {module} has no gateway yet. It is a choice that goes to Ben "
                        "first; then name the one place that may import it in scripts/gateways.txt (AGENTS.md, "
                        "Hard rules)."
                    )
                elif where != FREE and not any(str(file).startswith(place) for place in where):
                    yield (
                        f"{file}:{number}: error: {module} is imported outside its place ({' '.join(where)}). "
                        "scripts/gateways.txt says where each module may be imported (AGENTS.md, Hard rules)."
                    )


def main(arguments):
    root = Path(arguments[0]).resolve() if arguments else Path(__file__).resolve().parent.parent
    table = Path(arguments[1]) if len(arguments) > 1 else root / "scripts" / "gateways.txt"
    if not root.is_dir():
        print(f"error: no folder at {root}", file=sys.stderr)
        return 2
    found = list(problems(root, read_table(table, root)))
    for line in found:
        print(line)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
