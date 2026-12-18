#!/usr/bin/env bash
# npm run verify: the gate before every push. In order: nothing generated is tracked; the typecheck and the tests of
# the tools (npm run typecheck, npm run test:tools: the TypeScript and Python tools that read and write the game's data);
# prepare (Godot's import and the parse of every .gd, tracked or not); the unit tests (npm test); the baked sounds
# (npm run sounds:check); the edition's filter (python3 -I scripts/godot/edition_filter.py --check); the tools' data
# (npm run tools-data -- --check); the apps' version (python3 -I scripts/godot/app_version.py --check); the licences
# (npm run licenses -- --check); the config golden's recorder (npm run record-config -- --check); the smoke (npm run smoke: every sub-level, every group, then the edition's).
# Until the switch-over (port phase 18) it also checked the fixtures, config.gd and the baked placeholders against the
# TypeScript game (godot:dump:check, godot:bake:check): those files are frozen goldens since (DECISIONS.md, "Godot is
# the game"). Exit 1 on the first failure.
set -euo pipefail
cd "$(dirname "$0")/../.."
step() { printf '\n== verify: %s\n' "$*"; }

step "nothing generated is tracked (godot/.godot, build)"
TRACKED=$(git ls-files godot/.godot build | wc -l)
[ "$TRACKED" = 0 ] || { git ls-files godot/.godot build | head; echo "verify: generated files are tracked"; exit 1; }

step "typecheck of the tools"; npx tsc --noEmit
step "the tools' tests"; npx vitest run
step "prepare"; bash scripts/godot/prepare.sh
step "unit tests"; bash scripts/godot/test.sh
step "sounds:check"; npm run --silent sounds:check
step "edition filter"; python3 -I scripts/godot/edition_filter.py --check
step "tools-data -- --check"; npm run --silent tools-data -- --check
step "the apps' version"; python3 -I scripts/godot/app_version.py --check
step "record-config -- --check"; npm run --silent record-config -- --check
step "licenses -- --check"; npm run --silent licenses -- --check
step "smoke"; npm run --silent smoke
printf '\nverify: green\n'
