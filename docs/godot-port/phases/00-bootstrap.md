# Phase 00: Bootstrap

**Goal.** The integration branch, the toolchain, an empty but complete Godot project in `godot/` with its test runner,
art copy, export presets, signing key and commands, and a first APK the owner installs: Godot running on his phone.
Nothing of the game is ported yet.

**Needs:** nothing. **Size:** tooling, about 700 new lines. Read `COMMON.md` first; this phase differs from its "Start":
it creates `godot-port` (step A) and builds the tools and the health check instead of running them.

## Inputs

- `docs/godot-port/README.md` (all), `SETUP.md` (all), `godot-CLAUDE.md`, `reference/` (the spike's working files).
- `CLAUDE.md` (root), `DECISIONS.md` (the last entries), `docs/BACKLOG.md` (its sections), `package.json`,
  `package-lock.json`, `.gitignore`, `vite.config.ts` (its `server.watch.ignored`).
- `src/main.ts` (what the entry does), `src/core/app/native.ts`, `android/app/src/main/java/com/zampano/supervillained/MainActivity.java`
  (what the Android shell does: immersive, keep-screen-on, Back, orientation), `branding/app-icon-source.png`.
- `scripts/art/chatgpt_kit.py` (its `BRANCH`), `docs/art-brief/level3/chatgpt/START-HERE.md`.

## Outputs

| Path | What |
|---|---|
| `scripts/godot/setup.sh` | copied from `docs/godot-port/setup.sh` (keep it at most 100 lines of at most 200 bytes: it is also the cloud environment's setup script) |
| `scripts/godot/prepare.sh` | `sync_art.py`, `godot --headless --path godot --import`, then `--check-only` of every `.gd` under `godot/`, tracked or not (`git ls-files --cached --others --exclude-standard -- 'godot/*.gd'`); exit 1 on a parse error |
| `scripts/godot/test.sh` | the unit runner under `timeout`, optional filter |
| `scripts/godot/export.sh` | targets `web` (preset "Web"), `apk` ("Android", debug), `release` ("Android Release", from 17) into `build/` (absolute paths; makes the folders). It sets `GODOT_ANDROID_KEYSTORE_DEBUG_PATH/_USER/_PASSWORD` and `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD` to `$PWD/godot/keystores/port-debug.keystore`, `androiddebugkey`, `android`, and reads the Android SDK path from `~/.config/godot/editor_settings-4.8.tres` (`export/android/android_sdk_path`, written by `setup.sh`) for `apksigner` and `aapt2` |
| `scripts/godot/verify.sh` | prepare, tests, and (from later phases) dump/bake checks and smoke; the gate before a push |
| `scripts/godot/sync_art.py` | copies the shipped art into `godot/art/` (below) |
| `godot/keystores/port-debug.keystore` | made once here and committed: `keytool -genkeypair -keystore godot/keystores/port-debug.keystore -alias androiddebugkey -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=SUPERVILLAINED port debug,O=SUPERVILLAINED,C=IT"`. A debug key with the public password `android`: not a secret (README, D10). If the file already exists, never make another |
| `package.json` | `godot:setup`, `godot:prepare`, `godot:test`, `godot:web`, `godot:apk`, `godot:release`, `godot:verify` |
| `.gitignore` | `godot/.godot/`, `godot/art/`, `build/`, `godot/android/` (a Gradle build template, if ever installed). The `*.gd.uid` files Godot writes next to every script under `godot/src`, `godot/tests` and `godot/tools` are committed (a fresh clone keeps `main.tscn`'s uid references); `godot/art/*.import` stay ignored until phase 18 |
| `vite.config.ts` | `server.watch.ignored` adds `**/godot/**` and `**/build/**` (the harness, the traces, the dumps and the bakes run the Vite dev server over the repository; Godot's import cache must not fill its watchers). A tooling line, no game change |
| `godot/project.godot` | name "SUPERVILLAINED", main scene `res://main.tscn`, the settings of `SETUP.md` section 4 (no autoloads yet), `[importer_defaults]` for textures |
| `godot/export_presets.cfg` | "Web" (no threads, no extensions, `include_filter="*.json"`, `exclude_filter="tests/*, tools/*"`) and "Android" (`com.zampano.supervillained.godot`, name "SV GODOT", arm64-v8a only, immersive, no keystore paths or passwords in the file, no permissions, `version/code=1`, `version/name="port-00"`, launcher icon `res://icon.png`). The preset names are README D10's, exactly |
| `godot/icon.png` | 192 x 192 from `branding/app-icon-source.png` (Pillow, LANCZOS) |
| `godot/main.tscn`, `godot/src/main.gd` | the hello screen (below) |
| `godot/tests/run_tests.gd`, `godot/tests/test_case.gd` | from `reference/`, as they are (the runner searches `res://tests/unit/` recursively; errors fail a test, warnings do not; `expect_errors`) |
| `godot/tests/unit/test_project_settings.gd` | checks the settings that matter (renderer, nearest filter, snap, stretch disabled, `quit_on_go_back` false, both emulation flags false, ETC2/ASTC on, keep screen on) |
| `godot/CLAUDE.md` | from `docs/godot-port/godot-CLAUDE.md` (drop its first comment) |
| `CLAUDE.md` (root) | a short paragraph at the top: the Godot port is under way on the branch `godot-port`; `src/` is the reference and is not edited; Godot work follows `godot/CLAUDE.md`; the plan and the ledger are `docs/godot-port/` (`STATUS.md` first) |
| `scripts/art/chatgpt_kit.py` + `docs/art-brief/level3/chatgpt/*` | `BRANCH = "godot-port"`, the kit's texts made again |
| `DECISIONS.md` | "The port to Godot 4.8 (2026-12-15, the owner)": the decisions D1 to D14 of the README in short, with a pointer to `docs/godot-port/README.md` |
| `docs/BACKLOG.md` | a new section "After the Godot switch-over" (empty list, one line saying what goes there) |

## Steps

**A. Branch.** `git fetch origin claude/gifted-lovelace-ftvgq0`, then
`git ls-remote --exit-code --heads origin godot-port && git fetch origin godot-port` (a fetch naming a branch that does not
exist fails as a whole, so the two are separate). If `origin/godot-port` exists (this phase is being retried), start from it
and read `STATUS.md` for where it stopped; otherwise `git checkout -B <your working branch> origin/claude/gifted-lovelace-ftvgq0`.
Check that `docs/godot-port/STATUS.md` is there (the plan was committed on that branch before this session); if it is not,
stop and tell the owner. Write the commit you started from in `STATUS.md` ("TS reference"). The first push of this phase
creates `godot-port`: `git push origin HEAD:refs/heads/godot-port`.

**B. Toolchain.** `mkdir -p scripts/godot && cp docs/godot-port/setup.sh scripts/godot/setup.sh && bash scripts/godot/setup.sh`.
`godot --headless --version` must print `4.8.stable...`. Then `npm install` (`npx playwright install chromium` if Playwright's
Chromium is missing). No Chromium, glibc or CPU version is recorded or checked (README, D8).

**C. Art copy.** `scripts/godot/sync_art.py` (run with `python3 -I`): a table of sources copied into `godot/art/` keeping
their relative paths:
- `public/sprites/**` to `godot/art/sprites/`, `public/environment-ink/**` and `public/environment-ink-vibrant/**` to
  `godot/art/environment-ink*/`, `public/minigame-art/**` to `godot/art/minigame-art/`;
- `assets/music/*.mp3` (not `originals/`) to `godot/art/music/`, `assets/sounds/*` to `godot/art/sounds/`;
- `assets/starting-page-images/Youve_Been_Supervillained_Logo.png` and `assets/starting-page-images/app/*.webp` to
  `godot/art/title/` (phase 03 adds the frames of the animated WebP).
Only changed files are copied (size and mtime, then content); files gone from the sources are removed from
`godot/art/`; `.import` files are left to Godot; `--check` reports what would change and exits 1 if anything would.
It never writes outside `godot/art/`. Then `npm run godot:prepare` and check `git status` shows no art.

**D. Project.** `project.godot`, `main.tscn`, `icon.png`, the test runner and its first test (Outputs). `godot/src/main.gd`
shows the hello screen: on a black background, "SUPERVILLAINED", "GODOT PORT - PHASE 00", the Godot version, the window
size and the safe area (`DisplayServer.get_display_safe_area()` is in screen coordinates: intersect it with the window's
rectangle), and Zampanò's idle animation from `res://art/sprites/zampano.png` (frames and fps from
`src/core/assets/manifest.ts`: read them, do not guess), drawn at an integer scale with nearest filtering. Text through a
`Label` with `src/core/assets/fonts/PressStart2P.woff2` copied to `godot/art-baked/font/` (antialiasing off, as
`reference/spike_main.gd`); phase 02 replaces it with the pixel font. Back (`NOTIFICATION_WM_GO_BACK_REQUEST`) quits.
With the user argument `--shot=<abs path>` it waits 10 frames, saves the viewport to that PNG and quits
(`reference/spike_main.gd`; skip it headless).

**E. Signing key and commands.** The keystore (Outputs), the scripts and the `package.json` entries. `export.sh apk` names
the file `build/apk/SUPERVILLAINED-godot-debug.apk`; `export.sh web` writes `build/web/index.html`. The `vite.config.ts` line;
`npm run build` and `npm test` still pass.

**F. Exports.** `npm run godot:web`, then serve and load it (`SETUP.md`, "Web export"; `reference/web_shot.cjs`, a CommonJS
file because the repository is an ES module package), look at the PNG. `npm run godot:apk`, then `apksigner verify
--print-certs` and `aapt2 dump badging` (`SETUP.md`, "Android APKs"): the signer is `CN=SUPERVILLAINED port debug`; write its
SHA-256 digest in `STATUS.md` (every later APK must show the same).

**G. Screenshots.** `xvfb-run` as in `SETUP.md` ("Screenshots") with `--resolution 400x860`,
`--log-file "$PWD/build/hello.log"` and `-- --shot="$PWD/docs/screens-godot/phase00-hello.png"`, then the same with
`--resolution 860x400` into `phase00-hello-sideways.png`. Look at both; the log file exists.

**H. Docs.** `godot/CLAUDE.md`, the root `CLAUDE.md` paragraph, the kit's `BRANCH` (`python3 -I scripts/art/chatgpt_kit.py`
then `--check`), `DECISIONS.md`, `docs/BACKLOG.md` (Outputs).

**I. Environment.** `SETUP.md`, section 3: `get_environment`, then propose the environment whose setup script is the text of
`scripts/godot/setup.sh` itself (run it once more from the folder above the checkout first: it must pass there). Record the
outcome in `STATUS.md`.

**J. End** (`COMMON.md`, "End"): `STATUS.md` (phase 00 done, current phase 01, the Godot version, the key's digest, the environment,
the owner's phone if known), `FILES.md` (`src/main.ts`: `in progress (stub, 00)`), commit, push both branches (creating
`godot-port`), send.

## Acceptance checks

| Command | Must give |
|---|---|
| `godot --headless --version` | `4.8.stable.official...` |
| `npm run godot:prepare` | exit 0, no `PARSE ERROR`; `godot/art/` filled; `git status --short godot/art` empty |
| `python3 -I scripts/godot/sync_art.py --check` | exit 0 right after a sync |
| `npm run godot:test` | `N tests, 0 failures`, exit 0 (N at least the settings test's methods) |
| `npm run godot:web` + the web shot | exit 0; `index.html`, `index.wasm`, `index.pck`; the PNG shows the hello screen; no console errors or failed requests |
| `npm run godot:apk`, `apksigner verify --print-certs`, `aapt2 dump badging` | exit 0; `Verifies`; signer `CN=SUPERVILLAINED port debug` with the digest in `STATUS.md`; `package: name='com.zampano.supervillained.godot'`, `minSdkVersion:'24'`, `targetSdkVersion:'36'`, `native-code: 'arm64-v8a'` |
| the two Xvfb screenshots | 400 x 860 and 860 x 400 windows; the PNGs exist, crisp text, the dog drawn; `build/hello.log` written |
| `git ls-files godot \| grep -c '\.gd\.uid$'` | at least the number of `.gd` files |
| `python3 -I scripts/art/chatgpt_kit.py --check` | passes |
| `npm test` and `npm run build` | pass (the TS game is unchanged) |
| `git ls-files godot/art build \| wc -l` | 0 |

## Send the owner

- `build/apk/SUPERVILLAINED-godot-debug.apk` (attach) and `docs/screens-godot/phase00-hello.png` (render).
- What to try: install it (it is a separate app, "SV GODOT"; the current game stays); it opens full screen with no
  status or navigation bar; Zampanò's idle animation plays; the text is sharp; the screen does not dim after a minute;
  turning the phone keeps it upright; Back closes it. Ask for the phone's model and Android version (for `STATUS.md`).
  Every later Godot APK is signed with the same key, so it installs over this one.
- That from the next session on he should pick the environment `supervillained-vg1-mod1` if he approved it, and that
  art deliveries now go to the branch `godot-port` (the kit says so).
- The next prompt: phase 01.
