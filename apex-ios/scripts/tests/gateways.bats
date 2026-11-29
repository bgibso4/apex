#!/usr/bin/env bats

# Tests for scripts/check-gateways.sh: an outside dependency is imported only where scripts/gateways.txt says.
# Each test builds a small tree of its own. Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing
# `[[ ]]` that is not a test's last command does not fail the test.
APEX_IOS="$BATS_TEST_DIRNAME/../.."
CHECK="$APEX_IOS/scripts/check-gateways.sh"

setup() {
  TREE="$(mktemp -d)"
  mkdir -p "$TREE/App" "$TREE/Packages/ApexKit/Sources/Store" "$TREE/Packages/ApexKit/Sources/ScreenModels" \
    "$TREE/Packages/ApexKit/Tests/StoreTests" "$TREE/UITests"
  TABLE="$TREE/gateways.txt"
  printf '# a comment\n\nGRDB Packages/ApexKit/Sources/Store/ Packages/ApexKit/Tests/StoreTests/\nCharts -\n' >"$TABLE"
}

teardown() {
  rm -rf "$TREE"
}

# Writes one Swift file into the tree: put <path> <line> ...
put() {
  local file="$TREE/$1"
  shift
  printf '%s\n' "$@" >"$file"
}

@test "a dependency imported in its own places passes" {
  put Packages/ApexKit/Sources/Store/Store.swift "import Foundation" "import GRDB"
  put Packages/ApexKit/Tests/StoreTests/StoreTests.swift "import GRDB" "import Testing"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a dependency imported anywhere else fails, naming the file, the line and its places" {
  put Packages/ApexKit/Sources/ScreenModels/ProgramsModel.swift "import Foundation" "import GRDB"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Packages/ApexKit/Sources/ScreenModels/ProgramsModel.swift:2: error: GRDB is imported outside its gateway"* ]] || false
  [[ "$output" == *"Packages/ApexKit/Sources/Store/"* ]] || false
}

@test "the app and the simulator tests are checked too" {
  put App/ApexApp.swift "import GRDB"
  put UITests/AppJourneyTests.swift "import GRDB"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"App/ApexApp.swift:1: error: GRDB"* ]] || false
  [[ "$output" == *"UITests/AppJourneyTests.swift:1: error: GRDB"* ]] || false
}

@test "every spelling of an import is caught" {
  put Packages/ApexKit/Sources/ScreenModels/A.swift "@preconcurrency import GRDB"
  put Packages/ApexKit/Sources/ScreenModels/B.swift "    public import GRDB"
  put Packages/ApexKit/Sources/ScreenModels/C.swift "import struct GRDB.DatabaseQueue"
  put Packages/ApexKit/Sources/ScreenModels/D.swift "@testable import GRDB"
  put Packages/ApexKit/Sources/ScreenModels/E.swift "import GRDB.Something // why"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  for file in A B C D E; do
    [[ "$output" == *"ScreenModels/$file.swift:1: error: GRDB"* ]] || false
  done
}

@test "an import that shares its line is caught" {
  put Packages/ApexKit/Sources/ScreenModels/A.swift "import Foundation; import GRDB"
  put Packages/ApexKit/Sources/ScreenModels/B.swift "import GRDB;"
  put Packages/ApexKit/Sources/ScreenModels/C.swift "import GRDB// why"
  put Packages/ApexKit/Sources/ScreenModels/D.swift "import GRDB/* why */"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  for file in A B C D; do
    [[ "$output" == *"ScreenModels/$file.swift:1: error: GRDB"* ]] || false
  done
}

@test "a source folder named build is read like any other" {
  mkdir -p "$TREE/Packages/ApexKit/Sources/ScreenModels/build"
  put Packages/ApexKit/Sources/ScreenModels/build/A.swift "import GRDB"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"ScreenModels/build/A.swift:1: error: GRDB"* ]] || false
}

@test "build output is not read: the package checkouts import what they like" {
  mkdir -p "$TREE/.build/DerivedData/SourcePackages/checkouts/X" "$TREE/build/compare" \
    "$TREE/Packages/ApexKit/.build/x"
  put .build/DerivedData/SourcePackages/checkouts/X/A.swift "import GRDB"
  put build/compare/A.swift "import GRDB"
  put Packages/ApexKit/.build/x/A.swift "import GRDB"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 0 ]
}

@test "a name that only starts like the dependency, a comment and a word in a string are not imports" {
  put Packages/ApexKit/Sources/ScreenModels/A.swift "import GRDBQuery" "// import GRDB" 'let text = "import GRDB"' \
    "#if canImport(GRDB)" "#endif"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 0 ]
}

@test "a dependency with no place yet fails wherever it is imported" {
  put Packages/ApexKit/Sources/Store/Store.swift "import Charts"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Store/Store.swift:1: error: Charts has no gateway yet"* ]] || false
}

@test "a re-export fails anywhere, the gateway itself included: it would hand the dependency to every importer" {
  put Packages/ApexKit/Sources/Store/Store.swift "@_exported import GRDB"
  put Packages/ApexKit/Sources/ScreenModels/A.swift "@_exported import Foundation"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Store/Store.swift:1: error: a re-export"* ]] || false
  [[ "$output" == *"ScreenModels/A.swift:1: error: a re-export"* ]] || false
}

@test "a re-export whose import is on the next line fails too" {
  put Packages/ApexKit/Sources/Store/Store.swift "@_exported" "import GRDB"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Store/Store.swift:1: error: a re-export"* ]] || false
}

@test "a module name the search cannot read stops the check: it never passes for want of looking" {
  printf 'GRDB( -\n' >"$TABLE"
  put Packages/ApexKit/Sources/Store/Store.swift "import Foundation"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 2 ]
}

@test "a place is a path, never a pattern" {
  printf 'GRDB *\n' >"$TABLE"
  put Packages/ApexKit/Sources/ScreenModels/A.swift "import GRDB"
  cd "$TREE"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 1 ]
}

@test "a line of the table with no place stops the check" {
  printf 'GRDB\n' >"$TABLE"
  run "$CHECK" "$TREE" "$TABLE"
  [ "$status" -eq 2 ]
  [[ "$output" == *"gateways.txt:1"* ]] || false
}

@test "the app's own sources pass, and the table names GRDB's two places" {
  run "$CHECK"
  [ "$status" -eq 0 ]
  run grep -E '^GRDB Packages/ApexKit/Sources/Store/ Packages/ApexKit/Tests/StoreTests/$' "$APEX_IOS/scripts/gateways.txt"
  [ "$status" -eq 0 ]
}

@test "make lint runs the check" {
  run make -n -C "$APEX_IOS" lint
  [ "$status" -eq 0 ]
  [[ "$output" == *"scripts/check-gateways.sh"* ]] || false
}
