#!/usr/bin/env bash
# npm run godot:verify: the gate before every push (docs/godot-port/README.md, section 5). The typecheck of the
# port's TS tools (scripts/godot/tsconfig.json, 01), prepare (the art, the import, the parse of every .gd, tracked
# or not), the unit tests, then the checks later phases add, each
# run as soon as the phase that makes it has made it, by the name its phase file gives: npm run godot:dump:check
# (01), godot:bake:check (02), godot:sounds:check (03: the synthesized sounds, godot/tools/bake_sounds.gd), python3 -I
# scripts/godot/edition_filter.py --check (06), npm run godot:tools-data -- --check (16), python3 -I
# scripts/godot/app_version.py --check and npm run godot:licenses -- --check (17), npm run godot:smoke (02 on:
# every group of godot/src/automation/smoke.gd's GROUPS in one run, then the edition's; 07 adds the group story-ui, the
# story's sub-level smoke and autopilot proven on DEBUG > STORY UI's sub-level; 15: every sub-level first, in a run of
# its own, as the TS's `npm run smoke` plays them before its groups).
# Exit 1 on the first failure.
set -euo pipefail
cd "$(dirname "$0")/../.."
step() { printf '\n== verify: %s\n' "$*"; }
has_script() { node -e "process.exit(require('./package.json').scripts?.['$1'] ? 0 : 1)"; }

step "nothing generated is tracked (godot/art, godot/.godot, build)"
TRACKED=$(git ls-files godot/art godot/.godot build | wc -l)
[ "$TRACKED" = 0 ] || { git ls-files godot/art godot/.godot build | head; echo "verify: generated files are tracked"; exit 1; }

if [ -f scripts/godot/tsconfig.json ]; then step "typecheck of the port's TS tools (scripts/godot)"; npx tsc -p scripts/godot; fi
step "prepare"; bash scripts/godot/prepare.sh
step "unit tests"; bash scripts/godot/test.sh
for check in godot:dump:check godot:bake:check godot:sounds:check; do
  if has_script "$check"; then step "$check"; npm run --silent "$check"; fi
done
if [ -f scripts/godot/edition_filter.py ]; then step "edition filter"; python3 -I scripts/godot/edition_filter.py --check; fi
if has_script godot:tools-data; then step "godot:tools-data -- --check"; npm run --silent godot:tools-data -- --check; fi
if [ -f scripts/godot/app_version.py ]; then step "the apps' version"; python3 -I scripts/godot/app_version.py --check; fi
if has_script godot:licenses; then step "godot:licenses -- --check"; npm run --silent godot:licenses -- --check; fi
if has_script godot:smoke; then step "godot:smoke"; npm run --silent godot:smoke; fi
printf '\nverify: green\n'
