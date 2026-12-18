# Godot toolchain in a cloud container

> Since the switch-over (port phase 18, 2026-12-18) the commands below are run without their `godot:` prefix
> (`npm run setup`, `npm run prepare`, `npm test`, `npm run verify`, `npm run android:apk`...; the root `CLAUDE.md`).
> The toolchain is the same; `scripts/godot/setup.sh` is still the cloud environment's setup script.

Everything here was run on 2026-12-15 in a Claude Code cloud container (Ubuntu 24.04.5, 4 CPUs, 15 GB RAM, no GPU,
downloads at about 25 MB/s) with Godot 4.8-stable: unit tests, a fast fixed-step loop, screenshots under Xvfb,
the Web export loaded in Playwright Chromium, Android debug and release APKs. The commands below are the ones
that worked; the gotchas in section 6 each broke something during that spike or its review. What is not proven yet is
listed at the end of section 5.

## 1. What `setup.sh` installs

`docs/godot-port/setup.sh` (100 lines since phase 03, idempotent, no secrets). Phase 00 copies it to `scripts/godot/setup.sh`,
which is the one to run and to change from then on (`npm run godot:setup`). Keep it at most 100 lines of at most
200 bytes: a cloud environment's setup script has that limit.

| Step | What | Where | Download / disk |
|---|---|---|---|
| 1 | apt: curl, unzip, Xvfb, xauth, Mesa GL (llvmpipe), lavapipe, the X11 libraries Godot loads, OpenJDK 17, ffmpeg (phase 03: `godot/tools/bake_sounds.gd` decodes the bark with it); pip: Pillow when missing (phase 03: `scripts/godot/sync_art.py` makes the title's frames with it) | system | up to 150 MB / 360 MB (some may already be in the image) |
| 2 | Godot 4.8-stable, standard build, SHA-512 checked | `/opt/godot/godot`, `/usr/local/bin/godot` | 64 MB / 133 MB |
| 3 | export templates: Web (both variants), Android, iOS (phase 17: `templates/ios.zip`, 196 MB), Linux x86_64 only, SHA-512 checked | `~/.local/share/godot/export_templates/4.8.stable/` | **1.35 GB** (deleted after) / 829 MB |
| 4 | Android SDK: cmdline-tools (SHA-1 checked), licences, `platform-tools`, `platforms;android-36`, `build-tools;36.1.0` (Godot 4.8 checks for 36.1.0) | `$ANDROID_HOME`, else `/root/android-sdk` if it exists, else `/opt/android-sdk` (a fresh container has neither of the first two: the plan's container got `/root/android-sdk` from an earlier session) | 312 MB / 484 MB |
| 5 | a fallback debug keystore for the editor settings only. The APKs are signed with the committed `godot/keystores/port-debug.keystore`, which `scripts/godot/export.sh` passes to Godot (README, D10); a container image has no Android key of its own | `~/.local/share/godot/keystores/debug.keystore` | — |
| 6 | Godot's editor settings for headless exports: SDK path (which `export.sh` reads back for `apksigner` and `aapt2`), JDK 17 path, the fallback keystore | `~/.config/godot/editor_settings-4.8.tres` | — |
| 7 | optional: `--import` of a project given as the argument | — | — |

About 1.8 GB downloaded and 2 to 3 minutes on a fresh container; 0 s when everything is there. Variables:
`GODOT_VER` (default 4.8), `SV_DL` (download cache, default `/tmp/godot-setup-dl`), `ANDROID_HOME`. Phase 17 added the
iOS template (`templates/ios.zip`) to step 3 and to its "templates present" test (a container whose templates lack it
downloads the archive again, 21 s here); the second run installs nothing (0.2 s). Run from the repository (as `npm run godot:setup` does) it fails on an
error; run from anywhere else (the cloud environment runs it from the folder above the checkout) it logs the failure and
exits 0, so it never stops a session from starting. Both were tried after the review.

## 2. Preparing a fresh clone

```bash
npm install                       # the TS tools: Vite + Playwright (dumps, traces, bakes, web smoke), Vitest
npm run godot:setup               # bash scripts/godot/setup.sh
npm run godot:prepare             # bash scripts/godot/prepare.sh: sync_art.py, --import, parse check of every .gd
npm run godot:verify              # the gate: parse, tests, dump/bake checks, the smoke that exists
```

Playwright's Chromium is in the image (`PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers`, the revision the repository's
Playwright wants); if a session lacks it, `npx playwright install chromium`. The dumps, traces and bakes run the TS game
in it; its version is not pinned (README, D8).
`prepare` is needed after every fresh clone (the `.godot/` cache and `godot/art/` are not in git), after adding,
renaming or deleting a script with a `class_name`, and after new art.

## 3. Saving the toolchain as the cloud environment's setup script

Done once, by the phase 00 session, after `bash scripts/godot/setup.sh` has worked in it. The owner approves or
declines a card; nothing changes without that. Either way the port works: every prompt runs
`npm run godot:setup`, which installs what is missing.

1. Call `get_environment`. When the plan was written the sessions ran in **Default** (unrestricted network, no setup
   script), which serves all the owner's repositories, so a repository's setup script does not go there.
2. Run `scripts/godot/setup.sh` once more from the folder that holds the checkout (the parent of the repository), as
   the environment will, and see it pass. Run from there it never fails a session: if a step fails it logs
   "failed: the session runs npm run godot:setup" and exits 0 (run from the repository, as `npm run godot:setup`
   does, it fails loudly).
3. Say in one sentence what is proposed and why ("A personal environment for this repository whose setup script
   installs the Godot toolchain at the start of every session, so the port sessions do not spend 3 minutes on
   it."), then call `create_environment` with:
   - `name`: `supervillained-vg1-mod1` (if taken: `supervillained-godot`); `scope`: `personal`;
     `repositories`: `["fopearcano/supervillained-vg1-mod1"]`;
   - `setup_script`: the text of `scripts/godot/setup.sh` itself, as committed (99 lines of at most 200 bytes, which is
     why the script keeps to that size). The approval card then shows exactly what runs, and the session has run it;
   - `allowed_hosts`: `github.com`, `objects.githubusercontent.com`, `release-assets.githubusercontent.com`,
     `raw.githubusercontent.com`, `godotengine.org`, `downloads.godotengine.org`, `docs.godotengine.org` (the sessions
     read Godot's documentation), `dl.google.com`, `dl-ssl.google.com`, `maven.google.com`, `repo.maven.apache.org`,
     `repo1.maven.org`, `services.gradle.org`, `plugins.gradle.org`, `cdn.playwright.dev` and
     `playwright.download.prss.microsoft.com` (Playwright's Chromium, should an image lack it);
     `allow_package_managers`: true (npm, PyPI, apt); `allow_mcp_servers`: true;
   - `switch_session`: `none` (this session keeps its network).
   The new environment has a limited network where Default had none: a later session that is refused a host it needs
   asks for it then (`update_environment`), with the evidence.
4. If the session already runs in an environment saved for this repository and `editable_by_you` is true, propose
   `update_environment` with that setup script instead (`script_change`: "adds a setup script").
5. **When `setup.sh` changes later** (phase 17 added the iOS template), the session that changes it proposes the new text
   with `update_environment` (`script_change`: "replaces the existing setup script"); until the owner approves, the
   environment runs the old one and `npm run godot:setup` installs the rest.
6. If the owner declines or the call is refused, do not ask again; write it in `STATUS.md`.
7. Tell the owner in the report: from the next session on, pick the environment `supervillained-vg1-mod1` when the
   app asks which environment to use.

## 4. The project settings that matter (`godot/project.godot`)

| Setting | Value | Why |
|---|---|---|
| `rendering/renderer/rendering_method` (+ `.mobile`) | `gl_compatibility` | the only web renderer; D3 |
| `rendering/textures/vram_compression/import_etc2_astc` | `true` | the Android and iOS exports refuse to run without it |
| `rendering/textures/canvas_textures/default_texture_filter` | `0` (Nearest) | pixel art |
| `rendering/2d/snap/snap_2d_transforms_to_pixel`, `snap_2d_vertices_to_pixel` | `true` | crisp pixels |
| `display/window/stretch/mode` | `disabled` | the game scales its own `SubViewport` (D6); screenshots read the `SubViewport` |
| `display/window/handheld/orientation` | portrait | LANDSCAPE turns it at run time |
| `display/window/energy_saving/keep_screen_on` | `true` | as `FLAG_KEEP_SCREEN_ON` today |
| `application/config/quit_on_go_back` | `false` | Back goes to the scenes' `back()` |
| `input_devices/pointing/emulate_touch_from_mouse`, `emulate_mouse_from_touch` | `false` | the input layer reads touches and the mouse itself; otherwise every touch arrives twice |
| `application/config/icon` | `res://icon.png` (from `branding/app-icon-source.png`) | exports print an error without it |
| `debug/gdscript/warnings/untyped_declaration`, `integer_division`, `shadowed_global_identifier` | `2` (error) | typed GDScript; JS never divides integers |
| `[importer_defaults]` `texture` | lossless, no mipmaps, no VRAM compression, `process/fix_alpha_border=false` | `godot/art/` is not in git, so its `.import` files must come out the same everywhere |
| `audio/general/default_playback_type.web` | Sample (default) | low latency on the web; the synth is baked to WAV, so no procedural audio is needed. Sample mode has no audio effects: phase 10 checks the band's loop there and may choose Stream for the web (a `DECISIONS.md` entry) |
| `autoload` | `Game` (`res://src/core/app/game.gd`), `Sv` (`res://src/automation/sv.gd`) | the services and the automation bridge |

`godot/tests/unit/test_project_settings.gd` (phase 00) checks these settings (the autoloads from phase 02).

## 5. Verified commands

Run from the repository root; Godot resolves relative paths against the project folder, so give outputs as
absolute paths (`"$PWD/build/..."`). Always wrap Godot in `timeout`.

### Import and parse

```bash
timeout 900 godot --headless --path godot --import 2>&1 | tail -20      # exits 0 even with broken scripts: read the log
for f in $(cd godot && git ls-files --cached --others --exclude-standard -- '*.gd'); do   # new, uncommitted files too
  timeout 60 godot --headless --path godot --check-only -s "res://$f" >/dev/null 2>&1 || echo "PARSE ERROR $f"
done
```

Import: 6 s for a small project, 10 s with 132 sprite sheets. `--check-only` exits 1 on a parse error; it takes about
0.3 s a file (2 minutes at 400 files: parse in parallel, `xargs -P 4`, if it gets slow). A new script is untracked until
`git add`, so the list must include untracked files, or a parse error can be committed while the gate is green.

### Unit tests (the runner of `reference/run_tests.gd`)

```bash
timeout 300 godot --headless --path godot -s res://tests/run_tests.gd             # every test; exit 0 or 1
timeout 300 godot --headless --path godot -s res://tests/run_tests.gd -- rng      # files whose name contains "rng"
```

0.16 s for four tests; a deliberate failure exits 1; an out-of-bounds index inside a test is caught by the Logger.
Without the import first it prints "failed to load (parse error? run godot --headless --path godot --import first)" and
exits 1. The revised runner (2026-12-15, after the review) fails a test on errors only (`push_error`, engine and script
errors), prints warnings, and has `expect_errors(n, fn)` for a TS `toThrow`; checked on seven cases.

### The game headless (automation, playtests)

```bash
timeout 1800 godot --headless --path godot --fixed-fps 60 --disable-vsync --quit-after 2000000 \
  --log-file "$PWD/build/playtest.log" -- --runner=playtest --from=3.1 --to=3.4 --seed=1 --out="$PWD/build/PLAYTEST.md"
```

`--fixed-fps 60` turns off real-time sync (one tick per frame, delta exactly 1/60, as fast as the CPU goes: 480,000
empty ticks per second). The game reads its options from `OS.get_cmdline_user_args()` and ends with
`get_tree().quit(code)`. `--quit-after` and `timeout` are the safety nets.

### Screenshots (Xvfb, OpenGL 3)

```bash
timeout 180 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path godot --rendering-driver opengl3 \
  --audio-driver Dummy --fixed-fps 60 --resolution 400x860 -- --runner=screens --scenario=title --out="$PWD/docs/screens-godot"
timeout 300 xvfb-run -a godot --path godot --rendering-driver opengl3 --audio-driver Dummy \
  --write-movie "$PWD/build/frames/f.png" --quit-after 120                     # a frame sequence (+ a WAV)
```

1.2 s per shot; the same shot twice gives the same bytes. Pin `opengl3` (Vulkan through lavapipe differs by one
least significant bit on shaded pixels). The capture is the logical frame read from the game's `SubViewport`
(`get_texture().get_image()` after `await RenderingServer.frame_post_draw`). A sideways capture: `--resolution 860x400`.
Checked for the plan after the review, with `display/window/stretch/mode="disabled"` and a `SubViewport` of half the
window shown by a `TextureRect`: `--resolution 400x860` gives a 400 x 860 window and a 200 x 430 capture,
`--resolution 860x400` a 430 x 200 one, and `--log-file` writes the log. Under Xvfb the engine warns "Could not set V-Sync
mode" (a warning: the runners ignore it), and `DisplayServer.get_display_safe_area()` is the whole 1280 x 1024 screen, not
the window: intersect it with the window's rectangle.

### Web export, served and loaded

```bash
mkdir -p "$PWD/build/web" && timeout 600 godot --headless --path godot --export-release "Web" "$PWD/build/web/index.html"
python3 -m http.server 8765 --bind 127.0.0.1 --directory build/web & SRV=$!
node docs/godot-port/reference/web_shot.cjs http://127.0.0.1:8765/index.html "$PWD/build/shots/web.png" 6000; kill $SRV
```

3.5 s; `index.wasm` is 32 MB (9.1 MB gzipped); loads in about 1 s; Chromium needs
`--use-angle=swiftshader --enable-unsafe-swiftshader` (in the script). The non-threaded build needs no COOP/COEP
headers. Phase 06 replaces `http.server` with a server that answers 404 for a missing file (`web_smoke.mjs`).

### Android APKs (the prebuilt template, no Gradle)

```bash
mkdir -p "$PWD/build/apk"
K="$PWD/godot/keystores/port-debug.keystore"     # the port's one key (README, D10); export.sh does all of this
GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$K" GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey \
GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android \
  timeout 900 godot --headless --path godot --export-debug "Android" "$PWD/build/apk/SUPERVILLAINED-godot-debug.apk"
SDK=$(sed -n 's/^export\/android\/android_sdk_path = "\(.*\)"/\1/p' ~/.config/godot/editor_settings-4.8.tres)
$SDK/build-tools/36.1.0/apksigner verify --print-certs build/apk/SUPERVILLAINED-godot-debug.apk
$SDK/build-tools/36.1.0/aapt2 dump badging build/apk/SUPERVILLAINED-godot-debug.apk | grep -E "^package|SdkVersion|native-code"
```

13 s; 54 MB with two ABIs (the engine is about 23 MB per ABI); minSdk 24, targetSdk 36. The plan checked the debug
variables after the review: the APK's signer is the key given (`apksigner` prints its DN and SHA-256 digest; the
log's "cannot connect to daemon at tcp:5037" is adb looking for a phone, harmless). The SDK path comes from the editor
settings that `setup.sh` wrote (`/root/android-sdk` or `/opt/android-sdk`, whichever it used). A release build:
`--export-release "Android Release"` with `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `..._USER`, `..._PASSWORD` set (the
keystore password must equal the key password), the same port key unless a release key is set up for a store (never
committed). Only a custom Android build (plugins, manifest edits) needs
Gradle: `--install-android-build-template --export-debug "Android Gradle" ...` (the spike's extra preset, not one of
README D10's; the port adds one only if it ever needs a custom build; 91 s and 1.2 GB the first time,
installs `godot/android/build`), then `godot/android/build/gradlew --stop`.

### Release APKs, iOS, the PWA (phase 17)

```bash
npm run godot:release && npm run godot:release:greenzone   # both ABIs, signed with the port key, checked by export.sh
npm run godot:ios          # build/ios/SUPERVILLAINED.xcodeproj (scheme SUPERVILLAINED) and SUPERVILLAINED.pck, 8 s
npm run godot:web && npm run godot:websmoke -- --full      # the PWA's files; the page offline; the save import
```

Proven on 2026-12-18: the release APKs (17 s and 15 s; 137 MB and 63 MB with arm64 and armeabi-v7a), their adaptive
icon with a monochrome layer (`res/mipmap-*/icon_monochrome.webp`), `assets/LICENSES.txt` and the raw `branding/icon-192.png`
and `splash.png` in the APK. **An iOS export runs on Linux**: with `application/export_project_only` on, Godot 4.8
writes the Xcode project and only warns "Xcode Build: .ipa can only be built on macOS. Leaving Xcode project without
building the package." (`build/ios/`, 446 MB with the xcframeworks: `SUPERVILLAINED.xcframework` has `ios-arm64` and
`ios-arm64_x86_64-simulator`, AccessKit only `ios-arm64-simulator`); building it needs Xcode, on GitHub's macos-15 runner
(`.github/workflows/ios.yml`, started by hand). **The PWA** (`progressive_web_app/enabled`): the export writes
`index.manifest.json`, `index.service.worker.js`, `index.offline.html` and the three icons; the shell registers the
worker once the engine has started (on 127.0.0.1 too, a secure context); loaded again it caches `index.wasm` and
`index.pck` as they come, and then the page starts with the network off, but only at `index.html` (the worker matches
files by name: the folder's address is not in its cache) and without the shell's splash `index.png`. **JavaScriptBridge**
reads the page's `localStorage` (`JavaScriptBridge.eval(<js>, true)` returning one JSON text); Godot's web build keeps
user:// in IndexedDB (database `/userfs`, store `FILE_DATA`, keys `/userfs/godot/app_userdata/SUPERVILLAINED/...`),
synced shortly after a file is written.

### Not proven yet

- The cloud environment running `setup.sh` as its setup script (phase 00 runs it by hand from the folder above the
  checkout; the first session in the new environment confirms it ran): no session has started in it yet; phase 17
  replaced its stored script with the committed one (`update_environment`, the owner approved);
- the iOS workflow on GitHub's Mac (the owner runs it; the session cannot read Actions results).

## 6. Gotchas (each one bit the spike or its review)

1. **Import first.** On a fresh clone `class_name` globals do not exist until `godot --headless --path godot --import`
   has made `.godot/`. Tests then fail to parse; GUT would even exit 0.
2. **`timeout` and `quit(2)` first.** A `-s` script whose `_init` hits a runtime error never quits. The runner calls
   `quit(2)` first and `quit(0|1)` at the end; every command runs under `timeout`.
3. **No exceptions in GDScript.** A runtime error aborts the current function and the caller goes on. The runner counts
   errors through `OS.add_logger`; game-level runners do the same and exit non-zero.
4. **`--import` exits 0 with broken scripts.** Parse with `--check-only -s <file>` (exit 1).
5. **`--headless` draws nothing.** `await RenderingServer.frame_post_draw` never resolves there. Screenshots need
   `xvfb-run` and `--rendering-driver opengl3`; headless code must skip them (`DisplayServer.get_name() == "headless"`).
6. **Godot writes `.import` files next to the sources, even through a symlink.** Never link `public/` or `assets/`;
   `sync_art.py` copies into `godot/art/`.
7. **The Android Gradle template installs into `res://android/`.** Hence the project in `godot/`, away from Capacitor's
   `android/`.
8. **Precision.** `Vector2` is 32-bit; `float` is 64-bit. Godot's decimal parsing (`JSON.parse_string`,
   `String.to_float`, `str_to_var`) is not correctly rounded and `var_to_str` prints about 10 digits: fixtures carry
   doubles as `"d:<hex bits>"`.
9. **Godot's `RandomNumberGenerator` is PCG32.** Gameplay uses the ported mulberry32 (`Rng`, `SvRandom`).
10. An export folder inside `godot/` is scanned and imported by the editor: export into `build/` (outside), or put a
    `.gdignore` in it.
11. Headless exports read `~/.config/godot/editor_settings-4.8.tres`; without `setup.sh` step 6 the Android SDK path is
    wrong ("Unable to find Android SDK package 'build-tools/36.1.0'").
12. "ETC2/ASTC texture compression is required for Android export": the project setting of section 4.
13. A Gradle daemon stays alive after every Gradle export; stop it.
14. GitHub's API (`api.github.com`), `codeload.github.com` archives and the Asset Library downloads answer 403 here;
    release downloads (`github.com/.../releases/download/...`), `raw.githubusercontent.com` and `git clone` work.
15. Node and Chromium may differ in `Math.*` by an ulp (and Godot's platform maths from both); the port compares within
    a tolerance (README, D8).
16. **A container has no Android key of its own.** The plan's container had `~/.android/debug.keystore` and
    `/root/android-sdk` only because an earlier session made them; a fresh one has neither. The committed port key signs
    every APK.
17. **`.gd.uid` files.** Godot writes one next to every script on import; commit them (a fresh clone keeps `main.tscn`'s
    uid references instead of falling back with a warning).
18. **Shallow clones.** Cloud clones are shallow (`git rev-parse --is-shallow-repository` prints `true`): no check may
    depend on how far back the history goes (a fixture never holds a commit id).
19. **A fetch naming a missing branch fails as a whole** (exit 128, nothing fetched): fetch `godot-port` only after
    `git ls-remote --exit-code --heads origin godot-port`.
20. **The safe area under Xvfb** is the whole screen, in screen coordinates: intersect it with the window's rectangle.

## 7. For the owner

- **Installing an APK**: open the file the session sends on the phone and allow installs from that source if Android
  asks. During the port the Godot apps are separate ("SV GODOT", "SV GZ GODOT"); the current apps stay. Every Godot APK
  is signed with the same key, so each installs over the last. If Android still says the app cannot be installed or
  updated, uninstall the Godot test app first (only its test progress is lost), and tell the next session.
- **Looking at the project in the Godot editor on Windows** (optional): download Godot 4.8 (the "standard" build, not
  .NET) from godotengine.org, open `godot/project.godot` from your clone. Until the switch-over the art is copied in by
  a script: run `python -m pip install Pillow`, then `python scripts/godot/sync_art.py` once in the clone (Python for Windows), or the editor shows the game's
  code without its pictures. After the switch-over the art is in `godot/art/` directly.
