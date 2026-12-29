# Decisions log

Short entries, newest milestone at the bottom. Anything that deviates from or extends `SPEC.md` is here.

## Plan (before M1)

- **Rendering**: PixiJS v8 forced to WebGL (`preference: 'webgl'`), used only as a sprite/graphics
  library. Pixi's ticker is off (`autoStart: false`); our own fixed-timestep loop calls
  `renderer.render()`.
- **Pixel-perfect**: the canvas backing store *is* the logical resolution (≈216 px wide, height
  follows the screen). The browser upscales it by an **integer** factor with `image-rendering: pixelated`.
  `core/display.ts` picks the factor; wide desktop windows are pillarboxed to a portrait aspect.
- **Loop**: 60 Hz fixed logic step with an accumulator, render interpolation via `prev*` positions.
- **Scenes**: a stack (`core/scene.ts`); overlays such as Pause are pushed over the game.
- **Systems**: small classes with pure logic (tested with Vitest); entities own their Pixi views.
  No ECS.

## M1 — Scaffold and movement

- **Dependencies**: runtime = `pixi.js` only. Dev = `typescript`, `vite`, `vitest`, `playwright`
  (pinned to 1.63 to match the browsers preinstalled in the dev container).
- **Font**: Press Start 2P (OFL) taken from the `@fontsource/press-start-2p` npm tarball and committed
  as `src/assets/fonts/PressStart2P.woff2` + `OFL.txt` — bundled by Vite, no runtime CDN and no
  npm dependency.
- **Pixel text**: `ui/pixelText.ts` bakes text into a small canvas texture. Glyphs are rendered once
  at 8 px and **thresholded to 1-bit alpha** (`ui/pixelFont.ts`), so text is crisp at any integer
  scale. Effects (outline, glow, shadow, per-span colors, justified paragraphs) are drawn with
  pixel offsets. Re-rendered only when the text changes.
- **Iso conventions**: tile (i, j) covers grid [i, i+1) × [j, j+1); its top vertex is
  `gridToScreen(i, j)`. Diamond textures are rasterized by pixel-center test (`insideDiamond`), which
  tessellates with no gaps or overlaps (unit-tested).
- **Movement**: the joystick vector is screen space; `screenDirToGrid` is the inverse projection, so
  on-screen motion is exactly parallel to the stick. Speed is normalized in **grid units** (world
  speed is constant; moving vertically on screen looks slower in pixels, as perspective implies).
  Analog: light tilt = slow walk, past 82 % = run. Keyboard: walk by default, **Shift = run**
  (extension, the spec lists no run key).
- **Facing**: 8 directions defined on the ground plane as seen by the camera. Diagonals (NE, SE, ...)
  are the iso grid axes (≈26.6° from horizontal on screen). Sprites are generated for all 8.
- **Depth sorting**: by `gx + gy` of the contact point + small per-object bias, tie-break by `gx`
  then stable id (`iso/depth.ts`). Applied through `zIndex` of visible objects each frame.
  Occlusion fade: a tall object drawn after Zampanò whose sprite box overlaps his fades to 42 %.
- **Level format**: ASCII rows (= gy) × columns (= gx) + metadata in a TS file (`levels/level1.ts`).
  Legend extensions: `,` tall grass, `F` drinking fountain (`W` is a puddle), space = void.
  `loadLevel()` dispatches on `source.format`; `'tiled'` is reserved and throws for now. Every
  loader returns the same `LevelData` shape.
- **Level 1 layout**: 72×72 map, start at the bottom corner and exit at the top corner, so walking
  the path goes *up* the portrait screen; the path zig-zags left/right (~160 tiles ≈ 70 s of pure
  walking, 2–3 min with gameplay). Generated once with a throwaway script, then committed as plain
  ASCII — it is meant to be hand-edited from now on.
- **Bushes are walkable** (slower), so Zampanò can poop *in* bushes as the spec suggests. Trees,
  poles and fountains are solid circles; forest `#` and void are solid squares. Collision is done
  in grid space (circle vs squares/circles) with sliding.
- **Camera**: exponential follow + look-ahead + slight sinusoidal "handheld" sway, clamped to the
  walkable area plus a 4-tile margin. The clear color is dark forest green so map edges never show
  black.
- **Placeholder art**: drawn by a tiny software rasterizer (`assets/placeholders/pixel.ts`, writes
  into an `ImageData`), then packed into 1024-wide atlases so Pixi can batch everything. Characters
  use one parametric quadruped drawer for all 8 directions × 10 animations. Zampanò's frame is
  40×40 (the dog is ~30 px wide) — bigger than the 32 px minimum for readability on phones.
- **Debug hooks**: `window.__sv` (scene access, teleport, debug state) and `?debug=sprites&char=…`
  sprite viewer. `npm run screens` drives the game with Playwright for verification screenshots.

## M2 — Core loop and HUD

- **Zone health** is literally "clean playable tiles / playable tiles" (a tile is clean while its
  dirt < 0.3). Because Level 1 has ~1,700 playable tiles, the stars use a zoomed-in scale:
  80 % clean → 0 stars, 99.5 % → 5 stars (`ZONE` in config), **floored** to half stars so even
  one path poop is visible in the HUD.
- **Pollution**: poops stamp dirt with a radial falloff (max-blend, never additive). Footprint by
  surface: bush/tall grass = small, grass = medium, path = large. Unattended poops slowly
  **spread** (radius ×1.45 over 35 s) until a pee neutralizes the pile (+100 "CLEAN!").
- **Pee** spreads outward over its duration like paint (Splatoon-style), cleaning dirt and leaving
  a short "re-greened" highlight. Marking = a vertical object (tree/pole/bush/fountain) within
  ~1 tile: bigger radius, leg-lift, +150. With no charges the button just shows "EMPTY!".
- **Digestion**: the poop happens when the 3 s warning expires, but waits while Zampanò is busy
  (peeing, drinking) so actions never overlap. Overflow from extra treats carries over.
- **Drinking** is automatic when stepping on a puddle or next to a fountain and a charge is missing
  (short animation, 1.5 s cooldown).
- **Lives**: starving costs a life, refills hunger to 50 and gives 2 s of invulnerability.
- **Events**: gameplay emits typed events (`core/events.ts`); FX (and later audio) subscribe, so
  rules stay free of presentation code.
- **HUD**: drawn with crisp 1 px rects (no stroked shapes). Text uses a 1 px self-colored glow plus
  a dark drop shadow for readability over bright grass (a 2 px glow smeared the 8 px font).
  Radar is screen-aligned (dots are screen offsets), exit shown on the rim when out of range.

## M3 — Scenes

- **Flow** (`scenes/flow.ts`): the GameScene always sits at the bottom of the scene stack; Title,
  Briefing, Pause, Level End and Game Over are overlays pushed on top (the level stays visible
  underneath, as in the video). The Title blurs the frozen level (`BlurFilter`), the Briefing shows
  the HUD dimmed behind the rules text.
- **Glitch filter** written now (one custom GLSL filter: slices, RGB split, scanlines, sepia,
  flash) because the title needs a glitch entrance. Used full-screen for transitions and attached
  only while a transition plays. Note: uniforms shared with the vertex shader are declared `highp`
  in the fragment (precision mismatch otherwise breaks the program on some GPUs).
- **Briefing text** is the spec's sentences, one colored paragraph each (orange / green / red /
  cyan / yellow), fully justified *including* paragraph ends like the video, at 2x scale when it
  fits, else 1x.
- **Level end**: "GOOD BOY!" + stats, stars popping one by one, time bonus, star bonus, total;
  tap skips the animation. Final health applies the PEES < POOPS penalty before computing stars.
  With a single level, NEXT is replaced by TITLE (the flow already supports more levels).
- **Records**: per level best score, best stars and best time are kept independently; coins
  accumulate across runs (also on game over) for the future shop.
- **Auto-pause** on `visibilitychange` (hidden) and window `blur`. Esc / MENU toggle pause.
- Scene changes clear queued input so the key that confirmed a menu can't also trigger a pee.

## M4 — Threats and bonuses

- **Cats** sit until Zampanò is within 5 tiles, then flee: every 0.18 s they score 16 directions
  (moving away + momentum + open space ahead − blocked tiles) — simple, cheap, and they slide
  around trees. Cats run faster than Zampanò walks but slower than he runs; barking at a cat
  startles it (it freezes and hops for 0.8 s), which is the trick to catch one. +5 coins, +250.
- **Balls**: pull strength falls off with distance; walking can't escape near the ball, running
  can. Touching it starts a 2 s uncontrolled fetch run, −8 hunger and +5 s on the timer.
  A pulsing ring converging on the ball shows the magnet area.
- **Spawns** are timed per level (`spawns.cats/balls`: first, interval range, max) and placed
  4–8 tiles from Zampanò, preferably *ahead* on the walk (closer to the exit).
- **Under attack** (`AttackDirector`, pure logic): starts when health < 95 % (cooldown 25 s) or once
  at 55 % of the walk (scripted, level metadata). Ends only when Bagnaskiz has fled **and** health
  is back above the threshold (+0.4 % hysteresis); until then the HUD says "PEE TO HEAL THE ZONE!".
  Effect intensity = 0.35 + deficit / 8 % (capped at 1): sepia/brown palette shift, scanlines and
  random glitch bursts on the world layer only (HUD stays readable).
- **Bagnaskiz** retargets every 2.5 s to the cleanest spot near Zampanò (sampled), stamping a
  pollution trail every 0.22 s. Bumping into Zampanò knocks him back and costs 6 hunger. Barks hit
  when the wave reaches him (range 2.8 tiles, ±43° cone in the facing direction); 3 hits → he flees
  (+400) and fades out.
- The bark sound wave is drawn as three `)` arcs (ground-plane arcs projected to the iso view)
  travelling along the facing direction.

## M5 — Polish and balancing

- **Audio**: own sfxr-style synthesizer (`core/synth.ts`, pure and unit-tested). Every SFX is a
  recipe in `fx/sounds.ts`, rendered once into an `AudioBuffer` at 22 kHz on first use, then played
  as a buffer source (cheap on phones, no audio files). The music loop (8 bars, C–Am–F–G, square
  lead + triangle bass + noise hats) is rendered once after the first tap. The `AudioContext` is
  created/resumed on the first gesture (autoplay rules) and suspended in the background. Music is
  ducked during pause, "under attack" and the level end. Master volume (25/50/70/100 %) and mute
  are in the pause menu and saved.
- **Juice**: squash & stretch spring on Zampanò (treat, poop, bark, cat), screen shake (poop, hurt,
  bark, hit), geometric particles on treats, footstep dust when running, leaves in bushes/tall
  grass, splashes in puddles, HUD values blink when they change.
- **Marking bonus is paid once per object** (re-peeing the same tree is a normal pee), otherwise
  standing next to a tree and spamming PEE was the best strategy.
- **Level 1 rebuilt bigger (96×96)**: a bot showed the first map could be crossed in ~48 s by
  cutting across lawns. Any path that only goes "up" the screen has the same grid length
  (≈ 2 × map size), so the map grew instead. Shortest walk ≈ 75 s at walking speed; with treats,
  peeing, cats and the Bagnaskiz fight a run lands at 2–3 minutes. Par time 180 s.
- **Speeds** slightly lower (walk 2.2, run 3.8 tiles/s) — a Maltese is small, and the camera has
  more time to show what's ahead. Cats (3.1) and the magnet (3.2) sit between walk and run.
- **Hunger drain raised** (idle 0.9, walk 1.5, run 2.3 per second): walking straight to the exit
  without eating now starves, so treats (and therefore poops) are part of every run.
  `tests/balance.test.ts` runs a bot through Level 1 to keep these numbers honest.
- Bagnaskiz trail slightly thinner (radius 0.95, every 0.25 s): one attack now costs about one star
  if left alone instead of two.

## M6 — Android

- **Capacitor 8** (`@capacitor/core`, `@capacitor/android`, dev `@capacitor/cli`): the official,
  minimal way to ship the Vite build as an APK; no Capacitor plugins are used.
- `appId` is `com.zampano.supervillained` (placeholder: change it before publishing anywhere).
- **Portrait lock** in the manifest; **immersive fullscreen** and **keep screen on** in
  `MainActivity.java` with AndroidX `WindowInsetsControllerCompat` (bars reappear with a swipe).
  The display cutout is left in its default mode so the HUD never sits under a camera hole.
- **Back button** without the `@capacitor/app` plugin: an `OnBackPressedCallback` in
  `MainActivity` fires a `svback` window event; the game toggles the pause menu (ignored on title
  and result screens, so Back never kills a run by accident).
- **Icons and splash**: generated pixel-art Zampanò face (legacy, round and adaptive icons, black
  splash screens) by `scripts/gen-android-assets.mjs`, a dependency-free PNG writer.
- Verified in the dev container: `assembleDebug` succeeds with JDK 21 + SDK platform 36
  (≈4 MB APK, portrait, assets and font bundled).

## VG1 — The story campaign (from "Supervillained — VG1 implemented")

The PDF is a narrative design (8 levels, 42 sub-levels, characters, systems, sources). It says
itself that it "is not a playable build"; this phase turns it into one, on the same engine.

- **Two modes**: the title menu now offers **STORY** (the VG1 campaign, "The dream of the cross")
  and **ARCADE: GREEN ZONE** (the original SPEC level, unchanged and still tested by m1–m6).
- **Shared world**: the arcade `GameScene` was refactored around `world/world.ts` (map, map
  renderer, depth-sorted layers, camera, entities). Story stages use the same class, so movement,
  collision, occlusion, camera and art are identical in both modes.
- **Stages are ASCII maps** (`story/maps.ts`, 19 maps) parsed by the same parser with two options:
  `base` (ground under props/markers) and `requireExit: false`. Legend extensions: grounds `_` floor,
  `:` stone, `-` sand, `*` snow, `~` deep water (solid), `%` wall (solid), `^` dock, `+` carpet;
  props `C` column, `D` desk, `K` shelf, `H` house, `N` tent, `G` galley, `R` rock, `U` statue,
  `X` crate, `Y` palm, `A` altar, `M` stall, `O` throne, `V` vine, `Q` gate, `Z` bones, `L` table;
  digits `0–9` are script markers. Each map names a **theme** (palette swatches per ground/prop).
- **Look**: "pastel for the Jerusalem dreams, full colour for the Greek world" — each theme is a
  palette; level atlases are rebuilt per palette and the last two are kept (memory on phones).
- **Scripts are data**: a sub-level is an array of `Step`s (`story/steps.ts`: `say`, `ask`, `card`,
  `stage`, `move`, `walk`, `mini`, `branch`, `blackHoleIn/Out`, …) run by `StoryScene`. Steps can
  `interrupt` (caught by a guard, nerve broken) and `insert` (branches, runtime-built walks).
  Scripts are rebuilt on every play (closures hold per-run state).
- **Dream walk** (`story/walk.ts`): one configurable step covers reach / collect / wonder hunt /
  stealth (sight cones with line of sight; bushes hide) / chase / **pace** (7.3 and 8.3: a nerve
  meter replaces health; full stick = "do not charge", moving back = "do not turn back", standing
  still drains too; Supervillain full = "unshakeable", drains at 40 %) / **thirst** (6.4: the lake
  recedes whenever you get close) / **scramble** (8.1: controls rotate, then settle near the goal)
  / **fire** (7.4: spreading flames that push you back).
- **Mini-games** (`story/minigames/`): rhythm (3.3 weeping, 4.1 parade), ladders (5.2 rehearsal,
  7.2 real assault), calm rescue (4.2), toy catapult (6.1), tug of war meant to be lost (7.7),
  euphemism letter (5.4), rumour ordering (6.2). They hide the stage and draw their own screen.
  (Superseded 2026-12-12: the games as they are now are in "The mini-games finished"; the
  weeping and the 7.2 ladders are gone, and the beat games draw over the stage.)
- **Systems as rules** (`campaign/state.ts`, unit-tested): meters Commozione 20, Supervillain 10,
  Grace 70, Standing 50 (max 100). "An unmoved Zampanò cannot act": the preacher's sermon (2.3)
  spends Commozione. Forms: breaking a rule (dice, Friday meat) costs Grace even when absolved.
  Dissent costs Standing, never the level. The **Meraviglia book** (pause menu / story menu)
  lists meters, values, marvels, items, shards and the "remembered" line of each dream scene.
- **Unlocking**: level 1 is always open; a level opens when the previous one is complete *or* when
  its memory shard was picked up in the Professor's study (1.2). Progress is saved after every
  sub-level (localStorage key `story`).
- **Costumes**: plain → rag cross (1.5) → knight (2.5); the dream stages dress him with the best
  unlocked one, Greenzone stages (1.x, 8.x) in his own fur ("armour is costume").
- **Ending**: decided at 7.8 by doing, not by a menu — bark three times at Jack to enforce the oath
  ("no woman touched") or walk on to the common pile. `flags.oath === 'enforced'` → THE KNIGHT
  (Bagnaskiz turns in 8.3 and ends in the rest home); otherwise THE ALPHA-DOG (he steps aside and
  smiles: the offer stands). Both end with "YOU HAVE BEEN SUPERVILLAINED" and the 8.4 scene.
- **"The goal not reached"**: after 7.8 a JERUSALEM / LOADING… card never loads; 8.3 opens with the
  PDF's "We were going to Jerusalem … It was pastel." exchange.
- **Comradeship carries over**: not laughing at the wake (6.6) changes Confusione's line and adds
  Supervillain at the breach (7.7).
- **8.2**: each marvel in the book becomes an object at home (`campaign/home.ts`, e.g. the
  Hippodrome → "THE RUG (IT IS A RACETRACK)"); up to six are placed by hand, the rest are counted.
- **8.4**: the 1.4 dialogue wheel returns with one right option ("NOBODY. I WANTED YOU TO THINK
  SO."), shown locked — he still fails to pick it.
- **Interpretations where the PDF leaves a choice**: black holes 7.5 has no named value, so it
  gives "A dream embraces nothing"; 8.3 gives "Resistance" (board: the ending as "resistenza");
  7.3 and 7.8 give "Physical courage" and "Kept oaths" from the "being a knight" table. The
  optional Jack race ("honour against craft") is not implemented. Marvel and home-object names
  are short paraphrases of Clari's catalogue as quoted by the PDF; no outside history was added.
- **Characters**: all cast members are generated placeholders on the same quadruped drawer
  (hats, marks, costumes, eyes, topknots), built lazily on first use (`ensureCharacters`); a
  dialogue portrait for a speaker who is not on stage is generated on demand.
- **Music**: a second synthesized loop, `medieval` (modal melody over a drone), for the dream;
  `chip` stays for the Greenzone. No audio files, still offline.
- **Text**: notices and world popups now wrap to the screen width; choice rows grow with their
  wrapped labels; cards double their size only when every line fits 12 glyphs.
- **Bug fix (all modes)**: PixiJS uploads a `CanvasSource` on `resize` *before* resizing the canvas
  element, so a text that grew in one dimension and shrank in the other uploaded a stale canvas
  into a smaller texture ("GL_INVALID_VALUE: offset overflows"). `PixelText` now grows first and
  shrinks in a second call.
- **Testing**: `tests/campaign.test.ts` (state rules, 8 levels / 42 sub-levels numbering, every
  script builds, every map parses, every awarded marvel has a home object) and
  `npm run smoke`, a Playwright run that plays every sub-level start to finish by skipping steps
  (`StoryScene.debugSkip`) and fails on page errors, missing textures or GL errors.

## Playability and systems pass

- **Autopilot** (`story/autopilot.ts`): an in-game player for automated playtests. It plays through
  the same inputs a person uses (movement vector override and injected taps on `Input`, never by
  calling game logic): confirm on dialogue, a policy for choices (first / last / random; a prompt
  seen again gets the next option, so loops end), Dijkstra paths that avoid what guards can see
  (it waits on a safe tile while a cone passes), hostile animals and fire, walking pace for pace
  walks, scrambled-control compensation after a human-like reaction delay. Each mini-game has its
  own strategy with `skill`-based error (rhythm timing noise and wrong gestures, tapping rate,
  ladder dodges, catapult timing). Steps opt in with an optional `pilot()` method.
- **`npm run playtest`** plays the whole campaign (1.1 → ending) at accelerated speed and writes a
  report (`docs/PLAYTEST.md`): game seconds, restarts, times caught, nerve broken, mini-game
  results and the meters after each sub-level. It fails if a sub-level cannot be finished.
  `StoryScene.metrics` counts restarts for every player, not only the bot.
- **What the first playtests showed**: everything was winnable, but Commozione reached 100 by 3.3
  and stayed there, ladders took 4-5 s, and 2.1 (the beasts) was the only walk that kept
  restarting. Fixes:
  - **The feeling fades**: every dream sub-level (levels 2-7) starts with 2 less Commozione;
    weeping gives 1 per correct beat, the weeping rounds 6, marvels 3 (5 in 7.8). (Superseded
    2026-12-12: the weeping game is gone, and `STORY.WEEPING` and `WEEP_HIT` with it.)
  - **An unmoved Zampanò cannot act**: the big actions cost Commozione and are locked without it
    ("TOO UNMOVED: NEEDS 10 COMMOZIONE"): atoning at the emir's table (8), speaking up at Zara
    (10), serving the saint unpaid (10), the vigil at the wake (8), defying the emperors (10),
    each bark at Jack at the sack (5; the 7.8 marvels refill exactly enough). A choice never
    dead-ends: if every option is out of reach, the costly ones open.
  - **Standing decides who walks beside him**: in 7.3 Sbrimbrulon always, the count of Saint-Pol
    from Standing 45, Flanders (shamed back to the front) from 65; on the lawn in 8.3 Confusione
    always, Sbrimbrulon from 35, Watson crosses over from 60. Each companion beside him removes
    some of the pace pressure.
  - **Grace shows**: the 8.2 altar glows (≥70), is crooked (≥40) or is made of chew toys, and
    the ending card adds a Grace line and a Standing line.
  - **Ladders**: 18 rungs (5.2) and 30 (7.2), stones every 0.55 s in the real assault, at most one
    rung per 0.12 s however fast he taps. (Superseded 2026-12-12: 5.2 alone, 16 rungs; the 7.2
    assault, its axe-men and `SPAWN_HARD` are gone.)
  - **2.1**: checkpoints after the first stretch and near the end; the bear and the hound are a
    little slower.
  - Result: two full runs (skill 0.7 / knight / first choices, and skill 0.4 / alpha / random
    choices) finish all 42 sub-levels with at most one restart each; Commozione now moves
    between roughly 10 and 60.
- **Tuning moved to `config.ts`** (`STORY`): sight cones, pace, thirst, scramble, fire, rhythm,
  weeping and parade, ladders, tug of war, calm, catapult, rumour, costs, companion thresholds,
  Grace tiers, text speeds, autopilot. Per-scene numbers (a walk's pressure, a ladder's rungs)
  stay in the chapter scripts, which are level data like the maps. (Superseded 2026-12-12: the
  weeping values went with the weeping game; the calm and catapult ones were already gone, so none
  of the three is left in `STORY`.)
- **Quality of life**: text speed (slow / normal / fast / instant) in the story pause menu, saved
  with the settings; a level's sub-level list from the story menu, where any finished scene can
  be replayed on a copy of the campaign (nothing is saved, the card says so); the Meraviglia book
  pages by real text height, with an icon per section and an "AT HOME" section first.
- **Bugs found on the way**: changing stage inside a sub-level destroyed the scene's own particle
  and popup layers (crash at the next burst; it surfaced as soon as the bot played everything);
  a catapult shot could break every glass with shots to spare and the game then waited forever.
- **Review fixes**: RESTART SCENE no longer fades Commozione a second time (only a fresh visit
  does); only companions who actually fell in beside him (following him) ease the pace pressure,
  not bystanders on the path who stayed back for lack of Standing; the autopilot's `skill` URL
  parameter is clamped, its timers use the real step length, and its tuning lives in
  `STORY.PILOT`; the Meraviglia book builds each line's text once; scene titles in the level list
  keep a complete last word when shortened.
- **Title screen**: SUPERVILLAINED is the logo, always on one line, as big as fits. It is drawn
  with its own bold 6×7 pixel lettering (`ui/logo.ts`, same chunky style as the game font but
  narrower), so it fits at double size on ~200-px phones (186 px) and grows on wider screens;
  outline, drop shadow, soft glow and a small vertical gradient. CRUSADER is the edition title
  under it (the story menu reads "SUPERVILLAINED: CRUSADER"). The footer reads
  SUPERVOID EDITIONS, dimmed, at the pixel font's smallest crisp size.
- **App icon and logo**: the logo supplied by the user (a blue pixel brush shape) replaces the
  generated Zampanò face. Its cream background was white-balanced to pure white and it was
  cropped to the shape (`branding/logo.png`); every launcher icon, the splash screens (now white
  with the logo in the middle) and the web icons are derived from it by
  `scripts/gen-android-assets.mjs`, still dependency-free (a small PNG decoder and an
  area-average resize). The whole shape is always visible: it fits the square icon, the circle of
  the round icon and the adaptive icon's safe zone.
- **Recorded music and sounds** (uploaded to `assets/` on `main`) replace the synthesized ones they
  correspond to, and the old chiptune loop is removed (table in `ASSETS.md`). This departs from the
  SPEC's "zero mandatory assets": the files ship in the repo, so the game still runs offline right
  after cloning. Sound effects are decoded once into buffers (leading silence skipped); the two
  music tracks are streamed through an `<audio>` element routed into WebAudio (decoding the 4-minute
  track whole would take ~80 MB on a phone), so mute, volume and ducking still apply; music pauses
  in the background. Readings where the file name left a choice: `pees-drop` is the pee itself and
  `pees-collect` the refill at water ("collect" like `food-collect`); `water` is stepping into a
  puddle; `siren` loops under the "under attack" alarm until the attack ends (and is the fire alarm
  in 7.4); `laser-eyes` is Bagnaskiz's hit on Zampanò. There was no file for the dream, so levels
  2-7 keep the synthesized medieval loop. Capacitor already lets media play without a fresh tap,
  so music changes work inside the app, and there the audio starts at launch so the intro music
  plays on the title without a tap. Browsers forbid sound before the first tap, so on the web it
  still starts with the first touch or key.
- **RUN is a button, and it costs energy.** Running used to happen by pushing the joystick all
  the way (or holding Shift). Now it is a third touch button, RUN (above PEE and BARK; Shift or K
  on a keyboard), held while moving. Running spends an energy meter drawn as a ring around the
  button (`ENERGY` in `config.ts`: a 5-second sprint from full). It refills while walking or
  standing, slower in the arcade while Zampanò is hungry, and once it is empty he is "TIRED!" and
  can't run until it is back to 35%. The joystick now only walks, at any push. In the story the
  button is hidden in walking-pace scenes, scripted runs in cutscenes cost nothing, and the
  autopilot holds RUN when it wants to run; the full playtest still wins every sub-level.
- **Faster Zampanò, more treats.** Walking 2.2 → 3.4 and running 3.8 → 5.8 tiles/s (in two
  steps). What depends on those speeds keeps its meaning: the ball's pull still beats walking near
  the ball but not running, Bagnaskiz chases slower than a walk, cats (3.9) still need a run to
  catch, and hunger drains in proportion, so a tile walked costs the same as before and not eating
  at all still loses a life. Level 1 has 44 treats instead of 30 (closer spacing). The shortest
  walk is about 48 s instead of 74 s, and food is much easier to find.

## VG1 level design, revision 2 ("Supervillained VG1 — Levels implementation 2")

The second PDF rewrites every sub-level (same 8 levels, 42 sub-levels). The scripts in
`campaign/chapters/` now follow it scene by scene; where it supersedes the first PDF, it wins.

- **New engine pieces** (all reusable): `followLeader()` (he follows his father, Sbrimbrulon, the
  bread seller, a bolt of cloth, the Doge's banner; the leader waits when he lags), `lullWalk()`
  (a voice fills the air, then pauses: only what he does in the lull is heard — 2.3 Fulk, 3.3 the
  trumpets of San Marco, 7.8 the looting; the PDF's "learn to wait for another voice"),
  `carry()` (a label over his head: red cloth, the collecting bowl, the vote, a message, the
  sail, a crate), hidden goals found by ear (`goal.hidden` + `sounder()`: 7.5 the previous room,
  7.7 the rattle of mail), scene overlays (`visor` for 1.1's slipping helmet, `fog` for 7.4's
  smoke, `bleach` for 6.4's desert and 7.1's saturated city), a boat mini-game (4.2), a rowing
  rhythm (4.5), the tug game reused for rowing the prince (7.1).
- **The neighborhood** (`neighborhood` map, levels 1 and 8): home and study, Jack's garden gates,
  the common lawn and the band's water bowl, Jack's next opening, the hedge with its gaps and the
  longer lower lane, Santina's garden gate. New art: a garden gate prop (`J`) and the water bowl.
- **Removed or changed from the first version**: the memory shards no longer unlock later levels
  (levels open in order); 1.2's sniffed "scraps of the lecture" live in the book in their place.
  Standing no longer decides who walks beside him (7.3 and 8.3 follow the PDF: Pierre, Saint-Pol
  and Flanders in 7.3, Sbrimbrulon and Confusione in 8.3); it still shapes the ending notes. 7.3's
  nerve gauge now measures staying level with Pierre's shoulder. The 6.1 catapult is now about
  whisking the glass away before the shot lands. 8.1 has no chasing hound.
- **Hard cuts** (4.3–4.5, 6.3–6.5, 7.5) keep the black-hole cards and their values.
- **Endings**: 7.8 is "call the oath in a lull" or "stand silent while Niketas calls it". Both
  leave the girl with her family; the book records his own words or Niketas's, and 8.2 reads it
  back. Internally the endings are still `knight` / `alpha`; the screen now says THE KNIGHT or
  THE WITNESS (staying silent is not villainy in this version: Bagnaskiz steps aside either way).
- **8.4 ends on a cut**: no answer wheel; the PDF says to cut before he finds an answer.
- The autopilot plays all of it (`npm run playtest`, new `--to` option for one level); three full
  runs (both endings; first, last and random choices; skill 0.4–0.9) finish every sub-level.

## One game: the Green Zone walk is Level 1, not a separate mode

The arcade "Green Zone" and the story were two modes on the title screen. They are one game now:
the dog walks the Green Zone, falls asleep, dreams the crusade and wakes up supervillained, no
longer bullied in the Green Zone.

- **1.0 The Green Zone**: the SPEC walk is the first scene of Level 1 (`greenZone: 1` on the
  sub-level; `StoryFlow` hands it to `Flow.playGreenZone`). Briefing → walk → level end with
  CONTINUE into 1.1, which opens with him dozing off on the lawn after the walk. RETRY replays the
  walk; game over offers RETRY. Coins from the walk go to the story's purse. Numbered 1.0 so the
  PDF's 1.1–1.5 keep their numbers. Saves made before this count 1.0 as done if 1.1 is.
- **Title**: NEW GAME (asks before wiping a saved story), CONTINUE (the next unfinished scene; the
  label under the menu says which; always yellow, and with no save it starts the story), OPTIONS (sound, volume, text speed,
  LEVELS for replays, the Meraviglia book), QUIT. The story's pause menu now quits to the title.
- **QUIT**: on Android it closes the app through a tiny local Capacitor plugin (`QuitPlugin.java`,
  registered in `MainActivity`; `src/core/native.ts` uses `@capacitor/core`, already a
  dependency). A browser tab cannot close itself, so the web version shows a goodbye card. The
  phone's back button on the title also quits.
- The autopilot does not play the walk (it marks 1.0 as done and goes on); the screenshot
  scenarios m1–m6 play it, now starting from NEW GAME.
- **Music follows what the player is doing**: the intro music plays on every screen meant for
  reading (title, cards, briefing, score, the Professor, the ending); a level's own music (Green
  Zone or medieval) starts only when the play starts. Each track resumes where it was paused
  instead of restarting from the top.
- **Title page**: the SUPERVILLAINED logo and CRUSADER sit at the top; Zampanò's portrait
  (`assets/starting-page-images`) over the buttons, 1/3 of the screen wide (the "You've been
  supervillained" logo that sat under them moved to the end of the levels: see below); the
  blurred Green Zone behind is an old dirty film (fine grain, a slight brightness flicker, faded
  warm colors, darker edges, two thin vertical scratches that stay put, drift and break up, dust
  specks that change every film frame, the picture jumping a pixel now and then) that glitches
  only now and then (every 3.5 to 8 s, short and mild: a constant strong glitch was annoying),
  mostly vertically (`fx/titleGlitchFilter.ts`: columns tearing up and down, a vertical RGB
  split, rolling, tall corrupted blocks, vertical bars, a few horizontal tears). Tuning:
  `TITLE.GLITCH_*` and `TITLE.FILM`. The stack
  is laid out as below ("Title page layout").
  The pictures are scaled in the browser (step-by-step halving, crisp alpha) to the logical
  resolution, so they match the pixel art at any screen size.


## Sprite update 1: delivered character art, the old art kept

`Supervillained-vg1-sprite-update-1.zip` (uploaded to main, kept as delivered, now in `zips/`)
brings sheets for Zampanò (new run), Bagnaskiz, Sbrimbrulon, Jack, Watson and Confusione, a
`tired` animation for Zampanò and a RUN icon. Wired as its README asks (sheets in
`public/sprites/`, `sheet:` in the manifest), with these choices:

- **The replaced art is kept as the old version, never deleted.** `public/sprites/old/` holds the
  procedural art each sheet replaced, frozen as PNGs in the same layout by
  `npm run sprites:old` (it draws them with the game's own generator, which stays in
  `src/assets/placeholders/`). OPTIONS > ART: NEW / OLD switches between them at once and is
  saved; `?art=old|new` for tests. The old art keeps its RUN chevrons and its dialogue name
  colors; the new art gets name colors that match it (Sbrimbrulon rust, Jack pink, Confusione
  orange).
- **Tired**: Zampanò pants (the delivered `tired`, its own sheet via `animSheets`) while he
  stands still with the energy emptied, until RUN is available again. It is new-only: the old art
  (and a sheet without the rows) shows the idle frames.
- Every character with a sheet is loaded at boot (≈150 KB of PNGs), because a sheet loads
  asynchronously and a story scene spawns its actors at once; the rest of the cast is still
  generated on demand.
- The costumes (`zampanoCross`, `zampanoKnight`, `bagnaskizMarshal`, `bagnaskizEmperor`) were not
  in the update and stay procedural in both versions.
- `tests/sprites.test.ts` checks every sheet's size against the manifest layout, the old ones
  included.

## "You've been supervillained" at the end of every level

The logo left the title page. It now marks the end of each level, before the level's final info:

- **When**: the Green Zone walk (1.0) before its score card, and every story level (1 to 8) before
  the Professor's aside (so Level 1 has it twice: after the walk and after 1.5). Not for replays
  of a single scene, not for the autopilot.
- **How**: it appears at once, over the frozen last frame (dimmed): twice its size snapping down
  to it in 0.12 s with a decaying thump, a white flash, a shake, the glitch sound with a bark, and
  a burst of sparkle and star sprites flying out of it; a pale halo pulses behind. It holds 2.4 s
  (a tap skips it after 0.45 s), then the final info. All numbers in `config.ts` (`SUPERVILLAINED`).
- The title page keeps its portrait, buttons and glitch; with the logo gone the stack sits a bit
  lower.

## Title page: the animated portrait

The portrait over the title's buttons is now `Zampano-Samemala-2.gif` (44 frames, about 2 s,
1024 × 1536), animated. A browser draws only one frame of a GIF into a canvas, so the frames are
decoded with WebCodecs' `ImageDecoder` (built into Chromium and the Android WebView; no new
dependency), halved down to 256 px, cropped to the dog (the union of the frames' opaque areas, so
it fills the same width as the old portrait), scaled to the title's width with crisp edges and
packed into one texture; each frame keeps its GIF delay. Decoding starts at boot and takes a few
hundred ms; until then the title keeps the portrait's place (`TITLE.DOG_ASPECT`) so nothing moves
when it appears. Where `ImageDecoder` is missing the first frame is shown still. The old portrait
is kept as the old art (OPTIONS > ART: OLD), like the replaced sprites. SUPERVOID EDITIONS is
green.

## Title page: GLOSSARY and the publisher link

- **GLOSSARY** (violet, before QUIT) opens a floating paper card over the title (which keeps
  animating behind it, without input): the dictionary entry of "supervillain, supervillained" as
  given (headword, pronunciation, a) noun, b) verb). The b) verb ("to grow up strong; to get
  character"), the sense the game is about, is circled by hand in red, as in the source image: the
  ring draws itself when the card opens; the noun is in a faded ink. The text follows the game's
  uppercase rule except the pronunciation, which stays lowercase IPA: Press Start 2P has no IPA,
  so the pixel font borrows ' and : for the stress and length marks and makes the schwa from its
  own "e" turned upside down. It closes with CLOSE, a tap outside it, Enter or back. Tuning:
  `GLOSSARY` in `config.ts`.
- **SUPERVOID EDITIONS** (now green and underlined) opens https://supervoideditions.com/: in the
  phone's browser on Android (a new `openUrl` method on the app's own plugin, `QuitPlugin.java`, an
  ACTION_VIEW intent: the game stays open behind), in a new tab in a browser.

## Title page: COUCH, the saved story at a glance

There are no accounts (the game is offline and saves on the device), so the "account" is the
save itself: **COUCH** (orange, after CONTINUE; his couch is where the story starts and ends)
opens a floating paper card like GLOSSARY, read-only:

- the next scene (or, once it is finished, the ending his choices lead to: THE KNIGHT or THE
  WITNESS), the scenes done out of 43 with a percentage, and one cell per level filled with its
  share of scenes (green when done);
- the four meters (Commozione, Supervillain, Grace, Standing) as bars with their values;
- the Meraviglia book (values, marvels, things carried home, shards), coins, the costume
  (none / rag cross / armour), the Green Zone best (score, stars, time);
- play time and when it was last saved. Both are new in the save (`playTime`, `savedAt`; older
  saves start at 0 / never): story scenes add their time while they run (not replays), the Green
  Zone walk adds its time when it is over, and every save stamps the date.

`campaign/summary.ts` (`progressSummary`, pure and tested) builds what the card shows. With six
buttons the title's stack could overflow a short screen (a desktop window), so the portrait now
shrinks to the room left. Measuring text uses `textWidth`/`textHeight` (a PixelText sprite is
padded and rounded up to 16 px), which also centers GLOSSARY's ring and the footer's underline
exactly.

## Title page layout, the title's glitch, the publisher's glow

- **Layout**: SUPERVILLAINED and CRUSADER sit near the top (their top at 7% of the screen height,
  `TITLE.TOP`), the buttons (and where CONTINUE goes) one button's space above SUPERVOID
  EDITIONS (`TITLE.BOTTOM_GAP`), and the animated portrait in the middle of the space between them
  (smaller if that space is short).
- **The title glitches** (`fx/textGlitchFilter.ts`, on the title and CRUSADER together): short
  bursts every 1.8 to 4.5 s in which horizontal slices of the letters jump sideways, the colors
  split and rows flicker; a faint shiver in between. It touches only the letters (premultiplied
  colors are clamped to their alpha), never the space around them.
- **SUPERVOID EDITIONS** lost its underline (it is still a link) and glows slowly: a blurred,
  outlined pale-green copy behind it breathes in and out (about 5 s per breath).
  Tuning: `TITLE.TEXT_GLITCH_*`, `TITLE.FOOTER_GLOW_*`.

## Story cards: no design notes, one Green Zone page, names in yellow

- The level card no longer shows `CAST: ...`: the chapter's `cast` field is design information
  (who plays whom), kept in the data and the bible, not shown in the game.
- The Green Zone walk (1.0) has a single presentation page: LEVEL 1, THE GREENZONE and what the
  walk is (the scene's text), then the rules briefing. The level's own intro and the separate 1.0
  card (with its SOURCE line) are not shown for it.
- Names in the card texts (level intros, scene cards, the Professor, the ending) are yellow:
  the cast and the historical people, not places (`story/names.ts`, `NAMES`).

## The Green Zone page's text, the third title portrait

- The Green Zone page (1.0) reads: ZAMPANO WAKES ON THE COMMON LAWN. THE WAY HOME RUNS THROUGH A
  NEIGHBORHOOD WHERE EVERY OTHER DOG CAN WALK STRAIGHT TO THE WATER BOWL. EAT TREATS AGAINST
  HUNGER, PEE TO CLEAN WHAT THE POOPS SPOIL, CATCH CATS FOR COINS, IGNORE THE BALLS, AND BARK AWAY
  AT BAGNASKIZ WHEN HE POLLUTES THE ZONE. AT THE END OF THE WALK, TIRED, HE LIES DOWN ON THE LAWN.
  (ZAMPANO without the accent: the pixel font has no ò, like everywhere else in the game.)
- The title portrait is `Zampano-Samemala-3.gif` (99 frames, about 4 s, 6.6 MB). Frames are
  reduced to 192 px before cropping (256 before) to keep memory low while 99 frames are packed;
  the previous GIFs stay in the folder.

## Sprite update 2: the complete Zampanò, a third art version

`Supervillained-vg1-sprite-update-2.zip` (uploaded to main, kept as delivered, now in `zips/`) brings the
complete new Zampanò and, for the first time, his two dream costumes as sheets (rag cross,
armour), each with a tired sheet. Its other six files are byte-identical to update 1. Its README
mentions source changes made on Codex's local copy; they were not delivered, so the integration is
done here, with these choices:

- **Three art versions**, cycled by OPTIONS > ART: NEW (update 2), UPDATE 1, OLD. The update-1
  Zampanò it replaces moved to `public/sprites/v1/`; the procedural costumes it replaces were
  frozen into `public/sprites/old/` by `npm run sprites:old` (the other old PNGs came out
  byte-identical). Saved settings keep working ('new' / 'old'; 'v1' is new).
- The manifest's `sheet` / `oldSheet` / `animSheets` became `sheets`: sets tagged with the version
  that introduced them; a version shows the newest set at or before it. So the band keeps update
  1 under NEW, and the costumes show the procedural art under UPDATE 1, as that version did.
- The costumes gained the `tired` animation (from their own sheets); with older art it shows idle.
- Every character with a sheet in any version loads at boot (now about 450 KB of PNGs), as
  before, so story scenes never spawn a character before its textures exist.

## Title: the portrait moves at once, INSERT BRAIN; no SOURCE lines

- The animated portrait used to wait for all 99 GIF frames to be decoded and scaled (about 5 s in
  a test browser, a few seconds on a phone), showing the first frame still meanwhile. Now each
  frame plays as soon as it is decoded (`TitlePlayer` holds a frame if playback catches up with
  the decoder; decoding runs faster than the GIF plays): the dog moves about a second after the
  title appears. The crop is fixed from the first frame (its dog plus a margin) instead of the
  union of all frames, and frames are scaled with the browser's resizing `createImageBitmap`
  instead of step-by-step halving (about twice as fast).
- Under the buttons, the line saying where CONTINUE goes is replaced by a blinking INSERT BRAIN
  (an arcade INSERT COIN), centered, nearer the buttons than the publisher line
  (`TITLE.INSERT_BRAIN_AT`). Where CONTINUE goes is in COUCH.
- The scene cards no longer show `SOURCE: ...` (the conference or board reference): like CAST, it
  is design information, kept in the chapter data and the bible.
- The buttons and INSERT BRAIN then rose by one more button's space (`TITLE.BUTTONS_RAISE`), towards
  the portrait, which stays where it was (it only shrinks or moves up if a short screen leaves no
  room).

## Music for levels 2, 3 and 4

Three recorded tracks (uploaded to main, `assets/music/Level-N_...mp3`) play while the scenes of
their level are played, like the Green Zone track in levels 1 and 8; the reading screens keep the
intro music and levels 5 to 7 the synthesized medieval loop. They are mastered louder than the
Green Zone track (by 4.7, 1.5 and 6 dB on average), so each gets a gain trim
(`AUDIO.MUSIC_FILE_GAIN`) through its own gain node. They are long (about 6 minutes) and came at up
to 320 kbit/s (38 MB, a 59 MB APK), so the game bundles copies re-encoded as MP3 VBR at about
130 kbit/s (`ffmpeg -codec:a libmp3lame -q:a 5`, 18.8 MB; same loudness, so the trims stand); the
uploaded files are kept untouched in `assets/music/originals/`, which nothing imports.

## A smaller app

The debug APK had reached 59 MB. What changed (originals always kept in the repo, unbundled):

- **Music**: every track is bundled as MP3 VBR at about 130 kbit/s (`ffmpeg -q:a 5`; the level
  tracks came at up to 320 kbit/s); same loudness, so the gain trims stand. Uploads stay in
  `assets/music/originals/`.
- **Title portrait**: the 6.6 MB GIF is bundled as a lossless animated WebP (2.3 MB), checked
  frame by frame and delay by delay against the GIF; `ImageDecoder` decodes WebP like GIF.
- **Old still portrait** (ART: OLD): a 384-px copy (0.2 MB) instead of the 1024-px original.
- **Release build** (`npm run android:release`): R8 shrinks and optimizes the code (about 8.6 MB of
  dex in the debug build, 0.8 MB here). Capacitor's own ProGuard rules keep its plugins and their
  `@PluginMethod` methods (QuitPlugin's `quit` and `openUrl` checked in the dex), Android's default
  rules keep the WebView's `@JavascriptInterface` bridge. It is signed with the debug key so it
  installs from a file like the debug APK; publishing on the Play Store needs an upload key kept by
  the publisher (never in the repo), set in `android/app/build.gradle`.

## Faster dog; lives for speed

- Zampanò walks at 3.9 tiles/s and runs at 6.7 (were 3.4 and 5.8), everywhere he is played. The
  Green Zone's hunger drain while walking and running grows in proportion (2.64 and 4.04 per
  second), so hunger per tile walked is unchanged and finishing the walk without eating is still
  not viable; the balance test's floor for the shortest walk drops from 45 to 40 seconds.
- **INSERT BRAIN [Nx]**: the title's counter, right of INSERT BRAIN, sets the lives of the Green
  Zone walk (the only part of the game with lives): from 2 (the old default) up to 9, a tap (or
  RIGHT) adds one and wraps back to 2, LEFT takes one off. It is saved. Each life above 2 costs 5%
  of his speed in the walk (9 lives: 65%) - **SPEED FOR LIVES**, the blinking light-grey line
  under it, two lines of space above SUPERVOID EDITIONS. The dream walks have no lives (they
  restart), so the speed cost stays in the Green Zone. Tuning: `LIVES.MAX`, `LIVES.SPEED_COST`
  (`systems/lives.ts`, tested).
- Faster again at the base 2 lives: walk 4.4, run 7.5 tiles/s (hunger drain 2.98 and 4.52 per
  second, same hunger per tile). The balance test now checks the shortest walk in tiles (over 150)
  instead of seconds, so it does not move with the speed. The full playtest passes.
- Title layout: the block under the title (portrait, buttons, INSERT BRAIN, SPEED FOR LIVES) is
  centered between CRUSADER and SUPERVOID EDITIONS, measured from the dog's visible top (the
  frame's transparent crop margin is left out): the same space above and below it, the title
  where it was. On short screens the portrait shrinks to keep at least `TITLE.BLOCK_MIN_MARGIN`.

## Only the latest art; shining buttons

- The game now ships only the latest delivered art: OPTIONS > ART and the `?art=` debug parameter
  are gone, and so are the old version's still portrait on the title. The replaced art (the frozen
  procedural sheets and update 1's Zampanò) moved to `art-archive/` (kept, not bundled), with the
  `sprites:old` export script that made them. The procedural generator stays: it still draws the
  cast without delivered sheets. Dialogue name colors follow the delivered art (Sbrimbrulon rust,
  Jack pink, Confusione orange). A saved `art` setting is simply ignored.
- The title's buttons shine now and then: every 1.4 to 3.6 s a slow slanted light band (with a
  thinner streak behind it) crosses one button, inside its frame, never the same button twice in a
  row (`TITLE.SHINE_*`).
- The line under INSERT BRAIN now reads LIFE FOR SPEED, in light blue (#8ad4ff), still blinking.

## 1.2: Jack's gate after the faster dog

- Bug: in 1.2 the dog walked into Jack, and half a second later he was through, without the bark
  puzzle, in a pile of NOPE! texts and JACK WILL NOT MOVE notices. The script pushed him back at a
  fixed 3 tiles/s and counted every frame he was past the line as a new bump; once he walked at
  4.4 tiles/s the push no longer beat his walk, so he was "bumping" 60 times a second and the
  give-up counter (meant for several seconds of pushing) filled in 0.5 s. 1.3's cut-off had the
  same pattern (a NOT THIS WAY, SIGNOR! every frame).
- Fix: `Zampano.bounce()` stops his motion into the obstacle and knocks him back at
  `PLAYER.BOUNCE` times his running speed, so it works at any speed; `blockGap()`
  (`chapters/helpers.ts`) holds the gap and reports at most one bump every `STORY.BUMP.EVERY`
  seconds. In 1.2 the hint comes at the 3rd and 8th bump, and after 14 bumps (about 7 s of
  pushing) he gets through anyway; when he does (or after the third echoed bark) Jack steps aside
  first, during the CREAK line, and then the walk to the bowl continues (it used to play after he
  had already walked through Jack).

## Zampanò animation integration

- The `Supervillained_VG1_Zampano_Animation_Integration.zip` delivery (an overlay made against this
  branch) replaces plain Zampanò's sheets: 8-frame idle, walk, run, pee, poop and eat, a new
  `sit` (seated idle), and redrawn sniff, bark, fetch (with the tennis ball), hurt and tired, all
  in the new ivory, shaggy design. Update 2's sheets moved to `art-archive/sprites-update-2/`; the
  rag-cross and knight costumes keep update 2's sheets.
- Timing: an animation can give per-frame holds (`frameDurationsMs`, `assets/animationTiming.ts`,
  tested) instead of a single fps. Pee, poop and eat/drink are fitted to the existing action timers,
  so no gameplay timing changed (nothing in the rules waits on an animation).
- At rest: standing for 3 s, then sitting, then sniffing and sitting in turn
  (`PLAYER.IDLE_PHASE_TIME`); the costumes alternate standing and sniffing. Rest counts again
  after any action (the delivery did this for the plain costume only; here for all).
- The code-drawn fallback (if a sheet fails to load) shows idle frames for `sit`.

## Armoured Zampanò animations

- `Supervillained_VG1_Armoured_Zampano_Animations.zip` (an overlay on the same base as the plain
  animation integration, with that delivery's files included unchanged) replaces the knight's
  sheets: the 12 actions of plain Zampanò, drawn with the conical helm, shoulder plates, mail coat
  and the red cross on his back. The knight now shares plain Zampanò's animation table
  (`ZAMPANO_ANIMS`), so from 2.5 on he also sits and sniffs at rest and his pee, squat and eat
  are fitted to the action timers. Update 2's knight sheets moved to `art-archive/sprites-update-2/`;
  the rag cross keeps update 2's.
- The zip's large sheets (256 px, five views including a top-down one, 8 frames for every action)
  are the sources; the game uses its 40 × 40 atlas as delivered, which has 2–4 frames for sniff,
  bark, fetch, hurt and tired. Its cells are cropped and fitted per pose, not a plain downscale,
  so no frames were added from the sources here.
- Kept from the delivery: changing costume restarts the animation on the new sheet at once, and
  the sit-and-sniff rest applies to any costume with a `sit` animation. Kept from before: rest
  counts from the end of any action for every costume (the overlay limited that to costumes with
  `sit`).
- Two mini-games picked hero frames with a fixed `% 4` (the 4-frame sheets): the ladders (walk) and
  the tug of war (the knight's run). With 8-frame cycles that showed half the cycle; they now use
  the sheet's frame count (one walk cycle every four rungs, as before) and the run's authored
  timing.

## Sbrimbrulòn, plain and armoured

- `Supervillained_VG1_Sbrimbrulon_Normal_Animations.zip` and `..._Armoured_Animations.zip` replace
  update 1's Sbrimbrulòn (5 animations, moved to `art-archive/sprites-update-1/`) with the same 12
  actions as Zampanò, and add an armoured variant, `sbrimbrulonKnight` (helm with nose guard,
  shoulder plates, mail coat, red cross on the back). Both share Zampanò's table except fetch and
  hurt, which play once (`SBRIMBRULON_ANIMS`).
- The zips carried an installer script and a patch against an earlier commit. The script was not
  run; the patch was read and merged by hand on top of the armoured Zampanò update: the manifest by
  hand, the rest (`Actor.playAction`, actors sitting after 3 s still when their sheet has `sit`,
  the fitted sprite viewer with S/W/E/N columns, the placeholder spec, its tests) as delivered.
- Where the armour is worn: the delivery left that to the story. Sbrimbrulòn is armoured in the
  dream, where he is a crusader (3.1 the Venice quay, 5.2 the wall of Zara, 7.3 Pierre at the
  walls), and plain on the lawn (1.3, 8.3). His dialogue portrait stays plain, as Zampanò's does.

## Eight real directions for Zampanò and Sbrimbrulòn

- `Supervillained_VG1_Normal_8_Directions_Update.zip` and `..._Armoured_8_Directions_Update.zip`
  (uploaded to this branch, not to main) redraw the diagonals of plain and armoured Zampanò and
  Sbrimbrulòn: NE/NW are three-quarter back views, SE/SW three-quarter front views, for all twelve
  actions. Before, the sheets had eight rows but four views (NE/SE = E, NW/SW = W). Checked on the
  delivered PNGs: same sizes and layout, all 528 N/E/S/W frames identical to the previous sheets,
  all 528 diagonal frames new, none blank, the same ground line; no manifest or movement change.
  The previous sheets are in `art-archive/directions-before-8way/`.
- The sprite viewer shows all eight headings (the delivered `spriteViewerScene.ts`). The zips'
  notes mention source sheets, rebuild scripts and pixel tests that were not in them; the
  regression test here is `tests/eightDirections.test.ts` (decodes the sheets with zlib, no new
  dependency; it fails on the old sheets).

## The Fourth Crusade rewrite: Robert de Clari as the viewpoint

Supersedes the story direction of the sections above ("VG1 — The story campaign", "VG1 level
design, revision 2") where they differ. Those sections stay as the log of how the engine was
built; the story itself is now [`docs/STORY.md`](docs/STORY.md), with sources, inventions and the
save migration in [`docs/STORY-SOURCES.md`](docs/STORY-SOURCES.md).

- **One dream, one crusade.** Levels 2–7 are the Fourth Crusade, 1202–1204, from the place of a
  minor Picard knight (Clari's lord Pierre d'Amiens = Sbrimbrulòn, his brother Aleaume = Confusione);
  Villehardouin (Bagnaskiz as the marshal) for agreements and leadership, Niketas Choniates (as
  himself, no lawn face) for the city and its loss. The anthology episodes are gone: Dante's
  beasts, Charles VI's falcon and stag, Leutard's bees, Joinville (rules, rescue, cellarer, emir,
  Lampedusa, catapult, wake, Soissons), Christine de Pizan and Fortune, the penitentials and
  Urban II, Anna Komnene and 1096–97, Hattin, Louis IX, Cligès, the relic altar and chapel, the
  floating sailor, the hermit. The **black holes** (cuts into other crusades) are retired:
  `blackHole` on `SubLevelDef`, `blackHoleIn/Out` steps and the BLACK HOLE card variant are removed.
- **Boundaries.** 1.1 is reality (a sand bucket over his head, slapped off), no premature dream;
  1.5 is a rag cross carried home, not a Louis IX reenactment, and its last card is the sleep
  boundary. Nothing physical comes back from the dream: 8.2 replaces the relics with the study's
  own objects, a told story and a drawing.
- **Distinctions kept on purpose.** 1203 and 1204 are separate sieges; Alexios III, IV and V are
  three different men (Bagnaskiz wears the first and the last: "the dream runs out of faces");
  disagreements between the chronicles (34,000 vs 36,000 marks; who was absolved after Zara; how
  Alexios IV and Isaac died; Clari's "no mischief" vs Choniates's grief) are shown, not resolved.
- **The column** (7.4, 7.9) is Clari 92's carved pillars: scenes nobody can read until afterwards,
  when everyone says they knew. An inscription recognized late, not a prophecy machine.
- **Meraviglia** turns: the book of marvels ends on AN EMPTY PEDESTAL (the bronze Hercules melted
  for coin, after Choniates), and 8.2's drawing can be of that pedestal.
- **Endings.** Still decided at 7.8, now by a lull walk: call the pilgrims to their oath yourself
  (THE KNIGHT) or stand silent while Niketas calls them (THE WITNESS; internal key `alpha`, kept so
  saves and the playtest flag `--ending alpha` keep working). The girl is let go either way.
- **Meters re-anchored.** Grace is the forms he swore to or was given (vow, prohibition, oath,
  declaring booty), not divine favour; the ending notes say so. `STORY.COST` is now SPEAK_UP (5.1),
  SHARE (6.1), OATH_BARK (7.8).
- **Unlocks relocated.** Rag cross 1.5 (real); the vow (`sermon`) 2.2 at Fulk's preaching; the
  armour (`knight`) 2.3 on the road. **Comradeship** is set up by sharing the last half loaf with
  Aleaume at Zara (6.1) and read at the breach (7.7): his voice leads you in, or only his mail
  rattles.
- **New scenes:** 2.2 Names on a list, 2.3 A coat of mail too big, 4.2 Horses below deck,
  4.3 Rumours on deck, 5.3 Whose orders?, 6.1 Short rations, 6.3 On their knees at Corfu,
  7.9 The common pile, 8.2 What he can tell. 43 scenes became 37 (1.0 + 36). The calm-rescue and
  catapult mini-games had no scene left and were removed (with their `STORY` tuning and the unused
  WHISK / BLEACH_TIME numbers); the boat game takes its objective as an option.
- **Saves.** `CampaignState.version` 2. A version-1 save is migrated on first load (`migrateV1`):
  1.0, 1.2, 1.3, 1.4 and their flags, scraps, remembered lines, coins and play time are kept;
  everything from 1.1 is played again with fresh meters, book and costumes; the untouched v1 save
  is copied once to `story-v1-backup`; CONTINUE / the story menu show THE DREAM HAS BEEN REWRITTEN
  once. Unit-tested; the `migration` screenshot scenario checks it in the browser.
- **Sources.** The two lecture transcripts named in the brief were not available (not in the
  repo, on `main`, or on the machine); no scene cites them any more. Quotations are limited to the
  editions listed in `docs/STORY-SOURCES.md`; invented material is marked ADAPTATION. Episodes
  not verifiable in those editions (Niketas's flight with a Venetian protector; the mosque of 1203)
  are either marked as adaptation or omitted.

## Period words, the mosque, Niketas's flight; speech kept on screen

- **Barbero's lecture on the Fourth Crusade** (Italian transcript, `barbero - 4a crociata.txt` in the repository root) is now a
  consulted source. From it the dream's characters speak about twenty **period words** — the holy
  voyage, the general passage, *crucesignati*, pilgrims, *messire*, dromons, *uissiers*, a weight
  of silver, our company, in thrall to the Turks, Outremer, the Lombard, *li rike homme*, *li povre
  chevalier*, in God's name, those of the West, Latins, barbarians, Romans, the year 6711, on the
  saints, *merveille* — each given to the character who would use it (`docs/STORY-SOURCES.md`,
  "Period words"). The dialogue box colours them amber as they are typed (`OLD_WORDS` and
  `withOldWords` in `story/names.ts`, tested); names in the cards stay yellow.
- **7.5** now says how the fire of 1203 started, as Barbero tells it: pilgrims set out to burn the
  mosque, the Greeks defend their Muslim neighbours. Niketas's house burns in it.
- **7.8** follows Niketas's flight as Barbero tells it from Niketas (the house with a dark
  entrance, the Venetian friend, mud on the girls' faces, the oath recalled); it is no longer
  "unverified". The second transcript (*Il sogno nel Medioevo*) is still not available.
- **Speech on screen**: text over a character (`ctx.say`) is kept inside the view and below the
  HUD (`Popups.keepIn`, `STORY.SAY_INSET`), so a speaker at the edge of the screen (the woman on
  the walls in 7.3) is read in full.
- **Dialogue box fits the line**: it was a fixed four-line box, and many lines of the rewrite are
  longer, so their end ran out of the box. It now measures the whole line and grows upwards
  (`STORY.DIALOGUE_BOX`); its bottom edge and short lines are unchanged, and choices still stack
  above it.

## iOS: the same Capacitor shell, built on GitHub's Macs

- **`@capacitor/ios` 8.6.2** (new dependency, the iOS counterpart of `@capacitor/android`, same
  version) and the generated `ios/` project, with Swift Package Manager (no CocoaPods, so the
  project can be generated and synced on Linux).
- **Native bits mirror Android**: `MainViewController` (a `CAPBridgeViewController` subclass)
  registers the app's `AppQuit` plugin, disables the idle timer (screen kept on), hides the status
  bar and allows portrait only (the home indicator stays: Capacitor's controller does not let a
  subclass override `prefersHomeIndicatorAutoHidden`, and the safe area keeps the game above it); `Info.plist` adds portrait-only
  orientations, `UIRequiresFullScreen`, `UIStatusBarHidden`, `arm64` and no export-compliance
  question. `AppQuitPlugin.swift` opens web links in Safari; `quit` is unavailable because iOS
  apps must not close themselves (Apple's guidelines), so `quitApp()` returns false on iOS and the
  title's QUIT shows the goodbye card, as in a browser.
- **Safe area**: the canvas is laid out inside `env(safe-area-inset-*)` (read through a probe
  element, `safeAreaInsets()`), so the HUD is not under an iPhone's notch or Dynamic Island and
  the bottom buttons stay clear of the home indicator. All insets are 0 on desktop browsers;
  Android phones with a camera cutout benefit too.
- **Icons**: `scripts/gen-android-assets.mjs` also writes the iOS app icon (1024 px, opaque) and the
  three 2732 px launch images, with the logo small enough to survive "aspect fill" on a tall phone.
- **Building without a Mac**: this container is Linux, and iPhone apps compile only on macOS.
  `.github/workflows/ios.yml` builds on a GitHub-hosted Mac (free for this public repository) an
  unsigned device `.ipa` and a simulator `.app`, uploaded as the *SUPERVILLAINED-ios* artifact.
  Installing on a phone still needs a signature: a sideloading tool with the user's Apple ID, or
  Xcode with a team selected. A shared `App` scheme is committed so `xcodebuild -scheme App` works
  without opening Xcode first.

## Fighting, the action button's modes, gestures and the CONTROLS settings

- **Three fight actions.** BARK from the start (an area push, never parried, barely staggers);
  the SWORD and the SHIELD once Zampanò wears the knight's costume (`StoryScene.knighted`, from
  2.3 to 7.9; the plain dog of level 8 has neither). Rules are pure and tested
  (`systems/combat.ts`); the scene side is `story/combat.ts`, run by every walk, with numbers in
  `COMBAT` (config.ts). A walk becomes a fight with `fight: { foes, rout, health, parry, ... }`.
- **Non-lethal.** A foe with no HP left is *routed* (runs off shouting); Zampanò at 0 HEALTH is
  *knocked down* and the walk starts again with everyone back in place. The story stays about a
  small knight who witnesses: no deaths, and 7.3 keeps "nobody strikes a blow".
- **Readable timing.** A foe winds up for half a second before each blow, drawn as a red ring
  filling under him: time to raise the shield. The shield takes blows from the front (it turns to
  the nearest threat) and a blocked blow staggers the attacker. Armed foes (`parry`) parry the
  sword unless staggered, mid-swing or just after a swing, and one blow uses up the opening
  (its stagger is shorter than the sword's cooldown; an interrupted swing still costs the foe its
  cooldown). This removed the stun-locks the first tuning had: the autopilot cleared 2.3 in three
  seconds without being touched. Raising the shield shoves foes back but opens nobody.
- **Where the fights are** (all ADAPTATION, in `docs/STORY.md`): 2.3 Jack's lads on the road
  (bark only, before the armour) and the sparring with Pierre's squires (the sword-and-shield
  tutorial); 5.3 through the Zara brawl, where every sword blow that lands costs Grace (the pope's
  prohibition: bark or shield instead); 7.2 a stand by the Doge's banner against the axe-men
  (survive 18 s). The breach (7.7) stays Aleaume's deed.
- **The action button has modes**: the scene's own action (LOOK, VOW...), BARK, and for a knight
  SWORD and SHIELD. A small switcher button next to it (or Q / Tab) cycles them; Space always does
  the scene's action and B / U / I go straight to bark / sword / shield. A fight walk starts on
  the SWORD (knights) or BARK. The input action of the button became `action` (it was `bark`):
  dialogue, menus and mini-games accept it as before.
- **Gestures** on the button side of the screen, above the buttons (not on them, so a press on a
  button stays instant): swipe up (default SWORD), swipe down (SHIELD), double tap (BARK). A swipe
  fires as soon as it is one, a double tap on the second press. Hints with the current bindings
  sit over the buttons in story walks, and a streak with the word shows where a gesture was made.
- **OPTIONS > CONTROLS** (also in the story's pause menu): what each gesture does (off, the action
  button, bark, sword, shield, switch, RUN on/off), RUN held or tapped on/off, the switcher on or
  off, and the buttons for the right or the left hand (everything mirrored: joystick on the right,
  buttons and gestures on the left). Saved with the settings (`validControls` repairs old or bad
  values); no new dependency.
- **Sounds**: a synthesized swish (sword) and clang (shield, parry) join `fx/sounds.ts`.
- The playtest's "caught" column now also counts blows taken in fights.

## The pixel cast and Bagnaskiz in eight directions

- **Two deliveries on main.** `Supervillained_VG1_Bagnaskiz_Normal_8_Directions.zip` /
  `..._Armoured_8_Directions.zip` (Bagnaskiz plain and in Byzantine armour, the twelve dog actions
  in eight real directions) and the pixel cast (`Supervillained_Pixel_Game_Integration.zip`, with
  `..._Animals.zip` and `..._Humans.zip` for single frames, source grids and previews): 24 new or
  refreshed character sheets. The zips are kept as delivered (now in `zips/`).
- **How it went in.** Neither installer was run (`apply_to_game.py`, the Bagnaskiz rebuild
  scripts). The cast's `INTEGRATION.patch`, made against this branch's previous commit, was read in
  full (code only: manifest, placeholder fallbacks, cast keys in the chapters, speaking gestures,
  player-skin types, tests) and applied with `git apply`; the PNGs were copied by hand.
- **Bagnaskiz in full colour.** The cast delivery re-quantized the Bagnaskiz and Sbrimbrulòn
  sheets to 32 colours "for a consistent palette". Compared on the pixels: same silhouettes, but
  Bagnaskiz loses his yellow eyes and open mouth, his trademark. The game uses the 8-directions
  zips' full-colour sheets for Bagnaskiz and the emperors and keeps Sbrimbrulòn's current sheets;
  a test checks the yellow eyes. The French marshal is the cast's own sheet.
- **Dedicated roles.** Fulk, the clerk, the abbot, the envoy, the bishop, Niketas, the cook, the
  sailmaker, the woman of Niketas's household, pilgrims, Venetians, a Greek citizen, the knight,
  the Varangian guard, Boniface, the young Alexios, the Doge, Santina, the Professor (his face for
  the dialogue box; the legs under the desk stayed, until his own animations replaced them: see
  "The Professor, Alex Bearder") now have their own art, replacing the code-drawn
  crowd and the shared `legate` / `greek` / `crowdA..C` stand-ins in the dream. The secondary cast
  is drawn as people, as delivered. Code-drawn figures remain only where no sheet exists (the
  neighbourhood dogs on the lawn, Santina's friend, the porter at Zara, the Green Zone cat) and as
  fallbacks if a sheet fails to load. The fights' lads and squires (2.3) use the pilgrim and
  knight sheets.
- **Speaking gestures** (delivered): a human speaker on stage plays his gesture once when his
  line starts, if he is standing idle.
- **Player-ready dogs.** The player skin accepts Sbrimbrulòn and Bagnaskiz in all their costumes.
  No story section was written for them (the delivery added none, and the story stays Zampanò's);
  `?as=sbrimbrulon|bagnaskiz` plays the story's scenes as the other dog in his own costumes, and
  every armoured skin carries the sword and the shield (`ARMOURED_SKINS`).
- **Notices** in the story now start below the HUD (a long objective with a progress bar pushed the
  bar under them).

## Color Ink environment delivery over the redesigned levels

- The delivered `public/environment-ink/` atlases are loaded locally and replace matching
  generated environment frames; the procedural art remains the guarded fallback. Character art,
  collision and story logic are outside this delivery.
- Story maps may use the manifest's authored floor compositions because they are visual-only and
  retain the current map dimensions, markers and collision. The current ground arrays remain
  authoritative.
- The arcade does **not** use the manifest's `1:arcade` cell composition. That composition was
  authored for the previous single corridor and validates only its unchanged 96 × 96 dimensions;
  applying it would ghost the obsolete path across the new branching park. The arcade still uses
  the delivered `ch01_greenzone` tile and prop art.
- The same delivery (`Supervillained_Complete_Level_Gameplay_Color_Ink_Implementation.zip`,
  made against commit 879ac0f) also redesigns the Green Zone: a deterministic 96 × 96 park built
  by `buildGreenZoneRows()` (a main route through linked districts, optional circuits, plazas,
  ponds crossed by gravel bridges), treats placed along one canonical shortest route
  (`placeTreats`), three progress-triggered pollution waves (`PollutionWaveDirector`, level data
  in `events.pollutionWaves`, one POLLUTION SURGE cue per wave), phase-offset tall-grass, pond and
  deep-water animation, chapter-coloured masonry in the ladders mini-game, and a paving motif on
  flat story stages (`structureStoryRows`: only walkable floors are swapped for one another, so
  speed, collision and markers are unchanged).
- Merged on top of the pixel-cast work (which came after 879ac0f): files only the delivery changed
  were taken as delivered; `storyScene.ts`, `world.ts`, `ASSETS.md` and this file were merged three
  ways (the chapter palette and floor design join the player-skin choice, `costume()`). The
  overlay's sources had Windows line endings and were converted to the repository's; the
  environment PNGs and `manifest.json` are byte-identical to the delivery.

## Armour in the whole dream; things you pick up are drawn

- **No more rag-cross sprite.** Sprite update 2's rag-cross sheet (`zampanoCross`, a 4-frame white
  dog with a red cross) still showed from the end of 1.5 to 2.3. In the dream Zampanò now wears
  the armour from 2.1 on (`dreamSkin`: the cross is enough), which the scenes already described
  ("his helmet is far too big", "a small knight of Picardy now"); the old sheet is archived and
  the `zampanoCross` key points at the knight's sheet, so it can never come back. On the lawn
  (1.5) he stays the plain dog and carries the rag on his back (a carried label): no armour in
  reality. Sword and shield still come with the `knight` mark at 2.3, so `knighted` now needs the
  armour *and* the mark; 2.3 hands him a sword, a sword belt and a shield instead of armour he
  is already wearing.
- **Spots you could not see.** `spot` pickups had no sprite: the red cloth (1.5), the arms (2.3),
  the empty berths (3.1), the horses (4.2), the lamp (7.9) were invisible, so a player could walk
  around looking for nothing and the scene seemed to hang. Every spot now has a pulsing ring on
  the ground, things lying there have a sprite (`Pickup.sprite`: `rag`, `sword`, `belt`,
  `shieldItem`, `lamp`, code-drawn in `placeholders/storyArt.ts`), and the three horses of 4.2
  stand where he feeds them (`horse`, three coats).
- The Color Ink frames were checked for the same symptom: none is blank and none ends above its
  ground anchor (nothing in the delivered banks floats).

## A scene's changes count once (attempts)

- **Bug**: a story scene applied its effects straight to the campaign and saved them half way
  through (`StoryScene.apply`). RESTART SCENE, or QUIT TO TITLE and CONTINUE, then played the
  scene again over the already-changed campaign: meters, Commozione costs and coins applied
  twice, and a flag set early in the scene could switch a `branch` on the second try. Measured
  through the real pause menu: three tries at 6.1 left Supervillain at 34 instead of 18 and the
  feeling faded twice (`npm run smoke -- progress` against the previous commit).
- **Rule now**: every attempt at a sub-level plays on a copy of the campaign
  (`campaign/state.ts` `beginAttempt`). The copy becomes the campaign and is saved when the scene
  is finished, or skipped from the pause menu (SKIP SCENE keeps what was done so far, as before).
  RESTART SCENE and QUIT TO TITLE drop it and keep only its play time (`keepAttemptTime`, also
  saved when the pause menu opens, so time is not lost if the app is closed while paused). The
  feeling fades once per attempt, on the copy, so a finished scene has faded exactly once; a
  restart no longer repeats its notice. Replays of finished scenes are attempts never committed.
- The pause menu's MERAVIGLIA BOOK shows the running attempt's book (what he found in this
  scene included). The save format is unchanged (version 2): no migration needed.


## Foundations: settings, transitions, the Back button, scene cleanup

A focused audit of the scene flow, input and lifecycle (this repository is the PixiJS track,
copied from `supervillained-vg1` branch `claude/gallant-pascal-wjy5l2`). Fixed what was shown to
break; the rest is in `docs/BACKLOG.md`.

- **Settings have one owner.** Mute, volume and text speed were changed by copy-pasted code in
  OPTIONS, the walk's pause menu and the story's pause menu, CONTROLS and the title's lives
  counter each saved on their own, and only some copies told the audio and input.
  `Game.updateSettings(change)` now applies, saves and notifies; the steps are pure
  (`nextVolume`, `nextTextSpeed`, `nextBinding`). Labels, steps and clicks unchanged.
- **Bug: a double tap on QUIT TO TITLE crashed the game.** A transition started while another's
  midpoint was pending ran that midpoint without taking it off first; `toTitle` starts a
  transition itself, so it ran again, without end (in a browser the tab died). Same for SKIP
  SCENE, CONTINUE after the walk (coins counted twice) and BACK on the story menu. The pending
  midpoint (and whatever it schedules) now runs once, in order (`fx/transition.ts`, tested), and
  presses and taps are dropped while a transition is about to change the scene (`Game.step`), so
  the leaving scene cannot act twice. Escape on a level's scene list no longer goes back twice
  (Escape sends `menu` and `back`; the second arrived after the first had started the change).
- **The Android Back button is decided by the scene on top** (`Scene.back()`), instead of two
  `instanceof` chains in `Flow` and `StoryFlow`. Same behaviour everywhere it worked; on a
  level's scene list it now goes back to the story menu, as Escape does (it did nothing). The
  story menu, cards, briefing and result screens still ignore Back. GLOSSARY and COUCH close with
  their click, as with Escape.
- **Bug: the MENU corner came back to life.** Every HUD registered Input's single `menu` button
  as enabled on each layout, and every scene on the stack is laid out on a resize (a mobile
  browser's bar showing or hiding is enough): a tap in the top-right corner of a pause menu then
  resumed the game, and on the title or the story cards the corner swallowed taps. A HUD now
  keeps the button's state, and a scene turns it off when it leaves.
- **Popup texts are freed with their scene.** Popups pool their texts out of the display tree,
  so destroying the scene never reached them, and each held a canvas texture on the GPU; a story
  scene's particle and popup layers were not destroyed at all. `Popups.destroy()` now runs when
  the walk or a story scene ends.
- **A level's scene list plays the menu music**, not the replayed level's music (still ducked
  after pause → SKIP during a replay).
- Checks: `npm run smoke` now ends with two groups of flow checks through the real menus,
  `progress` and `menus`, which fail on the previous code for each bug above.

## Unknown saves kept aside; no stale gesture streaks

- **A save the game does not know is kept aside.** `loadCampaign` started a fresh campaign for a
  save of any version other than 1 or 2 (one written by a newer game, or damaged: no version, or
  a garbled one), and the next save overwrote the player's data for good. It now copies such a
  save once, untouched, to `story-unknown-backup` (`UNKNOWN_BACKUP_KEY` in `campaign/state.ts`)
  before starting afresh, as a version-1 save is kept in `story-v1-backup`; a later unknown save
  never overwrites that copy. Empty storage and versions 1 and 2 load exactly as before. A save
  that is not valid JSON still reads as no save (`storage.get`). Tested in
  `tests/campaign.test.ts`.
- **A gesture's streak is not drawn again in the next scene.** `Input.lastGesture` outlives the
  scene (nothing else needs it cleared), and a new scene's `TouchControls` started counting at
  0, so it drew the previous scene's last swipe or double tap again for about half a second. The
  controls now start from the gesture that was last made when they are created
  (`ui/touchControls.ts`); gestures made after that show as before. Tested in
  `tests/touchControls.test.ts`.

## One confirm rule; Escape; mini-games from the keyboard; one music call

Fixes from `docs/BACKLOG.md`, made in parallel worktrees and each checked by two independent
reviewers before merging.

- **J and X confirm everywhere Space and Enter do.** They advanced dialogue and story cards but
  did nothing on menus, the choice wheel, the Briefing, "You've been supervillained", the Level
  End, the book, GLOSSARY / COUCH and the goodbye card. `Input.consumeContinue()` is now the one
  rule for continue / confirm / pick (Space, Enter, J, X, the PEE or round button); gameplay
  presses (walks, rhythm, ladders) are unchanged.
- **Escape closes OPTIONS and the NEW GAME? confirmation**, as the Android Back button already
  did. It still does nothing on the title (where Back quits) and on the story menu (a decision is
  pending, see the backlog).
- **The Briefing words its hints like the rest of the game** (`input.usingTouch`, set by the
  first real touch) instead of asking the browser whether a touchscreen exists: a touchscreen
  laptop played with keys no longer reads TAP TO START. On a phone the player has always tapped
  by then (title, cards), so it still says TAP.
- **The letter (5.4) and the rumour (6.2) can be played from the keyboard**, every outcome
  included (the letter's "named" ending was tap-only, the rumour tap-only altogether). The arrows
  move a highlight over the buttons (`ButtonPicker` / `KeyCursor` in `story/minigames/words.ts`,
  shared by both); confirm picks it. The highlight shows only after a key, so touch players see
  nothing new; with nothing highlighted, a first confirm press in the rumour shows it, and in the
  letter it sends and accepts as before (how the autopilot plays it). The other mini-games were
  checked: every outcome was already reachable with keys. (Superseded 2026-12-12: in the letter
  too, an unlit confirm only lights the default button, READ IT ALOUD AND SEND IT, then HEAR THE
  ANSWER OUT, and taps and confirm keys wait out `STORY.CHOICE_GUARD` after each phase; the
  autopilot taps the buttons. See "The mini-games finished".)
- **The rumour's heading fits the screen.** "ALEXIOS'S PROMISE, AS IT REACHED HIM" was wider than
  a phone (cut off on both sides); it now wraps above the paper. Its text widths are set on
  layout instead of every frame (each `setStyle` redrew the text).
- **One music call for a new screen**: `AudioEngine.playTrack(name)` (track, full level, start)
  replaces the three calls spelled out at each site and the two copies of `reading()`. The
  pause menus' ducking, the walk's attack ducking and the siren keep their own calls.
- **A press never picks an answer the player has not seen.** Found by the cross-check of the
  merged fixes: with fast text, a question's prompt is shown at once and looks like any line, and
  a J (or Space, Enter, a tap) pressed to skip it stayed queued and picked the first answer the
  moment the choices appeared (in 1.3, OFFER THE PAW, unread). The question now takes every press
  while its prompt shows, and ignores presses for `STORY.CHOICE_GUARD` (0.25 s) after the
  answers appear (the autopilot's pick waits out the same quarter second).
- **A stylus gets the touch hints** (`Input.usingTouch` counts `pen` pointers too): after the
  Briefing switched to `usingTouch`, an S Pen player on a phone would have read PRESS SPACE.
- **The rumour's highlight is pulled back as soon as its list shrinks**, not at the next key: a
  piece placed from the end of the list, followed by a new piece on the very next frame, lit the
  new piece by itself.
- Checks: `npm run smoke` gains the `keys` group and more `menus` checks (J on cards, menus and
  GLOSSARY; Escape on OPTIONS, NEW GAME? and the title; the Briefing's wording by keyboard and by
  touch; J mashed through a question at INSTANT text picks nothing); unit tests for the input
  rule, touch / pen / mouse hints, the keyboard highlight (a deterministic rumour order), both
  games and `playTrack`. Each new check fails on the code before its fix.

## Bagnaskiz's band waits half way (the Green Zone ambush)

The owner's design for the walk (story 1.0), which defines Zampanò as bullied: Bagnaskiz waits in
the middle of the level with his band (Jack and Watson); from a quarter of the way their voices
are heard and written, "HE'S COMING! HE'S COMING!" and "GET READY!", more and more often; when
Zampanò reaches the middle Bagnaskiz says "NOW!" and they jump in barking to frighten him and
poop everywhere.

- **Where**: on the road just before the middle plaza (45.2, 44.4), about 53 % of the way, so
  Zampanò coming up the road sees them waiting from about 40 % (Bagnaskiz sits; Jack and Watson
  watch for him). If he reaches the middle on another lane, they pop out a few tiles ahead of
  him instead (`AMBUSH.REACH`, `APPEAR_AT`). Who, where and the lines are level data
  (`LEVEL_1.events.ambush`), so a later level can have its own.
- **The voices**: from 25 % of the route, alternating Jack's and Watson's lines in their story
  colours, from where the band waits and kept inside the view below the HUD when that is off
  screen (ahead is up the screen); the interval shrinks from 3.4 s to 0.55 s and the bark under
  each line grows louder as he gets closer (the closest he has been counts: stepping back does not
  quieten them). The sound is the bark at three pitches until recorded voices exist.
- **NOW!** at 50 %: Bagnaskiz shouts (big, orange), a beat, they run at him (7.5 tiles/s), and
  he is frozen with fright for 2.4 s (a new `scared` state: the flinch, pale, trembling, "!!",
  a yelp, a small push away from Bagnaskiz) while they circle him barking. Each of the three
  poops twice where it stands (`Rules.dropPoop`: the piles pollute, spread, show on the radar and
  are cleaned by his pee for CLEAN! points, like his own, but are not counted in his POOPS or the
  pee-deficit penalty). Their circle widens from 2 to 3.4 tiles as they run round him, so the
  piles land 1.2 to 3.2 tiles away ("everywhere"): measured, a pee where he stands cleans about
  one, and the rest take moving round and two or three more pees (three charges, one back every
  18 s); until each pile is cleaned it keeps staining the ground around it. Then they run off
  and vanish.
- **Bagnaskiz's usual attack** (the pug that roams and pollutes, `threats.ts`) is held while he
  waits with his band and for 8 s after they leave (`AMBUSH.ATTACK_GRACE`): he cannot be in two
  places. The level's scripted attack moves from 56 % to 70 % (`events.underAttack`): at 56 % it
  fell inside the hold, and a player walking on reached the exit before the grace ended, so it
  never came; at 70 % he comes back alone in the second half of the walk.
- **Skipped** when Zampanò gets past 62 % without triggering it (a teleport in the screenshot
  scripts), so nothing is held then.
- **Review fixes** (an adversarial review of the first version, each finding checked by two
  skeptics): they chase where he is during the jump (walking away at NOW! no longer leaves him
  frozen with the band 5 to 9 tiles off); popping up ahead of him they are placed clear of hedges
  and trees (a body half inside one could not move again); Bagnaskiz's squat plays its whole clip
  sped up into 0.6 s and his next bark waits for it (it was cut off); the voices brighten in four
  steps (a pooled text kept its first glow); the shout's bark is never throttled away by a voice
  just before it; losing a life to hunger during the fright keeps him frozen.
- Pure sequence in `systems/ambushLogic.ts` (tested), the band in `systems/ambush.ts` (story
  `Actor`s), effects in `fx/gameFx.ts`, sounds in `fx/gameAudio.ts`, numbers in `AMBUSH`.
  Checks: `tests/ambush.test.ts`, `npm run smoke -- walk` (the whole sequence in the real game:
  silent before 25 %, the voices, the hold against a dirtied zone, NOW!, the barking, the fright,
  the spread piles, the band gone, the grace, Bagnaskiz back at 70 %, walking away at NOW!, the
  west trail, a teleport past it), `npm run screens -- ambush` (five pictures). Jack's and Watson's squat waits for their animation
  delivery (`ASSETS.md`).

## More treats, spread over the road and the loops

- **Level 1 has 44 treats instead of 30**, and they are where the player walks. The trail
  followed one BFS shortest route, which (taking west before north) hugs the park's west and
  south edges: all 30 treats lay on that gravel spine and none on the designed diagonal road,
  the one holding "up" follows. A bot walking the road ate 1 treat.
- **32 on the road** (`GREEN_ZONE_ROAD` in `levels/level1.ts`, now a module constant: the map
  is painted from it exactly as before, the rows are byte-identical): even spacing along the
  road, about one every 3.8 tiles from 2.5 tiles after the start to 2.5 before the exit, each
  wandering a little across the gravel and nudged sideways only off water, solid props or a
  treat too close. **12 on the side lanes**: progress 0.05–0.95 split into 12 bands, one treat
  per band on the gravel tile at least 6 tiles from the road that is farthest from every treat
  already placed, on alternate sides of the road (a review found the first version put 9 of 12
  in the west: the farthest tile is usually there). They land on the spine and the loops, 7 west
  and 5 east (near the exit only the west has lanes), a reward for a detour. Level data: `spawns.treats.route` and `side`; the distances in `TREAT`
  (`config.ts`). A level without a route places exactly as before (a test pins the positions).
- **Balance** (`tests/balance.test.ts`, walking speed, detours within 2.5 tiles): the spine bot
  now eats 9 treats (2 poops, hunger never below 77), the new road bot all 32 on the trail
  (8 poops, the test's bound, hunger never below 96). Eating every treat in the park means about
  11 poops (44 × 26 / 100) instead of 7: more food, and more to clean, by the player's choice.
  Measured on the way (already true before this change): walking the road straight to the exit
  without eating arrives with about 17 hunger, so on the road it is the stops (peeing, barking,
  chases, the pug) that make food necessary, not the distance alone.

## Separate MUSIC and SOUNDS levels

The owner asked for two levels in the settings, one for the music and one for the sounds, instead
of the single VOLUME.

- **Settings**: `music` and `sounds` (0..1) replace `volume`. SOUND: ON/OFF (`muted`) stays the
  master switch and keeps both levels for when it is back on. Each level steps OFF, 25, 50, 70,
  100 % and wraps (100 % → OFF); `nextLevel` and `levelLabel` (pure, tested) replace
  `nextVolume`. A level between steps (hand-edited storage) goes to the step just above it (the
  old `nextVolume` skipped one).
- **Old saves**: no version is needed. `loadSettings` gives a save without `music` / `sounds` its
  old `volume` for both (clamped), so a player hears exactly what he heard before (the old master
  gain moves onto the two buses: the product is the same); the next save drops `volume`. With
  nothing saved both start at `AUDIO.DEFAULT_VOLUME` (70 %). A save that is not an object (`null`,
  a number) now loads the defaults instead of throwing.
- **Audio**: the graph is unchanged (effects bus and music bus into the master). The master is
  0 or 1; the effects bus is `SFX_VOLUME` × SOUNDS; the music bus is the track's base × MUSIC × the
  ducking, so the pause menu, "under attack" and track changes keep the level. The arithmetic is
  one pure function, `busGains(settings, track, duck)` (tested), used at unlock, by
  `applySettings` (which now fades all three buses, so a level changed before the first tap
  applies from the first sound), `setDuck` and `setTrack`. Still GainNodes, never
  `element.volume`, which iOS ignores. With SOUNDS: OFF a one-shot effect is not played at all; a loop (the attack's siren) still runs, silent, on the effects bus at gain 0.
- **Menus**: OPTIONS reads SOUND, MUSIC, SOUNDS, TEXT, CONTROLS, LEVELS (REPLAY), MERAVIGLIA
  BOOK, BACK (8 rows: on the shortest screen, 192 × 310, the last ends at 285); the walk's pause
  menu RESUME, RESTART, SOUND, MUSIC, SOUNDS, QUIT TO TITLE. Labels like "SOUNDS: 100%" and
  "MUSIC: OFF" fit the pause menu's 132-px buttons. Changing SOUNDS plays a click at the new level
  (delayed `AUDIO.LEVEL_CLICK_DELAY`, 0.06 s, until the bus has faded to it); changing MUSIC
  plays nothing (the music is heard). The story's pause menu keeps SOUND alone.
- Checks: unit tests for the old-save migration, defaults, corrupted values, the steps and
  labels, `busGains`, and the engine's buses over a stand-in AudioContext (applySettings retargets
  music and effects, levels set before unlock apply at unlock, ducking and track changes keep the
  level); `npm run smoke -- menus` follows the new rows and changes MUSIC and SOUNDS from the
  keyboard in OPTIONS, then checks the save, the audio's settings and the labels.

## Vibrant environment art on trial (OPTIONS > ART)

The owner delivered a vibrant recolour of the environment art
(`Supervillained_Complete_Vibrant_Level_Gameplay_Implementation.zip`) and asked for it under a
temporary testing option in the settings, not in place of the current art.

- **What the delivery is**: a complete overlay made against commit 879ac0f. Its sources are older
  than this branch (no band, no MUSIC / SOUNDS, no attempts...), and its `environment.ts` is the
  one already here, so no source file was taken from it. What is new is art and its tooling: the 15
  atlases and `manifest.json` recoloured (v2, `artDirection` in the manifest), the recolour script,
  the art-direction notes and report, a vibrancy test, a capture script and reference screenshots.
  Checked before integrating: same zones, frame rectangles, anchors, floor compositions, chapter
  themes and theme fallbacks as the current bank; only colours and the fallback palettes differ
  (91-96 % of opaque pixels recoloured, every alpha byte unchanged per the report).
- **Two banks, not a replacement**: the current Color Ink art stays in `public/environment-ink/`
  and stays the default; the vibrant one is `public/environment-ink-vibrant/` (the delivery puts
  it in `environment-ink/`, replacing the current one; that is the step to take if the owner
  keeps it). `environment.ts` keeps one decoded state per bank (frames, palettes, floor designs,
  themes), loads a bank once, and switches only when it is fully decoded, so a stage built
  meanwhile still gets a complete bank; switching back and forth quickly, the last choice wins.
  The level texture cache key includes the bank, so the same palette in the other bank is
  rebuilt. Story stages take the bank's palettes too (`paletteForChapter`); the Green Zone keeps
  its own level palette and takes the bank's frames.
- **The setting**: `Settings.newArt` (boolean, default false; any other saved value is false),
  OPTIONS > ART: CURRENT / ART: NEW (TEST), the row after MERAVIGLIA BOOK (9 rows: on the shortest
  screen, 192 × 310, the last ends at 302). Not in the pause menus: OPTIONS opens only over the
  title. Pressing it (`Flow.toggleArt`) saves the choice and starts decoding the other bank at
  once; every stage built from then on is drawn in it. The title itself stands on a live Green
  Zone backdrop drawn in the bank of its time, so leaving OPTIONS after a change builds the title
  again (as QUIT TO TITLE does) once the bank is decoded; leaving without a change does not. The
  boot loads the chosen bank before the first texture is built. `?art=new|current` starts one
  visit with that bank without saving it (screenshots, a quick look); the row shows the bank
  asked for (`wantedArtBank`), so it always names the art on screen, and a press switches from
  there.
- **Tooling, adapted**: `scripts/recolor_environment_atlases.py` reads the current bank and
  writes the vibrant one (the delivery read `art-archive/environment-ink-color-ink-v1/`, which is
  byte-identical to the current bank); run here it reproduces the delivered PNGs pixel for pixel
  and the manifest byte for byte (the delivered manifest's Windows line endings were changed to
  the repository's; the script now writes `\n` on every system). The report records repository
  paths instead of the machine paths it was delivered with. `npm run screens:environments` captures every chapter's stage in both banks
  (`docs/screens/environments/current/`, `new/`) and fails if the bank shown is not the one asked
  for or a zone is not decoded; `SV_ART=new npm run screens -- <scenario>` writes any scenario in
  the new art to `docs/screens/art-new/`.
- **Checks**: `tests/environmentAssets.test.ts` runs the frame contract on both banks, checks that
  the vibrant bank changes nothing but colours, and keeps the delivery's vibrancy checks; the
  loader tests cover the two banks (own folder, decoded once, switch after decode, last request
  wins, `?art=`); `npm run smoke -- menus` toggles ART from the keyboard, checks the save, the
  bank in use and a fresh start with the saved choice, and goes back to CURRENT.
- An adversarial review of the change found and fixed: the title's backdrop keeping the old art
  after a toggle (and this file saying no stage was on screen), the row disagreeing with the art
  under `?art=`, a test assertion that could not fail, and the manifest's line endings; it
  set aside two other claims. A bank that fails to load still becomes the one in use: its stages
  fall back to the procedural art, exactly as the current bank's would, and the console says
  why; nothing breaks, and a missing bank is then plain to see. The asset test does not read
  pixels: alpha invariance rests on the report's hashes and on the comparison made when
  integrating.
- Nothing else changes: no gameplay, map, marker, collision or story data; no runtime dependency;
  the APK grows by the second bank (1.6 MB).

## Jack, Watson, Santina and Confusione: twelve actions, plain and armoured

Eight deliveries on this branch (`Supervillained_VG1_{Jack,Watson,Santina,Confusione}_{Normal,
Armoured}_Animations.zip`), made against the original repository's commit 95b69c0.

- **What they are**: for each of the four, a plain and an armoured costume (helm, mail, shoulder
  plates, red cross on the back), each a 320 × 3520 atlas of eleven actions plus a 80 × 320
  `tired` sheet, 40 × 40 frames, anchor (20, 36): the twelve actions of the player-ready dogs.
  Their timing modules are Sbrimbrulòn's table hold for hold (Confusione's adds a comment: his
  `bark` is a meow or a hiss, his `pee` a feline crouch), so the manifest uses that one table,
  renamed `CAST_ANIMS`, for all of them, instead of copying four identical modules and four
  one-line definition files. New keys: `jackKnight`, `watsonKnight`, `santinaKnight`,
  `confusioneKnight` (in `CAST_KEYS`); the plain keys keep their names, so no script or save
  changes. The emergency fallbacks (`placeholders/cast.ts`) take the deliveries' colours (Jack
  black, Santina's Maltese coat and red bow, Confusione orange), and the armoured ones a helm and
  a tabard.
- **Checked on the pixels before use** (and now by `tests/castAnimations.test.ts`, which decodes
  the sheets with zlib through the new `tests/pngPixels.ts`): every declared frame drawn in every
  direction and nothing past the last one, no art touching a cell's edge, both idles and the
  panting standing on the ground line in every frame, the armour a sheet of its own. Jack,
  Santina and Confusione have eight distinct views in every frame; Watson four, his diagonal rows
  reusing the side profiles (his README says so). Armoured Watson's clips are not drawn at one
  scale: his walk is a little taller than plain Watson's (27 px against 25), his idle, run, sniff,
  eat, fetch, bark and sit 10-15 % smaller (idle 22 against 26), so he would grow when he starts
  walking. Both are noted for a later delivery (`docs/BACKLOG.md`).
- **Replaced**: the pixel cast's Jack, Watson, Santina and Confusione (five actions), moved to
  `art-archive/pixel-cast-replaced/`.
- **Where the armour is worn**: the deliveries leave it to the story ("only for scenes requiring
  armour"; no change to progression or to the playable roster). By the rule used for Sbrimbrulòn
  (armoured where the story makes them fighting crusaders): Aleaume from the breach, where the
  script already has his mail rattle (7.7, the tug mini-game included), to the common pile, where
  he claims a knight's share (7.9); Jack from the oath he swears with crossed fingers before the
  assault (7.7) to the sack (7.8). Plain on the lawn (levels 1 and 8) and before the assault
  (Aleaume the clerk of 2.3, 5.3, 6.1; Jack the lad of the road, the deck and the dice). Watson
  (a Venetian sailor) and Santina (a woman on the walls) have no armoured scene yet. Dialogue
  portraits stay plain, as Zampanò's do.
- **What the new actions change at once**: these four sit down after three seconds standing still
  (`Actor`), like Sbrimbrulòn; their bark and hurt play once and hold, like his. In the Green Zone
  ambush Jack and Watson now squat to poop as Bagnaskiz does. That stopped them for 0.6 s twice
  during the fright, and since each one's place on the circle kept moving, afterwards they ran
  across the circle and dropped the next pile close to Zampanò: the piles spread only 1.3 to 2.5
  tiles and the smoke check (more than one pee's reach, 2.5) failed. A squatting band member now
  keeps its place on the circle and goes on round from there (`Ambush.scareStep`): 1.3 to 2.9
  tiles, as before the squats (1 to 3).
- **An adversarial review** of the integration found and fixed: the band's sped-up squat rate
  (×2.5) staying on Jack's and Watson's run when the fright ended in the middle of a squat (an
  action's playback rate now ends with the action, in `Actor`, with a test), Aleaume's 8-frame run
  in the 7.7 tug played at a fixed 10 fps, half the pace of Zampanò's beside him (both now use the
  authored timing), and two stale passages here and in `ASSETS.md` (armoured Watson's scale, the
  band's missing squat).

## The title portrait: Zampano-Samemala-4

- The owner asked for `assets/starting-page-images/Zampano-Samemala-4.gif` on the title page in
  place of `-3`. Same size (1024 × 1536, transparent), same 3.9 s loop and delay pattern, the dog
  in the same place (identical bounds, first frame and all frames, so the title's crop box and
  layout are unchanged), 110 frames instead of 99, every frame redrawn.
- Bundled as before: a lossless animated WebP made with Pillow (`app/Zampano-Samemala-4.webp`,
  3.0 MB against the GIF's 7.5 MB), checked against the GIF frame by frame (visible pixels and
  every delay identical) and decoded in the browser with `ImageDecoder` as the title does. The
  `-3` WebP copy is gone (the `-3` GIF, its source, is kept with the others, unused). The APK
  grows by about 0.7 MB.

## Disco lights on the title; doubled treats; the band rushes in at a big NOW!

The owner asked for strobe disco lights on the title page, "good with the funky music", and, for
the Green Zone walk (story 1.0): the treats doubled and better distributed, and Bagnaskiz's band
coming from the sides, from outside the screen, instead of waiting in the middle, "so it's more
sudden", right when a big NOW! appears, "like a big sound".

- **Disco lights** (`ui/discoLights.ts`, `TITLE.DISCO`): coloured beams sweeping down from the top
  edge, mirror-ball specks drifting across, a coloured wash on every beat and a short white strobe
  on the first beat of every bar, over a darker room (a black veil on the backdrop only: the
  logo, the portrait and the buttons are not lit). On the beat of the title music: its tempo and
  first beat were measured on the track's kick drum (123.36 BPM, first beat at 0.130 s; the grid
  holds within 5 ms over its 63 s), and the lights follow the playing element's clock less the
  output latency (`AudioEngine.musicPosition`), eased in, snapping when the track loops; before
  the first tap (no music yet) they keep the same tempo by themselves. **Photosensitivity**: about
  two flashes a second at this tempo, under the three a second of the WCAG general flash
  threshold, and never a full-white screen (the strobe at most 20 %); `tests/discoLights.test.ts`
  counts them over a minute.
- **Doubled treats, spread better**: 88 instead of 44, 48 on the road (one every ~2.5 tiles) and
  40 out on the lanes. The lane treats used to go one per strip of the walk, which lined them up
  along the outer lanes and left the loops round the ponds bare; they are now placed farthest-first
  over the whole lane network (each on the lane tile farthest from every treat so far). Measured
  on the map: no gravel more than 6 tiles from a treat (14.3 before; the old method with 88 still
  left 8.3) and 91 % of it within 4 tiles (60 %). The cost is the owner's call and is kept in view
  by `tests/balance.test.ts`: a dog eating everything on the road eats 48 and poops 12 times (it
  was 32 and 8); one taking the west spine eats 21 and poops 5; hunger never runs low.
- **The ambush**: the band is no longer on the field before the middle. Their voices still come
  from a quarter of the way, now from off-screen, from the side each speaker will come from (kept
  in view at its edge). At the middle a big NOW! (`ui/shout.ts`: a white flash, the word at the
  largest whole scale fitting 78 % of the view's width on a red-and-yellow jagged burst, punching
  in, shaking, blowing away; with a new synthesized `boom` under Bagnaskiz's bark) and, in the same
  step, the band rushes in: Bagnaskiz from the left, Jack and Watson from the right
  (`AMBUSH.ENTRY_DIRS`), each starting just outside the view on open ground with a clear straight
  run in to Zampanò (`systems/ambushEntry.ts`, pure: nearby angles are tried when a hedge or the
  pond is in the way). Measured on the map from every spot where NOW! can fire, on a phone-sized
  and a tall view: 344, 350 and 350 of 352 come from off-screen; the rest from the farthest clear
  spot in view, or close by. The beat between the shout and the jump (`NOW_BEAT`) and the band's
  waiting spot (`spot`, `REACH`, `APPEAR_AT`) are gone; they run in faster (9 tiles/s) since they
  come from farther. The fright, the poops and the run off are unchanged.
- **An adversarial review** found and fixed: the mirror-ball specks lay on one diagonal line (the
  scatter formula was linear; now the seeded `Rng`); the two edge beams leaned outward and were
  mostly off the screen (they now lean in, and all four cross the room); a Zampanò running up the
  road through NOW! could outrun the band member coming from behind, so the fright started with
  him far off (they now run at their speed plus his; a smoke check runs through NOW!); dead
  `REACH` / `APPEAR_AT` tuning and comments still describing the waiting band; a stale treat
  placement comment.

## The NOW! is just the word; the title's beams come from lamps above the screen

The owner asked for the Green Zone's NOW! to be "just a big text (no spiky balloons)" and for the
title's strobes to start "outside of the screen".
- **The NOW!** (`ui/shout.ts`): the red-and-yellow jagged burst and the white flash are gone; the
  word alone, black-edged with a yellow glow so it reads on the lawn, now at the largest whole
  scale fitting 88 % of the view's width (was 78 %), still punching in, shaking and blowing away.
  `AMBUSH.SHOUT_FLASH` is removed.
- **The beams** (`ui/discoLights.ts`, `beamAt`, pure and tested): each lamp hangs
  `TITLE.DISCO.BEAM_ORIGIN` (0.45) view heights above the top edge, on the line through the point
  where its beam used to start, so the sweep on the screen is unchanged but every beam comes in
  already wide (at least 8 px at the top edge) instead of from a visible point; the half-spread
  is narrower (0.06 rad, was 0.085) so the cones are about as wide at the bottom as before.

## Green Zone: treats here and there like Sonic's rings; much less poop

The owner, on the Green Zone walk (story 1.0): "Add more treats, he doesn't have to follow them
like a trace, must be here and there (like Rings in Sonic The Hedgehog)", and "Zampanò is making
too much poop, difficult to play."

- **Treats in groups, scattered** (`systems/placement.ts` `treatGroups`, numbers in `TREAT`): 160
  treats instead of 88, and no trail. They lie in small groups: short rows of 3-5, arcs of 4-6,
  little circles of 6-8, diamonds of 5 or 8 (a square on the grid is a diamond on screen), 0.9
  tiles apart inside a group, and the last 6 treats alone in the widest gaps. Each group goes round
  a spot drawn among those farthest from every treat so far (within 85 % of the farthest), so the
  whole park is covered evenly but not on a lattice; the park's edge counts as a treat seen in a
  mirror (1.5 times the distance to the hedge), or the farthest spots would all be against the
  hedges. A shape that does not fit (a hedge, a trunk, the pond) is turned, shifted, then shrunk,
  down to one treat, never dropped. Rows never run straight up the screen: there 0.9 tiles is only
  10 px and the bobbing bones stacked into each other. Treats stay on dry, prop-free ground
  reachable from the start, clear of hedges and trunks (0.3 tiles), 2.5 tiles from the start and
  the exit, and 4 tiles from any other group. The level data is just `spawns.treats.count`; the
  road trail, the side lanes (`route`, `side`, `maxOffset`, `minSpacing`), the trail along the
  shortest walk for a level without a road (no level used it) and `TREAT.ROUTE_WANDER`,
  `SIDE_MIN_ROUTE_DISTANCE`, `SIDE_PROGRESS` are gone. Measured on the map (level seed): 36
  groups, 6 alone, 108 treats on gravel and 52 on the lawns, the longest chain of treats each
  within 1.6 (or 3) tiles of the next is 8, one group (the old road trail chained 48 at 3 tiles);
  no reachable dry tile more than 9.5 tiles from a treat, 90 % within 6 (the 88 single treats:
  10.1 and 96 %, the price of grouping them). Placement takes about 8 ms on the dev
  machine (30-60 ms the first time). `tests/systems.test.ts` checks all of it.
- **Much less poop**: treats are the only thing that fills the digestion meter, so `TREAT.DIGESTION`
  went from 26 to 3.5: a poop every ~29 treats. Eating all 160 makes 5 poops (560 / 100, the meter
  at 60 at the end), where eating all 88 made 22. The warning, the squat, the surfaces and the pee
  that cleans are unchanged. `tests/balance.test.ts` checks the bound on the real level data, and
  plays it through the real meter. Its bots: at 2.5 tiles of greed, the spine bot eats 19 (0
  poops), the road bot 61 (2; it ate 48 and pooped 12 before); going for any group within 5
  tiles, 49 and 89 (1 and 3 poops), never more than 33 tiles between two treats.
- **Hunger per treat unchanged** (16): 160 treats offer 2560, while walking for the whole par time
  (240 s) burns 715 and running 1085; the hungriest bot (the spine, eating only what is within 2.5
  tiles, 82 tiles without food along the hedges) never drops below 44.
- The `m2` screenshot ate the four nearest treats to show the warning; it now eats the nearest
  until the warning starts (29).

## The cast in armour throughout the dream

The owner: "When in Dream part of the game characters must show their armored versions."
- **The rule** (`dreamCostume(who, chapter, playAs)` in `campaign/state.ts`, pure and tested in
  `tests/dreamCostume.test.ts`; the map is `DREAM_ARMOUR` in `assets/manifest.ts`): in levels 2-7
  (`isDreamChapter`, now also used by `fadeCommozione`) a script's `jack`, `watson`, `santina`,
  `confusione` or `sbrimbrulon` becomes `jackKnight`, `watsonKnight`, `santinaKnight`,
  `confusioneKnight` or `sbrimbrulonKnight` (the delivered armoured sheets, with the same twelve
  actions). Everything else is left as written: levels 1 and 8, keys already armoured (the scripts
  that name `xKnight` keep working), the cast without armour, Zampanò (his costume follows the
  campaign, `dreamSkin`) and Bagnaskiz, whose dream faces (the marshal, the emperors) stay the
  scripts' choice until his announced redesign.
- **Where it applies**: `StoryScene.addActor`, the one place a story character is created (used
  by `stage()`, `actor()`, the scripts' `ctx.addActor` and so by the chapter helpers, which only
  move actors already placed); the BoatGame rocks an actor placed that way; the TugGame already
  pulls `confusioneKnight`; the LaddersGame shows only Zampanò. Every armoured sheet is loaded at
  boot with the other delivered sheets (`BOOT_CHARACTERS`), and `addActor` still asks for the key
  it shows. (Superseded 2026-12-12: the boat draws its own scene and rocks no actor, its mate
  dressed as on the stage by `ctx.dress`; the tug's friend is level data; every board shows the
  dog played in his dream costume, `ctx.costume`.)
- **Portraits** (`DialogueBox.portraitFor`, set by `StoryScene.portraitOf`): in the dream a
  speaker's portrait is his armoured sheet, as his figure is, and Zampanò's is the skin he wears on
  the stage (the knight; the other dog's armour with `?as=`). Plain in levels 1 and 8, except where
  a stage still dresses him in the dream's armour (8.1, the dream's last scraps): his portrait
  wears it too.
- **Played as another dog** (`?as=sbrimbrulon`): the played dog already wears his own armour, so a
  plain copy of him in a script stays plain rather than becoming a second armoured one; the
  scripts' own armoured Pierre (`sbrimbrulonKnight`) is unchanged, and his portrait stays armoured.
- **Consequences for the story** (in `docs/BACKLOG.md`): Jack, who wants the armourer's things in
  2.3, already wears his own; Watson (the Venetian sailor) and Santina (a woman on the walls of
  Constantinople, 7.3) wear the crusaders' red cross; armoured Watson's clips, drawn at uneven
  scales, are now on screen (4.1, 4.2, 7.4). No line or scene changed.

## The bucket on his head (1.1), the great helm (2.1), and a visor slit that stays on him

The owner's report on 1.1: "screen cuts if character's not moving" (on a tall phone the top
45 % went dark, then a strip of lawn, then dark again: Zampanò was not in the strip) and "there's
no bucket in Zampanò's head". Asked, the owner chose to keep the mechanic and fix it: draw the
bucket, let it tip down over his eyes as the view narrows to a slit centred on him, so he never
disappears; the same for the helmet of 2.1.
- **The slit** (`story/visorSlit.ts`, pure, `tests/visorSlit.test.ts`): the bands were fixed
  shares of the screen from its top and bottom edges, so the slit sat in the middle of the screen
  wherever he was (at the start of 1.1 the camera is held by the map's edge and he stands low).
  Now each band closes in toward his head (`VISOR_SLIT.FOCUS` px over his feet) in proportion to
  its distance from it; together they still cover 0.91 x visor of the view (the old 0.5 + 0.41),
  so with him in the middle the picture is the old one. They never come nearer than
  `VISOR_SLIT.ABOVE` px over his feet and `BELOW` px under them: the dog, the gear on his head and
  a margin always show, tested on phone-sized, tall (915 px) and short views, with him near the
  top, the bottom or off the view. `STORY.VISOR` (when and how fast it slips) is unchanged.
- **The bands' look** (`story/visorOverlay.ts`) follows `ctx.visorStyle`, set by what he wears:
  `bucket` is the inside of the red bucket (dark red, a ribbed red rim with a lit edge along the
  slit), `helmet` the old dark steel with a bevel and a row of rivets. Their own Graphics, under
  the fog/flash overlay and under the HUD, the touch controls, the dialogue and the cards (layer
  order unchanged for those), redrawn only when the slit, the view or the style changes. The
  fog/flash overlay is no longer cleared every frame when it shows nothing.
- **The gear** (`story/headGear.ts`): an entity right after him in the depth order
  (`depthBias` 0.001: over his head, under whatever stands in front of him) that follows him, sits
  on his eyes as measured on the delivered sheets (`HEAD_FITS` in the manifest, per skin and
  direction, lower while he sniffs; other dogs played with `?as=` use the knight's), and slides
  `HEAD_GEAR.DROP` (7) px down as `ctx.visor` goes to its MAX, tipping forward the way he faces;
  it leans back when pushed up and rattles a little while he walks. Angles snap to small steps so
  the pixel art does not shimmer. The pose is pure (`story/headGearPose.ts`);
  `tests/headGear.test.ts` checks on the plain and armoured sheets that pushed up his eyes show
  under it and slid down the rim covers them while its top still covers his head (and the tip of
  his own helmet).
- **1.1**: the bucket goes on at the CLONK (down over his eyes, as before the visor was at MAX)
  and at the SLAP it is knocked away from Confusione's paw: it spins across the lane (2.2 tiles,
  stopped by hedges), lands on its side, rolls a little and **stays there as a prop** until the
  scene ends ("THE BUCKET ROLLS AWAY ACROSS THE LANE").
- **2.1**: the great helm goes on with the stage, over his own armour, and when the walk ends
  (`ctx.visor = 0`, as before) it **lifts off and fades** (the dream just takes it back).
- **Sprites**: `sandBucket` (20 x 17, red plastic, upside down, yellow star and handle) and
  `bigHelm` (26 x 20, dull steel, eye slit and cross, breaths, rivets) are procedural placeholders
  (`assets/placeholders/headGear.ts`) registered in `SPRITES`, replaceable with a `file:` strip
  (ASSETS.md says what the fit numbers mean). Dialogue, cards, the walk mechanic, the scene order
  and the autopilot are unchanged; 1.1 and 2.1 are won by the playtest as before.

## The GLOSSARY becomes a dictionary of pages; one beam on the title

The owner: "implement Glossary: add CRUSADER, KNIGHT, JOURNEY (PILGRIMAGE) and the values they
carry taken from Alessandro Barbero's conference + these entries about bullying (pdf) that you can
translate to English and synthesize to fit the Glossary format", and on the title "get rid of
multiple strobe lights, only 1, and its upper origin point outside the screen".

- **The card turns pages** (`scenes/glossaryScene.ts`, data in `scenes/glossaryEntries.ts`).
  41 pages in 7 sections: THE GAME (supervillain, unchanged and first), THE CRUSADE (crusader,
  knight, journey/pilgrimage) and the five sections of the bullying glossary (key words 10, roles
  4, dynamics 6, power 5, what to do 12). Every page keeps the format of the first one: the
  headword, a rule, a pronunciation or origin line, labelled senses, and the sense the game is
  about circled in red by hand (it draws itself as the page opens): the **values** for the
  crusade's words, the **key idea** for the bullying words. A faded note (the book's story for
  each key word; "move 1 of 3" for the three moves the book puts in order) and the source close
  the page. `<` and `>` (taps; left and right keys) turn the pages, going round; up and down jump
  to the previous or next section; CLOSE, a tap outside, Enter / Space / J and Back close it as
  before. The page counter sits above the buttons.
- **One card size.** The card is as tall as the tallest page at that width (pure layout,
  `layoutPage` / `tallestPage`, tested), so the buttons never move as the pages turn. On a phone
  it uses the normal layout. A desktop window is at most 0.62 as wide as it is tall, so the view
  can be only 300-325 px high. There the card goes **compact** (`fitCard`): no GLOSSARY heading,
  no page counter, tighter gaps, narrower margins. Every common window size still shows whole
  pages with the buttons on screen (tested with `computeViewport`). Below about 300 px the text
  is cut at the bottom, never the buttons.
- **Checked by an independent reviewer** against the owner's file (Italian and English) and
  Barbero's transcript: no claim is unsupported. Ten wordings were corrected, for example the
  knight's "vanguard" (Barbero's *avanguardia*) for "front rank", "the finest loot" (not "the
  gold"), and "the bully ends up alone" (the Italian *il prepotente resta solo*). The circled text
  and the section titles are centred line by line, so the ring holds every line.
- **The ring** around a block of several lines is a superellipse, squarer than the ellipse of the
  first page (which keeps its ellipse), so it holds the line ends inside the card's width.
- **Sources** (`docs/STORY-SOURCES.md`, "The glossary"): the crusade's pages paraphrase Barbero's
  lecture (the transcript in the repository root), not quoting it; the bullying pages are the
  owner's glossary from Pellai and Tamborini's *Io dico no al bullismo* (Mondadori, 2021), in the
  English the owner's file already gives, shortened to fit the card (about 20 characters a
  line). Each page names its source at the foot.
- **The title's lights**: one beam (`TITLE.DISCO.BEAM_X = [0.5]`, half-spread 0.08), from a lamp
  0.45 view heights above the screen (unchanged), so the beam comes in already wide and its
  source is never seen. The beat's coloured wash and the bar's white strobe stay (they have no
  source: they tint the whole screen).
- **Not merged**: the Green Zone band as a constant threat (branch `worktree-wf_ea9ebc2c-027-2`)
  is set aside at the owner's word ("skip also band as constant threat in the whole game, we are
  drafting prototype").

## The controls no longer vanish after a second cut-in during a walk

The owner, on 2.3 (the touch controls gone while picking up the sword, the belt and the shield):
"check why at level 2.3 the controls suddenly disappear (and I guess in other parts of the game
as well)".

- **The cause**: a card or a line that cuts into a walk (`StoryScene.interrupt`) turns the
  controls off and queues the walk again inside a `ResumeStep`, whose start calls the walk's
  `resume` (the controls come back). A second cut-in during the same walk wrapped that
  `ResumeStep` in another one, which had no `resume` to pass on: the walk went on with the
  joystick and the buttons off. In 2.3 that was the second pickup. It happened in any walk with
  two or more cut-ins.
- **The fix** (`story/step.ts`): a `ResumeStep` never wraps another one (it keeps the step
  itself), and it passes `resume` on. Tested (`tests/resumeStep.test.ts`).
- **The guard**: `npm run playtest` now checks, frame by frame, that a walk always has its
  controls on, and fails if not. Checked both ways: with the old `ResumeStep` it fails on 2.3, and
  with the fix the whole campaign passes.

## Step 0 of the restructure: a deterministic harness, the locks and their baselines

BLUEPRINT.md asks for proof that each restructure step changes nothing the game does or shows.
Two runs of the old scripts could not prove it: Math.random was unseeded, the game's loop ran on
wall-clock time between the scripts' waits, and textures arrived whenever their loads finished.

- **The harness** (`scripts/harness.mjs`) changes nothing in `src/`. An init script, installed
  before the game loads, seeds Math.random (mulberry32), fixes Date.now, keeps
  requestAnimationFrame from ever calling back (so time moves only by `__sv.step(n)`) and counts
  the asynchronous work the game starts (fetch and bodies, image loads and decodes,
  createImageBitmap, ImageDecoder, fonts, audio decoding, worker round trips). Between batches of
  steps the harness waits for that work, and for the network, to go quiet, so a texture always
  lands at the same step. Fixed viewport (400 x 860, touch, scale 1), locale and time zone; input
  only through the game's Input object. Playwright's waits poll on a timer, since the page's rAF
  never fires.
- **The playtest** now runs in the harness: seeded by default (`--seed N`, `--seed off`), and
  `--save file.json` dumps the saved data. The same options give the same report, byte for byte;
  the autopilot's exploration of chance is now one seed at a time (pass other seeds to vary it).
- **The locks** (`npm run lock -- record|check|prove`, `scripts/lock.mjs`): the playtest lock (the
  whole campaign, choices "first" and "random"), the save lock (the saved JSON after those runs)
  and the pixel lock (stepped captures of the lock list, `scripts/lockCaptures.mjs`: title,
  options, controls, couch, glossary pages; the Green Zone walk, digestion, attack, ambush,
  briefing, pause, snap and level end; the story with the bucket and the helm's visor down, 2.3
  after the second pickup, 3.4, 4.1, 5.4, 6.2, 6.3, 7.1 saturated, 7.5 and its smoke, 8.1, the
  story pause and the level-end snap; and the other art bank). Baselines in `docs/baselines/`.
  The lock list of BLUEPRINT.md named "6.4 with the bleach": there is no 6.4; the filter is used
  in 7.1 (saturated), which is captured.
- **The controls checks** (`npm run smoke -- controls`): the joystick and buttons come back after
  the story pause (Back and RESUME), after two cut-ins in one walk (2.3) and in the Green Zone after
  the briefing and the pause. Put back the old ResumeStep and the 2.3 check fails.
- **The captures depend on the machine** (software WebGL): on another machine, `prove` and then
  `record` at the same commit before checking.
- **A bug the seeded playtest found at once:** the fire's frame (`walk.ts`) was
  `floor((time * 8 + x) % 3)` with `x` the flame's screen x, negative left of the map's centre
  line, so those flames asked for `flame_-1`..`flame_-3` (missing textures) whenever the 7.5 fire
  spread there (the "random" choices run, every time). The remainder is now taken positive. Fixed
  before the baselines were recorded.

## Gameplay pass 1: feel, controls, reading time, wayfinding, the Green Zone loop

After the restructure the owner asked for gameplay first and left the choice to us. Four
investigations measured the game in the stepped harness (movement and controls feel, the Green
Zone walk, the Level 1-2 walks, the phone controls); a judge chose eight changes that respect the
owner's constraints (no combat or mini-game work, no story text or scene changes before the
owner's Level 1 rewrite). Each was measured before and after; the campaign stays winnable.

1. **The dog no longer shimmers on screen while walking.** The sprite and the lagging camera were
   rounded to whole pixels separately, so he jumped back and forth by a pixel (18-55 reversals in
   89 frames of walking). The view is now rounded relative to the character it follows
   (`Camera.viewOrigin(alpha, anchor)`, `Entity.screenPoint`): 0-2 reversals. An axis held by the
   map bounds is rounded on its own. Drawing only.
2. **A thumb held through a card or a line drives him again.** Cut-ins switched the joystick off and
   only a new touch switched it on, so a player who kept his thumb down after a pickup card stood
   still. `PointerDevice.resumeHeld()` wakes the held joystick when the controls come back; the
   pause, a lifted thumb, lost focus and the autopilot's override still keep it off.
3. **The phone controls offer only what works.** The gesture hints and streak show SWORD and SHIELD
   only once he is a knight (never in the Green Zone or Level 1), SWITCH only with the switcher, RUN
   only where RUN is shown; the "NO SWORD/SHIELD YET" notice only in Level 2. A walk whose own
   action is a bark (the bucket in 1.1, the helm in 2.1) has one mode, so no BARK/BARK switcher.
   The Briefing's touch hint follows CONTROLS (hand, RUN mode), at most 23 letters a line.
4. **Cards stay up long enough to read** (`STORY.CARD_READ`): a timed card of 60+ characters lasts
   at least 0.8 s + characters / 17, with the blinking TAP, and past 6 s it waits for a tap; shorter
   cards keep their scripted time. 124 timed cards: 65 unchanged, 34 longer, 25 wait for a tap (the
   2.3 control tutorials, three of 1.2's lecture scraps, KNOCKED DOWN). The autopilot still taps.
5. **The walks show where to go** (`STORY.GOAL_POINTER`, `systems/story/goalPointer.ts`): the goal's
   name (or the nearest spot's or shard's) above it when in view and he is more than 2.5 tiles
   away, or beside the arrow when off-screen; the arrow is steady, outlined and kept between y 80
   and h-150, clear of RUN and the gesture hints; under the visor a target behind a band is pointed
   at from the slit's edge. The scripts had always named their goals; nothing drew the names.
6. **Green Zone hunger matters again.** "Not eating at all still loses a life" had stopped holding on
   the 122-tile road (eating nothing ended at +17 hunger). Now `HUNGER.START` 70, drains 1.6 / 3.6 /
   6.1 (idle / walk / run) and `TREAT.HUNGER` 6: eating nothing loses a life at about 21 s; the road
   walker dips to 39 (was 74). The digestion warning counts down only while he can move, so the
   band's fright no longer eats it (`Rules`: `digestion.update(player.controllable ? dt : 0)`).
7. **The Green Zone teaches its loop on screen**: one-time tips on the banner's hint line
   (`FX.TIP_TIME` 3 s), a green ring pulsing on the nearest bush or tall grass while a poop is
   coming (`DIGESTION.HIDE_SEARCH` 10, `HIDE_PULSE` 0.45; `systems/greenZone/hideSpot.ts`),
   "POLLUTION SURGE!" kept inside the view, one bone popup at a time, and the star row blinking when
   the stars change (`FX.STAR_FLASH` 0.9).
8. **He rounds wall corners instead of stopping dead.** Per-axis collision stopped him on corners
   that jut out (49.5 % of corner contacts in the Green Zone, 4.8 % now) and let him through a hedge
   gap in 55 % of rough tries (79 % now). Zampanò alone uses the push-out `GameMap.slideCircle`
   (`PLAYER.COLLISION_PASSES` 4); actors, critters and the head gear keep `moveCircle`, so the
   scripted paths do not change. A square beyond a side that faces another blocked square is
   skipped, so a wall of many tiles slides like one wall.

The config lock and the baselines were recorded again after the pass (the only intended changes:
the playtest's paths through item 8, the Green Zone's HUD and tips, the story captures' pointer and
switcher). Deferred with reasons (in BACKLOG.md): animating from the actual motion, a wider sideways
look-ahead, facing hysteresis, the ambush timings, surge stains as cleaning targets, the ball's
magnet, the resting ghost joystick, confirmations on RESTART / SKIP SCENE, and the Level 1 scene
fixes that wait for the owner's rewrite.

## Gameplay round 2: movement feel, the Green Zone's tips and hide ring, goal names on one line

The next items of the backlog (§1b), measured before and after like pass 1. Both groups left the
campaign playtest and the saves byte-identical (only the screen changes); the config lock was
recorded again with the new keys.

1. **He no longer walks on the spot against walls.** The walk cycle, his facing and the camera's
   look-ahead followed the stick even when a wall held him back: pushed into a hedge he played a full
   walk and the camera looked 19 px into the hedge; sliding along it his feet ran 3x too fast and he
   faced the hedge. Zampano now records his actual motion (`motionX/Y`, `heldBack`), and
   `systems/player/stride.ts` picks the stride (the velocity capped by the motion), the facing (the
   slide direction while held back and sliding) and the look-ahead (the motion, none when stuck).
   The velocity itself is unchanged, so the scripts and the Green Zone read the same values; pushing
   a wall is not rest, so he stands and does not sit. His movement literals moved into `PLAYER`.
2. **A wobbling thumb no longer flips his facing.** It flipped about 3 times a second at a sector
   edge; now 0-0.2. The hysteresis (`PLAYER.FACING_HYSTERESIS`: 6 degrees on the stick's angle,
   stopping 1 degree short of an exact diagonal or axis) applies to the joystick only
   (`Input.moveAnalog`): keys, the autopilot and scripts keep the exact rule, frame for frame
   (keyboard up+right is only 4 degrees inside its sector, which is why a plain band was rejected).
3. **He sees further to the sides** on a portrait phone: `CAMERA.LOOK_AHEAD_X` 40 (was 22),
   `LOOK_AHEAD_Y` 16.5 (the old 22 x 0.75, unchanged): 5.3 tiles ahead walking sideways (was 4.5).
4. **The Green Zone's tips wait in turn** (`systems/greenZone/tipQueue.ts`): one at a time, in order,
   each for `FX.TIP_TIME` 3 s, `FX.TIP_GAP` 0.25 s apart; none shows or counts down while the attack
   has the banner's line, and a tip cut short shows again, whole. Before, a surge within 3 s of the
   warning replaced POOP IN A BUSH!, and a tip fired during an attack was lost.
5. **The hide ring reads**: its own Container (`entities/effects/hideMarker.ts`) over the props and
   characters, 2 px hot pink with a black shadow (`DIGESTION.HIDE_RING_WIDTH`, `HIDE_RADIUS`,
   `HIDE_RING_TIME`); about 98 % of it is seen (was 56-75 %).
6. **Goal names fit on one line**: `STORY.GOAL_POINTER.CAPTION_MAX_W` 96 -> 112 (THE HEDGE GAP,
   SANTINA'S GATE, THE CHAIR LEG, THE COURTYARD, ACCOUNT BOARD...).

## Owner's requests: pause menus, RUN by the stick, the resting joystick, the ivy gate in 1.1

The owner, testing pass 1 on a phone: "proceed with small menu items and skip scene even at level 1
(skip scene will be removed later for final release). Set Run without press as default option and
put some asset like an ivy gate to reach and go through to finish level at the end of Level 1.1."

- **SKIP SCENE in the Green Zone too.** Every story sub-level's pause already had it (1.1 included);
  the Green Zone walk's pause (1.0) did not. It is there now while the walk is the story's 1.0
  (never with `?skip=game`): 1.0 ends as reaching the exit does (coins and time to the story, 1.0
  complete and saved, then 1.1's card), without the snap, the Level End score or a record. **One
  switch for the release**: `DEV.SKIP_SCENE` (config/dev.ts, true now) removes it from both pauses.
- **CONTROLS in the Green Zone pause** (the CONTROLS screen of OPTIONS; Back returns to the pause).
  Walk pause: RESUME, RESTART, [SKIP SCENE], SOUND, MUSIC, SOUNDS, CONTROLS, QUIT TO TITLE.
- **RESTART / SKIP SCENE ask first** in both pauses (`core/flow/confirmOver.ts`: the title's
  ConfirmScene, NO selected first; NO, Back and Escape bring the pause back; a double press of YES
  acts once). QUIT TO TITLE, and RETRY on Level End and Game Over, still act at once.
- **RUN without a press is the default** (CONTROLS > RUN: PUSH STICK; the row cycles PUSH STICK ->
  HOLD -> TAP ON/OFF). He runs while the joystick is pushed past `INPUT.STICK_RUN_AT` 0.8 of its
  radius (about 18 of 22 px; he walks at full speed from about 0.63, so a light push walks); there
  is no RUN button, the energy ring sits around the joystick's base and its knob turns green while
  the push runs. Everything that forbids running still does (noRun walks, energy, MIN_TO_RUN);
  Shift and K run in every mode. Old saves: `Settings.runDefaultV2` moves a saved HOLD (the old
  default) to PUSH STICK once; TAP ON/OFF stays, and choosing HOLD again later sticks. In 7.6, where
  running sends him back, a touch player in PUSH STICK is told once per walk "PUSH LIGHTLY: A FULL
  PUSH RUNS".
- **The resting joystick**: on a touch device, while the joystick is enabled and no thumb is down,
  a faint ring and knob where the thumb usually lands (`INPUT.GHOST_JOYSTICK`). Drawn only, never
  hit.
- **Semantic walk-through landmarks.** A physical threshold is explicit goal data, never inferred
  from the last walk of a scene. `goal.landmark` selects one of the final palette-aware styles
  (park, ivy, gangplank, camp, courtyard, palace, breach, shattered), with NE/NW orientations.
  Every threshold is two non-solid pieces at the existing goal: the back piece sorts behind him,
  the front/arch in front, and the centre remains open. Goal coordinates, radii, completion and
  autopilot remain marker-driven; rings and HUD arrows remain for accessibility. The stage owns
  and deduplicates the pieces until the map changes, so scene-specific gates do not leak through
  reused maps. The 1.1 ivy style replaces the former `ivyGate` placeholder (and its
  `STORY.IVY_GATE.POST`: the pieces now sort `EXIT_LANDMARK_DEPTH_BIAS`, the same 0.6 tile, either
  side of the goal); 1.1 still places it before its opening card, and he still walks home through
  it after Confusione's slap and her line (docs/STORY.md).
- **Only real thresholds get exit art.** The Green Zone's map `E`, 1.1's ivy gate, 3.4's gangplank,
  7.2's landward camp entrance, 7.5's burned courtyard, 7.6's throne-room door, 7.7's
  breach and 8.1's shattered dream threshold use the family. 7.6 has one door, at the foot of the
  carpet ('S'), placed with the stage: he walks in through it and leaves through it (the zip put a
  second portal at the audience spot '4', in the open middle of the hall, which is no threshold). Santina's wicket and Jerusalem's city
  gate reuse their existing map props. People, bowls, beds, pickups, fights, survival steps,
  mini-games and the loot pile do not receive misleading gates.

## Owner's Green Zone tuning: 60 s of hunger with a faint end, a longer run, 5 pees, S trails

The owner, after playing the Green Zone (1.0; "Greenzone level 1.1" in their words): "21 sec for
Hunger is too little: raise up to 30 sec for hunger starting and other 30 sec for dying (60 sec.
total, with last 10 sec. lower total speed); increase the Run stamina recharge speed down to 3;
increase the Run stamina up to 7; increase the pee up to 5; add s-shape Treats paths; add in-game
controls option." The last one was already there (pause > CONTROLS, since the previous APK): the
owner confirmed nothing more is wanted.

- **Hunger: 30 s, then 30 s more, the last 10 slower.** From a full bar (he now starts full:
  `HUNGER.START` 100, was 70) he is hungry after `SATED_TIME` 30 s (the existing hungry state, now
  at 50: the bar blinks, EAT TREATS!, stamina recovers at half speed), and starves (a life lost)
  `HUNGRY_TIME` 30 s later. In the last `FAINT_TIME` 10 s (hunger at or below `HUNGER.FAINT`, 16.7)
  he is faint: walking and running at `FAINT_SPEED` 0.7, a factor on the lives' speed cost and the
  terrain (`Rules` sets `speedMul = livesSpeed × hungerSpeed`), back to full speed as soon as a treat
  lifts him out of the band; the bar turns red and blinks twice as fast, and TOO HUNGRY: SLOWER! is
  told once per faint (taken back if an attack kept it waiting until he was fed). The drains are
  derived in `config/greenZone.ts` from those seconds (1.67 a second moving, 0.74 standing still).
- **Running drains hunger as walking does** (`RUN_DRAIN_RATIO` 1; it was 6.1 / 3.6, "the same
  hunger a tile", see "Faster Zampanò" above). With RUN by the stick, the default, a full push runs
  whenever the meter allows (about 2/3 of the time), and the owner's 30 + 30 s came out as 19 + 22.
  Now the seconds hold whether he walks or runs; standing still lasts 135 s.
- **Kept as they were**: a treat is still 6 of the bar (`TREAT.HUNGER`), so at the slower drain it
  buys 3.6 s of moving instead of 1.7; starving still refills the bar halfway, which is now exactly
  the hungry line (30 s to eat before the next life). The ball's fetch (8) and the bully's bump (6)
  cost the same share of the bar, so more seconds than before.
- **Balance** (`tests/balance.test.ts`): eating nothing no longer loses a life on the shortest walks
  (the spine, 35 s, ends at 41: hungry, not faint; the road walked straight, 28 s, at 54); walking
  the whole par time without food still does. A dog eating what he meets stays out of the hungry
  band (never below 77 on the spine, 91 on the road).
- **The RUN meter: a 7 s sprint, 3 s to refill.** `ENERGY.SPRINT_TIME` 7 (was 5 s) and
  `RECHARGE_TIME` 3 s from empty to full while walking (was 7.7 s); standing still refills faster in
  the old proportion (1.6 s, was 4.2). `MIN_TO_RUN` stays 35, so after emptying it he runs again
  about 1 s later. It is the same meter in the story walks: the playtests still win every sub-level.
- **5 pees** (`BLADDER.MAX_CHARGES` and `START_CHARGES` 5, was 3; one back every 18 s, all of them
  at water). The PEE button draws one droplet per charge on a quarter arc above it, mirrored for
  the left hand, clear of BARK, RUN and the screen's edge (`tests/touchControls.test.ts`).
- **S trails of treats** (`TREAT.GROUPS`: `{ shape: 's', weight: 1.75, sizes: [9, 11] }`): a full
  sine wave standing upright on screen, along the way the walk goes, 57 × 90 px at 9 treats and
  66 × 112 px at 11 (`S_SLOPE` 45). Its treats are `S_SPACING` 1.2 tiles apart (the other groups
  0.9): up the screen a tile is only 11 px, and at 0.9 the bobbing bones would touch at the bends;
  the S is checked against the bone's box (13 × 8 px plus its 3 px bob, `TREAT.BOB`), rows keep
  their 16 px rule. Lying flat, the S was a shallow wave always across the road, and 225 px wide at
  1.2. Where it does not fit upright it becomes a smaller S, then a row, then one treat. Level 1 has
  3 S trails among 34 groups (31 of its 160 treats), at 0.45, 0.49 and 0.83 of the walk; over seeds
  1-40, 3.4 a park on average. Adding a shape reshuffles every group (the random draws move), so
  the park's layout changed; coverage and the bots' bounds hold.
- **Left-handed, the radar moves to the bottom right**: the mirrored BARK button sat on it.

The config lock and the baselines were recorded again: the Green Zone captures (and the park behind
the title) show the new treats, the full bar and 5 droplets; the two whole-campaign playtests and
their saves came out byte for byte as before (the autopilot never runs the RUN meter dry in the
story walks, so the longer sprint changes nothing there).

### Hunger 20 + 20 s, no faint (the owner, the next day)

"Reduce total ... time to 40 sec (20 + 20, remove last 10 with less power)": the owner's words
say "Run stamina", the numbers are the hunger timeline's (30 + 30 with the slower last 10), so
it is the hunger that changes; the RUN meter keeps its 7 s sprint and 3 s refill. Now
`HUNGER.SATED_TIME` 20 and `HUNGRY_TIME` 20: hungry after 20 s of moving (walking or running), a
life lost 20 s later; standing still he lasts 90 s. The faint is gone: no slower speed, no TOO
HUNGRY tip, no red bar (and with it `HUNGER.FAINT`, `FAINT_TIME`, `FAINT_SPEED`, `hungerSpeed`,
`TipQueue.drop`); the lives' speed cost is set once by the scene, as before. A treat (6 of the
bar) buys 2.4 s of moving. Eating nothing on the shortest walks leaves him hungry but alive (the
spine, 35 s, ends at 12; the road walked straight, 28 s, at 31); the par time without food burns
six bars. A dog eating what he meets stays out of the hungry band (never below 64 on the spine, 86
on the road).

## QUIT TO TITLE and RETRY ask first (the owner)

"Fix Quit to title and Retry should ask first confirmation." Every QUIT TO TITLE and RETRY now asks
with the same yes / no question as RESTART and SKIP SCENE (`core/flow/confirmOver.ts`: NO selected
first; NO, Back and Escape close the question and show the menu again; a double YES acts once):
the story's pause (QUIT TO TITLE: "WHAT YOU DID IN THIS SCENE IS LOST. THE STORY BEFORE IT IS
SAVED."), the Green Zone's pause (QUIT TO TITLE: the run's score is lost), its Level End (RETRY, and
TITLE outside the story: the score stays in the records, the run's coins are not kept, since they
go to the story only by CONTINUE) and its Game Over (RETRY, QUIT TO TITLE). `npm run smoke --
progress menus` checks the pauses and Game Over; `npm run screens -- m3` shows Level End's
question (`m3-retry-ask.png`). The Level 1 scene fixes wait for the story's rewrite (the owner).


## A Green Zone test edition

"Give me an apk-ipa feedback-testing version with only level 1.1 playable. Remove the rest of the
game from the release apk-ipa." Level 1.1 is, as the owner confirmed, the Green Zone walk (story
scene 1.0). `npm run build:greenzone` builds it into dist/ (the web build iPhone testers open),
`npm run android:apk:greenzone` makes its debug APK, `npm run dev:greenzone` serves it; `build`,
`dev`, `android:apk` and `ios:sync` stay the full game.

**What it is.** Vite's mode `greenzone`: `vite.config.ts` makes index.html load
`src/mainGreenZone.ts` (and titles the page SUPERVILLAINED: GREEN ZONE TEST). It boots like
`main.ts` (`core/app/boot.ts`, shared) and runs `GreenZoneFlow`: the title with PLAY, OPTIONS, QUIT,
the lives counter and the line TEST: THE GREEN ZONE under CRUSADER (TEST: GREEN ZONE, or without
its letter spacing, where the screen is too narrow: the logical width goes down to 135 px, since
DISPLAY.MIN_WIDTH is not a floor; `fitLine`, tested over every width; superseded 2026-12-13: it is a
floor where the screen has the room, "The mini-games: the owner's calls decided for him", 1); PLAY → the briefing → the walk
outside the story, as `?skip=game` plays it (pause: RESUME, RESTART, SOUND, MUSIC, SOUNDS, CONTROLS,
QUIT TO TITLE; Level End: RETRY, TITLE, and the run's coins without a total, since nothing keeps
coins there; Game Over), every RESTART, RETRY and QUIT asking first as in the full game (Level End's
questions without the coins). OPTIONS keeps SOUND, MUSIC, SOUNDS, CONTROLS and ART (both banks'
Green Zone atlas, about 140 KB); TEXT, LEVELS and the MERAVIGLIA BOOK are the story's. CONTROLS, from
OPTIONS and the pause, shows the walk's controls alone (`ControlsScope` 'walk'): the gestures offer
OFF, ACTION BUTTON, BARK and RUN ON/OFF (a SWORD or SHIELD binding, the full game's default for the
swipes, reads OFF: it does nothing in the walk), no SWITCHER row, and a help without the knight's
keys. Back and the pause when the app
goes to the background work as in the full game. The debug URL parameters are ignored (`?art=`
aside); `window.__sv` keeps `game`, `flow`, `scene()`, `top()`, `step(n)`, `art()`. Settings and
Green Zone records use the full game's localStorage keys; the campaign save is never touched. On
Android, `-PsvEdition=greenzone` gives the APK its own id (`com.zampano.supervillained.greenzone`),
name (SV GREEN ZONE TEST) and file (`SUPERVILLAINED-greenzone-debug.apk`, or `-release.apk` from
`npm run android:release:greenzone`, shrunk with R8 and signed with the debug key like the full
game's release), so it installs beside the full game with its own saves; without the property
`android/app/build.gradle` builds the full game as before, and any other value stops the build.
The edition's index.html carries `<meta name="sv-edition" content="greenzone">`, and Gradle's
`checkWebEdition` (before `preBuild`) stops a build whose web build in `assets/public` is not its
edition: an Android Studio Run after `android:apk:greenzone` cannot make a full-game APK holding the
test edition (`npm run android:sync` first). The launcher icon is the full game's. No iOS app of its own: iPhone
testers use the web build.

**One walk flow, not two.** The walk and its screens moved out of `Flow` into
`core/flow/walkFlow.ts` (`WalkFlow`): title backdrop, OPTIONS, QUIT, briefing, walk, pause, Level
End, Game Over, glitch transitions, Back, the pause in the background. `Flow extends WalkFlow` with
the story through five hooks (`walkSequel`: CONTINUE into 1.1; `savedCoins`: the story's, or null
without one; `skipScene`: SKIP SCENE; `moreOptions`: the story's OPTIONS rows,
`ui/screens/story/storyOptions.ts`; `controlsScope`: every control, or the walk's alone) and the
story's `autoPause`; `GreenZoneFlow extends WalkFlow` with its title alone. `TitleScene` and
`OptionsScene` take optional rows (an omitted action, no row). The scripts reach the same names on
`Flow` as before.

**What it leaves out, and the proof.**
- Code: `tests/greenZoneEdition.test.ts` follows the imports from `src/mainGreenZone.ts` and finds no
  module of `story/`, `content/campaign/`, `content/maps/`, `systems/campaign/`, `ui/story/`,
  `ui/minigames/`, `ui/screens/story/`, nor `flow.ts`, `storyFlow.ts`, `campaignSave.ts`, the
  glossary, the couch or `storyMusic.ts` (the same walk from `main.ts` finds them all). In the built
  edition, THE GATE IS RIGHT HERE, VILLEHARDOUIN, CONSTANTINOPLE, MERAVIGLIA, NIKETAS and FULK are
  nowhere (each is in the full build). Main script 545 kB (173 kB gzip) instead of 814 kB (266 kB).
  What is left of the story is data the shared code carries: the sprite manifest's table (paths
  never requested), the config numbers, the pause's SKIP SCENE label (no row without the story).
- Audio: the story's own tracks (levels 2 to 4) moved to `core/audio/storyMusic.ts`, which
  `StoryFlow` hands to the AudioEngine (`addMusic`); the edition has the intro and Green Zone music
  and the twelve sounds, 4.4 MB instead of 23.2 MB.
- Images: in mode greenzone the public dir is `.greenzone-public/` (gitignored, brought up to date
  in place at every start from `src/greenZoneEdition.ts`, so a running dev:greenzone never sees its
  files vanish): the page icons, the RUN icon, the sheets of Zampanò, Bagnaskiz, Jack and Watson
  (the walk's cast; the cats are drawn in code), and each art bank cut down to `ch01_greenzone` with
  a manifest that lists only it (no floor designs: the walk has none), so no other zone is ever
  asked for. Its boot builds only that cast (`BootArt`, `core/assets/build.ts`) and draws the story
  items in code (`STORY_ITEM_KEYS`; the Professor's face is not shipped). `npm test` checks the list
  against the level data and the sprite manifest: every sprite with a delivered strip is a story
  item or shipped (a missing strip would fall back to procedural art without a word).
- In the browser: `npm run smoke:greenzone` (`scripts/greenzone-smoke.mjs`) builds the edition into a
  temporary folder, checks the build (no story text, only the title's and the walk's music), serves
  it with a plain server that answers 404 for a missing file (Vite's dev and preview servers answer
  index.html with a 200, so a missing file goes unseen there) and plays it: title and tag (also on
  a 160 px screen), the debug URLs ignored, OPTIONS and both ARTs, CONTROLS (from OPTIONS and the
  pause), briefing, walk, pause and its questions, Back, the background pause, the band's ambush,
  the exit, Level End, RETRY, Game Over, QUIT. It fails on a page error, a failed request, a
  response of 400 or more, HTML answered for a file or a missing-texture warning (a sheet removed
  from the build makes it fail). `--dist dist` checks a build already made.
- `vite.config.ts` imports `src/greenZoneEdition.ts` as `./src/greenZoneEdition.js` (TypeScript and
  Vite both resolve it to the .ts file): an extensionless import draws a Vite 8 warning on every
  run, and a `.ts` one would need `allowImportingTsExtensions` for the whole project.
- Size: the web build is 11.2 MB in 48 files instead of 42.5 MB in 120; the debug APK 15.5 MB
  instead of 45.0 MB.

## Music for levels 5, 6, 7 and 8

The owner uploaded a track for each of the last four levels; every level now plays its own
recorded track while its scenes are played (the reading screens keep the intro music). Level 8
had the Green Zone track; it now has its own (the Green Zone track stays with the 1.0 walk and
level 1). The synthesized medieval loop is no longer played by any level; its code
(`core/audio/medievalMusic.ts`, the `'medieval'` track) is kept.

- **Files**: the uploads are kept as they came in `assets/music/originals/`, renamed without
  spaces (`Level-5_Casiopea-Space-Road`, `Level-6_Casiopea-Midnight-Rendezvous`,
  `Level-7_Casiopea-Time-Limit`, `Level-8_The-Forest-Of-My-Heart`); the game bundles copies
  re-encoded like the others (`ffmpeg -codec:a libmp3lame -q:a 5`). The re-encoding matters more
  here than for size: the uploads for levels 5 to 7 are AAC audio in an MP4 (DASH) container
  named `.mp3`; the bundled copies are real MP3s. They are 19.2 MB together (the web build and the
  APK grow by about as much).
- **Loudness**: the existing trims follow from the mean volume (`ffmpeg -af volumedetect`) of each
  track against the Green Zone track's -16.5 dB: level 2 -11.8 dB (4.7 dB louder, 10^(-4.7/20) =
  0.58), level 3 -15.0 (0.84), level 4 -10.5 (0.50). The same rule for the new tracks: level 5
  -15.1 dB (0.85), level 6 -14.9 (0.83), level 7 -16.3 (0.98, practically none). Level 8 is
  -17.6 dB, 1.1 dB quieter: no trim, it plays as recorded (only louder tracks are brought down).
  Integrated loudness (EBU R128) gives the same picture with slightly larger trims for the new
  tracks (Green Zone -14.2 LUFS; levels 5 to 8: -12.4, -11.7, -12.7, -14.2), but it would not give
  the existing level 2 trim (0.65 instead of 0.58), so the mean volume stays the rule.

## The app icon from the owner's purple logo

"Update app icon with logo in assets folder." The upload (`assets/supervillained-logo-2.png`, the
logo's mint-green brush strokes and tree on a solid dark purple, full bleed) is now
`branding/app-icon-source.png`, and `scripts/gen-android-assets.mjs` builds every app icon from it:
the Android square and round icons and the web icons from the whole art, the adaptive icon from
the shape alone (cut from the purple by colour distance, soft edges kept, inside the 66 dp safe
zone) on the purple read from the art's corners (#3E2846, the adaptive background colour), the
favicons from the shape cropped closer so it reads at 32 px, the iOS app icon and
`branding/app-icon.png` (1024, now RGB without an alpha channel: App Store Connect refuses an app
icon that has one, even when every pixel is opaque). The resize now weights colours by opacity, so
the transparent foreground's edges do not darken; on an opaque image it gives the same bytes.
- Only the icons: the splash screens and the iOS launch images still come from `branding/logo.png`
  (the blue shape on white) and are unchanged, byte for byte. They can follow the purple logo if
  the owner wants.
- The old `branding/app-icon.png` (the blue shape on white) is in `art-archive/branding/`.
- No APK or iOS build was made (the owner): the generated files in `android/app/src/main/res`,
  `ios/App/App/Assets.xcassets` and `public/` are committed, and the next build picks them up.

## The curved world, a trial (OPTIONS > WORLD)

"It would be possible to have the tiles plane 'iperbolic' instead of 'euclidean'? That is like it
would be on a surface of a sphere, so when the screen moves following the character the tiles
plane geometry stays more plan towards the center of the screen and more bent towards the edge
(a fake 3-dimensional sensation). Let's try this as an option, and keep the code in order."

What is described is a sphere (positive curvature), not the hyperbolic plane (negative curvature,
a saddle that would rise towards the edges). It is drawn as a dome under the screen:
- **The model** (`core/math/curve.ts`, pure and tested). A point drawn at (x, y) from the view's
  centre on the flat stage is shown `kx·x² + ky·y²` px lower; x does not change. That is the
  game's own camera (2:1, about 30° above the ground) looking at a paraboloid with radii
  `RADIUS_X` (across) and `RADIUS_Y` (into the distance): kx = tilt / 2Rx, ky = 2·tilt / Ry, tilt
  = cos 30°. On a very tall screen ky is lowered so the top corners stay short of the dome's
  horizon (`HORIZON_LIMIT`, 0.8 of the way): no strip of empty sky. Past the horizon the drop stops
  growing, so far things stay out of view instead of folding back into it.
- **The followed character stays put**: the whole drawing is raised by his own drop (`lift`), so
  he is exactly where the flat stage would put him, and the camera's smoothing is unchanged.
- **The ground** (tiles, pollution, decals, the walks' rings: the new `World.groundLayer`) is bent
  by a fragment shader (`core/render/filters/curveFilter.ts`): for every screen pixel it solves the
  inverse (the near root of `ky·y² + y − t = 0`) and samples the flat ground at that texel's
  centre, so the pixel art stays crisp. Its filter area reaches above the screen (`curveReach`),
  where the top corners take their ground from; the map's chunks and the entities are culled with
  the view widened up by the same amount.
- **Upright things** (characters, props, items: the `objectLayer`) are not bent: each is moved down
  by the drop at its feet, rounded to a pixel, so it stands on its tile, upright and sharp, and
  the depth sort is untouched. The effects drawn over the stage (particles, popups, bark waves,
  the digestion bubble, the hide rings, the exit label, the shield and pips of a fight, the goal
  pointer) ask the stage's `CurvedGround.dropAt` and move with the ground under them; a popup takes
  the drop at the ground it floats over (the speaker's feet, the event's tile), however high.
- **Upright things in the ground's layers** (the flames of 7.5's fire, `Standing`) would be bent
  with the ground: while the world is curved, `World.standLayer` (unbent, between the ground and
  the entities) holds them and they move down by the drop at their feet; back home when flat.
- **Two strengths**: CURVED (Rx 520, Ry 2600 ground px: a gentle roll at the sides) and GLOBE (Rx
  220, Ry 1500: a small planet). Numbers in `WORLD_CURVE` (config/display.ts).
- **Drawing only.** Positions, collisions, sight cones, the camera, the autopilot, the radar and
  the logic culling stay flat; no random draw is added. With FLAT (the default) nothing is set,
  moved or culled differently: the pixel locks are identical (`npm run lock -- check`); the
  `options` capture was recorded again for the new row, and `gz-walk-curved` and
  `story-3.4-globe` lock the two looks.
- **The option**: OPTIONS > WORLD: FLAT / CURVED / GLOBE (after ART, in both editions), saved as
  `Settings.world`; `?world=flat|curved|globe` sets it for one visit without saving (the edition
  honours it too, like `?art=`); `__sv.world()` says the look and whether the stage on screen is
  curved. A running stage reads the look at every frame, so the title's park bends as soon as the
  row changes. The camera of the title, the walk and the story are the same.
- **WebGL only**: the game's filters need WebGL; with another renderer (a fallback) the WORLD row
  still cycles and the stages stay flat.

The review of the change (four reviewers, each finding checked by a second one) confirmed three
small defects, all fixed: the popups took the drop at their own raised point (a speech line slid
onto its speaker's head on GLOBE), the flames were squashed, and the tenth OPTIONS row pushed BACK
off a short, wide desktop window (the rows now close up there, `Menu.layout(cx, top, maxHeight)`;
phones keep the same layout).

Known approximations, left for the owner's verdict on a phone:
- The particles take the drop at their own point: a spark high above the ground near the side of
  the screen can sit a few px off (they live well under a second).
- Tall wall blocks near the sides can show small steps where the ground under them bends.
- At the top of a map the corners can show the void beyond the map's edge sooner than flat.
- The shader runs on every pixel of the ground at every frame; check the frame rate on a slow
  phone before keeping it (`docs/BACKLOG.md`).

## Level 1 rewritten, the meters renamed, and the dream's exit (the owner; save version 3)

The owner rewrote three scenes of Level 1, renamed two meters and the book, and set a rule for
leaving the dream. `docs/STORY.md` (Level 1, the systems, the version 2 → 3 table) and
`docs/STORY-SOURCES.md` (the 1.2 sources, the migration) are updated with it.

- **1.2 What a knight is made of**: the Professor rehearses "before the Fourth Crusade, what was
  a knight?" and Zampanò acts out each lesson under the desk: courage (a pace walk to the dark
  corner: go on, even trembling), a great heart (a race with Confusione, like the blind Doge put
  ashore first), wisdom (ask whether a jump is prudent), self-respect (stand up straight in the
  bookcase glass: a poor knight is still a knight), honour (Jack's gate, not turning back). Each
  is a line in the Wonders Book (THE KNIGHT'S LESSONS, the book's `shards`, formerly the lecture
  scraps) and Supervillained +3 (`STORY.LESSONS`). The Professor's lines paraphrase episodes
  Barbero tells in the repository transcript (`barbero - 4a crociata.txt`); nothing is quoted, and
  "love for yourself" (self-respect) is marked as the game's reading, since no Barbero source
  teaches it. Research notes, with what was verified and what was not: STORY-SOURCES.md, "1.2".
- **1.4 Santina's ball**: Santina is a nihilist nerd; Gomona (a rich, fat Pomeranian) and her
  "slave" friend Menomale (a thin, hysterical-depressed Chinese crested) have stolen her red ball
  and play keep-away with it. BARK them off (Gomona three barks, Menomale one, `STORY.BULLIES`;
  each runs off down the lane; Supervillained +5, flag `bulliesRouted`), pick up the ball, bring it
  to her gate, and there he cannot resist it: "SORRY! I CAN'T STOP IT!!", and he runs off with it
  (`santinaBall: 'ranOff'`). The two bullies are the owner's delivered animations (12 actions,
  eight directions, `public/sprites/gomona*.png`, `menomale*.png`); reality only, no armour.
- **1.5 His own bed**: no rag cross. Home with the ball in his mouth, tired, he walks (no running)
  to his dog bed under the desk (`dogBed`, a code-drawn placeholder, now the owner's purple bed), puts the ball in it and
  curls up; the dream starts after the last card. The ability `cross` is gone; the dream dresses
  him itself (the mail from 2.1, `dreamSkin()`); COUCH shows MAIL once a dream scene is done.
- **Santina later**: on the walls (7.3) only "something about a red ball" reaches him; in 8.2 he
  wakes in his bed with the ball (no armour, no rag); in 8.4 she had "accepted its loss", he
  pushes it through the bars and does not run, and if he barked them off in 1.4, Gomona and
  Menomale come down the lane, see him and run.
- **Renamed**: COMMOZIONE → SENTIMENT, SUPERVILLAIN → SUPERVILLAINED, the MERAVIGLIA BOOK → the
  WONDERS BOOK (code: `MeterKey` `sentiment` / `supervillained`, `fadeSentiment`,
  `STORY.SENTIMENT_FADE`; the item THE WONDERS BOOK).
- **Supervillained full only after the dream, 90 to leave it**: in the dream it stops at 99
  (`supervillainedCap`: 100 once 7.9 is done; a cap never takes away what he has). At the end of
  7.9, short of 90 (`canLeaveDream`), the dream holds him: a card, three foes from faces it has
  used, a fight (`walk({ fight })`), +10 (`STORY.SUPERVILLAINED.TRIAL_GAIN`), and again until he
  has 90; then JERUSALEM: LOADING… and the wake. The full playtest (skill 0.7, first choices)
  reaches 7.9 at 95, so no trial runs; a run of poor choices meets one or more.
- **Save version 3** (`migrateV2`): the meters' keys and the book item renamed; 1.2, 1.4 and 1.5
  played again (their completions, the `santinaBall` flag, the old scraps and remembered lines and
  the `cross` ability removed: `replayLevel1`, which also runs after `migrateV1`); Supervillained
  above 99 brought back to 99 if 7.9 is not done; the version-2 save kept aside
  (`story-v2-backup`); a one-time notice, LEVEL 1 HAS BEEN REWRITTEN, when one of them had been
  played. Tested with a realistic version-2 save (`tests/campaign.test.ts`).

The review of the change (three reviewers, each finding checked by a second one) confirmed eight
defects, all fixed:
- **A migrated save played finished scenes again as new.** After a replayed Level 1 scene the
  flow went to the next scene by its index (1.3, then 2.1 and the whole kept dream), committing
  their effects a second time. `StoryFlow.finishSub` now goes on to the first unfinished scene
  after the one just played (`nextUnfinished`, `systems/campaign/progression.ts`, tested; it does
  not look back, so a `--from` playtest is unchanged). A version-2 save now plays 1.2, 1.4, 1.5,
  the Professor's aside, then the first unplayed scene (`npm run smoke -- progress` plays it).
- The LEVELS screen still said SUPERVILLAIN: its meters are three lines now (SUPERVILLAINED and
  COINS on their own), each within the narrowest screen.
- THE RAG CROSS, the item the old 8.2 gave, is dropped by the migration with the `cross` ability.
- A version-1 save that lost only 1.2 or 1.4 to version 3 got no notice: it gets THE DREAM HAS
  BEEN REWRITTEN, whose text now says that only the walk and the bowl (1.3) are kept.
- 8.2 said "his bed, and the red ball in it" over a bare floor: both are placed where 1.5 left them.
- The Professor's wisdom line had the count asking his counsellors; in the transcript (and in the
  scene's `source`) the counsellors ask the count. Fixed, keeping the lesson "ask, then choose".
- The dog bed is purple (it was red and cream), since 8.1 calls it the purple cushion of the
  courtyard.
- CLAUDE.md still said save version 2.

Two claims were rejected: SKIP SCENE (a development aid) keeping what was done is by design, and
8.4's lines about the ball he ran off with are right for every way to reach 8.4 after version 3.

## No BEGIN row, and a silent band before the NOW! (the owner)

- **LEVELS** (the story menu) has no BEGIN THE DREAM row any more: with nothing played the list
  starts at 1 THE GREENZONE; CONTINUE stays as its first row once something is played.
- **The Green Zone's ambush** (1.0): the band's voices from off-screen before the NOW! are written
  only. They used to bark with each line, louder as he came closer; they are hiding, waiting for
  him, so they make no sound until the NOW! (whose boom and bark stay). `AMBUSH.VOICE_VOLUME` is
  gone with the sound it set.

## Every level holds the Green Zone walk's action time: errands (the owner)

The owner asked that every level have at least as much action (gathering, barking off bullies)
as the Green Zone walk, two to three minutes of play (SPEC.md), per level, with period things
and opponents. Measured with the autopilot, levels 2 to 8 had 18 to 98 s of walks and
mini-games each.

- **The measure.** A step that is play (`Step.play`: a walk, a mini-game) counts its seconds in
  the scene's metrics (`walkTime`, `miniTime`); lines, cards and waits do not. The playtest
  report has per-scene walk and mini-game seconds and a table per level, and fails when a level
  played whole has under `--action-min` seconds (150, the Green Zone walk's two and a half
  minutes; `--action-min 0` turns the check off). Level 1 is not checked: it holds the walk
  itself, which the autopilot does not play. The autopilot walks (it runs only from danger), so a
  person who runs part of the way is about as fast; the levels aim at 165 s and more.
- **The errand** (`content/campaign/chapters/errand.ts`): a walk on a big stage of its own, with
  period things to gather and foes who wait where they stand and come at him when he is near
  (the fight rules of `story/walk/combat.ts`). Things lie where the script says or are scattered
  by the errand's seed: each the best of `STORY.ERRAND.CANDIDATES` random free tiles (the
  farthest from those placed), reachable, never within `START_CLEAR` tiles of the start: the same
  places every time (the locks). It ends when `need` things are gathered and every foe is routed.
- **Long walks** got three options: `restartHere` (knocked down, he gets up where he fell, not
  back at the start of a 56-tile stage; caught, he still goes back: where he was caught he would
  be caught again), `FightDef.keepRouted` (a knock-down brings
  back only the foes still standing) and `counter` (the count after the objective, "... - FOOD
  3/40"). The walk's pointer goes to the nearest foe still standing once everything is gathered.
- **New stages, not bigger old ones.** The delivered floor designs are laid out per map at its
  exact size, so growing a scene's map would throw its floor art away: each errand has its own
  stage, in one file per level (`content/maps/errands/levelN.ts`, spread into `STORY_MAPS`;
  `mapRows.ts` holds what a map is made of, so these files do not import `storyMaps.ts`). An
  errand happens inside an existing scene (no new scene ids: saves are unchanged).
- **Level 2**: the crowd's alms on the tournament field after Fulk's sermon (2.2, bark only: four
  cutpurses; a BARK card first, since 2.3's comes later) and bread and water from the farms on
  the road south for Pierre's men (2.3: Jack, three lads and five farm dogs).
- **Levels 3 to 8** (one errand or two each, written level by level in parallel, each on its own
  new stages): the fares across the whole camp on Saint Nicholas (3.2) and the food the boats
  land in spite of the Doge's threat (3.4); the stores carried to the galleys on sailing day (4.1)
  and the stores a squall scattered from deck to deck (4.3); the spent crossbow quarrels below
  the walls of Zara (5.2, stray dogs only) and the crosses torn off in the night's fray (5.3, men:
  the brawl's Grace cost for a blow on a Christian stays); bread, water and firewood in the winter
  camp (6.1, stray dogs only: it is Zara) and the ships' stores at Corfu before Pentecost (6.3);
  what lies in the burned quarter, with its looters, on the way to the common pile (7.9: the pile,
  its walk and the dream's hold move to this stage, the pile in an open forecourt so the hold's
  trials stay short); the scraps of the dream before it shatters (8.1) and the long way round to
  Santina's gate with her ball, bark only (8.4). Nothing gathered changes a meter or the coins.
- **Measured** (the whole campaign, `npm run playtest`, seed 1, the KNIGHT ending reached, nothing
  flagged): action per level before → after: Level 2 36 → 195 s, 3 57 → 201, 4 35 → 197,
  5 28 → 197, 6 25 → 176, 7 98 → 186, 8 18 → 199. The fights were tuned so the autopilot is
  knocked down at most once in an errand (most foes rout with one sword blow or two barks).
- A knock-down counted twice in the report's restarts (the fight and the walk's reset both
  counted it); it counts once now.
- Everything in the errands is adaptation and marked so in the scenes' sources and STORY.md.

## The Professor, Alex Bearder, and the purple dog bed (the owner)

- **His name.** The Professor is **Alex Bearder** (the owner): the speaker's name in the dialogue
  box and the aside cards is PROFESSOR BEARDER; 1.2's card names him in full (PROFESSOR ALEX
  BEARDER, HIS FATHER, A MEDIEVAL HISTORIAN); ALEX and BEARDER are yellow names in the card texts.
  Elsewhere he stays THE PROFESSOR. The delivery names its files after the lecturer whose talk his
  lecture paraphrases; the game renames them (`professor_*.png`) so that the files and the code
  carry the character's name only. The scenes' sources still credit A. Barbero's lecture, as before.
- **A whole man instead of the legs.** Until now the dog saw only his trousers (`legs`, a
  code-drawn 28 × 64 strip). The owner's delivery (`Barbero_8_Directions_3x.zip`) is the whole
  Professor in eight directions with idle, walk, run, talk and hurt, three times the dog's height:
  he replaces the legs in 1.2 (he leads Zampanò into the study, then lectures), 1.5 and 8.2 (he
  rehearses by the window, marker `2`). He turns to face Zampanò when idle; his talk plays when his
  line is said (the cast's gesture rule, `dialogueGestures.ts`). The `legs` figure, its sprite and
  its drawing are removed. The 1.5 card ("the hem of his father's trousers becomes the edge of a
  sail") stays: asleep under the desk, that is still what the dog sees.
- **Bigger than the cast** (`CharacterDef.body`): a 120 × 120 figure needs its own cull box
  (every delivered frame fits in 68 × 102 above the feet; the cast's 30 × 35 box would cull him
  half way), a man's step (0.45 tiles, the legs' radius) and the big shadow. And he fades like a
  tall prop while Zampanò is behind him (`fadeable`, the box is what he hides): the review found
  that actors never fade (only props did), so the old legs, and now a man three times the dog's
  height, could hide him at the Professor's feet (8.2's lampshade spot is marker `2`, where he
  stands; 1.2's walk from the desk to the glass passes behind him). The cast's actors still
  never fade. His lines in the world rise over his head
  (`StoryScene.sayOver`: the line goes above the actor's box, so a dog's line is where it was).
  His code-drawn fallback, used only if his sheet fails to load, is the old clerk figure on its own
  ground point (`characterEntries` no longer gives a 40 × 40 drawing the delivery's (60, 108) anchor).
- **His face** in the dialogue box and on the aside cards is cut from his delivered front idle
  frame, 40 × 40 like the cast's portraits (scale 1 in the box, 2 on the cards); the pixel cast's
  Professor and its 24 × 24 face are archived (`art-archive/pixel-cast-replaced/`).
- **The medieval Professor** (`Barbero_Medieval_8_Directions_Game.zip`) waits: it is for an
  appearance of the Professor in the dream, which the owner has not decided (`docs/BACKLOG.md`).
  Nothing of it is in the game.
- **The dog bed** is the owner's purple bed (a 1536 × 1024 picture with a transparent background)
  reduced to 40 × 24 pixels, the size of a bed a 31-pixel dog curls up in (the placeholder was
  24 × 14): the picture's own 10 colours, each pixel the colour most of its cell has, a dark rim.
  Still purple, so 8.1's purple cushion of the courtyard still matches it.

## Sideways play (OPTIONS > LANDSCAPE, the owner)

The owner asked for a horizontal mode: HUDs and controls adapt when the phone is turned with its
auto-rotate on, with an on/off option.

- **The setting** (`Settings.landscape`, OPTIONS > LANDSCAPE: ON/OFF, in both editions) is **on by
  default**: turning a phone with auto-rotate on just works; OFF keeps the game upright. An old
  save has no choice and gets ON.
- **Only touch screens turn.** The sideways layout applies when the setting is on, the window is
  wider than tall, and the game runs as the app or on a coarse pointer (`matchMedia('(pointer:
  coarse)')`). A desktop window keeps the portrait view, pillarboxed as before, so nothing changes
  on a computer and the automated checks (portrait windows) stay as they were.
- **The viewport is the portrait one turned a quarter** (`computeViewport(..., landscape)`): the
  short side gets the portrait width rules (about 216 px, integer scale), the long side the
  portrait height within the same aspect limits inverted. A phone keeps its pixel size when it
  turns: about 430-523 x 200-235 logical; a 4:3 tablet gets 341 x 211. No config value changed.
- **Android follows the phone's auto-rotate**: the manifest stays portrait (the app starts
  upright), and `QuitPlugin.setOrientation` sets `SCREEN_ORIENTATION_USER` (turns only while the
  phone's auto-rotate is on, as the owner described) or back to `PORTRAIT`. The choice is kept in
  the app's SharedPreferences too, so `MainActivity` applies it before the page loads at the next
  launch. Rotation does not restart the activity (`configChanges`), the page lays out again;
  `onConfigurationChanged` hides the system bars on the new side. iOS stays portrait (its build is
  paused).
- **Every layout keeps its upright arrangement** and gains a sideways branch
  (`isLandscape(w, h)`), so the pixel locks, recorded upright, are untouched.
- **Menus** go in columns side by side when their room is too short for one column even with
  closed-up gaps (`rowsPerColumn`, tested); left/right step across the columns. Upright, every
  menu still fits one column, so nothing changes there.
- **The title** puts the lettering, the dog and the publisher line on the left and the buttons,
  INSERT BRAIN and LIFE FOR SPEED on the right. CONTROLS lists its rows on the left and the help
  beside them. The walk's briefing sits on a dark panel over the HUD (the short screen has no
  room for the text between the HUD rows). The level end is one wide box: the title, stars and
  NEW BEST on the left, the figures, bonuses, score and buttons on the right (GOOD BOY! on two
  lines on a tablet held sideways, too narrow for it in one; on the smallest tablet, 320 x 198,
  the margin narrows, LEVEL 1 COMPLETE goes on two lines and the stars come closer:
  `levelEndLayout.ts`, tested at every sideways size).
- **The walk's HUD goes along the top** (`greenZoneHudLayout.ts`, pure, tested): the bottom
  corners are the thumbs'. Stats and stars top-left, TIME with SCORE under it beside them, the
  Level box beside the top-right block (lives, HUNGER, MENU); the radar under the stars (under
  MENU with CONTROLS > HAND: LEFT). On a view too narrow for the Level box (a 4:3 tablet) it goes
  to the bottom middle, between the thumbs. The middle of the top band stays clear.
- **Touch controls sideways** (`touchLayout.ts`, pure, tested): the round buttons in an arc round
  the right thumb's resting place, in from the edges; the joystick takes the outer 42 % of the
  width on its side and the gestures the outer 42 % on the buttons' side; the strip between (where
  he walks) takes only taps. The resting joystick sits 64 px in and 68 px up. The gesture hints
  run along the bottom of the gesture zone, on its inner side. The left hand mirrors all of it.
- **The camera looks further sideways and less up and down** (`CAMERA.LANDSCAPE_LOOK_AHEAD_X`
  64, `_Y` 24; upright values unchanged): the short view ends soonest at the top and bottom.
- **The story's in-scene UI** (`storyLayout.ts`, pure, tested): the dialogue box keeps to the
  bottom, centred, at most 400 px wide; its choices go two by two above it (an odd last one spans
  the row), with arrows moving across the grid (`gridStep`). Cards sit in the middle under the
  HUD; their big text is doubled when every line fits the width. The visor slit, the NOW! (sized
  on the height) and the popups (220 px wide) follow the short view. The story HUD's meters keep
  to the top band; its `bottom` is where the game below may start.
- **The goal pointer and the popups** keep under that band: `STORY.GOAL_POINTER.LANDSCAPE_*`
  (visible top 54, pointer top 60, bottom clear 40; upright TOP 80 and BOTTOM_CLEAR 150 would
  leave no room on a 200 px view), lower when a long objective and a mode bar take the band
  lower (the HUD's own `bottom`), and the popups' top is just under the story HUD. The goal's
  name keeps out of the bottom corners (`LANDSCAPE_CORNER_W` 110 x `LANDSCAPE_CORNER_H` 125: the
  buttons with RUN's top, and the resting joystick, for either hand): a name that would sit there
  goes up over the corner (tested at five sizes, both hands). The Green Zone's voices and
  POLLUTION SURGE keep just under its band (`AMBUSH.VOICE_INSET.LANDSCAPE_TOP` 60), not on his head.
- **Turning the phone keeps the place**: the Wonders Book reopens on the page (or spread) that
  holds the first line shown; a paged card drops the second tap of a double tap, so it cannot
  close the card on a last page just turned to; a mini-game re-fits at its next step.
  (Superseded 2026-12-12: a mini-game is laid out and drawn again at once, under the pause too:
  `Step.resize`, `MiniGame.redraw`.)
- **The Green Zone HUD lays out again when the hand changes mid-walk** (CONTROLS from the pause),
  upright too: the radar used to stay under the mirrored BARK until the next resize (an old bug,
  found by the review; `npm run smoke -- controls` checks it).
- **Sideways input numbers are config** (`INPUT.LANDSCAPE_ZONES` 0.42 / 0.42,
  `INPUT.LANDSCAPE_GHOST` 64 / 68), beside their upright forms, in the config lock.
- **The story's screens use the width**: the story menu and a level's scenes put the heading and
  meters on the left and the buttons on the right; the pause menu goes in two columns of four;
  a story card puts its short blocks (LEVEL n, the title, the Professor's picture) in a column on
  the left and the long text on the right, or stacks all of it, whichever needs fewer pages, and
  a text too long for the view goes on over pages turned by a tap (`storyCardLayout.ts`, pure,
  tested). The Wonders Book opens as a two-page spread; COUCH and the GLOSSARY cards are twice as
  wide, in two columns.
- **Mini-games** (`ui/minigames/sideways.ts`, pure, tested) start under the HUD
  (`SIDEWAYS_TOP` 52). The beat games run their cues along one track (in a choice each gesture
  comes from its own side, for its own thumb); the ladders climb low on the screen with the bar
  cut into its three tap zones; the other boards are laid out across the width. A game re-fits
  when the view changes (`MiniGame.fit(w, h)`). (Superseded 2026-12-12: the choice mode, the
  weeping, is gone; the beat games' upright layout is pure too, `rhythmUpright`.)
- **The joystick's energy ring** started its arc from the pen's last point, which drew a stray
  line across the screen (upright too, while the stick was held): it now moves to the ring's top
  first. No pixel lock shows the held stick.
- **The story HUD wears plates sideways**: dark, translucent (0.65) plates behind the title and
  objective, MENU and the meters, so they read over any ground (`storyHudLayout.ts`:
  `HUD_COLUMN`, `SIDEWAYS_HUD`, `textPlate`; tested).
- **Notices sideways** sit on plates too: beside the meters while they fit above a mini-game
  board's line, else under the whole HUD down to a floor above the gesture hints
  (`sidewaysNoticeBands`, `NOTICE_LANDSCAPE.FLOOR_UP` 90). Over a board a notice that does not fit
  waits, its life frozen (the first one too, when it would wrap past the board's line), and like
  notices join while they wait (three +1 SENTIMENT: +3 SENTIMENT, `mergeNoticeText`), so a beat
  game's hits do not pile up behind the HUD. Speech keeps under the notices (`clearBelow`) and
  comes back up gently when they go (`STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN` 30 px/s). Turned
  upright, a notice loses its plate and is centred as upright, and back.
- **The story's pause is opaque sideways** (the notices just under the short HUD showed through
  behind PAUSED) and stays above the dialogue box's speaker (`SIDEWAYS_PAUSE`).
- **The gesture hints run along the bottom sideways** (`HINTS_SIDEWAYS_BOTTOM` 8), under his
  feet: at mid-height they sat beside the fight, over the squires and the cat (the screenshot
  review). On a tablet, where PEE or the switcher would be too near, they move in toward the
  middle (`HINT_CLEAR` 7 px from any button). The notices still end 90 px above the bottom
  (`NOTICE_LANDSCAPE.FLOOR_UP`), about level with his feet.
- **The Green Zone's popups** keep clear of the attack banner's titles and of the band's voices
  sideways (`keptPlace`, `bannerTitleBoxes`; tested); the voices keep out of the corners.
- **Screens on the smallest views**: game over, the briefing and the level end fit the short
  view; the title's lettering, CONTROLS and the story menu fit a tablet; on a card only the first
  block of the left column takes the big scale; the glossary's ring goes below its label, under
  the GLOSSARY heading across both columns; the letter's buttons are all one width; the ladders'
  warning blinks in the band under the HUD and the tug board is solid.
- **Checks**: `SV_LANDSCAPE=1 npm run screens` takes every scenario held sideways
  (`SV_VIEWPORT=WxH` for another window; taps and joystick drags are placed in proportion to the
  window, so the upright ones are unchanged). The `options` lock was recorded again for the new
  row; every other capture, the playtests and the saves were checked identical.

## Jack cuts across: a fight style for the dream errands (the owner)

The owner asked for a "cut-off" for Jack, first proposed for the Green Zone walk, then moved: the
Green Zone (1.0) stays exactly as it is, and the cut-off becomes a way Jack fights in the story.

- **Where**: only in the six dream errands where Jack is already a foe (2.3 farms, 4.1 quays, 4.3
  deck to deck, 5.3 Zara streets, 6.3 Corfu, 7.9 burned quarter): `cutOff: true` on his
  `ErrandFoe` (`content/campaign/chapters/errand.ts` maps it to `FightDef.cutOff`, the actor
  names, with `CUT_OFF_LINES` unless the fight gives its own). Not in the 2.3 road fight (the bark
  tutorial), not in the 7.9 hold trials, not in levels 1 and 8, and nothing under
  `systems/greenZone`, `core/flow/greenZone`, `content/levels` or `greenZoneEdition.ts` changed.
  Why Jack: in the dream he is "the camp's worst impulses" in arms, and in reality he blocks the
  gate (1.2) and cuts Zampanò off ("NOT THIS WAY, SIGNOR!", 1.3). The cut-off is that habit as a
  fight move, across levels 2, 4, 5, 6 and 7.
- **The move** (`systems/combat/cutOff.ts`, pure and tested; numbers in `COMBAT.CUT_OFF`): between
  2.4 tiles (just out of a bark's 2.3) and 4.5 from Zampanò, after 0.8 s at the start of a fight
  and 2.8 s between two, Jack stops, shouts, and a red lane fills on the ground for 0.9 s from his
  feet through the place where they would meet if Zampanò kept going the way he is heading (his
  own way, or what he moves while a wall holds him back, never a blow's knockback; the
  run-up and then the run to that place, worked out twice from the last guess, at most 4.5 tiles
  ahead of him and never past the line across Jack's feet, so the lane never points away from
  him). Straight at him if he stands still, if that way is blocked, or if his way passes within
  1.25 tiles of Jack (`HEAD_ON`: he is coming for Jack, and Jack charges; a Zampanò who walks
  right past Jack's shoulder gets by, which the game accepts rather than drawing the lane behind
  Jack at every Zampanò who stops in front of him to fight). On 2.5 tiles past it unless a wall or water
  stops it sooner (no lane if it cannot reach 0.6 past him). Then he dashes down it at 8.5
  tiles/s, faster than Zampanò runs (7.5), so stepping aside beats outrunning. Within 0.6 tiles
  during the run and not behind Jack's back (no more than his body, 0.3, behind him along the
  lane: what is drawn is what hits), once: the shield facing him breaks the run (stagger 1.1 s, an
  opening, as a blocked swing), otherwise a heart and a shove off the lane to the side he stood on
  (the same `hurt` as a swing: knocked down at 0, "KEEP OUT OF THE RED LANE" on the card). Still
  invulnerable from an earlier blow, the run passes through him and can still reach him later in
  the same run. A run that never reached him leaves him
  winded 1.6 s (the delivered `tired` action, a yellow ring): open to the sword even where foes
  parry (`isOpen`). A bark or a blow in the run-up or the run stops it. Closer than 2.4 he
  swings like any foe; the run-up never starts over a swing or a stagger, nor while he is going
  home (outside his chase radius or leash).
- **What it never does**: no flag, meter, coin or book line; a run is not a separate encounter and
  is repeated only inside the errand's fight. The errands keep their quotas, `restartHere`,
  `keepRouted` (knocked down, the cut-off comes back with Jack only if he is not routed: `arm`
  gives him a fresh `Rush`), and their fights still need every foe routed.
- **Fights without it are unchanged**: the swing code is the same code path (the shared `hurt`
  helper takes the same arguments), the draw order is the same, no new `Math.random`, and the
  autopilot draws from its seeded `random()` only when it stands in a cut-off's lane. Behind the
  shield he turns to whichever blow lands first, a run that can reach him (within CONTACT of what
  is left of its lane, not yet through; `rushDue`) or a swing filling beside him; with no such
  run, as without cut-offs (the nearest foe), except that a run coming close by (within
  `GUARD_MARGIN` 0.3 more) turns him when no swing is filling. A shield tapped or swiped up
  against a run that can reach him stays up until that run has come (a run-up and a run last
  longer than a tap's 0.8 s); otherwise a tap lasts as before.
- **The autopilot** sees a lane it stands in with the swing's chance (`GUARD_REACT` × skill): a
  knight raises the shield, otherwise it steps out of the lane, up to 1.8 tiles past its edge (less
  if the ground stops sooner, and only to a spot it can walk to straight), to the side it is on;
  the side is chosen once per run, and it crosses the lane only when it stands where the run would
  reach it and its own side is blocked. Out of reach already, it stays put; in reach with no way
  out, it fights on as without the cut-off.
- **Drawn** in the decal layer like the swing's ring (`FoeRings.drawLane`): the lane outlined,
  its fill running from his feet as the run-up goes, chevrons pointing the way; during the dash,
  brighter, and only what is left of it ahead of him (what he has run is no threat). "In the lane"
  is the same everywhere: within reach of the stretch still ahead of the runner, not behind his
  back. The curved world bends it with the ground. `npm run screens -- cutoff` (4.1, flat
  and curved; `SV_LANDSCAPE=1` sideways) shows the run-up, the dash and Jack winded. A first
  notice says once per walk "HE CUTS ACROSS: KEEP OUT OF THE RED LANE" (", OR RAISE THE SHIELD" in
  the knight's costume).
- **Two adversarial reviews.** The first found that the shove and the autopilot's dodge read
  Zampanò's place on screen (an Entity's `x`, `y`) as grid numbers: `laneSide` and `inLane` now
  take grid numbers only. It also led to the meeting-point aim (a 3-tile lead aimed behind a
  running Zampanò), the contact only in front of Jack, and the numbers moved to config
  (`LANE_STEP`, `STALL_GRACE`, `GUARD_MARGIN`). The second found that the meeting point carried the
  aim past Jack when Zampanò came at him (the lane pointing away from him, a free opening): hence
  the line across Jack's feet and `HEAD_ON`. It also found the lead read the stick, not his motion;
  a tap of the shield dropping before the run came; the autopilot's dodge pulled back into the lane
  beside a wall; the lane behind the runner counted as the lane; and the shield facing a swing that
  would land after the run. All fixed. It also flagged that 5.3's own knocked-down card ("BARK THEM
  OFF") also shows after Jack's run: left as is, the brawl's rule (barks, no blood) is that
  errand's lesson. A third pass (a smaller review of the second round's code) found the lead
  counting a blow's knockback as walking (now `Zampano.ahead`, the stride's own "where he is
  heading"), the shield turning to a run passing 0.6 to 0.9 tiles off (it could never reach him)
  and letting a swing land (only a run that can reach him now outranks a swing), and the
  autopilot's dodge picking a spot behind a wall (now only along clear ground: `clearWay`). It
  also noted the walk-past trade above, which stays.

## Watson's dirty trick: a second fight style for the dream errands (the owner)

The owner asked for the next bullying milestone of the proposal: Watson's dirty trick, a squat
beside Zampanò's way that leaves a pile unless he is stopped. Like Jack's cut-off, it was first
proposed for the Green Zone walk; the owner's correction ("leave Greenzone 1.0 as is") moved it
into the story, where it becomes a way Watson fights in the dream errands.

- **Where**: two errands, by swapping a foe so that each fight keeps its size, its foe names, its
  HP and its "ROUTED x/N" count. In 4.3 (deck to deck), the venetian sailor on the south-east
  deck becomes Watson (`errand43-4`; level 4's cast is already "WATSON AS A VENETIAN SAILOR").
  In 6.3 (Corfu), the lad by the road under the town becomes Watson (`errand63-1`; level 6's cast
  gains "WATSON, A SAILOR OF THE FLEET"). He is flagged `trick: true` on his `ErrandFoe`.
  `content/campaign/chapters/errand.ts` maps the flag to `FightDef.trick`, with `TRICK_LINES`
  unless the fight gives its own; 4.3's yuck line is "MIND THE DECK, MAN.". The marshal's and
  the voice's set-up lines and both scenes' `happens`/`source` name him (ADAPTATION).
- **Where not**:
  - 4.1: he hands out the errand there, as an ally on that very stage.
  - 4.2 and 7.4: ally scenes.
  - 5.3: every sword blow costs Grace.
  - 7.9: the sack's grief; "the pile" there is the common pile; the hold trials.
  - 2.x and 3.x: before his dream introduction.
  - Levels 1 and 8: reality.
  - The Green Zone (1.0) and its edition: nothing under `systems/greenZone`,
    `core/flow/greenZone`, `content/levels`, `greenZoneEdition.ts` or `config/greenZone.ts`
    changed, and the 1.0 `PoopPile`/`dropPoop` are not reused.

  Gomona and Menomale are not cast. Why Watson: his bullying is petty sabotage signed "OOPS,
  MAN." (the bucket in 1.1, the bowl in 1.3, the bucket again in 4.2); fouling the store beside
  the way is that habit as a fight move, as the cut-off is Jack's gate habit.
- **The move** (`systems/combat/dirtyTrick.ts`, pure and tested; numbers in `COMBAT.TRICK`):
  - **The trigger.** Between 2.4 tiles from Zampanò (just out of a bark's reach) and his chase
    radius, 2 s into the fight and then 6 s after any trick, never over a swing or a stagger, and
    never while another foe makes his move.
  - **The spot.** He chooses one beside a store within 5 tiles of him and at least 2.5 from
    Zampanò, nearest Zampanò first. It lies 1.3 tiles from the store, on Zampanò's side (five
    bearings tried in turn), on dry ground with 1.1 tiles clear round it: never on a gangplank,
    a pier or a doorway. It is at least 1.3 from every store, 2.5 from every pile, and between
    1.5 and 4.6 tiles from Zampanò, on a straight way from Watson. 4.6 tiles is on screen: about
    104 px at most to a side, inside the 108 px half-view of the target width with the camera on
    him. Measured on the real 4.3 and 6.3 stages, about 1% of spots end up to 8 px past the edge
    of the narrowest phone (192 px), with the ring still partly in view; accepted.
  - **The go.** "BACK IN A MINUTE, MAN.", the cut-off's warning blip, and an orange ring at the
    spot. He trots there at 3.2 tiles/s, slower than Zampanò walks (4.4).
  - **The squat.** On the spot he turns to Zampanò and squats for 1.5 s: his delivered `poop`
    clip (1.52 s) fitted to it, the way the Green Zone band's squat is; the ring fills.
  - **Stopping him.** During the trot or the squat, any of these stops him without a pile: a
    bark (it always staggers him, since he is never mid-swing then), a blow, a shield bash that
    shoves him more than 0.35 tiles off where he squats, or taking that store first ("FAST,
    MAN."). The shove is measured from his feet as the squat began, not from the spot: the trot
    ends up to 0.15 tiles short of it, and a bash from behind would otherwise carry him through
    the spot and leave him within 0.35 of it (the review). A knockdown in the squat ends it
    (`Actor.endAction`), so he is not left squatting at his start.
  - **Left alone.** One pile ("OOPS, MAN.", the recorded poop sound): at most 2 per Watson until
    a knockdown, which clears them and gives him his tricks back. Stopped and foiled tricks do
    not count.
  - **Difficulty.** The trick is the same at every level, like the cut-off's tempo.
- **The pile** is the 1.0 `poop` sprite as a non-solid prop, with a faint orange ring drawn
  exactly where stepping in counts (0.45 tiles: readable on brown decks).
  - Walking into it under his own steam gives "YUCK!", the splash sound, brown specks, a recoil
    back out (6 tiles/s, about 0.67 tiles) and a 0.3 s flinch: the fire's "HOT!" response at a
    blow's flinch length. The shield, the bark and the sword still answer during it. Watson adds
    his line if he is within 8 tiles; the first time, "YUCK! GO ROUND THE PILES".
  - Watson's lines come one at a time (`TRICK.LINE_GAP`, 1.2 s, a story popup's life): a line
    waits until his last one has gone (only the newest waits), and his yuck line comes once the
    "YUCK!" has gone, so the popups never stack over the two of them.
  - Only on the step he enters it, and only free to move and not just hit. Standing in it,
    getting up in it, a pile left under him and a shove into it never count; out and back in
    counts again.
  - Rejected consequences:
    - A heart: it would double the errand's lethal threats.
    - A slow patch: `speedMul` belongs to the walk, thirst and scripts, and would stack with the
      shield in a cut-off lane.
    - Invulnerability after a yuck: a free shield.
    - A skid along his way: it pushes him on toward the store.
    - A solid pile: it could close a gangplank.
- **What it never does**:
  - No heart, no knockdown, no `metrics.caught`.
  - No flag (`bulliesRouted` untouched), no `STORY.BULLIES.COURAGE`, no meter, coin or book line,
    no save field.
  - No store removed, moved or counted.

  The errands keep their quotas, `restartHere` and `keepRouted`, and still end only on the quota
  plus every foe routed. Tricks stop once the quota is met (the walk hands Combat the stores
  still wanted, `pickupSpots`, and none after that).
- **One bully move at a time**: a trick never starts while Jack is in a run-up or a run, and, in
  a fight with a tricking foe only, Jack's run-up never starts during a trick (`othersBusy`).
  The four Jack errands without Watson are byte for byte as before. No foe may have both moves:
  `errand()` and `Combat.start` throw, and `errand()` also throws for a tricking foe whose costume
  has no `poop` clip.
- **Fights without it are unchanged**: every new branch reads the optional `Foe.trick`, the
  fight's `hasTricks` or a non-empty pile list. The cut-off's "engaged" test moved, unchanged,
  into `Combat.isEngaged`. No new `Math.random`: the spot is pure, and the autopilot draws from
  its seeded `random()` only while a trick is under way.
- **The autopilot** sees a trick under way with the swing's chance (`GUARD_REACT` × skill, once
  per trick) and goes for Watson within 8 tiles to bark or strike. Its paths avoid tiles within
  1 tile of a pile at a finite cost, so a store beside a pile is still worth the way.
- **Drawn**: the ring and the piles' rings in the decal layer (`FoeRings.drawTrick` and
  `drawPile`), so the curved world bends them with the ground; the pile is in the object layer,
  depth-sorted. A first notice says once per walk "A DIRTY TRICK: BARK OR STRIKE BEFORE HE
  SQUATS" ("BARK BEFORE HE SQUATS" without the knight's costume).
- **Checks**:
  - `npm run smoke -- trick` (4.3 and 6.3, stepped) plays each outcome: the go, a bark in the
    squat, a pile left alone with no store or heart lost, stepping in (once per entry, never
    while knocked about), a knockdown and the walk's end clearing the piles.
  - `npm run screens -- trick` shows the go, the squat, the pile, the yuck and a stopped squat,
    flat, curved and on the globe (`SV_LANDSCAPE=1` sideways).
  - Measured, the whole campaign with the autopilot: KNIGHT (choices first and random, the
    locks' runs), SQUIRE, CRUSADER and CRUSADER at skill 0.4 all win every sub-level with no
    flag and no page error. Every level from 2 to 8 holds 174 s of action or more (level 6, the
    shortest; 4.3 unchanged at 56-57 s of walk). Level 1 to 4.2 is identical to before; the
    playtest and save baselines were recorded again (docs/baselines/README.md).
  - The review (five dimensions, each finding verified): the shove measured from where the squat
    began and a knockdown ending the squat were fixed; a STORY.md line said "the store Zampanò is
    heading for" and now says what the rule does.

## Bagnaskiz's toll: a third fight style for the dream errands (the owner)

The owner asked for the next bullying milestone of the proposal (the treat munch), with a standing
direction for the dream: "from now on and as for bullism, consider that the Dream part should be
obsessive with bullism (especially Bagnaskiz bullism) like a bully nightmare that keeps returning
under different shapes (not too much though, need to keep gameplay)". The munch becomes
Bagnaskiz's toll: in the dream errands he breaks off a fight, trots to a store near Zampanò and
puts his paw over it, the 1.3 bowl's "SIGNOR VILLANO. YOU KNOW THE TOLL. THE USUAL APOLOGY." as a
fight move. He returns level after level in another crowd (among the cutpurses of 2.2, the
Venetian toughs of the Lido, the strays of Zara and of the winter camp, the looters of 7.9), as
himself and in 7.9 under a crown, never more than once an errand; Jack's cut-off and Watson's
trick are the nightmare's other shapes.

- **Where**: five errands, by swapping one foe so that each fight keeps its size, HP and its
  "ROUTED x/N" count; he is flagged `toll: true` on his `ErrandFoe`.
  - 2.2 (the alms): one of the four cutpurses becomes Bagnaskiz.
  - 3.2 (the fares on the Lido): one of the three Venetian toughs (the voice puts him "AMONG THE
    ISLAND DOGS, ... WITH HIS PAW OVER THE BOWL").
  - 5.2 (the quarrels at Zara): one of the strays.
  - 6.1 (the short rations): one of the strays of the winter camp.
  - 7.9 (the ashes): one of the looters becomes `bagnaskizEmperor`, "under a different crown",
    with his own stopped and foiled lines ("A DIFFERENT CROWN, THEN.", "EVERYONE WILL PAY,
    LATER.") and a line of his own before the walk ("EVEN NOW.").

  `content/campaign/chapters/errand.ts` maps the flag to `FightDef.toll`, with `TOLL_LINES` unless
  the fight gives its own. A line of the voice (or of the emperor, 7.9) before each errand names
  him, and the scenes' `happens` and `source` say so (ADAPTATION; no source). Each of these
  errands is now an exported constant in its chapter (`ALMS_ERRAND`, `FARES_ERRAND`,
  `QUARRELS_ERRAND`, `RATIONS_ERRAND`, `ASHES_ERRAND`) so the tests read the real definitions.
- **Where not**:
  - Levels 1 and 8: reality. Bagnaskiz's own scenes there (1.3's bowl, 8.3 where he steps aside)
    are unchanged; the toll is a dream shape of 1.3, not a replay of it.
  - The other dream errands keep their own bully: Jack's cut-off in 2.3, 4.1 and 5.3 (where every
    sword blow costs Grace), Jack's and Watson's moves in 4.3 and 6.3. 7.9 alone has Jack's
    cut-off and the toll in one fight (the sack's whole crowd).
  - The Green Zone (1.0) and its edition: nothing under `systems/greenZone`, `core/flow/greenZone`,
    `content/levels`, `greenZoneEdition.ts` or `config/greenZone.ts` changed.

  Gomona and Menomale are not cast.
- **The move** (`systems/combat/toll.ts`, pure and tested; numbers in `COMBAT.TOLL`):
  - **The trigger.** Between 2.4 tiles from Zampanò (just out of a bark's reach) and 6 (`RANGE`:
    over the chase radius, he leaves his patch for a store; the fight's leash still holds), 3 s
    into the fight, never over a swing or a stagger, and never while another foe makes his move.
  - **The store.** One within 5 tiles of his feet, between 2.5 and 4.6 tiles from Zampanò (not one
    he is about to take), the nearest Zampanò first, and only one in the view as it is: 18 px or
    more inside its edges (`VIEW_INSET`: the ring's half-width and a little; `storesInView`). The
    camera leads Zampanò as he walks, so the 4.6 tiles alone could pick a store just off screen
    (the review). He stands 0.6 tiles from it, behind it (screen-up, then up-left and up-right), so
    the store is drawn in front of his paws: beside or below it he would be drawn over it (the
    review). The stand must be clear for his body and on a straight way from his feet; a store with
    no such stand is skipped.
  - **The go.** "SIGNOR VILLANO. YOU KNOW THE TOLL.", the warning blip, a violet ring round the
    store and a dotted tether from his feet. He trots there at 3.2 tiles/s, slower than Zampanò
    walks (4.4).
  - **The take.** On his spot he turns to the store and eats for 1.5 s: his delivered `eat` clip
    played twice (`BITES`), fitted to it; the ring fills.
  - **Stopping him.** During the trot or the take: a bark or a blow (a stagger), a shield bash
    that shoves him more than 0.35 tiles off where the take began, or taking that store first
    ("YOU CAN PAY, LATER."). Zampanò within the pickup radius of it wins the tie: the fight runs
    before the walk collects. A knockdown or the walk's end in the take ends his clip.
  - **Left alone.** The store is gone, not counted ("THE USUAL APOLOGY.", then "AND THE OTHER
    ONE."), the laser blip, and once per walk "HE TOOK HIS TOLL. THERE ARE STILL ENOUGH TO FIND".
  - **The rhythm.** 8 s after a toll stopped or foiled, 4 s after one taken or given up (a trot
    that never got there, or a store no longer spare), 0.25 s when no store qualified.
  - **Routed**, he says "SEE YOU AT THE BOWL." (7.9: the same) instead of the fight's rout line.
- **Fair by construction (the quota)**: the spare stores are `remaining − (need − collected)`.
  Picking one up leaves that number as it is; a toll lowers it by one. A toll may start, and take,
  only while more than `KEEP` (1) are spare and fewer than `TAKES` (2) were taken this walk (never
  given back, not even by a knockdown). So the quota is always reachable, with at least one store
  to spare. `errand()` throws for a toll errand without enough stores (more than the quota plus
  `KEEP`), and the tests check the five real errands. He takes only plain stores (a coin or a
  relic, with no text and no effects): never a marvel, a coin of the passage, a book line.
- **What it never does**: no heart, no knockdown, no `metrics.caught`; no flag (`bulliesRouted`
  untouched), no `STORY.BULLIES.COURAGE`, no meter, coin or book line, no save field, no
  migration. The errands keep their quotas, `restartHere` and `keepRouted`, and still end only on
  the quota plus every foe routed.
- **One bully move at a time**: `othersBusy` counts a toll's trot and take; no foe may both take a
  toll and cut across or play a trick, and only one foe a fight takes tolls (`errand()` and
  `Combat.start` throw); `errand()` also throws for a toll foe whose costume has no `eat` clip.
  7.9 has Jack's cut-off and the toll in one fight: neither starts while the other is under way.
- **Fights without it are unchanged**: every new branch reads the optional `Foe.toll` or the
  fight's `hasTolls`. The rout line's `Math.random` draw is kept for every foe (his own line only
  replaces what is said), so the seeded stream is as before; the autopilot draws from its seeded
  `random()` once per toll, only in the toll errands.
- **The autopilot** sees a toll under way with the swing's chance (`GUARD_REACT` × (0.5 + 0.5 ×
  skill), once per toll) and goes for Bagnaskiz within 8 tiles to bark or strike.
- **Drawn**: the ring (with a dark under-outline, readable on snow and sand), its fill and the
  tether in the decal layer (`FoeRings.drawToll`), so the curved world bends them with the ground.
  His lines are violet (`C.violet`), Watson's stay orange, and come one at a time like Watson's
  (`TRICK.LINE_GAP`). A first notice says once per walk "BAGNASKIZ'S TOLL: BARK OR STRIKE, OR TAKE
  IT FIRST" ("BARK, OR TAKE IT FIRST" without the knight's costume).
- **Difficulty**: the toll is the same at every level, like the cut-off and the trick.
- **Checks**:
  - `npm run smoke -- toll` (stepped): in 6.1 the go, the take's clip rate, a store taken (and not
    counted), a bark stopping it, a store taken first, a knockdown in the take and the rout line;
    in 2.2 the cap at `KEEP` and the bark-only notice; in 7.9 the cut-off gate both ways (Jack's
    real run-up held while Bagnaskiz stands by a spare store with Zampanò in reach: no toll for 30
    steps; then the control, the same placing with the run-up over, sets the toll off) and two
    tolls then none; in 3.2 and 5.2 the foe set off; SKIP SCENE in the middle of a take; no page
    error.
  - `npm run screens -- toll` shows the go (2.2), the take (6.1) and the crowned Bagnaskiz (7.9),
    flat, curved and on the globe (`SV_LANDSCAPE=1` sideways, `SV_ART=new`).
  - Measured, the whole campaign with the autopilot, after the review's fixes: SQUIRE, KNIGHT (the
    lock's two runs), CRUSADER and CRUSADER at skill 0.4 win every sub-level with no flag and no
    page error, and every level from 2 to 8 holds 179 s of action or more (level 6, the shortest:
    181, 181, 179, 180). The toll walks take as long as before or a little longer (walk seconds,
    KNIGHT before the toll, then KNIGHT and CRUSADER with it: 2.2 60, 59, 60; 3.2 109, 108, 108;
    5.2 67, 79, 79; 6.1 97, 104, 104; 7.9 97, 98, 98). Every meter, restart, hit count and ending
    is as before; the saves differ only in `playTime`; the 51 pixel captures are identical.
- **The review** (five dimensions, each finding verified by a second reader): the store in the
  view (`storesInView`) and the stand behind the store were added; the 7.9 smoke check of the gate
  had never put Zampanò within the toll's reach (it could not fail) and now has its control; 6.1's
  "TOLL IN BREAD" became "TOLL" (any store of the errand may be taken: a water skin, firewood);
  the 3.2 swap above, PHONE_TESTS' count for 2.2 and three names the smoke reaches
  (SCRIPT-CONTRACT) were corrected. Not changed, as judged by the verifiers: a store can still leave
  the view during the trot or the take if Zampanò keeps walking away from it (it was on screen when
  the toll began, and the camera re-centres within about half a second once he stops or turns);
  held sideways, a store high on the screen can sit under the HUD's translucent plates, as every
  marker can. A second review of those fixes (the rules and the checks, each finding verified)
  found the rules sound and two gaps in the checks, both closed: a failed 7.9 gate check left Jack
  held in his run-up, which failed the next check for the wrong reason (he is now released after
  it), and `storesInView`'s test did not check the left edge, or the top and bottom exactly at the
  inset (it now does; a dropped left bound or strict edges fail it). With the store on screen, the
  smoke's set-off places Zampanò round a store in the view (the portrait view is 200 px wide: a
  store three tiles off to the side is often out of it).
- **Seen in the measures**: a second toll in one walk needs Bagnaskiz to have followed Zampanò
  somewhere else, since the spare stores left near his own patch are often just past `REACH`; most
  walks see one toll. That fits "not too much": a presence that returns, not a tax. A heavier
  nightmare is a matter of `REACH` or `RANGE`.

## OPTIONS > DIFFICULTY: SQUIRE, KNIGHT, CRUSADER (the owner)

The owner asked for a difficulty selector in OPTIONS: SQUIRE for easy, KNIGHT for medium,
CRUSADER for hard.

- **Where**: the story's OPTIONS (`ui/screens/story/storyOptions.ts`), between SOUNDS and TEXT.
  The Green Zone test edition has no such row, and the 1.0 walk ignores it: its lives on the
  title are its difficulty. It is saved with the settings (`difficulty`; KNIGHT for a save
  without it). `?difficulty=squire|knight|crusader` sets it for one visit without saving it
  (`game.difficulty`, like `?world=`; the playtest's `--difficulty`). OPTIONS opens only from
  the title, so a scene never changes level halfway. A fight, a sight-cone walk and a mini-game
  each read the level when they start (a knockdown follows the level its fight started with).
- **The row reads the level and what it means**: SQUIRE (EASY), KNIGHT (MEDIUM), CRUSADER (HARD).
  "DIFFICULTY: CRUSADER" is 20 letters. That is wider than an OPTIONS button, and the pixel font
  has no tighter spacing. Wider buttons would not fit two columns across a 4:3 tablet held
  sideways.
- **KNIGHT is the game as tuned**: every factor is 1 and nothing is added. Multiplying by 1 is
  exact and no random draw was added, so the playtest and save baselines held byte for byte.
  Only the captures that show the OPTIONS rows or the title's footer were recorded again.
- **What changes** (`config/difficulty.ts`, SQUIRE / CRUSADER):

  | Knob | SQUIRE | CRUSADER |
  |---|---|---|
  | A fight's hearts | +2 | −1, never below 3 |
  | A foe's raised arm (`COMBAT.FOE.WINDUP`, 0.5 s; now per foe, `Foe.windupTime`, and the ring fills over it) | ×1.45 | ×0.75 |
  | Foes' chase speed | ×0.85 | ×1.15 |
  | Knocked down | up where he fell; the foes he routed stay routed | as at KNIGHT |
  | The rhythm game's window | ×1.4 (Superseded 2026-12-12: ×1.36, so mashing loses at SQUIRE too; superseded 2026-12-13: ×1.25, and the beat games' tempo ×0.85, `RHYTHM_TEMPO`: "The mini-games: the owner's calls decided for him", 3) | ×0.7 |
  | The time between falling things on the ladders (since 2026-12-12 the time to the first one too, `FIRST_SPAWN`) | ×1.3 | ×0.8 |
  | The water a stroke too soon puts in the boat | ×0.6 | ×1.5 |
  | How fast a sight cone that sees him fills | ×0.6 | ×1.5 |
  | The flying bridge's openings and the band its ropes must hold (`BRIDGE_WINDOW`, 7.7, KNIGHT ×1; row added 2026-12-12: the bridge came after this table) | ×1.35 | ×0.75 |

- **What does not change**:
  - The story: scenes, choices, Sentiment costs, Grace, Supervillained, endings, flags.
  - Foe HP and damage: 5.3's Grace cost per blow and the tutorials count blows.
  - The parry window, Jack's cut-off tempo, Watson's trick tempo and the yuck, and Bagnaskiz's
    toll (`COMBAT.TOLL`).
  - The errands' quotas: the texts count them ("THIRTY CROSSES", "FORTY LOADS").
  - The 1.2 and 7.3 nerve walks: one scene each.
  - The sight cones' range: a wider cone could catch a waiting leader in `followLeader` and loop
    the autopilot.
  - The autopilot's own constants.
  - The word games, 5.4 and 6.2: no clock, and their rewards are the story's (line added
    2026-12-13: "The mini-games: the owner's calls decided for him", 6).
- **Measured** (`npm run playtest`, seed 1, choices "first"; restarts / hits taken over the
  campaign):

  | Autopilot | Level | Restarts | Hits | Notes |
  |---|---|---|---|---|
  | skill 0.7 | KNIGHT | 1 | 17 | |
  | skill 0.7 | CRUSADER | 2 | 19 | |
  | skill 0.7 | SQUIRE | 0 | 15 | |
  | skill 0.4 | KNIGHT | 1 | 15 | |
  | skill 0.4 | CRUSADER | 2 | 19 | loses 4.1's rhythm game (6 Sentiment less from then on) |

  Every run won every sub-level, reached the KNIGHT ending and kept each level at 173 s of
  action or more.
- **The review** found that two scripts walked OPTIONS by counting rows: the lock's CONTROLS
  capture and the menus smoke. Both now find a row by its label, and the smoke cycles DIFFICULTY
  and checks `?difficulty=`. It also found:
  - The walk read the level live at a knockdown, while the fight used the level it started with.
    Both now use the fight's.
  - With 12 rows, OPTIONS in an upright view 258 to 277 px tall (a short browser window) went into
    two columns wider than the view. There the heading now makes way and the rows keep one column
    (`ui/screens/optionsLayout.ts`). Every other view is laid out as before.

## The title's publisher line reads SUPERVOID.CODE (the owner)

The owner renamed the title's publisher line from SUPERVOID EDITIONS to SUPERVOID.CODE
(`ui/screens/title/titleScene.ts`: the footer and its glow; the comments in `config/ui.ts`, the
Android `QuitPlugin.java`, CLAUDE.md and README.md follow). The pixel font has the full stop
(ASCII 32 to 126), the line stays centred and its tap area is still the text's bounds. It still
opens `UI.PUBLISHER_URL`, https://supervoideditions.com/, unchanged: the owner asked for the
name, not the link. The entries above that name SUPERVOID EDITIONS are history and stay as they
were. The title captures of the pixel lock show the new line and were recorded again.

## The siege of Constantinople, played: the charge, the flying bridge, the sacks (the owner)

The owner asked: "For an improved gameplay, I want to implement the final battle in
Constantinople (which is a siege): extend it implementing the (a) attack to the Walls from the
Ships, (b) the horse attack (with Count de Fiandre running away) and (c) the plunder of the
city". The three are played where the story already has them, with no new scene and no save
change: scene ids, flags and what a finished scene means are as they were, and nothing new is
saved but the meters (`STORY_VERSION` stays 3). The bullying of the dream comes back in each,
"not too much": Jack, Bagnaskiz and Watson, one or two lines and a move.

- **(b) 7.3, the charge of 17 July 1203, ridden.** The scene's walk was a nerve gauge on foot
  beside Pierre; it is now a ride on a stage of its own (`plain` in `content/maps/storyMaps.ts`:
  the camp and its palisade, the plain, the hillock, the great canal, the emperor's side).
  - Every horse in its housings (Clari 47): `entities/steed.ts`, five housings drawn in code
    (`placeholders/steedArt.ts`); `Actor` and `Zampano` mount and dismount; ridden, he goes at
    `CHARGE.MOUNT` of his speeds and gathers and sheds speed as a horse (`STORY.RIDE`).
  - Pierre calls the pace (`systems/story/charge.ts`, pure, tested): hold, AT A WALK, AT FULL
    SPEED, HALT on the hillock. Level with his shoulder the nerve fills; out of step (ahead,
    behind, aside) it drains, but not just after a call (he hears it, then answers).
  - **Flanders runs away**: he rides first, turns back for the camp ("LORD, NOT SO FAR FROM THE
    HOST! BACK TO THE CAMP!"), and his battalion streams back past the line: the herd pulls
    Zampanò's horse toward the camp (`CHARGE.HERD`), which he rides against. His envoys ride up
    to fetch them back, one of them with Jack's face ("LAST ONE HOME IS PIERRE'S LAPDOG!": the
    pull grows while he speaks, `TAUNT_PULL`); Pierre will not "turn back one step". Shamed by
    his own men, Flanders spurs and overtakes them (Clari 48). Across the canal the crowned
    Bagnaskiz jeers ("TURN BACK, SIGNOR VILLANO. YOUR COUNT DID.") and turns for the city. No blow
    is struck.
  - Barbero's "at a walk" and the De Re Militari Clari's "at full speed" are a kept
    disagreement (docs/STORY-SOURCES.md): the dream rides both, one call after the other.
  - The autopilot rides the calls (`PilotHint.run` holds RUN for the gallop).
- **(a) 7.7, Monday 12 April 1204: the flying bridge.** Before the breach (Aleaume's deed, kept
  as it was), the ships go at the towers (Clari 74). A new mini-game, `BridgeGame`
  (`story/minigames/bridge.ts`; rules `systems/story/flyingBridge.ts`, pure and tested; view
  `ui/minigames/bridgeView.ts`, with its sideways layout): Zampanò at the ropes of the Bishop of
  Soissons' bridge. The sea swings the bridge's end across the tower's face and lifts it with the
  swell; he drops it when the end is high against an opening the axe-man does not hold
  (Mourtzouphlos sends him where the end is nearest: "GO THITHER! COME HITHER!", shouted by the
  crowned Bagnaskiz from his hillock and his scarlet tents). Then he holds her against the roll
  and the gusts while Andrew of Dureboise, the other knight and "folk a plenty" go over, and they
  lash her to the tower. A miss or a bridge torn loose costs time only: it cannot be lost (the
  tower was taken). Taps: any tap drops; held, the side thirds haul; keys: ACTION, Space, Enter,
  J, X, Up drop, Left and Right haul (`npm run smoke -- keys` plays it). OPTIONS > DIFFICULTY
  widens or narrows the openings and the band (`BRIDGE_WINDOW`), nothing else. Supervillained +3.
- **(c) 7.9, the plunder: the sacks.** The burned quarter's errand on the way to the pile gets
  a second half (`story/walk/sackRace.ts`; rules `systems/story/sackRace.ts`, pure and tested;
  numbers `STORY.SACKS`; level data `ASHES_SACKS` in ch7.ts). Eight looters run for the ships
  along the streets with a sack over their heads, from the door nearest Zampanò (never on top of
  him), never more than two at a time; one of them is Watson ("OOPS, MAN."). A touch, a bark or
  a swing and a runner drops his sack and runs on empty-handed. Zampanò carries it, slowly, no
  run and no bark ("MMPH!"), to the pile or to one of two posts on the middle street, guarded by
  knights; knocked down, it falls where he fell. A runner who reaches the quay gets away with it.
  The errand ends when everything is gathered, every looter is routed and every sack is declared
  or gone. Five declared or more: "MOST OF IT REACHED THE PILE" and Grace +2; fewer: "WE SWORE.
  THEY DID NOT."; any lost, the crowned Bagnaskiz waves from the deck of a ship ("SOME OF THEM
  PAY ME"). To keep the scene's length, the things to gather go from 28 (22 needed) to 16 (12),
  three of them by Bagnaskiz's spot so that his toll still has stores to take.
  - The walk gained five small hooks for it (`WalkDef`): `onPerform` (takes the action button
    or BARK before the walk does: the muffled bark), `onBlow` (after a bark or a swing that
    happened: `Combat.bark` and `Combat.strike` now say whether they did), `onKnockedDown`,
    `doneWhen` (one more condition for the end) and `pointer` (the goal pointer shows a runner,
    a sack or the nearest post, with a ring there). `carry.ts` gained `setCarried` and
    `carrying`: the sack's label takes the lamp's place and gives it back.
  - The sack is a code-drawn sprite, `sack` (12 × 12), like the errands' other things.
  - The autopilot runs the race through a `pilot` hint: carrying, to the nearest post; a sack in
    the street, to it; a runner within reach of its chase (shorter below full skill), to where
    he will be, barking when he is close.
- **Where not**: the Green Zone (1.0) and its edition are untouched; levels 1 and 8 are
  untouched; Gomona and Menomale are not cast. Every fight stays non-lethal.
- **Checked**: level 7 played whole at KNIGHT (skill 0.7 and 0.4), CRUSADER and SQUIRE: every
  sub-level won, the bridge won every time, 6 or 7 of the 8 sacks declared (the oath kept), and
  the level's action time from 257 s to 270-280 s.

## The human cast at 120 px, the blind Doge and the plunder of 1204 (the owner)

The owner uploaded native animation packs for twelve of the story's men and women and for the
blind Doge, and `Constantinople_1204_Objects.zip`, to be used as the plunder of Constantinople.

- **Twelve humans at three times the dog** (`core/assets/nativeCast.ts`, ASSETS.md "The human
  cast"): bishop, cook, the bread seller as `greek`, the household woman, the envoy, the Venetian
  cloth merchant as `venetian`, the sailmaker, the weary knight as `knight`, the young Alexios IV
  as `prince`, the pilgrim, the clerk and Fulk. They replace their 40 px pixel-cast sheets
  (archived), like the Professor before them; the remaining pixel-cast humans (Niketas, the abbot,
  the varangians, the marquis, the marshal) keep 40 px until they get deliveries of their own.
  Mixed scales are accepted: the dogs are the dream's knights, the men are men.
- **Packed atlases, not the delivered sheets.** Each delivered set of five clips decodes to
  16.6 MB of texture (four 960 × 960 sheets and one 480 × 960); twelve of them would be about 200 MB on a phone.
  `scripts/pack_cast_atlas.py` trims and deduplicates the frames into one atlas per character
  (about 7 MB decoded), and the game builds PIXI trimmed textures (`orig` the 120 × 120 cell,
  `trim` the piece), so the anchor and every frame's place are the delivered ones. Only five clips
  are packed: the game has no use yet for sitting, eating and drinking men (a registered `sit`
  would sit a crowd down after three seconds still). The packs' installers and patches were not
  run; the one change of theirs adopted is the prince's: the tug's caption goes under the board
  when the friend is a 120 px man.
- **Loaded at boot, side by side.** Like every character with a delivered sheet, the twelve are
  loaded before the title (36 MB of PNG, about 85 MB decoded, resident for the session): a stage
  builds its actors synchronously, and loading them later, before a scene, would make the stepped
  playtest and the locks depend on load timing. The boot now loads all the sheets and atlases at
  once instead of one after another. If the memory proves too much on a phone, the way out is to
  load a level's men while its level card shows (docs/BACKLOG.md).
- **The bread seller is the city's face** (`greek`): she stays in the streets and in 7.9's family.
  7.3's Greek riders, who were `greek` on horseback, are now `varangian` (the emperor's guard: a
  woman with a basket does not ride at the crusaders).
- **Mounted men** (7.3: Saint-Pol, the Count of Flanders, his knights): a 120 px man rides a horse
  three times the size (`STORY.RIDE.MAN_STEED`), his hips on the saddle (`MAN_HIP`) with a mask hiding his
  legs under the saddle (`MAN_THIGH`); the dogs keep their horse.
- **The flying bridge** (7.7): its crosser is the knight; he goes over at half size, the bridge and
  the tower being drawn for 40 px men (Corrected 2026-12-12: a third of his size, 40 / 120,
  shrinking to about a fifth as he goes over, `bridgeView.ts`). **The sacks** (7.9): a man's sack
  rides on his head ("a sack over their heads": near the top of his body box), a dog's on his
  back as before.
- **The blind Doge** stays a hound at the dogs' scale (his delivery is 40 px): his sheets as
  delivered, with their holds.
- **Not installed: the Wild-Haired Professor** pack, an alternate look: the game keeps Alex
  Bearder, the owner's Professor.
- **The plunder of 1204** (7.9; ADAPTATION, docs/STORY.md): the four small treasures (an enamel of
  the Archangel Michael, a silver paten, a reliquary of the Cross, a bolt of samite) lie in the
  burned quarter's ashes where the relics lay, in the same places and numbers (the errand's seed
  draws them one by one: split by kind, they fall where the relics fell). Picked up, each is shown
  close up for a moment over the walk, which goes on (`ui/story/showcase.ts`; `Pickup.detail`,
  `ErrandThing.detail`; `STORY.SHOWCASE`). The bronze horses and the porphyry Tetrarchs stand by
  the common pile with a Venetian, too big for a sack: after the pile's card each is shown close
  up while he claims them for Venice, and the Professor says where they are today (the horses and
  the Tetrarchs at San Marco, a reliquary of the Cross at Limburg, a paten at Halberstadt): facts
  only, no quotation.
- **The landmarks zip** (`Supervillained_Mod1_Semantic_Exit_Landmarks_Implementation`) was already
  in the game (procedural thresholds; it carries no art files).

## The maps in Tiled: an export and an import (the owner)

The owner asked for every level's map and its art in a form to work on in Tiled, and for the edits
to come back into the game. `npm run tiled:export` and `npm run tiled:import` (docs/TILED.md).

- **Tiled's own format, the game's own projection**: isometric 32 x 16 maps (.tmj) are exactly the
  game's grid, so no conversion of positions. The art is the delivered atlases re-cut into Tiled
  grid tilesets (one frame per cell, anchors lined up, the tileset's offset placing them as the
  game does), both banks with the same tile ids; what a tile means is in its properties, so the
  importer does not depend on tile order, layers or which zone's tiles were used.
- **The sources stay the truth**: the maps stay ASCII rows in TypeScript (the legend, the tests and
  the scripts read them); the import writes rows back into the exact `rows` value it found with
  Vite's TypeScript parser (oxc, already the build's), and splices floor designs into both art
  manifests without reformatting them. Generated rows become literal when their map is edited.
- **Safe by default**: every check runs before anything is written, and one error writes nothing;
  an edit over a newer change in the repository is refused unless forced; repainted art is staged,
  not written into the delivered atlases (art delivery stays by hand, ASSETS.md).
- **No new dependency**: the PNG, ZIP, XML and Tiled readers are small modules in `scripts/tiled/`
  on Node's built-ins (zlib), development only; the game ships nothing of it. Tiled itself is the
  editor's, not a project dependency.
- **The floor designs' edges**: delivered designs follow one rule (a tile's edge mask marks the
  neighbours with another material or none, 100% of the entries); the import applies it to edited
  designs when the zone has the frame, so an editor paints materials and the borders follow.
- **The Green Zone** is exported like every map (the owner asked for all of them); an edit to it
  is reported as a change to 1.0 (CLAUDE.md keeps 1.0 as it is unless the owner changes it).

## The story text revised: the scene cards, who is speaking, slips and spelling (the owner)

The owner asked for the story text and the dialogue to be reviewed and improved, with the medieval
quotations and languages left as they are. The review found the dialogue sound and the layer around
it weak; the revision is 89 strings, each the content of one string literal, and no other change to
the code: no step added, removed or moved (the analysis, every old and new text and the reasons are
in the revision's own files, kept as delivered in `zips/supervillained-text-revision_fable.zip`).

- **The card before a scene** (`SubLevelDef.happens`, all 37) now says where he is, what is at
  stake and what to do, with any rule the scene cannot be played without. It no longer tells how
  the scene ends, a punchline, what a choice leads to or the answer to a puzzle (6.2's card listed
  the offer in order, the solution of the RumourGame), and it no longer uses the words of the
  scene's own first card, except a phrase in six (4.3, 5.3, 5.5, 7.5, 7.8 and 8.4; in 7.8 it is
  Clari's own NO HARM WAS DONE TO POOR OR RICH). 1.0's card is one of the 37: it replaces the Green
  Zone page's text recorded under "The Green Zone page's text". The cards are 17% shorter in all;
  the longest is 24 lines of 24 letters (it was 32: 7.3 and 8.4), 26 of 22, so none reaches TAP TO
  CONTINUE on the short views of `docs/BACKLOG.md` (the upright card still does not page).
- **Three level cards** (`intro`): Level 3's no longer ends on the words of 3.1's last card; Level
  8's no longer says the armour comes off (nothing comes back from the dream); Level 1's, never
  shown, is kept in step with 1.0's card.
- **Who is speaking** (12 lines): the narrator (`voice`) speaks without brackets, in the third
  person, about him and not to the player; a character's line is speech, with a stage direction in
  brackets at its head; a thought is in brackets, in the first person. Lines that were a narrator's
  sentence under a character's name (Zampano in 1.2, 4.2 and 8.4; Jack in 1.2) are now that
  character's.
- **Lines** (19): Bagnaskiz's returns in the errands no longer open on "THE TOLL AGAIN:" (2.2, 3.2,
  5.2, 6.1 each say something of their own); Pierre says LITTLE ONE and no longer GOOD DOG (2.3,
  5.2, 6.3), which leaves the word to those who put him down and to the marshal's GOOD DOG of 5.1;
  at the breach Aleaume calls "I OWE YOU HALF A LOAF" (7.7); the two endings' last sentences (THE
  WITNESS is one line longer on views 196 to 211 px wide, where the ending card, which does not
  page upright, can now reach TAP TO CONTINUE with low Grace; THE KNIGHT already did at 200 x 430:
  `docs/BACKLOG.md`).
- **Slips** (12): 8.2's "I HEARD YOU AT THE TIME" (Confusione was not in the dream) is "I HEARD
  YOU. YOU BARK IN YOUR SLEEP."; the biscuit on his nose in the glass, also when he never reached
  it (1.2); a thought that quoted a lesson the lecture did not give (1.4); "SO DO I" (7.9); two
  lines that did not parse (2.2's rout line, 1.4's Gomona, whose line before the last bark now says
  TWICE and counts on `STORY.BULLIES.GOMONA_BARKS` = 3); THE BOOK OF MARVELS for THE WONDERS BOOK
  (7.8); SBRIMBRULON for PIERRE in a dream objective (3.1) and CONFUSIONE's hind leg for ALEAUME's
  foot in the tug's (7.7, `action.ts`); a hand for a paw (4.2).
- **Spelling** (7): British, as the keyed words already were (ARMOUR, HONOUR, RUMOURS): NEIGHBOUR,
  HARBOUR, FAVOUR, RECOGNISE, the title of 5.1 ("A small favour for Venice") included.
- **Kept as they were**: every chronicle quotation, rendering after Barbero and period word, the
  Latin and the Italian, every `source` field, the lecture lines of 1.2 and the Professor's asides;
  the remembered lines, marvels, lessons, values, items and flags; the toll, trick and cut-off
  lines and the other texts the tests and the scripts match (docs/SCRIPT-CONTRACT.md, section 15).
- **Saves**: nothing saved changes meaning; `STORY_VERSION` stays 3 and there is no migration.
- **Baselines**: the two playtests and their saves are byte-identical to the baselines; of the 51
  captures only `gz-card` (the Green Zone's card, 1.0's text) changes, recorded again.
- **Not applied**: the revision's optional card-length test (`optional-card-length-guard.patch`:
  every card at most 24 lines of 24 letters and 26 of 22), the owner's call;
  `tests/campaign.test.ts` still allows 32 lines.

## Zampanò's One-Dog Band (the owner)

The owner's design: seven ordinary things in seven scenes make a sound Zampanò can keep, and the
Wonders Book's last page plays them; with all six instruments and the Professor's radiator it plays
the band's funk loop. Built in three stages (the Echo Bucket end to end; the five other
instruments; the radiator and the finale), each checked in the game itself.

- **Optional and apart**: an instrument is played only by a deliberate press of the action button
  (or B) beside it, in a calm moment that ends by its goal whether it was played or not (a walk of
  its own after the scene's own action, `bandWalk` in `story/band.ts`; in 3.1 the pulley sits in
  the two walks on the pier). Walking past, the sword and the shield do nothing. It is never a
  pickup (so never counted in a need, a quota, the goal pointer or Bagnaskiz's toll), never a
  meter, a marvel, a flag or a choice, and nothing in the story asks for it. The autopilot never
  presses there, so `npm run playtest` finds none and its numbers stay the scenes' own.
- **Seen and heard**: each thing stands on the stage (`story/bandThing.ts`, drawn in
  `ui/story/band/bandWorldArt.ts`) with a pink note bobbing over it until it is played; coming near
  it, a few words appear over it once (THE CHALK, WORN TO A STUB...). Two have no stage drawing and
  no note: the bucket is on his head (played by the walk's own bark: no hint, no close-up either)
  and the rings are on Aleaume (his words, HIS MAIL IS FULL OF WALL, appear over him). Played: it moves, it sounds
  (with the music lowered the first time), its word appears over it (EE-YIK!, BAH!, SKRITCH-KA.,
  KLANG., CHIK-A-CHIK., TONK-TONK. TONK.), then the Book's drawing of it close up with its line (the
  stub on the board, the pestle by the pot: `closeUpArt`), then the notices (ONE-DOG BAND: ...,
  where to play it the first time). The find is recorded at once; the close-up, the notices and
  the trumpet's answer wait on the scene's clock (`StoryScene.later`), not the walk's, so leaving
  the walk straight away, or a card cutting in, loses nothing and keeps their order.
- **Where**: 1.1 the bucket (a bark with it on: BWOOF instead of the bark); 3.1 a hoist on the
  pier, sniffed (separate from Pierre's route and the ship marvels); 4.1 after the parade, whatever
  its result, the trumpeter lowers his bell toward Zampanò when he comes near, a bark (heard as
  far as the bell is lowered, `STORY.BAND.LOWER_RADIUS`), and the trumpet answers BAH! (the fleet's reward kept as it was); 5.5 after the mandatory CHALK and the
  JERUSALEM card, the stub at the account board; 7.3 after the ride, the cook's pot with the
  crescent dent set down between the cook and him (ridden: the walk keeps the horse's speed);
  7.7 inside the wall, by both routes (the voice kept or the mail rattled, unchanged), Aleaume
  shakes the grit out of his sleeve; 8.2 the radiator by the left wall (clear of the Professor, who
  would hide it on the back wall), apart from the four things
  to look at and the drawing (it can be knocked on during the looking; if it was not, it knocks
  by itself and a short walk to the rug lets him knock back). The radiator's knock is uneven
  (`radiatorKnock`, `STORY.BAND.KNOCK_RATES` / `KNOCK_GAPS`).
- **Saves**: `CampaignState.band` (`found`, `radiator`), filled for older saves by `cleanBand`
  (no new version: an added field with a default). A find belongs to the scene's attempt, saved
  when the scene is finished or skipped (SKIP SCENE keeps what was done, so a find played before a
  skip stays; a skip never grants one). RESTART SCENE and QUIT TO TITLE drop it. A replay changes
  nothing in the save except the band: new instruments and the radiator are merged in
  (`mergeBand`). The Green Zone test edition has none of it (`bandSounds.ts` is a story module).
- **The Book's page** (THE ONE-DOG BAND, BAND > from any page; from the pause menu it shows the
  attempt's finds at once): a pad per instrument with its own drawing, name, sound and movement; a
  locked pad shows a ? and says only which level it waits in, and the drummer's pad says
  nothing of the radiator before it is struck (DRUMMER?, THE BAND HAS NO DRUMMER YET). A tap plays
  a pad once and never turns the page or closes the Book; arrows, Space / Enter, < BACK, CLOSE;
  Escape and Android Back close the Book; upright and sideways. Muted or at SOUNDS OFF nothing is
  heard and the drawings still move.
- **The funk loop** (`systems/story/funkLoop.ts`, `ui/story/band/loopPlayer.ts`): two bars at 96
  BPM, the radiator on every beat, each instrument its own places; PLAY / STOP, a tap on a pad
  drops its part out or brings it back on the next beat. It is scheduled on the audio clock a
  little ahead; it stops, notes already scheduled included, when the Book closes, the band's page
  is turned away from (or a resize moves the reader off it) or the app goes to the background (a
  note the frames left far behind is dropped, never played late in a burst), and it is never playing twice (starting one stops any other). It unlocks with all
  six and the radiator, in either order.
- **Sounds and drawings** are made in code (ASSETS.md, "The One-Dog Band"): the Echo Bucket from
  the first woof of the recorded bark, the others synthesized; the Book's drawings and the stage's
  in pixel art, ready to be replaced by delivered files of the same size and anchor.

## The story maps enlarged, and the ground beyond them (the owner)

The owner asked for bigger, busier maps (more to cross and look at, longer scenes), for the props
to be placed with the new ground, and for the empty space around a map to be covered "just
enough" that the view never shows the void.

- **The ground beyond a map (the apron)**: `systems/world/apron.ts` (pure, `tests/apron.test.ts`)
  and `MapRenderer.cover(view)`. Outside the map the edge continues: a solid edge tile (forest,
  wall, deep water) carries on as it is, a walkable one gives way to the stage's fill (`StoryMap.apron`,
  else `APRON_BY_THEME`: forest for the lawns, the woods and the fields, walls for the study and the
  palaces, deep water for Venice, the sea and Corfu; the Green Zone has forest). Its decor is drawn
  the same way (trees in the forest, thick near the map and thin farther out; wall blocks along the
  walls; now and then a galley far out at sea). It is drawing only: the map, its collision, the
  autopilot's routes and every test of the maps are as they were. It is built in 8 x 8 chunks as the
  view reaches them (with the curved world's reach above the view), so a stage costs nothing it
  does not show. Floor designs are never drawn outside the map.
- **The maps** (rows in `content/maps/storyMaps.ts`): fifteen stages grow to the right and
  downwards only, so every coordinate a script names stays where it was; inside the old map only
  the old borders were opened (gates, gaps in hedges and walls) and the old start moved. Markers,
  the tiles that cannot be reached (`tests/topology.test.ts`) and every straight line a scripted
  character walks are kept (Pierre's way up the Venice quay, cols 10-11; the Doge's leg to '3' in
  7.2, cols 7-8; Pierre's line in 6.3, col 12; the palace's aisle).

  | Map | Size | What was added | Start |
  |---|---|---|---|
  | neighborhood | 26x13 → 26x24 | a park below the lane: a path loop, a fountain, benches, lamps, the children's sandpit | kept (1.1 now dozes by the sandpit) |
  | study | 14x14 → 24x15 | walls where the map used to stop, a library next door | kept |
  | jerusalem | 22x22 → 40x40 | the walls go on, ruined walls and a stone road that snakes up to the city, woods | moved |
  | fair | 18x18 → 32x32 | pavilions with banners, a small list, two rows of market stalls | moved |
  | road | 14x30 → 22x34 | a farmstead east (the farm, a well, a vineyard, a wayside cross), the road out of the woods | kept |
  | venice | 22x22 → 22x40 | the quay goes south past a canal bridge: piers, moored galleys, a market, palaces | moved down |
  | lido | 20x20 → 30x30 | the island east to the sea dunes and south: more tents, a lagoon pier, a chapel | moved |
  | ship | 20x20 → 20x34 | a second deck with the mast, benches and crates, galleys around | moved |
  | zara | 20x20 → 32x32 | the walls go on east, a sutlers' camp, a palisade | moved |
  | winter | 20x20 → 32x34 | zig-zag palisades, an east camp | moved |
  | island | 18x18 → 30x30 | a cove, an olive grove, Corfu's square, a harbour pier and galleys | moved |
  | city | 24x24 → 34x36 | the old wall becomes an inner wall with gates; an east forum, a south quarter, the sea wall and quays (laid out again since: "The city laid out as a city") | moved to the sea gate |
  | field | 16x28 → 26x40 | the Venetian camp east, the strand and the transports' ramps: the Doge comes ashore at the start | moved to the ramp |
  | palace | 16x16 → 24x30 | the aisle runs south to the great door between columns; an east wing with a court | moved to the door |
  | shattered | 16x36 → 24x48 | two more scraps below (the sea, the tourney's meadow) and four floating east, on white bridges | moved down |

  Scripts that placed someone by the old start follow it: 1.1 (Zampanò and Watson by the
  sandpit, a longer walk up to the ivy gate), 5.3 (Aleaume) and 7.4 (Watson). A line is never
  spoken from off the screen (a dialogue does not move the camera), so whoever opens a scene
  talking to him stands by the new start: the marshal (3.2, both rounds) and the Doge (3.4) at
  the Lido's landing, the sailmaker (5.5) in Zara's camp, the cook (6.2) at the east camp's fire,
  the young Alexios and the marquis (6.3) by Corfu's town, just come ashore. Two scenes that open on
  a tableau start where the old start was instead: Saint Mark's (3.3, among the envoys) and the
  two groups on Zara's quay (5.1). 3.1's Pierre takes one more step up the quay after '3' (he now
  reaches it from the south, and his line to '2' would catch the lagoon's edge). Fulk (2.2) is
  heard preaching across the fair before he is seen, and the vow is shouted at him from close by
  as before. The screenshot scripts follow: `npm run screens:environments` takes the field from 7.2
  (7.3 rides on the plain since the siege), and `c1-*` walks 1.1 through the park's hedge gap
  (`joystickWalk` takes a point and an arrival distance). Not enlarged: the
  plain of 7.3 (66 rows already, and the ride is laid out on it), the breach of 7.7 (its dialogue is
  staged on it), the errand stages (already large) and lawn, darkwood, interior and desert (no
  scene stages them).
- **Their floor designs**: `npm run floors -- [--base <rev>] [--write]` (`scripts/floors/`,
  `tests/floorCarry.test.ts`) carries each design of both art banks to its map's new size, against
  the maps at `--base` (HEAD by default): a tile whose ground did not change keeps its material
  (and its frame, if its neighbours did not change either); a new or changed tile takes the
  design's most used material on that ground; then every edge is worked out again and the
  nearest frame the zone's atlas has is used (the same edges in the other phase, else the most of
  them). A ground with no frame at all in the zone is left to the zone's own tile (the palace's
  court of grass). Carrying a design to its own map gives it back byte for byte.

## The open bugs fixed (the owner)

The owner's request: fix the bugs left open. Each fix was made by one agent, checked by an
adversarial reviewer, corrected, then the whole change was reviewed again by area (cards, treats,
lifecycle and engine), each finding checked by an independent refuter. Left open on purpose:
`docs/BACKLOG.md` 1.1 (the mini-games' TAP hints: mini-games are deferred by the owner).
(Superseded 2026-12-12: 1.1 is closed, every mini-game words its hints for the input in use; see
"The mini-games finished".)

- **Scripted spots inside solid things.** In 6.1 (the shared bread) Zampanò was sent to
  (7.9, 12.6), inside the table at (7, 12): he never arrived and the step waited out its 8 s limit.
  The story stage now reports, as a console error (so `npm run smoke` and the playtest fail on it,
  while a player's game goes on), any spot a script places a character on or sends one to that
  lies inside a wall or a solid prop: a stage's start, an actor's place, `move` / `moveAsync`
  targets and `followLeader` paths (`StoryStage.checkSpot`, `SPOT_ROOM` 0.06 tiles of free ground:
  the player's radius less a `move`'s arrival distance, so a character set against a wall on
  purpose is not reported). It found three more, all older than the enlarged maps: 5.3's brawler
  on a tent, 7.5's woman of Niketas's household inside a market stall (placed beside Zampanò on his
  right at '3', where the stall stands: she starts on his left now), 7.8's pilgrim inside a house.
  Each now stands just clear of the thing. `StoryStage.checkSpot`'s room is the player's measure,
  not a wider body's: the 120 px men (radius 0.45) slide off solid props, and no scripted spot comes
  nearer a wall square than their radius (a scan of every literal spot in ch1 to ch8). A place
  worked out from where the player stands can still fall in something on some routes: 7.5's Doge,
  placed at (-1.2, -0.8) from wherever the last chest left Zampanò, stood inside the city gate or
  behind it (up to 98% of him hidden, measured on the art) when the middle chest was taken last
  from the east, and behind a house from the south of the first; the autopilot's order never ends
  there. `inSightNear` (chapters/helpers.ts) takes the first of a few places round Zampanò
  (`DOGE_BESIDE`: the old one first) where his body fits and nothing tall drawn in front of him
  covers a quarter of him or more (`World.hidesSpot`, `STORY.SPOT_HIDDEN`: a house, a gate, a tree
  or a wall block fades for the player only), else the nearest such tile; `tests/clearNear.test.ts`
  checks every place Zampanò can stand as he picks up each chest. Composited with the city's art
  (both banks, every facing and idle frame of the Doge), those 965 places leave at most a fifth of
  him covered, and 0.5% on average (measured on the city as it was then; on the city laid out
  again, "The city laid out as a city", the test checks 893 places, which leave at most 11% of him
  covered and 0.3% on average, where the old fixed place would hide all of him at some). `clearNear` keeps a place when
  someone fits there, else takes the nearest walkable tile.
- **Wanderers no longer walk on the spot against a house** (found by the review). A character
  wandering or flailing in a disk (1.4's bullies, 5.3's brawlers, 7.8's pilgrims) drew the next
  spot anywhere in it, walked straight at it, and drew another only once there: a spot inside a
  house or a wall, where its body cannot stand, held it walking into the thing until the scene
  ended (7.8's pilgrim by the house on row 18: half the minute of a seeded run, the knight beside
  him two thirds of it). The spot is now drawn again while the body would not fit there
  (`STORY.WANDER.TRIES`), and a wanderer held back on its way (moving at under half its speed for
  `STUCK` 0.6 s) heads for another (`tests/wanderActor.test.ts`, 40 seeds a minute each, 7.8's
  pilgrims and 5.3's brawlers, who spent almost half the time pressed against their tent). When
  the first spot fits, the draws are the ones it always made.
- **A long story card held upright pages** (it was `BACKLOG.md` 1.3). The upright
  `StoryCardScene` stacked its blocks and never looked where they ended: on short phones the
  ending card (THE KNIGHT at every meter, THE WITNESS at most), 7.7's card on a replay and, on a 4:3
  tablet, seven scene cards ran under TAP TO CONTINUE or off the screen. `planUprightCard`
  (`storyCardLayout.ts`) lays the card out on one page exactly as before and, only when its last
  block would end below h - 28 (the prompt's top), cuts it into pages with the sideways card's
  own pagination (a long text between two lines, a short block whole): TAP TO CONTINUE 1/2, a tap
  or Enter / Space / J / X turns the page. A card that fits is drawn by the same texts at the same
  places (no pixel lock moved for it). The cards `StoryFlow` shows are built by pure functions
  (`core/flow/storyCards.ts`, the same lines as before), so `tests/campaign.test.ts` now checks
  every card of the campaign (notices, levels, the Professor, every scene first played and
  replayed, both endings at the meters' extremes with a full book) on eight upright views from
  192 x 310 to 270 x 436: it fits or it pages, never under the prompt (the old rule of at most 32
  lines could not see this), and on the six sideways views of the layout tests (320 x 198 to
  523 x 235, the measures sideways cards are drawn with: `sidewaysBlocks`); two pages at the most
  either way (a card that needs a third has a text to shorten). Turning the phone or resizing the
  window (a card laid out again, `pageAfterReplan`) keeps the page when the cuts are the same
  (a long text cut at the same lines and the same width) and otherwise goes to the page that
  holds the first block of the one shown, never past lines not yet read.
- **A screenshot no longer moves the clocks** (it was `BACKLOG.md` 1.2). The backlog's guess (a
  late texture decode) was wrong: `__sv.step(0)`, which every lock capture and screenshot runs to
  draw a fresh frame, rendered with a whole 1/60 s of frame time, and some clocks run in render
  (the radar's sweep and the HUD's blinks, the wind in the tall grass and the water, the fading of
  a tree in front of him). So each shot moved them a frame for the next shots of its recipe, and
  `--only`, which skips the unwanted shots, gave other images: `gz-poop` and `gz-pee`, and also
  `gz-behind-tree`, `gz-bark` and `gz-level-end`. `GameLoop.stepNow(0)` now renders with no frame
  time; nothing a player sees changes (only automation calls it). After the fix every later shot of
  every recipe checked alone gives the whole list's image.
- **No two bones of a group stacked up the screen** (it was `BACKLOG.md` 1b.5). Arcs of 5 and 6,
  and diamonds of 5 square to the grid, could put two bones 10.2 to 10.6 px apart nearly straight
  up the screen, less than a bone and its bob (8 + 3). `TREAT.MIN_SCREEN_GAP` (11 px) and
  `clearTurns` (`systems/greenZone/placement.ts`): the park is laid as before, then a group that
  stacks two bones is turned where it lies, at its first clear turn (a diamond of 5 lies an eighth
  round, the five of a die). Turning it while laying would have moved every spot drawn after it,
  and so the rest of the owner's park: this way, in the Green Zone, only those seven groups move
  (38 treats; 36 of the 160 change place, the middles of the two arcs of 5 stay): each group's
  middle by at most 1.1 tiles, a bone by up to 2.3 (an arc turns round its middle), and every
  other treat is where it was (`tests/fixtures/greenZoneTreats.json`, the old park). A park where
  a stacked group has no room to turn (3 of seeds 1 to 40, not the Green Zone's) is laid again at
  the clear turns alone. Two measured test bounds moved with it: the park's widest stretch without
  a treat (10.5 tiles, from 10) and the road bot's longest walk between two treats at 5 tiles of
  greed (36 tiles, from 35: the turned arc near the exit).
- **The flow lets go of the Green Zone scene when the story takes over** (it was `BACKLOG.md`
  2.3): NEW GAME, CONTINUE, OPTIONS > LEVELS, SKIP SCENE and Level End's CONTINUE go through
  `Flow.toStory`, which clears the reference at the glitch's midpoint, before the story runs.
- **The scenes' filters are destroyed with what owns them** (it was `BACKLOG.md` 2.4): PIXI 8
  leaves a container's filters alone when it destroys it. The title's text glitch and footer blur,
  the "supervillained" halo, the Green Zone's attack glitch and its world (and so the curved
  ground's filter, which the Green Zone never freed), the story's bleach, and each title backdrop's
  glitch (on its park's `destroyed` event). A blur goes with its two passes (`destroyBlur`: PIXI's
  BlurFilter draws through a horizontal and a vertical pass, filters of their own, and its
  destroy() frees only itself). The title's shared blur and the transition's glitch live as long
  as the game.
- **The backlog's nine scenes in one file** (`scenes/overlays.ts`, it was `BACKLOG.md` 2.1) were
  already split by the restructure: every screen has its own file in `ui/screens/`. The entry is
  gone; the choice wheel's is kept, with its file's new path.
- **A tip queued during an attack that lasts to the exit** (it was `BACKLOG.md` 1b.1) is not lost:
  the tips given are the walk's own, and every walk is a new scene, so it is given again the next
  time its moment comes. A test pins it (`tests/tipQueue.test.ts`); the scene's set is now named
  `tipsGiven`.

## The dialogue's choices take taps as the menus do (the owner)

It was `BACKLOG.md` 2.1: the choice wheel (`ui/story/dialogueBox.ts`) re-implemented the menu
(`ui/widgets/menu.ts`) with a smaller tap area. A tap counted on a choice only inside its box
across and up to 2 px above or below it, where a menu row takes 4 px either side and 3 above or
below. The owner asked for the structural fix.

- **One list for both: `PickList`** (`ui/widgets/pickList.ts`). It holds the buttons' selection
  and the keyboard's marker, reads the arrows a list answers (the others stay for the screen), a
  continue key (`Input.consumeContinue`) and the taps. It paints the selection blinking four times
  a second. A Menu and the dialogue's choices each own one. They keep their own buttons
  (`MenuButton`, `ChoiceButton`), their layouts and their arrows (`menuStep`: up / down through
  the menu, left / right across its columns; the choices: up / down in a column, `gridStep`
  sideways).
- **One tap rule: `tapHit`**, with the margin in `INPUT.TAP_MARGIN` (4 px beside, 3 above or below,
  the menus' old numbers). Where two buttons are closer than twice the margin, their margins
  overlap and a tap there goes to the nearer one; half way, to the first. The old tests took the
  first button whose margin held the tap: the upper row got all of the overlap.
- **What changed for a player.**
  - The choices take a tap up to 4 px beside them and 3 px above or below them. Between two
    choices 4 px apart (upright, and side by side sideways) the tap goes to the nearer one.
  - A tap selects the choice it picks, as it selects a menu row. A locked choice tapped shows why
    it is locked; a continue key then picks it again (the same notice), never the choice selected
    before.
  - Menus whose rows are under 6 px apart: a tap between two rows goes to the nearer one, where
    the upper row took every tap up to 3 px under it. What changes hands runs from half way down
    the gap to 3 px under the upper row. In the story menu and a level's scenes (3 px gaps) that is
    from 1.5 px under a row, the next row's top edge included: a tap on the top edge of LEVEL 3
    opened LEVEL 2. In the story pause and CONTROLS (4 px), from 2 to 3 px under a row. In LEVEL
    END (5 px), from 2.5 to 3 px. In a menu squeezed onto a short screen (down to 2 px gaps:
    OPTIONS held sideways), from 1 px under a row, the next row's top line included. Where rows
    are at least 6 px apart (the title, OPTIONS, the walk's pause, GAME OVER, the confirmations)
    and columns 8 px apart, the two rules agree on every point. `tests/pickList.test.ts` sweeps
    both cases.
  - The keys and the drawing (`paintButton` in `retro.ts`, the same fills and frames as before)
    are unchanged. `npm run lock -- check` holds: no playtest or capture taps a menu row or a
    choice. `tests/choiceTaps.test.ts` taps the real `DialogueBox` and `Menu` (Pixi stubbed) over
    a grid of points on four views and in the five tighter menus. In Chromium, real touch taps
    3 px left of a choice, 2.6 px under the last one and in the gap between two sideways choices
    picked the expected choice; the old list took none of the first two.
- **Not changed:** the word games' `ButtonPicker` (`story/minigames/words.ts`) still takes a tap
  inside a button only. The mini-games are deferred by the owner (`BACKLOG.md`, Deferred 2).
  (Superseded 2026-12-12: `ButtonPicker` now picks with `tapHit` too, `INPUT.TAP_MARGIN` and the
  nearer button; see "The mini-games finished".)

## Treats everywhere, the bullies at the treats and the knight's kit (the owner)

The owner asked for the level maps to have treats everywhere ("treats stay the collectible in the
dream too, a dog dreaming of food, with the same digestion and poop rules as the Green Zone; the
cast's bullies in costume are the ones to bark at") and for exploration ("the dog going around
like dogs do: collectibles, to become a knight, to find during gameplay"), kept in the code's
structure. `docs/STORY.md`, Systems, says what a player meets; here is how and why.

- **Where it lives.** The pure rules are in `systems/`: the stage's seed, how many treats, where
  a kit piece hides and which treat a bully goes for (`systems/story/forage.ts`), the kit and the
  belly in the save (`systems/campaign/kit.ts`, `belly.ts`). The walk's glue is one layer,
  `story/walk/forage.ts` (`Forage`), one per stage of a scene (a WeakMap on the scene, made again
  when the stage changes): no engine change. `WalkStep` drives it from `start`, `update`, `blow`
  (a bark), `pilot` and `stop`, as it drives the fight. Which bullies come is level data
  (`ChapterDef.raiders`, `content/campaign/chapters/raiders.ts`); which errand hides which piece is
  `ErrandDef.kit`. Treat and poop effects shared with the Green Zone moved to
  `entities/effects/forageFx.ts`; the drawing of the kit pieces is code (ASSETS.md).
- **The Green Zone's own rules, shared.** The treats are laid by the Green Zone's placement
  (`placeTreats`), which now takes an optional route: where the ground is reached from and which
  points stay clear (the park's default, the map's start and exit, is unchanged:
  `tests/fixtures/greenZoneTreats.json` holds). The digestion is `Digestion` itself, the pile is
  dropped by the same `dropPile` (`entities/items.ts`, now also `Rules.dropPoop`'s) `poopOffset`
  behind him, and the bubble, the hiding rings and the treat and poop effects
  (`entities/effects/forageFx.ts`) are the park's. The eating and the squat follow
  `Rules.checkTreats` and `doPoop` step for step, without the hunger, the score and the stats, on
  the same numbers (`TREAT.EAT_TIME`, `EAT_BUMP`, `DIGESTION.BEHIND`, `SQUAT_BUMP`: literals moved
  into config). The Green Zone's own captures are unchanged.
- **What is not carried over, on purpose.** Hunger (the story has no lives to lose: a dog
  starving out of a scene would be a new way to fail it), pee and the cleaning of stains, the
  zone's health and the score. A pile stays where it fell, its stain spreading as in the park.
- **Not pickups.** Treats and kit pieces never enter a walk's `pickups`: the quota (`need`), the
  goal pointer, Watson's trick, Bagnaskiz's toll and the smoke's toll checks would all count them,
  and the autopilot would chase every one before the goal. The step order of every scene is
  unchanged (no new steps: `docs/SCRIPT-CONTRACT.md`).
- **Laid from where the stage's first walk starts**, with a seed from the scene and the stage:
  the same scene, the same treats. That place is set by the script (nothing moves him before a
  walk), so real players and the playtest see the same layout. 8.4's errand gathers treats as its
  things already: they now feed the digestion, and nothing more is laid there; 7.3's ride lays
  none (on horseback he could not eat them).
- **The belly goes on between scenes** (`CampaignState.belly.digestion`), and counts treats, poops
  and bullies barked off for the Book. Only the meter is kept: a meter carried full to the next
  stage or scene starts its warning again there as soon as he can squat (`Digestion.resume`; not on
  horseback, nor while a walk holds his nerve), so a poop owed is never lost. A stage the scene
  comes back to (3.2 and 3.4 return to the Lido) is as he left it: the treats still lying, his piles
  (their stains spreading on from where they had got to), nothing laid again. A kit piece found is
  shown close up as the plunder is (`ui/story/showcase.ts`: a small drawing at a whole multiple of
  its size, `STORY.SHOWCASE.MIN_SIDE`), its count in the caption. Upright the close-up now hangs
  under the HUD's lowest line, and under the notices showing when it comes ("A SCENT..."), when
  that is below `TOP` (an errand's objective and its bar would cover it), as far as its frame ends
  `HEAD` px above the view's middle (Zampanò's head): on a shorter phone the plunder's tall
  drawings stay at `TOP`, as before. The notices stay where they were (made to go under a
  close-up, they jumped and, on a shorter phone, printed over him). A pickup's close-up asked
  for while another pickup's shows now waits for it to end (the latest one waiting), so a kit
  piece found by a plunder thing in 7.9 is not cut short; the script's held ones (the pile's
  horses and kings) show at once. THE KNIGHT'S KIT IS WHOLE comes as the twelfth piece's
  close-up ends. Like everything a scene does it is saved with the attempt.
  Added inside save version 3 with defaults, as the band was: no new version (`loadCampaign` cleans
  it, `cleanBelly`, `cleanKit`).
- **The bullies** are the lawn's bully pug's job in the dream. One at a time, ten seconds into a
  free walk, from 9 to 13 tiles off (where a straight line takes him to the treats by Zampanò); he
  goes for the treats nearest Zampanò that he can walk to in a straight line (scripted characters
  do not find their way round things; else his own nearest), so he steals them under the player's
  nose, on screen, where a bark reaches him; he eats, and jeers; two barks
  within 3 tiles send him back where he came from (`STORY.RAIDER`). He is a scene actor
  (`ctx.addActor`, so his costume's atlas is loaded), never `hostile` (a hostile touching him is
  "caught" in some walks) and never a fight's foe, so no heart, no ROUTED count. Not in walks with
  sight cones or chasers, a nerve, `noRun`, fire, a scramble, thirst, a stand (`survive`), an
  action of the scene's own or a band spot (a bark there plays the scene's thing), and never a
  bully whose figure is already on the stage (Jack cutting across in the same errand). Bagnaskiz
  comes only in the Emperor's face: the marshal's figure has no eat clip.
- **The kit.** One piece per dream errand (twelve, 2.2 to 8.1). It hides among the farthest 15 %
  of the ground reachable from where the errand starts, beside the most cover there (a wall, a
  thing), clear of the errand's things, drawn by the stage's seed: off the beaten track, where a
  dog nosing about goes and the errand does not take him. Unseen until he is near, it gives a
  scent within 7 tiles. Merged on a replay as the band's finds are (`mergeKit` in
  `StoryFlow.finishSub`). The 2.3 arms are left as they were: they are the scene's, not a find.
- **The autopilot** eats a treat within 2.2 tiles in a straight line, goes to the hiding place in
  a warning, barks at a bully within 2.6 tiles, and follows a knight's scent (decided once a piece
  by a hash of the pilot's seed and skill, so the fights' dice are untouched; given up after 12 s)
  only when nothing presses: no dodge, no target of the scene's or the fight's (it routs the foes
  first), no nerve to hold, nobody watching it. The playtest report gains a Forage column and a
  Foraging line. The playtest, save and story pixel locks change with it, and `gz-snap` and
  `gz-supervillained` by a pixel or two at a sprite's edge (the boot atlas gained the kit pieces):
  re-recorded, `docs/baselines/README.md`.

## The Vibrant art and 8 directions pack (the owner)

The owner delivered `zips/Supervillained_Mod1_Vibrant_Art_and_8_Directions.zip` on the default
branch (merged in from there, as delivered) and asked for it in the game. What the pack holds is in
its own `START_HERE.md` and `ART_AUDIT.md` (inside the zip) and in ASSETS.md: the terrain atlases of
fifteen zones in both banks, the gate and wicket frames repainted in their zone atlases, the ten
exit looks drawn by `environmentLandmarks.ts` (eleven thresholds: the camp's serves the campaign
entrance and the winter camp), thirty-three world-prop strips, Watson's four
diagonals in both costumes, the Green Zone cat and sixteen supporting roles
(`sprites/supporting-cast/`), the armoured costumes' eight-direction slash and guard, and painted
layers for four mini-games (`public/minigame-art/`).

- **Merged by hand, not installed.** The pack was made against 47164cc and its installer refuses
  any file that has changed since; this branch had moved on (the enlarged maps and their apron,
  the fixes, the treats and the kit). Each of its 172 files was compared with 47164cc and with this
  branch: 99 are new and 62 were unchanged here, written as delivered; 11 changed on both sides and
  were merged three-way against 47164cc (`git merge-file`). The installer itself was not run.
- **The two environment manifests** were merged as data: this branch's floor designs (the enlarged
  maps') kept, the pack's `terrain` key added to each zone in its order. The classic manifest keeps
  its CRLF line ends (the pack rewrote the whole file with LF; nothing else in it changed).
- **The terrain beyond the map.** The pack draws a zone's material floors, its shore, quay, masonry
  and woodland edges and its details from the ground of the map; this branch draws ground beyond
  the map's edge (the apron, `systems/world/apron.ts`). The terrain rules
  (`core/assets/terrainArt.ts`) now take the ground to read as an argument (`GroundLookup`, by
  default the map's), and `MapRenderer` gives them the map's ground inside the map and the apron's
  outside: an edge is drawn where it really is (no shore along the map's edge where the apron's
  water goes on), and the apron's tiles get the same materials and edges. The zone's backdrop
  (`TERRAIN_BACKDROP`) stays behind everything and shows only where neither draws ground: the
  holes of the shattered dream.
- **Vibrant by default** (the pack's choice, kept): a fresh install starts on VIBRANT; OPTIONS > ART
  still switches to CURRENT, and a player whose settings were saved before keeps the bank they had
  (the settings are saved whole, so an old save holds `newArt: false`).
- **Kept from this branch.** The knight's kit pieces stay drawn in code (the pack has none); the
  looters' sack now uses the pack's strip (`sprites/world-props/looters-sack.png`) with the kit's
  entries after it in the manifest.
- **The story HUD keeps its own meter icons.** The pack drew `tear`, `mask` and `halo` as world
  props in its quieter ink, and the HUD used those keys: its three icons turned small and muted
  (a purple mask beside the red bar, a hollow ring that vanished on sand and masonry), unlike the
  pack's own previews, which show the bright HUD icons. The HUD now has keys of its own, drawn in
  code as before (`hudTear`, `hudMask`, `hudHalo`); the delivered `tear` is still the walk's
  pickup, the rhythm game's and the Book's. (Superseded 2026-12-12: the weeping that drew it is
  gone and the beat games raise the `banner` world prop, so the `tear` is the walk's pickup and the
  Book's.)
- **A regional accent only on its own kind of floor.** The pack's accents (`terrainAccent_*`:
  flowers on the lawn, plank scratches in the study, ripples on sand, drifts on snow, cracks on
  paving, the palace's inlay) were placed by the logical ground alone, so where a floor design
  paints that ground as something else they lay on the wrong thing: scratches on the study's rug
  (the script markers under it are boards), flowers on cobbles, drifts on mud, cracks on sand. Each
  floor material now has a kind of surface (`SURFACE` in `terrainArt.ts`: meadow, soil, paving,
  wood, sand, snow, rug), and a tile whose floor-design frame is of another kind than the zone's
  own material for that ground gets no accent (`terrainSurfaceFrame`'s `floorFrame`; tiles with no
  design, the apron's among them, are as the pack placed them). Found by the visual review of every
  capture against the pre-merge ones and the pack's previews, with `tests/terrainArt.test.ts`.
- **Replaced art archived**: the thirty zone atlases as they were before the gate frames were
  repainted (`art-archive/environment-gates-before-vibrant-pack/`) and Watson's four-direction
  sheets (`art-archive/directions-before-8way/`).

## The mini-games finished (2026-12-12)

The mini-games were deferred by the owner (`docs/BACKLOG.md`, Deferred 2 until today; that list
is renumbered). They are finished now.
A survey listed what was missing, each finding checked by a second reader. Then one frame shared
by every game, and four groups of games on it: the beat games (4.1, 4.3), the action games (the
boat 4.2, the ladders 5.2, the tug 7.1 and 7.7), the flying bridge (7.7) and the word games (the
letter 5.4, the rumour 6.2). Each group was made by one agent and checked by a reviewer, who fixed
what the review found. What was left for the owner to decide is at the end of this entry; it was
decided for him the next day ("The mini-games: the owner's calls decided for him").

- **The frame** (`story/minigames/miniGame.ts`, `MiniGameStep`; `tests/minigameFrame.test.ts`).
  What every game now gets from `mini()`:
  - **Presses where the finger goes down.** `Input.consumePresses()` gives where fingers went
    down, in the step they went down, and drops the taps those fingers make when they lift. The
    games read it for their beats, strokes, pulls, climbs, drops and hauls, so a touch is no
    longer judged later than a key. Menus, the dialogue and the word games still pick on the lift
    (`consumeTaps`). A press is a finger on no button, stick or gesture zone: MENU never reaches
    a game. An automation tap (`pushTap`: the autopilot, the scripts) is a press and a tap.
  - **The end held on the board.** On a result the step applies the won or lost effects at once
    (their notices show; (Superseded 2026-12-13: applied as the hold is over, "The mini-games: the owner's calls decided for him", 2), plays `star` or `empty`, and holds the board `STORY.MINI.OUTRO` (1.5 s)
    with the game's line on a `ResultBanner` (`ui/minigames/resultBanner.ts`: a plate across the
    board's middle, under the HUD's band sideways, bordered green when won and orange when lost).
    A game may place the plate itself (`MiniGame.bannerTop`, asked again when the screen turns):
    the rumour's stands under its paper, so it does not hide the whole offer, and goes back across
    the middle only where there is no room under the paper (Superseded 2026-12-13: it stands above its paper, in
    the heading's place: "The mini-games: the owner's calls decided for him", 6). Nothing plays meanwhile: no update,
    no autopilot, and what is pressed is dropped with the step. A game with no line for its result is held without a banner. A game whose `outro` is 0
    (the letter) goes on at once, with no sound. The outro counts as mini-game time in the
    playtest.
  - **Hints and objectives by input.** `MiniGame.touch` (`Input.usingTouch`) is set before every
    step, and the boards word their hints from it: where to tap, or which keys. The HUD objective
    is `objective` for touch and `keyObjective` for keys (`objectiveFor`; `keyObjective` is ''
    when the objective names no input). It is worded again when the input in use changes (a
    keyboard player touches the screen), not every frame: `setObjective` redraws the plates.
  - **Laid out again under the pause.** `Step.resize` (forwarded by `ResumeStep`): when the phone
    turns or the window changes, `StoryScene.resize` has the running game `fit` and `redraw()` at
    once, and lays its banner out again. A board under the pause no longer keeps the old layout
    until RESUME. `redraw()` draws the game as it stands and changes nothing in it; it also runs
    when the game starts (no empty first frame) and at the end of every update.
  - **Random numbers of its own.** Each game gets an `Rng` seeded by one draw of `Math.random`
    when it starts (`MiniGame.seed`; read from `start()` on, never in a constructor). What a game
    draws no longer moves the rest of the scene, or the rest of the seeded playtest.
  - **The walk's controls off** for every game: `ctx.setControls(false)` is in the step, and the
    seven copies in the games are gone.
  - **The level's music held down for the beat games** (`MiniGame.hushMusic`), re-armed every
    step for `STORY.MINI.HUSH_HOLD` (0.4 s), so it comes back that long after the game. The beat
    is the game's own click, not the track.
  - **Removed, unused.** `mini()`'s `retryOnLoss` and `onEnd` (no scene passed them) and the
    playtest's `miniRetries` count (and its flag), which nothing could raise. The beat game's
    weeping choice mode (3.3 is a lull walk): `weeping()`, `WEEPING`, `STORY.WEEPING`,
    `STORY.WEEP_HIT`, its view, its test and the `mg-weeping` captures; the `tear` sprite stays (the walk's pickup, the
    Book's). The ladders' hard mode (7.2's assault is a fight): the axe-men, the pitch,
    `SPAWN_HARD` and its `AXE_*` and `PITCH_*` values, and the `ladders-hard` capture.
    `scripts/screenshot.mjs` no longer builds a game from a string in the page (`openExtra` is
    gone): every capture reaches its game through its scene. A game that must undo something off
    its board when it ends or is torn down has `MiniGame.end(ctx)`; none needs it now.
  - **The baselines move with it**: every game but the letter ends 1.5 s later, the beat games
    start 1.4 s later (the count-in, below), and each game draws once from the scene's random
    numbers, so the playtest, save and pixel baselines change (`npm run lock -- record`).
- **The beat games** (4.1 the parade, 4.3 the rowing: `story/minigames/rhythm.ts`; the rules,
  pure, in `systems/story/rhythm.ts`; `tests/rhythm.test.ts`).
  - **One press a beat: mashing loses.** A press belongs to the beat it is nearest (a press more
    than half a beat before beat 0, in the count-in, or more than half a beat after the last beat,
    to none: it says and costs nothing). That beat's first press decides it: inside the window it
    strikes it, before the window it loses it (TOO EARLY). A press after a beat gone by unpressed
    is TOO LATE and costs nothing more: it is the nearest beat, not the next unjudged one, so a
    late player pays once. Any other press for a beat already pressed is one too many: it loses
    the next beat if that is still to come (ONE PRESS A BEAT, the `empty` sound; past the last
    beat it is TOO LATE and free). Two presses are free all the same: a **bounce**, within
    `STORY.RHYTHM.BOUNCE` (0.1 s) of the beat's first press (a finger or a key that comes down
    twice), and a **correction**, inside the window of a beat whose first press came before it.
    The beat lost to one press too many takes its own press free, so a mistake costs one beat,
    not a chain of them. Each step judges the beats that went by first, then the press. Ties are
    broken alike however the steps summed the time (the parade's half beat is 25 frames, BOUNCE
    6): a press exactly half way belongs to the earlier beat, one exactly BOUNCE after the first
    press is a bounce.
  - **How the rule came.** Mashing first lost by the nearest-beat rule alone (a press out of every
    window loses the beat it is nearest, a press on a beat already judged costs nothing); the
    final review found a mash near two presses a beat winning at SQUIRE, and a first fix charged a
    press past the window of a beat struck to the next beat. The review of that fix (2026-12-12)
    found the mash still winning: SQUIRE's window (0.245 s) is wider than a quarter beat (0.208 s
    at 72 BPM), so two presses straddling a beat both fell inside its window, the second free (a
    press every 0.4167 s struck 12 of 12); a steady tap at about three quarters of the beat
    (0.625 s: H.HH.HH.HH.H, exactly 8 of 12) won at every difficulty, KNIGHT included, with the
    first rule as with the second; and a test passed by the luck of its seed. One press a beat
    closes all three without touching the windows.
  - **What it was measured against** (the real rule, each game played from every start):
    - Steady rates in 1 ms steps, 60 starts each: the slowest rate under which none wins is 0.743
      of the beat at SQUIRE (the parade's first win at 0.619 s, the rowing's at 0.702 s), 0.824 at
      KNIGHT (0.687 s, 0.777 s) and 0.959 at CRUSADER (0.799 s, 0.901 s). Under the rules before,
      the parade at SQUIRE won from 0.41 s up (4,246 of 17,040 rate and start pairs from 0.15 s
      to 1 s, in 2 ms steps from 40 starts; 3,513 of 13,680 up to its beat, 0.833 s), and at
      KNIGHT from 0.59 s up (the review of the rule measured the KNIGHT bound again: 0.828, as
      first written, was the rowing's).
      `tests/rhythm.test.ts` sweeps every rate from 0.15 s to 0.72, 0.8 and 0.93 of the beat.
    - Gaps as uneven as a hand's (0.15-0.4, 0.3-0.5, 0.4-0.55, 0.5-0.6 and 0.15-0.6 s): no win in
      30,000 games each (100 seeds x 300), at every difficulty, on both games; the test plays 600
      a range on three seeds.
    - **Its limit, said plainly** (Superseded 2026-12-13: closed by SQUIRE's narrower window and slower
      tempo, "The mini-games: the owner's calls decided for him", 3): at SQUIRE a hand tapping steadily at about three quarters of the
      beat can win the parade: gaps of 0.55-0.7 s win about 4 games in 100, 0.6-0.66 s about 9.
      So can one tapping every beat and a half (1.22-1.27 s: about 7 in 100; 1.0-1.1 s: between
      2 and 3), which no rule about presses can see: it never presses twice for a beat, and it
      won the same under the rules before. Both need a steady rhythm of its own, on the easy
      level, and both come from SQUIRE's window being wider than a quarter beat (0.294 of it):
      a narrower SQUIRE window would close them. At KNIGHT the 0.55-0.7 s gaps win about 1 game
      in 10,000; CRUSADER and the rowing's slower beat give them nothing.
    - Players who play (3,000 games each, before and after): one press a beat off by 0.06-0.12 s
      wins and scores as before at every difficulty (within 4 games); with a bounce on three presses in ten it wins
      more (CRUSADER 2,614 to 2,737: the rule before charged a bounce past the window); a late
      player as before. What it costs: a player who presses early and presses again on the beat
      (always), when that second press misses the window too: at KNIGHT 2,769 wins to 2,741, at
      CRUSADER 1,486 to 1,370.
  - **The window.** `STORY.RHYTHM.WINDOW` stays 0.18 s (KNIGHT, the game as tuned). SQUIRE's
    `RHYTHM_WINDOW` went from 1.4 to 1.36 (0.245 s) for the nearest-beat rule, whose mash guard
    needed a beat's early zone (half a beat less the window) over 0.167 s; it stays at 1.36 (at
    1.4 the three-quarter-beat mash above wins about twice as often). (Superseded 2026-12-13: ×1.25, with the
    tempo ×0.85 at SQUIRE, "The mini-games: the owner's calls decided for him", 3.) KNIGHT and CRUSADER keep their
    windows; the beat group's first narrowing of `WINDOW` itself to 0.175 s, which moved them too,
    was reverted.
  - **The count-in.** Two clicks on beats −2 and −1, the hit frame pulsing on them. The cues come
    down a track at most `TRACK` 168 px long (shorter only on a short upright screen), so the
    first cue enters at its far end (on the longest track 0.2 s in, before the clicks).
    `START_DELAY` goes from 1.2 to 2.6 s whichever way the phone is held: at least 168 / 70 =
    2.4 s, and at least two beats of the slower game (1.875 s).
    `END_HOLD` (0.8 s) is longer than any window, so the last beat is judged before the end.
  - **A finger anywhere counts**, upright and sideways (the upright limit at h − 120 is gone),
    judged where it goes down; Space, Enter, J, X, UP, LEFT and RIGHT still count.
  - **What it shows.** The hint is TAP ON THE BEAT or SPACE ON THE BEAT, centred. The score reads
    5/12  NEED 8 and turns green at NEED. Upright (`rhythmUpright`, pure, beside `rhythmSideways`
    in `ui/minigames/sideways.ts`) the status, the score and the hint sit under the hit frame, off
    the track and past the furthest an unjudged cue goes, and the title over the track's far end:
    tested at eight upright sizes, two of them under `DISPLAY.MIN_WIDTH` (180 x 291 and
    187 x 302: where half the usable width passes `DISPLAY.MAX_WIDTH`, `computeViewport` takes a
    third; (Superseded 2026-12-13: no view is under 192 wide where the screen has the room, "The mini-games: the owner's calls decided for him", 1). The parade's miss line is RIGHTED BY A
    SAILOR (THE SAILOR SETS HIM RIGHT did not fit one line of the box at 192 px, and SET RIGHT BY
    A SAILOR wrapped under 188 px). Each beat struck raises a `banner`
    beside the track: it falls `BANNER.FALL` 20 px/s, stops above the box (above the track
    sideways) and fades over `BANNER.LIFE` 1 s (the banners used to fall for the rest of the game,
    over the box, the track and the labels). The review found the banners
    drawn 25 px too high (the sprite kept its texture's anchor at its foot), inside the HUD band
    sideways: fixed, with a test over every frame of a game at five sizes.
  - **Its ends**: the parade THE BANNERS RISE AS ONE or THE FLEET SAILS ALL THE SAME; the rowing IN
    STROKE, INTO THE HARBOUR or INTO THE HARBOUR, OUT OF TIME. The parade's marvel still comes
    either way.
  - **Numbers in config**: `STORY.ROWING` (12 beats, 64 BPM, 8 needed: the parade's values less
    8 BPM, as before), `RHYTHM.END_HOLD`, `FEEDBACK`, `FEEDBACK_SHORT`, `BANNER`,
    `PILOT.RHYTHM_SIGMA` and `RHYTHM_SIGMA_UNSKILLED`, values and arithmetic unchanged. The
    autopilot's draw per beat for the weeping's side is gone.
- **The action games** (`story/minigames/action.ts`, the glue; the rules, pure, in
  `systems/story/ladders.ts`, `tug.ts` and `boat.ts`; the hints in `ui/minigames/actionHints.ts`;
  `tests/actionGames.test.ts`, `actionGamesInput.test.ts`).
  - **One press, read once.** Each step reads one `consumeAny(['action', 'pee', 'confirm', 'up'])`
    and the presses: Space and UP in the same step climb, row or pull once (the ladders climbed
    twice), and UP now rows and pulls too.
  - **Hints by input.** The ladders upright, in two lines broken between the instructions (the
    pixel font used to wrap them mid-instruction): n/16 TAP MIDDLE: CLIMB over SIDES: LADDER, or
    n/16 UP / SPACE: CLIMB over < >: LADDER; where 16/16 does not fit before the first (under
    200 px wide) the count ends the second line instead, for the whole climb
    (`laddersInfo`, tested at every width from 180 to 270 px). Sideways the middle zone reads
    CLIMB n/16 or UP: CLIMB n/16. The
    boat: TAP SLOWLY TO ROW or SPACE, SLOWLY, TO ROW (sideways, ...: ONE STROKE AT A TIME). The
    tug's caption is level data for each input (`TugOptions.label`): ROW! (TAP) or ROW! (SPACE) in
    7.1, MASH TO HOLD HIM BACK! or SPACE! HOLD HIM BACK! in 7.7. Each line is checked against the
    narrowest view it is drawn on.
  - **The ladders count in rungs.** What falls lives in rungs, not screen px: `STONE_SPEED`
    8.6 rungs/s (the old 190 px/s at 22 px a rung, rounded: 189 px/s now), `FALL_FROM` 10 rungs
    over him and at least `CLEAR` 1 over the board's top, a hit within `HIT_REACH` of
    `HIT_ABOVE`. A stone takes as long to reach him held sideways as upright (on a phone up to
    about 455 px tall; at 216 x 464 it starts a quarter of a rung higher, on a taller one higher
    still, below), and turning the phone mid-climb moves nothing. Upright, on the lowest rungs,
    before the wall starts to scroll (0 to 3 at 216 x 400, 0 to 5 at 216 x 480), the board's top
    is more than `FALL_FROM` over him and a stone starts there: 3.4 rungs (0.4 s) higher at
    216 x 400, 7 (0.8 s) at 216 x 480, 14.4 (1.7 s) at 270 x 643, the tall view's own surplus
    included (the final review found the test comparing the two layouts with themselves; it now
    compares them). The game and the view share one geometry (`laddersUpright`, `laddersSideways`
    and their helpers in `ui/minigames/sideways.ts`). (Superseded 2026-12-13: the upright surplus is gone: no
    board shows more than `LADDER_ROOM`, 9 rungs, over him, "The mini-games: the owner's calls decided for him", 4.) A climb lifts him a whole rung in one step,
    more than a stone's reach, so a hit is checked over the whole step (the stone's offset before
    and after): he never climbs through a stone (found by the review, tested).
  - **A hit drops him `SLIDE_RUNGS` (4) whole rungs**, drawn as a slide over `SLIDE_TIME`, so he
    always lands on a rung (he used to hang between rungs for the rest of the climb, and won from
    what read 15/16). The first stone (`FIRST_SPAWN` 1 s) is scaled by `DIFFICULTY.LADDERS_SPAWN`,
    as the later ones were.
  - **Upright, the stones' band and their warnings sit just under the HUD**: under its lowest
    line, or under the meters' column where that ends lower (`SIDEWAYS_HUD.METERS_BOTTOM`: at
    216 px wide the objective ends above the third meter, which the right ladder's warning
    touched). A warning blinks while its stone waits or is still under the band, so a threat shows
    as long upright as sideways. On a short upright screen (a 4:3 tablet) fewer rungs are kept
    under him, down to none: a partial fix, with no layout of its own for a tablet. (Superseded 2026-12-13: he
    stands at min(h - 70, the band's foot + 198 px), `LADDER_KEEP` is gone, "The mini-games: the owner's calls decided for him", 4.)
  - **5.2's text is level data** (`LaddersOptions`): CLIMB THE LADDER, AVOID THE STONES (no
    REHEARSAL: there is no later assault) and UP AND OVER! when won.
  - **The boat (4.2) has a scene of its own** (`hidesStage`). `ui/minigames/boatView.ts` draws a
    dusk sky, the fleet, the sea and the horse transport's hull, and the delivered skiff
    (`golden-horn-skiff.png`, a drawn one if it is missing) with hay and a cask, closing on the
    hull as the strokes add up and riding lower as water comes in. Zampanò rows; the mate
    (`BoatOptions.mate`: Watson, dressed as on the stage by `ctx.dress`) bails after a swamp. The
    rocking of a stage actor (`bob`) is gone, and with it the offset it left on Watson for the
    rest of 4.2. The distance bar's frame is yellow when a stroke would count (`boatReady`) and
    dim while it is too soon. The notices say what happened: TOO FAST: WATER IN THE BOAT (it said
    TOO HARD) and SWAMPED! HALF THE WAY LOST (it said BAIL OUT AND TRY AGAIN, with no way to
    bail). While strokes do not count (`SWAMP_TIME` 1.2 s) the caption says BAILING OUT... and the
    water drains, and a click says when they count again; past three quarters it says ALMOST
    ALONGSIDE...; won, the banner reads ALONGSIDE!. The swamp no longer shakes the camera of the
    hidden stage.
    Upright the captions are one short line at 192 px, and each bar has its own name.
  - **The tug** (7.1 rowing the prince, 7.7 Aleaume's foot) takes its text as level data
    (`TugOptions`, required: the objective, a label for each input, the lost line, the friend),
    so 7.7's no longer lives in the engine. Its painted layers are drawn at a uniform half scale
    (the art is twice the logical resolution), anchored on the right with the breach's hole where
    the game puts it; the rest of the width is filled with a plain run cut from the art (breach
    from x 58, 142 wide; the golden horn from x 13, 122 wide), laid again on a resize. The golden
    horn sits on its own waterline. Sideways the caption at the breach (7.7) is above the art; in
    7.1, whose friend is a 120 px man (the prince), it stays under the board's middle line, as
    upright. Its ends: THE SHOUTS SEND THE BOAT BACK (7.1), HE WRIGGLES FREE (7.7); it is still
    meant to be lost.
  - **Every board shows the dog played**, in his dream costume (`ctx.costume(dreamSkin())`, so
    `?as=` too): the tug was always Zampanò, and the ladders' skin argument is gone.
  - **Numbers in config**, values and arithmetic unchanged apart from the rungs:
    `LADDERS.FIRST_SPAWN`, `SPAWN_LO`, `SPAWN_SPAN`, `FALL_FROM`, `CLEAR`, `HIT_ABOVE`, `HIT_REACH`
    and `SLIDE_RUNGS` (in place of `SLIDE_RATE`); `TUG.MIN`; `BOAT.SWAMP_LOSS` and `SWAMP_TIME`;
    the autopilot's `LADDER_PACE`, `LADDER_MOVE`, `BOAT_PACE`, `BOAT_EAGER` and their companions
    in `STORY.PILOT`.
- **The flying bridge** (7.7: `story/minigames/bridge.ts`; the rules in
  `systems/story/flyingBridge.ts`; `tests/bridgeGame.test.ts`, `bridgeScreen.test.ts`,
  `flyingBridge.test.ts`).
  - **The drop and the hauls are judged where the finger goes down**, as the keys are. Judged on
    the lift, a touch player dropped late, and the end crosses an opening fast enough for that to
    miss a bite. The drop keys are read in one call, so UP pressed with Space is not left queued.
  - **Before the drop the ropes do nothing**: the arrows and the side presses are read and
    dropped, with no click (they played the haul's click for nothing).
  - **The bar names the input** (`bridgeBarLabels`, pure). By keyboard before the drop the sides
    are empty (their keys do not drop) and the middle reads SPACE n/6, or SPACE alone where the
    count does not fit (192 px wide). By touch: DROP, DROP n/6, DROP (one space now). Held, both:
    < HAUL, OVER n/6, HAUL >. Every label is checked against its zone at every upright and
    sideways size.
  - **Upright, the tower stands under the notices**: `openY` = max(0.33 h, 149) (`bridgeUpright`),
    so Mourtzouphlos's hillock and tents stand under a first notice of two lines. Only views under
    about 452 px tall change. His shout keeps under the notices showing (`StoryScene.noticesBottom`,
    read every step; `UPRIGHT_NOTICE_TOP` 84 is exported by `ui/hud/noticeStack.ts`).
  - **Sideways, the tower is 13 px lower** (`storeyTop` = `SIDEWAYS_TOP` + 21), so the tents'
    finials and his head stay under the HUD's band; the test said so but checked only the
    battlements. Trade-off: at 430 × 200 the swell lifts the end 17 px instead of 30. The yellow
    frame (the end against the tower) is the cue that matters.
  - **The shout stands over the hillock while there is room**, else beside it on the left, clear
    of his tents and his face (`bridgeShoutX`). Found by the review: pushed under the band or the
    notices, it printed over his face.
  - **The sky is centred on the tower**, its edges kept outside the view: upright, the painted
    towns no longer peek in at the left edge. The image itself is unchanged. (Superseded 2026-12-13: it is
    reduced by area to the size it is drawn at, the same framing, "The mini-games: the owner's calls decided for him", 5.)
  - **Zampanò plays his idle**, and turns NW or NE toward the rope he hauled for `HAUL_LEAN`
    0.25 s, from his own eight directions. Whoever is played stands at the ropes (`ctx.costume`).
    With `?as=bagnaskiz` that is `bagnaskizEmperor`, the sprite Mourtzouphlos is drawn with: two
    emperors (left to the owner, below; (Superseded 2026-12-13: Mourtzouphlos then wears the crowned `king`,
    "The mini-games: the owner's calls decided for him", 5).
  - **Its end**: THE BRIDGE HOLDS, held 1.5 s by the frame, then the card THE TOWER IS TAKEN. The
    board used to vanish in the step the last man went over.
  - **Numbers in config**, same values and arithmetic: `BRIDGE.FIRST_GUST`, `GUST_JITTER` (the
    gust's 0.8 + 0.4 × a draw is now 1 − J / 2 + J × a draw, the same number), `NEEDLE_MAX` 1.2
    (the needle was documented as −1..1 and clamped to ±1.2; the view reads it now), and the
    autopilot's `BRIDGE_*` in `STORY.PILOT`. `HAUL_LEAN` is new (the screen only).
    `config/difficulty.ts` names `bridge.ts` among its readers, and `tests/combat.test.ts` checks
    `BRIDGE_WINDOW` at every level (row added to the difficulty table above).
  - `npm run smoke -- keys` stops pressing once the bridge is won, during its outro.
- **The word games** (the letter 5.4 and the rumour 6.2: `story/minigames/words.ts`; the rules,
  pure, in `systems/story/letter.ts` and `rumour.ts`; the upright layouts in
  `ui/minigames/wordsLayout.ts`; `tests/wordGames.test.ts`, `wordRules.test.ts`,
  `minigamesSideways.test.ts`).
  - **Taps by the menus' rule.** `ButtonPicker` (exported now, with `KeyCursor`) picks with
    `tapHit`: `INPUT.TAP_MARGIN` round each button, the nearer of two. The 4 px gaps between the
    letter's rows and the 6 px between the rumour's columns sideways are no longer dead.
  - **A key never picks a button not seen lit.** With no highlight shown, a confirm key only
    lights the default button: READ IT ALOUD AND SEND IT, then HEAR THE ANSWER OUT (in the rumour,
    the highlight where it is). Taps and confirm keys are also dropped for `STORY.CHOICE_GUARD`
    (0.25 s) after the game starts and after each change of phase (sent, written again), as a
    question drops them; the arrows stay live. Dropping taps too was the implementer's addition,
    kept by the review: a double tap on SEND or WRITE IT AGAIN could land its second half on the
    next phase's buttons, which now sit just under the paper. The autopilot taps the word, then
    SEND and HEAR THE ANSWER OUT, and waits out the guard.
  - **The letter's words step both ways.** On a lit word, < and > step it back and on; UP and DOWN
    move between the buttons. A tap on a word's left third steps it back, anywhere else on.
    Upright the arrows go down a column; sideways the rumour's follow its two-column grid
    (`gridStep`), as the dialogue's choices do (`KeyCursor.move` takes the step).
  - **Any upright screen** (`letterUpright`, `rumourUpright`, pure). The letter keeps its old
    places where there is room (at 200 × 430, the harness's view, `story-5.4` keeps its geometry;
    its HUD objective is now the keyboard's, since the harness never touches the screen). On a
    short screen the buttons come up under the text, closing the gaps if they must, so READ IT
    ALOUD AND SEND IT ends at least 4 px above the bottom. The answer from Rome is shown on the
    paper in place of the letter, in red ink, left aligned (it was dark red on the near-black table,
    justified), with its two buttons 8 px under it; sideways it has its own paper in the right-hand
    column. The rumour's paper is as tall as its notes (`lineGap` 2 both ways), with the pieces
    under it 4 px apart, or 2 on a short screen. Before, the letter's answer buttons and the
    rumour's last pieces could be below a short screen (an upright iPad, a desktop window), and a
    touch player could not finish 5.4 or 6.2. Tested at eight upright sizes down to 183 × 300,
    every wording of the letter and every placement of the rumour, by keys and by touch.
    Sideways the letter's split is 42% of the width but never under 152 px, so its paper is at
    least 140 px (`letterSideways`), its margins under 8 px where it is that narrow: at 341 × 211
    (a 4:3 tablet) the letter's longest word, MISUNDERSTANDING. (136 px, one word the font cannot
    break), ran 13 px out of the paper, 21 px past its line (found by the final review; every
    wording is now checked against the text's width at every sideways size). On a 16:10 tablet
    (320 × 198, the smallest sideways view the game is tested at) that floor left the column too
    narrow for the answer and its buttons: HEAR THE ANSWER OUT ended off the screen, so 5.4 could
    not be finished by touch there (found by the review of the fix). There the answer and its two
    buttons go across the table in the letter's place, as upright, wherever the last button would
    end off the screen; the rumour's last piece, alone under the five notes, takes the whole width
    in one line wherever its column would end off the screen (it wrapped to two there, 2 px off
    the screen). Only a piece no other can join: the first take of that rule widened every lone
    piece, at every size, and the first or a kept-up-with piece then jumped to its column under
    the finger as the next arrived, a tap on its right half picking the newcomer (found by the
    review of the fix). The mini-games' sideways tests now cover 320 × 198 too (the boat's hull
    shows 60 px there, the flying bridge's end starts a pixel lower: each failed a check by a
    pixel or two).
  - **A wrong rumour pick shows inside the game**: the piece blinks red, and GARBLED: THAT CAME
    LATER replaces the heading for `STORY.RUMOUR.MISTAKE` (1.2 s). It was a notice, which upright
    printed over the paper and could outlive the game, over the next card.
  - **Objectives by input.** The letter: ASSEMBLE THE BARONS' ACCOUNT (TAP A WORD TO CHANGE IT),
    or (< > CHANGE A WORD) by keys, never more HUD lines than the touch wording (tested at upright
    and sideways widths). The rumour's objective names no input; its empty paper says TAP THE
    PIECES IN THE ORDER THEY HAPPENED... or, by keys, ARROWS, SPACE: IN THE ORDER THEY HAPPENED...
    That is the review's shorter line: the first keys wording took one line more than the touch
    one under 184 px wide, and pushed the sixth piece off the screen.
  - **Its end.** The rumour's last frame was never drawn: it now holds its six-line paper, with
    THE WHOLE OFFER, IN ORDER on a banner under it (`RumourGame.bannerTop`; across the middle, over
    the paper, only where the screen has no room under it). The letter has no outro (the notice
    after it says what he wrote). (Superseded 2026-12-13: the rumour's end is THE WHOLE OFFER or IN ORDER, AT
    LAST on one line above the paper, and the notice after the letter names how the whole of it
    reads, "The mini-games: the owner's calls decided for him", 6.)
  - **One base for both games** (`WordGame`), keeping the names the scripts read: `buttons`,
    `picker.cursor`, `picks`, `placed`. The rumour's order is shuffled in `start()` from the
    game's own seeded numbers (it was five draws of `Math.random` in the constructor).
  - **The autopilot names the debt under `--choice last`** (the second word stepped once, to OUR
    DEBT TO VENICE), so a playtest can reach the 'named' letter; `first` and `random` still plead
    necessity. (Superseded 2026-12-13: one letter per choice, `first` the honest one, `named`, "The mini-games: the owner's calls decided for him", 6.) Its timings are `STORY.PILOT.LETTER_EVERY`, `RUMOUR_READ` and `RUMOUR_RIGHT` with
    their skill parts (values unchanged).
- **Owner calls** (open when this entry was written; all decided for the owner on 2026-12-13, in
  "The mini-games: the owner's calls decided for him", whose subsection is named after each; the ids are the survey's):
  - Which games can be lost, and whether a lost game offers a retry (MG-07). Decided: 2 (the beat
    games offer TRY AGAIN / GO ON; the others as before).
  - Whether 5.2's ladders (16 rungs, about 2 s at the fastest climb) should be a longer climb.
    Decided: 4 (99 rungs).
  - The rewards of the games that cannot be lost, which every player gets. Decided: 2 (a rough
    win pays less), with each game's measure in 2 (the boat), 4 (the ladders), 5 (the bridge) and
    6 (the rumour; the letter pays by how it reads).
  - The word games' fail states and difficulty, and what the letter's words mean (W12, W13).
    Decided: 6.
  - A penalty for mashing the bridge's drop (B2). Decided: 5.
  - The bridge's sky at the game's pixel scale (A1). Decided: 5.
  - The beat games and the level's music: a hymn cue, the beat synced to the track (MG-08, M1).
    Decided: 3 (each game plays its own music on its own beats).
  - Painted art for the beat games' and the boat's boards (MG-09). Decided: 1 (the upright
    transport's layout fixed; the art specified in `ASSETS.md`, waiting for the owner's Pixel Lab
    pass).
  - Zampanò's poses in the games (O1, X5). Decided: 3 (the beat games' figure) and 1 (the other
    poses specified in `ASSETS.md`, waiting for the art).
  - Whether a game's objective is cleared when it ends (W11). Decided: 2 (it is).
  - What the reviews left as it is, each decided: at SQUIRE a steady tap at about three quarters
    of the beat can win the parade (3); two emperors with `?story=7.7&as=bagnaskiz` (5); the
    ladders' longer fall on tall upright phones (4); `coin` and `star` in one step on the bridge's
    last man (5); the rumour's banner over its paper where a short upright screen has no room
    under it (6); views under 192 px wide upright (180 to 191 at MAX_ASPECT; 135 to 191 for a
    window 437 to 617 px tall at a pixel ratio of 1) and under 198 px tall sideways (1); a notice
    left from the step before a beat game over its title on the shortest phones (3).

## The mini-games: the owner's calls decided for him (2026-12-13)

The owner, on the calls left open at the end of "The mini-games finished": "fix what left in
mini-games. decide you for me". Each call was designed by one agent, the designs were checked
together by a critic, and they were made in the order below; each subsection says what was decided,
what changed and what was measured. The old list of calls, at the end of "The mini-games finished",
names the subsection that decides each; what is still open (the art, and a few notes) is in
`docs/BACKLOG.md` ("Mini-games: the owner's calls").

### 1. Small screens and the boat

The calls: views under 192 px wide upright and under 198 px tall sideways (the reviews' last
bullet), and the boat's board upright, where the horse transport was a 30-px sliver with its door
cut (MG-09's layout part). The painted art itself (MG-09) and Zampanò's poses (O1, X5; his figure
on the beat games' board, drawn from his own sheet, is subsection 3's) are not made: no art was
delivered, and the boards stay drawn in code until each file arrives.

- **The view keeps to the sizes the layouts are made for** (`core/app/display.ts`
  `computeViewport`, the portrait rules now in `portraitView`; `tests/core.test.ts`). Upright it
  never gives a view narrower than `DISPLAY.MIN_WIDTH` (192) where the usable area is at least 192
  device px wide; held sideways it never gives one shorter than the new
  `DISPLAY.SIDEWAYS_MIN_HEIGHT` (198) where the screen's usable short side is at least 198. Where no
  integer scale puts the width between the floor and `MAX_WIDTH` (270), the view takes one scale
  less, is exactly 270 wide, and the rest is black bars, as a wide desktop window already had. That
  happens only for a usable width of 271-383 device px (135-191 at 2x before, 270 at 1x now) or
  542-575 (180-191 at 3x before, 270 at 2x now). Sideways, with the 198 floor, the short sides
  271-395 and 542-593 become 270 tall (at 1x and 2x), 768-791 drop to 3x (256-263 tall, 192-197
  at 4x before) and 972-989 to 4x (243-247 tall, 194-197 at 5x before). Over every width from 1 to
  3000 device px nothing else changes.
  - **What changes**: a 320 x 640 phone at a pixel ratio of 1.75 (186 x 373 at 3x before, 270 x 560
    at 2x now); old phones at a pixel ratio of 1 (320 x 480: 148 x 240 at 2x to 270 x 480 at 1x;
    320 x 568: 160 x 284 to 270 x 568) and windows 271-383 px wide; sideways, an old 384-px Android
    at 1.5 (320 x 192 to 480 x 270) and a Nexus 7 of 2013 (318 x 197 to 424 x 262). Desktop
    browser windows too: an inner height of 438-619 px (1280 x 600 or 1024 x 600: 186 x 300 at 2x
    to 270 x 600 at 1x) and of 875-929 px, or 700-743 at 125 % zoom (1920 x 900: 186 x 300 at 3x
    to 270 x 450 at 2x).
  - **What does not change**: the usual iPhones, Pixels, Galaxies, iPads, Fire tablets and 16:10
    tablets at 1.5 (29 devices measured, only the five above change); 1280 x 720 and 1366 x 768
    desktop windows; and every size a check runs at: the harness's 400 x 860 at a pixel ratio of 1
    and the screenshots' at 2 (200 x 430), sideways 860 x 400 at 2 (430 x 200), 1024 x 768 at 2
    (341 x 211), a Pixel 7 sideways (480 x 216). So the playtest, the saves and the pixel locks
    should come out as they were.
  - **The cost**: where the scale drops by one (the few phones above), the game and its touch
    controls are a third smaller on the glass (the joystick's 22-px radius goes from about 38 to 25
    CSS px on the 320 x 640 phone at 1.75); on those desktop windows the 8-px font is 8 CSS px.
    The alternative kept views of 135-191 x 218-309 upright, under the tested range both ways.
  - **Why in the viewport, not in the games.** The views of 135-191 px wide were also under 310
    tall and failed the mini-games' own checks (the boat's caption, the bridge's < HAUL, its
    tower, the ladders' zones, the rumour). Sideways the floor is 198, not 192, because every
    sideways layout in the game is built and tested down to 320 x 198 (a 16:10 tablet): at 192-197
    tall 20 checks failed, 4 in the mini-games (the rumour's pieces 2 px off the bottom, the
    bridge's trough under his head line, the ladders' UP: CLIMB 16/16, the boat's WATER IN THE BOAT)
    and 16 elsewhere (the walk's thumbs, the attack banner, Level End, the story card, the notices,
    the glossary). The 198 floor fixes them all without touching a layout. At the views the new
    rule gives (upright up to 270 x 643; sideways 424 x 262, 480 x 270, 512 x 256, 527 x 263,
    560 x 270, 642 x 270) the mini-game checks pass (186 measured), and so do the other sideways
    suites at 270 tall (248 of 249 checks; the one left is `tests/storyCardLayout.test.ts`'s own
    premise that the card runs over pages, which at 480 x 270 it rightly does not, so no 270-tall
    size was added there).
  - **This supersedes** the Green Zone edition's "DISPLAY.MIN_WIDTH is not a floor (down to
    135 px)" ("A Green Zone test edition"): the short tag, TEST: GREEN ZONE, now shows only on a
    window under 192 px wide, and `npm run smoke:greenzone` checks it on a page 160 x 568 at a
    pixel ratio of 1 (it was 320 x 568, which now gives 270). Windows under 192 x 310 device px
    upright, or with a short side under 198 sideways, still give smaller views; nothing is made
    to fit there (the boat's keyboard caption wraps under 184 px wide, < HAUL overflows its zone
    under about 186).
- **The boat upright** (`ui/minigames/sideways.ts` `boatUpright`, `BOAT_DOOR`, `BOAT_ROPE_X`;
  `ui/minigames/boatView.ts` `drawHull`). The transport's end takes 52 px of the screen at 192
  wide, 64 from 204 up (as sideways: `min(64, w - 140)`). Its door (20 px in from the hull's end,
  22 wide) is whole, with 10 to 22 px of hull past it, and the skiff ties up at the rope (12 px in):
  its bow ends over the hull's end, which is drawn behind it, so the run from its start is at least
  56 px. The vertical layout is as it was; the transport's posts stay under the HUD's title and
  4.2's objective at every upright size (84 against 76 at 192 x 310, 147 against 46 at 270 x 436).
  Sideways nothing changes (the skiff still stops 2 px short of the hull). Per upright size, hull
  on screen / door / hull past it / the run (before: 30 px of hull, 10 of the door's 22 px shown):

  | View | Hull | Door x | Past the door | Run (before) |
  |---|---|---|---|---|
  | 192 x 310 | 52 | 160-182 | 10 | 56 (64) |
  | 194 x 313 | 54 | 160-182 | 12 | 56 |
  | 198 x 320 | 58 | 160-182 | 16 | 56 |
  | 200 x 323, 200 x 430 | 60 | 160-182 | 18 | 56 (72) |
  | 211 x 341 | 64 | 167-189 | 22 | 63 (83) |
  | 216 x 348 to 216 x 480 | 64 | 172-194 | 22 | 68 (88) |
  | 234 x 506 | 64 | 190-212 | 22 | 86 (106) |
  | 270 x 436, 270 x 643 | 64 | 226-248 | 22 | 122 (142) |

  The upright boat capture of `npm run screens` (`boat`) changes; it is not locked.
- **The painted art for the boards and the poses** (MG-09, O1, X5) is specified for the owner's
  Pixel Lab pass in ASSETS.md ("Wanted: the mini-games' painted art"): file names, sizes, frames,
  anchors, palettes and where each plugs in. Nothing is wired yet; a missing file keeps today's
  drawing.
- **A flaky test fixed** (`tests/minigamesSideways.test.ts`, "a piece waiting alone keeps its
  place"). It failed about once in 30 runs. The cause was the test's bookkeeping, not the game: a
  piece already waiting when the loop starts, and tapped on its first pass, was never counted as
  arrived, so with five placed the last piece (rightly given the full width) was taken for a lone
  piece with more to come. The test now counts the pieces already waiting, and runs seeded
  (`game.seed`, seeds 1, 2, 3 and 55433) so the arrival orders are the same every run. With the
  old bookkeeping seeds 2 and 55433 fail at 320 x 198; with the new one none do. The sideways
  suites now also run at 480 x 270 and 642 x 270, and the upright ones at 270 x 437 (and the boat's
  at 234 x 506 and 270 x 643); the letter's sideways test lets the game decide whether its answer
  goes across the table.

### 2. Losing, retrying, rewards, the objective

The calls: which games can be lost and whether a lost one can be played again (MG-07), what the
games that cannot be lost pay (the rewards), and whether a game's objective stays on the HUD after
it (W11).

- **Which games can be lost: as before.** History decides the boat (4.2), the ladders (5.2), the
  letter (5.4), the rumour (6.2) and the flying bridge (7.7): the skiff gets alongside, Zara is
  climbed, the letter goes, the offer is pieced together, the tower is taken. They still cannot be
  lost. The two tugs (7.1, 7.7) are still lost by design (the shouts send the boat back; Aleaume
  wriggles free). Only the beat games (4.1 the parade, 4.3 the rowing) are won or lost by the
  player, and they now offer a retry.
- **The beat games, lost: TRY AGAIN or GO ON** (`MiniGame.retry`, set by `RhythmGame`;
  `story/minigames/retryChoice.ts`, `ui/minigames/retryView.ts`, the layout
  `ui/minigames/sideways.ts` `retryLayout`). The lost banner stands alone on the board for
  `STORY.MINI.RETRY_DELAY` (1.7 s), dropping every press, tap and key; then two buttons show under
  it, TRY AGAIN (yellow) and GO ON (cyan), one over the other upright, side by side sideways (112 px
  wide at most, 16 tall, 6 px under the plate, never under the HUD's band). TRY AGAIN builds a fresh
  game from the scene's factory and plays it from its count-in (one more draw of `Math.random`: the
  new game's seed); GO ON lets the scene go on with the lost result exactly as before (4.1:
  THE FLEET SAILS ALL THE SAME, Sentiment +2; 4.3: Sentiment +1). As many tries as the player likes;
  GO ON is always there. Nothing is applied before GO ON, so a lost game's reward is never added
  twice. The playtest's Mini-games column shows every attempt (`Rhythm:lost Rhythm:won`).
  - **Taps and keys** go through the word games' `ButtonPicker` (moved from `words.ts` to
    `story/minigames/buttonPicker.ts`, which `words.ts` re-exports: the frame could not import it
    from `words.ts`, whose word games extend `MiniGame`, without an import cycle). A tap picks the
    button under it (`tapHit`, `INPUT.TAP_MARGIN`); with nothing lit, the first Space / Enter / J /
    X only lights TRY AGAIN; an arrow shows the highlight, the next one moves it to the other
    button; a confirm picks the lit one. Escape, Back and MENU open the pause as anywhere in a
    scene.
  - **A finger down before the buttons show picks nothing.** Dropping the taps during the delay was
    not enough: a finger put down in the delay and lifted after it still made a tap
    (`PointerDevice` reports the lift, and `forgetTap` only forgets the double tap). The choice now
    takes taps only once a finger has gone down after the buttons showed (`Input.peekPresses`, new);
    the autopilot's tap is a press and a tap in the same step, so it counts at once.
  - **The arithmetic** (a player still tapping on the beat after the last one): the game ends
    `RHYTHM.END_HOLD` 0.8 s after its last beat, so the buttons take a pick 2.5 s after it; the
    first tap that can reach one is the third after the last beat (at KNIGHT the parade's at
    2.50 s, the rowing's at 2.81 s; at SQUIRE's slower tempo, "3. The beat games", 2.94 and
    3.31 s). Every second tap is dropped: at KNIGHT 1.67 and 1.875 s, at SQUIRE 1.96 and 2.21 s,
    the last more than its window (0.225 s) before the buttons show. TRY AGAIN is first and is the
    harmless one; a GO ON picked by mistake is undone by RESTART SCENE. (The delay was 1.2 s as
    first written, the buttons live 2.0 s after the last beat; the review raised it to 1.7 s,
    because SQUIRE's rowing's second tap, at 2.21 s, could still reach them.)
  - **The autopilot** tries again once, then goes on (`STORY.PILOT.MINI_RETRIES` 1: the second loss
    of the same game gets GO ON, so it never loops), tapping the button's middle
    `STORY.PILOT.RETRY_READ` (0.5 s) after the buttons show; it draws nothing from its own random
    numbers for it. How often it loses, per game, 2000 games a cell (the beat rules and
    `RhythmGame.pilot`'s plan emulated exactly; checked again with the real `RhythmGame` and
    `Autopilot`, 600 seeds a cell: within 1.5 points of every cell), win %:

    | Game, difficulty | skill 1 | 0.7 | 0.5 | 0.4 | 0.3 | 0.2 | 0 |
    |---|---|---|---|---|---|---|---|
    | Parade, KNIGHT | 100 | 100 | 100 | 99.9 | 99.2 | 97.5 | 86.9 |
    | Parade, CRUSADER | 100 | 100 | 97.4 | 91.6 | 81.5 | 69.2 | 45.1 |
    | Rowing, KNIGHT | 100 | 100 | 100 | 100 | 99.6 | 98.4 | 89.9 |
    | Rowing, CRUSADER | 100 | 100 | 97.9 | 92.8 | 83.1 | 71.0 | 47.1 |

    So the lock runs (skill 0.7) never take the retry; a run at `--difficulty crusader --skill 0`
    loses at least one of the two in about 79 % of seeds. A retry adds the game again (the parade
    lasts 12.57 s from its start to its result, the rowing 13.72 s) and about 2.2 s of choice, all
    counted as mini-game time: a level's action time only grows. The path is covered by
    `tests/minigameFrame.test.ts` (keys, taps, the delay, the finger already down, unlimited tries,
    the autopilot's once-then-go-on) and by `npm run smoke -- keys`, which loses the parade twice
    from the keyboard, tries again and goes on.
- **A game that cannot be lost pays according to how it was played** (`systems/story/miniGrade.ts`,
  pure: `miniGrade`, `miniReward`, `retryPick`). Such a game reports `tally()`: its mistakes, its
  clean count (`STORY.<GAME>.CLEAN`) and a line of at most 18 letters saying what went wrong (one
  line of the banner at 180 px: `bannerTextWidth(180)` / 8). More mistakes than the clean count is
  a rough win, which earns `mini()`'s `rough`: half of `won`, rounded up, never nothing (level data
  in the chapters; `tests/campaign.test.ts` checks every such game has it, and that it is exactly
  4.2, 5.2, 6.2 and 7.7). A game with no tally is always clean. The playtest's Mini-games column
  reads `Boat:won(rough)` for one (`scripts/story-smoke.mjs` now takes any entry that starts with
  `<Class>:won` as won).

  | Game | Clean (the reward as before) | Rough |
  |---|---|---|
  | The boat, 4.2 | Sentiment +4 | Sentiment +2 |
  | The ladders, 5.2 | Supervillained +4 | Supervillained +2 |
  | The rumour, 6.2 | Supervillained +3 | Supervillained +2 |
  | The flying bridge, 7.7 | Supervillained +3 | Supervillained +2 |

  The ladders', the bridge's and the rumour's counts are in their own subsections: the stones taken
  (4), the misses and tears (5), the slips (6). The letter (5.4) is not graded: it pays by the tone
  of what was read aloud ("6. The word games"). A rough player still finishes the game and
  reaches the same scene; the worst case costs 4 Supervillained (enough for one more
  trial at most in 7.9's hold) and 2 Sentiment. In the lock runs, with every one of the four played
  roughly, 'first' would read Supervillained 42 at 5.2, 52 at 6.2, 79 at 7.7 and 94 at 7.8 (44, 55,
  83 and 98 today): still 90 or more, so 7.9 holds nobody; 'random' 82 at 7.7 (86), still over 90
  at 7.8. A player who would reach 7.9 at exactly 90 reaches it at 86 and plays one hold trial (+10).
  The boat's 2 Sentiment locks no costed choice in either run. Which ending is never touched (7.8's
  oath decides it).
  - **The rough end's banner** (`ui/minigames/resultBanner.ts`, `bannerBlock`): a yellow frame
    (green won, orange lost) and, under the won line in yellow, what went wrong and
    `A SMALLER REWARD` (`ROUGH_NOTE`): 8 + 3 + 18 px of text, a plate of 41 px. A game may word its
    rough end itself (`ending.rough`): then that line stands alone on the yellow plate, with no
    sub-lines (meant for the rumour, whose plate stands above its paper with no room for three
    lines: "6. The word games"). There is no rough notice for a game with no end banner: none of the
    graded games lacks one.
- **The boat's measure: swamps** (`BoatState.swamps`, `BoatGame.tally`, `boatRoughLine`;
  `STORY.BOAT.CLEAN` 0, the same at every difficulty, which already scales the splash). A crossing
  that swamped is rough: SWAMPED ONCE / SWAMPED TWICE / SWAMPED n TIMES, A SMALLER REWARD,
  Sentiment +2. It is what the objective already asks (EASE THE SKIFF ALONGSIDE THE TRANSPORT
  WITHOUT SWAMPING IT). Measured on the pure rules at KNIGHT, 2000 crossings a row, by the gaps
  between presses:

  | Press gaps (s) | Clean (no swamp) | Swamps (mean) | Splashes (mean) | Time |
  |---|---|---|---|---|
  | steady 0.45 | 100 % | 0 | 0 | 4.2 s |
  | steady 0.60 | 100 % | 0 | 0 | 5.5 s |
  | uneven 0.4-0.8 | 100 % | 0 | 0.38 | |
  | uneven 0.35-0.6 | 81 % | 0.22 | 3.47 | |
  | uneven 0.3-0.7 | 75 % | 0.29 | | |
  | uneven 0.25-0.6 | 23 % | 2.31 | | 16.1 s |
  | a masher who slows after a swamp | 0 % | 1 | | 6.7 s |

  The same careful 0.35-0.6 s hand is 99 % clean at SQUIRE and 51 % at CRUSADER. Splashes were
  rejected as the measure: careful hands at 0.35-0.6 s average 3.5 of them, and only 41 % keep to
  two or fewer. The autopilot never swamps at SQUIRE or KNIGHT at any skill (2000 crossings at
  skills 0, 0.4, 0.7 and 1; `tests/actionGames.test.ts` plays the real `BoatGame.pilot` over 300
  seeds at skills 0 and 0.7: no swamp), 99 % clean at CRUSADER skill 0.4 and 96 % at skill 0; so
  4.2 stays `Boat:won`, Sentiment +4, in the lock runs.
- **What a result earns is applied as its end's hold is over**, not when the banner shows
  (`MiniGameStep`): the meter notices never print over the board during the 1.5 s (the rumour's
  first note line upright was covered by +3 SUPERVILLAINED). A game with no hold (the letter)
  applies at once; a lost beat game applies at GO ON. If the step is stopped sooner, what it held
  back is applied first, once: by RESTART SCENE and QUIT TO TITLE (whose attempt is dropped
  anyway), and by SKIP SCENE, which now settles the scene before committing it
  (`StoryScene.settle`, the optional `Step.settle`; `StoryFlow` calls it, and so does the
  playtest's give-up, `debugSkipCurrent`): without it the scene was committed and saved first and
  the step stopped later. A lost beat game waiting on TRY AGAIN / GO ON is taken as GO ON there.
  The meters at the end of a scene are the same as before.
- **A game's objective goes from the HUD when it ends** (W11: `MiniGameStep.stop` sets it to '').
  The next step's own objective replaces it (a walk, `objective()`, another game); a step with none
  (a line, a card) shows the scene's title alone. As every walk's change of objective already did,
  upright notices showing may move up a few px when a long objective ended below 78 px.
- **Expected lock changes from this alone: none.** The playtest and saves: 4.1 and 4.3 stay won at
  skill 0.7, 4.2 stays clean, the other graded games' tallies came later (4 to 6 give their own lock
  changes), and neither the objective nor the timing of the notices is in the report (the meters at
  a scene's end are unchanged; grades draw no random numbers). The pixel captures show no game's end, no choice and no HUD after a
  game. `tests/fixtures/config.json` was recorded again for `MINI.RETRY_DELAY`, `BOAT.CLEAN`,
  `PILOT.MINI_RETRIES` and `PILOT.RETRY_READ`. `npm run screens -- minigames` has two new captures,
  `mg-parade-retry` and `mg-boat-rough`.

### 3. The beat games

The calls: the beat games' own music (MG-08, M1: "a hymn"), Zampanò on their board (O1, the beat
games' part; the boat, the ladders, the tugs and the bridge keep their boards until their poses are
delivered), and two bullets of the reviews' list: at SQUIRE a steady or uneven tapper could win the
parade, and on the shortest phones a notice from the step before printed over the board's title.

- **SQUIRE plays the beat games slower, with a narrower window** (`config/difficulty.ts`:
  `RHYTHM_WINDOW` 1.36 → 1.25, and a new factor `RHYTHM_TEMPO`, 0.85 at SQUIRE and 1 at KNIGHT and
  CRUSADER; `systems/story/rhythm.ts` `rhythmConfig(level, tuning, windowFactor, tempoFactor = 1)`,
  read by `RhythmGame.start`). KNIGHT and CRUSADER do not change; `NEED` stays 8 of 12.

  | At SQUIRE | BPM | Beat | Quarter beat | Window |
  |---|---|---|---|---|
  | The parade, before | 72 | 0.833 s | 0.208 s | 0.245 s |
  | The parade, now | 61.2 | 0.980 s | 0.245 s | 0.225 s |
  | The rowing, before | 64 | 0.938 s | 0.234 s | 0.245 s |
  | The rowing, now | 54.4 | 1.103 s | 0.276 s | 0.225 s |

  - **Why.** SQUIRE's window was wider than a quarter beat of the parade (0.294 of the beat), so a
    hand tapping at a rhythm of its own, about three quarters of the beat or a beat and a half,
    struck enough beats with presses that were a quarter beat off ("The mini-games finished": "its
    limit, said plainly"). Every difficulty's window is now under a quarter beat of either game
    (`tests/rhythm.test.ts`). The design rejected two other cures: NEED 9 (it hurts honest players
    at every difficulty) and a narrower window alone (60 Hz frames quantize it: factors 1.05 to
    1.10 play as KNIGHT plus a frame, and an honest hand with 0.18 s of error went only from 60 % to
    71 % of wins).
  - **Measured** (the pure rules at 60 Hz, as the tests play them, `playFast`; throwaway probes,
    deleted). Steady tapping, every rate in 1 ms steps from 0.15 s to two beats, from 60 starts
    each: **no steady rate under 0.82 of the beat, nor from 1.2 to 2 beats, wins**, at any
    difficulty, in either game. The steady wins left are a hand pressing about once a beat, which
    is playing: at SQUIRE the parade's 3,177 of 108,660 rate-and-start pairs lie between 0.823 and
    1.144 of the beat, the rowing's 2,451 of 123,360 between 0.825 and 1.058 (KNIGHT 0.824-1.058 and
    0.829-1.055; CRUSADER 0.959-1.042 and 0.961-1.038). Before, at SQUIRE, the first steady win came
    at 0.743 of the beat, and 274 pairs under 0.82 and 198 from 1.2 to 2 beats won (the rowing 22
    and 9). Uneven gaps, 100,000 games a range (four seeds):

    | Gaps | Parade SQUIRE before | Parade SQUIRE | Rowing SQUIRE before | Rowing SQUIRE | Parade KNIGHT |
    |---|---|---|---|---|---|
    | 0.66-0.84 beat | 4,414 | 35 | 627 | 1 | 4 |
    | 0.6-0.66 s | 9,289 | 0 | 0 | 0 | 0 |
    | 1.2-1.32 beat | 2,595 | 2 | 331 | 0 | 0 |
    | 1.22-1.27 s | 6,053 | 0 | 0 | 2 | 0 |
    | 1.4-1.6 beat | 595 | 0 | 24 | 0 | 0 |

    The rowing at KNIGHT and both games at CRUSADER: 0 in every range. KNIGHT's 4 in 100,000 is
    the game as tuned, unchanged. The tests' own uneven ranges (0.15-0.6 s, 3 seeds x 200 a range)
    win nothing at any difficulty, as before. `tests/rhythm.test.ts` now sweeps the steady rates
    from 1.2 to 2 beats too, and `STEADY_BOUND` at SQUIRE goes from 0.72 to 0.8 of the beat.
  - **Honest players** (one press a beat off by a Gaussian error, three presses in ten bounced
    0.02-0.08 s after; 2000 games a cell, one seed), win %:

    | Game, difficulty | σ 0.12 s | σ 0.145 s | σ 0.15 s | σ 0.18 s |
    |---|---|---|---|---|
    | Parade, SQUIRE before | 100 | 99.2 | 98.8 | 92.3 |
    | Parade, SQUIRE | 100 | 99.0 | 98.3 | 89.3 |
    | Parade, KNIGHT | 97.9 | 87.0 | 83.3 | 60.9 |
    | Parade, CRUSADER | 72.0 | 46.6 | 42.0 | 21.6 |
    | Rowing, SQUIRE before | 100 | 99.5 | 99.2 | 93.8 |
    | Rowing, SQUIRE | 100 | 99.0 | 98.5 | 90.2 |
    | Rowing, KNIGHT | 98.5 | 89.9 | 87.8 | 66.5 |
    | Rowing, CRUSADER | 73.5 | 49.0 | 44.3 | 23.7 |

    SQUIRE stays far kinder than KNIGHT; the clumsiest hand loses 3 points. The autopilot at
    SQUIRE (its plan emulated, 2000 games a cell) wins 100 % down to skill 0.3, 99.8 % at 0.2 and
    99.0 % (the parade) and 99.1 % (the rowing) at skill 0; emulated the same way, KNIGHT's skill 0
    gives 86.4 % and 89.4 %, within 0.5 of the table in "2.".
  - **What it costs.** At SQUIRE the parade lasts 14.18 s from its start to its result (12.57 s at
    KNIGHT) and the rowing 15.53 s (13.71 s): level 4's action time only grows. The count-in stays
    two clicks: two of the slowest beats, 2.21 s, are still under `START_DELAY` 2.6 s. The TRY
    AGAIN / GO ON arithmetic of "2." at SQUIRE: the buttons take a pick 2.5 s after the last beat;
    the parade's second tap after it, at 1.96 s, and the rowing's, at 2.21 s, are dropped (with the
    first delay, 1.2 s, the buttons took a pick from 2.0 s and the rowing's second tap could reach
    them: the review's fix, `STORY.MINI.RETRY_DELAY` 1.7, is in "2.").
- **The music: each beat game plays its own, on its own beats** (`systems/story/beatScore.ts`, the
  scores, pure; `core/audio/beatSounds.ts`, the sounds, synthesized; `RhythmGame.note`). The level's
  track stays held down as before (`hushMusic`).
  - **4.1, Veni Creator.** The clergy's hymn, its plainchant melody without words: GregoBase chant
    2923, "Veni Creator Spiritus" (Solesmes; its sources: The Liber Usualis, 1961, p. 885; the
    Graduale Romanum, 1961, p. 150*; the Liber antiphonarius, 1960, p. 500), mode 8, clef c3. The
    first strophe as transcribed there: VE-NI CRE-A-TOR SPI-RI-TUS G A G-F G A-G C D C; MEN-TES
    TU-O-RUM VI-SI-TA C G A C D-C D E D; IM-PLE SU-PER-NA GRA-TI-A C D-E C-B A-G C-D G A C; QUAE TU
    CRE-A-STI PEC-TO-RA B-C A G-F A A-B-A G F G. ADAPTATION: plainchant has no beat, and the game
    measures it to its twelve beats: lines 1, 2 and 4 (line 3 left out so the final, G, falls on
    the last beat), the strong syllables on the beats, the others on the half beats, a neume's
    notes split into quarter (and sixth) beats, the first syllable half a beat before beat 0. A
    voice on G3 (a triangle with a soft square and an octave, a slight vibrato) sings it, each note
    cut at the next (legato), over a G-D drone on the count-in's first click and every four beats
    (it dies away within 2.6 s, before the next). No text is shown or sung.
  - **4.3, into the harbour.** ADAPTATION, invented: a horn calls the stroke on the count-in (D4,
    then G3) over two soft drum strokes, then the galley drum keeps every beat, heavier on the first
    of each four.
  - **On the game's clock.** A note's place is a beat position, so it follows the tempo at every
    difficulty; it is played in the step where the game's clock reaches it, the same step as its
    beat's click (no scheduling on the audio clock). Nothing is random. The click stays, at 0.5 on
    the count-in and 0.3 once the beats start (`STORY.RHYTHM.CLICK`; it was 0.5 throughout).
  - **On the sound-effects bus** (OPTIONS > SOUNDS, not MUSIC): this music is the game's beat, and
    the level's music is held down under it. With SOUNDS at 0 the beat games are silent. Without
    an AudioContext (before the first tap, the harness) `AudioEngine.play` gives null and nothing
    sounds; the game plays the same (`tests/rhythm.test.ts`). The notes bypass the engine's 45 ms
    throttle (`always`; the closest two are a sixth of a beat apart, 0.139 s at KNIGHT).
  - **Stopped with the game** (`RhythmGame.end`): TRY AGAIN, the pause's RESTART, SKIP and QUIT
    stop the note and the drone still sounding; during the end's hold they ring out (the final G
    lasts 1.6 s).
  - **The story's alone.** `StoryFlow` hands the sounds to the engine (`addSounds`, beside the
    One-Dog Band's; `patches.ts` `AddedSoundName`); the Green Zone test edition never reaches
    `beatSounds.ts` or `beatScore.ts` (`tests/greenZoneEdition.test.ts`).
- **Zampanò on the board** (`ui/minigames/beatFigure.ts`, `RhythmView.setFigure`), dressed as the
  scene dresses him (`ctx.costume(dreamSkin())`: `?as=` shows the dog played), at the box's left,
  facing the track: in the parade he marches a step for each beat struck (half his walk cycle at
  its own holds, a left step then a right one: Zampanò's 0.37 s, inside the fastest beat), standing
  between; in the rowing he sits (his `sit` frames) with an oar drawn in code, and pulls a stroke
  for each beat struck (0.34 s, as the boat's oar), over a plank and a strip of sea. His room is
  `RHYTHM_FIGURE` (`ui/minigames/sideways.ts`: 16 px left of his foot, 31 above, 33 right for the
  oar, 5 below; the three armoured sheets measure -15 to +16 and -31). Upright his foot is 15 px
  under the hit line, his head inside the box's top and his feet over the status; the hit line now
  starts right of him (x 61 instead of 10). Sideways the hit frame keeps clear of him and of a cue
  gone past it unjudged (`RHYTHM_PAST`, 16 px at SQUIRE's window): at least x 101, which moves only
  320 x 198 (from 74) and 341 x 211 (from 84); the track stays 168 px. Checked at every upright and
  sideways size the tests know (`tests/rhythm.test.ts`, `tests/minigamesSideways.test.ts`). The
  oar's blade reaches 10 px past its rest at the stroke's middle (the design said 11; 10 keeps its
  splash inside his room).
  - **The stage's Zampanò is kept off while a beat game runs**, so there are never two of him on
    the screen (`MiniGame.hidesPlayer`, set by `RhythmGame`; `Entity.offStage`, read by
    `World.render`: he is not drawn and nothing fades in front of him; his logic, the camera and
    collisions are untouched). `MiniGameStep` sets it when a game starts (again on TRY AGAIN) and
    clears it when the step stops, however it stops (its end, RESTART, SKIP, QUIT). Nothing he
    wears or carries is on him at 4.1's or 4.3's game.
- **The board's title steps aside under a notice** (upright; `rhythmTitleClear`,
  `MiniGame.noticesBottom`). `MiniGameStep` gives the game the bottom of the story's notices
  (`StoryScene.noticesBottom`, where the next would go; 0 with none, and always sideways, where the
  notices keep beside the meters) before every step, and during the end's hold, when the board is
  drawn again only if it changed. The title hides while the notices reach past its top and shows
  again when they go. Upright the notices start at y 84 or lower and the title stands at
  max(74, h - 264), so one notice covers it on views under about 360 px tall (the notice's bottom, 84 + its line + 4, past the title's top + 2): the shortest phones,
  192 x 310 to 216 x 348. The notice is never cut short and nothing moves. Rejected: clearing the
  notices when a game starts (their information is lost) and moving the title (it would move the
  track mid-game).
- **Expected lock changes: the number lock only.** `tests/fixtures/config.json` was recorded again
  (`DIFFICULTY.LEVELS.*.RHYTHM_TEMPO`, `squire.RHYTHM_WINDOW` 1.25, `STORY.RHYTHM.CLICK`). The
  playtest and save locks run at KNIGHT, where nothing in the rules changes; the music draws no
  random number and is silent in the harness; the figure and `offStage` are drawing only. No pixel
  capture shows a beat game's board (`story-4.1` is the errand, with Zampanò on the stage). The
  screens `mg-parade`, `mg-rowing` and `mg-parade-retry` change (the figure; the shorter upright
  hit line; sideways at 320 x 198 and 341 x 211 the frame moved right). A playtest at
  `--difficulty squire` plays both games longer, as above.

### 4. The ladders

The calls: whether 5.2's ladders (16 rungs, about 2 s at the fastest climb) should be a longer
climb, and a bullet of the reviews' list: on tall upright phones, and on the lowest rungs before the
upright wall scrolled, a stone started higher over him than `FALL_FROM`, so it warned him later than
anywhere else ("The mini-games finished", "The ladders count in rungs": that paragraph's upright
surplus and `keep` are superseded here). Also the ladders' measure for the rewards of subsection 2.
The ladder and the stones stay ADAPTATION, as before; nothing in the story changes.

- **A real climb: 99 rungs** (`ch5.ts` 5.2, `LaddersOptions.rungs`, edited in place; it was 16).
  The most the count's two digits allow: n/99 is the widest the hints fit (upright at 180 px
  'SIDES: LADDER 99/99' is 19 of 20 letters; sideways at 320 x 198 'UP: CLIMB 99/99' is 120 of
  120 px); 100/100 breaks both (21 letters, 136 px). `tests/actionGames.test.ts` checks the hints at
  every count to 99/99, and that 5.2 has 60 to 99 rungs.
- **Five rungs a second, and a press made too soon is kept** (`STORY.LADDERS.CLIMB_GAP` 0.12 →
  0.19 s: 12 logic steps, one rung every 0.2 s; 0.12 was 8 steps, 7.5 a second; 0.2 itself could
  take 13 steps, as twelve 1/60 s subtracted can leave a crumb). A press made before the gap ends
  waits for it and climbs then (`LaddersState.queued`: one at most; a press in the step a stone hits
  him, or while it reels him, is dropped, as before). Before, a press inside the gap was lost, so a
  faster thumb could climb slower. 99 rungs with no stones, by tap rate (the pure rules, an even
  cadence; a throwaway probe, deleted):

  | Taps a second | 3.5 | 4.5 | 5 | 6 | 7 | 8 | 9 | 10 | 12 |
  |---|---|---|---|---|---|---|---|---|---|
  | Before (gap 0.12, a press too soon lost) | 28.0 s | 21.8 | 19.6 | 16.3 | 14.0 | 24.4 | 21.8 | 19.6 | 16.3 |
  | Now (gap 0.19, kept) | 28.0 s | 21.8 | 19.6 | 19.6 | 19.6 | 19.6 | 19.6 | 19.6 | 19.6 |

  (The design's model, with 12 % jitter on the taps, gave 15.7 s at 7, 19.5 at 9 and 20.4 at 10
  before.) 19.62 s is the fastest climb now: 98 gaps of 12 steps and the first press. Without the
  kept press the slower gap would lose every other tap of a thumb at 6 a second. Rejected: 0.12
  with the kept press (a masher climbs 99 rungs in 13.1 s, a good player in 16 to 19: short of the
  20 to 30 s aimed at) and three-digit counts (they do not fit, above).
- **The stones come faster higher up** (`STORY.LADDERS.SPAWN_TOP` 0.6 s, new; `SPAWN` 1.2 s is now
  the foot's; `laddersSpawnGap` in `systems/story/ladders.ts`): the time between stones runs from
  `SPAWN` at rung 0 to `SPAWN_TOP` at the top, in step with the whole rungs climbed (a stone that
  drops him slows them a little again), times the random share as before, all times
  `DIFFICULTY.LADDERS_SPAWN` (values unchanged; at the top 0.78 s at SQUIRE, 0.48 s at CRUSADER).
  The two random draws a stone takes are in the same order (its gap, then its ladder). Held still
  for 30 s high on the wall, he sees more than 1.8 times the stones he sees at the foot (tested).
- **The same warning on every screen and rung** (`LADDER_ROOM` in `ui/minigames/sideways.ts`:
  `FALL_FROM` - `CLEAR` = 9 rungs). No board shows more than 9 rungs of wall over him, so a stone,
  which now always starts `FALL_FROM` (10) rungs over him, is at least `CLEAR` (1) over the band's
  foot. The rules read nothing of the board (`LaddersInput.viewTop` is gone): a stone blinks `WARN`
  0.6 s and falls 8.81 rungs to him, 1.62 s from its first blink to him standing still and 1.25 s
  while he climbs at the pace, on every phone, upright or sideways, low or high on the wall, at
  every difficulty (OPTIONS > DIFFICULTY changes when stones come, never `STONE_SPEED`). Upright he
  now stands at min(h - 70, the band's foot + 198 px) for the whole climb and the wall scrolls from
  the first rung (`LaddersLayout.keep` and `LADDER_KEEP` are gone); sideways nothing moves (the cap
  binds only on a view taller than 304 px). Before, on the lowest rungs before the upright wall
  scrolled, a stone started 3.4 rungs (0.4 s) higher at 216 x 400, 7 (0.8 s) at 216 x 480 and
  14.4 (1.7 s) at 270 x 643, and on phones taller than about 455 px it kept part of that surplus
  after the scroll (1 rung at 216 x 480, 8.4 at 270 x 643).

  | Upright, with 5.2's HUD | He stood (rung 0, then once the wall scrolled) | He stands | Rungs shown over him |
  |---|---|---|---|
  | 192 x 310 | 240, then 152 | 240 | 8 |
  | 216 x 400 | 330, then 198 | 256 | 9 |
  | 200 x 430 | 360, then 228 | 262 | 9 |
  | 216 x 480 | 410, then 278 | 256 | 9 |
  | 270 x 643 | 573, then 441 | 256 | 9 |

  On a tall phone the climbed ladder shows below him (136 px down to the bar at 200 x 430, 355 at
  270 x 643); on a short one he stands lower than he did once the wall scrolled (240 instead of 152
  at 192 x 310), so more of each fall shows. `tests/actionGames.test.ts` checks seven upright sizes
  (180 x 291 to 270 x 643) times five HUD heights (40 to 95) and the sideways sizes, at every height
  from 0 to 99: at most 9 rungs over him and the same on every rung, at least 4 rungs of room (the
  least, 4.18, at 320 x 198), him above the bar, and two rungs from the top the battlements whole
  under the band. Seen in the running game (a scratch capture, not the screens): he stands at 262 at
  200 x 430, 256 at 216 x 400 and 216 x 514, 240 at 192 x 310 and 154 at 430 x 200.
- **The ground at the wall's foot** (`ui/minigames/laddersView.ts`, `GROUND`): earth with a lit edge
  under rung 0, the ladders standing on it instead of hanging over bare wall. It is under him at the
  start and scrolls away as he climbs (on a tall phone it fills the screen under him for the first
  rungs). Drawn in code; no art is asked for.
- **The rewards' measure: the stones taken** (`LaddersState.hits`; `LaddersGame.tally()` reports
  `{ mistakes: hits, clean: STORY.LADDERS.CLEAN, line: laddersRoughLine(hits) }`, read by the
  frame's `miniGrade`, subsection 2; `laddersRoughLine` is 'N STONES TAKEN', at most 15 letters). A
  climb that took at most `CLEAN` (1) stone is clean, Supervillained +4; two or more is rough,
  Supervillained +2, its end's banner reading UP AND OVER! over '2 STONES TAKEN' and A SMALLER
  REWARD. Why one: modelled players (the design's pure-rules probes, 300 seeds: a tap rate with
  12 % jitter, a reaction time to the blink and a chance of missing it) take no stone at all in
  only 32 to 46 % of climbs when good, too harsh, while at most two would pass 80 % of average
  players, too generous. Share of clean climbs (at most one stone); the autopilot's measured with
  the real game:

  | | Good player | Average | Slow | Autopilot skill 0 / 0.4 / 0.7 / 1 |
  |---|---|---|---|---|
  | KNIGHT | 68-82 % | 56 % | 22 % | 34 / 53 / 75 / 85 % |
  | SQUIRE | 93-95 % | 82 % | 45 % | 54 / 71 / 88 / 92 % |
  | CRUSADER | 51-62 % | 30 % | 6 % | 23 / 45 / 71 / 81 % |

- **Measured** (the real `LaddersGame` and `Autopilot`, the views stood in for as in
  `tests/actionGamesInput.test.ts`, 300 seeds a cell, upright 200 x 430 and sideways 430 x 200
  identical; a throwaway probe, deleted): seconds to the top, median / 90th percentile / worst, and
  the mean stones taken.

  | Autopilot skill | KNIGHT | SQUIRE | CRUSADER |
  |---|---|---|---|
  | 0 | 31.8 / 37.1 / 43.4, 2.34 | 29.8 / 33.7 / 41.4, 1.58 | 33.5 / 39.4 / 53.3, 3.09 |
  | 0.4 | 24.5 / 28.0 / 32.9, 1.61 | 24.5 / 26.4 / 31.3, 1.02 | 26.1 / 29.6 / 36.9, 1.95 |
  | 0.7 | 21.2 / 22.8 / 26.0, 0.95 | 19.6 / 22.8 / 27.6, 0.60 | 21.2 / 24.4 / 35.6, 1.09 |
  | 1 | 19.6 / 22.9 / 24.6, 0.65 | 19.6 / 21.3 / 27.7, 0.48 | 19.6 / 22.9 / 34.0, 0.82 |

  The design's modelled players at KNIGHT: a good one about 21 s (0.8 to 1.2 stones), an average
  one 25 s (1.5), a slow one 35 s (3.0). A stone taken costs about 1.6 s (`HIT_TIME` 0.8 s and 4
  rungs at 0.2 s). The autopilot's code does not change: it taps 3.6 to 6 times a second with
  skill, and at skill 1 the kept press holds it to the pace. `tests/actionGamesInput.test.ts`: every
  difficulty and skill wins under 60 s, and skills 0.4, 0.7 and 1 at KNIGHT take 15 to 35 s and
  never less than the fastest climb.
- **Numbers in config**: `CLIMB_GAP` 0.19 (was 0.12), `SPAWN_TOP` 0.6 and `CLEAN` 1 (new);
  `CLEAR` 1 stays, read now by the layout (`LADDER_ROOM`), no longer by the rules;
  `DIFFICULTY.LADDERS_SPAWN` scales `SPAWN_TOP` too (its doc says so). `tests/fixtures/config.json`
  was recorded again: exactly those three keys.
- **Kept as it was**: near the top, a stone can still start above the parapet, over drawn masonry,
  as with 16 rungs; the hit, its slide of 4 rungs and its reel, the three ladders, the notices, the
  hints and the autopilot.
- **Expected lock changes.** The number lock (above). The playtest (skill 0.7, KNIGHT) plays 5.2's
  game for about 20 to 24 s instead of about 3.5: the report's 5.2 Mini s from 5 to about 21 to 24
  and its s from 101 to about 117 to 120, level 5's Mini s from 6 to about 22 to 25 and its Action
  s from 271 to about 287 to 290 (the level only gains), game time about +0.3 min. In about one
  climb in four at skill 0.7 he takes two stones or more: then the report reads
  `Ladders:won(rough)` and 5.2 pays Supervillained +2 instead of +4, which shows in the meters from
  5.2 on and in the save. The game draws only its own seeded numbers (one `Math.random` for its seed
  as it starts, as before), its pilot none, and 5.2's stage has no actors while it runs, so the
  seeded stream after it is expected unchanged; the final check confirms. No pixel capture shows the
  ladders. The screens' `mg-ladders` changes: the count reads n/99, and upright he stands at 262 of
  430.

### 5. The flying bridge

The calls: the bridge's drop could be mashed at no cost (item 5), its dawn sky was drawn at the
game's pixel scale by the GPU's nearest sampling and speckled (item 6), and two bullets of the
reviews' list: with `?story=7.7&as=bagnaskiz` two crowned Bagnaskiz stood on the board (the dog at
the ropes and Mourtzouphlos on his hillock), and the last man over played the coin in the same step
as the end's star. Also the bridge's measure for the rewards of subsection 2. The game stays
ADAPTATION, as before (Clari 74 for the ship, the bridge, the axe-man and Andrew of Dureboise);
nothing in the story changes, and no line of the chronicle is added.

- **A miss shows on the board, not as a notice** (`ui/minigames/bridgeView.ts`, `BRIDGE_WAIT`,
  `bridgeWaitLabel`; `BridgeFrame.cause`, `streak`, `lockMax`). While a missed drop's wait runs,
  the bar's middle says why: TOO LOW (dropped in the trough) and ON STONE in orange, AXES! and
  TORN! (after a tear) in red, with a strip under the word that empties toward its middle as the
  wait runs out (its length: the wait left over `AXE_RECOIL` + `MASH_MAX`, 3.7 s, so a mashed wait
  shows a longer strip). The sides go blank (a press drops nothing then). The four notices that
  said it (`BRIDGE_NOTICES.air`, `stone`, `axe`, `tore`) are gone: upright they stacked under the
  HUD and pushed Mourtzouphlos's shout down to the openings. THE BRIDGE BITES!, the men going over
  and THEY LASH THE SHIP TO THE TOWER stay. Every word is 8 letters at most (64 px): the middle
  zone has 64 px at 180 x 291, 68 at 192 x 310, 78 at 216 wide, 100 at 270, 120 to 201 sideways
  (`tests/bridgeScreen.test.ts` checks every size). Sounds as before (the stone's click, the axe's
  hurt, the trough silent; a tear's hurt).
- **Mashing the drop costs time** (`missRecoil` in `systems/story/flyingBridge.ts`;
  `STORY.BRIDGE.MASH_STEP` 0.6 s, `MASH_MAX` 2.4 s, `MASH_GAP` 0.5 s, new). A miss made less than
  `MASH_GAP` after the last wait ran out is one more in a row, and each in a row waits `MASH_STEP`
  longer than the one before, `MASH_MAX` more at most: in the trough or on the stone 0.7, 1.3, 1.9,
  2.5, then 3.1 s; on the axe-man 1.3, 1.9, 2.5, 3.1, then 3.7 s. From the second in a row the bar
  reads STEADY! (red) and the beat games' dull `empty` sound plays (volume 0.5). A bite, or a drop
  made `MASH_GAP` or more after the wait, starts the count again (`BridgeState.streak`, `freeAt`).
  The same at every difficulty (`bridgeConfig` still scales only `BITE_X` and `BAND`; tested).
  Measured on the pure rules (`stepBridge`; a throwaway probe, deleted; the same as the test's
  model in `tests/flyingBridge.test.ts`, 600 starts a cell, seeded): the mean time to the first
  bite, before the rule (`MASH_STEP` 0) and with it, for a masher pressing 15, 6 and 3 times a
  second (from 0 to 2.5 s in, each gap 0.65 to 1.35 of it), an honest hand (from 0.5 to 2.5 s in,
  once the wait is over he looks 0.2 s ahead and, the end then due high against a free opening
  within 0.8 of `BITE_X`, presses then, off by N(0, 0.1 s), never sooner than 0.08 s) and a "crest
  masher" (6 a second, only while the end is against the tower):

  | First bite (s), before → now | Masher 15 / 6 / 3 a second | Honest | Crest masher |
  |---|---|---|---|
  | KNIGHT | 3.6 / 5.3 / 5.5 → 9.0 / 10.9 / 11.4 | 3.23 → 3.23 | 2.75 → 2.83 |
  | CRUSADER | 4.4 / 6.8 / 8.1 → 17.6 / 19.9 / 19.1 | 3.56 → 3.57 | 3.15 → 4.21 |
  | SQUIRE | 2.7 / 3.4 / 2.8 → 4.4 / 4.3 / 5.3 | 2.34 → 2.34 | 2.31 → 2.33 |

  A sharper honest hand (N(0, 0.05 s), within 0.5 of `BITE_X`) is unchanged (2.13, 2.20, 2.36 s);
  a clumsier one (N(0, 0.15 s), the whole `BITE_X`) moves by 0.06 s at most (KNIGHT 4.14 → 4.20).
  `tests/flyingBridge.test.ts` asserts on 200 starts: a masher waits at least 1.8 times longer at
  KNIGHT and CRUSADER, 1.2 at SQUIRE, an honest hand within 0.15 s. Rejected (the design's
  probes): a gap of 0.4 s (the same results), doubling the wait each time (cap x4: mashers 3 to 5
  times slower), 0.7 s a miss (cap 2.8: 3.5 times), and a wait that grows until a bite with no gap
  (it charged honest players for two misses seconds apart, 4.1 → 4.5 s for the clumsy hand, and
  jumped with the masher's timing, the sea being the same every game).
  Its limits, said plainly: a player who taps only while the end is against the tower is barely
  slowed (2.75 → 2.83 s at KNIGHT; 3.15 → 4.21 at CRUSADER): the measure below catches him
  instead. At SQUIRE a masher is slowed only 1.3 to 1.9 times (its wider openings make blind drops
  bite). And a blind masher's worst starts are long: the 90th percentile is 20 to 35 s at KNIGHT
  and 51 to 56 s at CRUSADER, the worst of 600 starts 117 to 140 s and 216 to 287 s (before: 18 to
  41 s and 19 to 47 s). That is what mashing costs; STEADY! and the longer strip say why.
- **The rewards' measure: misses and tears** (`BridgeState.misses`, `tears`; `bridgeMistakes`;
  `BridgeGame.tally()` reports `{ mistakes, clean: STORY.BRIDGE.CLEAN, line: bridgeRoughLine(n) }`,
  read by the frame's `miniGrade`, subsection 2; `bridgeRoughLine` is MISSED TWICE or 'MISSED N
  TIMES', at most 15 letters). A bridge with at most `CLEAN` (1, new) mistakes is clean,
  Supervillained +3; more is rough, Supervillained +2 (`ch7.ts`, set in subsection 2), its end's
  banner reading THE BRIDGE HOLDS over the line and A SMALLER REWARD. Share of starts with at most
  one miss before the bite (the pure-rules players above; tears are not in that model; the same as
  the design's probe): honest
  99 / 92 / 88 % (SQUIRE / KNIGHT / CRUSADER), the sharper hand 100 %, the clumsier 95 / 82 / 72 %,
  the crest masher 97 / 90 / 68 %, a blind masher 51-58 / 39-43 / 29-34 %. One mistake is allowed
  because a single early drop is ordinary play; none at all would fail the clumsier honest hand in
  45 % of games at KNIGHT and the ordinary one in 33 % (the design's probe: 55 % and 67 % with no
  miss).
- **The autopilot never mashes and plays clean** (the real `BridgeGame` and `Autopilot`, the view
  stood in for, 200 seeds x skills 0.4 / 0.7 / 1 x the three difficulties; a throwaway probe,
  deleted): misses 0 to 0.03 a game, no tear, at most one miss in a row, at most one mistake in
  every game (none in 97 to 100 %), the first bite at 1.89 to 1.96 s, the game 12.2 to 14.7 s.
  Its code does not change: it already waits out `lock` and drops only when a drop bites (now and
  then rashly at low skill). `tests/bridgeGame.test.ts` checks 180 games: never two misses in a
  row, clean in at least 95 %.
- **Presses in the game's first 0.25 s drop nothing** (`STORY.CHOICE_GUARD`, reused; no new key):
  read and dropped, as the dialogue's choices do, so a double tap that dismissed the card before it
  does not cost a miss. The end is still in the trough then, so no well-timed drop is lost.
- **The sky reduced to the game's pixel scale** (`core/util/resample.ts` `areaDownscale`, pure;
  `core/assets/downscale.ts` `readPixels`, `reducedTexture`; `bridgeSky` and `BridgeView.fitSky`
  in `ui/minigames/bridgeView.ts`). The delivered painting (`public/minigame-art/flying-bridge-dawn.png`,
  2172 x 724, RGB, 78,560 colours, not block-upscaled pixel art: 59 % of its pixels differ from a
  2 x 2 block copy) is read back once when the bridge starts, then reduced on the CPU to exactly
  the size it is shown at (each pixel the coverage-weighted mean of the pixels it covers, alpha-
  weighted) and drawn 1:1, only the part the view shows: 807 x 269 at 216 x 464 (the window from
  x 295), 1119 x 373 at 270 x 643, 430 x 143 at 430 x 200 (from y 14), 387 x 129 at 320 x 198. It
  is reduced again only when the board's width or its sea line changes (a turn). The framing is
  exactly the old one (as wide as the view and down to the sea, its middle behind the board's:
  tested). Before, the GPU's nearest sampling with no mipmaps picked one pixel of every 2.7 to
  5.6, and the grain (the mean change from one pixel to the next; the design's measure, with PIL on
  the delivered file, nearest against area) goes from 6.24 to 5.33 at 192 x 310, 4.61 to 4.12 at 216 x 464, 3.63 to 3.24 at
  270 x 643, 7.47 to 6.11 at 430 x 200 and 8.06 to 6.44 at 320 x 198. Cost: 5 to 9 ms in Node
  (the design's probe), and in headless Chromium with the canvas and the texture 7 to 9 ms upright,
  14 to 16 ms sideways (a scratch capture), so perhaps 30 to 60 ms on a slow phone, once as the
  sky first shows and once a turn (a turn under the pause pays it in `StoryScene.resize`; the sea
  does not move then). The read-back image (6.3 MB) is held while the board lives and freed with
  it; the reduced texture is its own `CanvasSource` (not `Texture.from`, which would keep every
  canvas in Pixi's cache) and is destroyed on the next reduction and with the view. Where the image
  cannot be read (no 2D context), the code-drawn sky shows, as when the file is missing.
  Pre-reduced copies were rejected: the drawn size changes with the screen (387 to 1119 px wide),
  so every copy would be resampled again. The delivered file stays as it is and still ships; it is
  not replaced, so nothing moves to `art-archive/`, and a replaced sky of any size or proportion
  needs no other step.
- **The tug's painted layers reduced the same way** (added after the review; it was left optional):
  `breach.png` and `golden-horn.png`, 360 x 120, are drawn at exactly half size (180 x 60), and with
  nearest sampling showed one pixel of every four. `TugView` now reduces each once when the tug
  starts (`readPixels`, `reducedTexture`; the size never changes with the screen, so once is
  enough) and draws it 1:1; the plain run repeated to its left (`FILL`, cut at odd columns for the
  golden horn, x 13) is cut first (`cropRGBA`, new in `core/util/resample.ts`, tested) and reduced
  the same way, so its edges match. Where the image cannot be read back, the old half-scale
  nearest drawing stays. The reduced textures are the view's own canvases and are freed with it.
- **No coin on the last man over**: `lashed` makes only its notice; the end's star (MiniGameStep,
  the same step) is his sound. The men before him keep their coin.
- **Mourtzouphlos is never the dog at the ropes** (`BRIDGE_EMPEROR`, `bridgeEmperor`): Bagnaskiz
  in the Byzantine armour (`bagnaskizEmperor`), as before; when that is who stands at the ropes
  (`?as=bagnaskiz`), the crowned king's sheet (`king`, supporting cast), the same 40-px cell and
  anchor, his head as high over the hillock (both sheets' highest pixel is row 6). His texture is
  set at every draw, and only once his sheet is in (`textures.has`: a sheet not yet loaded would
  warn 'missing texture', which fails the smoke). Without `?as` nothing changes. The stage's
  emperors in 7.3, 7.6 and 7.9 still wear the player's sheet under `?as=bagnaskiz` (the toll needs
  an `eat` clip that `king` lacks): left open.
- **Numbers in config**: `STORY.BRIDGE.MASH_STEP` 0.6, `MASH_MAX` 2.4, `MASH_GAP` 0.5 and `CLEAN`
  1 (new, after `AXE_RECOIL`); `RECOIL` 0.7, `AXE_RECOIL` 1.3 and `DIFFICULTY.BRIDGE_WINDOW`
  unchanged. `tests/fixtures/config.json` was recorded again: exactly those four keys.
- **Expected lock changes.** The number lock (above). The playtest and the save: none expected. The
  autopilot never misses twice in a row, so no wait of its is longer; the game's random draws are
  the same; and it is clean in every measured game, so 7.7 still pays Supervillained +3 (were a
  seed's bridge rough, the report would read `Bridge:won(rough)` and +2). No pixel capture
  shows the bridge. The screens' `mg-bridge`, `mg-bridge-drop` and `mg-bridge-hold` show the
  smoother sky; their bar is unchanged (they never miss).

### 6. The word games

The calls: the word games' fail states and difficulty, and what the letter's words mean (item 4:
W12, W13); what the letter (5.4) and the rumour (6.2) pay (item 3, for these two); and the bullet
of the reviews' list on the rumour's win banner, which sat over its paper where a short upright
screen had no room under it (item 11). Neither game becomes losable: the letter goes to Rome and the
offer is pieced together, as history has it (subsection 2).

- **The word games ignore OPTIONS > DIFFICULTY.** Difficulty scales timing and fights, never
  reading. Neither game has a clock to scale (the rumour's pieces arrive every
  `STORY.RUMOUR.ARRIVE_EVERY` s, 1.2, and then wait for him), and what they pay is the story's,
  which is the same at every level. The rumour's clean count is the same at every level too. Only
  comments changed (`config/difficulty.ts` names them among what does not read it; "What does not
  change" of the DIFFICULTY section has a line for them). `tests/wordGames.test.ts` reads the
  sources of `words.ts`, `systems/story/letter.ts` and `systems/story/rumour.ts` and fails if one
  names `DIFFICULTY`, `.difficulty` or `config/difficulty`.
- **The rumour counts its slips** (`systems/story/rumour.ts`: `RumourState.mistakes`, `tried`;
  `rumourPlace` keeps its result). A slip is a piece picked out of turn: one that has arrived and
  waits, but is not the next of the offer. It is counted once for as long as the same piece is the
  next to place, so a double tap, or a second tap on the piece blinking red, costs nothing more; a
  piece that has not arrived, or is placed already, is no slip. The refusal itself is as before (it
  blinks red, GARBLED: THAT CAME LATER in the heading's place, the `empty` sound, no notice). A
  right piece placed holds taps and confirm keys for `STORY.CHOICE_GUARD` (0.25 s; the arrows stay
  live), as the letter does after a change of phase: the list reflows at once, and the second tap of
  a double tap on the right piece landed on the piece that moved under it, a slip the player never
  aimed (the review measured 18 rough games in 30 for a player who double-taps every right piece and
  never picks a wrong one; `tests/wordGames.test.ts` now plays that player clean). The autopilot taps
  at least 0.5 s apart, so its runs are unchanged. `RumourGame.tally()` reports `{ mistakes, clean: STORY.RUMOUR.CLEAN, line: 'n SLIPS' }` to the
  frame's `miniGrade` (subsection 2); `STORY.RUMOUR.CLEAN` is 1 (new). With one slip at most the
  rumour is clean: THE WHOLE OFFER, Supervillained +3, as before. With more it is rough: IN ORDER,
  AT LAST, Supervillained +2 (half of +3, rounded up: the rule of subsection 2, set in `ch6.ts` by
  it; the design proposed +1, and the frame's rule won). One slip is allowed because one wrong tap
  among six pieces arriving shuffled is ordinary play. The rumour words its rough end itself
  (`ending.rough`), so its yellow plate holds that one line alone, with no sub-lines (`n SLIPS` is
  never shown); both its lines are set in the constructor and never change. The 6.2 source line
  now ends THE SLIPS ARE ADAPTATION. Its autopilot does not change (counting is passive: no draw,
  no time). Measured with the real `RumourGame` and `Autopilot` (2000 seeded games a skill, 216 x
  400; a throwaway probe, deleted; the same as the design's):

  | Skill | Slips (mean) | At most 1 (clean) | At most 2 | Time (mean / max) |
  |---|---|---|---|---|
  | 0 | 1.75 | 42.8 % | 78.4 % | 10.7 / 18.0 s |
  | 0.4 | 1.28 | 63.6 % | 91.5 % | 9.5 / 15.0 s |
  | 0.7 (the playtest's) | 0.75 | 86.0 % | 98.6 % | 8.4 / 12.1 s |
  | 1 | 0 | 100 % | 100 % | 7.7 / 8.8 s |

  It always wins. Counting every refused pick instead (each tap on a wrong piece) would make the
  playtest's skill rough in 23 % of games and punish a double tap; that was rejected.
- **The letter is read as a whole** (`systems/story/letter.ts`: `LetterSlot.owns`, `LetterTone`,
  `letterOwned`, `letterTone`; the table `LETTER_SLOTS` in `words.ts`, exported). Each of its three
  words either owns what was done at Zara or excuses it:

  | Slot | Owns it | Excuses it |
  |---|---|---|
  | The deed (HOLY FATHER, AT ZARA WE ...) | TOOK THE CITY | WERE COMPELLED (compulsion), CORRECTED THE CITY (a euphemism), STAYED A WHILE (evasion) |
  | Its cause (, BY ...) | OUR DEBT TO VENICE | NECESSITY, THE WINTER, A MISUNDERSTANDING (a necessity, the season, a mistake) |
  | The penance (. WE ARE ...) | PENITENT, DEEPLY SORRY | AVAILABLE FOR PENANCE (a penance offered as a service), STILL PILGRIMS (a claim in place of a confession) |

  What each letter is worth (`LetterGame({ rewards })`, applied by the game as the answer is heard
  out; the values are level data in `ch5.ts`, `LETTER_REWARDS`; its `mini()` gives no `won`, and
  `tests/campaign.test.ts` checks that 5.4's options are empty):

  | The letter | Its words | Pays | Of the 64 letters |
  |---|---|---|---|
  | AN HONEST LETTER | all three own it | Grace +4 (the old value), Standing -2 | 2 |
  | A HALF-HONEST LETTER | one or two own it (the barons' own draft as it lies on the table, WERE COMPELLED, BY NECESSITY. WE ARE PENITENT., is one) | Grace +2 | 44 |
  | A LETTER OF EXCUSES | none owns it | Grace +1, Standing +2 | 18 |

  Standing, not Supervillained, pays for the excuse: Standing is what the camp and its leaders
  think of him, and the barons like a letter in which nobody did anything; Supervillained rises
  with nerve, comradeship and kept oaths, and an excuse is none of them. The honest letter costs
  Standing because the barons did not want it read. The excusing one keeps a point of Grace: it
  still asks forgiveness. The answer from Rome stays historical and the same for every letter (the
  marshal's version, the pilgrims absolved; the camp's, everyone, the Venetians too), which is
  Grace's own rule: breaking a form costs Grace even when every authority forgives. Against the old
  +4 for any letter, the worst case is Grace -3 and Standing moves by 2 either way.
  After the game, as before, the meters' notices (at 0 and 0.25 s), then a yellow notice naming the
  letter (0.5 s: AN HONEST LETTER, A HALF-HONEST LETTER, A LETTER OF EXCUSES; it replaces HE NAMED
  THE CITY AND THE DEBT / HE SAID "NECESSITY"), then the envoy on how the barons took it, inserted
  before the marshal's line (invented dialogue, ADAPTATION; no chronicle is quoted):
  THE BARONS WINCED AT EVERY WORD. ROME WILL KNOW WHAT WE DID, AND WHY. (honest);
  THE BARONS NODDED AT HALF OF IT. ROME WILL READ ALL OF IT. (half-honest);
  THE BARONS NODDED AT EVERY WORD. IN THIS LETTER, NOBODY DID ANYTHING. (excuses). The scene's
  card now says IT CAN OWN WHAT WAS DONE AT ZARA, OR EXCUSE IT (in place of IT CAN PLEAD
  NECESSITY, OR IT CAN NAME THE DEBT), and its source line ends THE WRITING TABLE, WHICH WORDS OWN
  OR EXCUSE WHAT WAS DONE, WHAT THE LETTER IS WORTH AND THE ENVOY'S WORDS ARE ADAPTATION. The
  letter's start, its buttons, objective and answer are unchanged.
  - **Saves: no new version.** The flag `letter` keeps its values and meaning (`named` when the
    second word is OUR DEBT TO VENICE, else `necessity`). A new flag `letterTone` (`honest`,
    `mixed`, `excusing`) is set beside it; nothing outside 5.4 reads it, and a save from before
    simply lacks it. (The notice after the game reads a missing one as half-honest: only a debug
    skip of the game itself leaves it unset.)
  - **The autopilot writes one letter per `--choice`** (`LETTER_PILOT`; no random draw: tested),
    each word stepped the shorter way round (a tap on its left third steps back): `first` the
    honest letter (TOOK THE CITY, OUR DEBT TO VENICE, PENITENT: `named`, four taps, 2.68 s);
    `random` today's taps, the first word stepped once (TOOK THE CITY, NECESSITY, PENITENT:
    half-honest, `necessity`, 1.88 s); `last` a letter of excuses (WERE COMPELLED, NECESSITY, STILL
    PILGRIMS: one tap back on the third word, `necessity`, 1.88 s). Under `--choice random` it is
    the same letter every run, not a random one, so that run's stream is unchanged. This
    supersedes "The autopilot names the debt under `--choice last`" in "The mini-games finished":
    `first` now reaches `named`.
- **The rumour's end stands in the heading's place, above the paper** (`RumourGame.bannerTop`:
  6 px above the notes' first line, `RumourView.notesTop`; `RumourView.draw(..., done)` hides the
  heading and the red line once the offer is whole, so nothing shows through the 82 %-opaque
  plate). Its plate is one line, 20 px, in both outcomes: THE WHOLE OFFER is 15 letters (120 px)
  and IN ORDER, AT LAST 17 (136 px), both within the narrowest board's 144 (`bannerTextWidth(180)`);
  the old THE WHOLE OFFER, IN ORDER wrapped to two lines under 236 px. Upright, at every width,
  the plate is at y 58 to 78: the notes start at 84, a story notice rising from 84 ends 6 px above
  it, and the HUD's lowest line (6.2's title and the rumour's objective) ends at y 56 at widths
  180 to 199, 46 at 200 to 245, 36 from 246. Sideways the frame keeps it under the HUD's band, y
  52 to 72; the paper starts 2 px lower than before (`rumourSideways.paperTop`, `SIDEWAYS_TOP` + 14,
  66), so the notes start at 74. Across, the clean plate (132 px) runs 24 to 156 at 180 wide, 42 to
  174 at 216, 69 to 201 at 270; sideways 149 to 281 at 430 x 200 (the meters' column from 364), 94
  to 226 at 320 x 198 (from 254); the rough one is 8 px wider each side. Before, the two-line
  banner went under the paper where there was room and over the notes elsewhere: y 116 to 146 over
  notes at 84 to 262 at 180 x 291, 125 to 155 at 192 x 310, 108 to 128 over 72 to 180 at 320 x 198.
  This supersedes "the rumour's stands under its paper ... and goes back across the middle only
  where there is no room under the paper" in "The mini-games finished". The paper 2 px lower was
  measured over all 720 orders of arrival, waiting for all six or keeping up, by touch and by keys
  (a throwaway probe, deleted): the least room left above the screen's last 4 px goes from 4 to 2
  at 320 x 198, 6 to 4 at 430 x 200, 7 to 5 at 341 x 211, 32 to 30 at 480 x 216, 71 to 69 at
  523 x 235 (84 at 480 x 270, 114 at 642 x 270); no piece runs off, and no lone piece with more to
  come takes the whole width. `tests/minigamesSideways.test.ts` plays the end in the frame at every
  upright and sideways size the other tests use (and 180 x 291, 187 x 302, 200 x 430, 216 x 400,
  270 x 643), clean and with two slips: one line, above the notes, clear of the HUD and the
  notices' line upright, at `SIDEWAYS_TOP` sideways, the heading hidden, and turned during the hold.
  - **The meter notice no longer covers the notes.** The frame now applies a game's result when
    its end's hold is over (subsection 2), so +3 (or +2) SUPERVILLAINED, which printed at y 84 over
    the notes' first line for the whole 1.5 s upright, comes after the board is gone. Checked: the
    same test plays the rumour in the real `mini()` step and finds nothing applied during the
    hold, then the reward once.
- **The rumour's order follows the source** (decided after the review). The game's order put THE
  GREEK CHURCH WILL OBEY ROME last, as STORY.md's 6.2 row listed it; the scene's own source
  (Villehardouin pp. 23-25) has the envoys put obedience to Rome first, then the 200,000 marks, the
  food, the men for Babylon and the five hundred knights. Now that a piece out of turn is a slip,
  a player who knew the chronicle was counted a slip for it, and nothing in the scene signals
  another order. So the pieces are now in the chronicle's order: who asks, what for, obedience to
  Rome, the marks, the food, the men (`RUMOUR` and `GARBLE` in `words.ts`; the piece that was
  "AND THE GREEK CHURCH..." lost its AND, the last term now being the men). STORY.md's 6.2 row
  says so. The pieces are still ADAPTATION (paraphrases, garbled), and their indices are the
  order, so the autopilot, the slips and the playtest are unchanged. The upright and sideways fit
  tests were run again at every size (`tests/minigamesSideways.test.ts`, `tests/wordGames.test.ts`),
  and `npm run smoke -- 6.2 keys` and the rumour captures.
- **Numbers in config**: `STORY.RUMOUR.CLEAN` 1 (new); nothing else. `tests/fixtures/config.json`
  was recorded again: exactly that key. The letter's rewards and notices are level data in
  `ch5.ts`; the banner's 6 px (`BANNER_CLEAR`) and its two lines are local to `words.ts`.
- **Expected lock changes.** The number lock (above). The playtest and the saves change on purpose
  at 5.4: 'first' writes the honest letter (`named` where it was `necessity`, Standing 2 lower from
  5.4 on, 33 to 31 in the recorded baseline, still under FAIR 35 as before; its Mini time 1 s
  longer: four taps); 'random' writes the half-honest one (Grace 2 lower from 5.4 on, 69 to 67,
  the final 73 to 71, still at or over HIGH 70); in both the envoy's new line adds a few seconds of
  dialogue, which shifts the seeded stream of later scenes a little. 6.2 now pays +2 in a run
  whose rumour took two slips or more (about one run in seven at skill 0.7): the report then reads
  `Rumour:won(rough)` and Supervillained is 1 lower from 6.2 on (the 99 cap of the dream and 8.3's
  +25 absorb it; 90 at the exit is never in doubt in the baselines). The saves gain
  `flags.letterTone`. No pixel capture changes (`story-5.4` is the letter's start, unchanged;
  `story-6.2` is the walk). The screens' `mg-rumour` (the paper 2 px lower sideways) and
  `mg-rumour-won` (THE WHOLE OFFER over the heading's place after one slip) change, and
  `mg-rumour-rough` is new (two slips: IN ORDER, AT LAST on the yellow plate); the letter's captures
  do not change. `npm run smoke -- keys` also checks that the keys' letter (WERE COMPELLED, OUR DEBT
  TO VENICE, PENITENT) reads half-honest and that the keys' rumour ends clean on a one-line plate.

### 7. The review, and the checks

An adversarial review of the whole change (three reviewers by area: the frame and the beat games;
the action games, the layouts and the view; the word games, the scripts and the docs), each finding
then checked by a second reader who tried to refute it. Four were confirmed and are fixed:

- **A double tap in the rumour was a slip** (subsection 6): a placement now holds taps and confirm
  keys for `STORY.CHOICE_GUARD` while the list reflows; `tests/wordGames.test.ts` plays a player who
  double-taps every right piece and finds no slip (and fails without the fix).
- **The beat figure stood still through the count-in** (subsection 3): its standing poses read the
  beat clock, negative until the first beat, where a looped animation holds its first frame. They
  now loop on the seconds since the game started (`poseClock` in `ui/minigames/beatFigure.ts`,
  tested for the three armoured sheets).
- **The phone-test line on the view's floors** named the old 384-px Android at 1.5 as changed
  upright; it is changed only held sideways (`docs/PHONE_TESTS.md`).
- **4.1's `source` did not name the melody**: it now names the plainchant (mode 8, the Liber
  Usualis, 1961, p. 885, as transcribed at GregoBase, chant 2923; melody only) and marks its
  measuring to the beats ADAPTATION; 4.3's names the rowing's horn and drum with the rowing.

Also done after the review, from the notes it left open: SQUIRE's rowing's second tap after its
last beat could reach TRY AGAIN / GO ON (subsection 2: `STORY.MINI.RETRY_DELAY` 1.2 to 1.7; the
buttons' `live` takes a hair's slack, its clock being a sum of fixed steps), the tug's painted
layers are reduced as the bridge's sky is (subsection 5), and 6.2's pieces follow the chronicle's
order (subsection 6). 6.2's `source` says ADAPTATION once.

The checks, on the finished tree: `npm run build`; `npm test` (102 files, 1667 tests); `npm run
smoke -- keys progress menus controls` and `-- 4.1 4.2 4.3 5.2 5.4 6.2 7.1 7.7` (then 6.2 and keys
again after the rumour's order); `npm run smoke:greenzone` (its narrow page is now 160 x 568);
`npm run playtest` (every sub-level finished, no page error, every level from 2 to 8 over 150 s of
action, level 5 at 290 s), and level 4 at `--difficulty crusader --skill 0` (4.1 lost, TRY AGAIN,
won; 4.3 lost twice, then GO ON) and at `--difficulty squire` (both won); `npm run screens --
minigames` upright, sideways and on a 16:10 tablet sideways (320 x 198), looked at; `npm run lock
-- check`: the 51 captures identical, the playtests and the saves changed exactly as subsections 4
and 6 expected (`docs/baselines/README.md` lists each difference), then recorded again.

## The city laid out as a city (the owner)

The owner, on the environments: the art (made with ChatGPT) works, the weak part is where things
are placed on the maps. The city of 7.1, 7.4, 7.5, 7.8 and 7.9 (`city` in
`content/maps/storyMaps.ts`) was the first stage laid out again with the art it already had: no new
sprite, frame or rule.

- **What was wrong**: houses one by one on an empty square of paving, stalls in rows like fences,
  stubs of wall in the middle of the streets, and a paving motif (`structureStoryRows`) that the
  floor design covered anyway. The floor design itself had loud squares of mosaic and rug, which the
  vibrant bank draws dark magenta.
- **The new plan** (same size, 34 x 36; north-west to south-east): the palace's halls in a range
  with a court garden, a portico of columns before them and a marble forecourt with a fountain,
  behind its precinct wall with the gate (Q at (9, 7), as before); the forum of the carved column
  ('5'); the Hippodrome, a sand track round a spina of columns and bronzes ('7'), its east tiers
  the old walls, two thick, with a gatehouse; the square of the Hercules ('1'), marble with a
  colonnade on two sides; the Great Church's domes west of it ('0'); the Mese, a sand street from
  the east sea gate (the start) north, then west past the market's stalls ('3'); Niketas's
  quarter (his doorway '9', a flagstone courtyard, the house at (8, 18)); blocks of houses
  with yards and lanes south of the Mese; the warehouses, the stalls and a small church by the sea
  on the harbour street; the quay inside the sea wall, its two gates and two piers; an east
  quarter of houses round a fountain court. The rows are written out (no `structureStoryRows`), so
  the Tiled import can write them back too.
- **What was kept** (each checked before the map went in, then by the tests, the smoke run and the
  playtest): every marker where it was (S, 0, 1, 2, 3, 4, 5, 7, 8, 9; the unused '6' is gone), the
  gate at (9, 7) that hides 7.5's Doge's old spot (`tests/clearNear.test.ts`, where he is placed for
  each chest), the house at (8, 18) the 7.8 pilgrims wander against (`tests/wanderActor.test.ts`),
  the stall at (18, 15) beside '3', every literal spot of the scripts (Watson by the sea gate, the
  chests, the woman at the stall, the 7.8 family, Jack's straight walk from (4.5, 19.5) to
  (7.5, 16.5), the girl's way home, 7.9's start and the lamp at (4.5, 20.5)), the open ground round
  the Hercules, and 7.5's fire: Zampanò's way from '3' to '2' to '9' (16.6 tiles) stays at least
  four tiles from the fire's start at '1'. The 7.5 Doge, placed by `inSightNear` from wherever
  the last chest leaves Zampanò, was measured again on the art (both banks, every facing and idle
  frame): of the 893 places the test checks, none leaves more than 11% of him covered (0.3% on
  average). No tree stands in Niketas's courtyard, though 7.4 names a fig tree there: 7.5's woman
  finds it gone after the fire, and the stage is the same before and after it (as on the old map).
- **The floor design** (`floorDesigns["7:city"]`, the same in both banks) was made again from the
  plan, not carried (`npm run floors` keeps a tile's old material where its ground did not change):
  cobble for the streets (490 tiles), sand for the Mese, the Hippodrome and the harbour street
  (195), flagstone for the forum, the church's court, the courtyard and the quay (104), marble for
  the forecourt, the square and the church by the sea (93), brick under the market's stalls, planks
  on the piers and grass under the trees; no mosaic and no rug. Edges and frames follow the
  delivered rule (`scripts/floors/carry.ts`); 41 tiles take fewer edge lines than the rule asks,
  where the zone's atlas has no such frame (grass and planks have none, one-tile strips of brick).
  A later `npm run floors` finds it matching its map.
- **What it changes in play**: fewer open tiles (658 reachable, from 861), so the stage lays 31
  treats where it laid 40; the scenes' lengths move with the new streets (see the baselines).

## The big Constantinople (the owner)

The owner, on the city laid out again at 34 x 36 ("The city laid out as a city"): poorly designed,
repetitive (more variations, better images), small ("a city like Constantinople should be huge,
important elements should be better designed and highlighted"), and less playable. This supersedes
that entry for the `city` stage of 7.1, 7.4, 7.5, 7.8 and 7.9; the other stages are unchanged.

- **Buildings bigger than a tile** (`systems/world/buildings.ts`, `entities/building.ts`,
  `World.spawnBuildings`): a stage may list `buildings` (`StoryMap.buildings`: a kind and the back
  corner of its footprint). The footprint stays '%' (Ground.Wall) in the rows, so collision, BFS,
  the autopilot, the apron, the masonry edges and the Tiled round trip see a wall and need nothing
  new; no wall block is drawn on it. What it looks like is one drawing (`building_<kind>`), cut into
  16 px columns, each an entity sorted at its own stretch of the footprint's front edge (pulled back
  `BUILDING_BACKOFF`, 0.75 of gx + gy, never past the column's middle; sort points on whole screen
  px), so the dog walking round a building of any shape is drawn in front of it or behind it rightly
  (`tests/buildings.test.ts` sweeps the shapes 1x1 to 7x3 and finds no clear case drawn wrong). A
  building fades whole when a column drawn after him covers at least `OCCLUSION.BUILDING_MIN_COVER`
  (8) px of his box's width; a column never fades alone (no clear stripe through it), and a sliver
  of one at his edge, as he walks pressed along a face, fades nothing (it made the whole building
  pulse). The drawings
  come from the art bank's city atlas (`ch07_constantinople-buildings.png`, the zone's `buildings`
  supplement in both manifests: not a zone frame, so the 104-frame contract of the zone atlases is
  untouched) or, where a bank has none, a placeholder box; they are packed on their own page
  (`level-buildings`) only for a stage that has buildings. 7.9 swaps the bronze Hercules for its
  empty pedestal (`World.replaceBuilding`, same footprint). The Green Zone edition ships only its own
  zone, so it never builds or ships the city's atlas.
- **The catalogue** (93 kinds): 32 landmarks, each drawn once and outlined in ink so it reads
  against the houses (the Great Church 6 x 6, Hagia Eirene, the Boukoleon palace on the sea wall,
  the palace halls and the octagon, the Pharos, the Chalke gate, Justinian's horseman, the Milion,
  the Senate, the porphyry column of the Forum of Constantine, the carved column of the Forum of
  Theodosius and its basilica, the Hippodrome's tiers, curved end, imperial box, the gate under the
  four bronze horses and the spina's monuments (the walled obelisk, the serpent column, the obelisk
  of Theodosius, the seated Hercules and his empty pedestal), the sea walls' towers and curtains,
  the mosque at Perama, Niketas's house, the aqueduct of Valens, three churches) and 61 houses (1 x 1
  to 3 x 2, tall and low: walls of brick, of banded stone, of plaster; tile roofs, terraces, domes,
  balconies, loggias, shops, a market hall, warehouses, sheds, a cart shed, yards), drawn by
  `scripts/city_art.py` (development only) in both banks (removed on 2026-12-14: the buildings show
  as labelled blocks until ChatGPT's drawings arrive, "Art from ChatGPT, maps by Claude" below).
  Every drawing stood on its whole
  footprint and rose at least 4 px at every edge of it (a plinth, a step, a wall, a fence), so no
  ground showed where he cannot walk and no margin looked walkable (the generator refused to write
  otherwise; `tests/cityPlan.test.ts` checked the cover in both banks); a door is a closed door, an
  arch a dark vault, never a void that reads as a way through. The landmarks stand above the
  houses round them (the Great Church a broad, low cascade of half-domes under its great dome, the
  most massive building of the city; the columns, the Pharos and the obelisks the tall marks to
  steer by), except the palace halls, held to a 100 px frame: taller, they hide the places 7.5's
  Doge is put by `inSightNear`. Each landmark's height is the generator's `LANDMARK_TOPS`; the
  catalogue's own height is only the placeholder's.
- **The plan** (96 x 72, `content/maps/storyMaps.ts` and `content/maps/cityPlan.ts`, written by
  `scripts/city/` (development only: the seeded layout, its writer into the sources and the floor
  design's writer into both manifests; docs/CITY.md says how to run them)): the Marmara at the top of the screen,
  the Golden Horn at the bottom left, the Bosphorus at the left. The Great Palace by the sea (the
  Boukoleon and its harbour, the Pharos, the halls on their terraces round a garden, the
  processional way down to the Chalke); the Augustaion, a marble square, before the Great Church
  and Justinian's column; Hagia Eirene in the Acropolis garden; the Hippodrome, a sand arena 9
  tiles wide and 24 long round its spina; the Mese, 7 tiles wide between flagstone porticoes, from the
  Milion west through the oval Forum of Constantine (the porphyry column, the Senate) and the bread
  market to the Forum of Theodosius (the carved column, the basilica); the Marmara quarter south of
  it (streets 3 to 4 wide, the Myrelaion, a fountain court, the harbour of Sophia); north of it the
  Sphorakion with Niketas's courtyard and gate ('9'), the Makros Embolos (a colonnaded market street
  down to Perama), the Italians' lanes and the aqueduct; the Golden Horn's wall, two deep with
  towers, seven gates and the quay outside it with its piers, galleys and stores, and the mosque.
  660 buildings; every walkable tile (3,662: 3,557 open, 105 under props) is reachable from the
  start; the streets are 3 wide or more, so no one snags in a one-tile lane. The houses (573, of 59
  kinds) fill every block by a seeded packer that puts low houses and yards where the street is
  behind them and tall ones on the street fronts, shops on the market streets, and within 3 tiles
  of a landmark only houses under its eaves; it draws every kind of a size about as often as the
  others (none more than 1.25 times its size's mean: of the 22 houses 3 x 2, 4 or 5 of each kind,
  of the 12 houses 2 x 3, 2 or 3) and never puts the same kind beside its neighbour. The houses the
  scenes stand by (the palace's west range by the Boukoleon harbour, the Marmara quay street, the
  Sphorakion) keep the footprints they were staged on; their kinds are chosen by hand for that
  balance, none beside its own kind, while the houses a test measures keep the kind they were
  staged with (the house over the Marmara street's edge, the lane's tall house and the yard by
  7.9's lamp) and the Doge's places by the harbour stay in sight (`tests/clearNear.test.ts`); the
  house Jack drags the girl to is the low 3 x 2, under St Theodore's eaves, and the house in front
  of 7.9's lamp a low one too, so the lamp shows from the scene's start. Only eight houses, all
  placed by hand, stand above a landmark's eaves: in the palace's west range, beside the palace
  halls, whose eaves, 40 px, leave no house of their sizes under them. The plan reads the houses'
  heights from the city atlas (a frame's height less its footprint's diamond), so they cannot
  drift from the drawings. The landmarks are
  set off: a forecourt before the face each shows the street (the Great Church's narthex, the
  Senate's portico, the Chalke's doors, the Milion's arch, the churches, the aqueduct's arcade,
  the Hippodrome's outer arcade), except St Theodore at the 7.8 crossroads, whose front is the
  house Jack drags the girl to. The ground says where to go: the
  processional way and the Mese are a herringbone band between flagstone porticoes, the squares
  marble ruled into panels by bands of quay slabs, a mosaic medallion before the Great Church,
  rings round the columns, gravel walks in the gardens. 105 props dress the squares, the Mese,
  the markets, the gardens and the quay (colonnades, stalls, crates, statues, fountains, palms,
  trees), set by hand in the plan where they frame a way, never in one (`dress_problems` checks
  the scenes' places and lines stay clear). ADAPTATION: the plan follows the city's districts
  and monuments in their real order, squeezed; the Senate on the forum's south rim, the stores
  outside the Horn wall and the mosque on the shore are placed for play.
- **The scenes on it** (`content/campaign/chapters/ch7.ts`): 7.1 starts on the Horn's quay, the
  three looks the walls before the towers, the roofs from the quay, the domes from the Acropolis
  garden; 7.4 starts at the Perama landing ('S') with Watson, Niketas in his gateway; its looks are
  the Boukoleon's forecourt ('8'), the Hercules ('1'), the carved column ('5') and the courtyard
  inside the gate; 7.5 carries the chests across the Boukoleon's forecourt, the last by its harbour,
  where the Doge's galley lies (the Doge placed by `inSightNear`, as before), then from the bread
  market ('3') leads the woman along the Mese, past the porphyry column ('2'), up the Sphorakion
  street to the gate, while the fire comes up the Embolos from Perama ('6', where the mosque is):
  the August 1203 fire, which began there; 7.8 looks at the Great Church ('0') and the Hippodrome
  ('7'), then plays the oath at the crossroads outside Niketas's gate (everyone within 5 of the
  player's gx - gy, so the narrowest screen shows them all; `CITY_SPOTS.oath`); 7.9 starts at the
  same crossroads the morning after, the lamp in the street, Aleaume up the street beside it (in the
  open: behind the lane's tall houses he was hidden; `tests/clearNear.test.ts` measures the
  drawings' pixels over him; both moved up the street by the gate with the labelled blocks, "Art
  from ChatGPT, maps by Claude" below), and the Hercules is an empty pedestal.
  This answers the two lines the old stage could not show (docs/BACKLOG.md): the empty pedestal,
  and the palace by the sea.
- **Followers on a big map** (`Actor` `follow` with `trail`, `STORY.TRAIL`): 7.4's Watson and 7.5's
  woman walk the player's own trail (a point every 0.5 tiles, the last 96) where the way straight to
  him is not clear, so they come round corners and through the courtyard gate after him instead of
  pressing against a wall (`tests/followTrail.test.ts`); where the way is clear, or none of the trail
  is reachable straight, they follow as any follower. A point reached is dropped with everything
  laid before it, so a follower whose body is wider than his (the woman's) is never sent back along
  the trail where his newer points hug a wall too closely for her. Followers elsewhere are unchanged.
- **Leading the woman home** (7.5, `STORY.LEAD_HOME`): the walk to the gate is done when she is
  with him there (within 2.2 tiles), not when he alone reaches it; when she falls more than 6
  tiles behind, the goal pointer shows her (SHE IS BEHIND) and he is told once that she cannot
  keep up in the smoke. On the long Mese a running dog would otherwise arrive alone and the scene
  go on without her. Never a walk that cannot end: should she not come while he waits
  `STORY.LEAD_HOME.WAIT` (6) seconds at the gate, she comes out of the smoke beside him.
- **The floor design** (`floorDesigns["7:city"]`, both banks, made again from the plan): cobble for
  the streets, herringbone (the zone's hatch) down the middle of the Mese and the processional way
  with flagstone porticoes either side, marble for the palace's forecourt, the Augustaion and the
  fora, ruled by bands of quay slabs, mosaic round the Milion and the porphyry column and in the
  medallion before the Great Church, flagstone forecourts before the landmarks, sand for the arena,
  brick under the Embolos's porticoes, quay stone outside the Horn wall and on the harbours, planks
  on the piers, earth for the alleys and the wall street, meadow and gravel walks in the gardens;
  where the zone's atlas has no frame for a tile's edges (hatch, quay, meadow and planks have only
  the plain frame: 542 quay, 206 meadow, 198 hatch and 50 planks tiles, 996 of the 3,662, the same
  in both banks; no brick tile is approximated) the nearest frame stands in, with a hard edge.

## Art from ChatGPT, maps by Claude (2026-12-14)

The owner decided that no art is generated by code any more. ChatGPT draws all the art from a brief
(written by Claude, with an importer that brings each delivery into the game); Claude makes the
maps. Until a piece of art arrives, what is not delivered shows as a placeholder that is clearly
temporary: a building, as a plain block of its exact size with its name on it.

- **The city's code-drawn art removed.** `scripts/city_art.py` (5,164 lines of Pillow and NumPy that
  ray-cast every building kind, "The big Constantinople" above), its output
  `ch07_constantinople-buildings.png` in both banks (93 frames each) and the zone
  `ch07_constantinople`'s `buildings` entry in both manifests are gone; every other byte of the
  manifests is as it was (the current bank's CRLF lines, the vibrant bank's LF; checked by a byte
  diff: one contiguous deletion each). They were the largest piece of art made by code, and the
  decision rules them out. They are deleted, not moved to `art-archive/` (which keeps delivered art
  that newer art replaced); the history keeps them (commit `ba987ef`). The loader still reads a
  zone's `buildings` atlas: a delivered one comes back that way (ASSETS.md).
- **The labelled blocks** (`core/assets/placeholders/buildingArt.ts`, `drawBuildingPlaceholder`):
  every building kind no bank draws is its footprint's diamond extruded to the catalogue's height,
  in the drawings' frame contract ((a + b) * 16 wide, h = height + 8 (a + b), anchored at the
  footprint's front vertex at its bottom): flat faces (a light top, a mid left face, a darker right
  face), a 1 px dark outline round it and along the top's front edges, the landmarks in one warm
  tint and the houses in one cool tint (the same in every zone and bank, `BLOCK_TINTS`), and the
  kind's name on its front in the game's pixel font (Press Start 2P, read through
  `PixelFont.inked`), split into words and wrapped onto as many lines as the walls hold, a word
  longer than a line broken, as much as fits (a 1 x 1 house reads H11 / A, a low shed LOW). No
  texture, no windows, no detail. Every column stands on the footprint's front edge, stepped as the
  ground tiles are, so the block is the footprint: no ground shows where he cannot walk and no
  invisible wall stands off it (`tests/buildings.test.ts`).
- **Their heights.** `BUILDINGS`' third argument, which was only the old placeholder's height (it drew
  its walls at 0.6 of it), is now for all 93 kinds the height the removed drawings stood above
  their footprints (the frame's height less the footprint's diamond, h - 8 (a + b), the drawn top
  z + 2), recorded from the vibrant manifest before it went (the two banks had the same shapes):
  the Great Church 155 (from 210), Justinian's column 182, the palace halls 44, the houses 17 to
  98. So every block's frame is the size its drawing's was, and what is measured on frames stays
  as it was: the columns' sort points, which building fades over Zampanò, where `World.hidesSpot`
  places the 7.5 Doge. `scripts/city/plan.py` reads the houses' heights from the catalogue (and
  checks every kind's footprint and landmark flag there against its own) instead of the atlas;
  regenerating the plan (`plan.py`, `write.py`, `floor.mjs`) gave `storyMaps.ts`, `cityPlan.ts` and
  both floor designs byte for byte (before the re-staging below).
- **7.9 re-staged, two spots.** A block is fuller than the drawing it stands in for: a flat roof at
  the drawing's highest point (a yard's tree, a dome's top) where the drawing had sky. Measured on
  the blocks' pixels with the same rule as before (a column drawn after them covering their box,
  `tests/clearNear.test.ts`), 7.9's opening had broken: the lamp in the street (46.5, 49.5) was
  hidden whole behind the yard (49, 52), and Aleaume (47.3, 48.4) to the waist (32 % of his box)
  behind the yard and the 3 x 2 house (51, 52). The lamp now lies at the mouth of Niketas's gate
  (45.1, 49.5), Aleaume up the street from it (45.8, 47.6), both uncovered (the plan's spots,
  `CITY_SPOTS.lamp`). The thresholds are kept (Aleaume under 10 % covered; the lamp under 10 %,
  from 20 %) with the old places' contrast: the lane's house still covers his first place whole,
  his place with the drawings over 25 %, the lamp's over 90 %. When the city's drawings are
  delivered, the test measures them instead (it fails while a bank has an atlas and it reads the
  blocks) and 7.9's start is looked at again.
- **What the checks show.** `npm test`, `npm run build`, `npm run smoke -- 7.1 7.4 7.5 7.8 7.9` and
  the city's screenshots (`world-7.1-*`, `c7-period-words`): the city as labelled blocks, nothing
  missing, no magenta. The locks' three city captures (`story-7.1`, `story-7.5`, `story-7.5-fog`)
  show the blocks now and 7.9's playtest rows follow the lamp's new place: they are to be recorded
  again after a `npm run lock -- check` in which the differences are traced (not done with this
  change).
- **What is still made by code**, and stays until its replacement arrives, level by level (the
  first is level 3's Venice); no generator is run again, and each goes with the art it made:
  - drawn at run time, always shown: the exit thresholds (`environmentLandmarks.ts`
    `drawExitLandmark`: 10 styles, NE and NW, back and front, 40 variants), the knight's kit pieces
    (`placeholders/storyArt.ts`), the One-Dog Band's things (`ui/story/band/bandArt.ts`, the Book's;
    `bandWorldArt.ts`, the stage's), the mini-game boards (`ui/minigames/`: the boat's dusk sea,
    fleet and hull, the bridge's tower, ship, bridge and axe-man, the ladder and its stones, the
    tug, the beat box, the word games' paper, Zampanò on the beat board, the retry and result
    banners), the HUD's meter icons (`hudTear`, `hudMask`, `hudHalo`), the small sprites of
    `placeholders/items.ts` (rainbow, thought, waves, sparkles, stars, the dog's face, the pee and
    bark icons, drops), the shadows (`critters.ts` `drawShadow`), the walks' markers (sight cones,
    goal and combat rings, flames, the hide ring), the effects (particles, popups, bark waves, the
    digestion bubble, the magnet rings, the exit marker, a treat eaten and a poop), and the
    interface (HUD, menus, screens, touch controls, the logo's glyphs, the title's lights, the
    NOW!, the screen and visor overlays);
  - fallbacks, shown only when a bank or a file fails: the tiles and props
    (`placeholders/tiles.ts`, `props.ts`, `storyArt.ts` `drawStoryTile` and `drawStoryProp`), the
    characters (`critters.ts` `drawCritter`, `cast.ts`; every character has a delivered sheet), the
    head gear (`headGear.ts`), the war horses (`steedArt.ts`), the story items' strips
    (`drawSpecial`), and the pole, fountain and exit flag of the boot atlas (the level atlas
    replaces them);
  - delivered as PNG files but made offline by scripts still in the repository:
    `scripts/paint_terrain_art.py` (all 30 terrain atlases, `<zone>-terrain.png`),
    `scripts/recolor_environment_atlases.py` (the vibrant bank: the 15 zone atlases recoloured from
    Color Ink v1, and its report), `scripts/export_gate_art.py` with `scripts/renderGateArt.mjs`
    (the `gate_0` and `wicket_0` cells of all 30 zone atlases, drawn by `drawCityGate` and
    `drawGardenWicket`), `scripts/draw_world_art.py` (11 world-prop strips: the fortune, falcon,
    stag, transport horses, war horses, sand bucket, great helm, bee, tear, mask and halo; and
    `minigame-art/zara-masonry.png` and `golden-horn-skiff.png`) and
    `scripts/paint_character_completion.py` (Watson's diagonals, the 17 supporting-cast sheets, the
    6 combat sheets).

## Bullied, Zampanò barks back (the Green Zone, 2026-12-14, the owner)

The owner: "Zampano shouldn't block when bullied, he should be able trying to bark back." In the
walk (1.0) a bully's hold froze his bark with his legs: the band's fright (`scared`, 2.4 s) and
Bagnaskiz's bump (`hurt`, 0.35 s; 0.6 s when its cost empties the hunger bar) both made him
uncontrollable, and the bark asked for `controllable`. A press then was thrown away, his facing
stayed where it was (a bump from behind was answered the wrong way), the bark did not touch the
band, and the BARK button's ring said "ready" all along. Changed in the Green Zone's files only
(`zampano.ts`, `actor.ts` and the story's fights, `story/walk/combat.ts`, are untouched; the
story's bark never asked for `controllable`):

- **The rule** (`systems/greenZone/threatLogic.ts`, pure, tested): `barkAllowed(state,
  controllable, cooldown)`: off the cooldown, and free to act or only flinching or frightened
  (`hurt`, `scared`: the bully's holds; `hurt` also follows a life lost to hunger alone, and a bark
  ends that flinch too, harmlessly). Peeing, squatting, drinking, fetching and the exit still hold it. The bark replaces
  the hold (`bark` does not lock), so **a bark frees him at once**: no more trembling, his legs and
  facing back. A dog who never barks is frozen exactly as before (the fright's length is still
  `SCARE_TIME` then: `AmbushDirector.scareLength` with no cut).
- **The aim**: while a bully holds him, or while the band circles him, the bark first turns him to
  the nearest bully in reach (`barkAims`, `nearestBully`: the pug within `BARK.RANGE`, the band
  within `AMBUSH.BARK_BACK_RANGE`), as the story's fights help thumbs (`faceNearest`). Free, he
  barks where he faces, as before. Tested: turned that way (8 facings), the cone always reaches it.
- **The band hears it** (`Ambush.barkBack`, called by `Threats` through the `BarkedBand` hook):
  in the rush or the fright, each member within `BARK_BACK_RANGE` 3.6 tiles (their circle widens
  to 3.4) and `BARK_BACK_HALF_ANGLE` 0.975 rad (the cats' widening of the bark) is pushed off
  (`BARK_BACK_KNOCK` 3.2 tiles/s, the story's bark knock), flinches `BARK_BACK_FLINCH` 0.3 s (its
  `hurt` clip, a red flash, no bark meanwhile; a squat is cut short, its pile already down), and
  its next pile waits `BARK_BACK_HOLD` 0.5 s more. Each bark that reaches one cuts
  `BARK_BACK_CUT` 0.6 s off the fright (`AmbushDirector.barkBack`; one in the rush counts in the
  fright, and freezes him that much less), never below `SCARE_MIN` 0.6 s. A "YIP!" in the
  member's colour and the bark's hit sound at its pitch (`bandFlinch` event; no new file, so the
  test edition's list is unchanged). Measured (tests/barkBack.test.ts, the smoke): three barks at
  the cooldown end the fright in about 1 s with 1 or 2 piles instead of 6. Kind, maybe too kind:
  the numbers are on the list to play by hand (BACKLOG, the Green Zone ambush).
- **Presses are kept**: the walk takes a BARK press only when the bark can go; one made in the
  cooldown or a pee stays in `Input` (`INPUT.ACTION_TTL` 0.25 s) and barks as soon as it can,
  instead of vanishing. Scene changes still clear it.
- **The BARK button's ring** reads the same rule (`barkReadiness`): empty while a pee, a squat, a
  drink or a fetch holds the bark, full when frightened or bumped (he can bark).
- **Checks**: `tests/threats.test.ts` (the rule for every state, the ring, the aim, the nearest
  bully), `tests/ambush.test.ts` (the cut, in the rush and the fright, the floor, ignored outside),
  `tests/barkBack.test.ts` (the real Zampano, pug and band: a bump from behind answered and hit, a
  press kept through a pee and the cooldown, the fright unchanged with no bark, shorter with barks),
  `npm run smoke -- walk` (frightened, a bark frees him and reaches them; three barks: 1.08 s, 2
  piles; bumped from behind, the bark in the flinch turns him and hits), `npm run smoke:greenzone`,
  `npm run screens -- ambush m4` (a new shot, `g-ambush-barkback.png`: WOOF!, his colour back, a
  YIP! over the one reached). The number lock records the seven new `AMBUSH` keys.
- **The pixel locks** (not run with this change): the ring now dims while he pees, squats, drinks
  or fetches, so `gz-pee` (shot mid-pee) changes, and `gz-poop` and `gz-cat-ball` may (if the
  squat or a fetch is under way at the shot); `gz-attack` should not (its presses come after a
  `faceToward`, off the cooldown; a press in a bump's flinch, once dropped, would now bark) and
  `gz-ambush` does not press BARK. To be checked (`npm run lock -- check pixels --only
  gz-digestion,gz-attack,gz-ambush`) and recorded with a note in `docs/baselines/README.md`.
  Playtest and saves cannot change (1.0 is not autoplayed; nothing saved changed).

## Level 3 on the real Venice: three stages, its scenes re-staged (2026-12-14, the owner)

The owner: the maps are coded "with good assets placement and map structure as to have a good
walkaround, exploration, action", shaped on the real places where it is possible (Venice, Zara and
Constantinople first), and the art is drawn by hand from that structure, never by code. Level 3 is
the pilot. Its stages are laid out by `scripts/venice/` (`plan.py` the plan, `catalogue.py` the 72
building kinds, `lido_trace.py` the Lido's shore from OpenStreetMap, `write.py` the sources; run
with `python3 -I`, never by hand; docs/VENICE.md). Every building is a labelled block until its
drawing is delivered (no art made by code, the section of 2026-12-14 above). The decisions, as they
ended up:

- **D1 Three stages for five.** `venice` (40 x 78, rebuilt, same key: the Castello shore and San
  Marco, the Piazza, the Doge's palace, San Zaccaria, the Arsenale's gate; the ships at the Molo),
  `stMarks` (22 x 26, new: inside the Basilica) and `lido` (72 x 44, rebuilt, same key, in
  `content/maps/errands/level3.ts`: San Nicolo, the camp, the landing, the market and the council
  awning on one island). `lidoCamp` and
  `lidoLanding` are gone, with their floor designs in both banks. The scenes that used them play on
  the `lido` from a named place (`setStage('lido', { at: L.NICOLO })`, `L.MARKET`).
- **D2 Compass.** `venice` and `stMarks`: north = -i (up-left), east = -j (up-right). The `lido` is
  turned 28 degrees (its axis runs at bearing 28): -i the island's axis to the NNE, -j the
  Adriatic, +j the lagoon, so its shores run along the grid and the landing faces the camera.
- **D3 Buildings bigger than a tile** for every landmark, house, pavilion and ship (the city's
  engine). Each kind names its zone (`BuildingDef.zone`: the city's `ch07_constantinople`,
  `ch03_venice`); a ship or a boat is a water building, its footprint on '~'
  (`buildingProblems(rows, placements, zone)` refuses another zone's kind and a ship on land;
  `tiled:import` refuses a map whose footprints no longer match, naming the building).
  `buildBuildingTextures` packs each zone's delivered drawings on a page of their own.
- **D4 No new prop letters, no new native frames.** Level 3's props keep their letters.
- **D5 The hand-over, changed.** The design put 3.2's hand-over goal on the marshal's own spot
  (`MARSHAL`, where `addActor` puts him: the old goal was '9' while he stood elsewhere). Played,
  Zampano coming from the camp (up-screen) reached it from behind and stood hidden behind the
  marshal for the three lines that follow (the screenshots of 3.2 played by the autopilot). The
  goal of both THE MARSHAL walks is now the landing's start S, in front of him (30 px below him on
  screen), radius 0.6, labelled THE MARSHAL: he is reached where the tableau has him for every
  other line.
- **D6** 3.4's gangplank is marker '7', a one-tile timber stub off the main jetty beside the Doge's
  moored galley (`scripts/captureExitLandmarks.mjs` shoots it there).
- **D7 3.3 in the church**, and the end of 3.4 there too. The church itself is sourced (the envoys
  ask the people in Saint Mark's, Villehardouin p. 7; they weep, pp. 7-8); the chant, the crowd's
  noise and the spreading tears are ADAPTATION; where the ambo stands is CONJECTURE.
  **Re-staged after the screenshots**: the design's crowd and envoys (men three times a dog's
  height, faded for Zampano only) stood in front of the marshal and hid him whole while he spoke.
  The dogs now keep a lane down the crossing (h = i - j from 0 to 2: S, the marshal '7' moved to
  (12, 10), off S's way to '2', and '2'), the envoys and five Venetians stood in the nave beside it
  (h -3 and -4, toward the west door), the sixth and the cantor by the ambo (h 6). A new test holds
  it: no man stands in front of a dog who speaks in his scene covering a quarter of him
  (`World.hidesSpot`'s rule; `Level3Spot.scenes` says in which scenes a man stands, so the seller's
  waypoints and another scene's crowd do not count). It also moved the bread seller's last place
  (`SELLER_AWAY`) east along the road, out of the council's way. **Re-staged again after the
  verifiers** (the section "Level 3 after its verifiers", below): that crowd stood in a pile, seven
  of nine men covering one another; five Venetians now stand round the crossing at places of
  their own (`CROWD`), and the test holds men against men too.
- **D8 Not drawn in level 3**: the clock tower, the Library, the Procuratie Nuove, the Bridge of
  Sighs, the bronze horses (not yet taken), an Arsenale tower (no source), the Molo's columns (left
  to 4.1 and 6.3).
- **D9 Both banks identically.** The floor designs of the three stages are the same in both banks
  (tested); the drawings to come go into both banks as one drawing.
- **D10 Heights.** A kind's height (px above its footprint diamond) is wall + roof; its frame is
  w = 16 (a + b), h = 8 (a + b) + height, anchored at (16a, h); a + b <= 12 and height >= 12
  (tested).
- **D11 Scale.** A storey is 18 px, a roof 12 px. The cast is out of scale and stays so: a man is
  about 93 px, five storeys, about 10 times the buildings' scale; Zampano 30 px. Raising the
  buildings tenfold would fill the view with one wall.
- **D12 Certainty.** Every kind and floor of the brief carries KNOWN (a source states it), LIKELY
  (inferred from sources or survivals), CONJECTURE (a reasoned guess) or ADAPTATION (invented).
- **D13** Until the art is delivered the floor designs name existing frames only; the Lido's
  battalion pitches are `sand` (and a `pitch` floor takes the sand's terrain details) until every
  essential `floorArt_pitch_*` frame is delivered: then plan.py draws them as pitch, and the art
  importer makes the designs again (below).
- **D14 Attribution.** Two things were taken from OpenStreetMap, both by hand at planning time;
  nothing is fetched or loaded by the game:
  1. one coastline: the outline of the Isola del Lido (relation 2681475, Nominatim's polygon, kept
     as returned in `scripts/venice/osm/lido.json`), which `scripts/venice/lido_trace.py` traces
     into the `lido` stage's frame; plan.py narrows the island toward its north tip after it
     (CONJECTURE) and places San Nicolo on it;
  2. a handful of anchors: where the Basilica, the Doge's palace, the campanile, the campi, the
     rii, the Arsenale and San Nicolo stand, in metres from the Basilica's centre (the table in
     docs/VENICE.md), on which plan.py lays out `venice` and the Lido.
  No street, building outline or other OpenStreetMap geometry is in the stages: their rows,
  buildings and floors are plan.py's own. The repository carries the attribution "Map data ©
  OpenStreetMap contributors (ODbL 1.0)" in `scripts/venice/osm/README.md`, `lido_trace.py`,
  docs/VENICE.md, this section and the header of `content/maps/venicePlan.ts`. The shipped game
  shows no credit: the owner's call (2026-12-14) on whether it should (a line in the GLOSSARY, a
  credits page) was no; the repository keeps its attribution as it is (docs/BACKLOG.md, 6.10,
  closed).

Other changes from the design, each for a reason found in the game or the sources:

- 3.2's source cites Villehardouin **pp. 13-14** for the pilgrims lodged on the island of Saint
  Nicholas (the design had p. 14), and calls the market on the island ADAPTATION (in 3.4's source
  too).
- 3.1's bell is a config number, `STORY.BELL_EVERY` (1.6 s then; 3.2 s since the verifiers: a
  stroke and a CLONG. over him while he follows Pierre through Venice); the berths' walk has no
  squeak (only the LOOK walk keeps it).
- The tableau lists the marshal's THEN ONE OF US IS WRONG too (the test checks every line said on
  the stage against the script, and found it missing).
- `tests/tiledImport.test.ts` keeps its structured-map test on `desert` (not `winter`), and gains a
  Venice whose ship's water became quay (refused, naming the ship).
- `lido_trace.py`'s default anchor is (13, 23).

**Played** (as first played; superseded: the lance's place, the kit's count and the locks are as
in "Level 3 after its verifiers" and "The level 3 pilot, closed" below: the lance at (6.5, 29.5),
the playtest's kit 9/12 over the whole run, the locks recorded in `174065f`).
`npm run playtest -- --from 3.1 --to 3.4`: 4 scenes, none unfinished, flagged 0, page
errors 0; level 3's action time 281 s (3.1 57 s of walk, 3.2 134, 3.3 7, 3.4 82; it was 244 s:
3.1 25, 3.2 133, 3.3 8, 3.4 78), over the 150 s floor. 3.4 at skill 0.4: finished, 89 s, 1
restart, caught 5; at CRUSADER: finished, 92 s, no restart, caught 4 (no caught-and-restart loop at
the follow). The knight's kit: the surcoat hides at the tip of the market's jetty (59.5, 38.5) in
3.2, the lance on the north beach (6.5, 4.5) in 3.4, at least 20 apart (tested); the autopilot,
which follows a kit's scent within `STORY.KIT.SCENT` 7 tiles only, found neither (0/12 over the
run; the old Lido gave it the lance in 3.4). **The locks** (`story-3.4`, `story-3.4-new`,
`story-3.4-globe`, the playtest and save baselines of level 3) differ by design and are to be
recorded again after a `npm run lock -- check` that traces them (not done with this change).

## Art briefs: maps by code, art by the artist (level 3 pilot, 2026-12-14)

- **No art is drawn by code.** Until a key is delivered, a building shows as its labelled block and
  everything else keeps the frame it has today. A delivery replaces them with no code change.
- **The brief** is `docs/art-brief/level3/`: README.md (the rules: geometry, light from the left
  with the +j face lit and the +i face shaded, the three inks and never black, 1-bit alpha, the
  period 1201-1202, the scale, the palette, the attribution "Map data © OpenStreetMap contributors
  (ODbL)"); `catalogue.json` (506 keys); `pages/` (one page per key, by
  `scripts/art/brief_pages.py`); `overview/` (each stage with its buildings as labelled blocks, by
  `scripts/art/brief_overview.py`); `delivery/` (where the delivered PNGs go; git ignores them, the
  delivery as delivered is kept in `zips/`); IMPORT.md (the importer's last report).
- **The game wins** where it and the design disagreed, and `catalogue.json`'s `changes` records it:
  the NW gangplank's posts at back (54, 51) and front (18, 65); the pulley turning 22.5 degrees a
  frame; `bandNote` anchored at (5, 11); the kit and band art in `public/sprites/`, not the banks.
  The catalogue's building entries are kept equal to the code by `tests/artBrief.test.ts`: exactly
  the `ch03_venice` kinds of `systems/world/buildings.ts`, each at `blockFrame` (footprint, height,
  w = 16(a + b), h = height + 8(a + b), anchor (16a, h)), `onWater` = the kind's `water`, `uses` =
  where `STORY_MAPS` places it; only the six `...Dressed` ships are unplaced, on purpose (for 4.1).
  A kind added, resized or moved in buildings.ts is fixed in catalogue.json, then
  `python3 -I scripts/art/brief_pages.py`; a stage changed, `brief_overview.py`.
  `scripts/art/check_import.mts` judges a delivered building by build.ts's rule (the kind's own
  zone, its footprint's width and anchor) as well as by the catalogue.
- **Delivered art is never recoloured or repainted.** A zone's `delivered` list (frame names and
  terrain cells, sorted, the same in both banks) is copied as it is by
  `scripts/recolor_environment_atlases.py` and kept by `scripts/paint_terrain_art.py`. The
  vibrancy report marks a delivered zone (`delivered`, `deliveredFrames`,
  `undeliveredOpaquePixels`, `undeliveredChangedPixels`); `tests/environmentAssets.test.ts` exempts
  it from the whole-atlas ratio and checks only its undelivered part. `--report-only` refreshes the
  report without recolouring.
- **Exit thresholds** come from a per-bank `landmarks` supplement in manifest.json
  (`{ image, frames }`): frames `exit_<style>_<NE|NW>_<back|front>`, each 72 x 68 anchored (36, 60),
  checked when loaded; an unlisted piece keeps its procedural frame. The passage rule: the box
  x 32-40, y 51-62 under 45 % opaque with both pieces, and the front piece's feet box (x 33-39,
  y 56-62) empty (`tests/landmarkArt.test.ts`); the importer refuses a delivery that breaks it.
- **Delivered sprite strips** are listed in `src/core/assets/briefArt.ts` (`BRIEF_STRIPS`, written
  only by the importer). Only a listed sprite loads a file, so the game never asks for a file that
  was not delivered.
- **The importer** (`scripts/art/import_brief.py`) forgives size, soft edges, colours, anchor,
  padding and clipping, and reports each fix. After the verifiers (2026-12-14) it also:
  - clears a flat background: a drawing with no pixel under 50 % alpha, or its border 90 % opaque,
    whose border is mostly (60 %: a drawing may touch its frame's sides) one flat colour, or the two
    greys of a painted checkerboard, each within 24 a channel, has that background flood-filled from
    the border to transparency (`background removed: N px (#ffffff)`); any other ground is refused
    (`no transparent background: deliver the drawing on transparency`). An image model often saves a
    "transparent" drawing on white or on painted checks: before, those went in as opaque squares;
  - takes JPEG, WebP, GIF, BMP and TIFF (converted, reported), a download's names (`sanMarco (1).png`,
    `sanMarco copy.png`, `sanMarco.png.png`), the sheets' short names when they name one key
    (`quay_0_4`: `floorArt_quay_0_4`; `shore_3`: `terrainEdge_shore_3`), and a band strip whole,
    its frames side by side in one PNG named after the strip;
  - keeps a drawing where it was drawn on its canvas only when the canvas is exactly k times the
    frame; any other canvas (a square or 2:3 one filled at will) gives the drawing alone, fitted into
    the box the zone frame's current drawing fills (now its recorded `room`: "Level 3's rooms"), or
    with its base on the anchor's row (before, a canvas of the frame's proportions was scaled whole
    and its drawing floated off the anchor);
  - holds a building drawn too tall for its footprint (more than 3 % of it cut above the frame)
    under "Redraw: too tall" with the height to aim for, instead of importing it with its roof
    clipped;
  - reports each imported frame's palette (its colours, the share near the brief's vibrant ramps
    and inks, black pixels);
  - after new floor frames, makes level 3's floor designs again (`scripts/venice/plan.py --root`,
    `write.py --floors-only --root`): a new frame is used once a design names it, and the Lido's
    pitches turn from sand to pitch once their essential frames are all in (`pitch_ready`).
  It refuses: a file that is not an image (or a PSD, an SVG), an unknown name (with the nearest
  keys), another brief's key, a key delivered twice (the first of its files read, nearest the
  delivery's root, that comes in is used),
  nothing opaque, a busy background, and a closed threshold passage. A band strip goes in only when all its frames are
  delivered. Its `--self-test` delivers made-up drawings of every case into a copy and checks the
  result with the game's own loader.
- **The pages** print every cell's whole key under it (the sheets printed `quay_0_4` once, which the
  importer then refused), say that the first number of a floor key is its phase and the second its
  edge mask (bits 1 up-right, 2 down-right, 4 down-left, 8 up-left), and show each bank's ramps in a
  box of their own with their hex values.
- **The catalogue after the verifiers**: `arsenaleGate` is a plain brick wall across the head of its
  rio with one round-arched water gate, a timber grille and a crenellated wall-walk, the slips'
  roofs behind; no towers (D8: no source for any; CONJECTURE); `sanZaccaria`'s low campanile at its
  back south-east corner, where the shaded flank shows it (CONJECTURE: which corner); the band's
  pulley stands on the tip of the Molo's last pier (`venice`), not on a landing pier.

## Level 3 after its verifiers (2026-12-14)

Two verifiers played and read level 3 and its art brief. What they found, and what changed:

- **3.3's crowd stood in a pile** (seven of nine men covering one another). The five Venetians now
  stand round the crossing at places of their own, `CROWD` in `content/maps/venicePlan.ts` (written
  by `scripts/venice/plan.py`: (10.5, 14.5), (3.5, 7.5), (6, 4), (18.5, 18), (18, 22)), the envoys
  behind the marshal at `ENVOY1` (11.5, 7) and `ENVOY2` (9, 9.5), the cantor by the ambo ('4' at
  (17, 11)), the marshal '7' at (12, 10). `tests/venicePlan.test.ts` holds men against men as it held
  men against dogs: no man of a scene stands in front of another covering a quarter of his box
  (`World.hidesSpot`'s rule; two men a row apart need about 78 px between them). Played (the
  autopilot, screenshots): none of the nine is hidden at any line. The church at the end of 3.4 has
  the same five Venetians round the Doge (`CROWD`): it stood empty.
- **3.4's follow after A GUARD SAW YOU**: Zampano went back to the market and the bread seller stayed
  where the catch had left him, waiting off-screen. A walk's new option `onReset(ctx, w)` (called
  at the end of its restart, `story/walk/walkStep.ts`) lets `followLeader` put its leader back
  where he stood when the walk began, idle and facing the dog, and start his path again: a caught
  follow is replayed whole, from the market, past the guard. At KNIGHT (the default) and skill 0.4
  the autopilot's follow is never restarted; at CRUSADER (the cone fills faster) it is restarted 0
  to 4 times by seed (seeds 5, 2, 1, 3: 0, 2, 3, 4 restarts; the playtest flags 3 or more), where
  before it was restarted once (seeds 1, 2, 3, 5) and walked straight on to the waiting seller. The
  follow is now the same task after a catch as before it; whether CRUSADER's 3 or 4 restarts are
  acceptable is the owner's call, not decided here (docs/BACKLOG.md, section 6).
- **Objectives lingered** on the HUD after their walk, over the lines and cards that follow. Level
  3's scripts clear them (`objective('')`, `DONE` in ch3.ts) after every walk that leaves the scene
  going on.
- **The blocks' labels** read as names, not codes: the zone's prefix and the variant and
  orientation letters left off, every house HOUSE, low ones (yard walls, sheds) none, a few named
  in words that fit (`VENICE_LABELS`: SAN MARCO BELL TOWER, COUNCIL, TENT, ALTAR...), never cut
  mid-word (a word too long is cut short with a dot). Only level 3's: the city keeps its labels and
  its locks. Ships and boats are blocks of their own tint (`BLOCK_TINTS.ship`, a muted ochre), so
  the fleet on the Molo does not stand out as the Basilica does.
- **The apron's galleys** sailed up two-tile rii run out past the map's edge. They sail now only
  where every tile within `APRON_OPEN_SEA` (3) of them is deep water (`systems/world/apron.ts`, the
  ground drawn around a tile, `MapRenderer.groundAround`). The flat plain of wall ground north of
  `venice` waits for its art (docs/BACKLOG.md).
- **The Lido was a rectangle.** It narrows toward its north tip (CONJECTURE, after the traced shore
  of OpenStreetMap): the Adriatic's beach comes in from row 4 in the camp to row 9 at the tip, the
  tip rounded; rows 12-13 keep their width. The lance moved with the shore: it hides where the
  camp's road ends at the island's NNE tip (6.5, 29.5), 54 tiles from the surcoat (59.5, 38.5).
- **3.1's bell** strikes every 3.2 s (`STORY.BELL_EVERY`; it was 1.6).
- **The knight's kit, proved**: the autopilot finds few pieces (it follows a scent within 7 tiles
  and then only by chance), so `npm run smoke -- kit` plays 3.2 and 3.4 to the walk that hides
  their piece, puts Zampano beside it and checks it is found (`kitChecks`, scripts/story-smoke.mjs).
- **Not changed**: the fares errand (3.2) knocks the autopilot down once (its foes fight back, as
  designed); at skill 0.4 level 3 plays as at the default (docs/BACKLOG.md, section 6).

**Played after the fixes.** `npm run playtest -- --from 3.1 --to 3.4`: 4 scenes, none unfinished,
flagged 0, page errors 0; level 3's action time 267 s (3.1 57 s, 3.2 119, 3.3 8, 3.4 83), over the
150 s floor; 3.2 one restart, caught 7; 3.4 no restart, caught 4. The same at skill 0.4 and at seed
7 (267 s). At CRUSADER: finished, action 280 s, 3.4 flagged (3 restarts, caught 7). `npm run smoke
-- 3.1 3.2 3.3 3.4 4.1 kit`: all ok. The locks of level 3 (`story-3.4`, `story-3.4-new`,
`story-3.4-globe`, the playtest and save baselines) still differ by design and are to be recorded
again (docs/BACKLOG.md, section 6). `npm run lock -- check pixels`: besides those, `gz-pee`,
`story-7.1`, `story-7.5` and `story-7.5-fog` differ from their baselines, as they do at the commit
before these fixes, and their captures are pixel for pixel the same as that commit's: the galleys'
rule and the labels changed nothing outside level 3.

## The level 3 pilot, closed: screens, checks and locks (2026-12-14)

The pilot of the owner's way of working (maps coded on the real places, art drawn by hand from a
brief) is complete for level 3. What it decided is in the four sections above: "Level 3 on the
real Venice" (D1-D14: the three stages, the compass, the buildings, the scale of D11, the
OpenStreetMap attribution of D14), "Art briefs: maps by code, art by the artist" (the brief, the
importer, the supplements), "Level 3 after its verifiers" and, for the rule that started it, the
art's section of 2026-12-14. Where its parts are:

- **The stages**: `venice` and `stMarks` in `content/maps/storyMaps.ts`, `lido` in
  `content/maps/errands/level3.ts`, the places the scripts use in `content/maps/venicePlan.ts`; all
  written by `scripts/venice/` (`plan.py` the plan, `write.py` the rows, the buildings and both
  banks' floor designs, `catalogue.py` the kinds, `lido_trace.py` the shore), never by hand;
  `tests/venicePlan.test.ts` holds them; docs/VENICE.md.
- **The buildings**: `VENICE_KINDS` (72, zone `ch03_venice`, ships on '~') beside the city's
  `CITY_KINDS` (93) in `systems/world/buildings.ts`, shown as labelled blocks until drawn.
- **The art**: asked for in `docs/art-brief/level3/` (README, `catalogue.json` 506 keys, the pages,
  the overviews; `IMPORT.md` 499 of 499 missing), written by `scripts/art/` (`brief_pages.py`,
  `brief_overview.py`); a delivery comes in by `scripts/art/import_brief.py` (CLAUDE.md, "Art from
  the brief (a delivery)") into both banks: the zone's `buildings` and `delivered`, the `landmarks`
  supplement, `BRIEF_STRIPS` (`core/assets/briefArt.ts`).
- **What is left**: docs/BACKLOG.md, sections 6 (level 3's open points, CRUSADER's restarts at
  3.4 among them, the owner's call) and 7 (the art to come, what 4.1 needs, the next levels' maps,
  the Green Zone's park).

**Screens.** `npm run screens:environments`, `npm run screens:exits` (and with `SV_ART=new`) and
`npm run screens -- world words toll sacks cast ambush m4`, every changed PNG looked at: kept level
3's three stages in both banks, `3.4-gangplank` and `world-3.4-*` (the labels in words, the ships'
tint, the church's crowd), the city's stage and `7.5-courtyard` (stale since the city's blocks:
they still showed the removed drawings) and the vibrant exits (stale since before the vibrant
pack; five thresholds new); every other change was the water's and the characters' animation
caught at another frame and was put back.

**Checked, nothing edited meanwhile** (code as at `0130f8d`): `npm run build` (the main chunk
1,202.29 kB, over Vite's 1,200 kB warning: docs/BACKLOG.md); `npm test`, 110 files, 1,765 tests;
`npm run smoke`, every sub-level and every flow group (`kit` finds the surcoat at (59.5, 38.5) and
the lance at (6.5, 29.5)); `npm run smoke:greenzone`; `npm run playtest`: 36 scenes, none
unfinished, flagged 0, page errors 0, ending KNIGHT, 35.9 min of game time; action time level 2
257 s, 3 252, 4 238, 5 287, 6 260, 7 381, 8 219 (every level over 150 s); level 3: 3.1 57 s of
walk, 3.2 111, 3.3 8, 3.4 76, no restart.

**The locks recorded again** (docs/baselines/README.md, its last note): every difference from the
baselines of `ba987ef` traced to the city's blocks (`7527298`: `story-7.1`, `story-7.5`,
`story-7.5-fog`, 7.9 28 s shorter), the Green Zone's bark-back (`07d357b`: `gz-pee`, the BARK
ring) or level 3 (`story-3.4`, `-new`, `-globe`, level 3's rows, the belly and the kit's lance),
by a second check at `2a586e4` and levels 4 to 8 played alone, the same at both commits; recorded
in `174065f`. After the record, `npm run lock -- check` holds: identical to the baselines.

## Level 3's labels where they show, its banners, the importer's footprints (2026-12-14)

A last review of the pilot found two landmark labels that could not be read, the camp's banners
blank, and the importer squeezing a drawing made on another footprint into its frame. Each claim
was checked against the code first; both labels were as reported, and a check of every level 3
block (below) found more.

- **Every level 3 label checked where it stands.** The camera only pans, so what one block hides of
  another's label is fixed: `tests/venicePlan.test.ts` ("their buildings' labels") draws each
  stage's blocks in the game's depth order (`buildingPieces`) with a stand-in font and holds every
  label whole or hidden whole, every named kind whole at least once (but the canonica), and HOUSE
  whole on 80 % of the houses or more. In the game, Zampano was put before each landmark and named
  building of `venice`, `lido` and `stMarks` (3.1, 3.2, 3.3; 3.4 plays on the same `lido` and
  `stMarks`) and the screen looked at (the Arsenale's shed, in the stage's corner, stays beyond
  what the camera shows below the HUD wherever he stands: wholly, not partly as first written here;
  this test did not count where the camera stops until the next section).
  Before: the Basilica's SAN MARCO was hidden by its campanile, standing on its front corner; San
  Nicolo's by its own bell tower; the Arsenale's shed, the Procuratie, San Geminiano, the Ospizio,
  San Giovanni in Bragora, a tent and many houses partly hidden.
- **Where a label goes** (`VENICE_LABEL_AT` in `core/assets/placeholders/buildingArt.ts`): by default
  round the front corner, as before (the city's labels are drawn exactly as they were: their pixels
  and locks unchanged); for a level 3 kind a block in front would hide there, on its +j face's
  front columns (the Basilica: SAN MARCO on its west front, the Piazza's side) or on its roof (the
  Procuratie, San Geminiano, the Ospizio, Bragora, the shed, a tent, and every HOUSE). San Nicolo's
  church shows only a 48 px face past its bell tower, five letters a line, where NICOLO needs six:
  it reads ABBEY, its monastery CLOISTER on its roof, and the tower keeps SAN NICOLO BELL TOWER. San
  Geminiano's roof cannot hold its name whole: CHURCH. The canonica (`sanMarcoCanonica`) shows no
  face at all between the Basilica and the palace, only a strip of roof: hidden whole, left so.
- **The banners** (`vBannerRed`, `vBannerBlue`, `vBannerGreen`, 1 x 1, 64 px tall: unchanged, the
  catalogue the same): each a tint of its own in `BLOCK_TINTS` (`bannerRed`, `bannerBlue`,
  `bannerGreen`, its pennant's colour; level 3's zone only, `blockTint(def, kind)`), and FLAG
  written down its face one letter a line, the whole word or nothing (a 1 x 1 block's face takes
  three letters across; BANNER, six letters down, was cut by the tent in front of the red one).
- **The importer holds a building drawn on another footprint** ("Redraw: wrong footprint" in
  IMPORT.md, a new column and section) when, fitted by its footprint's corners, a corner lies more
  than `FOOTPRINT_OFF` (4 px at 1:1) off the frame's diamond, or more than `FOOTPRINT_CUT` (5 %) of
  it would be cut at the frame's sides, below it or under the footprint's lower edges (named
  constants at the top of `scripts/art/import_brief.py`, with why). The reason gives the footprint
  to draw: its diamond's width and corners at 1:1 and at x4, nothing below its lower edges. Under
  the thresholds a drawing comes in with a warning, as before: an image model's drawing is rarely
  exact to the pixel. `--self-test` adds a 4 x 2 house drawn 2 px off its diamond, soft, on a 1024
  canvas (imported, warned) and a 4 x 2 house delivered as a 2 x 3 kind (held). On the reviewer's
  own delivery: 11 imported, 2 held (a house drawn about 2 x 4 for a 4 x 2, a corner 36 px off, and
  one fitted by its width with 6 % cut).
- **The stages a script writes are not edited in Tiled**: `npm run tiled:import` refuses an edit of
  the rows of `city`, `venice`, `stMarks` and `lido` (`GENERATED_STAGES`, `scripts/tiled/maps.ts`;
  the next run of `scripts/city/` or `scripts/venice/` would undo it), as it refuses a broken
  footprint; docs/TILED.md and the package's README say so.
- **D14 said plainly** what was taken from OpenStreetMap (one coastline and a handful of anchors) and
  that the repository carries the attribution; an in-game credit is the owner's call
  (docs/BACKLOG.md, section 6).

**Checked, nothing edited meanwhile** (code as at `e63f29d`): `npm run build` (the main chunk
1,204.22 kB, still over Vite's 1,200 kB warning: docs/BACKLOG.md); `npm test`, 110 files, 1,770
tests; `npm run smoke -- 3.1 3.2 3.3 3.4 kit`: all ok (the surcoat at (59.5, 38.5), the lance at
(6.5, 29.5)); `python3 -I scripts/art/import_brief.py --self-test`: all passed; the committed
delivery folder's `--dry-run`: IMPORT.md as before but for the new column and section. The
catalogue and the stages did not change (no new brief pages or overviews). `npm run
screens:environments` and `npm run screens -- world`: kept level 3's three stages in both banks,
the four new placed captures and `world-3.4-*` (the labels on the roofs, the banner); every other
change was the water's, the treats' and the characters' animation caught at another frame and was
put back. `npm run tiled:export`: 34 maps, the old `lidoCamp` and `lidoLanding` gone from the
(ignored) package. **The locks**: `npm run lock -- check` differed only in `story-3.4`, `-new` and
`-globe`, by the green banner's block alone (same draws; the playtests, saves and the other 48
captures identical, the city's among them); recorded again (docs/baselines/README.md, its last note).
After the record, `npm run lock -- check` holds: identical to the baselines.

## Level 3 after its second verifier: footprints where they are one, labels where they can be read (2026-12-14)

The verifier of the section above found five problems. Each was checked against the code first:
all five were real (the third and the fourth with more to them than reported, below).

- **A drawing on another footprint came in** (major): `smWallE` (4 x 2) drawn on a 3 x 3 diamond with
  a shadow on white was imported, fitted by its width with 4.7 % cut: with its corners not found,
  the by-width fit had nothing to judge but the cut. Fitted by its width now, its front corner (its
  lowest point) must land within `FOOTPRINT_OFF` (4 px at 1:1) of the anchor, or it is held ("its
  front corner ... lands N px off the anchor"). Posts and poles, which make no corners, still come in
  so (a 3 x 2 booth on four posts in the self-test; a 2 x 3 shed whose front post lands 16 px off is
  held).
- **A diamond drawn off 2:1** (an image model's habit: the 30 degree isometric, a rise of 0.577) had
  its corners looked for on the 0.5 line and missed, so a right drawing was called too tall or on
  another footprint. The lower edges are now followed at their own slope and measured
  (`edge_slope`, a least-squares line over the outer 80 % of each edge); an edge of two tiles or more
  rising more than `SLOPE_OFF` (0.06) off 0.5, or a side corner more than 4 px off 2:1 at 1:1, is
  held for its angle, a reason of its own ("Draw the diamond at 2:1"), with no height or footprint
  read from it (too strict: replaced in the next section by corners judged by their distance). These checks now come before "too tall", and a drawing both on another footprint
  and too tall gets both reasons ("It is also too tall").
- **A shadow or a ground plate** under a building had its corners taken for the walls': a wall must
  now rise from each side corner (half the walls' height, `WALL_RISE`, within `CORNER_IN` 3 px, and
  at least `WALL_RISE_MIN` 3 px); where none does, the drawing is held as "drawn on a ground plate or
  with a shadow under it", and two long lower edges rising differently are named the same way. The
  exact path (a canvas exactly k times the frame) reads its corners too, and a canvas exactly k
  times a frame whose diamond is not the frame's width there (a 128 x 128 gate drawn 800 px wide on
  a 1024 square) is fitted by its corners instead of scaled by k. The thresholds are named
  constants at the top of `scripts/art/import_brief.py`, each with why; the brief's README says
  what is held and why. `--self-test` adds the verifier's cases (the wall on a 3 x 3 with a shadow,
  the Procuratia on a plate, a 2 x 2 house at 0.577, a 4 x 2 wall both on another footprint and too
  tall, the booth's posts, the shed's posts, the gate on its 1024 square). On the verifier's five
  deliveries: every drawing on another footprint, off 2:1 or on a shadow or a plate (`smWallE`, San
  Zaccaria, the apse, San Geminiano, San Nicolo among them) is held with its own reason; the right
  ones come in, with a warning where an edge rises 0.53 to 0.55 or a corner is 1 to 4 px off. (That
  held for those five deliveries only. The third verifier, next section, found right drawings held
  by the slope rule, ships, banners and a round tent held or misplaced as boxes, and a galley on
  water held with a box's reason.)
- **Labels where they can be read.** The labels test counted a label as shown wherever its own
  block was drawn last, but the camera stops at `World.walkableBounds(4)` grown by
  `CAMERA.BOUNDS_MARGIN`, and the HUD's band covers the view's top 70 px upright
  (`STORY.GOAL_POINTER.VISIBLE_TOP`; its bottom 20 px, `VISIBLE_BOTTOM`). The section above put the
  Arsenale's shed's SHED on its roof, wholly in that band (not partly beyond the camera's reach, as it
  said), and half of `venice`'s houses stand where no view shows their roofs below it. The test
  (`readable` in `tests/venicePlan.test.ts`) now counts a label's pixel only inside that region:
  every named label whole or hidden whole (45 of the 56 whole), every named kind whole somewhere but
  the canonica and the Arsenale's gate and shed (none of whose labels any view shows), and HOUSE
  whole on 80 % or more of the houses whose label lies inside it (15 of 18).
- **The Arsenale's gate** (ARSENALE GATE under the HUD's meters, at the top of `venice`): its walls'
  lowest rows were tried (`LabelPlace.low`, `lowLines`: a label laid from the lowest wall rows that
  hold its words), but San Giovanni in Bragora stands in front of all of them but a sliver of the
  left wall, too narrow for a word. No placement on the block reads, so the gate keeps its label
  and is listed (docs/BACKLOG.md, 6.11) with the shed, the canonica, a rafted galley, Saint Mark's
  walls along `stMarks`'s top and left edges and the houses beyond the camera's reach: what would fix
  them is the camera's reach or the plan, the owner's call, or their drawings. Saint Mark's apse,
  whose APSE lay in the band at the top of `stMarks`, reads whole on its lowest rows now. The city's
  labels are untouched (level 3's zone only). Two placed captures show both: `ch03-stMarks-apse` and
  `ch03-venice-arsenale` (`npm run screens:environments`, both banks).

**Checked, nothing edited meanwhile**: `python3 -I scripts/art/import_brief.py --self-test`: all
passed (the importer's commit, `baa2df7`); the committed delivery folder's `--dry-run`: IMPORT.md
unchanged. On the labels' code: `npm run build` (the main chunk 1,204.60 kB: docs/BACKLOG.md, 6.7);
`npm test`, 110 files, 1,770 tests; `npm run smoke -- 3.1 3.2 3.3 3.4 kit`: all ok. `npm run
screens:environments` and `npm run screens -- world`: the two new placed captures kept (both
banks); every other change was the water's or the characters' animation caught at another frame
(the city's blocks among the unchanged) and was put back. `npm run lock -- check`, alone: the locks
hold, identical to the baselines (no capture shows the apse), so nothing was recorded.

## Level 3's importer after its third verifier: kinds that are not a box, corners by their distance (2026-12-14)

A verifier made 43 realistic deliveries (an image model's habits: soft edges, JPEG, white and
checkerboard canvases, wobbly corners, 30 degrees, shadows, plates, ships, banners, tents, belfries)
and a sweep of sloppy drawings, and found eight problems. Each was checked against
`scripts/art/import_brief.py` and its self-test: all eight were real. What changed (the thresholds
are named constants at the top of the importer, each with why):

- **Kinds that are not a box** (major). The catalogue says how a kind stands: `shape: "pole"` (the
  three banners), `shape: "round"` (`vPavilionA`), and a kind `onWater` is a hull. A hull is fitted
  across the frame (stern to bow) and set down onto the footprint's lower edges; it is held when
  drawn on water (`WATER_SHARE` of its lowest `WATER_DEPTH` px water-coloured: "drawn on water: the
  hull alone, nothing of the sea") or turned (its lowest point on the wrong side, `TURNED`: its
  mirror kind named, `vGalleyI` for a `vGalleyJ`), never told about posts. A pole is fitted by its
  height, its foot (its base's centre) on the footprint's centre; held on a base wider than
  `POLE_BASE` of the tile. A round tent is fitted by its wall on the inscribed circle; held on a
  plate. A door step or an outside stair standing out of a wall no longer bends the lower edges:
  columns lower than an edge are passed over (`PROTRUDE`), each edge is measured with a line of its
  own, and a corner a stair hides is put by the other edge and where the wall ends.
- **Too strict** (major). `SLOPE_OFF` and the "lopsided" reason (which blamed a shadow or a plate)
  are gone: a corner is judged by its distance from the diamond at 1:1, 4 px whatever the edge's
  length (`FOOTPRINT_OFF`); a shadow or a plate is named only when no wall rises from a corner
  (`WALL_RISE`). Another angle is held only when both side corners miss 2:1 the same way by
  `ANGLE_PX` (3 px) on average: a 3 x 3 or larger at 30 degrees; true isometric is named only when
  both edges rise like it (`ISO_BAND`).
- **The exact path's trap** (major): a canvas exactly k times the frame is taken at xk only when the
  drawing fills its frame there (`CANVAS_OFF`, `EXACT_WIDTH`, by the kind's shape); a ciborium
  drawn small on a 1024 x 1536 canvas (its frame x16) is fitted by its posts' feet.
- **The canvas inside a drawing** (major): where a drawing encloses a checkerboard (a belfry's
  arches, the gap under a sail) the region is cleared when it follows the board's squares
  (`CHECKER_FIT`); a white one is kept and reported (`ENCLOSED_MIN`), as it cannot be told from a
  white drawn on purpose. The brief asks openings transparent.
- **Too low** (major): a box more than `TOO_LOW` (15 %) short of its kind's height over its
  footprint's middle is held ("Redraw: too low", a new column and section of IMPORT.md: a 4 x 4
  house for a 2 x 2, a 3 x 3 tower for the campanile); from `LOW_NOTE` (5 %) a warning.
- **The by-width fit** (minor) reads what lower edges it shows: an angle held, a scale its edges
  disagree with by `WIDTH_SCALE_OFF` (5 %) reported; posts' feet are tried before it.
- **The brief** (minor): rule 1 says 2:1 is 26.57 degrees, not 30, and that steps, a plinth or an
  outside stair stand inside the diamond; the kinds that are not a box are described; rule 4 asks
  openings transparent; a six-line prompt to paste; what the importer forgives, holds (a table: why,
  and what IMPORT.md asks) and refuses. Each building's page has a third line of rules for its kind,
  and the poles' and the round tent's pages draw their own guide (`brief_pages.py`: the 72 building
  pages redrawn, the others unchanged). The section above overstated (corrected there).
- **The galley on water** (minor): held as above, not with a box's reason.

Where the importer departs from the verifier's expectations, on purpose:

- **A 2 x 2 drawn at 30 degrees comes in** (W01, expected held), with a warning naming 30 degrees:
  its corners are 2.5 px off 2:1 at 1:1, as near as a sloppy 2:1 drawing that comes in; holding it
  would hold those. A 3 x 3 or larger at 30 degrees is held (3.7 px and more).
- **Corners 4 to 5 px off are held** (G03, G13, G20, expected in): the 4 px rule the verifier asked
  for. On the verifier's own truths at 1:1, G03's right corner is 5.0 px off a 2:1 diamond, G13's two
  4.0 and 4.1 (both tilted the same way, 4.4 and 4.2); in the sweep, 2:1 drawings with corners
  wobbling 1 or 2 px all come in (64 of 64), 3 px: 17 of 32.
- **A round hull fills the frame's width** (G12, G23): the brief's convention (stern and bow reach
  the frame's sides), so a round ship drawn inscribed in its footprint comes in 20 to 25 % bigger
  than the verifier's truth.
- **A round tent for a square kind is held** (G16, `vPavilionB`, a box): its corners are not found.

On the 43 cases: every one expected held is held with its reason but W01 (above), W06 and W15
(faint shadows on transparency and on a checkerboard: in, nothing of the shadow left in the frame);
every one expected in comes in but G03, G13, G20 and G16 (above), with an IoU against the truth of
0.54 to 0.99 (the round hulls 0.54 and 0.59 by the convention above, the poles 0.77 and 0.78, as
thin as they are, the galleys 0.81 and 0.88, the rest 0.84 and more). `--self-test` makes the verifier's realistic cases itself (no committed PNG): a
galley on a checkerboard with the gap under its sail, the same galley under its mirror's name, a
transport on water, banners on a base, on none, exactly x4 and on a plate, a round tent and one on a
plate, belfry openings on a checkerboard and on white, an outside stair, a door step on a JPEG, a
ciborium small on a canvas x16 of its frame, a 3 x 3 tower for the campanile, a 3 x 3 at 30 degrees,
a house stretched too tall; the game's loader takes every frame it imports. `tests/artBrief.test.ts`
checks the catalogue's shapes. src/ is unchanged.


A regression check against every verifier's delivery since the first round found the verdicts kept
and three causes misnamed, fixed in the wording alone. A soft shadow beside a wall, taken for an
outside stair hiding that corner and then cut past `FOOTPRINT_CUT`, was held as "drawn on another
footprint" though its corners fit (a 2 x 4 and a 3 x 3 on their own footprints): held now naming a
shadow, a plate or a stair, as the round before did. The footprint "as drawn" is not named when a
side corner is more than `FOOTPRINT_OFF` off 2:1 across its edge: a shadow's flatter edge (0.2 to
0.3 px per px) read 5 x 1 for a 4 x 2 and 7 x 2 for a 5 x 4. The check proposed `TILT_NOTE` (1.5
px), which would also drop right sizes (a 3 x 4 with an edge 2.9 px off; an edge at 30 degrees, 2.5
to 3.7 px); the wrong ones it found are 5.3 px off and more. A box whose corners are not found and
whose cut lies all under its lower edges names a shadow or a plate (a slab drawn down to the
canvas's foot). `--self-test` draws each, the shadow as the verifiers drew it
(`made_up_prism(shadow="under")`). Left as they are: a darker shadow, whose far side rises as tall
as a wall, still gives its corners for the walls' ("another footprint").

## 3.4's follow softened: a seller who knows the guard's beat, and checkpoints (2026-12-14, the owner)

The owner's call on docs/BACKLOG.md 6.8 (CRUSADER restarted 3.4's follow 0 to 4 times by seed,
replayed whole from the market after every catch): **soften it**.

- **Why the catches happened.** Every catch of the autopilot, at every seed, was at the same place
  and the same moment: the bread seller walked west along the camp's road (y 28.5) across the end of
  the guard's beat (x 51.5, from y 30.5 to 32.5, sight 3 tiles, half-angle 0.5) just as the guard
  reached its north end and stopped there 1.2 s facing the road, looking round; the dog, a step or
  two behind the seller, was at the edge of his cone (about 2.9 tiles). The seller paid the guard no
  attention, so every replay from the market met him in the same phase (the guard one beat on each
  time). Whether the cone filled before the dog was past depended on the guard's look-round alone:
  at CRUSADER (the cone fills 1.5 times as fast, in 0.3 s) seeds 3 and 6 were caught 4 and 3 times
  (3.4 played alone), at KNIGHT the look-round happened to spare seed 1. A trap, not a test: the
  path crossed the cone at the one moment it was there.
- **The seller knows the beat** (`followLeader`'s `waitForGuards`, ADAPTATION): before a stretch of
  his path a guard's beat overlooks (within his sight range plus `STORY.LEAD.SIGHT_MARGIN` 0.5 of
  any point of the beat), he stops at its edge, looking at the guard, and crosses only when the
  guard has just turned his back on it (at most `FRESH` 0.5 s before) with the dog within `CLOSE` 2
  tiles; then he hurries across to a step past the stretch (`CROSS_PACE` 1.4 times his 1.8 tiles/s).
  A guard who never turns holds him `MAX_WAIT` 12 s at most, counted only while the dog stands
  within `CLOSE` (`atGate`): a dog hanging back further starts that wait again, so a wait used up
  while he stood 2 to 3 tiles back cannot send the seller across the moment he comes, at whatever
  point of the beat the guard is (a verifier's hold of 14 s, 2.6 tiles back, then coming close just
  as the guard set off north from the south end, was caught with the dog 1.3 tiles behind the seller
  at KNIGHT and CRUSADER before this). The crossing has the whole of the guard's turned back (3.2 s
  walking away and waiting at the far end, and 1 s more before the road is in his range again):
  `tests/follow.test.ts` walks the guard's beat as the actor walks it, the look-round at 0 and at
  plus or minus 0.75 rad, the seller reaching the gate at every phase of the beat, the dog 1.1, 2
  and 3 tiles behind him: the dog is never in the cone (at his own pace, 3 tiles behind, he was);
  and the dog hanging back longer than `MAX_WAIT`, then coming close at any moment of the beat, is
  never in the cone either (with the wait counted while he hung back, he was, up to 1.6 s).
- **Checkpoints** (`followLeader`'s `checkpoints`): one every `CHECKPOINT_EVERY` 6 tiles of the
  seller's path, and one at every gate, slid to where no beat overlooks the seller there, the dog
  put back `BEHIND` 2.6 tiles behind him along the path, or the way between, where both fit (room,
  not hidden by a house or a tree: `World.hidesSpot`, which now takes the people to leave out, and
  not drawn against a guard standing at either end of his beat). A checkpoint is passed when the
  seller reaches it (he walks only with the dog within 3.2 tiles), with CHECKPOINT and the star as a
  walk's own checkpoints; a gate he waits at is passed too, so a catch while he waits there (the dog
  gone ahead into the cone) puts them back at that gate, not at the market. Caught, the card says
  BACK TO THE LAST CHECKPOINT (a walk's new `caughtBack`) and both are put back there, the seller
  idle, facing the dog, until the dog comes within `CLOSE`; at a gate he then waits for the guard's
  back again (the turns seen before the card are forgotten). With none passed, back to the market as
  before. 3.4's: the gate on the road at x 54.5, east of the beat (the dog at 57), then x 41.7 past
  it (the dog at 44.2: nearer, the guard's figure at the beat's south end would cover him on screen)
  and on the way north to the awning, 2.8 tiles past the corner. Pierre stays at the market: he does
  not follow.
- **Pure and tested**: `systems/story/follow.ts` (`planFollow`, `backTurned`, `nextTurn`,
  `gateOpen`, `atGate`, `lastCheckpoint`, `screenOverlap`); the glue in `followLeader`
  (content/campaign/chapters/helpers.ts). The other follows (1.2, 2.3, 3.1, 5.2, 6.3, 7.2) set
  neither option and walk their paths exactly as before.
- **Measured** (`npm run playtest`, restarts of 3.4, before / after): 3.4 alone at CRUSADER, seeds
  1-8: 1, 2, 4, 2, 0, 3, 1, 1 / 0 at every seed (none flagged; the follow 18.8 s, the seller waiting
  about 3.5 s at the gate); level 3 whole (3.1-3.4) at CRUSADER, seeds 1-8: 3, 4, 4, 0, 1, 0, 0, 0 /
  0 at every seed; KNIGHT seed 1 and skill 0.4: 0 / 0. Level 3's action time at KNIGHT 267 / 269 s
  (CRUSADER 263-286 / 266-267). Forced catches (the dog put in front of the guard): caught during
  the crossing, back to the gate, the seller waiting there facing him, then crossing on the guard's
  next turn; caught past x 41.7, back there; caught while the seller waits at the gate, back to the
  gate (before the gate counted as passed once reached, back to the market). Held 2.6 tiles back at
  the gate for 14 s, then close as the guard leaves the south end: the seller waits for the guard's
  turn at the north end and the dog crosses unseen (alert 0, KNIGHT and CRUSADER). With the wait
  counted only while the dog is close, the playtests are as above (0 restarts, 266-269 s).
- **What it does not make trivial**: the guard and his cone are the same at every level; a dog
  that runs ahead of the seller or strays off the road into the cone is still seen, and one that
  lags so far that the seller stops for him in the middle of the crossing is caught when the guard
  turns back; CRUSADER still fills the cone 1.5 times as fast. What changed is that following
  closely is enough, as the scene's objective says, and a catch costs the last few tiles, not the
  whole way from the market.

## The story camera past a stage's top (2026-12-14, the owner)

The owner's call on docs/BACKLOG.md 6.11 (at the top of `venice` the Arsenale's gate, its shed and the
houses by it sat under the HUD's band, the camera held at the stage's top): **let the camera go
slightly past the top edge**.

- **What held it.** World gives the camera `walkableBounds(4)` (the stage's ground, or 4 tiles and
  40 px over the highest walkable row where that is lower: `venice`'s top at y 40, the city's at 48,
  the `lido`'s at 80), and `Camera.clamp` kept the view inside them grown by `BOUNDS_MARGIN` (8 px).
  The story HUD covers the view's top 70 px upright (`STORY.GOAL_POINTER.VISIBLE_TOP`: the title, the
  objective, the meters and the mode meter) and 54 sideways (`LANDSCAPE_VISIBLE_TOP`). So whatever
  stood in the top 70 px of what the camera could show was only ever seen under the HUD: ARSENALE
  GATE, the shed, the Arsenale quarter's houses, Saint Mark's walls along `stMarks`'s top, and 7.1's
  churches at the city's top (CHURCH2 and BOUKO under the meters).
- **The reach.** A story stage's view may go past the top of its bounds by `CAMERA.STORY_TOP_REACH`
  78 px upright and `LANDSCAPE_STORY_TOP_REACH` 62 sideways (a view wider than tall, the look-ahead's
  rule): the HUD's band (70, 54) and `BOUNDS_MARGIN`. At its top stop the view shows below the band
  what it stopped at before and a margin above it. Why not the band alone: that brings the old stop
  exactly to the band's line, and it left the shed's SHED 2 to 8 px and one of Saint Mark's walls' WALL
  a glyph row under it; the HUD's real lowest line is the mode meter's, at 72 upright under up to
  three lines of objective and about 60 sideways under two. It is still slight: 78 px of a 430 px
  view upright. `tests/core.test.ts` holds both numbers to the band and the margin.
- **Story stages only.** `StoryStage.setStage` gives World the reach (`WorldOptions.topReach`, which
  sets `Camera.topReach`); the Green Zone walk keeps none (`NO_TOP_REACH`), so its camera and its
  `gz-*` lock captures do not change (its redesign may want it: docs/BACKLOG.md, 7.4). The bottom and
  the sides keep `BOUNDS_MARGIN` alone.
- **A stage that fits in the view with the reach is centred with it** (`clampAxis(c, min, max, view,
  reach)`): below the band rather than behind it, half the reach (39 px) lower than before. At the
  checks' 430 px upright: `study`, `interior` and `breach`. A stage that fitted without the reach but
  not with it now scrolls by what it lacks (at 430 px: `lawn` 22 px, `darkwood` and `desert` 38,
  `ship` 40, `stMarks` 54, `neighborhood` 70). The rule is continuous: no stage jumps from centred to
  held at an edge.
- **What shows up there** is the apron (`MapRenderer.cover` draws the ground the view shows past the
  map; `World.coverApron` stands its decoration), with the zone's backdrop behind. Looked at, at the
  top stops of `venice` (the Arsenale), `stMarks` (the apse, its back corner), `lido`, the city (7.1),
  `zara` (5.1's gate tower), `palace` (7.6) and `study` (1.2), flat, curved and globe (`?world=`),
  upright (200 x 430), sideways (430 x 200) and on a 4:3 tablet (341 x 211): ground or sea up to the
  view's top, no void and no seam (`venice`'s north is the apron's flat pale wall ground of
  docs/BACKLOG.md 6.2 until `wallBase_0` is delivered; the city's is open sea with a galley).
  Sideways, standing still on the top row, the camera stops short of the reach by a few px (it keeps
  him `BIAS_Y` and the lift below the middle); walking up, its look-ahead takes it there.
- **Level 3's labels** (`tests/venicePlan.test.ts`, its camera model brought to the reach: a label's
  pixel counts from two margins over the bounds' top down): ARSENALE GATE reads whole where it is
  written by default; SHED on its roof, where it was (its walls are behind the houses before it);
  APSE back under its eaves, as most blocks (its walls' lowest rows, `LabelPlace.low` and `lowLines`,
  were there only for the old reach and are gone: nothing else used them); four of Saint Mark's walls
  more read whole where they are. 51 of the 56 named labels read whole (45 before), the other 5
  hidden whole; 27 of the 36 HOUSE labels can be read (18 before), 22 of them whole. The canonica, a
  rafted galley, three walls at `stMarks`'s back corner and nine houses stay out of sight:
  docs/BACKLOG.md, 6.11, says why.
- **The locks**: the `story-*` captures whose camera stood at a stage's top, or on a stage that fits
  in the view, change; they are recorded again with the screens in a later step (not here).
- **Gameplay**: the camera's view is read by one rule, Bagnaskiz's toll (`storesInView`: he takes only
  a store in the view), so a toll near a stage's top may pick another store; the playtest lock shows
  whether any run changes.

**Checked** (two comments reworded afterwards, then `npm run typecheck` and the four test files
touched run again): `npm run build` (the main chunk 1,209.34 kB: docs/BACKLOG.md,
6.7); `npm test`, 111 files, 1,793 tests; `npm run smoke -- 3.1 3.2 3.3 3.4 7.1 walk`: all ok. `npm run
screens:environments`: all ok in both banks; `ch03-venice-arsenale` shows SHED and ARSENALE GATE below
the HUD, `ch03-stMarks-apse` APSE under its eaves, `ch01-study` and `ch08-study` the study centred
below the band; looked at and put back (the screens are recorded with the locks later). The top
stops above, upright, sideways and on the tablet, flat, curved and globe, before and after: shot by a
scratch script, not kept. The locks were not run.

## The owner's three calls closed: checks, screens and locks (2026-12-14)

The three calls of 2026-12-14 (no in-game OpenStreetMap credit, D14 and docs/BACKLOG.md 6.10; 3.4's
follow softened, 6.8; the story camera past a stage's top, 6.11) were checked together on the code
as at `492c603`. `npm run build` passes (the main chunk 1,209.47 kB, 6.7), `npm test` passes (111
files, 1,797 tests), `npm run smoke` plays the 36 sub-levels and every group of checks (all ok) and
`npm run smoke:greenzone` holds (all ok). `npm run playtest` (the whole campaign at KNIGHT, seed 1)
finishes all 36 sub-levels, none flagged, no page error, the ending KNIGHT, the knight's kit 9 of 12
as before (6.1); the action time of levels 2 to 8 is 257, 255, 238, 293, 262, 380 and 214 s (at least
150), and 3.4 takes 85 s with no restart. Level 3 at CRUSADER (`--from 3.1 --to 3.4 --difficulty
crusader`), seeds 1 to 4: no restart of 3.4's follow (its Caught column, 4, is the errand's fights),
nothing flagged, no page error, 266 to 267 s of action. Catches forced at CRUSADER (a scratch driver
steering the dog into the guard) put the dog and the seller back at the gate when the seller was
waiting there or crossing (the dog at (57.0, 28.5), the seller at (54.5, 28.5) facing him) and at
x 41.7 when he was past it; the guard's alert stays 0 while the dog stands still, the follow then
finishes with no other catch, and a dog held 2.6 tiles back for 14 s, then brought close as the guard
leaves the south end of his beat, is not seen. The screens (`npm run screens:environments`, `npm run
screens:exits` in both banks, `npm run screens -- world`, the upright story scenes on the stages the
camera now frames otherwise and the sideways ones of `story1`, `levelend`, `story7`, `cast`, `words`,
`band`, `storymenu` and `fight`) were compared with those they replace and looked at: 68 kept, each
the camera's reach (ARSENALE GATE and SHED below the HUD at the top of `venice`, APSE under its
eaves, the study and the breach centred below the band, the neighbourhood, the Jerusalem gate, the
winter camp and the shattered dream framed from their tops; sideways also the art and maps changed
since the last sideways set, 2026-12-04), ground or sea up to the view's top, no void and no seam;
the rest, changed only by water or a character's frame, put back. The locks: at `115710b` all 51
captures hold, at `492c603` seven change (`story-1.1-visor`, `story-1.1-walking`,
`story-2.3-second-pickup`, `story-pause`, `story-pause-resumed`, `story-snap`, `story-7.5`), each the
camera's reach with the same Math.random draws; the playtests change by 3.4's follow (85 s, from 83)
and, through the seeded stream, later scenes (levels 4 to 8 played alone give the same reports at
`115710b` and `492c603`, byte for byte), 5.2's ladders a rough win in "first"; recorded again
(docs/baselines/README.md says each difference) and checked to hold.

## Level 3's importer and ChatGPT's canvases (2026-12-15)

Two reviewers of the ChatGPT kit (`scripts/art/chatgpt_kit.py`) found four problems on the
importer's side; each was reproduced on their own made-up drawings before anything changed. **The
exact canvas was a trap** (major): ChatGPT's 1024 x 1024, 1536 x 1024 and 1024 x 1536 canvases are
exactly x8, x16 or x32 of `arsenaleGate`, `smCutS`, `smCutW`, `smPierCut` and `smCiborium`, and the
old tolerances (`CANVAS_OFF` 8 px at 1:1, `EXACT_WIDTH` 0.7) took a drawing filling 75 to 95 % of
one as drawn at xk: it came in that much smaller (the ciborium 48 px wide of 64) or was held as
another footprint (the cut walls at 93 %, the pier at 75 %). A canvas is at xk now only when the
drawing fills its frame there: its foot within `CANVAS_OFF` (2 px) at 1:k, its footprint's diamond
(its posts' feet, else its width) within `EXACT_SCALE` (2 %) of the frame's width, a side corner
cut by the canvas's edge put by the other side. On the reviewers' sweep (five frames, fills 75 to
95 %) the drawings on the 1024/1536 canvases come in as on 1008/1520 ones, 25 of 25 (10 before);
drawings really at x4 to x32 are still taken as drawn, and x4 ones shifted on their canvas up to
12 px across or 8 px up (3 and 2 px at 1:1; the 1 x 1 and 1 x 2 frames since the next review's
tolerance, "Level 3's rooms" below); 70 earlier verifier deliveries keep every verdict (four lines
worded otherwise, one held drawing's numbers). **The kit zipped back** (minor): files under `pages/`,
`style/`, `overview/` or `attach/` are ignored, listed (a spec sheet named after its key was imported
and the drawing refused as delivered twice; at first a whole folder ending in `_Kit` was too:
"Level 3's rooms" below). **The backdrop** (nit) covers its frame, its
middle kept (a 1536 x 1024 one was letterboxed: a third of it transparent, tiled as stripes).
`fit_room()` names the room a drawing that is not a building is fitted into (`current_drawings`,
`current_of`), so the kit can quote it. The catalogue's words (`scripts/venice/catalogue.py`, then
`catalogue.json` and the six pages): the horse transport's door is "low in the hull's broadside (its
ramp raised against the hull)" (the lit face is a ...J hull's short end, and a ramp down reached
below the keel); `smCutS` has "a marble base course" and `smPierCut` "the clustered pier's base",
inside the footprint (a "plinth" read against "no plinth outside the diamond").

## Level 3's kit for ChatGPT (2026-12-15)

`scripts/art/chatgpt_kit.py` packs level 3's brief for ChatGPT, the owner's tool: four committed texts
in `docs/art-brief/level3/chatgpt/` (START-HERE.md, PROMPT.txt, RULES.md, WORKLIST.md: what ChatGPT
was asked) and `kit/Venice_Art_Kit.zip` (rebuilt, ignored: the texts, the batches' pages, the
overviews, the style images). **83 drawings in 12 batches**: the 85 first and next keys an image model
draws well, less the precinct wall's blocks (`wallBlock_0/1`), which the game draws on every wall tile
next to walkable ground (`World.spawnWallBlocks`, the apron beyond the map): they join like tiles and
go with them. A batch is a family (one chat keeps one look), at most 9 drawings (a zip under the
25 MB GitHub takes in a browser); batch 1 is a three-drawing style test, batches 1-7 hold every
first-priority key (checked). **Left for later kits**: the ground tiles, floors and terrain cells and
the wall blocks (they must join to the pixel), the One-Dog Band's frames (an animation exact to the
pixel, a strip taken whole only at its exact proportions), the gangplank exits (the feet's passage
exact to the pixel) and the `later` keys (other floor phases, edges, accents, the dressed ships).
**Props are asked at the importer's box** (the two reviewers' blocker): the importer fits a zone
frame into the box its current drawing fills (since recorded as its `room`: "Level 3's rooms" below),
not its frame, so a prop drawn at its frame came in at
a third to 85 % of it (`pole_0` 4 x 18 of 12 x 52). The kit loads the importer as a module and states
`fit_room()`'s room for every prop, kit piece and the backdrop (`pole_0` 10 x 18, `kitSurcoat`
14 x 10: its frame down to the anchor's row), with its ratio and canvas words from it;
`check_texts()` fails on a stated size that is not the room, on a canvas of ChatGPT's (or the stated
x4) that is an exact multiple of such a frame (the importer would take it as drawn), and on the
map's axes left in an image prompt. Made-up shapes drawn at the stated boxes (75, 85 and 95 % of
their canvases) come in at their whole room, 48 of 48. The reviewers' other findings on the kit: a
galley prop floats (no water); a kind open below (an awning, a canopy on columns, a shed on posts or
piers) stands its posts on the diamond's corners; eaves never beyond the diamond's side corners; a
pole's top its height over its foot, a round tent's wall (45 px for 2 x 2) and peak from
`round_radii()`; the catalogue's `+j face`, `along i` and the LOW houses' "in front of a street" put
in screen words; the VIBRANT ramps each drawing needs in its prompt; transparency asked, an opaque
background only plain white with closed outlines and nothing lighter than `#e6d7ab` (white the drawing
encloses stays in the game; the surcoat off-white); props and kit pieces checked by ChatGPT itself
(the importer holds nothing for them); the sheets' DELIVER size ignored; the file name in the chat,
not the image; the style images' subjects named as not to copy, and the St Mark's interior attached
as the game's look (31 % flat placeholder area, the Piazza 51 %; since cut below the HUD's band); START-HERE opens `zips/` on the
working branch by its URL (GitHub opens on another branch), checks the commit box, names the branch
in the import, splits a zip over 24 MB, attaches two or three approved drawings, and closes the
redraw loop (the held sentence into its batch's chat, `Venice_Art_NN_redo1.zip`, the delivered zips
kept as delivered); RULES says what the importer holds (30 degrees from a 2 x 3 or a 4 x 1 up, 3 % of
the drawing above the frame) and refuses (a name that is no key).

## Level 3's rooms, and the kit's fourth review (2026-12-15)

A review of the kit and the importer found one major problem and six small ones; each was reproduced
first. **A prop's room was a ratchet** (major): the importer fitted a zone frame into the box its
*current* drawing fills (`fit_room()`, read from the first bank's atlas), so a prop delivered with a
margin (a tree drawn small on a 2:3 canvas: 18 x 37 of its 38 x 37) became the box the next delivery
was fitted into, a redraw at the kit's size came in smaller, and the kit went stale. Each zone frame's
room is now recorded once in `catalogue.json` (`"room": [x0, y0, x1, y1]`, after `anchor`) by
`import_brief.py --rooms`: the box its drawing filled before any delivery (a frame already delivered is
skipped, its room recorded by hand from the atlas before; a second run records nothing). `fit_room()`
uses it, the current box only without one. The 25 zone frames have theirs (`pole_0` 10 x 18 at (1, 33)
of its 12 x 52, `tree_0` 38 x 37 at (1, 21)); the pages draw it (a green box, its size, the DELIVER
line at the room's x4: only the 25 zone frames' pages changed); the kit quotes it, and fails on a prop
of the kit without one; `tests/artBrief.test.ts` holds it (only zone frames have one, inside the frame,
its x4 no exact multiple of the frame unless it is the whole frame, an undelivered frame's equal to
the atlas's box). The self-test delivers `tree_0` with a margin, then a drawing at its room's x4: it
fills the room in both banks (the old rule gave the narrower box). A report's "fitted from W x H (not
x4)" now says "(no multiple of its w x h frame)": a drawing at its room's x4 is x4 of its room.
**The kit's folders** (minor): only files under `pages/`, `style/`, `overview/` or `attach/` are
ignored, wherever they are (a whole folder ending in `_Kit` was, so a drawing saved beside them,
`Venice_Art_Kit/<key>.png`, was dropped); a key delivered twice is read nearest the delivery's root
first (the fewest folders, then by name; the zip's order was), another good file reported as delivered
twice (a key is claimed once a file of it comes in: this review had the first file read claim it, held
or not, until the next, "The kit's fifth review" below). **Small frames at x4** (minor):
`exact_misfit` read a 1 x 1 or a 1 x 2 drawn at x4 and shifted 1 px on its canvas as 1 to 2 px off its
width and fitted it, resampled: a front corner's lowest row is 1 to 3 px wide (half a pixel uncertain),
and a width read through a side corner cut by the canvas's edge multiplies that by the lever
`(a + b) / side`. The tolerance is now 2 % of the width, at least `EXACT_PX` (1 px), or `CORNER_PX`
(half a pixel) times one more than the lever when a side corner is cut (1.5 px for a 1 x 1, 2 for a
1 x 2 cut on its long side, 3 for a 4 x 1); on made-up x4 drawings of eight frames (the 1 x 1s, 1 x 2,
2 x 1, 4 x 1, 2 x 4) shifted 1 to 12 px across and up to 8 px up all come in as drawn (16 px across, 4 px
at 1:1, is held as another footprint, as before: its cut corner reads 4 px off), and ChatGPT's canvases
(`smPierCut` at 75 and 85 % of 1024 x 1024, `smCiborium` at 75 % of 1024 x 1536, `smCutS` and `smCutW` at
93 % of 1536 x 1024, `arsenaleGate` at 95 %) are still fitted (both in the self-test; the allowances
loosened ChatGPT's canvases pushed against a side until the next review, below). **No key in an
image prompt** (minor): five What lines named another entry (`procuratiaEnd` "as procuratia",
`smCutW` "as smCutS", `smCutW3` "as smCutW, 3 tiles long", `smApse` "drawn by smCiborium", `vBargeJ`
"the barge of vBargeI") and four Avoid lines ("as procuratia", "as smWallN", "as vBargeI", "as
vPavilionA"): the description is put in, in the entry's own footprint and axis (`PROMPT_WORDS`), an
"as <key>" avoid is that key's (`avoid_of()`), and `check_texts()` fails on any key of the catalogue in
an image prompt but the other briefs' (`hound`, `tear`, `mask`, `halo` are words too). **The backdrop**
(nit) asks for 1024 x 1024 alone, reduced by the script to its 128 x 128 (it said "no other size" and
"drawn 4x it is 512 x 512"). **The game's style image** (nit): `attach/style-game.png` is built at kit
time, the St Mark's shot cut below the story HUD's band (its top 280 px: the 70 px of
`STORY.GOAL_POINTER.VISIBLE_TOP` at the shots' x4); looked at among the nine level 3 shots, it has the
most real art below the band (its characters, the mosaic floor, two small blocks; the Lido's landing is
as flat but five blocks). **The branch** (nit) stays a constant, `BRANCH`: derived from git, the
committed texts would be stale (`--check` failing) on every other checkout, and the branch the owner
uploads to is a decision, not the checkout's; a build on another branch says so, and the README says to
change it and make the kit again. Checks: the self-test (271 ok, the game's loader), `npm test`, the
kit's `--check`; the 70 earlier deliveries in dry runs keep every verdict (the Ignored heading and
wording, the room's words); made-up props at their rooms' x4 and on ChatGPT's canvases come in at the
whole room, 14 of 14 each, and the last round's sweep 48 of 48.

## The kit's fifth review (2026-12-15)

The review of "Level 3's rooms" found one regression and three small points; each was reproduced first
(the reviewer's made-up zips and sweeps). **A held file claimed its key** (minor, a regression of that
round): `import_delivery` recorded a key as soon as its first file was read, so an original held as too
tall and its redo side by side in one delivery (`Venice_Art_01/vl1x2b.png`, `Venice_Art_01_redo1/vl1x2b.png`,
or a held file at the root and a good one in `Venice_Art_Kit/`) ended with nothing imported, the redo
refused as "delivered twice ... (the nearest the delivery's root)" though both were at one depth. The
order stays (nearest the delivery's root, then by name), but a key is claimed only once a file of it
comes in: one held or refused lets the next try, IMPORT.md names both (the held row "(`...redo1/vl1x2b.png`
came in instead)", the imported one "from `...redo1/vl1x2b.png` (`Venice_Art_01/vl1x2b.png` held: too
tall)"), and another good file is refused as "delivered twice: `X` came in (read first: nearest the
delivery's root, then by name)", true at one depth too. Three self-tests (a held root file and a good
nested one, a held original and its redo at one depth, two good files at two depths). **A drawing
pushed against a side of ChatGPT's canvas** (nit): the x4 allowances of the last round (a corner cut
within a pixel of the drawing of the canvas's edge, 32 px on the pier's x32 canvas; the width to at
least `EXACT_PX`) took a drawing filling 96-97 % of 1024 x 1024 for `smPierCut`, 2 px from one side, or
98 % of 1024 x 1536 for the ciborium, as drawn a pixel narrow. On a canvas `MODEL_K` (8) times its frame or
more, an image model's, a corner is cut only on the canvas's edge column and the width is read to 2 %
alone, as before that round; x4 keeps the allowances. The sweeps keep every verdict but those: the
374 x4 drawings shifted on their canvases all taken as drawn, the 50 centred ChatGPT-canvas cases all
fitted, the off-centre ones fitted to the whole frame again (and the pier at 97 % in the middle); a
wider sweep (five frames, fills 50 % to all that fits, in the middle and 2 px from either side, the
foot 4 px or 2 % over the canvas's foot) fits all 726, where the last round took 8 as drawn.
**`smCutS`'s words** (nit): "Both faces show: the +i face ...; the -i face cannot be seen" now reads as
`smCutW`'s, "The +i face ...; the -i face cannot be seen" (`scripts/venice/catalogue.py` and
`catalogue.json`; only its page changed); no other entry says a face shows and cannot be seen. **The
style shots** (nit): the zip's `style/` held the five level 3 shots whole, with the HUD's band (the
title, MENU, the meters) an image model may copy; they are cut below it as the kit is built, as
`attach/style-game.png` is (`below_hud()`), and the texts say `style/` is the game without its HUD; the
zip is the same byte for byte built twice. **A margin** (asked): the kit did not ask for one, and a
drawing opaque to its canvas's edges in one colour has that border cleared as background (the
importer's rule for a flat ground, kept); RULES 7, PROMPT's checks and every image prompt but the
backdrop's now ask for a clear margin of empty canvas on every side. Checks: the self-test (278 ok, the
game's loader), the pages (only `smCutS`'s changed), the kit and its `--check`, `npm test`, the build;
112 earlier deliveries in dry runs through the last commit and this one: only the four made-up
duplicate zips differ, as intended (two now import the good file).

**After the fifth review's check** (two minors and a nit, 2026-12-15): **a redraw delivered with its original**:
of a key's files that both pass, the one read first came in, and at one depth that was the original
(`Venice_Art_12/` sorts before `Venice_Art_12_redo1/`), so a prop redrawn because the owner disliked it
(props are never held) was refused as delivered twice when both zips were unzipped together. A
delivered file's order (`depth`) now puts the latest `_redoN` folder first, then the fewest folders,
then the name; the refusal reads "(read first: the latest _redo folder, then nearest the delivery's
root, then by name)". The self-test's same-depth case is turned round (a redo held as too tall beside
its good original: the original comes in, the report naming both), and a new one delivers an original
and two redos, all good: `_redo2` comes in, the others are refused as delivered twice. **The canons'
houses** (`sanMarcoCanonica`, batch 2): its words said only its roof and west face show, its footprint
gave it a south face along 3 tiles (the Doge's palace stands against that face in the game, which the
words never said); they now describe both faces, the south one plain brick, and say why it is mostly
hidden (`scripts/venice/catalogue.py` and `catalogue.json`; its page and the kit rebuilt).
**An unreadable file's refusal** (nit): it quoted Python's error with an object's address
(`<_io.BytesIO object at 0x...>`), so the same delivery gave a different IMPORT.md each run; the
address is dropped. 129 earlier deliveries in dry runs through the last commit and this one: only the
two made-up zips of an original and its good redos change verdict (the latest redo comes in), the rest
only in wording.

## Level 3's first delivery (2026-12-15)

**The zip.** The owner had ChatGPT draw the whole kit and uploaded one zip for all twelve batches,
`Venice_Art_Complete.zip`, to the default branch, instead of a zip a batch. It was brought onto the
working branch as delivered (`zips/Venice_Art_Complete.zip`) and imported whole (`import_brief.py`,
`docs/art-brief/level3/IMPORT.md`): **83 drawings, none held or refused** — the 66 buildings and
ships the three stages place (every kind they place; the six dressed ships of 4.1 were not asked
for), 14 props of the zone atlas, the lagoon backdrop, the surcoat and the lance. All came drawn at
x4 and were scaled x0.25 (by their footprint's corners, their posts' feet or their room), but four:
the three banners, resampled by their height over the foot (x0.254, their soft edges cut, 75 colours
reduced to 64), and the round pavilion by its wall (x0.251); the backdrop came at x8 and was reduced.
The atlases they replace are in `art-archive/venice-before-first-delivery/`. Every block of level 3
is gone from the game: no label shows.

**The review** (both banks, upright and sideways, flat, curved and globe) found problems of two
kinds. **Ours, fixed:**
- **Ships drawn into each other**: a drawn hull is wider than its tile. The Molo's two galleys at
  (24, 54) and (24, 55) were drawn one into the other; they are moored at (24, 52) and (24, 55). The
  Lido's ships at anchor (the prop 'G') at (52, 42) and (66, 42) stood in the bows of the transport
  (49, 38) and the round ship (63, 37); they are at (55, 42) and (70, 41). A new check of the plan,
  `ships_touching` (scripts/venice/vplan.py; plan.py prints it; `tests/venicePlan.test.ts`), keeps two
  ships' footprints 2 tiles apart and a 'G' 3 from any ship or another 'G'; run on the old plan it
  finds exactly those three. The apron's galleys too came in L-shaped pairs: none is drawn within
  `APRON_GALLEY_GAP` (3) tiles of another now (`systems/world/apron.ts`, of the tiles drawn there the
  one with the least hash; `tests/apron.test.ts`).
- **The ground under an open building** (the pavilions, the awnings, the shed, the ciborium, the
  screens) showed the khaki of the zone's undelivered `wallBase_0` or a grey plate: a '%' tile has no
  floor. The floor designs now floor every building on land with the floor most of the ground round
  it has (`floor_design` in vplan.py; both banks' `3:venice`, `3:stMarks`, `3:lido` written again, no
  other design touched), the game draws a design's frame on a wall tile only under a building
  (`floorFrameForGround(..., underBuilding)`, `MapRenderer`, `World`; `tests/environment.test.ts`),
  and no masonry edge rims it.
- **The curved world and the globe cut a building into steps**: each 16 px column took the drop at its
  own foot. All of a building's columns take the one drop at its footprint's middle
  (`BuildingGroup.centre`, `World.render`), so it moves down whole.
- **The green banner and a tent read as a parasol**: the banner (57, 26) stood on the screen column of
  the door of the tent behind it. It stands at its lane's foot, (59, 26).
- **The ambo hid a chancel screen**: at (15, 8) it stood in front of the south screen (13, 7). It
  stands against the south wall past the screens' end, (18, 8), the Doge's '0' at its foot (15, 10;
  the tableau rule still met).
- **San Geminiano's words against its footprint**: they put the apse on the west end (+j) and the
  portal on the south flank (+i), but its 4 x 3 footprint makes +j the long face, and the drawing
  muddled an end and a flank. The words now draw it broad, its ridge running east from the middle of
  the wide west end, the apse on that end, the portal and two windows on the short south flank
  (`scripts/venice/catalogue.py`, `catalogue.json`, its page, the kit). The footprint stays: as 3 x 4
  its frame would keep its size but not its anchor, the delivered drawing would be refused by the
  game and its block would come back.
- **No gold in the basilica**: the palette had none, so the mosaics and the Pala d'Oro came pink,
  brown and beige. `palette.accents.gold` (#d2b06d, shaded #8e5b3b, lit #e3cc98: colours of the
  VIBRANT ramps, so the importer's palette report is unchanged) is named in the colour line of the
  four keys whose words say gold (`chatgpt_kit.py`); the drawings still need their redraw.
- The label tests (`tests/venicePlan.test.ts`) now hold their rules on the blocks still undelivered
  (none today) and check that both banks draw the same kinds.

**The drawings' own, to redraw by ChatGPT** (docs/BACKLOG.md, section 6.13, the correction for each):
`vHullOnStocks` (the hull floating, tilted) and `smPier` (reads as broken), the majors; then
`sanGeminiano` (to its new words), `sanMarco` (mushroom-cap domes), `vBannerBlue` / `vBannerGreen` /
`vBannerRed` (blotchy crosses, the red reads white), `smApse` / `smWallN` / `smWallE` / `smCiborium`
(in gold), `galley_1` (stub masts), `vGalleyI` / `vGalleyJ` (no oars, spur or castle), `kitSurcoat`
/ `kitLance` (the cross does not show; a fish bone), `arsenaleGate` (no crenellations); cosmetic, in a
round that happens anyway, `tent_0`, `vh3x3b`, `vine_0`. Left in the game as nits (section 6.14): the
transports have no mooring lines, the backdrop is rarely seen, the lance lies by the water, and 4.1's
quays keep the zone's frames this delivery did not redraw.

**Checks**: `npm test` (1801), `npm run build`, `npm run smoke -- 3.1 3.2 3.3 3.4 4.1 kit`, `npm run
playtest -- --from 3.1 --to 3.4` (action time 257 s), the kit's `--check`, `npm run
screens:environments` and `npm run screens -- world` upright and sideways in both banks (looked at:
the galleys apart, the floor under the pavilions and the ciborium, the ambo by the south wall, the
banner off the tent, the ships whole on the globe). `npm run lock -- check` failed only on level 3:
the captures `story-3.4`, `story-3.4-new` and `story-3.4-globe` (the drawings, the moved banner, the
ship whole on the globe, the Lido's treats laid anew by its changed rows) and `story-4.1` (the
zone's props on 4.1's quays; the same capture before the fixes), and the two playtests and saves from
3.2 on. `npm run playtest -- --from 4.1` gives the same reports byte for byte before and after the
fixes, so levels 4 to 8 move only by the seeded stream and the belly level 3 leaves behind. The
baselines were recorded again (docs/baselines/README.md, its note of 2026-12-15), and a check after
the record holds.

## The port to Godot 4.8 (2026-12-15, the owner)

The game moves from TypeScript + PixiJS + Capacitor to Godot, the same game scene for scene and number for number;
the plan, its reasons and the alternatives turned down are `docs/godot-port/README.md`, section 2 (D1 to D14), the
ledger `docs/godot-port/STATUS.md`. In short:

- **D1** Godot 4.8-stable, the standard build, pinned in `scripts/godot/setup.sh` (4.7.2 the fallback). **D2** typed
  GDScript (untyped declarations, integer division and shadowed globals are errors), no C# or GDExtension. **D3** the
  Compatibility renderer everywhere (the only web renderer).
- **D4** the project in `godot/`; the shipped art copied into `godot/art/` by `scripts/godot/sync_art.py` (not in git,
  never linked) until the switch-over moves it there. **D5** the TypeScript game is the reference and is not edited
  during the port (tools under `scripts/godot/`, `godot:*` commands, one watcher line in `vite.config.ts`). **D6** a 1:1
  port by path, the TS architecture kept (one fixed-step loop, own renderer, camera, collision, input, text), typed stubs
  for forward references.
- **D7** parity proven by fixtures, traces and the playtest report, pixels by eye then locked. **D8** JS semantics kept
  exactly where they decide behaviour (`JsMath`, `SvRandom`, `StableSort`, number text), the platform's transcendental
  maths compared within a few ulps. **D9** the project's own 74-line test runner, no addons.
- **D10** platforms through Godot's export presets ("Web", "Web Green Zone", "Android", "Android Green Zone", "Android
  Release", "Android Green Zone Release", "iOS"); during the port the apps are "SV GODOT" and "SV GZ GODOT"
  (`com.zampano.supervillained.godot[.greenzone]`), all signed with one committed debug key,
  `godot/keystores/port-debug.keystore` (password `android`: not a secret). **D11** saves: the same JSON; testers on
  phones start a new game in the Godot builds; the web imports the old keys once (phase 17).
- **D12** a vertical slice first (a hello APK, then menus, art, a walk, the Green Zone edition, then the story). **D13**
  a DEBUG menu in debug exports only. **D14** data where tools write it (maps, manifest, edition lists as JSON exported
  from the TS), code where people write it (logic and the chapter scripts ported by hand), code-drawn placeholders
  baked once.

Phase 00 (bootstrap) on the way: the title's animated WebP (`assets/starting-page-images/app/`), copied as the plan
says, cannot be decoded by Godot 4.8 ("Failed decoding WebP image"), so `sync_art.py` writes Godot's "Skip" import
beside it (not imported, not exported) until phase 03 adds its frames; `scripts/godot/verify.sh` runs each later
check (dump, bake, edition filter, tools data, smoke) as soon as the phase that makes it has made it, by the name its
phase file gives; `scripts/godot/export.sh` fails an APK whose signer is not the port key (the fallback key `setup.sh`
gives the editor would verify too, and the phone would refuse the update); `godot/default_bus_layout.tres` holds the
Music and SFX buses the audio engine of phase 03 sends to. The Android preset's adaptive icon, planned for phase 17, is
set already from the current app's own layers (`godot/icon_foreground.png`: the Capacitor app's 432 px
`ic_launcher_foreground.png`, made by `scripts/gen-android-assets.mjs` inside the safe circle; `godot/icon_background.png`:
its background colour #3E2846), so the test app's icon is not the 192 px icon stretched and cut by the launcher's
mask; phase 17 makes all of them with that script.

Phase 01 (foundations) on the way, all tooling or port-side helpers, none changing the game:
- **config.gd's exact quotients** are written `<odd integer mantissa> / <power of two>.0 [/ ...]`, each power of two at
  most 2^30, the mantissa an integer literal: the phase file's form `<mantissa>.0 / <power of two>.0` is not safe, since
  Godot's float parser misreads some 16- and 17-digit literals even when they are whole (`9007199254740991.0` comes out
  1 ulp low). Godot reads 3 of the config's 947 leaves to other bits (`LOOP.STEP`, `PLAYER.FACING_HYSTERESIS.EXACT_CLEAR`,
  `ENERGY.IDLE_RECOVERY_RATIO`); `godot/tools/config_readback.gd` finds them and `test_config_lock.gd` proves every leaf.
  A listed whole number is written `float(<integer>) * 2^k.0 ...` (Godot misreads long whole-number literals too). For
  the same reason the conventions lint refuses, in `godot/src/` outside the generated config, a float literal Godot does
  not read exactly: measured on 18,179 literals, Godot reads the written digits as an integer M times 10^X and is exact
  only when M has at most 18 digits, M <= 2^53 and |X| <= 22 (`1.0e-300` and `1.0e24`, short as they are, come out an
  ulp off).
- **`JsMath` holds a little more than the plan listed**, each an exact JS rule: `max`/`min` (NaN and signed zeros, where
  Godot's `maxf`/`minf` differ), `shr`, `hypot3`/`hypot_n`, the typed arrays' stores (`u8_clamp` for a
  `Uint8ClampedArray`, `fround` for a `Float32Array`); the wrappers keep JS's domain rules where Godot's built-ins differ
  (Godot's `asin`/`acos` clamp to [-1, 1] where JS gives NaN; `pow`'s NaN rules) and V8's exact cases of `pow` (fdlibm:
  `x ** 2` is `x * x`). Checked against the page: every exact table bit for bit; the wrapped functions within 1 ulp
  (3,000 samples each, most bit-exact). `JsNumber.parse_decimal` reads `+x.toFixed(n)` back exactly.
- **The fixtures** are written one case to a line; a file over 1 MB is refused (`scripts/godot/dump/run.mjs`), and
  `binary()` writes one as `.bin` (little-endian float64) with its layout beside it; every NaN is written as the
  canonical one (V8 does not keep a NaN's sign and payload from run to run, which made a dump differ between runs);
  `INDEX.json` keeps a fixture's commit until its content changes; `--check` also fails on an area no dump makes any
  more and on a stray file. `scripts/godot/tsconfig.json` typechecks the port's TS
  tools (first step of `npm run godot:verify`).
- **The conventions lint** (`godot/tests/unit/test_conventions.gd`) also refuses `roundf`, `roundi`, `posmod`, the
  hyperbolic functions and Godot's helpers with no TS twin (`snappedf`, `ease`, `lerp_angle`...), `**`, a bare `.sort()`,
  `shuffle` and `pick_random`, `JSON` outside `port/`, float32 types in `systems/`, a `@warning_ignore` of the warnings
  that are errors outside `port/`, a `.tscn` or `.tres` referring to art, and a `## Port of` header naming another file
  than its `FILES.md` target; a line may opt out with `# lint-ok: <reason>`.
- **The traces** (`scripts/godot/ts_trace.mjs`): a story line also names its sub-level (`sub`: a trace runs on into
  the next sub-level, as the playtest does); `minis` as the report writes them; the Green Zone's `time` is its stats'
  time and its line adds `facing` and `playerState`; a story step built as an object literal has the kind `"Object"`;
  input events are JSON at step numbers, checked before the run.
- **Shared inner classes** for the TS's object types: `SvProjection.Vec2`, `Depth.Rect`, `Depth.Sortable`, `SvCurve.Bend`
  (the TS `Curve`, a Godot class name).

Phase 02 (runtime core) on the way, the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game):
- **`Game` is not an autoload.** Godot instantiates autoloads under the test runner's `-s` too, so an autoload `Game`
  would boot a game in every test run. `Game` is a `Node` made by `Boot.boot_game` (as `bootGame` makes `new Game`); its
  `_process` drives the loop, as the plan's D6 wants. The autoload `Sv` stands for `window.__sv` and is passive; since
  Godot's parse check knows no autoload names, scripts reach it through `Runner.sv()`.
- **The view's background** is the TS app's (`#0c3a10`, `bootGame`'s `background`), painted under the scenes, where the
  phase file said a black clear; the window around the view is black, as the page is.
- **Headless runs** have a 400 x 860 window (the project's, or `--size`): headless Godot reports 64 x 64 and ignores
  `--resolution`. Every runner counts as a touch screen and seeds the random stream, as the harness's pages do.
- **The pixel font is the atlas the browser drew** (`npm run godot:bake`, `godot/art-baked/font/`), with no monospace
  fallback; `PixelText` and the logo bake on the CPU through `Canvas2D`, which composites as Chromium's canvas does
  (Skia's rounding measured and reproduced: every reference pixel equal, glows included). The texture holds the
  unpremultiplied pixels (PIXI uploads premultiplied ones), so a glow pixel may blend less than one level apart on
  screen. The reference renders are a dump area (`text`), not the bake's, since `godot:dump:check` polices the fixtures.
- **`SvGraphics`** stands for PIXI's `Graphics` (a recording `Node2D`); it cuts a fill's alpha to a byte as PIXI does.
- **Storage** is one JSON file per key under `user://storage/`, written to a temporary file and renamed; `JsJson`
  writes whole numbers as integers and every number so that it reads back to the same double (3 of 651 corpus texts
  are spelt otherwise than JS spells them), and parses strictly (ECMA-404). `Format.formatSavedAt` uses the time zone's
  offset of today for every date (JS uses the date's own: one hour across a summer-time change).
- **Platform**: OPTIONS > LANDSCAPE turns the app with `SCREEN_SENSOR` (Android's FULL_USER, which keeps the rotation
  lock; the Capacitor plugin used USER); links open only for http and https on phones; a desktop with a touch screen
  counts as one (`DisplayServer.is_touchscreen_available()`; the TS asks for a coarse primary pointer); the mouse's
  back and forward buttons are ignored. `SvInput.attach` takes the canvas's hit test, so a finger on the black bars
  starts nothing, as on the TS canvas.
- **The DEBUG menu** (D13) is the first scene of every build until the title exists (phase 06), the web export
  included; its OPTIONS has the full game's rows, LEVELS (REPLAY) and WONDERS BOOK doing nothing yet and ART switching
  the setting only. Its Back is QUIT; Escape does nothing there, as on the TS title.
- **The text glitch's padding** (PIXI's 14 px) is a constant for phase 06, which draws the lettering with that margin;
  the blur is a chain of SubViewports, one per PIXI pass.
- Found on the way: GDScript keeps one constant for a function's `0.0` and `-0.0` literals (the conventions lint now
  refuses a literal `-0.0`; two phase 01 tests made -0 at run time).

Phase 03 (assets and audio), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner can see only the ones marked so, and only in the DEBUG menu or if a
delivered file goes missing):
- **The placeholders are baked into pages.** The phase file asked for one PNG per drawing under
  `godot/art-baked/<bank>/<palette>/`; the bake writes each distinct drawing once (deduplicated by size and pixels) into
  1024-wide pages, `godot/art-baked/placeholders/page_NN.png`, with `index.json` naming, for the palette-independent
  drawings (`common`) and for each palette (its canonical JSON, keyed by FNV-1a), which drawing each texture name uses:
  3,342 drawings in 9 pages, 0.86 MB. The bake runs the real TS builds with run-time patches only (src/ untouched) and
  tells a drawing from delivered art by object identity; delivered art is never copied. Each palette's table holds every
  drawing `buildLevelTextures` makes (the palette built once more without its `environment`, which no drawing reads), so
  `build.gd` is a faithful port: every entry made from its drawing, then `withEnvironmentArt` picks the delivered ones.
  The registry fixtures (`godot/tests/fixtures/assets/`, a dump area so `godot:dump:check` polices them) record every
  name each TS build registers with its file, region, anchor and trim; `test_registry.gd` rebuilds each in Godot.
- **No fallback figures for delivered characters.** Every character has a delivered sheet or atlas that loads, so the TS
  draws no `CAST_SPECS` figure and none is baked; a sheet missing in Godot shows the registry's white texture and its
  warning (the TS would draw a figure). A palette the bake does not know (only if a bank failed to load) likewise
  shows missing textures where the TS would draw with the THEMES colours.
- **Textures are regions, not copies.** `Textures.Tex` is an `AtlasTexture` of the loaded PNG (a trimmed cast frame
  placed by its margin, as PIXI's `orig`/`trim`) with its anchor in pixels; `pack_atlas` registers each region where it
  lies, in the TS's packing order. Downscale and the tests read straight RGBA from the lossless imports (the TS reads
  through a premultiplied canvas: a translucent pixel may differ by one step).
- **Loading is synchronous.** A bank (`preload_environment_art`), the boot's sheets, the title's frames and the recorded
  sounds load at once; the TS's "keep the old bank until the new one is decoded, last asked wins" has no intermediate
  state here (a short hitch on OPTIONS > ART). Error texts of failed loads are the TS's where it writes them, else
  Chromium's (`EncodingError: The source image cannot be decoded.`).
- **The title's frames are made offline** by `scripts/godot/sync_art.py` with Pillow (Godot cannot decode the animated
  WebP), cropped as `titleAnim.ts` crops and stored at twice the largest upright title width (248 x 334); other widths
  are resized from those (bilinear on premultiplied pixels, as Chromium's high-quality resize behaves), so a sideways
  title above 124 px wide is drawn up from them and a little softer than the TS's. Pillow and ffmpeg join
  `scripts/godot/setup.sh`.
- **Sounds are baked.** The synth is ported bit-exact (every patch, beat sound, the medieval loop and the band's
  instruments equal the TS's float32 renders) and baked once by `godot/tools/bake_sounds.gd` into 16-bit WAVs at
  22,050 Hz (`npm run godot:sounds`, `--check` in `godot:verify`); the band's bucket is the bark decoded by ffmpeg at
  48 kHz (the AudioContext's rate on phones; the TS's DSP depends on the rate). The recordings' leading-silence trims are
  a table measured from Chromium's decode. `AudioEngine` is a `Node` under `Game`: buses Master/Music/SFX, a pool of
  players, the 45 ms throttle, delays and the clock counted on the logic clock (a delayed sound starts on the first step
  at or after its time, up to 1/60 s late), gain ramps followed per frame, music paused in place, and a `locked` mode for
  the runners and tests (nothing plays, as under the TS harness). A voice stopped before it starts never plays.
- **Scaled sprites at half pixels** (seen in DEBUG > SPRITES, scale 0.375): Godot's vertex snap rounds an exact half
  down and right and breaks texel ties upward, deterministically; PIXI on SwiftShader mostly rounds up and breaks ties
  irregularly, so a tiny figure may sit 1 px apart or pick a neighbouring texel (the frame, direction, anchor and scale
  are the TS's: `test_sprite_viewer_layout.gd`). Sprites at scale 1 are not affected. Owner-visible, DEBUG only.
- **The DEBUG menu** gains SPRITES (every character, a page at a time; the viewer, also `--debug=sprites --char=<key>`),
  SOUNDS (every effect and track by name, the story's added first, played with `always`) and ART (the bank in use);
  OPTIONS' ART opened from it now switches the bank in use, as `WalkFlow.toggleArt` does, and its BACK rebuilds the menu
  under the glitch (the stand-in for the title, phase 06).
- **Data files.** `godot/data/` holds what the TS exports as data (maps with their final rows, themes, plans, level 1,
  the manifest, the brief's strips, the edition lists), written by the `data` dump area and read with `JsData.load`
  (doubles as "d:" bits). A JS object's integer-like keys come first, so the map parser rebuilds its markers in
  ascending digit order.

Phase 04 (world), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`, "Deviations"; none
changes a rule of the game; the owner sees them only in DEBUG > STAGES):
- **The curved world through a SubViewport.** PIXI puts the curve filter on the ground layer; Godot cannot filter a
  node's subtree, so while OPTIONS > WORLD is curved or globe `CurveFilter` moves the ground layer into a `SubViewport` of
  the filter's area (view width x view height plus the reach; transparent, nearest, pixel-snapped like the logical view)
  and shows it through `godot/shaders/curve.gdshader` on a `Sprite2D` standing at the layer's index; flat, the layer goes
  back and the viewport stops updating. The shader does the TS's maths per pixel in the area's own pixels (the screen
  offset cancels out; the dome's centre is passed in the ground's px; `blend_premul_alpha` for the viewport's texture).
  The upright things are moved by `drop_at` as in the TS. Checked by fixtures (every drop, reach and position over 600
  steps curved and globe on three stages) and by eye (`gz-walk-curved`: a few single pixels differ where SwiftShader and
  llvmpipe break texel ties otherwise).
- **The painter's sort is the child order.** `World.render` sorts the visible entities with `StableSort` and
  `Depth.compare_depth` as the TS does and applies the result as the object layer's child order (`move_child`, only where
  an index changes), not with `z_index`; hidden entities end up after the visible ones. The cull loop has
  `Entity.screen_rect` and `Depth.rects_overlap` written out (same doubles and decisions, no allocation per entity: the
  city's render fell from 7.3-8.0 ms to 3.6 ms headless); it holds while no entity overrides `screenRect` (none does).
- **Kept doubles.** An entity's position is kept as the TS's doubles (`Entity.pos_x`, `pos_y`, set by `sync`; the curved
  drop adds to `pos_y`); the node's float32 position is never read back.
- **The map renderer's chunks draw records.** Each 8 x 8 chunk is a node drawing its tile records in `_draw()` in PIXI's
  display-list order (tiles with their terrain details, then overlays), redrawn only when a record changes; a record keeps
  its first texture's anchor fraction across frames, as a PIXI sprite. The animated tiles' frame names of a tick are
  built once and each texture asked of the registry once (`MapRenderer._animate`: the same textures, decisions and
  first-need order; the city's deep-water tick fell from about 5 ms to under 3 ms). The backdrop (a PIXI `TilingSprite`)
  is a grid of region draws.
- **Graphics strokes and container alpha.** `SvGraphics` (PIXI's Graphics as a recording node) builds PIXI's exact
  vertices for circles, arcs and polygons and fills them with `draw_colored_polygon`, but strokes them with Godot's
  `draw_polyline` rather than PIXI's mitred joins (a corner pixel may differ); a container's alpha (the touch hints at
  0.55, RUN dimmed to 0.6) is `modulate.a`, applied after the fill's alpha is cut to a byte (one level apart at most).
  The touch controls' layouts, rings and instructions equal the TS's (fixtures); the pixels are tier 4.
- **The exit landmarks on LEVEL_1's palette** are checked through a fixture of the TS's measures (the port bakes no
  drawing for that palette) plus a check that every baked drawing has the same alpha in both Green Zone palettes.
- **Throws and freeing.** `World`'s throws (a building that does not fit, `replaceBuilding` across footprints) are
  `push_error` with the TS's message and a return; `World.destroy()` and `Entity.destroy()` remove the node now and
  `queue_free()` it. A building column whose drawing is narrower than its footprint logs one error and stops, as the TS's
  throw does.
- **DEBUG > STAGES** (README D13): every story stage and the Green Zone, walked by Zampanò in his plain skin with the
  touch controls and no HUD, rules or foes, built as `StoryStage.setStage` and the Green Zone build them (the stage's
  chapter, palette, floor design, apron, buildings, curve, the story's top reach); the walk runner
  (`--runner=walk --stage=<key>`) times it, the smoke group `stages` walks all 34 in both banks, flat, curved and globe.
  Its TS twin (`scripts/godot/stage_walk.ts`) gives the walk fixtures and the screenshots' TS side, so the stage sheets
  compare like for like (the phase file's `docs/screens/environments/` are full story scenes with costumes, HUD and cast).

Phase 05 (Green Zone play), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner sees only the walk's way in and out, DEBUG > GREEN ZONE,
until the flow comes in phase 06):
- **The controllers get the world, not the scene.** The TS hands `Rules`, `Threats` and the `Ambush` the scene itself
  (`this`); the port hands them `GameScene.Access`, a small object with the scene's map, player, events, `add_entity`
  and `remove_entity` over the same World and Emitter, because the scene held in a controller's field would be a
  reference cycle Godot never frees. For the same reason the four closures the TS writes over `this` read locals
  (`threats.attack_held`, the ambush's view, GameFx's bubble state and `terrain_at`); a test checks that a dropped
  scene is freed with its rules, effects and map. `Threats` and the `Ambush` type their rules as `Rules` and the band
  as `Ambush` (the TS's `BarkedBand`) where the TS tests pass partial objects cast to them, so the Godot tests' fakes
  are subclasses (`FakeRules extends Rules`, laying no treats; `Presses extends SvInput`; `FreeMap extends GameMap`).
- **The attack glitch through a SubViewport.** PIXI puts the glitch filter on the world's root during the pug's attack;
  `GameScene.WorldGlitch` moves `world.root` into a SubViewport of the view's size and shows it through
  `GlitchFilter.material` on a Sprite2D in its place, on and off at exactly the TS's points (`_update_attack_fx`;
  `world_glitched()` is the TS's test that the filters are `[attackFilter]`); `resize` sizes the viewport and the
  filter's input size (PIXI's filter frame is the screen); its nodes are freed with the scene, even mid-attack. It
  knows only the attack's filter: phase 06 needs one holder for the world root's filters (the title's blur and glitch,
  `startPlaying` clearing them all).
- **The walk stands alone until the flow.** `GameScene.play_alone` does what `WalkFlow.newGameScene`, `replaceAll` and
  `startPlaying` do; the walk's end, its game over, MENU and Back go back to a new DEBUG menu (`back_to_debug_menu`:
  the controls off and the joystick released at once, then under the glitch the loops and music stopped), standing for
  the Level End, Game Over and pause screens of phase 06. DEBUG > GREEN ZONE (the first row, under the glitch as the
  edition's PLAY) and `--skip=game` (with `--level=N`, read as JS's `Number` reads it; LEVEL_1 for any other number)
  open it. `GameScene.Hooks` holds the hooks as Callables (an empty one is absent; a hook that takes no parameter is
  called without the scene); `GameScene.exit` leaves the joystick on, as the TS does. `Sv.scene()` is now the walk
  when one is on the stack (`Sv.current()` stands for `flow.current`), else the top; `Sv.face_toward` is the TS's
  `faceToward`; the trace runner reads `top()`, as the TS's trace does.
- **Names Godot owns.** The TS's `Popup` record is `Popups.PopupEntry` (Godot has a `Popup` class), `Shout.show` is
  `show_word`, the radar's, the hunger bar's and the magnet rings' `draw` is `paint`, an actor's sight `range` is
  `sight_range` and its PIXI name the member `label`, and a `seed` parameter is `seed_value`.
- **PIXI's ellipse.** `SvGraphics` has none: `RingLayer.EllipseGraphics` adds it (the outline points of PIXI 8.23's
  `buildCircle` for an Ellipse, through `JsMath`), for the rings, the hide marker and the magnet rings. One difference
  no caller reaches: a `line_to` straight after an ellipse starts from its last outline point, where PIXI starts from
  its centre (BACKLOG: move `ellipse` into `sv_graphics.gd`).
- **The rider's mask is a texture region.** PIXI masks a mounted man's legs with a rectangle; `Actor.RiderMask` keeps
  its place and `_apply_rider_mask` shows the frame's rows above the saddle line as the Sprite2D's `region_rect` (in
  `sync`, `mount` and `dismount`); the mask's other edges lie outside every frame (a test checks it at every masked
  step).
- **Values for the TS's undefined and null.** Event payloads are Dictionaries with the TS's camelCase keys in the
  interface's order (`Events.PAYLOAD_KEYS` lists them; score's undefined `label` is ""); a behaviour, a burst's options
  and the ambush's settings are Dictionaries too, an absent key read as the TS reads undefined (`??`, truthiness).
  Where "" is a real value in the TS (a tip, a banner hint) null stands for none (`TipQueue.update`,
  `AttackBanner.update`, `title_boxes()`, and `Popups.keep_clear`, which the TS tells from []); an omitted number is
  NAN (`groundY`, a scripted progress), an omitted function an empty Callable (`random_spot_near`'s accept); an
  `AttackSignal` is "start", "end" or "". Counts are ints (`bark_back`'s result, `pollutionSurge`'s `tiles`), game
  numbers floats (`Bagnaskiz.hits`, every stat; `debug_state()` gives every number as a float).
- **-0 where PIXI keeps +0.** A PIXI point ignores a -0 set over 0; a Godot node keeps it (the ball's sprite y, a
  particle's place at times): the same pixels, and the tests compare those positions by value.
- **Plain floats where no NaN can come.** `Math.min` and `Math.max` are `minf` and `maxf` only in placement's hot loops
  (`edgeDistance` and the park's nearest-treat loops: squares and tile coordinates, never NaN or -0), and the hide
  spot's bounds use `ceili` and `floori` (the same for finite inputs); everywhere else `JsMath`. No NaN reaches an index
  today, and none must: `floori(NaN)` depends on the CPU (INT64_MIN on x86-64, 0 on ARM64, which is in bounds), where
  JS's `Math.floor(NaN)` fails every bounds check.
- **The replays check the dirt changed in each step.** Hashing the park's whole dirt field every step is too slow in
  GDScript, so the scripted replays (barkBack's 120 s run, a starving run to the game over, the critters' traces) hash
  the tiles the map marked changed during the step (index and float32 dirt, in the order marked; `map.changed` is then
  cleared, as the renderer would) and the whole field every 600 steps or at the end: the same check, since
  `stamp_dirt` marks every tile whose dirt changes. A replay's inputs come from a reactive script in the TS dump,
  recorded and replayed (Godot never re-runs it), its presses wait until read (no `ACTION_TTL`), and it steps the
  controllers alone in the scene's order (no World, no render). The two runs of the controllers and barkBack's own
  walks are bit-identical to the TS.
- **The traces' Godot side.** `godot/src/automation/trace.gd` (`--runner=trace --greenzone`) boots and steps as
  `ts_trace.mjs` does (seed 1, batches of 600 steps, a step's input events before it, one logic step and one render);
  Godot loads synchronously, so the batch end's `settle` has nothing to do there. `npm run godot:trace`
  (`scripts/godot/trace.sh`) runs both sides and `trace_diff.mjs`. The second input file, `greenzone-ambush.json`, is
  written by `scripts/godot/route_inputs.mjs`, a simple pilot playing the TS walk in the harness as `ts_trace.mjs` runs
  it (its stick rounded to 3 decimals before it is applied, so the file holds what the game read); a run is traced to
  its last event plus 50 steps, before the Level End's hook (the port has no Level End until 06). Both Green Zone
  traces show no difference (7,200 and 2,882 steps).
- **The unit suite's timeout is 900 s** (`scripts/godot/test.sh`; 300 s before): with this phase's replays the suite
  takes 4 min 43 s (the wander test alone about 29 s, the scene's 34 s, the systems' 13 to 20 s).
- **Freeing.** Pooled sprites and texts (particles, popups) and the glitch's viewport are freed with their owner
  (`NOTIFICATION_PREDELETE`; the TS leaves them to the collector); PIXI's `destroy()` of popup icons and bark waves is
  `remove_child` plus `queue_free`; a dismount frees the steed, as Zampanò's does.

Phase 06 (Green Zone edition), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner sees the first two):
- **The full game's title before the story.** Phase 06 ports the walk's half of `Flow` (core/flow/flow.gd): the title
  shows NEW GAME, CONTINUE, COUCH, OPTIONS, GLOSSARY, QUIT; until the story (phase 09) the story's four rows click and
  open the DEBUG menu over the title in a debug build (the test APKs; nothing but the click in a release build, none
  exported before phase 17), OPTIONS' LEVELS (REPLAY) and WONDERS BOOK do nothing, and Level End counts the story's
  coins as a new campaign's (0: the TS's `story.state.coins` with no saved story), as the TS's `?skip=game` does on a
  fresh install.
- **The DEBUG menu behind the title** (README D13): in a debug build of the full game, a finger held still on the
  SUPERVILLAINED lettering for two seconds, or F2, opens it over the title (automation/debug_gate.gd, real time, the
  window's own events); its Back and Escape close it. The edition has none (the TS edition has no debug URLs).
- **Two entries, one scene.** Godot has one main scene: its script (main.gd) loads `main_green_zone.gd` or
  `main_game.gd` by its path, so the edition never loads (nor static-initializes) a full-game class; the scan of what
  the edition reaches stands for the TS test's import walk.
- **The edition's files.** The TS bundles only what its entry imports; the Godot presets export every resource minus
  an exclude list written from the edition data (`scripts/godot/edition_filter.py`, checked fresh by verify): the
  sprites, bank files, music, baked sounds and data the edition never asks for are left out; every script is shipped
  (unreached ones are never loaded). The banks' cut manifests (vite.config.ts writes them into the TS edition's build)
  are exported by the data dump into `godot/data/edition/` and read by EnvironmentArt in the edition.
- **Container filters through SubViewports.** `FilterStack` (the walk's world root: the title's blur and film glitch,
  the attack's glitch) replaces phase 05's WorldGlitch; the title's lettering draws through a SubViewport of PIXI's
  filter frame (recomputed at layout and in `enter`, not at every render; its texture the frame's size: the shader works
  in texels from the frame's top either way), the footer's glow and the snap's halo through `BlurFilter.Chain` (frames
  fixed per layout, holding the halo at its largest). The lettering's and the glow's viewports keep rendering while the
  title is hidden under a menu (PIXI draws nothing then): time only.
- **Loads at once.** The title's portrait frames and the snap's picture are there synchronously: the TS's first layout
  with a reserved portrait height and its snap waiting for the picture's promise (a microtask after the steps of the
  frame or the automation batch that pushed it) never happen; a trace that crosses the level end would see the snap
  start up to a batch earlier (README, section 6: a TS load at a batch's end).
- **Blend and mask.** PIXI's 'add' blend is Godot's BLEND_MODE_ADD (the same colours; the alpha channel differs, unseen
  on the opaque view); the title's shine mask is `clip_children` (an opaque mask: the same result).
- **A scene never pushed frees its root** (SvScene's NOTIFICATION_PREDELETE): Level End is made before the snap and
  pushed when it finishes; were the snap taken off some other way, its root would otherwise stay an orphan node.
- **Automation.** The smoke groups and screens recipes start from the title (the DEBUG menu opened over it where they
  need it); recipes standing for a page at `?skip=game` reseed the stream (`Runner.play_fresh_walk`); the gz-* screens
  reach the briefing as the story's 1.0 does (`playWithBriefing` under a glitch) and are compared with TS twins made by
  the same calls (`scripts/godot/ts_shots.mjs`), since the baselines came through the story's card (SKIP SCENE in the
  pause, CONTINUE at Level End); `gz-card` (the story's card) comes with the story in phase 09. The web smoke plays the
  web export by keys with wall-clock waits (the web build has no automation hook).

Phase 07 (story engine), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner sees the last four, in the DEBUG menu):
- **The campaign is a Dictionary.** `CampaignState`, `Effects`, `Change`, a band, a kit, a belly and COUCH's summary are
  Dictionaries with the TS's camelCase keys, a state's in `newCampaign`'s order; every number in them is a float (JsJson
  reads every JSON number as one, and `[1] == [1.0]` is false), the lists untyped Arrays (as JSON gives them;
  `Array.filter` of a typed Array stays typed, so the lists are built by loops); saved as the TS's JSON text under
  Storage's item "story", the backups under the TS's keys; `beginAttempt` is `duplicate(true)`. The tests compare key
  order wherever it reaches a save (`CampaignCases.diff(..., ordered)`, the stored text exactly). The save's clock is
  injectable (`CampaignSave.clock`, a Callable giving ms; empty: the system clock); main_game.gd sets it to the
  harness's 1 January 2026 12:00 UTC under every runner (not `Runner.before_boot`: runner.gd is the edition's too and
  names no story class).
- **Damaged saves are logged and migrated where V8 throws.** On a version-1 save whose flags are no object or whose
  lecture scraps are no array, the TS's `migrateV1` (and so `loadCampaign`, and the TS game's story flow) stops with a
  TypeError, the backup already written; the port logs V8's exact message ("Cannot use 'in' operator to search for
  'pawOffered' in abc", "((intermediate value) ?? []).filter is not a function"), treats the value as empty, migrates and
  saves. `progressSummary` on a completed entry that is no string ("id.split is not a function", "Cannot read properties
  of null (reading 'split')") or a null book list: the message logged, the entry counted as no dream scene, the count
  null; the cases that do not throw are exact (a string's UTF-16 length, an object's `length`). A loaded version-3 book
  list that is no array fails with Godot's own error where the TS tests a substring or throws; meters and coins that are
  no numbers follow JS's `+`, `>=` and `-` exactly. A key of the JS prototype chain (`HOME_OBJECTS['toString']`,
  `speakerOf('constructor')`) finds nothing; a spread string spreads code points. No save the game wrote reaches any of
  these (BACKLOG for the TS's throws).
- **Number text.** The change labels (`${real}`, `${fx.coins}`), the option's cost and the screens' moment messages are
  JS's `String(x)` in full: `JsJson.number_text`, NaN and the infinities by name (`CampaignRules._number_string`,
  `ScreensRunner._js_string`), not `JsNumber.to_str` as the design note first said: to_str writes 17 digits for float
  noise ('+0.19999999999999929' where JS writes '+0.1999999999999993') and logs an error on the exponent forms; the
  fixtures caught both.
- **Names Godot owns.** `Object` owns `script` and `call`: a sub-level's `script` is `script_fn`, the factory `call` is
  `S.call_fn` (recorded as "call"); `CanvasItem` owns `show` and `hide`: `DialogueBox.show_line`/`hide_line`,
  `CardLayer.show_card`/`hide_card`, `Showcase.show_sprite`/`hide_showcase`. The step factories are `class_name S`, as
  the plan has the chapters write `S.say(...)`: a global class name shadowing a local is a parse error here
  (`shadowed_global_identifier`), so the four locals named `S` were renamed (`core/assets/build.gd`'s two, the TS's
  `const S = SPRITES`, and test_green_zone_edition.gd's to `SPR`; test_visor_slit.gd's `SLIT`, test_showcase.gd's
  `SHOW`); s.gd is a new file with no TS twin (`## New, no TS twin`, the lint's NEW_FILES).
- **Steps and their kinds.** `Step` is a RefCounted base whose optional methods are no-ops (what calling an absent
  optional method does in the TS); `kind` is the TS class name: `SayStep`, `AskStep`, `CardStep`, `ResumeStep`, and
  "Object" for a step the TS builds as an object literal (call, fx, wait, branch, objective, stage, actor, move, face,
  sound...: inner classes such as `ControlSteps.CallStep`, `WaitStep`, `StageSteps.MoveStep`, their state in the
  instance, rule 7). `ResumeStep` is the inner class `Step.ResumeStep`; `play` is a property whose getter calls an
  overridable `_play_kind()` (a member cannot be redeclared in a subclass, so the TS getter overriding a field becomes
  that).
- **No cycles: WeakRefs, and the timers cleared on exit.** The scene owns its helpers (`StoryRunner`, `StoryStage`,
  `StoryControls`, `StoryEffects`), each holding it through a WeakRef; so do the head gear and the carried label (their
  host) and the close-up's view lambdas; the dialogue's `portrait_for` is the bound method `portrait_of`, and the stage's
  curve source `game.world_curve` (phase 04's open item). `exit` also clears the `later` timers (a script's closure may
  capture the scene: memory only, nothing runs after exit either way), and a scene dropped without a stage or an exit
  frees its FX nodes. The TS's WeakMaps keyed by the scene (the carried label, the head gear) are the scene's own
  metadata (`story_carried`, `story_head_gear`). `StoryStage.apron_fill` is public: DEBUG > STAGES builds its stages
  with it, and its private copy is gone (phase 04's other open item).
- **Throws.** A TS throw is the logged message and a harmless result (rule 6): a missing marker gives (0, 0) (set_stage
  returns the world it built and goes no further, add_actor places no one and gives null); `actor()` of an unknown name
  gives null and the steps skip it (behave, face and emote do nothing, `move` waits out its 8 s where the TS throws every
  frame); a landmark or an actor without a stage logs the TS's message and gives `EXIT_LANDMARK_TOP` or null.
- **The bleach through SubViewport holders.** PIXI sets one ColorMatrixFilter as the filter of four layers of the world
  (7.1; 6.4 resets it). `FilterStack` (06) cannot hold them: it frames a container at the screen's origin, and these lie
  inside the world's root, which the camera moves every frame, two of them inside the curved world's own SubViewport. So
  `StoryEffects.BleachLayer` moves each into a transparent SubViewport shown through
  `godot/shaders/color_matrix.gdshader` (PIXI's frag line for line, premultiplied in and out, `blend_premul_alpha`) by a
  Sprite2D at the layer's index, the frame the viewport the layer is drawn in, followed after every `World.render`
  (`follow_bleach`): flat, the logical view, which clips as PIXI's `clipToViewport`; curved, the curve's area, which keeps
  the strip above the screen (the TS's `clipToViewport = !curve.wanted`). The TS refreshes that clip only when the
  bleach is set, so switching OPTIONS > WORLD mid-scene while bleached looks otherwise for a while (6.4 and 7.1 only). A
  CanvasGroup was tried first and dropped: inside the opaque logical view its back buffer keeps 2-bit alpha (RGB10_A2).
  `bleach` reads back the last value set (the TS's is setter-only; nothing reads it).
- **The fog's hole by earcut's bridge rule.** PIXI 8.23 fills a shape with holes through earcut 3.2.4, which silently
  drops a hole it cannot bridge (its leftmost point left of the outer ring, or no edge crossing its y), and attaches
  holes to the path's last shape only: the TS shows a uniform veil with no clear circle whenever the circle's leftmost
  point is left of the view or above or below it (any 192-px upright view at 7.5's SMOKE 0.82, every lower fog). The
  port keeps that bug: `ScreenOverlay.CutGraphics` records `cut()` as PIXI does and paints as PIXI's buildContextBatches
  does (`hole_bridged`, earcut's rule; the last shape only; a stroke with a hole strokes the hole too); a bridged hole
  inside its shape is painted as the shape minus the hole (`Geometry2D.clip_polygons`, the piece split through the hole:
  Godot draws no polygon with a hole), the same region earcut fills (fixtures `story_hud/fog`, `cuts`, from PIXI's own
  geometry). Not reproduced, the crossing case: a hole earcut keeps that crosses its shape's edge (the circle crossing
  the view's edge, 7.4 and 7.5 sideways) gives earcut's triangles of a self-crossing ring, which veil slivers the port's
  view minus the circle leaves clear (story-ui-fog-landscape: 196 pixels); nor several holes bridged to each other
  (nothing cuts twice). Porting earcut's triangulation (about 900 lines) was weighed and left: the fixture holds PIXI's
  sampled coverage per row should a later session want it.
- **The close-up's inside stroke.** PIXI 8's `stroke({ alignment: 1 })` strokes inside the shape; SvGraphics has no
  alignment, so `Showcase.FrameGraphics` records the stroke through `SvGraphics.stroke` (the instructions compare with
  the TS's) and paints it as a band `width` deep inside the rect (the TS capture shows the gilt frame on the box's own
  edge pixels).
- **The portrait at once.** The TS's `void ensureCharacters([who]).then(setFace)` gives a speaker whose sprites were not
  made yet an empty face for a frame or more; `Build.ensure_characters` is synchronous, so his face shows at once (the
  token check kept); the `skin` step the same. PIXI 8's `portrait.texture === null` is never true (the setter makes it
  `Texture.EMPTY`): kept as the constant `_PORTRAIT_TEXTURE_NULL = false`, so the speaker's name sits where the TS puts
  it.
- **JS text rules.** CardTiming's `trim()` is JS's set of blanks (`_js_trim`: `strip_edges` also takes control
  characters and leaves U+00A0, U+FEFF, U+2028); a JS regex's `\d` is `[0-9]`, `$` is `\z` and `.` is
  `[^\n\r\x{2028}\x{2029}]` (PCRE's `.` matches \r, U+2028 and U+2029); text positions count code points, which are JS's
  UTF-16 units for every game text (all in the BMP); `merge_notice_text` reads counts with `JsNumber.parse_decimal`
  (exact to 15 digits); `Sideways.columns` takes the list length's whole part as `Array.from` does (one `floorf` more).
- **The story without its flow until 09.** `StoryPlay` (automation/story_play.gd) ports StoryFlow statement for statement
  where the automation needs it (start, finish, the chain to the next sub-level, the ending's log, the pause's first
  statements, debugPlay, debugReset, debugSkipCurrent); where StoryFlow shows a screen of phase 09 (the cards, the snap,
  the Professor's aside, the ending card, the pause, the menu) it goes back to the title, the DEBUG menu over it in a
  debug build, so MENU in a scene is QUIT TO TITLE (the scene frozen under a stand-in pause first, as under the TS's, so
  its end cannot commit the attempt during the glitch); no replays; an id no ported chapter has logs an error where the
  TS opens the story's menu; `debug_play("UI")` plays DEBUG > STORY UI's sub-level. Sv holds it untyped (the edition loads
  Sv and must name no story class). `--story` is not played at boot under the trace runner (ts_trace.mjs's page has no
  `story=`); the story smoke is stricter than story-smoke.mjs (it fails when its 400 skips run out or a script leaves
  before its end, and counts texture misses since the boot). Phase 09 replaces StoryPlay with StoryFlow.
- **STORY UI, a port of a TS twin.** DEBUG > STORY UI (README D13) shows the story's UI before any chapter exists: a
  line, period words, the Professor, a choice (a cost, a lock), two cards, a carried label, an objective, notices, the
  close-up, the bucket's visor and the fog, every line taken from the chapters' texts (no new text). Its script was
  written first on the TS game (`scripts/godot/story_ui.ts`, shot by ts_shots.mjs at ten moments upright and sideways)
  and ported 1:1 (`automation/story_ui_scene.gd`), so its sheets compare like for like and its timeline is dumped and
  replayed step by step (`story_ui_scene`); its recipe reseeds the stream before the mount (the TS page draws nothing
  before it). Both TS bugs it shows are kept (the fog's veil upright, the card's `above` overflowing a 200-px view).
- **The vitest dump kind.** The chapters' skeleton and text dump needs `vi.mock` (the factory modules replaced by
  recorders), which neither the page nor Vite's `ssrLoadModule` gives: `scripts/godot/dump/run.mjs` gained a third
  kind, `<area>.vitest.dump.ts`, run with `vitest run --config scripts/godot/vitest.dump.config.ts` (its one test writes
  `{fixtures, log}` into the file `SV_DUMP_OUT` names), and script producers (`SCRIPT_DUMPS`: `chapter_strings.mjs` runs
  with the area `campaign`); an area may now have several dumps (a fixture made twice is still refused), and fixture
  names folders (`skeleton/1.1`). The records' format is `docs/godot-port/reference/skeleton-format.md`; the GDScript
  side is `S`'s recording mode (an object records its class name, an inner class's as its Godot class; an empty Callable
  as null) and `test_chapter_scripts.gd`, whose literals check finds each TS literal as a substring from a cursor (weak
  for one- or two-letter literals, which the skeleton compares exactly).
- **Tests.** The TS tests' PIXI and PixelText mocks are the real nodes and the baked font (every expectation holds
  unchanged); choiceTaps' sweeps take every coordinate where the tap's answer can change instead of every pixel (45 s to
  6 s); the autopilot's test builds a real StoryScene where the TS dump hands a stand-in context (the path search's body
  is the static `Autopilot.find_path_on(map, ...)`); a TS error message is matched in the log (`_check_errors`), not only
  counted.

Phase 08 (walks and level 1), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner sees only the last one, in the DEBUG menu):
- **The walk's shapes.** A WalkDef, a Pickup, a goal, a PaceDef, a PilotHint, a FightDef, a FollowOptions, a LullOptions
  and a BandSpotDef are Dictionaries with the TS's camelCase keys in the TS literal's order (the skeleton check compares
  them as recorded); a hook is a Callable taking exactly the parameters the walk passes, even where the TS's arrow takes
  fewer (GDScript refuses extra arguments); an absent key, null or an empty Callable is the TS's undefined, read with
  JS's truthiness. `WalkState` is a RefCounted; a cut-off reaction's way out keeps its three states (a point, null, and
  `false` for undefined). The fight rules' interfaces are inner classes (`CombatRules.Foe` with `rush`, `trick`, `toll`;
  `CutOff.Rush`; `DirtyTrick.Trick`; `Toll.TollState`, since the module is `Toll`); their unions are Strings with the
  TS's text. The shared representations are `docs/godot-port/reference/phase08-design-note.md`.
- **No reference cycles where JS had closures.** The walk's closures that the TS stores on what the walk holds
  (`w.spawn`, the toll's stores, `pickupSpots`, `onKnockedDown`) are bound methods of the step reading the scene and the
  World it started on through WeakRefs; the helpers' closure state (followLeader, blockGap, lullWalk, sounder, a band
  spot) is a small RefCounted scope their lambdas capture; the forage's WeakMaps and WeakSet keyed by the scene are the
  scene's metadata.
- **Nodes freed by hand.** A walk builds its drawings (deco, cones, rings, flames, pointer) when it is made, as the TS
  does; a script is built whole, so a walk built and never started frees the ones no parent holds when it is freed
  (JS's collector dropped them). The forage keeps the doubles it laid its treats and dropped its piles at beside them,
  so a stage visited again is rebuilt from them after the World it left was freed (the TS reads them off the old
  entities); the layer's fx node is freed with the layer when no walk left the stage since.
- **The Combat stub (until phase 10).** `story/walk/combat.gd` is the TS's `Combat` with a null FightDef, ported from its
  `if (!this.def)` paths: BARK barks, the SWORD swings and the SHIELD rises in every walk (the chapter-2 notices
  included), nobody takes a blow; a walk given a `fight` logs an error; the sword's arc and the raised shield are not
  drawn (CombatMarkers, phase 10; no knighted Zampano walks before level 2). The walk's pilot for fights is ported whole.
- **The arrow's outline.** PIXI strokes the goal pointer's triangle outside its shape (`alignment: 0`), which SvGraphics
  lacks: `OffscreenArrow.OuterStrokeGraphics` builds PIXI 8's line geometry (miter joins, the alignment's flip), checked
  against PIXI's own batches.
- **Chapters keep the TS's text order.** Each sub-level's SubLevelDef is made just before its script (`_sub_1_N()`, then
  `script_1_N()`), and the closures are written inline (Godot 4.8 parses a multi-line lambda in a dictionary, and as a
  call's last argument closed on its last line), so the literals check reads ch1.gd's strings in the TS's order.
- **Automation.** The screens `story-1.1-visor` and `story-1.1-walking` are the lock captures' twins (`Sv.play_story`
  stands for the page at `?story=1.1`); DEBUG > PLAY SCENE lists level 1's sub-levels (a development aid, README D13).

Phase 09 (story flow and screens), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner sees the first three):
- **The story stops after the ported levels (until phase 14).** `Chapters.CHAPTERS` lists the ported levels (level 1),
  so where the TS goes on into level 2 (or shows the ending), StoryFlow shows the development card NOT PORTED YET in a
  debug build and then the story's menu (`Chapters.all_ported()`; a release build and the autopilot open the menu at
  once, and no ending is logged); the playtest stops at that menu. The title's CONTINUE line then reads THE STORY IS
  FINISHED: REPLAY ANY LEVEL, as the TS's does once its campaign is done. Phase 14 makes `all_ported()` true.
- **COUCH, the story menu and the cards count the ported levels.** COUCH shows 0 / 6 scenes and one level cell where the
  TS shows 0 / 37 and eight; the story menu lists level 1 only. Their tests compare them with the TS's eight levels
  (`godot/tests/story_chapters.gd` builds those from a fixture).
- **The Wonders Book's band page is a stub until phase 10.** Its heading, < BACK and CLOSE (PaperButton ported whole),
  nothing else: no pads, drummer, PLAY or caption; its arrows move nothing.
- **Shapes.** The story's screens are SvScenes (the TS classes implement Scene), their actions Dictionaries of Callables
  with snake_case keys; a card's lines are Dictionaries with the TS's keys; the card layout's TS interfaces are inner
  classes (`StoryCardLayout.CardBlock` with Callables, `CardPiece`, `CardPlan`); GLOSSARY's text mask is
  `clip_children`. StoryFlow keeps the stand-in's names (`play_log`, `debug_play`...), holds its scene hooks as
  `StoryFlow.Hooks`, and its pause's actions hold the pause through a weakref (no reference cycle).
- **COUCH's date** goes through the campaign's clock (`CampaignSave.date_now()`, the harness's under the runners) and
  Format's time zone (the system's offset), as the save does; the TS reads `Date.now()` of its page.
- **Automation.** `npm run godot:playtest` (playtest.gd: playtest.mjs's flags, report and exit code; the page errors are
  the errors logged and the textures missed) and `npm run godot:compare-playtest` (tier 3); the smoke's groups
  `progress`, `menus` and `controls` stand level-1 scenes in for the TS's checks on later levels (each names the check it
  stands for; the rest wait for their level's phase); the screens of COUCH, GLOSSARY, the story pause, the snap, the
  Professor and the Green Zone's card are the lock captures' twins.

Phase 10 (fights, the band, levels 2 and 3), the deviations from the TS and the plan it took (each in
`docs/godot-port/STATUS.md`, "Deviations"; none changes a rule of the game; the owner sees the first two, and hears the
third):
- **The story stops after level 3 (until phase 14).** `Chapters.CHAPTERS` lists levels 1 to 3: where the TS goes on into
  4.1, StoryFlow shows NOT PORTED YET in a debug build and opens the story's menu (phase 09's rule, one level later).
- **DEBUG > BAND** (a development aid, README D13, debug builds only): the Wonders Book opened on the One-Dog Band's page
  with every instrument found and the radiator struck (the finale: PLAY, the funk loop), on a campaign of its own never
  saved, so the loop can be heard before the levels that find the instruments are ported. `scripts/godot/export.sh
  web-debug` exports the full game's web build as a debug build for the web smoke's band case (never published).
- **The band's loop plays on the engine's logic clock, as every delayed sound has since phase 03.** LoopPlayer hands
  each note to `AudioEngine.play` with the TS's delay, rate and volume; a voice due between two fixed steps starts at the
  first step at or after its time. Measured in the container (20 s of the loop, 100 notes): 2.5 to 15 ms late, 9.6 ms on
  average (the TS's WebAudio starts a note on its sample); Godot then starts the player at its next audio mix (up to one
  mix buffer more; the container's driver is the dummy one, so the output latency is the phone's to judge). The phase
  file's suggestion, an AudioStreamPolyphonic started at mix boundaries (`AudioServer.get_time_to_next_mix()`), was not
  taken: Godot starts a stream only at a mix boundary either way, so it trades the step's quantum for the mix's and adds
  a second scheduler beside the engine's; the owner's ear decides (docs/BACKLOG.md has the finer scheduler). The web's
  Sample playback plays the page without an error (`npm run godot:websmoke -- --band`); headless Chromium hears nothing.
- **The page's `visibilitychange`** is a Godot-only signal of the engine, `hidden_changed(hidden)`, emitted from its
  `NOTIFICATION_APPLICATION_PAUSED` / `RESUMED` handling; LoopPlayer connects a bound method in `start` and disconnects it
  in `stop` (guarded: a DOM listener added twice is one). A window's focus loss does not stop the loop (as the TS).
- **Throws.** `errandPickups`' "no free tile" logs the TS's message and sets a flag its caller checks (`Errand.
  _no_free_tile`): nothing is inserted, as the TS's throw left it. Combat's three throws in `start` (two moves on one foe,
  two tolls) log and return with the foes taken so far unarmed, where the TS's throw aborted the walk's start; an errand
  thing at a missing marker logs (StoryScene's marker gives (0, 0)) and the errand goes on, where the TS's throw stopped
  it. No scene reaches these (errand.ts checks its defs first; every runner fails on the logged error).
- **Names Godot owns.** `focus.ts` is `BandFocus`; the TS's `draw` is `paint` (BandPad, PaperButton), PIXI's
  `position.set` `place(x, y)` keeping `pos_x`, `pos_y`; Combat's private `draw` is `_draw_marks`, its closures `say` the
  methods `_say_line`, `_say_toll_line`, `foes.map(x => x.foe)` `_foe_states()`; PAPER moved from the band page's stub to
  `BandPad.PAPER`. Godot gives each script that names another's const Array or Dictionary its own copy, so the TS test's
  `toBe(CUT_OFF_LINES)` is checked by value and key order.
- **Automation.** The smoke's `trick` group plays a development errand copying 4.3's (Watson's dirty trick) onto 2.2's
  tourney field (scene `DEV.43`, never saved) until 4.3 is ported (11); `toll` stands 3.2's errand in for 6.1's cases;
  `band` stands 3.1's squeaking pulley in for the instruments of 4.1, 5.5, 7.3 and 7.7 and plays the finale's page on a
  saved whole band (8.2's radiator: 14); `progress` plays 2.1 (the dream's first scene fades Sentiment on entry, as 6.1)
  and `controls` 2.3 itself. Godot cannot wrap a method as the TS smoke does: the yucks are counted by the 'splash' each
  plays (an engine subclass), the band's sounds by an engine subclass recording `play`. The errands' fixture is dumped
  under Vitest (`errand.vitest.dump.ts`: `vi.mock` wraps `errand()`, whose defs live in closures).

Phase 11 (mini-games I, level 4), the deviations from the TS and the plan it took (each in `docs/godot-port/STATUS.md`,
"Deviations"; none changes a rule of the game; the owner sees the first two):
- **The story stops after level 4 (until phase 14).** `Chapters.CHAPTERS` lists levels 1 to 4: where the TS goes on into
  5.1, StoryFlow shows NOT PORTED YET in a debug build and opens the story's menu (phase 09's rule, one level later).
- **DEBUG > GAMES** (a development aid, README D13, debug builds only): each mini-game of the phase played alone as a
  `mini()` step on its scene's stage with the options and rewards the TS chapter gives (the parade, the skiff, the
  rowing; the ladders of 5.2 and the tugs of 7.1 and 7.7 before their levels are ported), on a campaign of its own never
  saved; its end, MENU and Back go back to the GAMES list. Its TS twin, `scripts/godot/debug_games.ts`, mounts the same
  scenes in the TS game for the boards' TS screenshots (`ts_shots.mjs`).
- **The beat games' timing.** Judging stays on the game clock (the logic step that consumes a press), as the TS's; the
  game's own music and clicks play in the step their beat reaches, as the TS plays them, on the SFX bus as voices with
  the TS's rate and volume. Measured in the container (`--runner=latency`: 200 touches injected at random wall-clock
  times into the game's own 60 Hz loop): a press reaches its step and `play()` 0.7 to 17.3 ms later (9 ms on average:
  one frame at most, the same quantum as the TS, which reads a press at its next step too); Godot then starts the sound
  at its next audio mix (0 to 11.5 ms on PulseAudio) after the driver's output latency (PulseAudio's null sink reported
  45 ms; the dummy driver mixes in 93 ms blocks and is no measure). A phone's driver decides the rest: the owner's ear.
  Nothing was changed for the web (phase 10's choice stands: Sample playback); `npm run godot:websmoke -- --parade`
  plays the parade in the debug web build without an error; headless Chromium hears nothing.
- **Loads at once.** The boards' painted layers, the skiff's and the wall's art load synchronously at the view's
  construction (phase 03's rule): the TS draws its code fallbacks (the drawn skiff, the drawn wall, the hole, the
  unreduced layer) for the frames before its asynchronous load lands; Godot shows them only when the art is missing. The
  figure on the beat board loads its sheet at once (`Build.ensure_characters`), where the TS's may land a frame later.
- **Names Godot owns and shapes.** The TS's `draw` of a board is `paint`, the banner's `show` `show_result`; the TS's
  `Button` is `ButtonList.ListButton`; action.ts's three classes are `ActionGames.LaddersGame`, `TugGame`, `BoatGame`;
  `MiniGame.kind` stands for `constructor.name`; a config block passed as a value is a Dictionary of its constants (each
  rules module's `tuned()`); PIXI's TilingSprite is `LaddersView.Masonry`, the prince's mask the seat's `clip_children`.
- **Automation.** The smoke's `trick` plays 4.3 itself (phase 10's development errand is gone), `band` 4.1's trumpeter as
  the TS does (3.1's pulley still stands for the instruments of levels 5 and 7), `progress` the version-2 save going on
  to 4.2; the new `keys` group plays the parade's TRY AGAIN / GO ON (the letter, the rumour and the bridge with 12 and
  13). The losing path is checked by `npm run godot:playtest -- --from=4.1 --to=4.3 --difficulty=crusader --skill=0`
  against the TS's run of the same flags (`npm run playtest -- --from 4.1 --to 4.3 --difficulty crusader --skill 0`).

Phase 12 (word games, the bridge, levels 5 and 6), the deviations from the TS and the plan it took (each in
`docs/godot-port/STATUS.md`, "Deviations"; none changes a rule of the game; the owner sees the first two):
- **The story stops after level 6 (until phase 14).** `Chapters.CHAPTERS` lists levels 1 to 6: where the TS goes on into
  7.1, StoryFlow shows NOT PORTED YET in a debug build and opens the story's menu (phase 09's rule, two levels later).
- **DEBUG > GAMES has the flying bridge of 7.7** (BRIDGE (7.7), README D13, debug builds only): the game played alone on
  7.7's stage (the breach, as the tug's row) with the options and rewards ch7.ts gives it, never saved, so that it can be
  tried before its level (phase 13); its TS twin `scripts/godot/debug_games.ts` gives its TS screenshots. The smoke's
  `keys` group plays the bridge from the keyboard through this row, as the stand-in for the TS's 7.7 until phase 13.
- **Loads at once.** The bridge's dawn sky (`public/minigame-art/flying-bridge-dawn.png`) is read and reduced at the
  view's construction (phase 03's rule): the TS draws its code sky for the frames before its asynchronous load lands;
  Godot shows it only where the art is missing.
- **Edges no scene reaches.** The rules read past an array's end as JS does where the TS leans on it (`Letter._at`,
  `_word`, SameValueZero `includes`, `Rumour._slice_end`, `FlyingBridge._opening`); four edges no scene reaches are
  written otherwise: a slot id of NaN or an infinity (`slotnull`: `JsJson.number_text`, where JS writes `slotNaN`), a
  slot number past 2^53 (Godot's reading, within an ulp), a rumour shuffled with a draw outside [0, 1) (an index error),
  the bridge's notice for a man over at a count of 0 or a fraction (the TS's undefined). `docs/BACKLOG.md` keeps them.
- **Names Godot owns and shapes.** words.ts's classes are `WordGames.LetterGame` and `WordGames.RumourGame`, extending
  `WordGames.WordGame` (the TS's module-private abstract class); their views `WordsView.LetterView` and
  `WordsView.RumourView` extend `WordsView.WordView` (the TS type WordView), so the game types its view; a board's `draw`
  is `paint`; the members the scripts read are public (`picker`, `guard_t`, `buttons`, `picks`, `placed`, BridgeGame's
  `s` and `cfg`; SCRIPT-CONTRACT section 7). The bridge's 1-px outlines on whole-pixel coordinates fall on the lower or
  right pixel in Godot, where PIXI's stroke falls on either by float round-off (the side-by-side sheets' noise).
- **Automation.** The smoke's `progress` plays 6.1, `trick` 6.3's check, `toll` 6.1's cases and 5.2's, `band` 5.5's chalk
  stub, `keys` the letter and the rumour as the TS does (the stand-ins of levels 2 to 4 gone); the screens add the lock
  captures' twins story-5.4, story-6.2, story-6.3 and the boards mg-letter, mg-letter-answer, mg-rumour, mg-bridge (each
  sideways too) with their TS twins.

Phase 13 (level 7, the city's speed), the deviations from the TS and the plan it took (each in
`docs/godot-port/STATUS.md`, "Deviations"; none changes a rule of the game or a pixel; the owner sees the first one):
- **The story stops after level 7 (until phase 14).** `Chapters.CHAPTERS` lists levels 1 to 7: where the TS goes on into
  8.1, StoryFlow shows NOT PORTED YET in a debug build and opens the story's menu (phase 09's rule, one level later).
- **The city drawn and stepped faster, the same entities, order and decisions.** Godot-only speed-ups in step D, each
  proved against the code it replaces (a checking build that ran the old code beside the new one on every frame of
  every stage walk, flat, curved and globe, and of 7.4 and 7.8, with the unit suite on top; the fixtures for the rest):
  `World` leaves the 2,191 building columns of the city (which never move and have no update of their own) out of
  `begin_step` and `end_step` and finds them for the cull through a grid of screen cells, puts the visible things back
  in `entities`' order (`Entity.world_serial`) and sorts them with StableSort's own algorithm with the depth comparator
  typed in (`_sort_by_depth`), testing an occluder's rectangle before its depth; `Placement._edge_distance` walks its
  square ring by ring and stops where no farther ring can be nearer; the treats' laying updates only the candidates near
  a new treat; `GameMap.bfs` reads the walkability once and allocates nothing per tile; `circle_blocked` writes
  `is_blocked_tile` out. In the container a frame of the city went from 5.1 to 2.3 ms (the stage walk) and from 6 to 8
  ms to 3 to 6 ms (7.1, 7.4, 7.5, 7.8, 7.9 under the autopilot), a walk's start in the city from 260 to 580 ms to 100 to
  250 ms. Left as they are (speed only, after the switch-over: `docs/BACKLOG.md`): the apron's first cover (12 to 30 ms,
  once a stage, when the view first leaves the map), the deep water's tick (3 ms every 0.72 s on the city's 2,280 deep
  tiles), the autopilot's path search (6 to 21 ms every 0.25 s, the autopilot only).
- **Names and shapes.** charge.ts is `Charge` (`LineCheck`), systems/story/sackRace.ts `SackRaceRules` (STORY.SACKS as
  `tuned()`'s Dictionary; `Sack`, `SackRaceState`, `SackAim`; a SackEvent a Dictionary), story/walk/sackRace.ts `SackRace`
  (its runner `SackRunner`: `Runner` is the automation's class), ch7.ts `Ch7` (CITY_SPOTS read from the city plan's data
  by path; 7.3's lets one scope Dictionary). Where the TS's closure calls `rejoin(ctx)` or `setPosition` on the outer
  scene inside a `call`, the port uses the scene the call runs with (the same scene: capturing it would be a reference
  cycle). A NaN `me` in the sack race (no scene reaches it) logs Chromium's TypeError and starts no run, where the TS
  throws after moving its clock.
- **Automation.** `--runner=speed` (automation/speed.gd) times a story run as the trace plays it; the smoke's `toll`,
  `band` and `keys` groups play 7.9, 7.3 and 7.7 as the TS does (the stand-ins of phase 10 to 12 gone); the screens add
  the lock captures' twins story-7.1, story-7.5, story-7.5-fog and the level 7 stages in both banks, with TS twins.

Phase 14 (level 8, the whole campaign), the deviations from the TS and the plan it took (each in
`docs/godot-port/STATUS.md`, "Deviations"; none changes a rule of the game or a pixel):
- **Closed: the story no longer stops after the ported levels.** With ch8 ported, `Chapters.CHAPTERS` lists the TS's
  eight levels and StoryFlow's `_show_ending` is the TS's `showEnding` again: after 8.4 (or after the last sub-level of
  whatever chapters a test swaps in) the ending's card, THE KNIGHT or THE WITNESS, then the story's menu. The Godot-only
  `Chapters.all_ported()`, `LEVELS_IN_GAME`, the development card NOT PORTED YET (phases 09 to 13) and the playtest
  runner's stop at the story's menu are gone; DEBUG > STORY UI's sub-level, in no chapter, now ends on the ending's card
  too (the flow finds no sub-level after it: the TS's rule).
- **Names and shapes.** ch8.ts is `Ch8` (`RADIATOR_AT`, `STUDY_SPOTS`, `SHIP_MARVELS`, `CITY_MARVELS`, `_scrap_of` for
  `scrapOf`); each script's `let`s are one scope Dictionary (rule 7); a drawing the TS leaves unlocked
  (`locked: undefined`) has `"locked": null`.
- **The whole-campaign proof.** Level 8 is at parity on the first trace from each of its four sub-levels, and the whole
  campaign is at parity in one trace from 1.1 (136,000 steps through the ending's card). Both whole-campaign playtests
  are byte-identical to `docs/baselines/playtest-*.md` and their saves to `save-*.json`; the alpha ending, SQUIRE,
  CRUSADER and skill 0.4 equal the TS's own runs of the same flags (the reports byte-identical). No sub-level is held to
  tier 3, so D5's fallback (splitting `Math.random` into streams, proposed if this phase found the one stream too costly)
  is not needed.
- **Automation.** `npm run godot:compare-save` (scripts/godot/compare_save.mjs) compares two saves parsed, key order
  free, numbers within `check_near`'s tolerance. Two Godot playtests at once each take an `XDG_DATA_HOME` of their own
  (a runner's storage is `user://automation/<runner>/storage/`, and `--save` reads it at the end); the long runs ran in
  a snapshot worktree of the committed tree beside the agents' mutation checks. The playtest's `--save` copy re-reads the
  stored save with Godot's JSON parser, so a 17-digit number in it can be an ulp apart from the stored text, which is the
  TS's to the bit (docs/BACKLOG.md). The smoke's `band` group plays the TS's own 8.2 (no level stands in for another in
  any group now); the screens add story-8.1, the level 8 stages and the two ending cards with TS twins.

Phase 15 (locks and screens), the decisions it took (each in `docs/godot-port/STATUS.md`, "Deviations" where it is one;
none changes a rule of the game or a pixel the game draws):
- **The Godot locks.** `npm run godot:lock` (scripts/godot/lock.mjs) is scripts/lock.mjs for Godot: the two whole-campaign
  playtests and their saves, and the 51 shots of the lock list (`godot/src/automation/captures.gd`, lockCaptures.mjs's
  recipes step for step), recorded in `docs/baselines-godot/` from a `prove` whose two runs were byte-identical. The
  playtests and saves are byte-identical to the TS's own baselines; every capture's draws equal the TS lock's, so each
  shows the TS's moment; the pixels are Godot's (OpenGL 3 under Xvfb on Mesa's llvmpipe, named in `renderer.txt`). The
  captures run two at a time, each Godot run with its own `XDG_DATA_HOME` (a runner empties its user:// storage at its
  start): the images do not depend on it.
- **The TS screenshot scenarios, stepped.** The 29 scenarios of scripts/screenshot.mjs and the environment and exit
  scripts are the screens runner's TS_SCENARIOS, by the TS names, in helpers loaded by path (`screens_<area>.gd`, a
  `ScreensPage` each). Real-time waits are steps with a render after each (a page draws every frame); where the TS's
  real-time shot lands at another moment than its wait says, the reviewers moved the wait to the TS's image and wrote
  why next to it; the boards' helper takes its shots 4 steps after the call (Playwright's screenshot lands on the
  running page, measured there). docs/screens/ was taken unseeded in real time and much of its sideways set predates
  the art: its sheets are read for the moment, not the share. A fresh page in a helper is the run's game reset, not a
  new boot (fast and close enough for pictures); the smoke's page checks boot the real entry per page.
- **One recipe per file.** The upright `mg-*` boards and `sprites-zampano` / `sprites-bagnaskiz` are now shots of the TS
  scenarios `minigames` and `sprites`; the runner's own upright scenarios of those names (phases 03, 11, 12) left its
  list, so no two recipes write one file (their sideways twins and the phase 11-12 comparisons stay). `controls` runs
  after `progress` (both shoot p-options, as in the TS's order).
- **The automation contract.** `docs/godot-port/AUTOMATION.md` is docs/SCRIPT-CONTRACT.md for the Godot game, and
  `test_automation_contract.gd` checks that every name it lists exists (358 rows, about 1,190 names).
- **The smoke's default run** plays every sub-level in one game, then every group, then the edition, as `npm run smoke`
  does; `npm run godot:verify` runs it (about 4.5 min).

Phase 16 (tools on Godot data), the decisions it took (docs/godot-port/reference/phase16-design-note.md; none changes a
rule of the game, a map or a pixel the game draws):
- **The data files are the source.** From phase 16 the files under `godot/data/` are the source of the maps, the city's
  and Venice's plans, the building catalogue, the brief's strips and the rest the TS exported in phases 03 to 15. The
  tools write them in the format the export wrote (one top-level key to a line, a long table one entry to a line, safe
  integers plain and every other double as its `d:` bits, keys in JavaScript's order), with a codec in TS and one in
  Python (`scripts/shared/godotData.ts`, `godot_data.py`), each proven to round-trip all 44 committed files byte for
  byte; a file's `source` line names where its data came from and a writer keeps it, so a no-op run changes no byte.
  The dump's `data` area is retired (`godot:dump:check` checks the fixtures and config.gd only). The TS game receives no
  map or code change from then on; it still shows new art (the importer writes `public/`, which both games read).
- **The building catalogue as data.** `godot/data/buildings.json` (CITY_KINDS and VENICE_KINDS as the TS's objects,
  in its order), loaded by `buildings.gd`; the game, `scripts/city/plan.py`, `scripts/venice/catalogue.py` and
  `scripts/shared/` read the one file. The phase file's list names a `shape` per kind: the TS's BuildingDef has none
  (how a kind that is not a box stands is the brief's, `docs/art-brief/level3/catalogue.json`), so none is added.
- **The tables the tools read, written by the Godot game.** `godot/tools/export_tools_data.gd` (`npm run
  godot:tools-data`, `-- --check` in verify.sh) writes `godot/data/tools.json` (the legend, the props' rules and sprites,
  the walkable grounds, the tile variants, the band's strip keys, the exit thresholds' frame and names, the terrain
  atlas's frames) from the Godot port's own tables, checked once equal to the TS's (key order too), and the Green Zone
  edition's cut bank manifests (`godot/data/edition/<bank>.json`) with `GreenZoneEdition.edition_bank` over the
  repository's `public/` manifests: they follow the banks an art delivery changes, which the export did until now; the
  Godot tool's text was byte-identical to the export's.
- **`scripts/shared/`**: `tables.ts` (the same names the tools imported from `src/`, read from Godot data) and copies of
  `hash2`, `buildingFrame`, `blockFrame`, `footprintTiles`, `buildingProblems` and `parseAsciiMap` taken from `src/` with
  a header naming their origin, checked by `tests/sharedTables.test.ts` against the fixtures the TS recorded (and
  mutation-checked). The `scripts/godot/` dump, bake and trace tools keep reading the TS on purpose until phase 18.
- **The brief's strips at load.** The TS's `brief()` gave a kit piece or a band strip its delivered file when manifest.ts
  loaded, and the export held the result; the importer now lists a strip in `godot/data/brief_art.json` alone, so
  `Manifest.apply_brief` applies the list as the Godot game loads (the 15 keys the TS wraps, `Manifest.BRIEF_KEYS`):
  today's sprites are unchanged, and a strip delivered after phase 16 shows in the Godot game with no export (in the
  frozen TS game it does not: its briefArt.ts is not written any more).
- **The plan writers.** `scripts/city/write.py OUT [--check] [--root DIR]` and `scripts/venice/write.py` write the maps'
  and plans' data files (the values as the TS literals the old writers printed would have read: Venice's places rounded
  to 3 decimals, a whole number plain), and the floor designs as before; `scripts/city/floor.mjs` gained `--check` and
  `--root`. `scripts/city/plan.py` had stopped at its first check since BUILDINGS became `{ ...CITY_KINDS, ...VENICE_KINDS }`
  (its regex read nothing): reading the JSON catalogue it gives exactly the committed city again. `vplan.py`'s copy of the
  legend is checked against tools.json as it loads.
- **Tiled and floors.** The Tiled package locates each map's rows by its data file (its `.tmj` `source` property and
  the manifest's locator name `godot/data/maps/<key>.json`; the Green Zone's three copies are written together and the
  export refuses them when they differ; the manifest's `form`, which told a literal from a generator in the TS source,
  is gone); the levels and scenes that stage a map are read from the Godot chapters (`scripts/tiled/chapters.ts`); the
  import report's checks to run are the Godot commands, since an edit reaches only the Godot game. `npm run floors`
  reads the maps at `--base` with `git show <rev>:godot/data/...` (a revision before phase 03 has none).
- **The art importer.** Its self-test imports into a copy of the repository's banks, which hold the first real delivery
  since 2026-12-15: three of its checks failed since then; they now hold against what the copy held plus the self-test's
  drawings (each still fails if one of those does not come in). The game's loader it runs is the Godot game's
  (`godot/tools/check_import.gd`, the twin of the removed check_import.mts), which must also refuse a copy broken on
  purpose. The kit's style shots are the Godot game's captures (200 px views, cut below the 70 px HUD band, which the kit
  checks against config.gd, and enlarged by an exact nearest x4 to 800 px, as before); the owner's steps are unchanged.

Phase 17 (platforms and release), the decisions it took (each in `docs/godot-port/STATUS.md`, "Deviations" where it is
one; none changes a rule of the game, a map or a pixel the game draws: `npm run godot:lock -- check` holds):
- **The icons and the splash, generated.** `scripts/gen-android-assets.mjs` also writes `godot/branding/` from the same
  art and with the same rules as the Capacitor apps' files (which it leaves byte for byte as they were): the 192 px
  icon (the project icon and Android's main icon), the adaptive layers at 432 (the shape inside the safe circle, the
  art's purple, and a monochrome layer: the shape's coverage in white, which Android 13's themed icons tint: the phase
  file asks for it; the Capacitor app has none), the iOS icons at the 15 sizes the preset names (opaque, no alpha
  channel), the PWA's 144, 180 and 512, and the boot splash (the blue logo on white, as `splash.png`, 1080 x 1920, kept
  whole on white: `boot_splash/stretch_mode` Keep, smoothed). Phase 00's `godot/icon*.png` are gone. Every preset leaves
  `branding/*` out of its package (the exporters read the icons from the project; Godot packs the project icon and the
  splash raw on its own).
- **The release presets** "Android Release" and "Android Green Zone Release" (README D10): the debug presets' ids, names
  and icons, both ABIs (arm64-v8a and armeabi-v7a: 137 MB and 63 MB), the prebuilt template, signed with the port key
  like every APK; the Green Zone release preset gets the edition's filter from `edition_filter.py` (three presets now).
- **One version for every app**: `scripts/godot/version.json` (170, `port-17`), written into the presets by
  `scripts/godot/app_version.py` (Android code and name; iOS `application/version` the code and `application/short_version`
  "0.17", digits and dots as iOS requires); `--check` in verify and before every export.
- **iOS.** The preset "iOS": bundle id `com.zampano.supervillained.godot`, iOS 15, iPhone and iPad, portrait (the
  project's orientation), `export_project_only`, the placeholder team `ABCDE12345` (the export refuses an empty one; the
  workflow builds unsigned), every icon from `godot/branding/ios/`; the home-screen name "SV GODOT" through the project
  setting `application/config/name.ios` (the exporter's CFBundleDisplayName; the product stays SUPERVILLAINED), beside the
  Capacitor app as the Android test apps are; phase 18 drops it. Godot 4.8 exports the Xcode project on Linux too (it
  only warns that the .ipa needs macOS): `npm run godot:ios`. `.github/workflows/ios.yml` is rewritten for Godot: on
  macos-15, Godot 4.8 for macOS (arm64: 4.8 ships no universal macOS zip) and the iOS template, SHA-512 checked, Pillow,
  `sync_art.py`, the import, the export, then the unsigned device build (zipped as an .ipa) and the simulator build;
  `workflow_dispatch` only, as the owner paused it. `setup.sh` fetches `templates/ios.zip` too (still 100 lines).
- **The web builds are PWAs** (`progressive_web_app/enabled` in both web presets): fullscreen when installed, any
  orientation (OPTIONS > LANDSCAPE decides, as on the TS page), on black, no cross-origin isolation headers (the build is
  non-threaded: README D10). Godot's own service worker caches the files by name: offline the page starts at
  `index.html` (the installed app's start page), not at the folder's address (docs/BACKLOG.md). `scripts/godot/pages.sh`
  makes the folder GitHub Pages uploads (`build/pages/`); `pages-greenzone.yml` is untouched until phase 18.
- **The web save import** (README D11): `Storage.import_legacy_once()` (new in `storage.gd`, Godot-only) brings the TS
  game's `supervillained:<key>` items of the page's localStorage into user:// once, before the first Storage use of a
  run, on the web only: each item whose file is missing is written with the TS's text as it stands, then the mark
  `web-import.mark` in the storage folder stops it for good (a save removed or reset later stays so); localStorage is
  only read (`JsLocalStorage.items`, `godot/src/port/js_local_storage.gd`, one `JavaScriptBridge.eval`). Off the web
  nothing is read or written. No new UI.
- **The licences.** `godot/LICENSES.txt` (Godot's MIT licence, its third-party components' notices and licence texts,
  the Press Start 2P OFL), written by `godot/tools/write_licenses.gd` from the engine (`npm run godot:licenses`,
  `-- --check` in verify; the engine hands the licence bodies over decoded as Latin-1, so the tool reads them back as
  UTF-8 and refuses a garbled text), packed in every export (`include_filter`). No visible credits line: the owner's
  call (README, section 11, question 8).

## Godot is the game (2026-12-18, the owner's go: port phase 18)

The port is done: the Godot project in `godot/` is the game, and every entry above this one that names `src/`, PixiJS,
Vite, Capacitor, `public/` or `assets/` describes the TypeScript game it was ported from (kept in git under the tag
`web-ts-final`, commit `68282d6`, the last commit with it). The port's record is `docs/godot-port/` (the plan, the
ledger `STATUS.md`, `FILES.md`, the phases, the working notes). What phase 18 decided:
- **The TypeScript game removed** from the branch after the tag: `src/`, `index.html`, `vite.config.ts`,
  `capacitor.config.ts`, the Capacitor apps (`android/`, `ios/`), its 105 tests and their fixtures, its drivers
  (`scripts/harness.mjs`, `lock.mjs`, `lockCaptures.mjs`, `playtest.mjs`, `story-smoke.mjs`, `screenshot.mjs`, the two
  capture scripts, `greenzone-smoke.mjs`, `renderGateArt.mjs`) and every TS-side tool of the port (the dumps, the bakes,
  the config generator, the TS traces and screenshots, the TS twins of the debug scenes, the side-by-side, contact and
  filter-card sheets). `pixi.js` and `@capacitor/*` left `package.json`; `vite` stays for the Tiled and floors tools
  (`runnerImport`), with `vitest`, `playwright` (the web smoke), `typescript` and `@types/node` (explicit now: it came
  through `@capacitor/cli` before). `vitest.config.ts` holds the tools' test settings. The legacy code-art generators
  went to `art-archive/tools/`. The tag was made at the end of step A, on the commit where every check passed.
- **The art moved into `godot/art/` for good** (`git mv`: every file byte for byte) and is committed with the
  `.import` files Godot wrote for it (their uids fixed: a fresh clone imports nothing new). `sync_art.py` is gone; its
  title part is `scripts/art/title_frames.py`, which remakes the committed frames byte for byte from
  `art-archive/title/Zampano-Samemala-4.webp` (its check is not in verify: the frames' key holds Pillow's version). The
  sources not shipped went to `art-archive/` (the music as uploaded, the title's GIFs and WebP, the characters' reference
  pictures). The TS page's icons (`public/*.png`) went with it (the Godot web builds have their own,
  `godot/branding/web/`; the edition's file list dropped them). Every tool writes and reads `godot/art/`; the
  importer's self-test copies the banks without their `.import` files (a copied one sends Godot's loader to the
  project's own imported texture, not the copy's file).
- **Frozen goldens.** `godot/src/config/config.gd` is edited by hand; `godot/tools/record_config.gd` (`npm run
  record-config`, `-- --check` in verify) writes the config lock's golden from it in the format the dump wrote (the
  golden's key order kept: Godot lists a class's plain constants before its inner classes; checked byte-identical, and
  on a changed value: only that leaf). The other fixtures stay as the TS recorded them; a deliberate change re-records the
  ones it touches with a Godot-side recorder, named in the commit and here. Their `source` lines name the TS files and,
  in five fixtures and `INDEX.json`, PixiJS: that is history, not edited (the acceptance grep for those words leaves
  `godot/tests/fixtures/` out). `test_shaders.gd` holds the TS filters' uniforms and PIXI's blur kernel as literals,
  `test_venice_plan.gd` holds ch3.gd's lines to the fixture of the TS's reading of ch3.ts.
- **The locks and screenshots** are the Godot ones in `docs/baselines/` and `docs/screens/` (`npm run lock`,
  `npm run screens`); the TS-vs-Godot sheets of the port (`compare/`, `ts/`) were not moved: they stay under the tag.
  The screens runner's draw check against the lock's counts is a note now (its counts were the TS lock's; they are the
  Godot lock's own record since): `npm run lock -- check` fails a different count, `record` writes it.
- **The commands** keep their familiar names and run Godot: `npm test` (Godot's unit tests), `npm run test:tools`
  (Vitest, the tools), `build` (the web export), `smoke`, `playtest`, `screens`, `lock`, `android:*`, `setup`,
  `prepare`, `verify`; `play` and `play:greenzone` (the game in a window) for `dev`, `web:serve` (`scripts/godot/serve.mjs`:
  a web build with real 404s, on the LAN) for `preview`, `android:install` an `adb install -r` of `build/apk/`;
  `icons` for `android:icons` and `ios:icons`; `trace` is Godot-only (`--against=<an earlier trace>`); `android:open`,
  `ios:sync`, `ios:open` and the dump, bake, compare and contact commands are gone. `prepare` is also npm's install
  hook: `prepare.sh` skips itself under `npm install` and `npm ci` (`npm_command`), so installing the tools never needs
  Godot.
- **The apps' real names and ids** (the TypeScript game's apps'): `com.zampano.supervillained` "SUPERVILLAINED:
  CRUSADER" and `com.zampano.supervillained.greenzone` "SV GREEN ZONE TEST"; iOS `com.zampano.supervillained`,
  "SUPERVILLAINED: CRUSADER" (`config/name.ios`). The phase file wrote "SUPERVILLAINED" for the game's, but its rule is
  "the names the Capacitor apps had", and that app was named "SUPERVILLAINED: CRUSADER" (its `strings.xml`,
  `capacitor.config.ts`, Info.plist). `config/name` stays "SUPERVILLAINED": it names the save folder (user://) and the
  iOS project. Version 180 "2.0" (above every APK sent: the old apps' 1, the port's 170). The APK files lose "-godot"
  (`SUPERVILLAINED-release.apk`...). Still signed with the port key, which is not the old apps' key: Android will not
  install them over the old apps (uninstall first; the old app's saves are lost: README, D11).
- **The Pages workflow** (`pages-greenzone.yml`, the same file) runs `scripts/godot/pages.sh` on a fresh runner with
  Godot 4.8 and its web template (SHA-512 checked) and deploys `build/pages/`, on `workflow_dispatch` and on pushes to
  `godot-port` that touch the game; Pages deploys only from the branches its `github-pages` environment allows (the
  owner allows `godot-port`, or makes it the default branch). The default branch `claude/relaxed-wright-e0mdk7` keeps its
  own copy of the old workflow: a push there that touches its TS game would deploy the TS edition to the same site.
- **Documents.** The root `CLAUDE.md` is the Godot game's (`godot/CLAUDE.md` a pointer; the port's per-phase notes in
  `docs/godot-port/PORT-NOTES.md`); `docs/AUTOMATION.md` replaces `docs/SCRIPT-CONTRACT.md`; `BLUEPRINT.md` and the
  owner's original brief `SPEC.md` (with its video frames, `reference/`) moved to `docs/history/`; `docs/BACKLOG.md`'s
  "After the Godot switch-over" is the work list.

## The bowl pilot: scene 1.3 (SV-Bowl prompt 01, 2026-12-19; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch1.gd, `script_1_3`): the compulsory toll exchange is gone from
  the ordinary path. 1.3 is two walks and an exit with no tap asked: REACH THE WATER BOWL. (another dog sips, the pug covers the
  rim in the dream toll's pose and says YOU KNOW THE TOLL., the gang scares Zampanò, Watson drags the rim to (14.6, 2.4) once,
  one CLONG, Jack laughs; a bark frees him at once and the gang recoils) then REACH SANTINA'S GATE. (checkpoint 6, gate 8,
  `longWay`, Jack covering the straight road). The first bowl memory is stored through `S.fx({"remembered"})` and shown as a
  timed caption at the gate instead of a tapped line. The paw question (answers, costs, echoes) is kept as an optional
  exchange for a deliberate return to the pug (left him, came back, stood by him, a fresh press), once. The looping paw jokes,
  the THE BOWL and THE LONG WAY cards and Watson's spoken OOPS, MAN. are cut; 8.3 keeps them for its own bowl.
- **Consequences to the numbers:** the autopilot no longer takes the paw (`pawOffered` and its −3 Supervillained are gone from
  the whole-campaign playtests' saves; nothing later reads the flag but the save migration), scene 1.3 and every draw after it
  change, and its walk is shorter in the report (the old pilot also stood 7 s at the hedge gap pushing east from inside it: the
  pilot is fixed). The two playtests, their saves and `captures.json` are re-recorded (docs/baselines/README.md says why).
- **One narrow engine opt-in:** a walk may carry `treatArcs`, points the scene reserves for the stage's own treats
  (`Forage.ForageWalk.arcs`, `Forage._reserve`): each legal point takes one of the stage's treats, the rest are laid as before,
  clear of them; no `treatArcs` is the old call exactly (tested). Only 1.3 passes it. No new currency, mechanic or control.
- **A Godot-side recorder for the chapter goldens** (`godot/tools/record_chapter_fixtures.gd`, `npm run record-chapters`): the
  skeleton, text and literal fixtures of `tests/fixtures/campaign/` were recorded from the TS game and nothing could re-record
  them. It writes only the sub-levels named; recording an unchanged scene gives the same bytes (1.1, 1.4, 1.5, 2.2, 8.4 checked;
  1.2 differs only in the TS's `"<undefined>"` against null). Used here for 1.3; the metadata fixtures (`chapters.json`,
  `story_chapters/chapters.json`) are untouched because 1.3's title, `happens` and `source` are.
- **Pending:** every human observation (comprehension of the prank, the sip, the cue, the timings); a screenshot recipe for 1.3;
  the 1.2 side of the handoff (prompt 02).

## The park and the neighbourhood: scenes 1.0, 1.1, 1.2, 1.4, 1.5 (SV-Bowl prompt 02, 2026-12-19; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch1.gd; docs/STORY.md rows 1.0 to 1.5): the kit's dialogue and
  staging for the rest of level 1, nothing in 1.3. **1.0**: the story's entry card says one cue (EAT THE TREATS BEFORE HUNGER WINS.),
  the preamble and the preview of the bowl are cut; the walk, its briefing and the standalone edition are untouched. **1.1**: the
  lecture-free scene: three one-line cards, no recap after the slap, Watson's and Confusione's lines shortened, the card that held
  Confusione's run-in is a 0.9 s wait, both automatic exit moves kept, the bucket memory stored without a line. **1.2**: the five
  heading cards are gone (the Professor or Confusione names each lesson in the exchange: courage, a great heart, wisdom, self-respect,
  honour), the lines are the kit's shortened ones, Confusione's corner cue is spoken in motion at the armchair, the objectives are
  the shorter copy, the pace failure reads KEEP WALKING. DON'T STOP, CHARGE OR TURN BACK., Jack steps aside and the other dog trots
  through before EVERYBODY EXCEPT YOU. (waits that replace the OUTSIDE card, 1.8 s), the gate memory is stored without a line. Every
  shard, value, meter, choice and fallback is as before (tested on every path, including a lost race and a replay without notices).
  **1.4**: no gate caption, no biographies, no explanation, no card for the ball in his mouth; Santina dismisses the loss once before
  play; the pair's banter is said in motion; her admission waits for the return; the shake and the dash are as they were; the ball
  memory is stored without a line. **1.5**: no HOME card; the Professor's Venice aside, then Zampanò's thought **IF I WERE A KNIGHT,
  THEY'D LET ME DRINK.** once (the author's approved sentence, a normal say line, after either answer, no Book entry, no reward),
  then the sail card. The bed memory is stored without a line.
- **Play, not only words** (ADAPTATION; the walk option `treatArcs` of prompt 01 reused, no engine change): 1.1's lawn walk has a line of
  Treats up to the lane, a rising curve over the yard and a shorter turn along its foot, meeting at the strip to the gap (12 of the
  stage's 15); 1.2's lane has three Treats up to Jack's gate and three just past him, ending on the spot 1.3 begins on (6 of 16); 1.4's
  pair range over more ground (Gomona's wander radius 0.9 to 1.3, Menomale's flail 1.1 to 1.5) and a ring of Treats runs round the outside
  of it (10 of 17). With the arcs a stage lays its nominal count (the baseline's clusters left one, one, three out: 14, 15, 14 became
  15, 16, 17); nothing asks for a Treat.
- **The handoff 1.2 -> 1.3** is done on the 1.2 side: its last walk has no `goal` (a goal clears the treats round it; the ones just past
  Jack belong to this stretch), the scene's own pointer rings (10.5, 3.5) and the walk ends within the goal radius of it, the spot 1.3
  places him on (facing E; he arrives heading along the lane, SE on the screen, the turn is across the glitch and the card). 1.3 is
  unchanged. The 1.2 -> 1.3 gate and the Treat lane are walked once.
- **Fixtures, recorded Godot-side** (`npm run record-chapters`, extended: `--meta=<id>` re-records a sub-level's title, `happens` and
  `source` in `campaign/chapters.json`; `--literals` may now end at a chapter's last sub-level): `campaign/{skeleton,text}/{1.1,1.2,1.4,
  1.5}.json`, `literals/ch1.json`, `chapters.json` (1.0's `happens`). Kept as the TS recorded them: `story_chapters/chapters.json` and
  the card-layout goldens (`test_story_card_layout.gd` now builds its cards from that fixture's chapters, the texts the layouts were
  recorded on; `test_summary.gd`'s equality with the live chapters has one named exception, `DELIBERATE_HAPPENS` for 1.0);
  `test_chapter_scripts.gd` proves its transcribed 1.1 against a copy of the TS's 1.1 records kept under `tests/samples/campaign/ts/`;
  `test_ch1_hooks.gd` keeps all ten TS-recorded closure cases (nothing retired) with named `PICKS` (the steps' new indices), `RENAMED` (the
  new words), `ADDED_DATA`/`ADDED_POPUPS` (the cue and the banter) and `TS_RANGES` (the pair's old ranges); what they hold of draws, places,
  behaviours, visor and the pilot's hints is compared exactly as before.
- **Numbers** (autopilot, skill 0.7, seed 1; docs/baselines re-recorded, README, History): level 1 63 s (was 65), action 34 s (was 30);
  1.1 9 s (walk 5), 1.2 26 s (walk 12), 1.3 15 s (walk 15; the 21 Treats eaten in 1.1 and 1.2 reach it as one squat), 1.4 8 s (walk 2), 1.5 6 s;
  Treats eaten by the pilot in 1.1 10 (was 0), 1.2 11 (5). Game time 36.1 min (36.5), draws 589,650 (591,333); levels 2 to 8 move by -11
  to +4 s on a shifted random stream and the 150 s floor holds. The levels' action seconds, not the whole run, are what the autopilot
  measures; no human timing exists (pending).
- **Not done / pending:** every human observation (comprehension of the lessons without the Book, the sentence's beat, the arcs' readability
  on a phone, held input on a device, timings); seven of the 51 pixel captures now differ (`gz-card`, `story-1.1-visor`, `story-1.1-walking`, `story-pause`,
  `story-pause-resumed`, `story-snap`, `story-professor`: the new objective copy, 1.0's one-cue card, the Treats on the lawn, and in 1.5 the
  lines and the HOME card that are gone) and are NOT re-recorded here (the kit: never record pixels with a game change; the owner's OK for
  a visible change): `npm run lock -- record pixels --only gz-card,story-1.1-visor,story-1.1-walking,story-pause,story-pause-resumed,story-snap,story-professor`
  once approved. The two playtests and their saves hold against the re-recorded baselines (`lock -- check`).

## The vow and the armour: scenes 2.1, 2.2, 2.3 (SV-Bowl prompt 03, 2026-12-19; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch2.gd; docs/STORY.md rows 2.1 to 2.3): the kit's dialogue and staging for the first three
  scenes of the dream. **2.1**: no opening cards and no forecast card; the Professor names the city first (JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY
  PREACHED.), the great helm has already slipped before he can move (the first-slip hint shows at once), the objective is WALK TO THE GATE. KEEP YOUR HEAD
  UP.; the voices behind a door are two short lines said once as he passes the house on the corridor ("(BEHIND A DOOR) ...EGYPT FIRST...", 1.4 s later
  "...NOT A WORD TO THE MEN.") with the long way still ahead of him, not one long popup repeated every 3.2 s; as he comes up to the gate it goes back one step
  (1.5 tiles in 1 s), as the bowl did, and the card says ONE STEP AWAY / THE GATE MOVES BACK. Twenty Treats lie on the bends of the way. **2.2**: CHAMPAGNE /
  THE TOURNAMENT, Fulk names Jerusalem and forgiveness; the third vow says A VOW. HE HAS SAID IT ALOUD. (a notice, no card); the counts take the cross as a
  notice and the clerk asks 1.6 s later (no Latin line, no narrator line); RANK FIRST. YOU GO AT THE BOTTOM.; the Marshal's card is two names; the Marshal's line is
  SIX OF US GO TO VENICE TO HIRE SHIPS.; the alms go straight to the field (no card, no Fulk line: the objective says GET THE ALMS TO THE BOX BEFORE THE CUTPURSES
  DO.); the list memory goes to the Book without a line. **2.3**: names on the two familiar-face cards, BROTHER. FETCH YOUR SWORD, BELT AND SHIELD., Jack's taunt a
  popup on the approach (once), the three kit labels (BLUNT. HE HOLDS IT LIKE A BONE. / TWO SIZES TOO BIG. CLINK. / STILL WET.), no KNIGHT card, the lesson cards
  shortened, Pierre's order given on the follow, no cards or lines before the farm run, the mail memory to the Book without a line. Every number, effect, flag
  and unlock is as before (+2 Sentiment a vow, Grace +5, `sermon`, `vow`, both clerk answers, +8 Supervillained and `knight` after the third piece, 16 of 18 deniers,
  40 of 44 supplies).
- **Play, not only words** (ADAPTATION; the walk option `treatArcs` of prompt 01, no engine change): 2.1's walk has twenty reserved Treats on the bends, 2.2's alms lie in
  six pockets (two at the south entrance, three in each corner of the field, the ring road and the grass outside it with them, and four on the lists where the pug
  stands; the same eighteen, the same sixteen to find, the same four foes and the one toll) and twenty Treats run outside the ring from corner to corner, 2.3's
  farm run has six Treats on the approach and after the bend. Bagnaskiz's toll is the existing rule, unchanged (COMBAT.TOLL; the same lines): a bark or a blow
  staggers him, the player at the denier first foils him, an allowed loss is one denier and then no second (the spare is not over KEEP), kept over a knockdown. A
  layout of 2.3's bread by farm pockets was measured (the autopilot's walk 149.5 s against 164.9) and **not kept**: the loaves lie where the seed puts them as before;
  QA.md step 5: a layout that shortens the route is not an Extend route.
- **The pennon's hideout moved** with the alms (it keeps clear of the errand's things): `test_forage.gd` holds it to the rules (far off, clear, reachable, found by
  standing on it) rather than to the TS's place (`CHANGED_ON_PURPOSE`); the other eleven pieces are exactly the TS's.
- **Fixtures, recorded Godot-side** (`npm run record-chapters`, extended: `--head` also takes the strings above a chapter's first sub-level, for ch2.gd's ALMS_ERRAND):
  `campaign/{skeleton,text}/{2.1,2.2,2.3}.json`, `literals/ch2.json`. Kept as the TS recorded them: `levels_2_3/hooks` (`test_ch2_ch3_hooks.gd`: "2.2-vow" and
  "2.3-armour" run with named `PICKS`, `RENAMED` and `ADDED_NOTICES`; "2.1-helmet" is retired for `test_vow_and_armour.gd`, which holds what it held), `errand/calls`
  (`test_errand.gd`: `CHANGED_ON_PURPOSE` names 2.2's objective and things and 2.3's objective). `test_campaign.gd`'s period-word test names two words no longer spoken
  (THE GENERAL PASSAGE, CRUCESIGNATI: they stay in `Names.OLD_WORDS`).
- **`scripts/godot/test.sh`: the timeout 900 s -> 1800 s.** The suite took 15 min on this container at 2,440 tests and was cut off at 900 s (the tail files never ran).
  `test_vow_and_armour.gd` itself is 55 s; its slow whole-scene checks and the measurement run only with `SV_SLOW=1` / `SV_SPLIT=1` in the environment.
- **Numbers** (autopilot, skill 0.7, seed 1; docs/baselines re-recorded, README, History): level 2 action 266 s (was 256; floor 150), game time 36.2 min (36.1), draws
  585,263 (589,650): 2.1 22 s (was 21, walk 19 from 17), 2.2 87 s (86, walk 80 from 77), 2.3 174 s (173, walk 167 from 162; the reading cut is about 5 s and does not show in whole seconds).
  Levels 3 to 8 move by -8 to +6 s on a shifted random stream; the knight's kit is 8 of 12 in the "first" run (the spurs of 2.3 were not scented that run; the piece is still
  laid and found when stood on: tested). No human timing exists (pending).
- **Not done / pending:** every human observation (PLAYBACK-03.md); two of the 51 pixel captures differ by design and are NOT re-recorded here (never with a game change; the
  owner's OK): `story-2.1-helm` (the objective copy WALK TO THE GATE. KEEP YOUR HEAD UP. and the Treats on the plain; the first-slip hint has gone by the shot) and
  `story-2.3-second-pickup` (GET THE SWORD, BELT AND SHIELD.): `npm run lock -- record pixels --only story-2.1-helm,story-2.3-second-pickup` once approved, in a
  commit of its own. The two playtests and their saves hold against the re-recorded baselines.

## Venice and the debt: scenes 3.1, 3.2, 3.3, 3.4 (SV-Bowl prompt 04, 2026-12-20; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch3.gd; docs/STORY.md rows 3.1 to 3.4): the kit's dialogue and staging for Venice. **3.1**: no speech
  before the walk (FOLLOW PIERRE.); the harbour bell is the bowl's CLONG again with the bell's own sound (`clang`), its caption over him while it is only heard and over
  the campanile, at once and then every time it rings, whenever the tower is in the view; one Book card (LOOK TO RECORD A MARVEL.) before the LOOK walk, the Book item given
  there (it was given after the walk); UISSIERS. HORSES WALK IN THE SIDE DOOR. KNIGHTS WILL RIDE OUT.; Pierre's NOW TURN AROUND. COUNT THE EMPTY BERTHS. as written; THE SHIPS
  WERE ALL HERE / TOO FEW MEN CAME TO PAY.; the ships memory to the Book without a line. **3.2**: one opening line (I SIGNED FOR 85,000 MARKS. WHERE IS MY ARMY?), the
  first order in the objective (TAKE THE BOWL ROUND SIX TENTS.), the correction at the first handoff (SIX TENTS? THE WHOLE ISLAND, LITTLE KNIGHT.), no island card, no
  Pierre speeches, no narrator line about the pug; COLLECT FARES ACROSS THE ISLAND.; both of Clari's cards as before, the third order as a notice at the start of round
  two, TAKE THE GREAT LORDS' PLATE.; the Marshal's 34,000, Zampano's I COUNTED THIRTY-SIX., the retort (shortened: AND IT IS NOT THE ONE WHO SIGNED.), `shortfall` 36000 and the
  empty-bowl memory (shown, as before). **3.3**: ZAMPANO WASN'T THERE., NO MONEY. JUST A PLEA FOR JERUSALEM. TAKE MY PLACE., the WEEP button only at the front, no notice for
  the first Venetian (his SOB... says it), YES! YES! on its own, THEY PROMISED THE SHIPS. WE PROMISED THE MONEY.; the weeping memory to the Book without a line. **3.4**: the
  Doge's one line (UNTIL YOU PAY, NOBODY LEAVES. NOT A LOAF CROSSES THE LAGOON.) and straight to the market (no recap, no landing card, no narrator); Pierre's order as a
  notice plus the objective; HALF A LOAF TODAY. TOMORROW TOO.; FOLLOW THE BREAD SELLER. STAY HIDDEN.; STAY CLOSE TO HEAR THE COUNCIL.; the one ZARA card carries the whole bargain
  (ONLY THE LEADERS KNOW. TAKE ZARA FOR VENICE AND THE DEBT CAN WAIT.), the second card is gone; the cross on the Doge's cotton hat and I AM OLD AND BLIND. I WILL GO.
  SOMEBODY HAS TO STEER. Every number, effect, flag and unlock is as before (+3 Sentiment a marvel, 26 of 30 fares, five lords, 50,000 / 36,000 / 34,000, +5 a weeping,
  `weptWell`, 16 of 18 supplies, five seconds of listening, `zaraDeal`, FIRST ZARA.). The shared entry cards (`happens`) of 3.1 to 3.4 are untouched (the framing pass, prompt 13).
- **Play, not only words** (ADAPTATION; the walk option `treatArcs` of prompt 01): 3.1's stage has eight reserved Treats (one on the dock of each LOOK pier and a trail south from the
  last of them along the quay to the pulley's pier), 3.2's island eighteen (the roads round the pug's pitch, outside his range 6: the south road, the west road of the pitch, the north
  road), 3.4's food errand six (the south road, the safer edge). **One new opt-in engine input**, `treatClear` (`ForageWalk.clear_at`, `Forage._clear_near`; passed through by
  `Helpers.follow_leader` together with `treatArcs`): the treats lying within a radius of named points are removed when the walk starts. 3.4's two stealth walks use it (the seller's way,
  the guards' beat and the awning, and the awning's neighbourhood while listening), so that no Treat tempts him off the seller's path while he waits for the guard's back; a walk without
  it is as it was. Bagnaskiz's toll in 3.2 is the existing rule (COMBAT.TOLL; Errand.TOLL_LINES): on island fares only (a Treat, the purse and the bowl are no stores), at most two
  fares lost (30 lying, 26 to find: three spare over KEEP, TAKES two), a bark or reaching the fare first foils him, kept over a knockdown. A layout of the fares by five camps was
  measured (the autopilot's walk 9% shorter: 76 s against 83 s on the errand) and **not kept**: the fares lie where the seed has always put them; QA.md step 5.
- **Fixtures, recorded Godot-side** (`npm run record-chapters`, `--head`): `campaign/{skeleton,text}/{3.1..3.4}.json`, `literals/ch3.json`. Kept as the TS recorded them: `levels_2_3/hooks`
  (`test_ch2_ch3_hooks.gd`: "3.1-pulley", "3.2-island", "3.3-weeping", "3.4-council" run with named `PICKS`, `RENAMED`, `ADDED_NOTICES`, `RETIRED_NOTICES`; "3.1-venice" is retired for
  `test_venice_debt.gd`: the bell now rings when the tower first comes into the view, and the treats change when Pierre waits), `errand/calls` (`test_errand.gd`: `CHANGED_ON_PURPOSE` names the
  objectives of 3.2 and 3.4). `test_venice_debt.gd` (20 tests) is the model's second use: the real scripts on real stages with scripted input. `test_venice_plan.gd` holds ch3.gd's spoken lines to the TS's plan data and fixture through the named table `CHANGED_LINES` (the data and the fixture stay the TS's; the places the
  lines are said from, which the plan checks, are the same); `test_campaign.gd`'s `UNSPOKEN_ON_PURPOSE` names four period words no longer spoken (DROMONS, A WEIGHT OF SILVER, OUR COMPANY, OUTREMER).
- **Numbers** (autopilot, skill 0.7, seed 1; docs/baselines re-recorded, README, History): level 3 action 252 s (was 242; floor 150), game time 36.3 min (36.2), draws 589,519 (585,263):
  3.1 60 s (61, walk 57 as before: the trail is not taken by the autopilot), 3.2 123 s (114, walk 119 from 107), 3.3 10 s (11), 3.4 72 s (76, walk 68 from 70). Levels 2 and 4 to 8 move by
  -2 to +5 s on a shifted random stream. No human timing exists (pending).
- **Not done / pending:** every human observation (PLAYBACK-04.md); three of the 51 pixel captures differ by design and are NOT re-recorded here (never with a game change; the owner's
  OK): `story-3.4`, `story-3.4-new`, `story-3.4-globe` (the first frame of the food walk: the objective copy BRING THE BOATS' FOOD TO THE TENTS. and Pierre's notice over it; draws 252 -> 204):
  `npm run lock -- record pixels --only story-3.4,story-3.4-new,story-3.4-globe` once approved, in a commit of its own. The two playtests and their saves hold against the re-recorded baselines.

## The sea: scenes 4.1, 4.2, 4.3 (SV-Bowl prompt 05, 2026-12-20; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch4.gd; docs/STORY.md rows 4.1 to 4.3): the kit's dialogue and staging for the sea. **4.1**: no card and no speech
  before the walk (the two cards and Watson's two long lines are gone); Watson's first order (BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN.) is said over him as the scene opens and is
  the objective's copy (BISCUIT, WATER AND ROPE TO THE GALLEYS.); ALL ABOARD, MAN. NOW THEY SING. kept; WALK TO THE BOW.; SHIELD UP ON THE BEAT, MAN. right before the count-in;
  GO TO THE STERN. WATCH VENICE GO.; THE SAIL FILLS card gone; the question, the answer and the ship's memory as before. **4.2**: THIRSTY HORSES BELOW, MAN. EASY WITH THAT SKIFF.;
  FEED THE THREE HORSES BELOW DECK.; the horses' cards cut to HE BITES THE PAW A LITTLE. / TOO SICK TO EAT. HE DRINKS. / HE LOOKS DOWN A LONG WAY.; after the last horse,
  whichever it was, (NOW I AM THIRSTY TOO.), then the bucket beside him slides out of reach as the lawn's bowl did (Watson's sideways shift: the `hit`, 0.3 s along the screen's width,
  the CLONG. over its new place, half a second, then OOPS, MAN.); the narration of the trick is gone; the memory line as before. **4.3**: EVERYBODY KNOWS. NOBODY AGREES.; the four men
  each at a place along the deck from the stern to the bow (the marshal at the bow); ZARA FOR VENICE. IN RETURN THE DOGE WAITS FOR HIS MONEY.; AND JERUSALEM? kept; IF THE HOST BREAKS UP,
  NOBODY GOES ANYWHERE.; the squall is one card (A SQUALL / THE DECKS ARE CLOSE ENOUGH TO CROSS.) and one order (CROSS THE DECKS FOR BISCUIT, ROPE AND WATER., also said over the marshal);
  THAT IS WHAT HOLDS US TOGETHER. BISCUIT. straight into the rowing's count-in; the ZARA card after the last stroke; the fifth destination as before. Every number, effect, flag and
  unlock is as before (22 of 26 stores, 8 of 12 beats, +8 / +2 for the parade, +4 / +2 for the skiff, +4 / +1 for the rowing, `heardZara`, 18 of 19 stores). The shared entry cards
  (`happens`) of 4.1 to 4.3 are untouched (the framing pass, prompt 13).
- **Play, not only words** (ADAPTATION): the walk option `treatArcs` (prompt 01) on 4.1's quays (two sweeps of Treats round Jack's plaza, six tiles from him, meeting at the lane mouths
  south of him) and on 4.3's squall (the gangplanks, two ways on to where Watson squats); **4.1's seven water skins** now lie in the south square, behind the lanes that run past
  Jack (they lay over the whole plaza), so the group crosses an obstacle and a rival; no district can be left out (the quota, 22 of 26, is more than the three districts' stores
  but any one). **4.3's four men** stand along the deck instead of in a knot at the bow. **One local engine workaround, no engine change** (`Ch4.hold_last_card`): in a walk the card of
  the pickup that ends the walk is cut off by the walk's own end in the same update (the runner starts the card, then reads the walk's "done" and goes on past it), so the TS's
  last rumour (the knight's debt objection) and the third horse (Pierre's) were never heard; the two walks hold their end one update. Other walks' last cards are as they were.
  The skiff's last beat (`Ch4.shove_plan`) is worked out from where he stands at the last stall: the bucket on his right as the bowl lay on the lawn, Watson beyond it, on his left or
  in front of him or with a shorter slide where the deck's edge, a mast or a horse drawn over it leaves no room (tested at the three stalls, eight angles and two distances each).
  Watson comes aboard after the skiff and keeps by him while he feeds them.
- **Fixtures, recorded Godot-side** (`npm run record-chapters --only=4.1,4.2,4.3 --literals=ch4 --head`): `campaign/{skeleton,text}/{4.1,4.2,4.3}.json`, `literals/ch4.json`. Kept as the TS recorded
  them, with named tables: `level_4/hooks` (`test_ch4_hooks.gd`: `PICKS`, `RENAMED`, `ADDED_POPUPS`; "4.2-horses" retired for `test_sea.gd`, which holds the bucket at every last stall after a clean
  and a swamped crossing), `level_4/games` (`GAME_AT`: two games' places in the script), `errand/calls` (`test_errand.gd` `CHANGED_ON_PURPOSE`: 4.1's objective and water skins, 4.3's objective),
  `test_forage.gd` (the saddle's hideout moved with the water skins), `test_band_steps.gd` (the stern's objective).
- **Not done / pending:** every human observation (PLAYBACK-05.md): the bucket's recognition muted, the thirst, the rumours' places, the Treat sweeps; the autopilot's walking time of the three
  scenes rose by about four seconds and forced reading fell by about three (see docs/baselines/README.md): QA.md step 5 applies if a human run confirms a shortfall.

## Zara: scenes 5.1 to 5.5 (SV-Bowl prompt 06, 2026-12-20; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch5.gd; docs/STORY.md rows 5.1 to 5.5): the kit's dialogue and staging for Zara. **5.1**: the narrator's two lines are gone
  (CROSSES ON THE CHURCH TOWERS. stays); the abbot (IN THE POPE'S NAME I FORBID THIS ATTACK. THESE PEOPLE ARE CHRISTIANS.) and the Doge (THIS CITY WAS MINE. I WANT IT BACK.) say one line each;
  the knight's objection is WE SWORE TO GO TO JERUSALEM. NOT TO SACK A CHRISTIAN CITY., the marshal's answer NO ZARA, NO SHIPS, NO JERUSALEM.; the marshal walks across the quay as the answer
  is carried back (it was a set-down beside the group) and the question follows; the card is THE SIEGE BEGINS / SOME LORDS CAMP APART. **5.2**: HIS CROSS SNAGS; HOLD STEADY. THE NEXT ONE IS SMALLER
  THAN YOU.; the hold as before; ZARA SURRENDERS (no subtitle); the cloth's objective carries the pile (FOLLOW THE RED CLOTH FROM THE HOUSE TO THE COMMON PILE.) and the pile's card is gone; the
  field's two cards and two lines are one line (BARK OR USE THE SWORD. THE POPE SAID NOTHING ABOUT DOGS.) and a notice (FETCH THE SPENT BOLTS. WE CANNOT AFFORD NEW ONES.); the pug's toll lines are
  the errands' (SIGNOR VILLANO. YOU KNOW THE TOLL.: VOICE.md gives Bagnaskiz mock politeness in the dream, the short demand to the lawn; no local or shared change); WE SHOOT THEM AGAIN. AT WHOMEVER
  THE DOGE NAMES. **5.3**: the three claims are walked to (the abbot: YOU OWE THE POPE AN APOLOGY. YOU OWE THIS CITY MORE.), the question and its three answers as before, MARSHAL WILL BE PLEASED.
  shortened, BARK OR SHIELD. EVERY SWORD HIT COSTS GRACE. before the fight and on both fights' objectives, DAWN, TORN CROSSES, BROTHER. EVERY ONE OF THEM WAS A VOW., the order as a notice, (SEWING)
  THIRTY CROSSES. WHO KNOWS WHOSE BACKS?, A WEEK LATER / PEACE IN THE STREETS. NONE WITH THE DEBT. **5.4**: READ IT ALOUD. YOUR VOICE IS THE BIGGEST THING ABOUT YOU. opens the table; the envoy's three
  reactions are the shorter ones of RUNTIME.md; THE POPE ABSOLVED THE PILGRIMS. / EVERYONE IS ABSOLVED. EVEN THE VENETIANS, THEY SAY. / WE CAN WAIT.; every selectable word, the answer text of the game, both
  flags and the payments as before. **5.5**: the sail is in his mouth from the first step with NOBODY SAILS IN WINTER. over the sailmaker; the winter-camp card is gone; the heading is
  JERUSALEM / 36,000 OWED. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA. under SOMEONE HAS ALREADY WRITTEN, shown only by CHALK beside the board. Every number, effect, flag and unlock is as before (Sentiment 10 for
  speaking, Standing −12 / +5, 24 of 26 bolts, 30 of 34 crosses, one Grace a sword blow, the letter's rewards).
- **Play, not only words** (ADAPTATION): the walk option `treatArcs` on 5.1's first walk (the camp's edge, a longer way than the lawn), 5.2's field (the roads, beyond the pug's range), 5.3's dawn (the way
  round the square where Jack stands) and 5.5's first walk (the bend west to the chalk stub). **5.2's bolts**: two of the 26 lie in the pug's yard and the 24 the walk needs beyond his range (six in the strip
  under the wall, five in each field, four by each of the two hounds that stand in the south corners), so that a wide route never starts a toll while the short way across may (bark, reaching the bolt first,
  one allowed loss). **5.3's crosses**: six along the north and east avenues in the north-east, four tiles apart at least, the rest scattered. **5.3's first walk** runs through `Ch4.hold_last_card`
  (the last claim's card was cut off by the walk's end: whichever claim was last was never heard). **5.5's stub** moved from the board's doorstep to (5.2, 11.8), three tiles off both legs of the required way.
- **Fixtures, recorded Godot-side** (`npm run record-chapters --only=5.1,5.2,5.3,5.4,5.5 --literals=ch5 --head`): `campaign/{skeleton,text}/{5.1..5.5}.json`, `literals/ch5.json`. Kept as the TS recorded them, with
  named tables: `levels_5_6/hooks` (`test_ch5_6_hooks.gd`: `PICKS`, `RENAMED`, `ADDED_NOTICES`, `STUB_MOVED`, `STOP_AT`; "5.1-marshal" retired for `test_zara.gd`), `errand/calls` (`test_errand.gd`
  `CHANGED_ON_PURPOSE`: 5.2's and 5.3's objectives and things; `NEAR_HOME_ON_PURPOSE`: two bolts near the pug's home), `test_forage.gd` (the mittens' and the bridle's hideouts moved with their errands' things).
- **Not done / pending:** every human observation (PLAYBACK-06.md): the toll's recognition muted, whether the roads and the chalk bend are taken, the hold, the letter; the autopilot's walking time of the five
  scenes rose by 6.7 s by the autopilot's clock on a fresh campaign (5.3's dawn +5.3 s, 5.2's field -1.4 s) but **the dawn's errand is 10.6 s shorter armed, as a whole run plays it (112.8 s from 123.4 s; 130 s
  from 159 s in the recorded playtest) and the field 8.1 s longer (86.5 s from 78.4 s)**; five layouts of the crosses (a heap of eleven, nine spaced along the two long avenues, six spaced with and without the
  Treat line) were measured, none longer than the baseline's uniform scatter once he is armed; forced reading fell by 4.3 s and 316 words (see docs/baselines/README.md): QA.md step 5 applies if a human
  run confirms a shortfall, first for 5.3's dawn.

## The winter camp: scenes 6.1 to 6.3 (SV-Bowl prompt 07, 2026-12-20; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch6.gd; docs/STORY.md rows 6.1 to 6.3): the kit's dialogue and staging for the long winter. **6.1**: the winter card and the narrator's two lines are
  gone; Pierre's order (BRING IT IN BEFORE DARK. IT IS DARK EARLY NOW.) is a notice as the errand opens, the objective BRING IN BREAD, WATER AND FIREWOOD.; the tally card is FORTY LOADS / HALF A LOAF EACH. (the ration
  size is told once: the knight's tent no longer repeats it); he carries his own half loaf (a label, not his mouth: a Treat can still be eaten) round the three tents (the ration news lives there: the knight's horse
  ate better, a ship left for Syria, no money or food for Babylon) and the last card is heard (`Ch4.hold_last_card`); FIND ALEAUME AT THE LAST TENT.: Jack's call (DICE! THE WINNER EATS TWICE!) is a popup over him
  0.4 s into the approach, no Treat lies within 3.2 tiles of Aleaume (`treatClear`), and the run settles for 1.2 s before Aleaume's two shorter lines and the question; sharing puts the loaf down, sits him beside Aleaume
  (THEY EAT BACK TO BACK FOR WARMTH., YOU WILL REGRET THIS AT ABOUT MIDNIGHT, BROTHER.), the dice put it down, Jack says ONE OF US! and Aleaume walks off for 2.4 s without a word. Cost, effects, flag and
  value are as before (8 Sentiment, +8 Supervillained, `comradeship` true and *Comradeship* / +4 Standing, `comradeship` false): 7.7 is read, not edited. **6.2**: the cook's second telling is gone; the first
  rumour lies at his feet beside the start (it was at marker 6, in the west, and he said it as well); the council tent's card is heard (`doneWhen` as `Ch4.hold_last_card`: the fourth clue's card was never shown);
  THE LEADERS AGREE / ONLY A DOZEN SWEAR.; only then Zampanò names the dependence (SO WE TAKE ALEXIOS TO CONSTANTINOPLE, AND HIS FATHER ISAAC GETS HIS THRONE BACK. WHO PAYS FOR THE SHIPS?), the marshal keeps
  THE PRINCE WILL PAY. ONCE HE IS EMPEROR.; the puzzle, its pieces, its slips and its rewards are untouched. **6.3**: CORFU / SPRING 1203; the prince names himself and his father (I AM ALEXIOS, SON OF ISAAC.
  PUT MY FATHER BACK ON HIS THRONE AND I WILL PAY.); Pierre keeps the chronicle's objection (BAH. WHAT HAVE WE TO DO IN CONSTANTINOPLE?) and its sequel; THE LEADERS KNEEL / THEY WILL NOT RISE UNTIL THE HOST AGREES
  TO STAY.; IF YOU GO, JERUSALEM IS LOST. STAY.; both answers and Pierre's replies as before; WE STAY UNTIL MICHAELMAS. THEY SWORE IT.; THE BISHOPS APPROVE / THE PRINCE SWEARS ON RELICS. (it was A GOOD WORK, OF
  GREAT MERIT, the chronicle's own words: the kit's copy drops them from the screen, the scene's `source` keeps the reference); the loading order is the objective (LOAD WATER FROM SPRINGS AND BISCUIT FROM
  TOWN.); EVE OF PENTECOST / FOR CONSTANTINOPLE.
- **Play, not only words** (ADAPTATION): `treatArcs` on 6.1's errand (the safe line up the central road, along the road under the camp and up the west strip, outside the pug's range; a cluster by the hound in
  the middle of the camp), on 6.1's tents walk, on 6.2's walk (round the tents to the council tent) and on 6.3's loading run (two arcs between the springs and the ovens, the southern one past Jack's lane, the
  northern one three tiles and more from Watson). **6.1's toll**: two of the 44 stores are loaves in the pug's yard, each with a clear stand and way for him from at least three of eight sides (of the four
  the seed had put in the yard, three had none: his toll could start on one store only); the spare supply is still four, at most two taken, and 41 stores beyond his range are enough for a wide route that never meets him.
- **Fixtures, recorded Godot-side** (`npm run record-chapters --only=6.1,6.2,6.3 --literals=ch6 --head`): `campaign/{skeleton,text}/{6.1,6.2,6.3}.json`, `literals/ch6.json`. Kept as the TS recorded them, with named
  tables: `levels_5_6/hooks` (`test_ch5_6_hooks.gd`: `PICKS` for 6.3, `RENAMED`, `ADDED_NOTICES`; "6.1-dice", "6.1-share" and "6.2-trail" retired for `test_winter.gd`), `levels_5_6/games` (the rumour sits one step
  earlier), `errand/calls` (`test_errand.gd` `CHANGED_ON_PURPOSE`: 6.1's objective and loaves, 6.3's objective), `test_forage.gd` (the whetstone's hideout moved with 6.1's loaves), `test_campaign.gd`
  `UNSPOKEN_ON_PURPOSE` (THE LOMBARD, the cook's).
- **Not done / pending:** every human observation (PLAYBACK-07.md): the half loaf and Aleaume's departure on a phone, Jack's call as a popup, whether the toll is recognised muted, whether the roads and the cluster are
  taken, the prince's and the dependence's lines, the kneeling card. By the autopilot's clock on a fresh campaign the three scenes' walking is 14.0 s longer (6.1 +8.8 s, 6.2 +1.3 s, 6.3 +3.9 s) and armed, as a whole run
  plays it, 6.0 s longer (6.1 +0.7 s, 6.2 +1.3 s, 6.3 +4.0 s); **in the recorded whole-run playtests 6.1's walk is the one loss: 4 s shorter in the first policy (145 s from 149) and 9 s in the random one (143 s from
  152)**, 6.3's 4 s longer and 1 s shorter, level 6's action time 265 s from 263 (first) and 266 s from 271 (random), the whole game 35.8 min against 36.0 (first) and 36.2 against 35.7 (random). A staggered layout of 6.3's
  supply groups (biscuit in the north-west and by Watson's corner, water by Watson and beyond Jack's lane) was measured and **reverted: 11.2 s shorter armed** (58.1 s against 69.3 s). Forced reading fell by 3.9 s and 266
  words over the three scenes (docs/baselines/README.md): QA.md step 5 applies if a human run confirms a shortfall, first for 6.1's errand. The BOOK rows (the THERE WAS lines) stay remembered lines said at their beats, as in
  prompts 02 to 06.

## Pierre and the city: scenes 7.1 to 7.3 (SV-Bowl prompt 08, 2026-12-20; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch7.gd; docs/STORY.md rows 7.1 to 7.3): the kit's dialogue and staging for the first three sections of Constantinople. **7.1**: the walk is the first thing
  the player meets (the card CONSTANTINOPLE / THE CITY FILLS THE SCREEN is cut), its objective is LOOK AT WALLS, ROOFS AND DOMES.; the three marvels keep their +3 Sentiment, their book entries (THE GOLDEN DOMES for 8.2)
  and their observations, and the observation of the marvel that ends the walk is heard now whichever it is (`Ch4.hold_last_card`: the walk's end cut it off, so the roofs' STARING BACK card, the turn in the view, was never
  seen when the roofs came last); a short line of Treats runs off the first viewpoint (the walls) up the road to the domes by two ways (the passage by the walls, or along the square) and none leads to the roofs; Niketas is
  introduced as THE CITY'S HISTORIAN (the card no longer says he has no face from the lawn), says FROM OUR ROOFS THEY LOOK LIKE A FAIR THAT HAS LOST ITS WAY. and WHO ARE THEY BRINGING US? (the calendar and the shaving
  are gone: THE YEAR 6711, THOSE OF THE WEST and BARBARIANS are no longer spoken, `test_campaign.gd` `UNSPOKEN_ON_PURPOSE`), the narrator's order to row is gone (the rowing's own objective introduces Alexios), the rowing is
  lost once for +3 Sentiment as before and Niketas answers his own question (WHO IS THAT BOY? WE ROMANS HAVE AN EMPEROR.); the card NOBODY KNOWS HIM is cut, the remembered line stays. **7.2**: the Doge says I AM OLD
  AND BLIND. GIVE ME THE BANNER OF SAINT MARK. PUT ME ASHORE. (the kit's copy drops the first sentence; **kept on purpose**: the prompt asks the scene to echo the Doge's great heart of 1.2, the old blind man first
  ashore, and the blind man is otherwise only in the Book's line); the landing's objective is FOLLOW THE DOGE'S BANNER ASHORE.; the guard roll call is AXE-MEN ON THE PARAPET; the shield is asked for where he can read
  it twice: the card HOLD THE BANNER / STAND BY IT. SHIELD UP UNTIL THE TOWERS ARE OURS. and the stand's objective HOLD BY THE BANNER. SHIELD UP. (the 18 s clock, parry, knock-down recovery and no rout quota are as
  before); the caption of the towers' fall is cut; the marshal's admission loses its (LATER, IN THE MARSHAL'S BOOK); the Doge's order is a notice on the way (TELL THE LAND CAMP. WATCH THE GATE.) with two ways back to
  the camp laid in Treats (west, and the middle road), the word still carried to the camp and given only there, THE LAND CAMP / ALEXIOS III HAS RIDDEN OUT. **7.3**: the uncle is named once (BAGNASKIZ / ALEXIOS III,
  THE PRINCE'S UNCLE), the card of the horses' housings and the narrator's recap of the shouting are cut, Pierre's order is STAY AT MY SHOULDER. RIDE WHEN I RIDE. STOP WHEN I STOP., FLANDERS FIRST! is a popup over
  Flanders in the crowd's chatter (it was a modal line), the crowd notices are shorter (so that Pierre's calls and the nerve display read), the objective ends in a full stop, the angel boast, the window's scraps and
  the wind's line are untouched. **The rehearsal of 8.3** (new, no combat, no bowl, no new toll): once Zampano has held the halt level with Pierre for a second (`YIELD_AT`) the emperor, his axe-men and his riders turn
  their backs and ride off, the first thing that moves; the ride ends at 2.5 s as before (reward once: +15 Supervillained, *Physical courage*, flag `vanguard`, with or without the pot), and the scene holds a second
  (`YIELD_HOLD`, `S.wait`) on what he has seen before THE EMPEROR TURNS BACK / NOBODY STRIKES A BLOW. The pot's walk is LOOK AT THE POT OR RIDE TO THE CANAL. (`smoke_band.gd` matches it by LOOK AT THE POT).
- **Fixtures, recorded Godot-side** (`npm run record-chapters --only=7.1,7.2,7.3 --literals=ch7`): `campaign/{skeleton,text}/{7.1,7.2,7.3}.json`, `literals/ch7.json`. Kept as the TS recorded them, with named tables
  (`test_ch7_hooks.gd`: `PICKS`, `RENAMED`, `ADDED_SAYS`, `STOP_AT` for "7.3-charge" and "7.3-legs", `RETIRED` "7.2-landing": the first walk's treats lie elsewhere now and the player eats the one the TS left on the
  path; `test_pierre.gd` holds its content), `level_7/games` (the tug sits two steps earlier), `test_campaign.gd` `UNSPOKEN_ON_PURPOSE`.
- **Pixel capture:** `story-7.1` differs by design and is **not recorded** (the walk's objective and the Treats on the quay; Math.random draws 183 -> 171); the other 50 captures hold (`npm run lock -- check pixels`). It awaits the owner's OK
  (`npm run lock -- record pixels --only story-7.1`, a commit of its own).
- **Not done / pending:** every human observation (PLAYBACK-08.md): whether the opposing line turning back reads as a yield, **whether it is seen at all on the narrowest upright phone: at the halt the emperor, the second
  axe-man and the second rider stand off the right edge of the 216 px view (three of the six are in it; four at 270 px; all six sideways)**, the Doge's order as a notice, the shield cue, the roofs' reversal, the Treat
  lines. By the autopilot's clock on a fresh campaign the three scenes' walking is 3.8 s shorter (7.1 -1.3 s, 7.2 -2.5 s, 7.3 the same) and armed 1.3 s longer (7.1 -1.3 s, 7.2 +2.6 s); reading is 3.4 s shorter (14.4 s to
  11.0 s) and 173 words fewer (396 to 223), the beat before the card adds 1.0 s of waiting; in the whole-run playtests level 7's action time is 410 s from 412 (first policy) and 410 s from 411 (random), 7.1's walk 1 s
  shorter in both, 7.2's 1 s longer; the whole game 35.8 min against 35.8 (first) and 36.0 against 36.2 (random). **7.1's walking is the one loss (1 to 1.3 s): no layout beyond the two arcs was tried (an Open scene)**;
  QA.md step 5 applies if a human run confirms it. The BOOK rows (the THERE WAS lines) stay remembered lines said at their beats, as in prompts 02 to 07; the shared entry cards (`happens`) of 7.1 to 7.3 are the TS's (13).

## The courtyard and the fire: scenes 7.4 to 7.6 (SV-Bowl prompt 09, 2026-12-20; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch7.gd; docs/STORY.md rows 7.4 to 7.6): the kit's dialogue and staging for the visit, the fire and the throne room. **7.4**: one card for the three
  rulers (ALEXIOS III FLEES / ISAAC II IS RESTORED. HIS SON IS CROWNED ALEXIOS IV.), then the walk at once, EXPLORE THE CITY. LOOK AROUND.; Watson's warning is a popup over him on the first safe steps (0.8 s into
  the walk: VISITORS NOW, MAN. DO NOT TOUCH.), no longer a modal line before it; the palace's observation is MORE ROOMS THAN THE CAMP HAS TENTS; **the card of the sight that ends the walk is heard** (`Ch4.hold_last_card`: the
  walk's end cut it off, so the courtyard's LAMP, FIG TREE AND PURPLE CUSHION card was never seen when the courtyard came last); Niketas keeps YOU MAY LOOK. (the kit's copy drops it; **kept on purpose**: the
  remembered line is THERE WAS A CITY, AND IT LET ME IN TO LOOK.) and the rest of his warning is the kit's (YOUR PRINCE PROMISED THEM OUR MONEY. LOOK WHILE IT IS HERE.); the cushion exchange is as before. **The same
  courtyard route for the visit and the escort**: 48 reserved Treat points (`treatArcs`, `Ch7.CORNER_ARCS`, `Ch7.VISIT_ARCS`) take their share of the city's own count (160 lie in all): two ways from the landing (up the
  Embolos, or along the south street) to the corner by the last column of the Mese's colonnade and down the Sphorakion street to the courtyard's door, and the ways off it to the column, to the Hippodrome's end (Hercules) and
  along the palace garden's walk to the palace; Niketas stands in his door, which is drawn with the courtyard's threshold (the landmark 7.5's goal already drew, `Ch7.COURTYARD_DOOR`), and **a woman of his household
  stands in the courtyard** (ADAPTATION: the woman 7.5 leads home, so that she is a face the second time). **7.5**: the walk at once with the chest carried, the payer named on the objective (CARRY ALEXIOS IV'S FIRST PAYMENT
  OUT OF THE PALACE.); **the last chest's card is heard** whichever chest is last (`Ch4.hold_last_card`: EMPTY, WITH AN APOLOGY IN IT. was cut off when it came last); the Doge's line is the kit's (no parenthesis); THE MOSQUE /
  PILGRIMS TRY TO BURN IT. GREEK NEIGHBOURS DEFEND IT. THE FIRE LASTS TWO DAYS.; **who starts the violence is on the screen** (ADAPTATION): two pilgrims and a Greek neighbour stand in the Embolos up from where the fire
  starts, clear of the street she is led along, and one pilgrim cries BURN IT! once as he comes by (`Ch7.MOB_AT`, `MOB_HEARS`); the woman asks I CANNOT SEE MY STREET. YOU WALKED IT. TAKE ME BACK TO THE COURTYARD. (the
  kit's copy drops YOU WALKED IT.; **kept on purpose**: it is why she asks him, and the objective's ALONG THE STREET YOU LEARNED is gone); the escort's rules are untouched (the pointer SHE IS BEHIND at 6 tiles, the
  notice once, the wait of 6 s at the gate, the fire, the smoke cleared after); the Treat line of the corner is laid by the chests' walk too, on the way she is led; THE HOUSE AND FIG TREE ARE GONE. THE LAMP IS HERE. / GO WITH
  YOUR PEOPLE. DO NOT COME BACK.; the DIVISION card is cut. **7.6**: the walk at once (no briefing at the door), WALK IN WITH THE ENVOYS. DO NOT RUN.; the Marshal's challenge is the kit's (YOU SWORE TO PAY. YOU HAVE NOT PAID.
  WE ARE NO LONGER YOUR FRIENDS.) and the prince's silence is `...`; **no Treat lies in the throne room** (both walks `forage: false`: a quiet scene, nothing to turn aside for; the autopilot ate ten there); the ALIVE card and
  THE DREAM RUNS OUT OF FACES are cut; NIGHT / THE VENETIANS TOW THE FIRE SHIPS CLEAR.; JANUARY 1204 / ALEXIOS IV IS STRANGLED. ISAAC II DIES. MOURTZOUPHLOS IS ALEXIOS V.; THE GATES CLOSE (no second line: A DIFFERENT CROWN,
  LITTLE KNIGHT. says whose face it is). The reset on running, the light-stick hint, the usurper's entrance and the tint are untouched.
- **Fixtures, recorded Godot-side** (`npm run record-chapters --only=7.4,7.5,7.6 --literals=ch7`): `campaign/{skeleton,text}/{7.4,7.5,7.6}.json`, `literals/ch7.json`. Kept as the TS recorded them, with named tables (`test_ch7_hooks.gd`: `PICKS`
  for 7.4-visit, 7.5-lead, 7.6-stick, 7.6-hold, 7.6-ran, `RENAMED`, `ADDED_SAYS`, `ADDED_ACTORS`, `ADDED_DATA`, `ADDED_DRAWS` (each actor placed draws once), `RETIRED` "7.5-chests": the last chest's card is held, so the walk no
  longer ends in the update of its last pickup; `test_courtyard.gd` holds its content). `test_courtyard.gd` is new (17 tests: the four sights in four orders, the Treat lines, the household and the door, the escort in smoke
  lost and rejoined, the wait at the gate, the pilgrims, the quiet throne room, running on both legs, the stick hint, the three rulers, text fit in three views); 18 mutations checked, all caught.
- **Pixel captures:** `story-7.5` and `story-7.5-fog` differ by design and are **not recorded** (the chests' objective, the escort's objective and the Treats elsewhere; Math.random draws 183 -> 171 and 305 -> 296); the other 49
  hold (`npm run lock -- check pixels`). They await the owner's OK (`npm run lock -- record pixels --only story-7.5,story-7.5-fog`, a commit of its own).
- **Not done / pending:** every human observation (PLAYBACK-09.md): whether the Treat lines read as two ways to the courtyard, whether the woman, the door and the pilgrims are seen on the narrowest phone, whether BURN IT! reads,
  the corner in smoke, the quiet throne room. By the autopilot's clock on a fresh campaign (armed is the same) the three scenes' walking is 73.3 s against 73.2 (7.4 +3.9 s, 7.5 -2.2 s, 7.6 -1.6 s); reading is 2.2 s shorter (14.4
  s to 12.2 s) and 135 words fewer (428 to 293); Treats eaten 74 to 88 (7.4 56 to 83, 7.5 8 to 5, 7.6 10 to 0). In the whole-run playtests level 7's action time is 412 s from 410 (first policy; whole level 461 s, as before) and 412
  s from 410 (random policy; 461 s from 462), 7.4's walk 57 s from 53; the whole game 35.8 min as before (first) and 36.1 against 36.0 (random). **7.5's chests walk is 2 s shorter and 7.6's walking 1.6 s: the autopilot used to
  turn aside for the Treats there** (a quiet scene may get shorter: QA.md step 5 applies if a human run confirms it). The BOOK rows (the THERE WAS lines) stay remembered lines said at their beats, as in prompts 02 to 08; the shared
  entry cards (`happens`) of 7.4 to 7.6 are the TS's (13).


## The breach and the oath: scenes 7.7 and 7.8 (SV-Bowl prompt 10, 2026-12-21; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch7.gd, godot/src/story/walk/forage.gd; docs/STORY.md rows 7.7 and 7.8): the kit's dialogue and staging for the oath, the assault and the sack, with the editorial handoff
  (`FINAL-VOICE.md`) applied where it keeps the story checks. **7.7**: the oath in one speech (BRING IN EVERYTHING YOU TAKE, AND DECLARE IT. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS.: the two terms 7.8 and 7.9 hold
  him to; the kit's draft loses the bringing-in); Jack's SO HELP ME GOD. (FINGERS CROSSED.); one card for the failed Friday and the absolution (FRIDAY FAILS: the walls mock his bark, **HE HAS HEARD THAT BEFORE. kept** (the kit's draft drops
  it: it is the lawn's laugh coming back from the walls), SUNDAY: THE BISHOPS ABSOLVE THEM.), the SUNDAY card and the ship's card cut, MONDAY, 12 APRIL 1204 / THE SHIPS GO IN SIDE BY SIDE., the emperor's **GO THITHER! COME HITHER!** kept
  (the chronicle's order of Clari 74) before YOU, LITTLE DOG, AT THE ROPES: SIT.; the tower and the hole in the wall in a line each; BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE. (only with `comradeship`) and ONLY THE RATTLE
  OF MAIL. (only without); INSIDE / ALEAUME WAITS. THE GATE BREAKS OPEN.; **a quiet scene: no Treat lies on any of the three walks** (`forage: false`; the kit: no trail to the hidden path). The bridge, the lost foot, the voice and the rattle,
  the mail rings, the cloth reminder, the effects (+5 Grace, +3 or +2 Supervillained, +6 Sentiment, +10 Supervillained and *Comradeship* on both paths) and the memory are as they were. **7.8**: THE CITY FALLS / CLARI WRITES "NO HARM WAS DONE
  TO POOR OR RICH." and, over the page turn, TURN THE PAGE / NIKETAS WRITES: THE GREAT ALTAR BROKEN UP. NO ONE WITHOUT A SHARE IN THE GRIEF. (the two accounts of the sack, each under its writer's name, the look between them); LOOK AT THE CHURCH AND
  THE HIPPODROME.; **Jack is named one of ours before the call is playable** (NIKETAS'S HOUSEHOLD FLEES WITH THE LAMP. JACK, ONE OF OUR KNIGHTS, DRAGS A GIRL FROM THE GROUP.), in the knight's arms he swore in at 7.7; the household is the
  woman of 7.4 and 7.5 among her people (ADAPTATION: `householdWoman` where the TS stood a `greek`; no new line or actor); CALL THEM TO THEIR OATH IN A LULL OR STAND SILENT.; **the street is bare ground for the call** (the Treats of the look
  within 16 tiles of where he stands are cleared at the page turn by `Forage.clear_near`, a small additive static beside `treatClear`; the call's walk is `forage: false`: no laying, no bully; the 16 s silence has nothing but the street's noise,
  his call and Niketas's); the pilgrims' answer is said by **`pilgrim`** (was `knight`: the parenthesis (THE PILGRIMS) is cut, and the box names the figure he called); **ZAMPANO HEARD EVERY WORD NIKETAS SAID.** (the draft: the scene never says he
  made no attempt on a branch that may include a drowned one); SHE IS BACK. OUR HOUSE IS GONE. THE WEST DID THIS TO FELLOW CHRISTIANS. I WILL WRITE DOWN WHO MADE THEM LISTEN. Jack's ALL RIGHT! ALL RIGHT! was already the game's line. The call, its cost
  (never blocking a low reserve), the 16 s clock, the effects, the two memories and the ending (only `oath: enforced` is THE KNIGHT) are as they were. **The ending depends on the oath alone**: no toll result and no Treat count reads into it (tested).
- **Kept on purpose against the kit**: the kit's draft of 7.7·04 drops HE HAS HEARD THAT BEFORE.; 7.7·07 drops GO THITHER! COME HITHER!; 7.7·01 drops the bringing-in of the booty (7.9: WE SWORE TO BRING EVERYTHING IN); 7.8·02 drops the writer's name.
  All four are `FINAL-VOICE.md`'s and are kept.
- **Fixtures, recorded Godot-side** (`npm run record-chapters --only=7.7,7.8 --literals=ch7`): `campaign/{skeleton,text}/{7.7,7.8}.json`, `literals/ch7.json`. Held to the TS's with named tables (`test_ch7_hooks.gd`: `PICKS` for 7.7-voice and 7.7-rattle
  (two steps earlier), `RENAMED` (the six objectives, the cut parentheses, the narrator's line), `RECAST` (the household's one sprite), the 7.7 games' two step numbers). `test_winter.gd`'s 6.1-to-7.7 check holds the new objectives and the voice line.
  `test_oath.gd` is new (23 tests: the oath and the cut cards in order on both routes, the two guides and their Treats, the cloth reminder, the lost foot and Comradeship, the mail rings; 7.8's two accounts, Jack named before the call, the street
  bare, the clock starting with control, a heard call (effects, cost, memory, speakers, ending), a girl and Jack either way, noisy attempts only, complete silence, the timeout boundary, a call at low Sentiment, too far, the window's lines, the
  ending following the oath alone, 8.2's retelling, everyone on the view in three views, text fit); mutations checked.
- **The unit tests' timeout is 3600 s** (`scripts/godot/test.sh`; `SV_TEST_TIMEOUT` overrides it): the whole suite (2,560 tests, the scene tests play whole scenes) took a little over 30 minutes on the cloud container and `npm run verify`
  was killed by the 1800 s timeout at 2,546 tests (exit 124); no test changed. `test_oath.gd` runs in 135 s.
- **Pixel captures:** none of the 51 captures shows 7.7 or 7.8 and all 51 hold (`npm run lock -- check`): nothing awaits the owner's OK.
- **Not done / pending:** every human observation (PLAYBACK-10.md): whether the oath reads as the terms they later break, whether the 16 seconds are a silence and not a rush, whether a pilgrim's answer is read as the figure he called, whether
  Jack's fingers (words only) read as a lie, whether the two accounts read as two writers. By the autopilot's clock, fresh and armed (the same): 7.7 walk 3.7 s to 3.1, games 26.0 to 27.1, reading 8.7 to 7.8, 281 words to 155, one Treat eaten to none; 7.8
  unchanged in walk (33.0 s, 31.1 of it the look's Treats, 36 eaten) and reading, 180 words to 108. In the whole-run playtests level 7's action time is 411 s from 412 in both policies (whole level 459 s from 461 first, 460 from 461 random), 7.7
  37 s from 40, the whole game 35.8 min as before (first) and 36.2 against 36.1 (random; level 8 +8 s on the shifted stream). **8.2's silent branch still says I SAID NOTHING, wrong on a branch with a drowned attempt: 8.2·08 of the sheet is the fix,
  12 owns the scene.** The BOOK rows (7.7·18, 7.8·09) stay remembered lines said at their beats; the shared entry cards (`happens`) of 7.7 and 7.8 are the TS's (13); 7.8's says HE CAN SAY IT, OR STAND AND SAY NOTHING.

## The lamp and the common pile: scene 7.9 (SV-Bowl prompt 11, 2026-12-21; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch7.gd; docs/STORY.md row 7.9, docs/STORY-SOURCES.md's row of LI RIKE HOMME): the kit's dialogue and staging for the last scene of the dream, with the
  editorial handoff (`FINAL-VOICE.md`) applied where it keeps the story checks. **The lamp's owner is seen before the choice**: the woman of Niketas's household (7.4, 7.5, 7.8: `householdWoman`, at 7.4's spot) stands in her burned
  courtyard behind the gate, which is drawn with the courtyard's threshold as in 7.4, 7.5 and 7.8, and watches him pick the lamp up (PICK UP THE LAMP.; its card, STILL WARM FROM LAST NIGHT, is now heard: `Ch4.hold_last_card`, the walk
  used to end on top of it); no line; once he has chosen, either way, she turns back into the courtyard. The question and both answers are kept (labels, Grace +6 / *An honest share*, Grace −8 / coins +3, the flag). Declared: IT WILL END
  UP IN SOMEBODY ELSE'S HOUSE. NOT BY US. (FINAL-VOICE: the original with BUT cut; the house of 7.5 has burned), and **at the pile the lamp is laid among the rest** (a prop placed where he drops it: what declaring does is put it on the
  common pile, not back in her house). Kept: SAINT-POL HANGS A KNIGHT WHO KEPT SOMETHING BACK.; (THE LAMP IS VERY HEAVY.); (ONE LAMP STAYS UNDER THE CLOAK.). REVISIT THE PEDESTAL AND COLUMN. (both cards heard whichever is last:
  `Ch4.hold_last_card`). The burned quarter's card and Aleaume's four speeches are cut: the objective (GATHER TREASURE IN THE ASHES.) gives the order, **the crowned Bagnaskiz's presence is a popup over him in the walk, EVEN NOW, SIGNOR
  VILLANO., said once the first time his feet are well inside the view and before any toll of his has started** (a toll that starts first is the only SIGNOR VILLANO; after the taunt his first toll waits at least 2.5 s on the toll's
  own ready clock, so that the full demand, SIGNOR VILLANO. YOU KNOW THE TOLL., the shared `Errand.TOLL_LINES` "go", is heard only with a real toll and never on top of the taunt; tested in the narrowest upright view and two sideways
  ones), and the card SACKS FOR THE SHIPS / BARK AT OR CATCH A RUNNER. TAKE THE SACK TO THE PILE OR A POST. SLOWLY, MOUTH FULL. gives the controls before a sack can get away. After the race: (FROM THE DECK OF A SHIP, WAVING)
  EVERYONE PAYS, SIGNOR VILLANO. SOME PAY ME. (any sack lost; RUNTIME.md's shorter wording), MOST REACHED THE PILE. WE KEPT OUR OATH. (+2 Grace, five or more) or N SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT. THE PILE / GOLD FOR
  THE RICH. COARSE SILVER FOR POOR KNIGHTS.; THE FOUR BRONZE HORSES GO TO VENICE, ON OUR SHIPS. (FINAL-VOICE: the callback to 4.2); THE FOUR RED KINGS TOO. SAN MARCO HAS A CORNER FOR THEM.; **(TOO BIG FOR A SACK.) kept** (FINAL-VOICE;
  the kit cuts it); HORSES AND EMPERORS, STILL AT SAN MARCO. NOTHING WENT BACK.; A CLERK GOT A KNIGHT'S SHARE. SAINT-POL SAID SO. I DID NOT ARGUE. (FINAL-VOICE: the hanging is the reason not to argue); THEY DIVIDED THE HOUSES WHILE
  WE WERE AT THE WALLS.; the line THE GOLD WENT TO LI RIKE HOMME. LI POVRE CHEVALIER GOT THE SILVER. is cut (the kit; the period words stay in the glossary's KNIGHT entry and in `Names.OLD_WORDS`: `test_campaign.gd`'s
  `UNSPOKEN_ON_PURPOSE`; whether the glossary keeps them is the owner's to decide). The memory, the coins and the effects are as they were. **The dream's hold**: THE DREAM HOLDS HIM / NOT YET with SUPERVILLAINED 89. 1 SHORT OF 90. STAND.
  (RUNTIME.md; was HE CANNOT WAKE UP YET. ... WHAT HE IS AFRAID OF COMES TO MEET HIM. STAND.); the exit check, the trials, +10 each, the cap at 99 and the recheck as they were. **JERUSALEM / LOADING... ends with the flash** of the
  caption it had after it (THE PASTEL CITY NEVER LOADS, cut by the kit): Jerusalem is never a stage.
- **Treats on the ways out** (the walk's `treatArcs`, a share of the burned quarter's own 95): three short lines east from the two posts and the pile along the avenues towards the runners' crossings, the ways he goes empty-mouthed (with a
  sack in his mouth he cannot eat one: `CarrySteps.mouth_full`, as before). 15 points two tiles apart, all laid (a first set of 28 points took so many of the stage's own Treats into lines that the autopilot's armed run walked 10 s
  less: fewer lay off its route to turn aside for).
- **Kept on purpose against the kit**: (TOO BIG FOR A SACK.) (the kit cuts 7.9·16; FINAL-VOICE keeps Zampanò's literal conclusion); 7.9·02's SOMEBODY ELSE'S HOUSE (FINAL-VOICE); 7.9·14's ON OUR SHIPS (FINAL-VOICE); 7.9·18's SAINT-POL SAID SO
  (FINAL-VOICE). **Not done from the kit, measured**: "space ash groups along these crossings" (Extend): three layouts were tried (two groups of three by the quay's street on the middle and south avenues; north-east and south-east; north-east
  and middle), and each shortened the autopilot's gathering (unarmed 162.3 s of walking with the TS's scatter against 150.9, 152.7 and 141.2); the sixteen things lie where the TS scattered them (they already lie along the avenues, two by the
  south-east crossing). The ash population is the TS's: 16 things (the literal reads 13 entries: the three church lamps by the crowned Bagnaskiz are both placed and scattered, six lamps in all), 12 to find, the toll's spare supply 4; the
  kit's notes disagreed (13, 14, 16).
- **Protected, tested**: the toll takes only the ash things (an ash thing has no text and no effects: the household lamp is a label over him, a sack a prop, a Treat the forage's), two at most, the twelve always within reach, the purse
  untouched; a bark or a blow stops it (A DIFFERENT CROWN, THEN.); a route clear of his spot meets no toll; knocked down, what was taken stays taken and the taunt is not said again; the scene played again lays the same sixteen things and
  says the taunt once. The ending selector is not changed (the lamp never selects a title: tested).
- **Fixtures, recorded Godot-side** (`npm run record-chapters -- --only=7.1,...,7.9 --literals=ch7 --head`: the head of ch7.gd holds `_dream_hold`'s card and `ASHES_ERRAND`'s objective, so the range takes the chapter's head; 7.1-7.8's
  skeletons and texts are unchanged, `--check`: 0 files would change): `campaign/{skeleton,text}/7.9.json`, `literals/ch7.json` (the head's entries now numbered by their line in the .gd file). Held to the TS's with named tables
  (`test_ch7_hooks.gd`: `PICKS` for the race, hold and showcase cases, `RENAMED` (the objectives, the edited lines and cards), `ADDED_SAYS` (the taunt), `ADDED_ACTORS`/`ADDED_DRAWS` (the woman), `ADDED_DATA` (`taunted`), a new
  `ADDED_PROPS` (the gate), `STOP_AT` for the two lamp cases (the lamp's card is held now), the race read through `doneWhen` (its `onUpdate` is a lambda now)); `test_errand.gd` (`CHANGED_ON_PURPOSE` 7.9's objective; the walk's
  `treatArcs`). `test_lamp.gd` is new.
- **Pixel captures:** none of the 51 captures shows 7.9 and all 51 hold (`npm run lock -- check`): nothing awaits the owner's OK.
- **Not done / pending:** every human observation: whether the woman in the courtyard is recognised as the lamp's owner, whether EVEN NOW, SIGNOR VILLANO. reads as the pug's presence and the demand as his toll, whether the lamp laid
  on the pile reads as what declaring does, whether the sacks' card is read before the first runner. By the autopilot's clock (Supervillained 90, no hold): walking 160.3 s to 164.7 unarmed, 171.1 to 170.7 armed (the ash walk 121.5 to 126.8
  and 132.2 to 129.6), reading 11.4 s to 8.6, 417 words to 201; in the whole-run playtests level 7's action time is 411 s as before (both policies), 7.9's walking 174 s from 175, the game 35.7 min from 35.8 (first) and 36.0 from 36.2
  (random). The playtests and saves are recorded again (docs/baselines/README.md, History); no pixel capture differs.

## The homecoming: scenes 8.1 to 8.4 (SV-Bowl prompt 12, 2026-12-21; the owner's kit, not yet seen)

- **What changed on purpose** (godot/src/content/campaign/chapters/ch8.gd; docs/STORY.md rows 8.1-8.4): the kit's dialogue and staging for the return, with the editorial handoff (`FINAL-VOICE.md`) applied where it keeps the
  story checks. **8.1**: the roll call of places (THE LAST OF THE DREAM) and the strays' voice line are cut, his protest kept; the first card's flash stays with the glitch (`S.flash()`), and the two shattering cards are one loss,
  THROUGH HIS PAWS / HE CAN ONLY KEEP WHAT HE CAN TELL. (FINAL-VOICE: no change to the sheet), the second card's flash kept at the change of stage; GET THE DREAM SCRAPS BEFORE THE STRAYS., FOLLOW THE KNOCKING AND THE SCENT OF YOUR
  BED., THE STUDY / THE FLOOR HOLDS STILL.; the scraps (16 of 24), the horn, the scramble, the knock, the scent and Jerusalem as they were. **8.2**: the bed's card and the door's caption cut; CLARI WENT HOME AND WROTE IT DOWN. HIS WAY.;
  WHEN JACK TOOK HER, WHO MADE THEM LISTEN? (7.8's WHO MADE THEM LISTEN asked back); the enforced oath keeps his words, I SAID THAT. IN THE LULL. IN MY OWN WORDS. and I HEARD YOU. YOU BARK IN YOUR SLEEP. (FINAL-VOICE: the original's I
  HEARD YOU); **every other oath (no call, or calls lost in the noise) gives Niketas's words back as his: ...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.** (was ...IT WAS HIS DOORWAY. I SAID NOTHING., a lie on the branch with a drowned
  attempt: tested after real drowned attempts in 7.8); I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE. (FINAL-VOICE: nothing physical comes back) and I DECLARED THE LAMP. WHOSE HOUSE IS IT IN NOW?; WHAT GOES UNDER THE DESK FOR
  TOMORROW?; the study, the radiator, the drawings' locks (the bowl always free), +10 Sentiment, `told` and the telling's tiers as they were.
- **8.3, the pair of 1.3** (ADAPTATION): nothing to read before the walk (the door's voice line, the pug's longer demand, Jack's PAAARDON, Watson's OOPS and THE DIRECT PATH card are cut; the card is the objective, NO ARMOUR. AT A
  WALK, TO THE BOWL.: FINAL-VOICE keeps the phrase of 1.2 and 7.3). The lawn is staged as 1.3 left it: the bowl where Watson dragged it (14.6, 2.4), Bagnaskiz over it at the toll's stand turned to it, Jack where he sprang from,
  Watson at its far side. Once the pug is on the view his paw comes down over the bowl and the same four words as the morning's, YOU KNOW THE TOLL., are a popup over him, once; Watson turns to the bowl. The friends fall in, wait when
  he stops or steps back (0.6 s) and go on with him, as before. **No bark, press or standing still moves the pug: he yields only when the demand has been up a second and Zampano walks on within 3.4 tiles of him**: he lifts the paw and
  steps aside to the lane's upper edge, beside the way, Jack steps back to where he stood in 1.3, and 0.8 s later Watson mutters MAN. HE STEPPED ASIDE. over himself (FINAL-VOICE's option: the pug's own retreat stays silent, a
  bystander's MAN says the lane yielded). The approach ends once the pug stands where he stepped to (the way is clear), and the last of the way is the player's: DRINK. LEAVE THE BOWL FOR THE NEXT DOG. (no running in either walk), DRINK
  within 1.6 tiles (and only there) slides the bowl back to the rim (13.5, 3.5) with the drink, once: Resistance, Supervillained +25 and `lawnHeld` once; its popup no longer says PUSHES (only the ball uses PUSH). THE LANE STAYS OPEN.
  is cut; the glitch, the flash, the title with its upper line and THERE WAS A BOWL, AND ANY DOG COULD REACH IT. as they were. The scene is the same with or without the paw offered in 1.3; the approach walk lays no Treats.
- **8.4**: the arrival card, the briefing's voice line, the gate's card, the pose's caption, her first line, THERE WAS A CITY..., the rolling caption and IT WAS QUITE A PUSH... are cut; BARK TWICE / ROUND BUTTON, DOUBLE TAP OVER
  BUTTONS, OR B. DRIVE OFF A STRAY.; MMF. NO SWORD. JUST ME. over him as the walk starts; EAT TREATS. BARK OFF STRAYS AND CATS.; THEY WERE SHOUTING. WE WENT ON. AT A WALK. on `vanguard` (FINAL-VOICE: the shouters before WHO HEARD
  THEM?); AND THE LADIES ON THE WALLS... THEY THOUGHT I LOOKED LIKE AN ANGEL. (FINAL-VOICE: the original); PUSH THE BALL THROUGH THE BARS. (the pose away from it, the push beside it, as before); I STAYED.; the statistic on `ranOff`;
  on `bulliesRouted` UGH. THE BARKER. and IT'S HIM AGAIN! are popups over Gomona and Menomale as they come and run (Gomona now comes in beside the bowl, not on it), then THEY HAVEN'T BEEN NEAR MY GATE SINCE THIS MORNING. I WAS BORED.
  IT WAS NICE.; AND WHO TOLD YOU THEY SAID THAT? **The bowl is on the reloaded lawn** at the rim where 8.3 left it (`Ch8.stage_bowl`: the bowl prop the stage has, else the same prop placed there; a prop, no reward, nothing to
  press). **The next dog drinks before CUT**: no answer and no caption; he opens his mouth, the view moves (the world's `camera_target`, a point between the rim and her gate) to take in the bowl, him and Santina on the narrowest
  upright view and sideways, and **Sbrimbrulon walks up to the bowl and drinks with 1.3's sip (STAND past the rim, turned up to it, the paw-down `eat` clip, the drink)** while she waits, before CUT (moves and waits a tap cannot
  skip). The TS sent the crowd's dog (`crowdC`) at the bowl under a voice line; `crowdC` has no `eat` clip, so its sip could not be seen, and no art is made by code: Sbrimbrulon, 1.3's drinker, is the cast's dog whose drink is drawn
  (**the owner may prefer another dog with an `eat` clip, or a delivered drink for `crowdC`**). `ballReturned`, `courtesy84: unanswered` and the stored question without its AND as they were.
- **8.4's long way round** (Extend, ADAPTATION): twelve of its 34 treats are laid on two forks of the north half (`Ch8.LONG_WAY_FORKS`), each a faster line past a stray and a safer turn round him, three treats a track (east: the lane
  under the gardens past the hound there, or the top road behind them; west: the lane past the hound in it, or the yard below it); the other 22 are scattered by the errand's seed as all 34 were; 27 to eat, the strays, the cats, the
  hearts and bark only as before; no forage besides (the errand's own `forage: false`). A first layout with its second fork in the south-east yard cut the autopilot's walk by 14 s and was not kept; the kept one walks 126 s as the
  scatter does on this tree.
- **Fixtures, recorded Godot-side** (`npm run record-chapters -- --only=8.1,8.2,8.3,8.4 --literals=ch8`; ch8.gd's head unchanged): `campaign/{skeleton,text}/8.1-8.4.json`, `literals/ch8.json`. The TS dump's records of 8.2, as they were,
  are kept under `tests/samples/campaign/ts/` for `test_chapter_scripts.gd`'s proof of the recorder (as 1.1's since prompt 02). Held to the TS's with named tables (`test_ch8_hooks.gd`: `PICKS`, `RENAMED`, `ADDED_PROPS` (the bowl
  at the gate), `STOP_AT` (8.4's told, untold and other-values cases, where the bullies' lines and the last dog moved), `RETIRED` (8.3's two cases and 8.4's way: the staging and the forks)); `test_errand.gd` (`CHANGED_ON_PURPOSE`
  8.1's objective, 8.4's objective and treats); `test_oath.gd` (8.2's words; 8.2 after drowned attempts). `test_homecoming.gd` is new.
- **Pixel captures:** `story-8.1` differs by design (8.1's objective is shorter; the capture's draws 232 -> 208): not recorded with this change, it waits for the owner's OK. The other 50 hold. **Recorded on the owner's OK** in a commit of its own (baselines only: `docs/baselines/story-8.1.png`, `captures.json`).
- **Not done / pending:** every human observation (whether the paw over the displaced bowl and YOU KNOW THE TOLL. read as the morning's, whether the friends' wait and the pug's step aside read muted, whether the next dog's drink is
  seen behind the unanswered question on a phone held upright and sideways). By the autopilot's split (seed 1, "first", steps at 60/s; before -> after): 8.1 walk 94.6 -> 97.4 s, reading 3.4 -> 1.9 s, 112 -> 40 words; 8.2 walk
  4.9 s as before, reading 7.2 -> 6.2 s, 158 -> 114 words (159 -> 112 on Niketas's branch); 8.3 walk 2.7 -> 3.6 s, reading 5.0 -> 1.0 s, 68 -> 11 words; 8.4 walk 114.0 -> 122.0 s, reading 10.8 -> 5.4 s, 291 -> 101 words, the
  watched beats (the bullies' passage and the drink) 3.4 -> 10.3 s. In the whole-run playtests level 8's action time is 222 s against 215 (first) and 226 s against 217 (random); the game 35.7 and 36.0 min as before. The shared entry
  cards (`happens`) of 8.1-8.4 are the TS's (prompt 13): 8.3's still lists the gang's three tricks, 8.4's the whole errand and the gate.

## The framing: the entry cards, the level openings, the Professor and both endings (SV-Bowl prompt 13, 2026-12-21; the owner's kit, not yet seen)

- **What changed on purpose** (the kit's `FRAMING.md` with `FINAL-VOICE.md`'s FRAMING rows; docs/STORY.md, "The reading between scenes" and "Endings"): every scene's entry card (`happens`) is its scene
  sheet's entry cue, one short line (1.0's since prompt 02; the other 36 were the TS's previews of the whole scene, 2,478 words in all, now 261: 8.3's no longer lists the gang's tricks, 8.4's no longer previews the gate, 7.8's no
  longer contradicts a drowned call, 7.4-7.9's no longer tell their scenes). **A level entered fresh at its first scene shows one card**: LEVEL N, the level's title and its opening line over the scene's id, title and cue, on the
  level card's ground (`StoryCards.sub_level_card(..., with_chapter)`, `StoryFlow._show_sub`); the TS showed the level's card, a glitch, then the scene's card (7 cards, 7 taps and 7 glitches fewer in a whole run). The same flag
  as before decides it: NEW GAME, CONTINUE at a level's first scene, the end of the previous level and the level's screen for a first scene not yet played; a level resumed in the middle, a migrated save's next scene, a replay
  and a direct entry (`?story=`) show no opening. 1.0's park page, the briefing, the replay note, the save before the logo, the logo, the Professor's portrait, the ending's place and the menu are as they were; the migration
  notices are untouched.
- **The openings** (`ch.intro`, levels 2-8; level 1's is never shown, its first scene being the park's page, and stays the TS's): FRAMING's lines; level 7's is CONSTANTINOPLE, JUNE 1203. (FINAL-VOICE: 7.1 shows the city looking
  back); **level 2's is THE FOURTH CRUSADE. DREAMING, ZAMPANO TAKES CLARI'S PLACE.** where the kit has ...IN HIS DREAM ZAMPANO TAKES...: that is 61 characters, and a card text past 60 is a sideways card's body, which would put
  the scene's id and cue in the left column under the level's title, out of reading order (the kit's own note: shortened text can change columns in landscape).
- **The Professor's eight asides** are FRAMING's one observations (264 words in all, now 80), the portrait and his name as before (an `after` attribution would still show).
- **The endings**: THE KNIGHT ZAMPANO SPOKE WHEN THE STREET FELL QUIET. TOMORROW HE CAN DO IT AGAIN.; THE WITNESS NIKETAS SPOKE. UNDER THE DESK, ZAMPANO GAVE HIM BACK HIS WORDS. (`StoryCards.ENDING_BODY`; the TS's
  paragraphs, 69 and 56 words, explained the lawn and called the witness silent, which a drowned call makes untrue). The notes are FRAMING's meter copy, one Grace line and one Standing line (`Endings.NOTES`; the thresholds 40/70
  and 35/60 stay `Config.STORY`'s; the TS's FOND note explained the drink). The title follows the 7.8 oath alone, the internal `alpha` kept; the counts, the meters, THE END and the menu as before; every ending fits on one page on
  every view, upright and sideways, its notes, counts and meters together above TAP TO CONTINUE (the TS's went on over two pages on most phones).
- **Fixtures, recorded Godot-side**: `npm run record-chapters -- --meta=<the level's ids> --literals=chN --head --chapter=N` for each level (`campaign/chapters.json`: the 36 `happens`, the seven openings and the eight asides;
  `literals/ch1-8.json`: the changed strings, and the heads' entries numbered by their .gd line as the recorder does). The recorder's new `--chapter=<n>` writes a level's `intro` and `professor` in place. The TS's chapters
  (`story_chapters/chapters.json`) and card layouts stay as recorded: `test_summary.gd` lists the deliberate differences (`DELIBERATE_HAPPENS` (37), `DELIBERATE_INTRO`, `DELIBERATE_PROFESSOR`); the card and meter fixtures are
  held to the TS's endings' copy (`StoryChaptersFixture.TS_ENDING_BODY`, `TS_NOTES`, passed to `ending_card` and `ending_notes`), the 7.7/7.9 and endings' page tests to the TS's chapters; `test_errand.gd`'s five toll scenes (2.2, 3.2, 5.2, 6.1, 7.9) no longer need BAGNASKIZ on their card (it was the TS's preview; the toll stays conditional and is met in
  play), only the short cue and the source's ADAPTATION. New: `test_framing.gd`; in
  `test_story_flow.gd` the entry tests read the one card, every level's fresh and mid-level entry on the game's chapters, and the end after the real 8.4 (the drink, CUT, the logo over the frozen gate with the dog at the rim,
  the Professor, the ending by the oath, the menu). New screenshot scenarios `story-entry` and `story-entry-landscape`.
- **Pixel captures:** `story-professor` (level 1's aside) differs by design: not recorded with this change, it waits for the owner's OK. **Recorded on the owner's OK** in a commit of its own (baselines only: `docs/baselines/story-professor.png`, `captures.json`). **Not done / pending:** every human observation (whether the cues and the one-line
  openings orient a new player without the old previews, whether the short endings land after the last drink, and the reading time a person saves: about 2,600 fewer words of forced reading between scenes; the autopilot never
  read these cards, so its action time and the playtests do not move).

## The verification: the whole story checked, four pictures repaired (SV-Bowl prompt 14, 2026-12-21; the owner's kit, not yet seen)

- **What was done**: every scene from 1.0 to 8.4 filmed on the autopilot, upright and sideways, against `BOWL.md`'s checkpoints and `STORY.md`'s direct paths, the five conditional tolls (2.2, 3.2, 5.2, 6.1, 7.9) staged where the
  autopilot does not meet them, both endings, and the base (`63faa6f`) measured on the same runner, seed and skill on four routes (first, last, random, silent). What a bot shows is that a cue is on the screen; **whether a person
  understands it, reads it in time and plays as long as before is pending** (docs/BACKLOG.md).
- **1.3 and 8.4, the sip shows the bowl**: Sbrimbrulòn stood below the bowl, his back over it for as long as he drank, so the picture the whole story returns to was two dogs and no bowl. He now drinks beside it, level with it and
  turned to it (`Ch1.SIP_SIDE`, `SIP_FACE`), the pug a little higher so that he is clear of it; the last dog of 8.4 drinks in the same picture. The toll, the lines, the scare and the drag are as they were.
- **8.3, the drink is seen**: the title came over Zampanò's drink and the bowl's return in the same step. He drinks (`DRINK_TIME`), Confusione gives the rim room, the bowl slides back and is seen at the rim for a second
  (`RIM_SEEN`), then the same glitch, flash and title. The effects and the player's press are the same, once.
- **7.8, the street is seen**: the voice says JACK DRAGS A GIRL and the call decides the ending, but Jack, the girl and Zampanò stood behind the houses' blocks and behind four figures three times their height. The places of
  `scripts/city/plan.py`'s `oath` were laid out again (the map, its props and its floor are the same): Jack drags her down the street past Niketas's gate, in front of her, to where Zampanò stands in their way; the household's woman
  up the street, the pilgrim who answers and the Venetian down it, the other pilgrim in the courtyard. Same people, order, speeds, clock, range and lines. `test_oath.gd` measures that the four are seen for the 16 s;
  `test_ch7_hooks.gd` goes on checking the hooks on the TS's places.
- **Two texts that ran off a phone held upright** (both the TS's): the line above a card's title (5.5's SOMEONE HAS ALREADY WRITTEN, under 216 px) and a speaker's name wider than the box (7.5's A WOMAN OF THE HOUSEHOLD) go on over two
  lines. Every other name and card is laid out as before; the fixtures' cases that differ are named in `test_story_ui.gd`.
- **5.3, 5.5 and 7.6 need no line of their own** now that the entry cards no longer preview them: 5.3 opens on the brawl's shouts, THE BRAWL SPILLS INTO YOUR STREET and three orders that differ; 5.5's NOBODY SAILS IN WINTER. is said over
  the sail he carries; 7.6 shows the new emperor's face with A DIFFERENT CROWN, LITTLE KNIGHT.
- **The lines INVENTORY marks BOOK** stay remembered lines said once at their beat: they are what the Wonders Book keeps and what the refrain (THERE WAS A...) is made of.
- **Measured** (autopilot, seed 1, skill 0.7; base -> now; `silent` is the run that never calls at 7.8): words that must be dismissed or read on an entry card, a whole run:
  first 9,068 -> 3,169, last 9,119 -> 3,155, random 9,073 -> 3,172, silent 9,091 -> 3,174 (-65%); the longest run of dialogs with no play between falls in 27 scenes, holds in 9 and grows in none (2.2 14 -> 8, 1.3 9 -> 1,
  8.4 10 -> 6); time in control first 1,951 -> 1,970 s, last 1,971 -> 1,975, random 1,942 -> 1,980, silent 1,965 -> 1,988; whole run at the autopilot's reading speed first 2,186 -> 2,159 s, last 2,207 -> 2,166, random 2,177 -> 2,169, silent 2,200 -> 2,177. By level (first, time in
  control): 1 36 -> 34, 2 257 -> 266, 3 239 -> 252, 4 237 -> 242, 5 291 -> 273 (5.3's walk 159 -> 130 s: "Zara" above), 6 263 -> 265, 7 410 -> 411, 8 219 -> 227.
  A person reads what the autopilot skips: about 5,900 fewer words that must be dismissed, so the whole run is probably shorter for a reader than the reference. QA.md's "at least as long" is **not shown**.
- **Fixtures, recorded Godot-side** (`npm run record-chapters`): `skeleton/{7.8,8.3,8.4}.json`, `literals/{ch1,ch8}.json`. New tests in `test_bowl_pilot.gd`, `test_homecoming.gd`, `test_oath.gd` and `test_story_ui.gd`, each
  mutation-checked. The 51 pixel captures hold; the playtests move in level 8 only and are recorded (docs/baselines/README.md).

## The streets that burn: 7.5's way home (2026-12-22; the owner asked: "Rework 7.5")

- **Why**: leading the woman home took the autopilot 7.4 s on the biggest map of the game, straight along the Mese and round the corner he had learned in 7.4. The fire was a decoration.
- **What it plays like now** (ADAPTATION; no line, card, value or ending moved): the learned street burns as he comes to its mouth, and so does the other short street (x 54-57) when he turns down it, whichever he tries first. She says
  NOT THAT WAY! IT IS BURNING!, the objective becomes THE STREET IS BURNING. FIND ANOTHER WAY.; at the second, THIS ONE TOO! ROUND BY THE WALLS!. Home is the long way round: the next street west, the south street under the walls and up
  the Sphorakion from below, with fires to steer past on one side and then the other. When there is no other way to try, the pointer names each turn (THE NEXT STREET, UNDER THE WALLS, HER STREET, FROM BELOW), 3 s after her words. The
  fire spreads by itself only in the Embolos and east of it (`FIRE_WITHIN`), so the Mese's north half and the way round never close. The far streets to the east lead home too.
- **Rejected**: a street that burns after a delay (the first try): a quick player and the autopilot got through before it and nothing changed.
- **The engine** (nothing changes for a scene that does not ask): a walk's `fire` takes `within` ([x0, y0, x1, y1]: how far it spreads by itself) and `lights` ((ctx, w) -> [[i, j], ...]: the tiles the scene sets alight this step), `WalkState` has
  `objective` (a script's new objective) and `burning` ((i, j) -> bool); a follower's `avoid` ((i, j) -> bool) is a tile it steps round and does not head through. With `lights`, flames throw him back the way he came and not toward
  the walk's start, which could throw him through the burning street.
- **The smoke's clear circle always shows**: the veil goes past the view wherever the circle does. The TS's veil lost its hole whole when the circle crossed the view's left edge or went above or below it: on an upright phone about 200 px wide,
  nobody could see him, the woman or the flames; sideways slivers of it were veiled (docs/BACKLOG.md had it; fixed here because this scene now has to be steered by sight). The recorded geometry (`story_hud/fog`, `overlay`) is still compared, with the veil put back
  to the view's size, and the new veil is tested beside it.
- **Tests**: `test_courtyard.gd` (each street first; the way round; the pointer; the autopilot; a minute of fire leaves a way home; nobody runs through a burning street, she never stands in fire), `test_follow_trail.gd`, `test_story_hud.gd`; each new rule
  mutation-checked. New screenshots: the scenario `fire` (`c7-fire-*`, upright and sideways). Fixtures by `npm run record-chapters`: `skeleton/7.5.json`, `literals/ch7.json`, `chapters.json` (7.5's source).
- **Pending**: whether a person finds the way in the smoke, reads her words in time and likes the longer walk.

## The chests across the palace: 7.5's first walk (2026-12-23; the owner asked: "Spread the chests")

- **Why**: the three chests of ALEXIOS IV'S FIRST PAYMENT lay within steps of each other in the Boukoleon's forecourt: 8 tiles, about 2 s for the autopilot, on a palace nobody walked through.
- **What it plays like now** (ADAPTATION; no line, card, value or ending moved): one chest in the palace's west garden, one out in front of the gate house (the Chalke), in either order; when both are in, the last is set down by the harbour (its place as
  before) and the arrow turns to it. So he goes down the processional way and back, about 20 s for the autopilot, through the garden's Treats (which a bully comes for). The empty chest is now always the last one, by the Doge's galley, where the Doge
  is waiting: before, a player could take it first and hear the apology before the full chest.
- **Where they can lie**: the garden's south half is behind the gate house and the ranges as the camera sees it (a chest there would be hidden), and the planner keeps 2 tiles between a scene's place and a column, a tree or a fountain. The places are
  `spots['chests']` in `scripts/city/plan.py`; map, buildings, props and floor are unchanged.
- **Tests**: `test_courtyard.gd` (the far chest first; the last one set down only then; the apology once, last; the Doge by his galley), `test_city_plan.gd` (more than 6 tiles apart), `test_clear_near.gd` (none hidden; the TS's recorded places go on being
  compared at the TS's three places, `TS_CHESTS`); mutation-checked. New screenshots: the scenario `chests` (`c7-chests-*`, upright and sideways). Fixtures by `npm run record-chapters`: `skeleton/7.5.json`, `text/7.5.json` (the last chest is made in a
  hook now, so its card is no longer in the walk's definition: `test_courtyard.gd` holds it), `literals/ch7.json`.
- **Pending**: whether a person finds the three without help and likes the longer walk.

## The long way out: 7.6 (2026-12-23; the owner asked: "Rework 7.6")

- **Why**: 7.6 was up the carpet and back, about 9 s of walking, and nothing tempted anybody to run, which is what the scene is about. The palace's side rooms were drawn and never used. And running on the way out put him back at the door, which was
  the way out's goal: whoever ran was rewarded.
- **What it plays like now** (ADAPTATION; no line, card or ending moved, no value): in, the Marshal's words and the prince's silence as before. Then two of the four axe-men on the carpet shut it before him, sliding along with him, and one more stands in
  each opening of the hall's side wall. The way is the side door, the library, the garden and the far hall, to the door from its side (the pointer names each). The axe-men of those rooms, one on one side and one on the other, step toward him once he is
  within 3.4 tiles, at 2.1 tiles/s (his walk is 4.4): the way is to go on, round them, and never to stop. The two by the throne come after him when he leaves it, or after 10 s. A hand on him: THE AXES CROSS / BACK TO THE LAST DOORWAY. KEEP WALKING.;
  running: YOU RAN, as before, and back at the last doorway too (on the way in: at the door). Each time he is put back they let him come 15 % nearer before they step, so nobody is held there. The Marshal and the knight walk out in file behind him.
- **New words** (three): THE CARPET IS SHUT. BY THE SIDE DOOR! (a notice), THE AXES CROSS / BACK TO THE LAST DOORWAY. KEEP WALKING. (the card), and the pointer's names (THE SIDE DOOR, THE GARDEN, THE FAR HALL, THE DOOR).
- **Where it is**: `content/campaign/chapters/axe_men.gd` (`AxeMen`: the bars, the posts, the ways, putting back), its places `Ch7.WAY_OUT`, its numbers `STORY.AXE_MEN` (the difficulty's `FOE_SPEED` scales their step). The palace's map, floor and props
  are unchanged. A walk's `pilot` hint may say `walk`: the autopilot may run there and must not.
- **How hard**: measured with made-up players on the three difficulties: who steers round them is out with 0 to 3 stops, who only follows the arrow is stopped at least once, and all of them get out. Every post of the rooms is in plain
  sight (`World.hides_spot`).
- **Tests**: `test_courtyard.gd` (running on both legs, the bars at every place of the carpet and in the three openings, who stays, the posts, the envoys in file, three difficulties, the pilot's way), mutation-checked (15 changes, all caught);
  `test_ch7_hooks.gd`: the TS's cases of 7.6 go on with the eight new men named, "7.6-stick" up to the way out. New screenshots: the scenario `axes` (`c7-axes-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters`
  (`skeleton/7.6.json`, `text/7.6.json`, `literals/ch7.json`).
- **Pending**: whether a person reads that the carpet is shut and the side door is the way, and feels the wish to run.

## Under the banner: 7.2 (2026-12-23; the owner asked: "Rework 7.2")

- **Why**: 7.2 was straight up the left side behind the Doge and straight back down, about 37 s. Nothing happened before the stand, so nothing made him stay by the banner; the shield came as news in the stand itself; the camp on the right, with its
  tents, was drawn and never used.
- **What it plays like now** (ADAPTATION; no line, card or ending moved, no value): on the way up the towers loose at him, volley after volley. Rings lie on the ground and fill (1.1 s; the first one 1.65), one where he stands and one where his way takes
  him, and then the bolts fall there. Within 2 tiles of the banner (a yellow circle) none ever falls: the men round it hold their shields over it. The Doge stands while the bolts are in the air and walks on when they have fallen. The Treats lie beside his
  road, out of the cover: who wants them goes between two volleys. Out there he steps out of the rings or holds the SHIELD up, which the stand then asks of him; hit, he loses one of three hearts (five at SQUIRE) and is thrown back towards the banner; with
  none left he gets up beside it (at SQUIRE where he fell).
- **The way back**: the straight road burns from wall to wall (the Venetians' fire is in the scene's sources; where it burns here is invented), so he leaves the banner's cover and runs, still under the bolts, to the camp's tents on the right, goes down
  among them, where nothing falls, and by the lower road to the landward camp. The pointer names each. Its Treats lie that way.
- **New words** (four): BOLTS! STAY UNDER THE BANNER OR SHIELD UP! and THE ROAD BURNS. RUN FOR THE TENTS! (notices), the second lines of KNOCKED DOWN (UP AGAIN. STAY UNDER THE BANNER. / UP AGAIN. RUN FOR THE TENTS.), and the pointer's names (THE TENTS,
  THE LOWER ROAD).
- **Where it is**: `content/campaign/chapters/volleys.gd` (`Volleys`: when a volley falls, where, whom it hits), its drawing `entities/markers/volley_marks.gd` (the fallen bolts are 5.2's quarrels; no new art), its places `Ch7.LANDING_BOLTS`, `ROAD_BOLTS`,
  `ROAD_FIRE`, `CAMP_WAYS` and `RETURN_ARCS`, its numbers `STORY.VOLLEY` (the difficulty's `FOE_WINDUP` and `HEARTS` as in a fight). A walk's `fire` may be `still` (no card, it never spreads by itself), its `pilot` hint may say `guard`. The field's map, floor
  and props are unchanged.
- **How hard**: measured with made-up players on the three difficulties: close behind the banner nobody is hit; who runs for the Treats and comes back at the rings gathers three times as many and is hit twice at most; who hangs back with the shield down is hit by
  every volley. On the way back who minds the rings or raises the shield is not hit, who only follows the arrow is hit up to twice, and all of them get home.
- **Tests**: `test_pierre.gd` (the cover on three difficulties, the hit, the shield, the step aside, the Doge standing, the hearts, where a volley falls, the road that burns, the tents, the pilot), mutation-checked (17 changes, all caught); `test_summary.gd`
  names the longer source. New screenshots: the scenario `bolts` (`c7-bolts-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters` (`skeleton/7.2.json`, `literals/ch7.json`, 7.2's source in `chapters.json`).
- **Pending**: whether a person reads the yellow circle as the banner's cover and the rings in time, and sees why the way back is by the tents.

## The columns take a step: 2.1 (2026-12-23; the owner asked: "Rework 2.1")

- **Why**: 2.1 is the first scene of the dream, so everyone who finishes level 1 plays it, and it was one winding road with nobody on it, about 17 s of walking. The court on the right of the map, with its columns, houses and tents, was drawn and never used.
- **What it plays like now** (ADAPTATION; no line, card, value or ending moved, and the road is as it was): there are two ways to the gate. The long wall has a gap, three tiles wide, straight ahead of where he comes up from the south, with the road's stones
  leading in. Behind it stand five rows of columns, and past them the gap in the hedge that was always there opens on the plain. The columns keep the dream's rule, the gate's own: as he comes within 3.2 tiles of a row, the whole row takes one step to
  the side (one tile across the screen, 0.45 s, a low thud). The lane he was making for is a column; the column he walks straight at is out of his way. Walking into one throws him back and drops the helmet over his eyes at once; the same column cannot do it
  again until he sees. Nothing is lost by it but the time and the view: no value moves and nobody is sent back.
- **The rows** always leave a way through, in all 32 arrangements; a column never steps onto him (it waits); a row steps again only when he has been 5 tiles away. The statue throws him back too, and never moves. Five of the scene's Treats lie on that way, four of them behind a
  column of the row in front, where the way opens as it steps; the road keeps its twenty.
- **The voices** behind a door (EGYPT FIRST...) are heard once whichever way he goes: from the corridor's house, as before, or from the one among the columns. They wait for the helmet to be up, so that they are not said over a view he does not have.
- **New words** (one): THE COLUMNS TAKE A STEP (a notice, the first time).
- **What was tried first and dropped**: columns that moved while the helmet was down. Measured, it asked nothing of anyone: who walked into every column was as fast as who wove between them, and a careful player never saw one move.
- **Where it is**: `content/campaign/chapters/dream_columns.gd` (`DreamColumns`: when a row steps, what stops him, what throws him back), its places in `ch2.gd` (`GAP_TILES`, `GAP_STONES`, `COLUMN_TILES`, `CLEARED_TILES`, `COURT_HOUSE`, `COURT_ARCS`), its numbers
  `STORY.COLUMNS`. No new art and no new sound (the thud is the galley drum, slowed). **The map file is unchanged**: `set_stage` takes `tiles`, a scene's own tiles over the stage's (the floor design gives way where the ground is another), so the map Tiled shows
  is the one without the gap. A walk's `pilot` hint may name tiles to `avoid`: the autopilot's first choice keeps to the road, its last goes through the columns, a random one takes either.
- **How hard**: measured with made-up players. By the road 16.5 s, by the columns 10 to 14 s, and nobody gets stuck. Who picks a new lane at once is knocked at most once, who is a third of a second late three or four times out of five rows, who walks straight on once or twice.
- **Tests**: `test_vow_and_armour.gd` (the gap and the map file, the free tiles, a row's step and its return, the column that waits, the 32 arrangements, a knock and a graze, both ways to the end, the voices at three screen shapes, the autopilot's two ways),
  mutation-checked (25 changes, all caught). New screenshots: the scenario `columns` (`c2-columns-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters` (`skeleton/2.1.json`, `literals/ch2.json`).
- **Pending**: whether a person sees the gap and takes it for a way, and finds out that the columns step aside.

## Pierre's men: 6.3 (2026-12-23; the owner asked: "Rework 6.3")

- **Why**: 6.3 opened with 12 s straight behind Pierre to the camp of those who want to stay. More than half the host is of their mind, and nobody was there; the shore, the lagoon and the wood on that map were never seen. The leaders knelt before Pierre
  and the dog alone.
- **What it plays like now** (ADAPTATION; no line, card, question, value or ending moved): Pierre takes the long way, 42 tiles for 17, by the shore south of the lagoon and by the wood in the east. At each he stops: three of his men are scattered there. A bark
  beside a man calls him (the one asleep in the wood takes two); he says a word and falls in behind Pierre, so that a line of men grows after him, and when the three are in, one of them says why they want to stay. On the way the last man of the line
  turns back: after the shore toward the prince, after the wood for his hat, and before the camp two at once, one to the town for a cup and one after the sheep he heard. A bark beside him brings him back; who gets where he was going stays there. Pierre waits whenever the dog is
  away, and in the camp for whoever is still out. Those who came stand round the camp, and the leaders kneel in front of them.
- **Nothing is failed by it** and no value moves: a man lost is a man fewer in the camp (6 OF 6 MEN CAME, or fewer).
- **New words**: Pierre's two lines, one line each of a barefoot man and a burgher, seven words in passing, four of men who turn back and four of men called back, four short notices for a man who stays where he went, the count in the camp, and the objectives
  BARK BESIDE PIERRE'S MEN. 1/3, A MAN TURNS BACK. BARK BESIDE HIM., TWO MEN TURN BACK. BARK BESIDE THEM. (docs/STORY.md). The walk's own objective is as it was.
- **Where it is**: `content/campaign/chapters/stragglers.gd` (`Stragglers`: who is called, who follows whom, who turns back, the camp), its places and words `Ch6.PIERRES_WAY` and `Ch6.PIERRES_MEN`, its numbers `STORY.STRAGGLERS` (how fast they walk off goes by the
  difficulty's `FOE_SPEED`). `Helpers.follow_leader` takes three more options: `stays` (the leader stands while it says so), `pilot`, `pointer`. The men are drawings the game already has (four of them no scene used any more); no new art, no new sound; the
  map is unchanged. The bullies do not come for the Treats on this walk (the bark is the scene's own).
- **How hard**: measured with made-up players. The walk takes 28 to 40 s, from 12. At KNIGHT who reacts within two seconds brings all six even at a walk, within two and a half if he runs, and with three he loses two; at CRUSADER a second and a half still brings
  all six and two and a half lose two. Who never looks back arrives with two.
- **Tests**: `test_winter.gd` (the way and every place on open ground, the reach of a bark, the sleeper, the count, Pierre standing, the three turnings, a man lost, the camp, the autopilot, a skipped walk, three difficulties, the words at three screen shapes),
  mutation-checked (29 changes, all caught); `test_ch5_6_hooks.gd` holds the TS's "6.3-follow" up to the walk's first steps; `test_summary.gd` names the longer source. New screenshots: the scenario `stragglers` (`c6-men-*`, upright and sideways).
  Fixtures: `npm run record-config`, `npm run record-chapters` (`skeleton/6.3.json`, `text/6.3.json`, `literals/ch6.json`, 6.3's source in `chapters.json`).
- **Pending**: whether a person reads that the men come at a bark, notices the first one who turns back in time, and enjoys fetching them.

## Three places for the vow: 2.2 (2026-12-23; the owner asked: "Rework 2.2")

- **Why**: 2.2's fair was a long corridor of stalls, then a straight line to the crowd, where he stood in one spot and shouted three times. The jousting ring, a third of the map, was only drawn.
- **What it plays like now** (ADAPTATION; no line of Fulk's, no card, question, value or ending moved, nor anything after the vow): the vow is heard at three places in turn. First the tents west of the stalls (a cook and a woman), then right across the fair to the
  far side of the lists (a knight and a lord), then before Fulk. A yellow ring on the ground is as wide as he is heard (2.6 tiles) and fills blue in the pause; the arrow names the place. The next one is shown the moment a vow is heard, so the race is against Fulk's next
  pause. Missing it costs the wait for the one after; nothing is failed. The last place is the old one: the counts, the clerk and the marshal come there as before.
- **The crowd**: at the first two places both turn to him and one answers THE LITTLE ONE TOO? a second later (over his own shout neither could be read sideways); before Fulk all six pilgrims turn and make room at once, as they did two by two. The four new people are drawings the game
  has; no new art, no new sound; the map is unchanged.
- **New words** (three notices, three names): HEARD. NOW THE JOUST.; HEARD. NOW TO FULK.; NOBODY LISTENS HERE. STAND IN THE YELLOW RING. (for TOO FAR: NOBODY HEARS HIM, which would be untrue beside the pilgrims); THE TENTS, THE JOUST, FULK on the arrow. THE LITTLE ONE TOO? is said three times, from six.
- **Where it is**: `Ch2.VOW_PLACES` (the places and who stands there); `Helpers.lull_walk` takes `places` and `far` (3.3 and 7.8 use neither and play as they did); a walk's `pointer` may give a `reach` and whether it is `open`, drawn by `GoalMarkers.draw_reach`.
- **How hard**: measured with made-up players (24 runs, and 18 on the version before). Who runs shouts in every next pause: 19 to 22 s, from 17 to 21. Who walks misses one in 5 runs of 12: 25 to 32 s, from 25 to 27. All of them cover about 107 tiles, from 66. Hammering the button still
  works, as it did before.
- **What was tried first and dropped**: the first place among the stalls, on the way in. It read well, but the scene came out 5 s shorter than before: it took the standing about away and gave nothing back.
- **Tests**: `test_vow_and_armour.gd` (the pauses, a vow drowned, too far or out of turn, one a pause, the places in turn, who turns and answers, room and sight at each, the ways against Fulk's shortest pause, the ring, the other lull walks), mutation-checked (24 changes, all caught).
  `test_ch2_ch3_hooks.gd` retires the TS's "2.2-vow" (three vows from one spot) by name. New screenshots: the scenario `vow` (`c2-vow-*`, upright and sideways). Fixtures: `npm run record-chapters` (`skeleton/2.2.json`, `literals/ch2.json`).
- **Pending**: whether a person reads the ring as the place to stand in, sees the arrow change after a vow, and thinks of running.

## The line bends round the water: 7.3 (2026-12-24; the owner asked: "Rework 7.3")

- **Why**: Pierre rode straight up the middle of the plain, so all the player did was match his pace. Measured: a made-up player who never steered, only pushed up the plain at the right speed, did as well as one who kept to his place. Half the plain was never used. And the big knights on
  Zampano's right rode in front of him: he was seen through them most of the way.
- **What it plays like now** (ADAPTATION; no card, question, value or ending moved, nor anything up to the hold but the way Flanders rides out and home): from the hold on, two waters lie on the way. The line swings left round the first and right round the second, to the same hillock.
  Keeping level is steering as well as pace: the outside of a bend is longer, the inside shorter. Pierre calls on the bends: at a walk, at full speed, at a walk again, at full speed again (one book says at a walk, another at full speed: the dream rides both), and the halt.
- **His place** is at Pierre's right shoulder, turned with the line, and it is drawn: a yellow ring as wide as he may be ahead or behind, blue while he is level. The arrow (YOUR PLACE) shows only if he loses it from view. Level is measured from there (2 tiles to either side, 1.4 ahead or behind),
  not from Pierre: on Pierre's other side he is out of the line. The nerve fills and drains as it did.
- **Who rides where**: Zampano has the right end of the line, nearest the eye. Flanders's two knights ride behind him and Saint-Pol, the cooks follow on the left, the battalion streams back on the left, the envoys stop clear of him. Once they ride on nobody stands in front of him.
- **New words**: one notice (THE LINE BENDS ROUND THE WATER. KEEP YOUR PLACE.) and the arrow's name. Pierre says AT A WALK! and AT FULL SPEED! once more each. The woman on the walls keeps silent for four or five seconds after those notices and during the halt: her words used to be drawn over them.
- **Where it is**: `Charge.line_x`, `line_way` and `beside` (pure); in `ch7.gd` `RIDE_LINE` (the bends), `RIDE_CALLS`, `RIDE_PLACES`, `RIDE_WATER` and `RIDE_CLEARED` (two bushes and a rock gone from the line's way); `STORY.CHARGE.PLACE`, `PLACE_SIDE` and `LEAD`. The map file is unchanged: the scene lays the
  waters over it (`set_stage`'s `tiles`), so Tiled shows the plain dry. No new art, no new sound.
- **How hard**: measured with made-up players. The ride takes 37.7 s, from 33.9. Who steers to his place loses nothing if he is quick, half his nerve if he sees everything half a second late, nearly all of it at 0.8 s (which used to break the line once: now the second walk lets him catch up), and breaks it twice at 1.1 s.
  Who only pushes straight on breaks it two or three times. Everybody gets there.
- **Tests**: `test_charge.gd` (the line, its way, a place beside it), `test_pierre.gd` (the waters and the open ground, the calls and paces, his place on the straight and on both bends, who breaks the line, the riders' places and nobody in front of him, the hold with the envoys and Flanders, the herd's pull, a line
  broken on a bend), mutation-checked (34 changes, 33 caught; the last, the hold's shortest time, changes nothing in play: the envoys always take longer). `test_ch7_hooks.gd` retires the TS's four recordings of the ride by name and keeps those of the pot; `test_summary.gd` names the longer source. New screenshots:
  the scenario `ride` (`c7-ride-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters` (`skeleton/7.3.json`, `literals/ch7.json`, 7.3's source in `chapters.json`).
- **Pending**: whether a person reads the ring as his place, feels the outside and the inside of a bend, and hears the calls in time.

## The bread seller's street: 7.4 (2026-12-24; the owner asked: "Rework 7.4")

- **Why**: the visit is the one time the city is seen whole, and there was nothing between its four sights and nothing to find. The quarter on the right of the view, with its wide street and a church, was never seen.
- **What it plays like now** (ADAPTATION; the four sights, their texts and values, Niketas's lines and the end of the walk are as they were): as he comes to the top of the Embolos Watson smells bread, once, and a line of Treats goes on up the lane. At the end of it, in front of the little church, an old bread seller asks him to sit.
  A ring lies there: he lets go of the stick inside it, sits down at once, and after 1.4 s she sets a loaf before him. It is a page of the Wonders Book (BREAD NOBODY PAID FOR) and +3 Sentiment, as each of the other sights; he eats it, and Watson has a word. Who goes by loses nothing: the walk counts the four sights only.
- **Why her**: she is the Greek neighbour of 7.5, who stands in the pilgrims' way as they come to burn the mosque. Nobody had met her before that moment. The same face and the same street; 7.5 itself is not touched. And in a dream where everyone pays and the clerk of 2.2 asks whose man you are, one person does not ask.
- **It stays calm**: no foe, no clock, nothing to fail.
- **New words**: two lines of Watson's, one of hers, the page's name and its text; at home (8.2's list) the marvel is HIS OWN BOWL (IT IS ALWAYS FULL).
- **Where it is**: `content/campaign/chapters/bread_seller.gd` (`BreadSeller`), its places and words `Ch7.BREAD`, `BREAD_STALL` (a tile the scene lays over the stage: the map file is unchanged) and `LANE_ARCS`, its numbers `STORY.BREAD`. A walk's pickup may be `extra` (found besides what the walk asks for: not counted). `Zampano.sit_down()`. No new
  art and no new sound.
- **How long**: by the autopilot the detour adds 10 s to a walk of 55 s. Its first choice keeps to the four sights, the others go up the lane.
- **Tests**: `test_courtyard.gd` (the open ground, the lane and its Treats, the same face in 7.5, Watson once, only who sits in the ring and only once, the four sights ending the walk with and without her, the autopilot's choices, the card at three screen shapes), mutation-checked (22 changes, all caught); `test_ch7_hooks.gd`, `test_campaign.gd` and
  `test_summary.gd` name what is added to the TS's. New screenshots: the scenario `bread` (`c7-bread-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters` (`skeleton/7.4.json`, `literals/ch7.json`, 7.4's source in `chapters.json`).
- **Found on the way, not changed**: any card in the middle of a walk turns the round button from the scene's own action (LOOK here) to BARK (docs/BACKLOG.md).
- **Pending**: whether a person follows Watson's hint, understands that sitting is letting go, and knows her again in 7.5.

## The round button keeps the scene's action (2026-12-24; the owner asked for it)

- **Why**: a card or a line in the middle of a walk turned the round button from the scene's own action (LOOK in 3.1, 7.1, 7.4, 7.8, 7.9 and 8.2) to BARK, and there it stayed until the walk ended. A knock-down's card did the same to a fight's SWORD or SHIELD.
  The TypeScript game did it too, and the port kept it (docs/BACKLOG.md had it). A card turns the controls off, and turning them off with no action of their own left BARK as the mode the walk then "kept".
- **What it does now**: the walk goes on with the mode it had before the card: the scene's own action, or whatever he had switched to. Two cards in the same step do not make it forget. A new walk still starts on its own first mode. Space, B, U, I and the gestures always went straight to their action and are
  as they were.
- **Where it is**: `StoryControls` keeps the mode the controls had when they were last on (`_kept_mode`), and `keepMode` gives that back.
- **Tests**: `test_story_controls.gd` (every mode with and without the sword, two cards at once, a fight, the next walk), `test_walk_step.gd` (two things picked up in a LOOK walk, and the button looks after each), mutation-checked; `test_walk_runs.gd` names the one recording of the TS's that had it ("guard": HIDE after each caught card,
  `MODE_KEPT`). The two playtests, their saves and the 51 pixel captures are as they were (`npm run lock -- check`): the autopilot presses the actions themselves, and no capture shows a walk after a card.

## Whole, and in the wrong place: 7.8 (2026-12-24; the owner asked: "rework the walk in 7.8")

- **Why**: the first half of 7.8 was 30 s through the city of 7.4 as it stood in 7.4: the card says CLARI WRITES "NO HARM WAS DONE TO POOR OR RICH." and nothing he then walked past had anything to say to it. The bread seller's street was not even there (her stall is a tile 7.4 lays).
- **What it plays like now** (ADAPTATION; the two sights with their cards and values, both writers' cards, the walk's objective and everything from the page turn on are as they were): things lie in the streets, all of them whole and in the wrong place. They were dropped on the way to the ships, so from the
  landing they lead up the Embolos, across the Mese and on up the bread seller's lane, each in a gap of the line of Treats that leads there in 7.4: two full sacks, a rope, the ships' biscuit, another sack, a bookshelf before a house, a waterskin. At the end of it is her stall, a loaf on the ground, and nobody. The arrow goes on pointing
  at the two sights.
- **Four places to LOOK at**, each with a ring that shows from 7 tiles and is lit while he is in it, which is exactly where LOOK finds it (2.2 tiles; he begins inside the first one): the sack where Watson stood in 7.4, a table in the street before the house at the foot of her lane, the loaf, and a crusader's cloth cross before the Hippodrome's gate. LOOK there has him turn to it and sniff, and one line stands over it for 2.8 s
  (a popup lasts 1.2); LOOK's words come one at a time, the last ones give way to the next. Right beside any other thing he sniffs and says nothing; everywhere else LOOK is MERVEILLE!, Clari's word, as before. A bite or a bark does not swallow the press.
- **It is all optional and gives nothing**: no value, no page of the Book, nothing saved. The walk counts the two sights only.
- **It stays calm**: nobody is in the streets, no foe and no bully for the Treats, no clock. Everything is whole: nothing burned, broken or stained, and nothing says what became of her.
- **The page takes it away**: the loose things are gone when the page turns, so the street of the oath is the bare ground it was. Her stall, the table and the shelf are tiles and stay, more than 23 tiles from it and off every view there.
- **New words** (five): FULL. WATSON SAID: DO NOT TOUCH.; NOT BROKEN. JUST OUTSIDE.; COLD. SHE WOULD NOT LIKE THAT. (he had her bread in 7.4: IT IS STILL HOT) or DROPPED BREAD IS MINE. USUALLY. (he did not); ONE OF OURS. BADLY SEWN. (Aleaume sews them in 5.3).
- **Where it is**: `content/campaign/chapters/lost_things.gd` (`LostThings`), its places and words `Ch7.LOST`, its numbers `STORY.LOST`. A walk may have `rings` (places of the scene's own, drawn without taking the pointer); `Popups.hold_last` keeps the last popup up, and a popup's text taken from the pool again is wrapped for the view it is said in (a line said again on a turned phone kept the other view's width). The map file is unchanged (the tiles are laid over the stage). No new art and no new sound.
- **How far**: measured with made-up players (on the version before the line of Treats). Straight to the two sights 24 s, running 15; up to the stall and on by the quiet street 34 s, running 22. **The stall is off the shortest way**, as it was in 7.4: who only follows the arrow turns off the Embolos at its first cross street and meets the first sack and
  the cross, not the table nor the stall. That is why the line of Treats is laid again. The autopilot: its first choice goes by (31 s, as before), the others stop at all four (35 s).
- **What was tried first and dropped**: a bolt of red silk at the landing (at its real size it looked like a stain on the stones, in a walk that is to show no violence) and a ball in the lane (Santina's, and one step from a missing child). Thought of and not used: a bowl (the lawn's own sign), a silver paten before the Great Church (it would tell
  Niketas's card before the page turns), a banner on a house (7.9 says who took the houses).
- **Tests**: `test_oath.gd` (what lies where, in the open and in plain sight, before a house, nobody about; the rings, drawn and lit; each line where its thing is, for its time, once a press; where LOOK finds a place and where it does not; the sniff without a word; both lines of the bread; the bite and the bark; the two sights ending the walk
  with the same campaign with and without the places; the page turned; the line of Treats and things; the autopilot's choices; the lines at three screen shapes and on a turned phone), mutation-checked (37 changes, all caught). `test_ch7_hooks.gd` goes on with the TS's three cases of 7.8, picked one step later; `test_summary.gd` names the longer source. New
  screenshots: the scenario `streets` (`c7-streets-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters` (`skeleton/7.8.json`, `literals/ch7.json`, 7.8's source in `chapters.json`).
- **Found on the way, not changed**: the card of the sight he comes to second is cut off by the walk's end (docs/BACKLOG.md).
- **Pending**: whether a person goes up the lane, takes the ring as the place to LOOK in, has the time to read a line, and hears Clari's card in what lies there.

## Both sights of 7.8 are told (2026-12-24; the owner's OK: "Show the second card")

- **Why**: whichever of the Great Church and the Hippodrome he came to last paid its +5 Sentiment and its page of the Book, but its card was cut off by the walk's own end, in the same step (the TypeScript game did it too; docs/BACKLOG.md had it).
- **What it does now**: the walk waits for the card, then the page turns, as in 7.1, 7.4 and 7.9 (`Ch4.hold_last_card`). The cards' words, the values, both writers' cards and everything from the page on are as they were.
- **Tests**: `test_oath.gd` (both orders: each card up and staying, then the page; +5 each, once), mutation-checked. Fixture: `npm run record-chapters` (`skeleton/7.8.json`, and the line numbers of `literals/ch7.json`).
- **Pending**: whether the two cards one after the other (the last sight's, then TURN THE PAGE) read as two things and not as one long wait.

## Two crowds that do not look at each other: 7.1 (2026-12-24; the owner asked: "rework the walk in 7.1"; the owner's OK: "Write 7.1 this way")

- **Why**: the first sight of the biggest map of the game happened in one corner of it: 69 tiles in 17 s, about 14 % of the ground. And the card EVERY ROOF IS FULL OF PEOPLE STARING BACK stood over empty roofs.
- **What it plays like now** (ADAPTATION; the three sights' labels, texts and values, any order, the last card heard, Niketas's card and lines, the rowing and the map file are as they were): he starts at the far west end of the Horn's quay and walks the whole edge of the city, one way: the great walls, the
  roofs, and in by the last gate to the domes. Four of our own men stand along the quay, busy, and none of them has looked up. Each has a word as he comes by. LOOK is OOOH. as before, and beside a man it is caught: he turns to the city and says what he sees. The Venetian by the great walls looks up by himself once Zampano has
  seen them, so whoever never presses LOOK sees it happen once. The walls and the roofs of the city are empty until THE CITY OF ROOFS: as its card comes the people of the city come out on them, from the nearest on, look at the ships for a moment, then turn to him, and go on looking wherever he goes, to the end of the walk.
- **They never say a word**: in 7.3 the wind takes what the walls say and in 8.4 nobody heard it. Niketas is one of them, in front by the roofs; nobody names him there: the card after the walk does. He takes no part in the lines that follow (he is not one of the scene's actors, so he makes no gesture).
- **It stays calm**: no foe and no bully for the Treats, no clock, nothing counted, given or saved: the campaign is the same whoever looked up.
- **New words** (eight, all our own men's): I HAVE SEEN ARRAS. / I HAVE SEEN NOTHING.; THIRTY-NINE OARS. FORTY. / FORTY TOWERS. NO. MORE.; SOUP FOR NINE HUNDRED. / WHO COOKS FOR ALL OF THAT?; IS IT FAR NOW? / THAT IS NOT JERUSALEM.
- **Two places moved in `scripts/city/plan.py`** (the owner's OK): the start, (26.5, 63.5) to (90.5, 63.5), and the great walls, (17.5, 62.5) to (55.5, 62.5). The roofs and the domes (marker 4) are where they were; the map, the buildings, the props and the floor are unchanged (`write.py` wrote `plans/city.json` alone). The planner now keeps
  props off the whole quay's way.
- **The arrow** points straight at the nearest sight, and that led into corners: from the start behind the mosque, from the roofs against a warehouse, or in by a gate too early and behind the garden's wall. There it points along the quay or the wall's street instead (`ways`), at places too far to come into view, so that it never goes out.
- **Where it is**: `content/campaign/chapters/lookers.gd` (`Lookers`), `entities/roof_watcher.gd` (`RoofWatcher`: drawing only, as high as the catalogue says the building is), the places and the words `Ch7.LOOKERS` and `LOOK_ARCS`, the numbers `STORY.LOOKERS`. The people are small figures of the supporting cast (the 120 px men are giants on a
  58 px wall) that no scene of ours uses: none has a face of Pierre's men of 6.3; a cat is one of them. On the curved world they go down with their building (`World.render`). No new art and no new sound. A line stands as long as a card of its length (`CARD_READ`), a second man may begin after 1.2 s; upright the words
  stand under a notice that shows, sideways beside the man. The walk does not end over the words of a man who has just looked up (the great walls seen last).
- **How far**: measured with made-up players, upright and sideways the same. Who only follows the arrow, straight and at a walk, never pressing LOOK: 88 tiles in 21.3 s, all four men heard, one seen looking up, 9 s under the people's eyes. Running the shortest way: 12 s, and all four heard too, also by who taps the cards away at once. Who LOOKs beside each
  man and waits for his answer: 33 s. The autopilot: 22.4 s of walking, whether it goes by (its first choice) or has all four look up on its way (the others). Going against the arrow means doubling back along the quay.
- **What was tried first and dropped**: Niketas on the wall keeping level with him and saying aloud what he writes about the dog. It gave the turn at the roofs away from the first step, it let him hear what the walls think of him before 7.3 and 8.4, and it spent I WILL WRITE DOWN (7.8) on a joke. Also the roofs at the west end: held sideways nothing of a roof is in
  view there; where they always were, two low warehouses stand on either side.
- **Tests**: `test_pierre.gd` (the places; the men in the open, in plain sight, each heard once, from where; LOOK caught beside them and only there; one line at a time, not under a notice, beside the man on three sideways screens; the man at the walls; the people, only at the roofs, in order, turning, on their roofs, hidden by nothing, in view below the HUD on
  three screens; the same campaign with and without; the arrow's ways, and the stick held straight along it from six places; the player who only follows it, upright and sideways; who taps the cards away and runs; the autopilot's choices; the Treats), mutation-checked (61 changes, all caught). `test_ch7_hooks.gd` retires the TS's "7.1-look" by name; `test_summary.gd` names the longer source. New screenshots: the scenario `lookers`
  (`c7-look-*`, upright and sideways). Fixtures: `npm run record-config`, `npm run record-chapters -- --only=7.1 --literals=ch7 --head --meta=7.1` (`skeleton/7.1.json`, 7.1's source in `chapters.json`, and `literals/ch7.json`, which now also holds the
  words of 7.2 to 7.5 and 7.8 that stand above the first scene: unchanged, not recorded before).
- **Pixel capture**: `story-7.1` differs by design (he starts elsewhere) and is **not recorded** here; it awaits the owner's OK.
- **Pending**: whether a person sees that LOOK beside a man makes him look up, notices that the walls were empty before the roofs, reads the lines in time, and takes the man in front for the one the card names.

## The fire never closes on him: 7.2 and 7.5 (2026-12-25; the owner's OK)

- **The fault** (in 2.1, not in 2.0; since the fires of 7.5 and 7.2 that the scene lays): the flames threw him back to the last place he had stood clear. If that place burned by then, they threw him onto the fire again, for good: only RESTART
  SCENE or SKIP SCENE got him out. In 7.5, off the way home, in the Embolos: standing still 45 s at (67.5, 49.5) held him in every run that finished (4 of 4), 12 s in 1 of 6. In 7.2, standing on the road's burning rows (y about 21.7 to 22.3) as the stand by the banner
  ends. Found by reading before the APK of 2.1 went out, proved in the engine.
- **The rule now**: he is thrown back the way he came, as before, while that place still leads to the walk's goal without crossing a flame. If it burns, or the fire has shut it in, he is thrown a tile at a time toward the nearest ground that does,
  through the flames if there is no other way; he gets out even if nobody touches the stick. **Never over the flames the scene itself laid** (a walk's `lights` and the tile its fire starts from: they close a street) while there is another way, however near the
  far side is; only shut in by them, as on 7.2's road lit under him, does he cross one. So a fire closes a street to him and never closes on him. After a knock-down the place he came from is forgotten. The corner of a rock's or a column's own tile, where he fits and which never burns, is no place he came from (behind the two rocks of 7.2's road he was held too). A fire no scene lays (no `lights`), and a walk with no goal, are as they were.
- **Dropped on the way**: the nearest way out whichever flames it crossed. Pushing at the Embolos' flames from the Mese as the fire shut him in, he was thrown over them in 10 of 48 runs of 12 s, straight onto the short way home, and the burning streets never came up. With the rule above, none of 64.
- **Where**: `systems/story/fire_way.gd` (`FireWay`, pure: `clear_from`, `next`, `back`), `WalkStep._fire_back`. The ground is searched only as he is burned, and again only once the fire has grown (8 ms here on the city's map).
- **Tests**: `test_fire_way.gd`; 7.5 in `test_courtyard.gd` (a ring of fire round him, all that may burn alight, the stick let go; shut in before the flames that close the street, to the west and to the south), 7.2 in `test_pierre.gd` (four places on the road, the rocks' corners, the
  knock-down), a walk with no goal in `test_walk_step.gd`; mutation-checked (all caught). Besides, random fires in the Embolos, tile by tile: about 660,000 starts, he always got out, never over the scene's flames.
- **Pending**: whether a person thrown through the flames understands that this is the way out.

## Constantinople whole on the card (2026-12-25; the owner asked: "Fix the cut-off Constantinople title")

- **The fault**: upright, level 7's card draws its title at twice the font's size: 14 letters, 224 px. Most phones' views are 200 to 216 px wide, so its first and last letters were cut by the sides (in the TypeScript game too). Sideways a title too long
  for its column has always been drawn smaller.
- **What it does now**: a word of a card that would run off an upright view keeps its size and has its letters set close, by their shapes, 1 px clear of each other: 193 px, whole on every view from 197 px on. On a narrower one (none of the phones checked) it is drawn at the font's own size. No
  other title of the story needs it, and every card and view that did not cut a word is drawn as it was.
- **Tried first**: the font's own size (whole, but as small as the line under it), the cells 1 or 2 px closer (at the glass's edge, or the letters run together).
- **Where**: `PixelText`'s style `snug` and `PixelFont.snug_step`; `StoryCardScene._upright_size`.
- **Tests**: `test_story_card_layout.gd` (every card of the story on every width from 192 to 270 px; the title's own pixels at ten widths: inside the view, in the middle, every letter apart; the phone turned; over pages), `test_pixel_text.gd`, mutation-checked (12 changes,
  all caught). The TS's scene fixture has one made-up line whose word ran off: named there (`SET_CLOSE`).

## The arrow goes by the room he is in: 7.6 (2026-12-26; the owner asked: "Fix the arrow in 7.6")

- **The fault** (since the long way out, 2026-12-23): the arrow showed the way on from the farthest he had come to. Stopped or seen running on the last stretch, he starts again at the far hall's doorway, and there it still said THE DOOR, straight through the hall's
  wall and into the opening an axe-man bars. Made-up players who follow it and steer round the axe-men were stopped 7 more times, or 16 times in 100 s and never got out. Turning back by himself into an earlier room did the same.
- **What it does now**: it shows the way on from the room he is in. He still starts again at the last doorway he came through. In a doorway, a step or two back round one of them, it stays as it is; well back in the room before, it names that room's way again. The same players are now
  stopped 0 to 2 more times and get out. Nothing else of the scene is changed, nor its way for who is not put back.
- **Where**: `AxeMen.pointer`, `Ch7.WAY_OUT` (`left_y`, `hall`).
- **Tests**: `test_courtyard.gd` (put back from the last stretch, both ways, and out by the arrow; every room turned back to; the arrow's line from every place of the side rooms, never through the wall to a barred opening), mutation-checked (11 changes, all caught). Fixture: `npm run
  record-chapters` (`literals/ch7.json`: line numbers only).

## A turned phone's dialogue: 7.5's long name (2026-12-26; the owner asked: "Fix the long name in 7.5")

- **The fault** (since the long name goes on over two lines upright, prompt 14): the room the upright box gives a name stayed on it when the phone was turned on its side. A WOMAN OF THE HOUSEHOLD (7.5) then stood on two lines there too, the second one over the first words of her line. Of all
  the speakers only she has a name that long.
- **What it does now**: sideways a name has one line, as it always had for who started the scene sideways. Upright nothing is changed.
- **Where**: `DialogueBox._redraw_sideways`.
- **Tests**: `test_story_ui.gd`: for every speaker, a box turned while a line and its choices are up, or before they come, is in every part the one laid out there from the start (five ways of turning it); red without the change.

## A resting thumb no longer kills the joystick (2026-12-28; the owner reported: after barking at the band nothing moved him any more, for the whole game)

- **The fault** (Android, since the game is the Godot one): a finger that rests still for about half a second is sent again by Godot 4.8, "pressed", marked `long_press`, with no release between. The game took it for a new finger: the joystick stayed with the first one, which never lifted, and no thumb
  moved him again, in that scene or in any other after it (RESTART and SKIP SCENE included), until the app lost the focus. Frozen by the band's fright (1.0), a player barks with one thumb and rests the other on the joystick, waiting: that is how it came up, but any resting thumb did it. The same event
  switched RUN off again (RUN: TAP ON/OFF) and counted a held finger as a second beat, stroke or drop in the mini-games.
- **What it does now**: the second "pressed" is dropped: the thumb still drives him when it pushes. Besides, a finger that goes down while the game still holds it as down lets go of its old press first, so a release lost for any other reason cannot take the joystick away either.
- **Where**: `SvInput.handle_event`, `PointerDevice.on_pointer_down`. Only Android's layer was seen to send the event: the web's does not, iOS's was not looked at (the change covers it too).
- **Tests**: `test_input.gd` (three: the joystick, a button and the bare screen, a finger down again without its release), and the smoke's `walk` group plays it in the fright, in both editions; all red without the change. The engine's side was read in Godot 4.8's own Android template (its Java and its native code), not on a phone.
- **Pending**: the owner's phone (`docs/PHONE_TESTS.md`, "A resting thumb").

## A thumb put down during a card drives him (2026-12-28; found by the check for other bugs the owner asked for)

- **The fault**: a finger that goes down while the joystick is off (a card, a line, a mini-game's end) stayed a "tap" until it lifted. The left thumb resting on its side while the right one taps the lines away, or put back during a pickup's card, then moved nothing, however far it pushed, until it was
  lifted and put down again: a short twin of the resting thumb's fault above. (A thumb that was on the joystick before the card goes on since "A thumb held through a card or a line drives him again".) The buttons had the gap that entry closed for the joystick: RUN (RUN: HOLD), or a shield held, through a card had to be pressed again.
- **What it does now**: once the controls are back, a finger that went down on the joystick's side meanwhile takes the joystick as soon as it pushes, from the place where it went down. One that only rests takes nothing (upright that side reaches past the middle, where the other thumb taps the lines away): the thumb that pushes has the
  joystick, whichever came first. A finger that never left RUN or the round button holds it again; nothing is triggered twice. In 7.6 a RUN still held after YOU RAN runs again at once, as a full push of the stick does.
- **Not changed**: a finger put down on RUN's or the shield's place while the card is up (they are hidden then) still has to be lifted and pressed again.
- **Where**: `PointerDevice` (`PointerTrack.waits`, `resume_held`, `resume_buttons`), `TouchControls.set_enabled`.
- **Tests**: `test_input.gd`, `test_touch_controls.gd`; and by made-up thumbs in four scenes (1.2, 3.2, 4.2, 5.1): no tile in any direction before, a walk after.

## The web page tells the game what Godot does not (2026-12-28; found by the same check)

- **The faults** (the web builds): "auto-pause on `visibilitychange` and window `blur`" (M3) had been lost with the Godot game, whose web layer passes on neither as the app's. With another window in front, the walk went on by itself, and a key held as it lost the focus stayed down. In a hidden tab the music played on, and the
  walk went on at once on return. And a touch the browser takes away (a system gesture, an alert) reached the game as a finger that lifts: a tap on whatever was under it.
- **What it does now**: the canvas losing the focus pauses, and lets go of every key and finger; the page hidden pauses and silences the music, as the apps do in the background; a cancelled touch picks nothing (that finger alone is let go of).
- **And in the apps**: a phone turned end for end, sideways to the other sideways, moves the camera hole to the other side while the window's size stays, and no event says so: the view stayed laid out for the old side. The apps now look at the safe area twice a second and lay the view out again when it moved. (Android 15 and later, where
  the window reaches under the hole, as read in Godot's Android layer; seen only with a made-up safe area.)
- **Where**: `Game` (`_hear_page`, `follow_insets`, `_notification`).
- **Tests**: `test_game.gd`; `test_input.gd` (the cancelled finger); the lost focus, the hidden page and the cancelled touch in `npm run smoke:greenzone` (Chromium), each red without its own part of the change. That the music stops was heard only by a meter on the page's sound, by hand. **Pending**: a phone's browser, and a phone with a camera hole (`docs/PHONE_TESTS.md`).

## A double tap never answers the question it opened (2026-12-28; found by the same check)

- **The fault** (in the TypeScript game too): a menu listens only 0.25 s after it opens, but kept the taps made before that and read them then. The second tap of a double tap on NEW GAME fell on YES where YES lies under it (some 16:9 phones, 16:10 tablets of 1600 x 2560, some browser windows): the saved story was gone, the question unseen.
  The same on SKIP SCENE in both pauses on most phones. And where a screen gives the one under it back, a double tap on its button changed a setting there: CONTROLS' BACK the DIFFICULTY in OPTIONS, a question's NO the MUSIC in the pause.
- **What it does now**: in the questions, OPTIONS and CONTROLS a tap picks only if its finger went down more than a double tap's time (`INPUT.DOUBLE_TAP_TIME`, 0.32 s) after the menu came, or came back, on top; in the two pauses, after they came back (one just opened takes a tap at once, as before). The keys are as they were (NO is the row selected). In the Wonders Book, CLOSE, which stands where BAND > was, closes nothing
  for the length of a double tap after the page turns (`DOUBLE_TAP_TIME` + `TAP_MAX_TIME`, 0.62 s).
- **Not changed**: the title, LEVELS, a level's scenes, COUCH, GLOSSARY, Level End, Game Over and the goodbye card: nothing is lost there.
- **Where**: `Overlay.TapGuard`, `Overlay.menu_listens`, `BookScene`.
- **Tests**: `test_screens.gd`, `test_walk_flow_lifecycle.gd` (real touches: NEW GAME on three views, the walk's pause, CONTROLS over OPTIONS, up to a double tap's limit), `test_story_flow.gd` (the story's pause), `test_book_scene.gd` (`DOUBLE_TAPPED`: the one step of the TS's recorded runs that was this double tap).

## Three small wrongs of the story's screens (2026-12-28; found by the same check)

- **2.3 skipped early kept the sword and the shield from him for the whole story**: SKIP SCENE keeps only what was done, 2.3's script gives the arms half way, and a replay never gives them: BARK alone in every later fight, SHIELD UP. in 7.2 with no shield, and only NEW GAME to mend it. Now the arms are his once 2.3 is done, however it was
  (`CampaignRules.is_armed`): saves already so are mended, and nothing is written in them. (COUCH still says MAIL there: it lists what was found.)
- **A replay of 1.0 showed a coin total that was never saved**: Level End now shows the run's coins alone, as in the test edition, and RETRY does not speak of coins (`Flow.saved_coins`).
- **The title on a 16:10 tablet on its side** (a 320 x 198 view) had OPTIONS, GLOSSARY and QUIT in a second column, half off the glass: its six rows are in one column, with INSERT BRAIN and LIFE FOR SPEED under them (the 2 px it lacked come from the bottom margin: `TitleScene._layout_sideways`). Only views 198 and 199 px high with the lettering across the top move.
- **Tests**: `test_campaign.gd`, `test_vow_and_armour.gd`, `test_walk_flow_lifecycle.gd`, `test_title_scene.gd` (`LOWEST`: what moved from the TS's two frames).

## The last card is heard in 2.3, 3.1 and 8.2 too (2026-12-28; found by the same check)

- **The fault**: the card of the pickup that ends a walk is cut off by the walk's own end, in the update that starts it. Whichever came last was never seen: one of 2.3's three arms, one of 3.1's three ships, one of the four things of 8.2's study. Levels 4 to 7 had been mended scene by scene; these three walks were left.
- **What it does now**: every card shows, in any order (`Ch4.hold_last_card`, as in the other levels). Each of the three scenes is one card longer. No word, number or effect changes.
- **Tests**: `test_vow_and_armour.gd`, `test_venice_debt.gd`, `test_homecoming.gd` (each thing last). Recorded again: `npm run record-chapters` (`skeleton/2.3.json`, `skeleton/3.1.json`; `literals/ch2.json`, `ch3.json` and `ch8.json`, line numbers only); `test_ch8_hooks.gd` names the walk's new note (`ADDED_DATA`); the
  playtests and their saves (`docs/baselines/README.md`).

## The arrow back to who leads (2026-12-28; the owner asked: "add the arrow for follow scenes like in 6.3")

- **Why**: in 1.2, 2.3, 3.1, 3.4, 5.2 and 7.2 he follows someone who waits when he is left 3.2 tiles behind, for as long as it takes; once out of sight nothing said where he stood (in 3.1 the quay runs 60 tiles the other way). 6.3 has its arrow, PIERRE WAITS, since it was reworked.
- **What it does now**: when the leader has stood waiting for 1.3 s (a line of his is over by then) and cannot be seen, he is pointed at. Off the view, by the walks' yellow arrow at its edge with his name beside it; where a house or a tree stands before him, by his name alone, above his head (in 3.1 the houses hide more than half of Pierre
  on a good tenth of his way, and all of him by San Marco). It stays 1.2 s at least, to be read, and else goes as the dog is back within 3.2 tiles. While a third of him or more is in the view with nothing before him nothing is drawn: the difference from 6.3, which names Pierre wherever he stands and is left as it was. Who waits, when and
  how far is unchanged, and the autopilot does not read it.
- **New words**: YOUR FATHER WAITS (1.2), PIERRE WAITS (2.3, 3.1; 6.3's), THE SELLER WAITS (3.4), THE CLOTH WAITS (5.2), THE DOGE WAITS (7.2). 5.2's [A BOLT OF RED CLOTH] is no longer said while the porter waits: the two stood in the same place at the view's edge.
- **Held sideways, every walk's pointer**: a name lifted off the thumb buttons could lie over its own arrow (a name of two lines, whole); it goes beside the arrow now (`GoalPointer.caption_centre`). Upright nothing of it changes.
- **Tried first**: his name over him in plain sight too, as in 6.3: it covered the Professor's coat and the dogs' faces and stood under [A BOLT OF RED CLOTH]. His feet in the view as the sign that he is seen: held sideways a tall man stands in the view to the knee, and the arrow pointed past him.
- **Known**: "stands before him" goes by the houses' boxes (`World.hides_spot`), so beside a roof he may be named while he still shows; that is why the name is above him. Where the arrow stood on the edge, 3.1's bell under it and the GLOBE look: mended the same day, the next entry.
- **Where**: `Helpers.follow_leader`'s option `waits`, `_waiting_pointer`, `_leader_in_sight`, `GoalPointer.share_in_play`, `STORY.LEAD.{NAMED_AFTER,NAMED_FOR,IN_SIGHT}`, a pointer's `top` in `WalkStep`.
- **Tests**: `test_follow_leader.gd` (the moment, the time to read it, off the view, in plain sight from nine sides upright and sideways, behind a house and above his head, a man before him, looked at once, 5.2's two texts, a scene's own pointer first, every follow walk of the chapters names its leader, every name fits), `test_goal_pointer.gd`, mutation-checked (20 changes, all
  caught). Named beside the TS's fixtures: the names lifted over their arrow (`test_goal_pointer.gd`, `test_walk_markers.gd`: `BESIDE`). New screenshots: the scenario `follow` (`c*-follow*`, upright and sideways). Recorded again: `npm run record-config`, `npm run record-chapters` (`skeleton/{1.2,2.3,3.1,3.4,5.2,7.2}.json`, `literals/ch{1,2,3,5,7}.json`).

## The arrow stands where he would come in, and two smaller wrongs of it (2026-12-28; the owner asked: "fix the three small arrow issues in the backlog")

- **Its place on the edge** (every walk's arrow; in the TypeScript game too): it stood where the target's direction from the middle of the view, times the view's size, fell: right in direction, but up to 96 px over or under someone just off the side (3.1's Pierre: 64 px). It now stands at the place
  of its edge nearest to the target, level with who is off a side, under who is off the top, and points at them from there (`GoalPointer.goal_pointer`). Its edge is the same, above the thumb buttons and inside the visor's slit, but for its top held upright: under the HUD's lowest line, as it was sideways already
  (a fight's HEALTH bar reaches y 95 with a long objective, and a name level with a foe beside it lay under the bar). What counts as seen is unchanged.
- **3.1's bell**: its CLONG. could be up under the arrow to Pierre or under PIERRE WAITS. It is taken away there now (`Ch3._clear_of_pointer`); the bell keeps its time and its sound, and says CLONG. as ever everywhere else. One is up at a time: the stroke at the tower's first sight takes the last one's words away.
- **OPTIONS > WORLD, GLOBE (and CURVED)**: the dome's drop grows with the square of the distance, sideways too, so someone twenty tiles up a street to the right was looked for below the middle of the view: the arrow stood low and pointed down. The pointer now takes the drop at the view's side, where he
  would come in (`SvCurve.CurvedGround.drop_near`). A target between the sides is where it was.
- **Tried first**: the place where the line from the middle to the target crosses the edge: right in direction too, but his name lay over the dog for half of the places spread evenly round him, upright (28 % before, 23 % now). The bell silent of words for as long as Pierre is pointed at: they were clear of each other
  most of that time, and the tower's first CLONG. was lost.
- **Known**: a goal nearly level with the dog has its arrow, and so its name, nearly level with him: upright a long name crosses him a little more often on the way (THE IVY GATE, THE FIRST GROUP; about 5 s more in a whole campaign played by the autopilot, 16 s in all). On a small phone held sideways (a 430 x 200
  view) a name of two lines lies over his legs a little more often, when who waits is just under the view.
- **Where the TS's fixtures no longer hold**: the arrow's place and angle (`test_goal_pointer.gd` checks each of their targets by the rule itself, and still what is seen against the TS). The drawings (`test_walk_markers.gd`) and the recorded walks (`test_walk_runs.gd`) run with an arrow at the TS's own places (`godot/tests/ts_arrow.gd`), so every field of them is still compared.
- **Tests**: `test_goal_pointer.gd`, `test_walk_markers.gd`, `test_curve.gd`, `test_follow_leader.gd` (the three looks of the world), `test_venice_debt.gd` (the bell, on three screen shapes), `test_kept_popups.gd`; mutation-checked. The `follow` screenshots are taken again; so are the nine baselines that show an arrow (docs/baselines/README.md). Both playtests and their saves are the same.

## A walk and the words it opens (2026-12-29)

Based on _bowl-and-character_ at 28a7b7d. The story still has 37 scenes, including the park,
and the same two endings. No scene number, save key, version, meter threshold or store quota changed.

- **Who finishes a walk.** The runner used to read “done” from a walk after the walk had replaced
  itself with a pickup card. It then closed the new card. Chapter 4 supplied a workaround that
  other chapters had to install on top of their own pickup hooks. StoryRunner now takes
  interruptions together at the end of one update, shows them in collection order and resumes
  the walk once. Resuming checks the actual goal again, including after a checkpoint reset.
  WalkStep retires its own HUD instruction at the end. Venice no longer needs ten extra steps
  to remove it. In portrait, speech clears the visible notices above it.
- **What the player can do.** A catch takes precedence over a simultaneous running fault. A button
  and a key that trigger the same action on one tick count once. The pointer leads to outstanding
  required pickups before the exit, or a remaining enemy after the quota. Optional discoveries
  neither inflate the target nor count as spare supplies for a toll. Only an eligible store can
  be taken, even if it shares a tile. Errands validate their placement before adding actors.
- **What the player sees.** The first visit to the bowl permits a retreat without a distant scare.
  The hedge gap is the first visible way out. After the dream, the toll caption leaves the paw
  visible and the final dog can drink without a stale PUSH instruction. Both visits read the
  same positions and words from Home. In Champagne the pilgrims stand clear of the last ring,
  turn to the little knight, then part for the counts. Their last answer follows his shout.
  The listening ring in Venice matches the distance at which the council can be heard.
  At Zara the ladder demands three still seconds within 1.4 tiles and the account board requires
  CHALK. Leaving the six-tile defence area at the landing pauses the banner hold. Routing every
  attacker still ends the defence.
- **What he remembers.** The clerk, Marshal and prince exchanges make the chain of obligations
  clearer. A heard shout takes precedence over Niketas even at the last opportunity. An unheard
  attempt leaves the words to Niketas. The street, Book and retelling share the two lines in
  Endings. The hidden lamp changes what Aleaume says even when most sacks reach the pile.
  The [scene guide](docs/STORY.md) describes the choices, exact rewards and sources.
- **What continues.** The title, chapter flow and COUCH use the same search for the first unfinished
  scene. A gap in a migrated save blocks jumping to a later chapter. When the next unplayed scene
  is in the middle of a chapter there is no second introduction. COUCH shows the same equipment
  that combat offers even when 2.3 was skipped.
- **Evidence.** The campaign fixture recorder regenerated the affected skeletons, text and chapter
  literals. The original port fixtures are preserved. The new bowl screenshot group checks the
  before and after poses. The [phone checklist](docs/PHONE_TESTS.md) separates player observation
  from automated results.

## Windows verification of the same campaign (2026-12-29)

On the unmodified Godot 4.8 Windows build, the number-formatting fixtures exposed rounding of
0.995 and loss of low digits in large integers. JsMath uses an exact decimal scale for the common
case and falls back to the existing binary-to-decimal conversion at rounding boundaries. Large
angles and the tiny sine near the end of a half turn use the tangent half-angle identity. The
original number, pad animation and sound fixtures remain in use.

Single-item circles now consist of one centred Treat. The previous formula divided by the
residual of sin(PI), placing the item outside the map. The authored multi-item groups retain their
spacing. The projection tests list the measured Windows boundary cases alongside the Linux cases
and still check the angular error for each difference. Windows tools tests use the Python executable,
compare command output across newline conventions and check ZIP extraction against directory junctions.
