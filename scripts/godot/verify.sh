#!/usr/bin/env bash
# npm run godot:verify: the gate before every push (docs/godot-port/README.md, section 5). Prepare (the art,
# the import, the parse of every .gd, tracked or not), the unit tests, then the checks later phases add, each
# run as soon as its npm script exists: the dump and bake checks (01, 02), the edition filter (06), the tools
# data (16), the smoke (02 on). Exit 1 on the first failure.
set -euo pipefail
cd "$(dirname "$0")/../.."
step() { printf '\n== verify: %s\n' "$*"; }
has_script() { node -e "process.exit(require('./package.json').scripts?.['$1'] ? 0 : 1)"; }

step "nothing generated is tracked (godot/art, godot/.godot, build)"
TRACKED=$(git ls-files godot/art godot/.godot build | wc -l)
[ "$TRACKED" = 0 ] || { git ls-files godot/art godot/.godot build | head; echo "verify: generated files are tracked"; exit 1; }

step "prepare"; bash scripts/godot/prepare.sh
step "unit tests"; bash scripts/godot/test.sh
for check in godot:dump:check godot:bake:check godot:edition:check godot:tools-data:check godot:smoke; do
  if has_script "$check"; then step "$check"; npm run --silent "$check"; fi
done
printf '\nverify: green\n'
