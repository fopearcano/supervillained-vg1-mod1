# CLAUDE.md — SUPERVILLAINED

2D isometric game (browser + Android via Capacitor), **no game engine**. **One game, one story**
(title: NEW GAME / CONTINUE / COUCH / OPTIONS / GLOSSARY / QUIT), from the VG1 design PDFs ("Supervillained — VG1
implemented", then the level design revision "Supervillained VG1 — Levels implementation 2"),
rewritten as one dream of the Fourth Crusade seen by a small knight in Robert de Clari's place:
8 levels, 1.0 + 36 sub-levels. **The canonical story is `docs/STORY.md`** (sources, inventions
and save migration: `docs/STORY-SOURCES.md`); it wins over the PDFs where they differ.
- **1.0 The Green Zone** (`SPEC.md`, the former "arcade"): Zampanò, a Maltese dog, walks through a
  park: eat treats, pee to clean, avoid pollution, bark at the bully pug. It is the first scene
  of Level 1, played by `core/flow/greenZone/greenZoneScene.ts` (`SubLevelDef.greenZone`), not by a story script.
- Then the rest of Level 1 (reality: the bucket, the knight's lessons of the Professor's lecture,
  the bowl, Santina's ball and the two bullies; he falls asleep in his dog bed under the desk at the end of 1.5), the Fourth-Crusade dream
  (levels 2–7: Champagne, Venice, the sea, Zara, the winter, Constantinople 1203–1204, with
  Villehardouin as the marshal and Niketas Choniates as the city's voice) and the return
  (level 8): dialogue, dream walks, mini-games and two endings (THE KNIGHT / THE WITNESS, decided
  at 7.8). No other crusade or dream cuts in; nothing physical comes back from the dream.

Decisions/deviations: `DECISIONS.md`. Sprite replacement: `ASSETS.md`. Delivered art goes in
`public/sprites/` and the game ships only the latest art; the art it replaces moves to
`art-archive/` (kept, not bundled). The delivered zips are kept as delivered in `zips/`.

## Commands

```bash
npm install
npm run dev          # Vite dev server on the LAN (open the printed Network URL on a phone)
npm run dev:greenzone    # the same for the Green Zone test edition (the 1.0 walk alone, no story)
npm run build        # typecheck (tsc --noEmit) + production build into dist/
npm run build:greenzone  # typecheck + the Green Zone test edition into dist/ (the web build for testers)
npm run typecheck
npm test             # Vitest (pure logic)
npm run screens      # Playwright verification screenshots → docs/screens/ (all scenarios)
npm run screens -- m1 joystick   # selected scenarios (see scripts/screenshot.mjs)
SV_ART=new npm run screens -- m1 # the same in the vibrant environment art → docs/screens/art-new/
SV_LANDSCAPE=1 npm run screens -- m3 # a phone held sideways (OPTIONS > LANDSCAPE) → docs/screens/landscape/
SV_LANDSCAPE=1 SV_VIEWPORT=1024x768 npm run screens -- m3   # another window size (CSS px) → docs/screens/landscape/1024x768/
npm run screens:environments     # every chapter's stage in both art banks → docs/screens/environments/
npm run screens:exits            # Green Zone + every semantic exit threshold → docs/screens/exits/
npm run smoke        # plays every story sub-level start to finish (fails on errors / missing textures),
                     # then the flow checks: saving (restart / quit / skip) and menus / Back button
npm run smoke -- 7.3 8.1         # selected sub-levels
npm run smoke -- progress menus keys  # only the flow checks (any group alone works too; also walk, controls, trick, toll, band)
npm run smoke:greenzone  # the test edition: built, served with real 404s, played in a browser (fails on a missing file)
npm run playtest     # the autopilot plays the whole campaign for real → report (fails if a sub-level can't be won)
                     # (seeded and stepped: the same options give the same report; --seed N, --seed off, --save f.json)
npm run playtest -- --skill 0.4 --ending alpha --choice random --from 5.1 --out docs/PLAYTEST.md
npm run playtest -- --difficulty crusader        # OPTIONS > DIFFICULTY for the run: squire, knight (default), crusader
npm run playtest -- --from 3.1 --to 3.4          # one level (with its action time: walks + mini-games)
npm run lock -- check   # the locks of BLUEPRINT.md: playtest, save and pixel output identical to docs/baselines/
npm run lock -- check pixels --only title,gz-walk # some captures only (scripts/lockCaptures.mjs)
npm run lock -- prove   # the harness itself: two runs byte-identical;  npm run lock -- record  rewrites the baselines
npm run tiled:export # every map as a Tiled isometric map + the environment art as tilesets -> tiled-export/ (folder + zip)
npm run tiled:import -- <zip or folder> [--dry-run]  # the maps edited in Tiled back into the sources + floor designs (docs/TILED.md)
npm run floors -- [--base <rev>] [--write]  # floor designs carried to resized story maps (both art banks)
npm run android:apk  # web build + cap sync + Gradle debug APK (needs JDK 21 + Android SDK 36)
npm run android:apk:greenzone  # the test edition's debug APK (its own app: id ...supervillained.greenzone)
npm run android:release:greenzone  # the same shrunk with R8 (apk/release/SUPERVILLAINED-greenzone-release.apk)
npm run android:release  # the same, shrunk with R8 (about 23 MB less code): the APK to hand out
npm run ios:sync     # web build + cap sync ios (the Xcode project in ios/; building it needs a Mac)
npm run ios:open     # open it in Xcode (macOS)
npm run ios:icons    # app icon (branding/app-icon-source.png) + launch images (branding/logo.png); same script as android:icons
```
iOS without a Mac: `.github/workflows/ios.yml` builds an unsigned `.ipa` and a simulator app on a
GitHub-hosted Mac (artifact *SUPERVILLAINED-ios*). Paused by the owner: it runs only when started
by hand (Actions > iOS build > Run workflow), not at every push.

Debug URLs: `?skip=game` (straight into the Green Zone walk, outside the story), `?story=7.3` (straight into a story
sub-level), `?auto=1` (the autopilot plays the story; `&skill=0.7&ending=knight|alpha&choice=first|last|random`),
`?as=sbrimbrulon|bagnaskiz` (the story's scenes played as that dog, in his own costumes),
`?art=new|current` (the environment art bank this visit starts with, not saved; OPTIONS > ART shows it and still switches),
`?world=flat|curved|globe` (the curved world this visit starts with, not saved; OPTIONS > WORLD shows it and still switches),
`?difficulty=squire|knight|crusader` (the story's difficulty for this visit, not saved; OPTIONS > DIFFICULTY shows it and still switches),
`?debug=sprites&char=zampano|bagnaskiz|cat|<cast key>`.
`window.__sv` exposes the game for automation (`__sv.scene()` = top scene, `__sv.top()`,
`__sv.storyIds()`, `__sv.flow.story.debugPlay(id)`, `__sv.art()` = the art bank in use, `__sv.world()` = `{ look, curved }`;
a `StoryScene` has `debugState()`, `debugSkip()`, `marker(m)`). The Green Zone test edition ignores the debug URLs
(`?art=` and `?world=` aside) and keeps a smaller `__sv` (`game`, `flow`, `scene()`, `top()`, `step(n)`, `art()`, `world()`).

## Architecture (src/)

Layers, top to bottom (an import points down, or sideways inside its folder): `main.ts` and
`core/flow/` → `content/` → `story/` → `ui/` → `entities/` → `core/` services → `systems/` →
`core/math`, `core/util` → `config/`. Game objects (entities, effects, HUD pieces, widgets, mini-game
views) extend PIXI `Container` and own their sprites; scenes, `World`, `MapRenderer`, `Camera`
and the mini-game controllers are plain classes holding a `root` (`ButtonPicker`, the word games'
input helper, is a plain class with none).

- Entries: `main.ts` (the full game) and `mainGreenZone.ts` (the Green Zone test edition: Vite's
  mode `greenzone`, where `vite.config.ts` makes index.html load it and serves a public dir cut
  down to what the title and the walk use, `.greenzone-public/`); both boot through
  `core/app/boot.ts`. `greenZoneEdition.ts` is the edition's data (plain, read by vite.config.ts):
  the cast built at boot, the public files and environment zones it ships
  (`tests/greenZoneEdition.test.ts` checks them, and that its entry reaches no story module).
- `config/` — **every tuning number**, one file per domain behind `config/index.ts` (import from
  `'../config'`; `tests/configLock.test.ts` keeps every value as it was): speeds, timers, radii,
  scores, thresholds; `STORY` (config/story.ts) for the campaign: walks, mini-games, Sentiment
  costs, companion thresholds, Grace tiers, text speeds, autopilot. Never hardcode gameplay numbers
  elsewhere (per-scene values in chapter scripts are level data). The palette `C` is config/colors.ts.
  `config/dev.ts`: development aids to switch off for the release (`DEV.SKIP_SCENE`).
  `config/difficulty.ts`: OPTIONS > DIFFICULTY (SQUIRE / KNIGHT / CRUSADER), the factors a fight,
  a sight cone and the rhythm (its window and tempo), ladders, boat and flying-bridge games read when they start (never the word games); KNIGHT is every factor
  1 (the game as tuned, the baselines), and the story (scenes, choices, meters, quotas) is the
  same at every level.
- `core/app/` — `game.ts` (services: renderer, input, scenes, loop, resize; `updateSettings` is the
  one way to change a setting: applies, saves, tells audio and input), `loop.ts` (fixed 60 Hz step +
  interpolation), `display.ts` (logical resolution + integer scale; `safeAreaInsets`; sideways:
  `computeViewport(..., landscape)` turns the portrait rules a quarter, `isLandscape(w, h)`; floors:
  never narrower than `DISPLAY.MIN_WIDTH` (192) upright nor shorter than `DISPLAY.SIDEWAYS_MIN_HEIGHT`
  (198) sideways where the screen has the room, a gap between integer scales taken one scale lower
  at `MAX_WIDTH` (270) with black bars), `native.ts`
  (QUIT closes the app on Android, SUPERVOID.CODE opens the publisher's site, `setAutoRotate`:
  OPTIONS > LANDSCAPE lets the app turn with the phone's auto-rotate: `QuitPlugin.java`),
  `boot.ts` (the boot both entries share: PIXI, font, textures (`BootArt`: what to build), Game).
- `core/input/` — keyboard, floating joystick, touch buttons, taps, right-hand gestures (swipe up /
  down and double tap, bound by the CONTROLS settings); RUN by a full push of the stick (the
  default), held or toggled; actions `action` (the
  round button), `bark`, `strike`, `guard`, `switch`; `consumeContinue()` is the one rule for
  continue / confirm / pick (Space, Enter, J, X, taps aside). `Input.buttons`' order is the hit order.
- `core/state/` — `storage.ts` (guarded localStorage), `settings.ts` (sound, the `music` and `sounds`
  levels, text speed, `difficulty`: OPTIONS > DIFFICULTY, the story's, KNIGHT by default
  (`game.difficulty` is this visit's: `?difficulty=` or the saved one), lives, `controls`, `newArt`: OPTIONS > ART, the environment art bank,
  VIBRANT unless the player chose CURRENT, `world`: OPTIONS > WORLD, flat / curved / globe, a trial, `landscape`:
  OPTIONS > LANDSCAPE, on by default: a touch screen held sideways lays the game out sideways), `records.ts` (Green Zone bests, coins), `campaignSave.ts` (the campaign in
  localStorage, `migrateV1`, `migrateV2`, attempts).
- `core/scene/` — `scene.ts` (the scene stack; a scene's optional `back()` is what the Android Back
  button does on it), `transition.ts` (the glitch transition). `core/render/` — `filters/` (the
  glitch filters; `curveFilter.ts`, the curved world's ground), `text/` (`pixelFont.ts` + `pixelText.ts`: crisp bitmap text with glow/outline).
- `core/audio/` — `engine.ts` (the AudioEngine: sfx decoded, music streamed), `synth.ts`,
  `patches.ts` (the synthesized sounds), `medievalMusic.ts`, `files.ts` (the recorded audio in the
  repo-root `assets/music` and `assets/sounds`; table in `ASSETS.md`), `storyMusic.ts` (the story's
  own tracks, levels 2-8, added by `StoryFlow` with `AudioEngine.addMusic`: the edition ships without them),
  `bandSounds.ts` (the One-Dog Band's sounds, added by `StoryFlow` with `AudioEngine.addSounds`; story only),
  `beatSounds.ts` (the beat games' music: a chant voice, a drone, a drum, a horn; added the same way; story only).
- `core/assets/` — `index.ts` (texture registry + atlas packer), `manifest.ts` (all sprites: sizes,
  anchors, anims, delivered `sheet`/`animSheets`; `PLAYABLE_CHARACTER_KEYS`, `costumeFor`,
  `ARMOURED_SKINS`), `build.ts` (load the delivered PNGs or generate placeholders),
  `nativeCast.ts` (the twelve 120 px men, packed atlases `public/sprites/cast/<key>.json` + `.png` made by
  `scripts/pack_cast_atlas.py`, `CharacterDef.atlas`; the blind Doge's 40 px sheets),
  `environment.ts` (the Color Ink environment atlases in `public/environment-ink/`, procedural
  fallback; the vibrant bank `public/environment-ink-vibrant/`, the default, switched by OPTIONS > ART),
  `terrainArt.ts` (each zone's terrain atlas, `<zone>-terrain.png`: material floors for ground
  with no floor design, shore / quay / masonry / woodland edges, local details (only on their own kind of floor) and the backdrop;
  drawn on the apron too, from the ground drawn around a tile),
  `environmentLandmarks.ts` (palette-aware, non-solid two-piece exit thresholds), the zone's
  `buildings` supplement in each bank's manifest (the city atlas, `ch07_constantinople-buildings.png`,
  drawn by `scripts/city_art.py`; `buildBuildingTextures` in build.ts packs it on its own page, a
  placeholder box, `placeholders/buildingArt.ts`, for a kind the bank does not draw),
  `placeholders/` (procedural pixel art), `pixelBuffer.ts` (their rasteriser), `titleArt.ts` /
  `titleAnim.ts` (the title portrait: the animated GIF decoded with `ImageDecoder`), `fonts/`,
  `downscale.ts` (a loaded texture read back and reduced to a nearest texture drawn 1:1: the
  bridge's sky, the tug's painted layers).
- `core/stage/` — `world.ts` (the shared isometric stage: map + renderer + layers (`groundLayer`:
  tiles and decals; `standLayer`; `objectLayer`; `fxLayer`) + camera + entities, used by the Green Zone and by
  story stages; the zone's parallax backdrop behind them; a stage's buildings bigger than a tile,
  `StoryMap.buildings`: `spawnBuildings`, a building faded whole, `replaceBuilding`), `worldCurve.ts` (OPTIONS > WORLD: bends the ground layer with the `CurveFilter`,
  moves the upright things and the effects (`CurvedGround.dropAt`) down with it, stands the
  ground's upright sprites (`Standing`: the flames) in `standLayer`; drawing only,
  the game stays flat; WebGL only), `mapRenderer.ts` (chunked ground sprites +
  the zone's terrain details + pollution overlays; `cover(view)`: the ground beyond the map, the apron), `camera.ts` (the view is rounded relative to the character it follows).
- `core/math/` — `projection.ts` (grid↔screen, 8 directions), `depth.ts` (painter's sort,
  occlusion), `curve.ts` (the curved world's dome and its inverse, pure). `core/util/` — `rng.ts`, `emitter.ts` (typed events), `color.ts`, `resample.ts` (a painting reduced by area to the size it is drawn at, and `cropRGBA`, pure).
- `core/flow/` — `walkFlow.ts` (`WalkFlow`: the walk and its screens, shared by both entries: the
  title over the frozen park, OPTIONS, QUIT, briefing, walk ⇄ pause, Level End, Game Over, glitch
  transitions, Back, the pause in the background; protected hooks for the story), `flow.ts` (`Flow
  extends WalkFlow` with the story: NEW GAME / CONTINUE / COUCH / GLOSSARY, the 1.0 walk played for
  the story with SKIP SCENE and CONTINUE into 1.1, the story's OPTIONS rows), `greenZoneFlow.ts`
  (`GreenZoneFlow extends WalkFlow`: the test edition's PLAY / OPTIONS / QUIT), `storyFlow.ts` (menu → cards → sub-level → Professor aside → ending; every attempt at a
  sub-level plays on a copy of the campaign, `beginAttempt`, committed and saved only when the scene
  is finished or skipped; RESTART SCENE / QUIT TO TITLE keep only its play time), `greenZone/`
  (`greenZoneScene.ts`: the Green Zone walk, class `GameScene`; `greenZoneFx.ts`, `greenZoneAudio.ts`).
- `systems/` — gameplay rules as small, mostly pure classes (unit-tested): `world/` (`tiles.ts`,
  `level.ts` level types + ASCII parser + `loadLevel`, `map.ts` collision (`moveCircle` per axis for
  scripted characters, `slideCircle` push-out for Zampanò, `lineClear`), pollution, zone health, BFS distances; `apron.ts`: the ground and decor drawn beyond a map's edge;
  `buildings.ts`: buildings bigger than a tile, on '%' footprints (the catalogue `BUILDINGS`, the
  checks, one drawing cut into 16 px columns each sorted at its own front edge, `buildingPieces`)), `greenZone/` (the walk's `rules.ts`, `threats.ts`, `scoring.ts`, `lives.ts`,
  `placement.ts`, `events.ts`, `hideSpot.ts`, `tipQueue.ts`; the band's ambush: `ambushLogic.ts` (a pure sequence),
  `ambushEntry.ts` (where they rush in from) and `ambush.ts` (Bagnaskiz, Jack and Watson as
  `Actor`s: voices from off-screen, a big NOW!, the rush, the fright, their poop); who and the lines
  are level data (`events.ambush`), timings `AMBUSH`), `player/needs.ts`, `combat/` (`cutOff.ts`: Jack's cut-off, a lane and a dash; `dirtyTrick.ts`: Watson's dirty trick, a squat by a store and a pile; `toll.ts`: Bagnaskiz's toll, a store taken under his paw; BARK / SWORD /
  SHIELD rules; numbers in `COMBAT`), `player/stride.ts` (his legs, facing and look-ahead from his
  actual motion), `story/` (`dialogueGestures.ts`, `visorSlit.ts`,
  `headGearPose.ts`, `goalPointer.ts`: where the walk's goal pointer and name go; the siege of 7.3-7.9:
  `charge.ts` the ride level with Pierre (line, nerve, calls, the herd's pull), `flyingBridge.ts`
  the Bishop of Soissons' bridge (the sea's swing, the axe-man, the hold; a miss waits, misses in a
  row longer: `MASH_*`; misses and tears its measure), `sackRace.ts` the sacks
  running for the ships; the other mini-games' pure rules: `rhythm.ts` the beat games (4.1, 4.3),
  `beatScore.ts` their scores (Veni Creator, the rowing's call), `ladders.ts` (5.2: a kept press,
  stones faster near the top, `hits` its measure), `tug.ts` (7.1, 7.7), `boat.ts` (4.2: `swamps` its
  measure), `letter.ts` (5.4: the whole letter read honest / mixed / excusing, `letterTone`),
  `rumour.ts` (6.2: slips counted once per piece while the same piece is next); `miniGrade.ts` how a
  result pays (`miniGrade`, `miniReward`, `retryPick`);
  `forage.ts`: the story's treats, how many and the stage's seed, where a
  kit piece hides (`kitHideout`), which treat a bully goes for), `campaign/` (`model.ts` the campaign state, version 3; `rules.ts` meters,
  costs, `fadeSentiment`, `graceTier`, the ending; `costumes.ts`; `progression.ts` the saved story
  at a glance for COUCH; `band.ts` the One-Dog Band: its instruments, finds, the radiator, `mergeBand`,
  `finaleUnlocked`; `kit.ts` the knight's kit, twelve pieces found in the errands, `mergeKit`;
  `belly.ts` the story's digestion between scenes and the treats eaten), `story/funkLoop.ts` (the band's funk loop, pure).
- `entities/` — `entity.ts` (`Entity extends Container`: grid position, interpolation, `cullBox`,
  `sync(alpha)`, `offStage`: not drawn, a mini-game's `hidesPlayer`; `CharacterAnimator`), `zampano.ts`, `actor.ts` (scripted characters:
  idle/patrol/chase/flee/follow/wander/flail/goto/fly, sight cones, hostile contact; sits after 3 s
  still; `playAction(anim, seconds?)`; mounted on a `steed.ts`, the war horses of 7.3; `follow` with
  `trail`: walks its target's trail round corners, `STORY.TRAIL`), `prop.ts`, `building.ts` (a
  building's columns, `BuildingGroup`), `items.ts` (treats, piles; `HiddenItem`: a kit piece, unseen until he is near),
  `critters.ts`, `headGear.ts` (the
  bucket and the great helm), `carriedLabel.ts` (what he carries, over his head), `effects/`
  (particles, popups, the Green Zone's rings, bark waves, digestion bubble, magnet rings, exit
  marker; `forageFx.ts`: a treat eaten and a poop, shared by the Green Zone and the dream), `markers/` (the walks' sight cones, goal rings, flames, combat rings and marks).
- `ui/` — `widgets/` (`menu.ts`, `menuButton.ts`, `pickList.ts`: a list of buttons picked by keys
  or taps, the menus' and the dialogue's choices, and `tapHit`, the tap rule they share with the word games (`INPUT.TAP_MARGIN`),
  `overlay.ts` the overlay scene base, `paperCard.ts`, `retro.ts` paint helpers, `logo.ts`), `hud/` (`greenZoneHud.ts`, `radar.ts`, `hungerBar.ts`,
  `attackBanner.ts` (also the Green Zone's one-time tips), `noticeStack.ts`, `offscreenArrow.ts`: the
  walk's goal pointer, arrow + goal name), `touch/` (`touchControls.ts`: the action
  button's modes, the switcher, gesture hints, left-hand mirror), `effects/` (`discoLights.ts` the
  title's lights on the music's beat, `shout.ts` the NOW!, `screenOverlay.ts`, `visorOverlay.ts`),
  `story/` (`speakers.ts`, `dialogueBox.ts` + choice wheel, `cardLayer.ts`, `storyHud.ts`, `showcase.ts`: a
  picked-up treasure shown close up over the walk, `Pickup.detail`; `band/`: the One-Dog Band's drawings (the Book's
  `bandArt.ts`, the stage's `bandWorldArt.ts`), the Book's band page and pads, `loopPlayer.ts`),
  `minigames/` (the mini-game views; their pure layouts, `sideways.ts` (`LADDER_ROOM`: no ladders
  board shows more than `FALL_FROM` − `CLEAR` rungs over him, so a stone warns as long everywhere)
  and the word games' upright `wordsLayout.ts`; `actionHints.ts` the action games' lines for touch or
  keys; `resultBanner.ts` the line a game's end holds on the board (green won, yellow rough, orange
  lost); `retryView.ts` a lost beat game's TRY AGAIN / GO ON; `beatFigure.ts` Zampanò on the beat
  board), `screens/` (one file per scene: title/, options, controls,
  pause, briefing, level end, game over, confirm, goodbye, couch, glossary (+ `glossaryEntries.ts`:
  its pages and pure layout), the "You've been supervillained" snap, the sprite viewer; `story/`: the
  story menu, a level's sub-levels, cards, pause, the Wonders Book, `storyOptions.ts` the story's
  OPTIONS rows), `text/format.ts`. The title and OPTIONS take optional rows (an omitted action, no row).
- `story/` — the story engine: `engine/` (`step.ts` the Step interface and `ResumeStep`,
  `storyScene.ts`: runs a script over a World stage), `steps/` (the script vocabulary: `dialogue.ts`
  say, ask, prof; `card.ts`; `stage.ts` stage, actor, move, face, skin, emote; `control.ts` call,
  fx, wait, branch, objective; `effects.ts` sound, shake, flash; `headGear.ts`; `carry.ts`
  (`mouthFull`: a sack in his mouth, no eating);
  `cardTiming.ts`: a long card's reading time, `STORY.CARD_READ`), `walk/`
  (`walkStep.ts`: the dream walk: reach, pickups, sight cones, pace/nerve, thirst, scramble, fire;
  `combat.ts`: `walk({ fight })` makes foes swing back; `sackRace.ts`: 7.9's sacks inside the
  errand, through the walk's hooks `onPerform`, `onBlow`, `onKnockedDown`, `doneWhen`, `pointer`;
  `forage.ts`: the treats laid on every story stage a walk runs on (the lawn and the study too), the
  Green Zone's digestion and poop, the dream's bullies in costume at the treats (`ChapterDef.raiders`) and the kit piece an errand hides
  (`walk({ kit })`); `walk({ forage: false })` lays none),
  `minigames/` (the games' glue, their rules pure in systems/story, their views in ui/minigames;
  `bridge.ts` the flying bridge of 7.7; `buttonPicker.ts` the word games' and the retry's
  `ButtonPicker`; `retryChoice.ts` TRY AGAIN / GO ON; `miniGame.ts`: `MiniGame` and `mini()`'s `MiniGameStep`, the
  frame every game runs in: the walk's controls off, so a finger anywhere is the game's (the beat,
  action and bridge games read it as a press as it goes down, `Input.consumePresses`; the word games
  pick on the lift), the objective worded for touch or keys, the game's own `rng` seeded at its
  start, a turned screen laid out and redrawn under the pause, and its end held `STORY.MINI.OUTRO` s
  on the board with a `ResultBanner` (where `bannerTop()` puts it) and the star or empty sound, what
  the result earned applied as that hold is over (`StoryScene.settle` applies it first on SKIP
  SCENE), a lost game with `retry` offering TRY AGAIN / GO ON, the objective cleared at the end), `band.ts` + `bandThing.ts` (the One-Dog Band in the scenes: `bandSpot`, a
  thing played by a deliberate press beside it, `bandWalk`, the calm walk around it; never a pickup), `pilot/autopilot.ts` (automated player: steps and mini-games
  implement an optional `pilot()` that drives the real inputs), `names.ts` (names in yellow in the
  card texts; the period words, `OLD_WORDS`, coloured in the dialogue box).
- `content/` — the game's data: `campaign/chapters/ch1..ch8.ts` (one file per level: sub-levels
  with `happens`, `source` (chronicle references or ADAPTATION) and a `script()` that returns
  `Step[]`), `campaign/chapters/helpers.ts` (`followLeader`, `lullWalk`, `placeObject`, `sounder`,
  `walkableNear`; `clearNear`: a place worked out from where the player stands, moved off anything
  solid; `inSightNear`: one where a cast member also stands in sight, `World.hidesSpot`), `campaign/chapters/errand.ts` (`errand()`: each level's long walks on a big stage
  of their own, period things scattered by a seed and foes to bark off or fight; `kit`: the piece
  of the knight's kit it hides), `campaign/chapters/raiders.ts` (the bullies at the treats, each
  level's `raiders`),
  `campaign/{titles, home, types, endings}.ts`, `maps/storyMaps.ts` (story stages +
  palettes/themes; `maps/mapRows.ts` what a stage is made of; `maps/errands/levelN.ts` each level's
  errand stages, spread into `STORY_MAPS`; `maps/cityPlan.ts` the big Constantinople's buildings
  and the places its scenes use, written with its rows by `scripts/city/`, docs/CITY.md), `levels/` (the Green Zone level data, `level1.ts`, and the registry).
- `ios/` — Capacitor iOS project (committed; Swift Package Manager). Custom bits:
  `MainViewController.swift` (registers the plugin, screen kept on, no status bar, portrait),
  `AppQuitPlugin.swift` (`openUrl` → Safari; `quit` unavailable, iOS apps do not close),
  portrait/fullscreen keys in `Info.plist`, the shared `App` scheme. `App/App/public` is generated.
  The canvas is laid out inside the safe area (`safeAreaInsets` in `core/app/display.ts`).
- `android/` — Capacitor project (committed). Custom bits: `MainActivity.java` (immersive
  fullscreen, keep-screen-on, back button → `svback` window event, the orientation OPTIONS >
  LANDSCAPE last chose), portrait by default in `AndroidManifest.xml` (`QuitPlugin.setOrientation`:
  SCREEN_ORIENTATION_USER, the phone's auto-rotate decides), fullscreen themes in `res/values/styles.xml`, icons generated from
  `branding/app-icon-source.png` and splash from `branding/logo.png` (`npm run android:icons` →
  `scripts/gen-android-assets.mjs`, which also writes the web icons in `public/`). `app/src/main/assets/public` is generated by `cap sync`.

## Common changes

Where each kind of change goes, and what to run after it. Run the commands from the repository
root, and never edit `src/` while `smoke`, `playtest` or `screens` runs: they use the Vite dev
server, which reloads the page on every change and breaks the run.

- **A story scene (sub-level)**: add it to its level's `subLevels` in
  `src/content/campaign/chapters/chN.ts` with `id`, `title`, `happens` (the card), `source` and a
  `script()` returning steps from `story/steps/` (`stage`, `say`, `ask`, `card`, `walk`,
  `mini`, `branch`, `fx`...). A new stage goes in `content/maps/storyMaps.ts` (`STORY_MAPS`: ASCII rows, digits
  are markers). Update `docs/STORY.md`. Run `npm test` (the campaign tests check ids, scripts and
  maps), `npm run smoke -- N.M`, then `npm run playtest -- --from N.1 --to N.K` (K: the level's
  last sub-level, e.g. `--from 3.1 --to 3.4`; `--to` must name a sub-level that exists).
- **A level's action time**: every level from 2 to 8 played whole must hold the Green Zone walk's
  action time (walks + mini-games, `--action-min`, 150 s; `npm run playtest` fails under it). A
  level that loses play gets it back with an errand (`errand()` in
  `content/campaign/chapters/errand.ts`, inside an existing scene; its stage in
  `content/maps/errands/levelN.ts`). Then `npm run playtest -- --from N.1 --to N.K`.
- **A bigger story map**: grow it to the right and downwards only (every coordinate a script names
  stays), keep its markers, the tiles `tests/topology.test.ts` lists as unreachable and the straight
  lines scripted characters walk; a moved `S` moves whoever a script places beside the old one. Then,
  before committing, `npm run floors -- --write` carries both art banks' floor designs to the new
  size (against HEAD; `--base <rev>` for another), `npm test`, and smoke and playtest its scenes.
  Outside a map the ground is drawn on by itself (`systems/world/apron.ts`; the fill is
  `StoryMap.apron` or `APRON_BY_THEME`).
- **A walk objective or a mechanic inside a walk**: an option of `walk()` (`story/walk/walkStep.ts`:
  `goal`, `pickups`, `need`, `survive`, `pace`, `fight`, `onAction`, `onUpdate`, `onPerform`,
  `onBlow`, `onKnockedDown`, `doneWhen`, `pointer`, `forage`, `kit`...). If the
  autopilot cannot infer it from `goal`/`pickups`, add a `pilot` hint, or the playtest will fail.
  Numbers go in `config/` (`STORY`, config/story.ts), not in the script. Rules that can be pure (meters, costs,
  endings) go in `systems/campaign/rules.ts` with a test.
- **A mini-game**: a `MiniGame` subclass in `story/minigames/` (`start`, `update` returning
  `'running' | 'won' | 'lost'`, `redraw()` drawing the board from its state alone, and a `pilot()`
  strategy), its rules pure in `systems/story/` with a test, its view in `ui/minigames/`; used with
  `mini(() => new X(), { won, lost })`. It sets `objective` (and `keyObjective` when the objective
  names an input) and `ending.won` / `ending.lost`, the line its end holds on the board; it may set
  `outro` (0: the scene goes on at once), `hidesStage`, `hidesPlayer` and `hushMusic`, and place its
  end's banner (`bannerTop()`; across the middle by default). A game that cannot be lost reports
  `tally()`: its mistakes, its clean count (`STORY.<GAME>.CLEAN`) and a line of at most 18 letters
  saying what went wrong (the boat's swamps, the ladders' stones taken, the rumour's slips, the
  bridge's misses and tears); its scene gives `mini(..., { won, rough })`, `rough` half of `won`
  rounded up (`tests/campaign.test.ts` checks it), and the end shows the line and A SMALLER REWARD on
  a yellow plate, or the game's own `ending.rough` alone. A game that can be lost may set `retry`
  (TRY AGAIN / GO ON under its banner: the beat games). What a result earns is applied as its end's
  hold is over, never during it; the letter is not graded (it pays by how it reads, in the game:
  `LetterGame({ rewards })`, and its `mini()` takes no options). Random numbers come from
  `this.rng`, from `start()` on. Read input as actions, presses and taps, never raw keys: a press to
  act is `input.consumePresses()` (the finger going down) plus one `consumeAny([...])` for the keys;
  a list of buttons is a `ButtonPicker` (`story/minigames/buttonPicker.ts`: taps by `tapHit`, as a
  `PickList`; arrows + `consumeContinue()`). Every outcome a tap can reach must be reachable from the
  keys too. Set text widths in `onLayout()`, not every frame (`setStyle` redraws the text).
  `npm run smoke -- keys` plays the parade's TRY AGAIN / GO ON, the letter, the rumour and the
  flying bridge from the keyboard.
- **A screen (menu, card, overlay)**: a class implementing `Scene` (`core/scene/scene.ts`): a `root`
  container, `update(dt)`, `resize(w, h)`, and `back()` if the Android Back button should do
  something on it (usually what Escape does). Push it from `core/flow/walkFlow.ts` (the walk's
  screens, in both editions), `core/flow/flow.ts` or `core/flow/storyFlow.ts`; menus use `ui/widgets/menu.ts`; continue / confirm with
  `input.consumeContinue()`; Escape is `input.consume('back')`; buttons of its own picked by keys
  and taps: a `PickList` (`ui/widgets/pickList.ts`), so its taps land as a menu's do. Change scenes inside `game.transition.play(mid)`
  (the flows' `glitch()`): presses during the first half are dropped, so a double tap cannot run an
  action twice.
- **Green Zone walk (1.0) rules**: `systems/` (pure, tested: needs, scoring, threats, lives,
  ambush) and `core/flow/greenZone/greenZoneScene.ts` (the scene that hosts them); tuning in `config/` (greenZone.ts); level
  data (treats, waves, the band's ambush) in `content/levels/level1.ts`. Nothing plays the walk in
  `npm run playtest`: check it with `npm run smoke -- walk` and `npm run screens -- ambush m1 m2 m3
  m4`. The Green Zone test edition plays the same walk: if the walk (or its title) starts using
  another character, sprite file or environment zone, add it to `src/greenZoneEdition.ts`
  (`npm test` checks the list), then `npm run smoke:greenzone` (it serves the built edition with a
  server that answers 404 for a missing file: Vite's own dev and preview servers answer index.html
  with a 200, so a missing file goes unseen there).
- **The big city** (the `city` stage of 7.1, 7.4, 7.5, 7.8, 7.9: 96 x 72, 581 buildings): laid out
  by `scripts/city/plan.py` and written into the sources by `scripts/city/write.py` and
  `scripts/city/floor.mjs`, its buildings drawn by `scripts/city_art.py` (docs/CITY.md); not by hand
  and not in Tiled (its buildings are not in the Tiled package). Then `npm test`
  (`tests/cityPlan.test.ts`), smoke and playtest its scenes.
- **Maps edited in Tiled** (the owner's or an artist's edits): `npm run tiled:import -- <zip> --dry-run`,
  read `tiled-import/REPORT.md`, then without `--dry-run`; it writes the rows into the map sources and
  the floor designs into both art manifests, refuses a broken map (start, markers, unknown tiles),
  stages repainted tiles in `tiled-import/art/`. Then the checks the report lists (smoke for the
  map's scenes, playtest for its levels). A new package for the editor: `npm run tiled:export`.
  `docs/TILED.md`; the tools are `scripts/tiled/` (development only).
- **Art, animations, sounds, music**: `ASSETS.md` (the manifest in `src/core/assets/manifest.ts`, never
  game logic). Run `npm test` (sprite tests), `npm run screens`, and look at the PNGs.
- **Settings**: add the field to `Settings` in `core/state/settings.ts` with a default in
  `loadSettings` (old saves lack it), change it only through `game.updateSettings`, test it in
  `tests/settings.test.ts`.
- **Saves and progression**: the campaign is `systems/campaign/model.ts` (`CampaignState`, version 3;
  rules in `rules.ts`, the save, `migrateV1` and `migrateV2` in `core/state/campaignSave.ts`),
  saved in localStorage under `supervillained:story`. Story scenes play on a copy of it (an
  attempt, `beginAttempt`) that `StoryFlow` commits and saves when the scene ends; nothing a script
  does is saved half way. A field added with a default needs no new version (`loadCampaign` fills
  gaps). Renaming scene ids, changing what a flag or a completed scene means, or removing data
  needs `STORY_VERSION + 1`, a pure `migrateVn` that keeps what still makes sense, the old save
  kept aside, a notice if played scenes are lost, and tests with a realistic old save (see
  `migrateV1` and its tests). Then `npm run smoke -- progress`.
- **Android**: game code needs no Android change: `npm run android:sync` copies the web build.
  Native behaviour (fullscreen, Back → `svback`, QUIT, links) lives in
  `android/app/src/main/java/com/zampano/supervillained/` and is reached from the game only
  through `core/app/native.ts` and the flows' `back()` (`core/flow/walkFlow.ts`). Build with `npm run android:apk` (JDK
  21, Android SDK 36; set `ANDROID_HOME` or `android/local.properties`). `-PsvEdition=greenzone`
  (android:apk:greenzone, android:release:greenzone) gives the test edition its own id, name and APK
  file (`SUPERVILLAINED-greenzone-debug.apk`; the full game's stays `app-debug.apk`), and
  `android/app/build.gradle` stops any build whose web build in `assets/public` is the other edition
  (`<meta name="sv-edition">`): after the edition, `npm run android:sync` before building the full
  game from Android Studio.
- **Which checks**: every change: `npm run build` and `npm test`. Story or maps: `npm run smoke`
  for the touched sub-levels. Gameplay, walks, mini-games: `npm run playtest` (whole campaign,
  about 10 minutes) and read the report; the beat games' TRY AGAIN path is played only by a
  losing autopilot (`npm run playtest -- --from 4.1 --to 4.3 --difficulty crusader --skill 0`).
  Menus, flow, saving, Back, keys: `npm run smoke -- progress menus keys controls` (`keys` also
  loses the parade twice, tries again and goes on); the walk, its screens, the edition's files or
  the viewport (`computeViewport`): also `npm run smoke:greenzone`. Anything visible: `npm run screens` and look at the PNGs.
  A change that must not change behaviour (the BLUEPRINT.md restructure): `npm run lock -- check`
  (scripts/harness.mjs, docs/baselines/README.md); the names scripts reach are in docs/SCRIPT-CONTRACT.md. Android code or config:
  `npm run android:apk`. Known gaps and open bugs: `docs/BACKLOG.md`.

## Conventions

- TypeScript strict, ES modules, `import type` for types (`verbatimModuleSyntax`).
- Grid space: tile (i, j) covers [i, i+1) × [j, j+1); entity positions are floats `gx, gy`.
  Screen: `sx = (gx - gy) * 16`, `sy = (gx + gy) * 8`. Map rows = gy, columns = gx.
- Directions (`Dir8`) are screen-space names: N = up on screen.
- Logic in fixed steps (`update(dt)`), visuals in `render(alpha)`; entities call `savePrev()` at
  the start of each step so rendering can interpolate.
- Game objects (entities, effects, HUD pieces, widgets) extend PIXI `Container` and own their
  sprites and graphics; never pass raw sprites between functions, and never silence a clash with a
  Container member (`override`, `declare`): rename the member (BLUEPRINT.md, rule 3).
- Everything visible in the world goes through the depth-sorted `objectLayer` (props, characters,
  items). Ground decals live in the map renderer / decal layer.
- No new runtime dependencies without a note in `DECISIONS.md`. No CDN resources (offline).
- Sideways (OPTIONS > LANDSCAPE): every screen and HUD must fit a view wider than tall (about
  430 x 200 to 523 x 235 logical, 341 x 211 on a 4:3 tablet, 320 x 198 on a 16:10 one, up to 642 x 270; the view is never
  under 198 tall sideways, nor under 192 wide upright, where the screen has the room). A layout's sideways arrangement is a
  branch on `isLandscape(w, h)`; the upright layout stays as it is (the pixel locks are upright).
  Menus pass their real room to `Menu.layout` (they go in columns when it is short). Check with
  `SV_LANDSCAPE=1 npm run screens`.
- Game text in English, uppercase pixel font. Story text is written uppercase in the scripts
  (values are stored in mixed case and uppercased for display).
- Story maps: digits are markers used by scripts (`'1'`, `ctx.marker('1')`); `S` is the start.
  A missing marker throws — run `npm run smoke` after editing maps or scripts.
- Meter rules live in `systems/campaign/rules.ts` (pure, tested): `fadeSentiment`, `graceTier`,
  `endingNotes`, `ending`. Choices that are big actions take `cost` (Sentiment). Supervillained stops at 99 in the dream and must be 90+ to leave it
  (`supervillainedCap`, `canLeaveDream`; the end of 7.9 holds him until it is).
- Story changes: keep `docs/STORY.md` (and the scene's `source`) in step with the script. Quote a
  chronicle only from an edition listed in `docs/STORY-SOURCES.md`, never invent a quotation or a
  page reference, and mark invented material as ADAPTATION. Renumbering or changing the meaning of
  saved scenes needs a new save version with a migration in `core/state/campaignSave.ts` (see `migrateV1`)
  and a test.
- Scripted characters walk in straight lines (no pathfinding): give `followLeader` paths whose
  segments stay on walkable ground, and test a level with `npm run playtest -- --from 3.1 --to 3.4`.
- A new walk objective the autopilot can't infer from `goal`/`pickups` gets a `pilot` hint in the
  `walk()` definition; a new mini-game gets a `pilot()` strategy. Fights (`fight`) are piloted by
  the walk itself (go for foes, shield up when a ring fills, strike when open).
- Fights are non-lethal (foes are routed, Zampanò is knocked down and retries); sword and shield
  only while he wears the knight's costume. Mark new fights ADAPTATION in `docs/STORY.md`. After gameplay changes run
  `npm run playtest` and read the report.
- After each milestone: `npm run build`, `npm test`, `npm run screens`, look at the PNGs, commit.
