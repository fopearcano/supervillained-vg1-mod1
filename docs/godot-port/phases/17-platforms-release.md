# Phase 17: Platforms and release

**Goal.** The Godot game shippable everywhere the TS game was: release APKs for the game and the Green Zone edition with
their icons and splash, the iOS build on GitHub's Mac, the web builds as installable offline pages with the Pages build
ready, the one-time import of web saves, the phone checklist passed, the speed on the owner's phone known.

**Needs:** 16. **Size:** platform work and checks. Three things here were not proven by the plan's spike: the PWA export,
the `JavaScriptBridge` read of `localStorage`, and an iOS export from Linux. Try each first and record what Godot does.

## Inputs

- `scripts/gen-android-assets.mjs`, `branding/`, `.github/workflows/ios.yml`, `.github/workflows/pages-greenzone.yml`,
  `ios/App/App/Info.plist` and `MainViewController.swift` (portrait, full screen, status bar hidden, idle timer off),
  `android/app/build.gradle` (versions, the edition's names), `docs/PHONE_TESTS.md` ("Godot builds" from phase 06),
  `DECISIONS.md` entries "The app icon from the owner's purple logo", "A Green Zone test edition"; `docs/godot-port/README.md`
  D10, D11 and section 11 (the owner's answers in `STATUS.md`); the research notes in `SETUP.md`.

## Outputs

| Path | What |
|---|---|
| `scripts/gen-android-assets.mjs` | also writes the Godot icons: `godot/branding/icon-192.png`, adaptive foreground, background and monochrome at 432, iOS 1024 and its sizes, web icons for the PWA; the boot splash from `branding/logo.png` |
| `godot/export_presets.cfg` | the icons and splash in every preset; the release presets "Android Release" and "Android Green Zone Release" (README D10's names; both ABIs unless the owner chose otherwise; version code and name from one place); "iOS" (bundle id `com.zampano.supervillained.godot`, portrait, full screen, `export_project_only`, minimum iOS 15, a placeholder `application/app_store_team_id` such as `ABCDE12345`: the export refuses an empty one, and the workflow builds unsigned); PWA on for both web presets |
| `scripts/godot/setup.sh` | the iOS template: `'templates/ios.zip'` added to the `unzip` list and to the "templates present" test (or the template is never fetched once the others are there); still at most 100 lines of at most 200 bytes. Then propose the same text to the cloud environment with `update_environment` (`SETUP.md`, section 3) |
| `scripts/godot/export.sh` | targets `release-greenzone` ("Android Green Zone Release") and `ios` ("iOS", into `build/ios/`) |
| `.github/workflows/ios.yml` | on macos-15: Godot 4.8 for macOS and the iOS template (SHA-512 checked), `pip3 install pillow` (`sync_art.py` needs it for the title frames), `sync_art.py`, `--import`, `--export-release "iOS"` (Xcode project), then the existing unsigned device and simulator `xcodebuild` steps and the artifact *SUPERVILLAINED-ios*. Trigger: `workflow_dispatch` only, as the owner paused it. The file already exists on the default branch, so the owner runs it by hand with "Use workflow from: godot-port" |
| `scripts/godot/pages.sh` | the Web Green Zone export as GitHub Pages serves it (the folder Pages uploads); `.github/workflows/pages-greenzone.yml` is not touched here (phase 18 makes it run this script) |
| `godot/src/core/state/storage.gd` | on the web only: when a `user://` file is missing and `localStorage` (same origin) holds the `supervillained:<key>` of the TS game, import it once (`JavaScriptBridge`), then never again; no new UI |
| `scripts/godot/web_smoke.mjs` | a case that preloads TS-format saves in `localStorage`, loads the Godot web build and checks they were imported (records and settings; a campaign save for the full web build) |
| `docs/PHONE_TESTS.md` | "Godot builds" completed: the release builds' checks |
| `godot/LICENSES.txt` (shipped) | Godot's licence and third-party notices (`Engine.get_license_text()`, `Engine.get_copyright_info()`), and the Press Start 2P OFL (`src/core/assets/fonts/OFL.txt`); a visible credits line only if the owner asked (`STATUS.md`) |

## Steps

**A. Icons and splash.** Generate, set in the presets, check with `aapt2 dump badging` and by looking at the PNGs.

**B. Release builds.** `npm run godot:release` and `godot:release:greenzone`, signed with the port key like every APK
(README, D10; a store key is never in the repository); sizes and ABIs in `STATUS.md`.

**C. iOS.** `setup.sh` with the iOS template; the preset; try `export.sh ios` in the container: if Godot refuses an iOS
export on Linux, write its message in `STATUS.md` and rely on the workflow. The workflow; push it; ask the owner to run it
by hand (Actions > iOS build > Run workflow > Use workflow from: `godot-port`) and to say whether it went green, attaching
the log if not: the session cannot read Actions results (the API answers 403 in sessions). Write its state in `STATUS.md`.

**D. Web.** PWA on (prove it: the export has `index.manifest.json` and the service worker), the web save import and its
smoke case, `pages.sh`.

**E. The phone.** Send the release APKs with the checklist; record the owner's answers and the speed he sees (and the
phone) in `STATUS.md`. A problem he reports is fixed in this phase if small, else listed for a follow-up session with the
same prompt.

**F. End.** `COMMON.md`, "End" (version code 170, `port-17`).

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:release`, `godot:release:greenzone`, `apksigner verify --print-certs`, `aapt2 dump badging` | verify; the port key's digest of `STATUS.md`; icons present; the ids of the port (`...godot`, `...godot.greenzone`) |
| `npm run godot:web`, `godot:web:greenzone`, `npm run godot:websmoke` (with the save import case) | pass; `index.manifest.json` and the service worker present |
| `bash scripts/godot/export.sh ios` in the container | the Xcode project in `build/ios/`, or Godot's refusal written in `STATUS.md` (then the workflow's run is the check) |
| `bash scripts/godot/setup.sh` twice | the second run installs nothing; `wc -l` at most 100; no line over 200 bytes |
| `npm run godot:verify`, `npm run godot:lock -- check` | pass |

## Send the owner

- The release APKs (attach); the icon and splash images (render).
- What to try: install both release apps; go through the "Godot builds" checklist of `docs/PHONE_TESTS.md`; play a level
  of each kind; say how smooth it is and on which phone. On GitHub: Actions > iOS build > Run workflow, choosing the branch
  `godot-port`, and report the result.
- Ask: the visible credits line (yes or no); the GitHub Pages setting phase 18 needs (Settings > Environments >
  github-pages > Deployment branches: add `godot-port`, or make `godot-port` the default branch); is he ready for the
  switch-over (phase 18), which makes Godot the game, gives the apps their real names and ids, and retires the TypeScript
  game.
- The next prompt: phase 18, when he says go.
