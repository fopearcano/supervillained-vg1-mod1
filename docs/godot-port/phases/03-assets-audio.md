# Phase 03: Assets and audio

**Goal.** Everything the game draws and plays, available by name: the data exported from the TS (maps, plans, themes,
the sprite manifest, the Green Zone level, the brief's strips, the edition lists), the delivered art copied in, the
code-drawn placeholders baked once to PNG, the texture registry with both environment banks, the labelled building
block, the title's frames, the audio engine with music, recorded sounds and the synthesized sounds baked to WAV. The
owner sees every character and hears every sound in a debug APK.

**Needs:** 02. **Size:** about 4,700 TS lines ported and 2,400 lines of tests, plus the exports and bakes. **Two sessions
expected**: checkpoint after step C (commit, push, `STATUS.md` "in progress (step C done)").

## Inputs

- TS files below; `ASSETS.md` (sizes, anchors, sheets, the art banks, sounds and music); `DECISIONS.md` entries
  "Art from ChatGPT, maps by Claude (2026-12-14)", "The Vibrant art and 8 directions pack", "The human cast at 120 px",
  "Art briefs: maps by code, art by the artist"; the banks' `public/environment-ink*/manifest.json`; `src/content/maps/`
  (for the export only); `src/content/levels/level1.ts` (for the export only); `src/greenZoneEdition.ts` (export only);
  `src/ui/story/band/{bandArt,bandWorldArt}.ts` and `src/core/assets/placeholders/*` (for the bakes);
  `scripts/pack_cast_atlas.py` (the cast atlases' JSON format).

## The TS files of this phase (40 files, 8,175 lines)

Each row of `FILES.md` with phase 03: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/core/assets/animationTiming.ts` | 23 | `godot/src/core/assets/animation_timing.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/briefArt.ts` | 12 | `godot/data/brief_art.json` | DATA | written by the art importer (exporter until phase 16) |
| `src/core/assets/build.ts` | 373 | `godot/src/core/assets/build.gd` | PORT | draws nothing: the placeholders come from the bake index (godot/art-baked/index.json, phase 03) |
| `src/core/assets/downscale.ts` | 56 | `godot/src/core/assets/downscale.gd` | PORT |  |
| `src/core/assets/environment.ts` | 469 | `godot/src/core/assets/environment.gd` | PORT | class_name EnvironmentArt |
| `src/core/assets/environmentLandmarks.ts` | 488 | `godot/src/core/assets/environment_landmarks.gd` | PORT+BAKE | rules ported; drawings baked |
| `src/core/assets/gomonaAnimationTiming.ts` | 38 | `godot/src/core/assets/gomona_animation_timing.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/gomonaCharacter.ts` | 4 | `godot/src/core/assets/gomona_character.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/index.ts` | 144 | `godot/src/core/assets/textures.gd` | PORT | TextureRegistry |
| `src/core/assets/manifest.ts` | 599 | `godot/src/core/assets/manifest.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/menomaleAnimationTiming.ts` | 38 | `godot/src/core/assets/menomale_animation_timing.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/menomaleCharacter.ts` | 4 | `godot/src/core/assets/menomale_character.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/nativeCast.ts` | 97 | `godot/src/core/assets/native_cast.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/pixelBuffer.ts` | 133 | `godot/src/core/assets/pixel_buffer.gd` | PORT | needed by the building block only |
| `src/core/assets/placeholders/buildingArt.ts` | 379 | `godot/src/core/assets/placeholders/building_art.gd` | PORT | the labelled block is the live placeholder for any undelivered building |
| `src/core/assets/placeholders/cast.ts` | 155 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/placeholders/critters.ts` | 611 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/placeholders/headGear.ts` | 123 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/placeholders/items.ts` | 261 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/placeholders/props.ts` | 163 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/placeholders/steedArt.ts` | 121 | `godot/art-baked/ + godot/data/manifest.json` | BAKE+DATA | drawing baked; STEED_FRAMES, STEED_SCHEMES, STEED_SCHEME_INDEX, STEED_W, STEED_H, STEED_ANCHOR, STEED_SADDLE exported (steed.gd reads them) |
| `src/core/assets/placeholders/storyArt.ts` | 928 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/placeholders/tiles.ts` | 227 | `godot/art-baked/` | BAKE | code-drawn placeholder art baked to PNG once, not ported |
| `src/core/assets/professorCharacter.ts` | 32 | `godot/src/core/assets/professor_character.gd` | DATA+PORT | tables exported to godot/data/manifest.json; functions ported |
| `src/core/assets/terrainArt.ts` | 185 | `godot/src/core/assets/terrain_art.gd` | PORT |  |
| `src/core/assets/titleAnim.ts` | 208 | `godot/src/core/assets/title_anim.gd` | PORT+DATA | frames extracted from the WebP by scripts/godot/sync_art.py; TitlePlayer ported (used in phase 06) |
| `src/core/assets/titleArt.ts` | 73 | `godot/src/core/assets/title_art.gd` | PORT |  |
| `src/core/audio/bandSounds.ts` | 153 | `godot/src/core/audio/band_sounds.gd` | PORT+BAKE | bucketBark DSP on the decoded bark baked to WAV; BandId (07) is a string union: String here, no class needed |
| `src/core/audio/beatSounds.ts` | 45 | `godot/src/core/audio/beat_sounds.gd` | PORT | synth definitions; sounds baked to WAV by godot/tools/bake_sounds.gd; BeatVoice (11) is a string union: String here, no class needed |
| `src/core/audio/engine.ts` | 418 | `godot/src/core/audio/audio_engine.gd` | PORT | buses, players, ducking; "locked" mode for automation; class_name AudioEngine |
| `src/core/audio/files.ts` | 61 | `godot/src/core/audio/files.gd` | PORT | res:// paths + the trims table |
| `src/core/audio/medievalMusic.ts` | 50 | `godot/src/core/audio/medieval_music.gd` | PORT | synth definitions; sounds baked to WAV by godot/tools/bake_sounds.gd |
| `src/core/audio/patches.ts` | 72 | `godot/src/core/audio/patches.gd` | PORT | synth definitions; sounds baked to WAV by godot/tools/bake_sounds.gd |
| `src/core/audio/storyMusic.ts` | 31 | `godot/src/core/audio/story_music.gd` | PORT | res:// paths + the trims table |
| `src/core/audio/synth.ts` | 125 | `godot/src/core/audio/synth.gd` | PORT |  |
| `src/systems/world/buildings.ts` | 368 | `godot/src/systems/world/buildings.gd` | PORT | the catalogue the labelled block is drawn from |
| `src/systems/world/level.ts` | 214 | `godot/src/systems/world/level.gd` | PORT | types and legend needed by the assets |
| `src/systems/world/map.ts` | 420 | `godot/src/systems/world/map.gd` | PORT | in 03 because terrainArt takes a GameMap; its tests and collision fixtures come in 04 (the row is done then) |
| `src/systems/world/tiles.ts` | 180 | `godot/src/systems/world/tiles.gd` | PORT | types and legend needed by the assets |
| `src/ui/screens/spriteViewerScene.ts` | 94 | `godot/src/ui/screens/sprite_viewer_scene.gd` | PORT | the debug sprite viewer (the owner's first look at the art) |

## Outputs (new, no TS twin)

| Path | What |
|---|---|
| `scripts/godot/dump/data.dump.ts` | the data export into `godot/data/`: `maps/<key>.json` for all 33 stages and the Green Zone (final rows after `structureStoryRows`, width, height, theme, base, apron, buildings, markers), `themes.json` (the `THEMES` palettes, `APRON_BY_THEME`), `plans/city.json` and `plans/venice.json` (buildings, places, spots, lines, says), `levels/level1.json` (`buildGreenZoneRows()` and `LEVEL_1`), `manifest.json` (`CHARACTERS`, `SPRITES`, `ANIMS`, `SHEET_DIRS`, cast keys, costume tables, timings, and the steed's tables `STEED_FRAMES`, `STEED_SCHEMES`, `STEED_SCHEME_INDEX`, `STEED_W`, `STEED_H`, `STEED_ANCHOR`, `STEED_SADDLE`, which `steed.gd` reads: `steedArt.ts` is otherwise baked), `brief_art.json` (`BRIEF_STRIPS`), `green_zone_edition.json`; with a checksum per map |
| `scripts/godot/sync_art.py` | adds the title's frames: the animated WebP decoded with Pillow, cropped as `titleAnim.ts` crops (the first frame's dog plus margin, alpha at least 110), stored at twice the largest title width, with the delays, into `godot/art/title/frames/` and `frames.json` |
| `scripts/godot/bake_art.mjs` | adds the placeholder bakes: for each bank and each palette the game uses (`paletteForChapter` over every chapter and theme, the Green Zone's), the code-drawn textures `buildGlobalTextures` and `buildLevelTextures` make (tiles, path masks, props, items, critters, the cast's fallback figures, head gear, story art), the steed's frames, the exit landmarks' drawings, the band's drawings (`bandArt`, `bandWorldArt`), each as a PNG under `godot/art-baked/<bank>/<palette>/` or `godot/art-baked/common/`, and `godot/art-baked/index.json` (name, file, anchor, trim, the palette key); plus the registry dump: every texture name registered after boot and after each palette's build, with its source (delivered file and region, or baked file) and anchor, into `godot/tests/fixtures/assets/registry_<bank>_<palette>.json` |
| `godot/tools/bake_sounds.gd` | renders every synthesized sound (`patches`, `beatSounds`, `medievalMusic`, the band's instruments) with the ported synth into `godot/art-baked/audio/*.wav` (16-bit, 22,050 Hz) and the bucket bark from `assets/sounds/dog-bark.mp3` decoded by `ffmpeg` to float PCM; `--check` |
| `godot/default_bus_layout.tres` | Master, Music, SFX |
| `godot/src/automation/debug_menu.gd` | adds SPRITES (the sprite viewer, `--debug=sprites --char=<key>`), SOUNDS (every effect and track by name: a development list) and ART (the bank) |
| `godot/src/automation/smoke.gd` | group `textures`: builds the global textures for both banks and the level textures for every palette and building kind the maps use; fails on any missing name (the TS registry's warning) |

## Steps

**A. Data export.** `data.dump.ts` (run by `dump/run.mjs` in the page, the default: the maps it exports are the booted
game's); `npm run godot:dump`; look at a
few files by hand (the city, the Green Zone).
The game reads only the final rows: `structureStoryRows` stays in the TS (the exporter applies it).

**B. Tiles, level and map.** `systems/world/tiles.ts` and `level.ts` (the parser, `LevelData` with a `PackedByteArray`
ground, no exceptions: an error is reported and `null` returned), and `map.ts` (`GameMap`), which `terrainArt` takes;
its tests and collision fixtures come in phase 04, and its row is set to `done` then. Fixture: every map of
`godot/data/maps/` parsed by the TS (`parseAsciiMap`) and by Godot: same ground bytes, props, markers, start, exit.

**C. Bakes.** The placeholder and registry bakes of `bake_art.mjs`; `npm run godot:bake`; look at a contact sheet of
the baked PNGs. The labelled building block is not baked: `pixel_buffer.gd` and `building_art.gd` are ported and draw
it at run time from the catalogue (`systems/world/buildings.ts`, ported here for it), tested against blocks rendered by
the TS for every kind of `CITY_KINDS` and `VENICE_KINDS` in both banks. Port `tests/buildings.test.ts` with fixtures:
`buildingPieces` for every kind, `buildingProblems` for the city, venice, stMarks and lido rows.

**D. Registry and loaders.** `textures.gd` (name to `AtlasTexture` plus anchor; a missing name logs one warning and
gives a white texture, as the TS), the manifest functions over `manifest.json`, `nativeCast` (the cast atlases' JSON),
`build.gd` (delivered art first when its shape and anchor match, else the baked placeholder), `environment.gd` (both
banks, `withEnvironmentArt`, floor designs, `floorFrameForGround`, `paletteForChapter`, diagnostics for `Sv.art()`),
`terrain_art.gd`, `environment_landmarks.gd` (tables; drawings baked), `title_art.gd`, `title_anim.gd` (`TitlePlayer`
over the frames), `downscale.gd`. Loading is synchronous in Godot: keep the TS's "placeholder until loaded" paths only
where they change what a frame shows, and write it in `STATUS.md` if a sequence differs.

**E. Audio.** `synth.gd` (into `PackedFloat32Array`, xorshift noise with 32-bit masks), the definitions
(`patches`, `beat_sounds`, `medieval_music`, `band_sounds`), `bake_sounds.gd`, `audio_files.gd` and `story_music.gd`
(paths under `res://art/music/` and `res://art/sounds/`, the leading-silence trims as a table measured from the files),
`AudioEngine` (bus gains as `busGains`, smoothed per frame; SFX through a pool of players with the 45 ms per-name
throttle, `rate` as `pitch_scale`, `volume`, `delay` counted on the logic clock; loops; music streams paused in place;
`music_position()`; duck; `addSounds`/`addMusic`; a **locked** mode for automation: `play()` returns null and the clock
is null, as under the TS harness). Fixtures: every synth patch rendered by the TS at 22,050 Hz (float32, compared within
1e-6), the `busGains` table, `noteFreq`.

**F. The sprite viewer and the debug menu rows.** `spriteViewerScene` (kind `SpriteViewerScene`), SPRITES, SOUNDS, ART.

**G. Checks, screens, exports.** Smoke group `textures`; screenshots of the sprite viewer for Zampanò, a 120 px man,
the blind Doge and Bagnaskiz next to the TS (`?debug=sprites&char=<key>` captured by `scripts/godot/ts_trace.mjs`'s
harness helpers or `scripts/screenshot.mjs`); APK (version code 30, `port-03`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/audio.test.ts` | 211 | `godot/tests/unit/test_audio.gd` | the chapters' music cases grow with the chapters (08-14) |
| `tests/bagnaskizAnimations.test.ts` | 114 | `godot/tests/unit/test_bagnaskiz_animations.gd` |  |
| `tests/briefStrips.test.ts` | 87 | `godot/tests/unit/test_brief_strips.gd` | edition cases in 06; band strip cases in 08 |
| `tests/buildings.test.ts` | 349 | `godot/tests/unit/test_buildings.gd` |  |
| `tests/castAnimations.test.ts` | 105 | `godot/tests/unit/test_cast_animations.gd` |  |
| `tests/eightDirections.test.ts` | 81 | `godot/tests/unit/test_eight_directions.gd` |  |
| `tests/environment.test.ts` | 327 | `godot/tests/unit/test_environment.gd` |  |
| `tests/environmentAssets.test.ts` | 215 | `godot/tests/unit/test_environment_assets.gd` | STORY_MAPS cases in 04 |
| `tests/exitLandmarkArt.test.ts` | 94 | `godot/tests/unit/test_exit_landmark_art.gd` | LEVEL_1 cases in 04 |
| `tests/landmarkArt.test.ts` | 229 | `godot/tests/unit/test_landmark_art.gd` | LEVEL_1 and prop cases in 04 |
| `tests/level.test.ts` | 53 | `godot/tests/unit/test_level.gd` | parser in 03; LEVEL_1 and GameMap cases in 04 |
| `tests/pixelCast.test.ts` | 88 | `godot/tests/unit/test_pixel_cast.gd` | speaker cases in 07 |
| `tests/sbrimbrulon.test.ts` | 47 | `godot/tests/unit/test_sbrimbrulon.gd` |  |
| `tests/spriteViewerLayout.test.ts` | 37 | `godot/tests/unit/test_sprite_viewer_layout.gd` |  |
| `tests/sprites.test.ts` | 163 | `godot/tests/unit/test_sprites.gd` |  |
| `tests/synth.test.ts` | 39 | `godot/tests/unit/test_synth.gd` |  |
| `tests/tileArt.test.ts` | 80 | `godot/tests/unit/test_tile_art.gd` |  |
| `tests/titleAnim.test.ts` | 36 | `godot/tests/unit/test_title_anim.gd` | frames + delays from sync_art.py; player in 06 |
| `tests/worldPropArt.test.ts` | 25 | `godot/tests/unit/test_world_prop_art.gd` |  |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:dump:check`, `npm run godot:bake:check`, `godot --headless --path godot -s res://tools/bake_sounds.gd -- --check` | all exit 0 |
| `npm run godot:test` | all pass, among them the registry fixtures (every name, source, region and anchor equal), environment parse/accept/reject with the TS warnings, synth renders within 1e-6, the building block's pixels equal to the TS's |
| `--runner=smoke --group=textures` | exit 0, 0 missing textures in both banks |
| `npm run godot:screens -- sprites-zampano sprites-cast sprites-doge sprites-bagnaskiz` + `godot:compare` | sheets looked at; frames, anchors and directions as the TS |
| `npm run godot:apk` | exit 0, verifies |
| `git ls-files godot/art \| wc -l` | 0 (copied art stays out of git; `godot/art-baked/` is in) |

## Send the owner

- The APK (attach), a contact sheet of the baked placeholders and the sprite viewer next to the TS (render).
- What to try: DEBUG > SPRITES: every character, every action, the eight directions, both art banks (DEBUG > ART);
  DEBUG > SOUNDS: every sound and the music; OPTIONS > SOUND, MUSIC and SOUNDS change the levels. Tell the session about
  any sound that is wrong or late.
- The next prompt: phase 04.
