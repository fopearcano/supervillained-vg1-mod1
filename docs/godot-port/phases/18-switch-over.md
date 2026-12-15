# Phase 18: Switch-over

**Goal.** Godot becomes the game. The art moves into the Godot project for good, the apps take their real names and ids,
the commands keep their familiar names but run Godot, the project instructions and documents describe the Godot game,
the public Green Zone page serves the Godot build, and the TypeScript game is tagged and removed from the branch (it
stays in git's history and under the tag).

**Needs:** 17 and the owner's go (pasting this prompt is the go). **Size:** moves, deletions, documents, full checks.

## Inputs

- `docs/godot-port/README.md` sections 2, 7, 11 and 12; `STATUS.md` (open issues and deviations: none may be blocking);
  the root `CLAUDE.md`, `README.md`, `ASSETS.md`, `DECISIONS.md`, `docs/BACKLOG.md`, `BLUEPRINT.md`,
  `docs/SCRIPT-CONTRACT.md`, `docs/godot-port/AUTOMATION.md`, `godot/CLAUDE.md`; `package.json`; the workflows;
  every tool that names `public/` or `assets/` paths (`grep -rn "public/\|assets/" scripts/`).

## Outputs (summary)

- `godot/art/` committed (with its `.import` files): `git mv` of `public/sprites`, `public/environment-ink`,
  `public/environment-ink-vibrant`, `public/minigame-art`, the shipped `assets/music/*.mp3`, `assets/sounds/*`, the title
  logo and the title's frames; the sources that are not shipped (music `originals/`, reference images, the title WebP) moved
  to `art-archive/` with a line in its README; `godot/art/` taken out of `.gitignore`; `sync_art.py` removed.
- Every tool's paths updated (`import_brief.py`, `chatgpt_kit.py`, `brief_overview.py`, `recolor_environment_atlases.py`,
  `pack_cast_atlas.py`, `scripts/venice/plan.py`, `scripts/city/*`, `scripts/tiled/art.ts`, `scripts/floors/*`,
  `gen-android-assets.mjs`) and each run once.
- Export presets: `com.zampano.supervillained` ("SUPERVILLAINED") and `com.zampano.supervillained.greenzone`
  ("SV GREEN ZONE TEST"), the names the Capacitor apps had; version codes above every APK sent before; still signed with
  the port key (`godot/keystores/port-debug.keystore`), which is not the key of the Capacitor builds, so Android will not
  install them over the old apps (README, section 11).
- Removed (after the tag): `src/`, `index.html`, `vite.config.ts` (a small `vitest.config.ts` takes over its test settings if
  `npm run test:tools` needs one), `capacitor.config.ts`, `android/`, `ios/`, the TS game's
  tests (the tool tests stay), the TS-game drivers (`scripts/harness.mjs`, `lock.mjs`, `lockCaptures.mjs`, `playtest.mjs`,
  `story-smoke.mjs`, `screenshot.mjs`, `capture_environment_screens.mjs`, `captureExitLandmarks.mjs`, `greenzone-smoke.mjs`,
  `renderGateArt.mjs`, `scripts/godot/ts_trace.mjs`, `scripts/godot/bake_art.mjs`, `scripts/godot/dump/`,
  `scripts/godot/gen_config.ts` with `config_quotients.json` and `godot/tools/config_readback.gd`, `scripts/godot/chapter_strings.mjs`, `scripts/godot/vitest.dump.config.ts`), `docs/screens/` and `docs/baselines/` (the TS ones; the Godot ones move into their places);
  the legacy code-art generators (`paint_*.py`, `draw_world_art.py`, `export_gate_art.py`) moved to `art-archive/tools/`.
  `godot/src/config/config.gd` is edited by hand from now on; the fixtures stay as frozen goldens: a deliberate change
  re-records the fixtures it touches with a Godot-side recorder (`godot/tools/record_config.gd` for the config lock, written
  here; others as the need comes), named in the commit and in `DECISIONS.md`.
