#!/bin/bash
# Fails when an outside dependency is imported outside its gateway: the places scripts/gateways.txt names for it.
# Also fails on any re-export (`@_exported import`), the gateway's own included: it would hand the dependency to
# every module that imports the gateway.
#
#   check-gateways.sh [ROOT [TABLE]]    ROOT: apex-ios/ (default: this script's parent). TABLE: ROOT/scripts/gateways.txt
#
# Reads every .swift file under ROOT but build output (.build/ anywhere, build/ at the top) and scripts/ (the tools
# and the lint fixtures). It goes by import lines alone, in any spelling a person writes by habit. It cannot see: a
# dependency the table does not list; a dependency's type handed on through a gateway's own public API; a system
# reached without an import (a server, through URLSession); an import hidden behind a comment that opens its line.
# AGENTS.md, "Hard rules", says so.
# Exit: 0 clean, 1 an import out of place, 2 the table cannot be read.
set -u
# A place in the table is a path, never a pattern for the shell to expand.
set -f
root="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
table="${2:-$root/scripts/gateways.txt}"
[ -r "$table" ] || { echo "error: no table of gateways at $table" >&2; exit 2; }

# An import in any spelling: attributes, an access level, one symbol (import struct …), indented, or after another
# statement on its line.
attributes='(@[A-Za-z_]+(\([^)]*\))?[[:space:]]+)*'
start="(^|;)[[:space:]]*${attributes}"
import="${start}((public|package|internal|fileprivate|private)[[:space:]]+)?import[[:space:]]+((struct|class|enum|protocol|typealias|func|let|var)[[:space:]]+)?"
# What may follow the module's name: the line's end, a space, a submodule, another statement, a comment.
after='([[:space:].;/]|$)'

# Every match of a pattern in the sources, as "<path under ROOT>:<line>:<text>".
matches() {
    (cd "$root" && find . -name '*.swift' -not -path '*/.build/*' -not -path './build/*' -not -path './scripts/*' \
        -print0 | xargs -0 grep -nHE "$1" | sed 's|^\./||')
}

failed=0
number=0
while IFS= read -r line || [ -n "$line" ]; do
    number=$((number + 1))
    case "$line" in '' | '#'*) continue ;; esac
    read -r module places <<<"$line"
    # A name the search would read as a pattern would find nothing, and nothing found is a pass.
    case "$module" in *[!A-Za-z0-9_]*)
        echo "error: $table:$number: $module is not a module's name" >&2
        exit 2
        ;;
    esac
    if [ -z "$places" ]; then
        echo "error: $table:$number: $module has no place; write its path prefixes, or - for none yet" >&2
        exit 2
    fi
    while IFS= read -r match; do
        [ -n "$match" ] || continue
        file="${match%%:*}"
        rest="${match#*:}"
        where="$file:${rest%%:*}"
        if [ "$places" = "-" ]; then
            echo "$where: error: $module has no gateway yet. Name the one place that may import it in scripts/gateways.txt (AGENTS.md, Hard rules)."
            failed=1
            continue
        fi
        allowed=0
        for place in $places; do
            case "$file" in "$place"*) allowed=1 ;; esac
        done
        if [ "$allowed" -eq 0 ]; then
            echo "$where: error: $module is imported outside its gateway ($places). The rest of the app reaches it through a protocol or a component of our own (AGENTS.md, Hard rules)."
            failed=1
        fi
    done <<<"$(matches "${import}${module}${after}")"
done <"$table"

while IFS= read -r match; do
    [ -n "$match" ] || continue
    rest="${match#*:}"
    echo "${match%%:*}:${rest%%:*}: error: a re-export hands a dependency to every importer of this module. Import it where it is used."
    failed=1
done <<<"$(matches "${start}@_exported([[:space:]]|\$)")"

exit $failed
