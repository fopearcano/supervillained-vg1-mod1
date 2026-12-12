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
DISPLAY.MIN_WIDTH is not a floor; `fitLine`, tested over every width); PLAY → the briefing → the walk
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
  | The rhythm game's window | ×1.4 (Superseded 2026-12-12: ×1.36, so mashing loses at SQUIRE too) | ×0.7 |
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
  | city | 24x24 → 34x36 | the old wall becomes an inner wall with gates; an east forum, a south quarter, the sea wall and quays | moved to the sea gate |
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
  him covered, and 0.5% on average. `clearNear` keeps a place when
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
what the review found. What is left for the owner to decide is at the end of this entry, and in
`docs/BACKLOG.md` ("Mini-games: the owner's calls").

- **The frame** (`story/minigames/miniGame.ts`, `MiniGameStep`; `tests/minigameFrame.test.ts`).
  What every game now gets from `mini()`:
  - **Presses where the finger goes down.** `Input.consumePresses()` gives where fingers went
    down, in the step they went down, and drops the taps those fingers make when they lift. The
    games read it for their beats, strokes, pulls, climbs, drops and hauls, so a touch is no
    longer judged later than a key. Menus, the dialogue and the word games still pick on the lift
    (`consumeTaps`). A press is a finger on no button, stick or gesture zone: MENU never reaches
    a game. An automation tap (`pushTap`: the autopilot, the scripts) is a press and a tap.
  - **The end held on the board.** On a result the step applies the won or lost effects at once
    (their notices show), plays `star` or `empty`, and holds the board `STORY.MINI.OUTRO` (1.5 s)
    with the game's line on a `ResultBanner` (`ui/minigames/resultBanner.ts`: a plate across the
    board's middle, under the HUD's band sideways, bordered green when won and orange when lost).
    A game may place the plate itself (`MiniGame.bannerTop`, asked again when the screen turns):
    the rumour's stands under its paper, so it does not hide the whole offer, and goes back across
    the middle only where there is no room under the paper. Nothing plays meanwhile: no update,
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
    - **Its limit, said plainly**: at SQUIRE a hand tapping steadily at about three quarters of the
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
    1.4 the three-quarter-beat mash above wins about twice as often). KNIGHT and CRUSADER keep their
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
    third). The parade's miss line is RIGHTED BY A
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
    and their helpers in `ui/minigames/sideways.ts`). A climb lifts him a whole rung in one step,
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
    under him, down to none: a partial fix, with no layout of its own for a tablet.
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
    towns no longer peek in at the left edge. The image itself is unchanged.
  - **Zampanò plays his idle**, and turns NW or NE toward the rope he hauled for `HAUL_LEAN`
    0.25 s, from his own eight directions. Whoever is played stands at the ropes (`ctx.costume`).
    With `?as=bagnaskiz` that is `bagnaskizEmperor`, the sprite Mourtzouphlos is drawn with: two
    emperors (left to the owner, below).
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
    after it says what he wrote).
  - **One base for both games** (`WordGame`), keeping the names the scripts read: `buttons`,
    `picker.cursor`, `picks`, `placed`. The rumour's order is shuffled in `start()` from the
    game's own seeded numbers (it was five draws of `Math.random` in the constructor).
  - **The autopilot names the debt under `--choice last`** (the second word stepped once, to OUR
    DEBT TO VENICE), so a playtest can reach the 'named' letter; `first` and `random` still plead
    necessity. Its timings are `STORY.PILOT.LETTER_EVERY`, `RUMOUR_READ` and `RUMOUR_RIGHT` with
    their skill parts (values unchanged).
- **Owner calls** (open, not implemented; what each game does today is in `docs/BACKLOG.md`,
  "Mini-games: the owner's calls"; the ids are the survey's):
  - Which games can be lost, and whether a lost game offers a retry (MG-07).
  - Whether 5.2's ladders (16 rungs, about 2 s at the fastest climb) should be a longer climb.
  - The rewards of the games that cannot be lost, which every player gets.
  - The word games' fail states and difficulty, and what the letter's words mean (W12, W13).
  - A penalty for mashing the bridge's drop (B2).
  - The bridge's sky at the game's pixel scale (A1).
  - The beat games and the level's music: a hymn cue, the beat synced to the track (MG-08, M1).
  - Painted art for the beat games' and the boat's boards (MG-09).
  - Zampanò's poses in the games (O1, X5).
  - Whether a game's objective is cleared when it ends (W11).
  - What the reviews left as it is: at SQUIRE a steady tap at about three quarters of the beat
    can win the parade; two emperors with `?story=7.7&as=bagnaskiz`; the ladders' longer fall on
    tall upright phones; `coin` and `star` in one step on the bridge's last man; the rumour's
    banner over its paper where a short upright screen has no room under it; views under 192 px
    wide upright (180 to 191 at MAX_ASPECT; 135 to 191 for a window 437 to 617 px tall at a
    pixel ratio of 1) and under 198 px tall sideways; a notice left from the step before a beat
    game over its title on the shortest phones.