- `package.json`: no `pixi.js` or `@capacitor/*`; `vite` stays (the Tiled and floors tools load their TS with its
  `runnerImport`), with `vitest`, `playwright` and `typescript`. The commands renamed: `test` (Godot unit tests),
  `test:tools` (Vitest for the tools), `build` (the web export), `smoke`, `playtest`, `screens`, `lock`, `android:apk`,
  `android:release`, the `:greenzone` variants, `tiled:*`, `floors`, `setup`, `prepare`, `verify`; and the old ones
  without a twin: `dev` becomes `play` (the game in a window, on a computer with a display), `dev:greenzone`
  `play:greenzone`, `preview` `web:serve` (`build/web` served with real 404s), `android:install` an `adb install -r` of
  `build/apk/`; `android:open`, `ios:sync` and `ios:open` are dropped (no Android Studio or Xcode project in the
  repository; iOS is exported on GitHub's Mac).
- `.github/workflows/pages-greenzone.yml` (the same file, so it stays in the Actions list): it runs
  `scripts/godot/pages.sh` (phase 17) and deploys; triggers `workflow_dispatch` and pushes to `godot-port` that touch
  `godot/`. Pages deploys only from the branches its `github-pages` environment allows (usually the default branch): the
  owner allows `godot-port` (Settings > Environments > github-pages > Deployment branches) or makes it the default branch,
  as asked in phase 17; until then the deploy step fails and the session says so. The old file on
  `claude/relaxed-wright-e0mdk7` stays as it is until that branch gets the Godot game. `ios.yml` as phase 17 left it
  (`workflow_dispatch` only).
- Documents: the root `CLAUDE.md` rewritten for the Godot game (from `godot/CLAUDE.md`, the root's game rules and "Common
  changes" in Godot terms; `godot/CLAUDE.md` reduced to a pointer or removed); `README.md`; `ASSETS.md` (how art comes into
  Godot); `docs/SCRIPT-CONTRACT.md` replaced by `docs/AUTOMATION.md` (from `docs/godot-port/AUTOMATION.md`); `BLUEPRINT.md`
  moved to `docs/history/` with a first line saying it describes the TypeScript game; `DECISIONS.md` entry "Godot is the game";
  `docs/BACKLOG.md` "After the Godot switch-over" becomes the work list; `docs/godot-port/README.md` and `STATUS.md` marked
  done and kept as the record; `docs/godot-port/PROMPTS.md`'s "Art delivery" prompt rewritten for the renamed commands
  (its "After the switch-over" version).

## Steps

**A. Check the ground.** `STATUS.md` has no blocking issue; `npm run godot:verify`, `npm run godot:lock -- check`, the whole
smoke and both playtests pass on `godot-port` as it is. If not, stop and report.

**B. Tag.** `git tag web-ts-final` on that commit, `git push origin web-ts-final` (permission given in the prompt).

**C. Art.** The moves; `.gitignore`; `npm run godot:prepare` (no sync now); the `.import` files committed; every tool's
paths; run each tool's check (`chatgpt_kit.py --check`, the importer's `--self-test`, the planners' `--check`, `tiled`
round trip, `floors`).

**D. Remove the TS game** (Outputs), then `package.json` and its lock file (`npm install` to refresh it), the commands.

**E. Ids and workflows.** Presets with the real ids and names; the Pages workflow.

**F. Documents** (Outputs).

**G. Everything again.** `npm run verify`, `npm run lock -- check`, `npm run smoke`, both playtests against
`docs/baselines/` (now the Godot ones), `npm run screens`, `npm run test:tools`, the web smoke, the release APKs of both
apps, the iOS export in the container.

**H. End.** `COMMON.md`, "End": `STATUS.md` says the port is done; push.

## Acceptance checks

| Command | Must give |
|---|---|
| `git ls-remote --tags origin web-ts-final` | the tag on the last commit with the TS game |
| `git ls-files src android ios index.html vite.config.ts \| wc -l` | 0 |
| `git ls-files godot/art \| wc -l` | the art and its `.import` files |
| `npm run verify`, `npm run lock -- check`, `npm run smoke`, `npm run test:tools` | pass |
| `grep -rnE "from '(\.\./)+src/\|runnerImport\(['\"]/src/\|import\('/src/" scripts tests` | nothing |
| `npm run tiled:export` then `npm run tiled:import -- tiled-export --dry-run`; `npm run floors` | "no change"; no change |
| `npm run playtest` (both policies) against `docs/baselines/` | equal |
| `npm run android:release`, `android:release:greenzone`, `aapt2 dump badging` | `com.zampano.supervillained` and `com.zampano.supervillained.greenzone`, the old names |
| `grep -rniE "pixi\|capacitor" --include=*.md --include=*.json --include=*.mjs --include=*.py . \| grep -v art-archive \| grep -v docs/history \| grep -v docs/godot-port` | only historical mentions in `DECISIONS.md` |

## Send the owner

- The release APKs with the real ids (attach). Tell him plainly: these replace the old apps, but Android will not install
  them over the old ones (those were signed with another key): uninstall the old app first, and **its saved progress is
  lost** (the Godot game cannot read the old app's saves either way). The "SV GODOT" test apps can be uninstalled.
- The one-time GitHub steps, if he wants them: make `godot-port` the default branch (Settings > General > Default branch) or
  ask a session to open a pull request into `claude/relaxed-wright-e0mdk7`; run the Pages workflow once by hand; the iOS
  build by hand as before.
- That from now on a session works on the Godot game with the familiar commands (`npm run smoke`, `npm run playtest`,
  `npm run android:release`...), and the art workflow is unchanged.
