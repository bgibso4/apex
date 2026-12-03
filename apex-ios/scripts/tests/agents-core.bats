#!/usr/bin/env bats

# AGENTS.md is the core every session loads: it stays small, and every area file under docs/areas/ is reachable
# from its table "Before you touch X, read Y" (AGENTS.md, "Hard rules").
ROOT="$BATS_TEST_DIRNAME/../.."

@test "the core AGENTS.md stays under 25 KB" {
  size=$(wc -c <"$ROOT/AGENTS.md")
  echo "AGENTS.md is $size bytes; move an area's rules to its file under docs/areas/"
  [ "$size" -lt 25600 ]
}

@test "every area file has its row in the core's table" {
  for f in "$ROOT"/docs/areas/*.md; do
    name="docs/areas/$(basename "$f")"
    grep -q "^| .* | \`$name\` |" "$ROOT/AGENTS.md" || { echo "no row for $name"; return 1; }
  done
}
