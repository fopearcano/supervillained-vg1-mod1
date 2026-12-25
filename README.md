# SUPERVILLAINED

A 2D isometric game about **Zampanò**, a bullied Maltese dog, with a retro video-game HUD.
Android, iPhone and the browser, made with the **Godot engine** (4.8, typed GDScript, the Compatibility renderer).
It was first written from scratch in TypeScript with no game engine; in December 2026 it was ported to Godot, which is
the game now. The TypeScript game is kept in git under the tag `web-ts-final`; the port's record is
[`docs/godot-port/`](docs/godot-port/).

> MAKE A WALK. COLLECT ENOUGH TREATS TO COMPENSATE THE HUNGER. PEE ENOUGH TO COMPENSATE THE POOPS
> AS TOO MANY POOPS CAN ENDANGER THE ENVIRONMENT OF THE ZONE YOU ARE PLAYING IN. CATS MEAN MONEY.
> DON'T GET DISTRACTED BY THE BALLS.

One game, one story (title menu: NEW GAME, CONTINUE, COUCH, OPTIONS, GLOSSARY, QUIT; COUCH shows
the saved story at a glance). It starts in the Green
Zone: the walk in the park above (1.0, the level of the owner's first brief, [`docs/history/SPEC.md`](docs/history/SPEC.md))
and the bullying of the lawn.
Then Zampanò falls asleep in his dog bed under the Professor's desk and dreams one
story, the Fourth Crusade (1202–1204), from the place of a small knight of Picardy, Robert de
Clari: the preaching and the list of names, the fleet bought on credit in Venice, Zara, the
winter, the prince who promised everything, Constantinople in 1203 and its sack in 1204. The
marshal Villehardouin speaks for the leaders, Niketas Choniates for the city. At the end he wakes
up *supervillained* (with character), not to be bullied again in the Green Zone.

8 levels (The Greenzone, On the edge of dreams, Venice, The sea, Zara, The long winter,
Constantinople, Back to the Greenzone), 1.0 + 36 scenes, built from the design documents
*Supervillained — VG1 implemented* and *Levels implementation 2* and rewritten around the
chronicles: the Green Zone walk, then dialogue with choices, dream walks (following someone,
carrying things, acting in a lull, stealth, a nerve gauge beside Pierre, smoke and fire,
scrambled controls), mini-games, the Wonders Book of marvels (which ends on an empty
pedestal), and two endings — THE KNIGHT or THE WITNESS — decided by whether he calls the
pilgrims to their oath himself at the sack. The story, scene by scene, is in
[`docs/STORY.md`](docs/STORY.md); its sources and what is invented, in
[`docs/STORY-SOURCES.md`](docs/STORY-SOURCES.md). Saves from the earlier version of the dream are
migrated (the walk and the unchanged Level 1 scenes are kept; the old save is kept aside). Progress is saved after every scene; OPTIONS has
sound on/off, separate MUSIC and SOUNDS (sound effects) levels (OFF, 25, 50, 70, 100 %), the
DIFFICULTY (SQUIRE: easy, KNIGHT: medium, the default, CRUSADER: hard; it changes the fights, the
sight cones and the rhythm, ladders and boat games, never the story), text speed, the controls, level replays, the book, and ART: CURRENT / NEW (TEST).
Vibrant Color Ink is the default for fresh settings. Both art banks include the terrain edges,
regional ground details and parallax backdrops. WORLD: FLAT / CURVED / GLOBE draws the ground as a dome under the screen
(flat in the middle, sinking towards the edges) for a sense of depth. LANDSCAPE (on by default) lays the game out
sideways when a touch screen is held sideways.

Besides the game there is the **Green Zone test edition**: the 1.0 walk alone, with its title (PLAY, OPTIONS, QUIT)
and no story, for testers. It is its own app (SV GREEN ZONE TEST) and its own web page (GitHub Pages, below).

### Controls

| Action | Touch | Keyboard |
|--------|-------|----------|
| Move   | virtual joystick (appears under your thumb, left side) | WASD / arrow keys |
| Run    | push the joystick to its rim (the default: no RUN button), or hold RUN, or tap it on/off (OPTIONS > CONTROLS); only while the energy ring (around the joystick, or RUN) has energy | hold Shift or K |
| Pee    | PEE button (Green Zone) | Space |
| Action button | the round button: BARK in the Green Zone; in the story the scene's action, BARK, SWORD or SHIELD | J or X |
| Switch the action button | the small ⇄ button next to it | Q or Tab |
| Bark   | double tap over the buttons | B |
| Sword (once a knight) | swipe up over the buttons | U |
| Shield (once a knight) | swipe down over the buttons (or hold the round button in SHIELD mode) | hold I |
| Menu   | MENU (top right) | Esc |
| Story: next line / choose | tap the line / tap an option | Space, Enter, J or X / arrows + Space |
| Menus and cards | tap | arrows + Space, Enter, J or X; Esc closes a menu (not the title or the story menu) |

In the story the round button changes name with the scene (LOOK, SNIFF, VOW, PLACE…); the switcher
cycles it through the scene's action, BARK and, once Zampanò is a knight (2.3), SWORD and SHIELD.
The gestures are read on the button side of the screen, above the buttons; what each one does,
RUN held or switched, the switcher and a left-hand layout (buttons on the left, joystick on the
right) are in OPTIONS > CONTROLS (also in the story's pause menu). The pause menu sets the text
speed; the story menu opens each level's scene list, where any finished scene can be replayed
without changing your campaign.

**Fights** (2.3, 5.3, 7.2): the foes come at him and swing; a red ring filling under one means a
blow is coming. Raise the shield (it takes blows from the front), then strike while he staggers;
armed foes parry a blow they see coming. A bark pushes back everyone near and is never parried,
but barely staggers. Nobody dies: a beaten foe runs off ("routed"), and at 0 HEALTH Zampanò is
knocked down and the fight starts again. At Zara (5.3) the pope has forbidden attacks on
Christians: every sword blow that lands costs Grace.

## Run it on a computer

The commands run from the repository root. They are bash scripts written for Linux: an Ubuntu computer or the cloud
container, as root (`npm run setup` installs system packages).

```bash
npm install          # the tools only (vite, vitest, playwright, typescript): never needs Godot
npm run setup        # the toolchain: Godot 4.8 and its export templates, JDK 17, the Android SDK, Xvfb, ffmpeg, Pillow
npm run prepare      # Godot's import of the project and its art, and a parse of every script
npm run play         # the game in a window (a computer with a display)
npm run play:greenzone   # the Green Zone test edition in a window
```

`npm run setup` (`scripts/godot/setup.sh`) can be run again at any time: it installs only what is missing. It is also
the cloud environment's setup script. `npm run prepare` is needed after a fresh clone, after a new, renamed or deleted
`class_name`, and after new art (then commit the `.import` files Godot wrote beside it: `ASSETS.md`).

On another computer (Windows, a Mac): install Godot 4.8 (the "standard" build, not .NET) from godotengine.org, open
`godot/project.godot` in the editor and press Play. The art is committed in `godot/art/`, so nothing else is needed to
see the game.

The debug arguments go after `--` on the command line, for example `godot --path godot -- --story=7.3 --auto=1`:
`--skip=game` (straight into the Green Zone walk, outside the story), `--story=7.3` (straight into a story sub-level),
`--auto=1` (the autopilot plays the story; `--skill=0.7 --ending=knight|alpha --choice=first|last|random`),
`--as=sbrimbrulon|bagnaskiz` (the story's scenes played as that dog, in his own costumes), `--art=new|current`,
`--world=flat|curved|globe`, `--difficulty=squire|knight|crusader` (this visit's art bank, world and difficulty, not
saved), `--debug=sprites --char=zampano` (the sprite viewer). The web build reads the same as an address query
(`?story=7.3&auto=1`). The Green Zone edition ignores them, `art` and `world` aside.

A debug build of the full game (`npm run play`, `SUPERVILLAINED-debug.apk`) has a DEBUG menu behind the title: hold a
finger for two seconds on the SUPERVILLAINED lettering, or press F2 (SPRITES, SOUNDS, ART, STAGES, GREEN ZONE, STORY UI,
PLAY SCENE, BAND, GAMES). It is a development aid; the release builds and the Green Zone edition do not have it.

## Play on a phone (browser)

```bash
npm run build        # the web build into build/web/
npm run web:serve    # serves it on every address of this computer (port 4173; -- --port N for another)
```

Open the printed network address (e.g. `http://192.168.1.20:4173`) in Chrome on a phone on the same Wi-Fi. For the
Green Zone edition: `npm run build:greenzone`, then `npm run web:serve -- build/web-greenzone`. A missing file is a real
404, as on GitHub Pages. In a browser the sound starts after the first tap.

Both web builds are installable pages (a PWA): in Chrome on Android, the menu's "Install app" (or "Add to Home
screen"); on an iPhone, Safari's Share > Add to Home Screen. Installing and the offline copy need a secure page
(https, or localhost on the computer): over the network's plain http the game plays but does not install.

### The Green Zone web test (GitHub Pages)

The public page `https://fopearcano.github.io/supervillained-vg1-mod1/` serves the Green Zone test edition, so testers
on an iPhone (or any browser) play it from a link. The workflow `.github/workflows/pages-greenzone.yml` builds it on
GitHub (`scripts/godot/pages.sh`, the same as `npm run pages`, which writes the folder into `build/pages/`) and
publishes it at every push to `godot-port` that touches the game, or by hand (Actions > Green Zone test (web) > Run
workflow, "Use workflow from": `godot-port`). Once played, it opens with no network too.

One-time setup by the repository owner: Pages deploys only from the branches its `github-pages` environment allows
(usually the default branch). Allow `godot-port` (Settings > Environments > github-pages > Deployment branches) or make
`godot-port` the default branch (Settings > General > Default branch). Until then the build passes and the deploy step
fails.

## Android

`npm run setup` installs what the exports need (Godot's Android template, JDK 17, the Android SDK). Every APK is written
into `build/apk/`:

| Command | APK | The app |
|---|---|---|
| `npm run android:release` | `SUPERVILLAINED-release.apk` | SUPERVILLAINED: CRUSADER (`com.zampano.supervillained`) |
| `npm run android:release:greenzone` | `SUPERVILLAINED-greenzone-release.apk` | SV GREEN ZONE TEST (`com.zampano.supervillained.greenzone`) |
| `npm run android:apk` | `SUPERVILLAINED-debug.apk` | the same game, a debug build |
| `npm run android:apk:greenzone` | `SUPERVILLAINED-greenzone-debug.apk` | the same edition, a debug build |

The release APKs are the ones to hand out: no DEBUG menu, for both 64-bit and 32-bit ARM phones. The debug APKs are
for 64-bit phones only, and the game's has the DEBUG menu. A debug APK installs over the release one of the same app,
and the other way round.

Every APK is signed with the key committed in the repository, `godot/keystores/port-debug.keystore` (a debug key, not
a secret; a store release would need a private key kept out of the repository), so each new APK installs over the last
and keeps that app's saves. One version for every app: `scripts/godot/version.json` (now 183, "2.1.2"), set with
`python3 -I scripts/godot/app_version.py --set <code> <name>`.

### Install

Copy the APK to the phone and open it (allow installs from that source when Android asks). Over USB, with *USB
debugging* on (*Developer options*): `npm run android:install` (or `android:install:greenzone`) installs the debug APK
with `adb install -r`.

**Uninstall the old app first.** The TypeScript game's apps had the same names and ids, but they were signed with
another key, so Android refuses to install these APKs over them. Uninstalling an old app loses its saved progress: the
Godot game cannot read the old apps' saves. The port's test apps, "SV GODOT" and "SV GZ GODOT" (other ids), can be
uninstalled too; their saves do not carry over either.

The app is full screen (immersive), keeps the screen on and starts upright; with OPTIONS > LANDSCAPE on (the default)
it turns with the phone while the phone's auto-rotate is on. The hardware **Back** is the game's Back: in a walk it
pauses, on the pause it resumes, on a menu or a question it goes back one step, on the title it is QUIT. QUIT closes the
app; SUPERVOID.CODE opens the browser. The icon and the splash come from `branding/` (`npm run icons`: `ASSETS.md`).

## iPhone / iPad (iOS)

iPhone apps can only be compiled on a Mac, so GitHub builds it: Actions > iOS build > Run workflow, and under "Use
workflow from" pick `godot-port` (`.github/workflows/ios.yml`, run by hand only). It exports the Xcode project on a
GitHub-hosted Mac and builds it. Its artifact *SUPERVILLAINED-ios* holds `SUPERVILLAINED-ios-unsigned.ipa` (an
unsigned device build) and `SUPERVILLAINED-ios-simulator.zip` (the app for the iOS Simulator). Apple only runs signed
apps on a phone: install the `.ipa` with a sideloading tool that signs it with your own Apple ID (for example
Sideloadly or AltStore; a free Apple ID's signature lasts 7 days), or open the exported Xcode project on a Mac, pick
your team under Signing & Capabilities and run it on the phone. `npm run ios` writes the same Xcode project into
`build/ios/` (on Linux too; only building it needs the Mac).

The app is "SUPERVILLAINED: CRUSADER" (`com.zampano.supervillained`): upright, full screen, no status bar, the screen
kept on, the logo on white at launch, laid out inside the safe area (notch, Dynamic Island, home indicator). iOS apps
do not close themselves, so QUIT shows the goodbye card, as in a browser.

## Saves

- The game saves in its own folder (Godot's `user://`, under `storage/`): the settings, the Green Zone's bests and
  coins, and the story, each a JSON file. The story is the campaign (`CampaignState`, version 3); a save of an older
  version is migrated when it is read (`godot/src/core/state/campaign_save.gd`: `migrate_v1`, `migrate_v2`) and the old
  save is kept aside, untouched. Nothing a scene does is saved half way: a scene is saved when it ends or is skipped.
- On the web the browser keeps that folder. The first time the Godot page opens where the TypeScript game's page was
  (the Green Zone test on GitHub Pages), it takes over that browser's TypeScript saves once (the settings, the bests
  and coins, the story); the old page's saves stay as they were.
- **The old phone apps' saves are not carried over.** An app of the TypeScript game keeps its saves until it is
  uninstalled, and the Godot apps cannot read them.

## Develop

```bash
npm run verify       # the gate before every push: the tools' typecheck and tests, prepare, the unit tests, the
                     # generated files' checks, the smoke
npm test             # the Godot unit tests (godot/tests/unit/), headless
npm run smoke        # every story sub-level, every flow check, the Green Zone edition (headless)
npm run playtest     # the autopilot plays the whole campaign; the report (--out docs/PLAYTEST.md)
npm run screens      # screenshots into docs/screens/ (look at the PNGs)
npm run lock -- check   # the locks: playtests, saves and pixel captures against docs/baselines/
```

See `CLAUDE.md` for every command, the layout of the code, where each kind of change goes and the checks to run after
it; `ASSETS.md` for how art comes into the game (and how the replaced art is kept as the old version);
`DECISIONS.md` for design decisions; `docs/BACKLOG.md` for known bugs and the work left; `docs/PHONE_TESTS.md` for
what to test on a phone.

## Where things are

- `godot/`: the game (the Godot project). `src/` the code, `data/` the game's data (maps, the sprite manifest, the
  building catalogue...), `art/` the delivered art (committed with its `.import` files), `art-baked/` the pixel font,
  the stand-in drawings baked from the TypeScript game and the synthesized sounds (`npm run sounds`), `shaders/`,
  `tests/`, `tools/`, `branding/` (the icons and splash, generated), `keystores/` (the signing key),
  `export_presets.cfg` (the apps and web builds).
- `scripts/`: the commands' scripts (`scripts/godot/`) and the tools: the art brief's importer (`scripts/art/`), the
  map planners (`scripts/city/`, `scripts/venice/`), Tiled (`scripts/tiled/`), the floor designs (`scripts/floors/`).
  `tests/`: the tools' tests (`npm run test:tools`).
- `docs/`: the story (`STORY.md`, `STORY-SOURCES.md`), `BACKLOG.md`, `PHONE_TESTS.md`, `PLAYTEST.md`, `TILED.md`,
  `CITY.md`, `VENICE.md`, `AUTOMATION.md` (what the runners and the `Sv` autoload reach), the art brief (`art-brief/`),
  the screenshots (`screens/`), the locks (`baselines/`), the port's record (`godot-port/`), the TypeScript game's
  brief and blueprint (`history/`).
- `branding/`: the sources of the icon and the splash. `art-archive/`: art the game no longer ships. `zips/`: the art
  deliveries as delivered.
- The TypeScript game: the tag `web-ts-final` (`git checkout web-ts-final`).

## License notes

The game is made with the Godot Engine (MIT licence) and shows its text in the font Press Start 2P by CodeMan38 (SIL
Open Font License 1.1, `godot/art-baked/font/OFL.txt`). Both notices are in `godot/LICENSES.txt`, packed in every build
(written by `npm run licenses`).
