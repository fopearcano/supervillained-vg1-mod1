# Assets: replacing the placeholders

Every sprite in the game is described in **`src/core/assets/manifest.ts`**. Game logic only asks for
textures *by name*; the loader (`src/core/assets/build.ts`) either loads your PNG or generates a
code-drawn placeholder. To drop in final art you edit the manifest — never game logic. The
manifest also holds the timing: frames per second, or per-frame holds (`frameDurationsMs`).

Put image files under `public/` (served as-is and copied into the Android build). Paths in the
manifest are relative to `public/`, e.g. `sheet: 'sprites/zampano.png'` → `public/sprites/zampano.png`.
If a file is missing or broken the placeholder is used and a warning is printed in the console.

Tip: open the game with `?debug=sprites&char=zampano` (or `bagnaskiz`, `cat`, any cast key) to
see every animation of a character playing side by side in all eight headings, N to NW (the
frames scale to fit, so no row overlaps the next).

## Pixel character cast and Bagnaskiz's eight directions

Two deliveries uploaded to main together:

- **`Supervillained_Pixel_Game_Integration.zip`** (with `Supervillained_Pixel_Animals.zip` and
  `Supervillained_Pixel_Humans.zip`, which add each character's single frames, editable source
  grids and previews): native sheets under `public/sprites/pixel-cast/`. Its installer was not
  run; its patch was read and applied by hand (see `DECISIONS.md`).
- **`Supervillained_VG1_Bagnaskiz_Normal_8_Directions.zip`** and `..._Armoured_8_Directions.zip`:
  Bagnaskiz plain and in Byzantine armour, the twelve dog actions in eight real directions.

All runtime cells are **40 × 40 RGBA**, ground anchor **(20, 36)**, rows `N NE E SE S SW W NW`.

Dedicated NPC sheets (`pixel-cast/<key>.png`, 160 × 1600): `niketas`, `abbot`,
`bagnaskizMarshal` (the French marshal), `varangian` and `marquis`. Jack, Watson, Santina and
Confusione had pixel-cast sheets too, now replaced by their animation deliveries and archived in
`art-archive/pixel-cast-replaced/`, like the pixel-cast `professor` and his 24 × 24 face (his own
delivery below), the twelve men of "The human cast" below (`fulk`, `clerk`, `envoy`, `bishop`,
`cook`, `sailmaker`, `prince`, `householdWoman`, `knight`, `pilgrim`, `venetian`, `greek`) and
the `doge` (his own 40 px delivery, below). Layout: **idle 2,
walk 4, run 4, bark/gesture 2, hurt/recover 2**; running reuses the walk poses at 13 fps. On the
human cast the `bark` slot is a speaking or working gesture: `say()` and `ask()` play it once
when that character is on stage and idle (`story/dialogueGestures.ts`); walking, following and
actions under way are never interrupted, and off-stage voices and animals are left alone. The
role keys are separate: Niketas is no longer the generic `greek`, and the abbot, the envoy and the
bishop no longer share `legate`.

## The Professor (Alex Bearder) and the dog bed

- **`Barbero_8_Directions_3x.zip`** (in `zips/`): the Professor, Alex Bearder, in his modern clothes
  (grey hair, glasses, teal blazer, blue shirt, ochre trousers), eight real directions, five
  actions: **idle 2** (eyes open 1600 ms, a 120 ms blink), **walk 4** (9 fps), **run 4** (13 fps),
  **talk 2** (8 fps: the cast's `bark` slot, the dialogue gesture, no sound), **hurt 2** (10 fps).
  Frames **120 × 120**, feet at **(60, 108)**: a man three times the dog's height (93 px standing
  to Zampanò's 31), drawn at scale 1 (the size is in the frames). The sheets are in
  `public/sprites/professor/`, renamed `professor_{idle,walk,run,talk,hurt}.png` (each 8 rows,
  `N NE E SE S SW W NW`); the entry is `src/core/assets/professorCharacter.ts` (the zip's
  `integration/barberoCharacter.ts`, its paths changed), with a `body` (CharacterDef): his cull
  box (68 × 102 from the feet: every delivered frame fits inside), a man's step (radius 0.45
  tiles) and the big shadow; like a tall prop, he fades while Zampanò is behind him (the cast's
  actors never fade). He replaces the code-drawn `legs` (his trousers seen by
  the dog) in 1.2, 1.5 and 8.2. His dialogue face `professor/professorFace.png` (40 × 40, the size
  of the cast's portraits) is cut from his front idle frame (pixels 40..80 × 14..54, unchanged); the
  aside cards show it at scale 2. The zip's Godot files, viewer, previews and QA report stay in it.
- **`Barbero_Medieval_8_Directions_Game.zip`** (in `zips/`): the Professor in medieval dress, eight
  directions, seven actions (idle 4, walk 8, run 8, sit 4, talk 4, eat 4, drink), for a possible
  appearance in the dream. **Not integrated**: the owner has not decided whether he
  appears in the dream (`docs/BACKLOG.md`).
- **The dog bed** (`dogBed.png`, 40 × 24, anchor (20, 16)): the owner's purple round bed with a
  lavender cushion (a 1536 × 1024 picture), reduced to the game's pixel size: its alpha as the
  outline, a 10-colour palette taken from the picture, each pixel the majority colour of the
  picture's cells, a dark purple rim. It replaces the code-drawn 24 × 14 bed (the fallback is
  drawn at the new size in the same colours).

**Bagnaskiz** (`bagnaskiz.png`, `bagnaskiz-tired.png`) and **the emperors** (`bagnaskizEmperor`:
`bagnaskizArmoured.png`, `bagnaskizArmoured-tired.png`; Alexios III and V wear his face) come
from the 8-directions zips, in full colour: 320 × 3520 plus an 80 × 320 tired strip, the twelve
actions `idle, walk, run, sniff, pee, poop, eat, bark, fetch, hurt, sit, tired`, with Sbrimbrulòn's
timing (one-shots return to the behaviour), except that plain Bagnaskiz's hurt keeps looping
through the Green Zone stun. The cast delivery also carried 32-colour copies of these two and of
Sbrimbrulòn's sheets; they were not installed, because the reduction loses Bagnaskiz's yellow
eyes and open mouth (`tests/bagnaskizAnimations.test.ts` checks the eyes are there). Sbrimbrulòn
keeps his sheets below.

**Player-ready dogs.** `PLAYABLE_CHARACTER_KEYS`, `WorldOptions.playerSkin` and the story's
`skin()` step accept Sbrimbrulòn (plain, knight) and Bagnaskiz (plain, Byzantine armour) besides
Zampanò. The story plays as Zampanò; `?as=sbrimbrulon` or `?as=bagnaskiz` plays its scenes as
the other dog, in his own costumes (Zampanò's knight becomes `sbrimbrulonKnight` or
`bagnaskizEmperor`, and any armoured skin carries the sword and the shield).

**Reference portraits**: `assets/main-characters-id-images/` holds the main characters' ID images
(front and rear, plain and armoured) the deliveries were drawn from. Not bundled.

## The human cast (120 px) and the blind Doge

Twelve deliveries `zips/<Name>_Native_120px_Animations*.zip` (some in two parts), each one man
or woman of the story in eight real directions, eight clips (idle, walk, run, talk, hurt, seated
idle, eat, drink), frames **120 × 120**, feet at **(60, 108)**: three times the dog, like the
Professor. Key ← pack: `bishop` ← Bishop, `cook` ← Camp_Cook, `greek` ← Constantinople_Bread_Seller
(the city's face: 7.9's family, the streets), `householdWoman` ← Household_Woman, `envoy` ←
Sly_Envoy, `venetian` ← Venetian_Cloth_Merchant, `sailmaker` ← Venetian_Sailmaker, `knight` ←
Weary_Knight, `prince` ← Young_Alexios_IV, `pilgrim` ← Hopeful_Pilgrim, `clerk` ← Nervous_Clerk,
`fulk` ← Fulk_of_Neuilly. The entry is `src/core/assets/nativeCast.ts` (`HUMAN_CAST`): each
pack's authored holds (animations.json) and measured body box (its `suggested_body`), a man's
step (radius 0.45), the big shadow, the fade when Zampanò is behind him.

The game plays five clips: idle, walk, run, **talk as the `bark` slot** (the dialogue gesture and
a foe's wind-up) and hurt; the seated, eating and drinking clips stay in the zips (a registered
`sit` would sit a crowd down after three idle seconds). The packs' installers and patches were
not run. Their sheets (16.6 MB decoded each) are **packed** by `scripts/pack_cast_atlas.py`
into one atlas per character, frames trimmed to their opaque pixels, identical frames stored
once, with the pack's 40 × 40 dialogue face: `public/sprites/cast/<key>.png` (1024 or 2048 wide,
at most 2048 high) + `<key>.json` (`frames[clip][dir][frame] = [x, y, w, h, ox, oy]`: the piece
in the atlas and where it sat in the 120 × 120 cell; directions `N NE E SE S SW W NW`;
`portrait`: the face). The game builds trimmed textures from them (`CharacterDef.atlas`,
`loadCharacterAtlas` in `core/assets/build.ts`), so every frame stands where the delivered sheet
put it; the dialogue box shows `<key>_portrait`. To re-pack one (both parts of the zip extracted
into one new, empty directory; read-only on it):

```bash
python3 -I scripts/pack_cast_atlas.py --pack <dir>/<x>_game_native --key knight
```

(`--crop x,y,w,h` gives the face when a pack's animations.json has none). Mounted in 7.3, a man
rides a horse three times the size (`Steed` factor `STORY.RIDE.MAN_STEED`), his legs hidden under the
saddle (`MAN_HIP`, `MAN_THIGH`); the flying bridge's crosser goes over at half size (the bridge is
drawn for 40 px men); the tug's caption goes under the board when the friend is the prince.

**The blind Doge** (`Blind_Doge_Dandolo_Native_40px_Animations.zip`) stays a hound at the dogs'
scale: his 40 × 40 sheets as delivered, `public/sprites/blind-doge/doge_{idle,walk,run,bark,hurt}.png`
(320 × 320, hurt 160 × 320), anchor (20, 36), with his authored holds (`DOGE_CHARACTER`).

**Not installed**: `Wild_Haired_Professor` (an alternate look for the Professor; the game keeps
Alex Bearder's delivery above).

## The plunder of 1204 (7.9)

`Constantinople_1204_Objects.zip`: six treasures of the sack, each a world sprite
(`public/sprites/plunder/world/`) and a close-up (`public/sprites/plunder/detail/`), as delivered:

| key (world / close-up) | world | close-up | file |
|---|---:|---:|---|
| `enamel` / `enamelDetail` | 12 × 12 | 96 × 96 | `archangel_michael_enamel.png` |
| `diskos` / `diskosDetail` | 12 × 12 | 96 × 96 | `halberstadt_diskos.png` |
| `staurotheke` / `staurothekeDetail` | 12 × 12 | 96 × 96 | `limburg_staurotheke.png` |
| `samite` / `samiteDetail` | 12 × 12 | 96 × 96 | `samite_silk.png` |
| `tetrarchs` / `tetrarchsDetail` | 44 × 36 | 128 × 96 | `four_tetrarchs.png` |
| `bronzeHorses` / `bronzeHorsesDetail` | 64 × 48 | 128 × 96 | `hippodrome_horses.png` |

The four small ones lie in the burned quarter's ashes (7.9's errand, in place of the relics); picked
up, each shows its close-up for a moment over the walk, without stopping it (`ui/story/showcase.ts`,
`Pickup.detail`, timing `STORY.SHOWCASE`). The horses and the Tetrarchs stand by the common pile,
too big for a sack, and are shown close up there. `PLUNDER_KEYS` in the manifest; a gilt box is
the drawn fallback (`placeholders/storyArt.ts`).

## Earlier delivered art

The game ships only the latest delivered art (in `public/sprites/`): the armoured Zampanò
animations (the knight) and the Zampanò animation integration (plain Zampanò) over sprite update 2
(the rag cross), the Sbrimbrulòn normal and armoured animations, and update 1 (the rest of the
cast). The art
each delivery replaced is kept in `art-archive/` (not bundled). The zips are kept in `zips/`
as delivered (`Supervillained_VG1_Zampano_Animation_Integration.zip` has a labelled chart of every
action in `preview/actions.png` and the motion in `preview/animations.gif`;
`Supervillained_VG1_Armoured_Zampano_Animations.zip` has the knight's 256 px source sheets in
five views, their timings in `animations.json` and a contact sheet in `preview/`; the two
`Supervillained_VG1_Sbrimbrulon_*_Animations.zip` the same for Sbrimbrulòn, plain and armoured,
whose installer script and patch were not run: the integration was merged by hand; the eight
`Supervillained_VG1_{Jack,Watson,Santina,Confusione}_{Normal,Armoured}_Animations.zip` the same
for those four, with their large source sheets, previews and pixel checks;
`Supervillained_VG1_{Gomona,Menomale}_Normal_Animations.zip` the same for the two bullies of 1.4,
whose timing modules (`gomonaAnimationTiming.ts`, `menomaleAnimationTiming.ts`, with
`gomonaCharacter.ts` and `menomaleCharacter.ts`) are in `src/core/assets/` as delivered).

| file in `public/sprites/` | size | what it is |
|---|---|---|
| `zampano.png`, `zampano-tired.png` | 320 × 3520, 80 × 320 | plain Zampanò: 11 animations (8-frame idle, walk, run, pee, poop, eat, sit) + tired (animation integration) |
| (`zampanoCross`) | — | the crusader costume is the knight's sheet; update 2's rag-cross sheet is in `art-archive/sprites-update-2/` |
| `zampanoKnight.png`, `zampanoKnight-tired.png` | 320 × 3520, 80 × 320 | the knight (conical helm, shoulder plates, mail coat, red cross on the back), from 2.5: the same 11 animations + tired as plain Zampanò (armoured animations) |
| `bagnaskiz.png`, `bagnaskiz-tired.png` | 320 × 3520, 80 × 320 | fawn pug, black ears, yellow eyes: twelve actions in eight directions (Bagnaskiz 8-directions; update 1's 160 × 1600 sheet is archived) |
| `bagnaskizArmoured.png`, `bagnaskizArmoured-tired.png` | 320 × 3520, 80 × 320 | Bagnaskiz in Byzantine armour, the emperors' face (`bagnaskizEmperor`) |
| `pixel-cast/*.png` | 160 × 1600 | the pixel cast above (its Jack, Watson, Santina, Confusione, Professor, Doge and twelve men are archived in `art-archive/pixel-cast-replaced/`, replaced by their animation deliveries) |
| `professor/professor_idle.png`, `_talk`, `_hurt`; `_walk`, `_run` | 240 × 960; 480 × 960 | the Professor, Alex Bearder: eight directions, 120 × 120 frames, feet at (60, 108) (`Barbero_8_Directions_3x.zip`) |
| `professor/professorFace.png` | 40 × 40 | his dialogue face, cut from his front idle frame |
| `dogBed.png` | 40 × 24 | Zampanò's purple dog bed under the desk (1.5, 8.2), from the owner's picture |
| `sbrimbrulon.png`, `sbrimbrulon-tired.png` | 320 × 3520, 80 × 320 | Sbrimbrulòn, long-haired rust, dark and white Shih-tzu: the same 12 actions as Zampanò (Sbrimbrulòn animations) |
| `sbrimbrulonKnight.png`, `sbrimbrulonKnight-tired.png` | 320 × 3520, 80 × 320 | Sbrimbrulòn armoured (helm with nose guard, shoulder plates, mail, red cross on the back), throughout the dream (Pierre d'Amiens: 2.3, 3.1, 5.2, 6.3, 7.3) |
| `jack.png`, `jack-tired.png` | 320 × 3520, 80 × 320 | Jack, black chihuahua, pink-lined ears: the same 12 actions as Sbrimbrulòn, eight real directions (Jack animations; the pixel cast's sheet is archived) |
| `watson.png`, `watson-tired.png` | 320 × 3520, 80 × 320 | Watson, cream-and-orange terrier, teal-and-red cap, cigar. All twelve actions have eight views. The quarter views combine his archived turned drawings with the current poses. |
| `santina.png`, `santina-tired.png` | 320 × 3520, 80 × 320 | Santina, white Maltese with a red bow: 12 actions, eight directions |
| `gomona.png`, `gomona-tired.png` | 320 × 3520, 80 × 320 | Gomona, fat rich Pomeranian with a crimson bow: 12 actions, eight directions, her own frame holds |
| `menomale.png`, `menomale-tired.png` | 320 × 3520, 80 × 320 | Menomale, slim Chinese crested (pink spotted skin, cream crest and plume): 12 actions, eight directions, her own frame holds |
| `confusione.png`, `confusione-tired.png` | 320 × 3520, 80 × 320 | Confusione, grumpy orange tabby cat: 12 actions, eight directions; his `bark` is a meow or a hiss, his `pee` a feline crouch |
| `jackKnight.png`, `watsonKnight.png`, `santinaKnight.png`, `confusioneKnight.png` (each with its `-tired.png`) | 320 × 3520, 80 × 320 | the same four in armour (helm, mail, shoulder plates, red cross on the back), worn throughout the dream (levels 2-7); armoured Watson's clips are not drawn at one scale (walk a little taller than plain Watson, idle, run, sniff, eat, fetch, bark and sit 10-15 % smaller) |
| `runIcon.png` | 13 × 11 | the RUN button's double chevron (update 1) |

### Supporting cast and combat poses

The straight-facing and profile frames for both Watson costumes retain the delivered art. The four
quarter views have matching paws, tilted body axes, and turned cap or helmet silhouettes in every
action, including panting. The runtime keeps the same frame counts and timing in both costumes.

`sprites/supporting-cast/` contains sheets for the former procedural roles. The ambient cat has
three clips in 28 × 28 cells with anchor (14, 25). The other sixteen sheets have idle, walk, run,
gesture and hurt in 40 × 40 cells with anchor (20, 36). The artwork uses existing project drawing
and gait references, with a different scale and material palette for each role.

`sprites/combat/` adds a five-frame sword stroke and a four-frame shield brace for armoured
Zampanò, Sbrimbrulòn and Bagnaskiz. Both clips have eight directions, 40 × 40 cells and feet at
(20, 36). The sword strokes use the existing action timer. While the hero moves behind the shield,
the game keeps the walking pose and the visible shield. A stationary guard uses the brace sheet.
The props for Fortune, the falcon and the stag remain on their authored static-frame paths.

`python scripts/paint_character_completion.py` reproduces these sheets from the artwork in this
checkout using Pillow.

Update 2's own QA notes (the zip's `reports/QA.md`): NE reads more like a side view, the S idle is
seated, S run/fetch is a bobbing cycle rather than a gallop, the helm is blocky.

The animation integration's plain Zampanò: N is the back view, S the front, E and W the right and
left profiles, and since the 8-directions update (`Supervillained_VG1_Normal_8_Directions_Update.zip`
and `..._Armoured_...`) NE, SE, SW and NW are three-quarter views of their own, for plain and
armoured Zampanò and Sbrimbrulòn alike (before it, NE/SE repeated E and NW/SW repeated W). Idle, walk, run, pee, poop, eat
and sit have authored per-frame holds; pee, poop and eat (also used for drinking) are fitted to the
game's action timers (`PEE_TIME`, `SQUAT_TIME`, `DRINK_TIME`...), ending on the standing pose.
Three seconds at rest he sits, then alternates sniffing and sitting (`PLAYER.IDLE_PHASE_TIME`;
the costumes, which have no `sit`, alternate standing and sniffing). The fetching dog carries the
tennis ball. The knight (armoured animations) has the same layout, timing and behaviour
(`ZAMPANO_ANIMS` in the manifest), sitting included; only the rag cross keeps update 2's 4-frame
sheet without `sit`. Sniff, bark, fetch, hurt and tired are 2–4 frames in the 40 × 40 atlases
(the 256 px source sheets have 8).

In the manifest a character with delivered art has `sheet` and, for animations delivered as a
sheet of their own (like `tired`), `animSheets`. A sheet that predates an animation (no rows for
it) shows the idle frames for it. `tests/sprites.test.ts` checks every sheet's size against the
manifest. **The next update**: move the files it replaces into `art-archive/`, put the new ones in
`public/sprites/`, update `sheet`/`animSheets`.

The Green Zone `cat` and the sixteen supporting roles load `sprites/supporting-cast/` (above); the
roles still without a sheet remain procedural (`src/core/assets/placeholders/`), as do the pieces
of the knight's kit. The dedicated pixel cast and all Bagnaskiz masks now load their PNGs.

### Color Ink environments

Delivered environment art lives in `public/environment-ink/`: 15 chapter/theme atlases plus a
validated local `manifest.json`. `src/core/assets/environment.ts` decodes them during boot, supplies
chapter-specific palettes, and replaces only frames whose dimensions and anchors match the
existing procedural contract. Missing or malformed art falls back to `src/core/assets/placeholders/`;
no character sheet is replaced by this delivery.

The manifest also carries visual-only authored floor compositions for the story maps. They never
change `LevelData`, collision, props, markers or objectives. The delivered `1:arcade` composition
belongs to the former single-corridor 96 × 96 park, so the redesigned branching Green Zone does
not select it; it still uses the complete `ch01_greenzone` native ground and prop bank. This avoids
painting an obsolete route over the new ponds, plazas and optional circuits.

**Two banks, on trial.** `public/environment-ink-vibrant/` holds the vibrant v2 recolour of the
same 15 atlases (delivered as `Supervillained_Complete_Vibrant_Level_Gameplay_Implementation.zip`):
one dominant hue per chapter, with separate ramps for water, ground, vegetation, earth, masonry,
wood, textiles, snow, pollution and metal. Each bank now has regional terrain overlays and a backdrop.
OPTIONS > ART chooses between Classic (CURRENT) and Vibrant (NEW (TEST), selected for fresh settings).
`?art=new|current` in the address starts one visit with that bank, without saving it.
`scripts/recolor_environment_atlases.py` (Python 3 + Pillow) rebuilds the vibrant bank from the
current one, pixel for pixel; the art direction is in `docs/art-direction/`. Compare the two with
`npm run screens:environments` (`docs/screens/environments/current/` and `new/`) and
`SV_ART=new npm run screens -- m1` (`docs/screens/art-new/`).

**The big city's buildings** (the `city` stage of level 7: DECISIONS.md, "The big Constantinople"
and "Art from ChatGPT, maps by Claude"; docs/CITY.md) and **level 3's** (Venice and the Lido:
docs/VENICE.md). Of the 165 kinds of `BUILDINGS` (`src/systems/world/buildings.ts`: the city's 93,
the Great Church to the smallest house, and level 3's 72 of `ch03_venice`), level 3's first delivery
(2026-12-15: DECISIONS.md, "Level 3's first delivery") drew the 66 its stages place, the same drawing
in both banks' `ch03_venice-buildings.png`; the city's 93 and level 3's 6 dressed ships (for 4.1,
placed nowhere yet) are drawn by no bank yet. A kind no bank draws shows as a plain labelled block
(`src/core/assets/placeholders/buildingArt.ts`):
its footprint's diamond extruded to the catalogue's height, flat faces (a light top, a mid left face,
a darker right face, a dark outline), landmarks warm, houses cool and level 3's ships and boats a
tint of their own (its camp's three banners each in its pennant's red, blue or green), the kind's
name written on its front in the pixel font (as much as fits; level 3's in whole words: SAN MARCO
BELL TOWER, HOUSE, FLAG stacked down a banner's face, none on the low houses and the church's cut
pieces; where a block in front would hide it, on the face or the roof that shows, `VENICE_LABEL_AT`). It is temporary: the drawings come from ChatGPT through the art brief and
the importer. The code-drawn atlas that stood here (`ch07_constantinople-buildings.png` in both
banks, from `scripts/city_art.py`) was removed on 2026-12-14; its drawings' heights are kept in the
catalogue, so the blocks stand as tall as they did. A delivery goes in each bank as an atlas named
by a `buildings` entry of the zone `ch07_constantinople` in its manifest (`image` and `frames`: one
frame per kind). A frame of a footprint a x b (tiles along gx and gy) is exactly `(a + b) * 16` px
wide, anchored at the footprint's front vertex at the bottom of the image (`anchorX = 16a`,
`anchorY = h`), as tall as the building (`h` = its height + `8 * (a + b)`, the footprint's diamond
under it; the catalogue's height is what the scenes were staged with); the engine cuts it into
16 px columns sorted on their own. A kind a bank lacks, or draws at another width or anchor, stays
its labelled block (with a warning once the bank has an atlas). The Green Zone edition does not ship
them. Level 3's go the same way into `ch03_venice-buildings.png`, by the art brief's importer (below);
the open ground under a drawn building (a pavilion's, an awning's) is floored by the stage's floor
design (`floorFrameForGround(..., underBuilding)`, docs/VENICE.md).

**Delivered from the art brief** (level 3: `docs/art-brief/level3/`, its README, `catalogue.json`
with the 506 keys, a page per key, the stages' overviews; DECISIONS.md, "Art briefs: maps by code, art
by the artist"). `python3 -I scripts/art/import_brief.py <delivery>` puts each delivered key here, the
same drawing in both banks:

| target | file | how |
|---|---|---|
| `buildings` | `public/environment-ink*/ch03_venice-buildings.png` | the zone's `buildings` supplement (`zones.ch03_venice.buildings` lists its frames) |
| `zone` | `public/environment-ink*/ch03_venice.png` | into the frame's own rectangle (nothing else moves) |
| `floor` | `public/environment-ink*/ch03_venice.png` | a redraw into its rectangle; a new name appended below the atlas's frames, then level 3's floor designs made again (`scripts/venice/plan.py`, `write.py --floors-only`) |
| `terrain` | `public/environment-ink*/ch03_venice-terrain.png` | into its cell of the fixed 406 x 146 layout |
| `landmarks` | `public/environment-ink*/landmarks.png` | the bank's `landmarks` supplement: exit-threshold pieces `exit_<style>_<NE\|NW>_<back\|front>`, 72 x 68 anchored (36, 60) |
| `world-props` | `public/sprites/world-props/<key>.png` | the kit pieces (`kitSurcoat`, `kitLance`); `godot/data/brief_art.json` lists them (since phase 16; the frozen TS game's `src/core/assets/briefArt.ts` keeps the strips listed before) |
| `band` | `public/sprites/band/<strip>.png` | a strip's frames in a row, once all are delivered (or delivered whole); `godot/data/brief_art.json` lists it (since phase 16) |

A zone's delivered frames are listed in its `delivered` (both banks): the vibrant recolour and the
terrain painter leave them as they are. New sprites, used only once delivered (until then the
drawing in code): `bandPulley` 24 x 36 anchored (17, 35), 4 frames (the hoist on the Molo's last
pier); `bandNote` 10 x 11 anchored (5, 11), 2 frames; `bookPulley` 34 x 36 anchored (0, 0), 4
frames (the Wonders Book's close-up).

## Directions

Eight facing directions, named as seen by the camera (screen space, **N = up/away from the camera**):

```
        N            N  : walking up the screen (seen from behind)
   NW       NE       NE : up-right along the iso grid axis (≈26.6° above horizontal)
 W             E     E  : right
   SW       SE       SE : down-right along the iso grid axis (seen 3/4 from the front)
        S            S  : toward the camera (face visible)
```

Sheet row order is always: `N, NE, E, SE, S, SW, W, NW`.
W/SW/NW may simply be mirrored copies of E/SE/NE (the procedural cast's are); Zampanò's and
Sbrimbrulòn's delivered sheets draw all eight (`tests/eightDirections.test.ts` decodes them and
fails if a diagonal repeats its side view).

## Characters

| key        | frame (px) | anchor (px) | animations                                                         |
|------------|-----------:|------------:|--------------------------------------------------------------------|
| `zampano`  | 40 × 40    | (20, 36)    | idle 8, walk 8, run 8, sniff 2, pee 8, poop 8, eat 8, bark 2, fetch 4, hurt 2, sit 8, tired 2 (own sheet) |
| `bagnaskiz`| 40 × 40    | (20, 36)    | full twelve-action dog layout, as described above |
| `cat`      | 28 × 28    | (14, 25)    | idle 2, walk 4, run 4                                              |

### Story cast

The story cast (`CAST_KEYS` in `src/core/assets/manifest.ts`) uses 40 × 40 frames,
anchor (20, 36), animations **idle 2, walk 4, run 4, bark 2, hurt 2** (same sheet layout as below,
5 animations × 8 directions = 40 rows), except the full-action player-ready dog skins:

| key | role in the VG1 design |
|-----|------------------------|
| `zampanoCross`, `zampanoKnight` | Zampanò in armour, in the dream (2.1 onwards; `zampanoCross` is an alias of the knight's sheet) |
| `sbrimbrulon`, `sbrimbrulonKnight` | Shih-tzu, on the lawn / armoured in the dream (Pierre d'Amiens: 2.3, 3.1, 5.2, 6.3, 7.3). Both have Zampanò's 12 actions: standing still 3 s he sits, and `Actor.playAction(anim, seconds?)` plays any action in place |
| `jack`, `watson`, `santina`, `confusione` | the band and friends (Jack the camp's worst impulses / the looter, Watson the Venetian sailor, Santina the woman on the walls, Confusione as Aleaume). The 12 actions, like Sbrimbrulòn |
| `jackKnight`, `watsonKnight`, `santinaKnight`, `confusioneKnight` | the same four in armour (helm, mail, red cross on the back), worn throughout the dream (levels 2-7): there a script's `jack`, `watson`, `santina`, `confusione` (and `sbrimbrulon`) is shown in its armoured sheet, on the stage and in the dialogue portrait (`DREAM_ARMOUR` in the manifest, the rule `dreamCostume` in `campaign/state.ts`); plain on the lawn and in the study (levels 1 and 8) |
| `gomona`, `menomale` | the bullies of 1.4 who steal Santina's ball (Gomona the rich Pomeranian, Menomale her thin, hysterical shadow). No armour: they stay on the lawn |
| `bagnaskizMarshal`, `bagnaskizEmperor` | Bagnaskiz's masks: Villehardouin, then the usurpers |
| `doge`, `king`, `emir`, `legate`, `cellarer`, `preacher`, `stranger`, `marquis`, `prince`, `burgher`, `lady`, `greek`, `knight`, `varangian`, `clerkA`, `clerkB` | supporting cast |
| `crowdA`, `crowdB`, `crowdC` | crowds (pilgrims, Venetians) |
| `bear`, `leopard`, `hound` | the band as the three beasts of 2.1 (the hound is also the dream that chases him in 8.1) |

**Bagnaskiz's band in the Green Zone** (1.0, `systems/ambush.ts`): Bagnaskiz, Jack and Watson wait
on the road, jump in barking and poop around Zampanò. All three have the twelve actions (`CAST_ANIMS` in
`src/core/assets/manifest.ts`): waiting, they sit after 3 s; scaring him, they bark and squat to poop
(`Actor.playAction('poop')`, sped up to `AMBUSH.POOP_SQUAT`; each keeps its place on the circle
while squatting, and the rate ends with the squat). The band's voices before the NOW! make no sound
(the owner: they are hiding, waiting for him; only the words show); the NOW! and the scare bark at
three pitches (`greenZoneAudio.ts`). Recorded whispered lines, if ever wanted, would be new files in
`src/core/audio/files.ts` (`SOUND_FILES`), played from an `ambushVoice` handler there.

They are generated on first use, so a replacement sheet is loaded the same way (`sheet:` in the
manifest). Preview any of them with `?debug=sprites&char=<key>`. Dialogue portraits use frame
`idle_S_0`; the Professor's portrait is the single sprite `professorFace`, the 120 px men's the
face packed in their atlas (`<key>_portrait`).

Non-animal figures are single sprites: `fortune`, `falcon`, `stag`. (The Professor was one, `legs`,
his trousers seen by the dog, until his own animations came: he is a character now.)

The **anchor** is the ground contact point, centered between the paws (the shadow is drawn there,
the sprite is depth-sorted by it). Frame counts and fps live in the manifest — change them freely,
the game reads them from there.

Animation meaning: `idle` standing/breathing · `sit` seated idle (plain Zampanò) · `walk` · `run` · `sniff` (head low, idle variant) ·
`pee` (hind leg lifted) · `poop` (squatting) · `eat` (head down, mouth) · `bark` (mouth open,
head forward, played once) · `fetch` (running with the ball in the mouth) · `hurt` (flinch) ·
`tired` (panting, standing still while the energy recovers).

### Sheet layout

One PNG per character, a grid of `frameW × frameH` cells:

- **rows**: for each animation *in the order listed in the manifest*, 8 rows (one per direction,
  order `N NE E SE S SW W NW`);
- **columns**: frame 0, 1, 2, … (unused cells may stay empty).

So plain Zampanò has 11 animations × 8 directions = 88 rows, 8 columns, i.e. a 320 × 3520 px
image (his 12th animation, `tired`, is a sheet of its own: see `animSheets`); the knight's sheet is
the same. The rag cross has 10 animations (no `sit`) and 4 columns: 160 × 3200.

Frame files rendered individually (e.g. from Blender) can be assembled with ImageMagick:

```bash
# frames named <anim>_<dir>_<frame>.png, e.g. walk_NE_2.png
for a in idle walk run sniff pee poop eat bark fetch hurt sit; do
  for d in N NE E SE S SW W NW; do
    montage ${a}_${d}_*.png -tile x1 -geometry 40x40+0+0 -background none row_${a}_${d}.png
  done
done
montage $(for a in idle walk run sniff pee poop eat bark fetch hurt sit; do for d in N NE E SE S SW W NW; do echo row_${a}_${d}.png; done; done) \
  -tile 1x -geometry +0+0 -gravity West -background none zampano.png
```

Then in `manifest.ts`: `zampano: { …, sheet: 'sprites/zampano.png' }`.

## Single sprites

`SPRITES` in the manifest: props (`tree`, `forestTree`, `bush`, `pole`, `fountain`, `exitFlag`: still built, no longer placed since the park gate, `exitLandmark`, marks the exit),
items (`treat`, `ball`, `poop`, `coin`), shadows, popups (`rainbow`, `thought`), particles and HUD
icons. Story props: `column`, `desk`, `shelf`, `house`, `tent`, `galley`, `rock`, `statue`, `crate`,
`palm`, `altar`, `stall`, `throne`, `vine`, `gate`, `wicket` (a garden gate, map letter `J`), `bones`,
`table`; story items/FX: `shard`, `relic`, `bowl` (the water bowl on the lawn), `tear`, `flame`,
`sparkle`, `professorFace`, `dogBed` (Zampanò's dog bed under the desk, 1.5 and 8.2: the owner's
purple bed, `dogBed.png`, 40 × 24, anchor (20, 16); the code-drawn fallback in
`placeholders/storyArt.ts` has the same size and colours. It took the place of the `rag` of the old
1.5. It is **purple**: the dream makes it the purple cushion of Niketas's courtyard, 7.4 and 8.1). The
errands' things to gather (`content/campaign/chapters/errand.ts`), delivered strips now (the
world props below; their code-drawn fallbacks keep the sizes): `loaf` (13 × 8) and `waterskin` (11 × 11) on the road and in the camp,
`biscuit` (ship's biscuit, 10 × 7) and `rope` (a coil, 14 × 8) at sea, `clothCross` (a red cloth
cross, 11 × 11) and `bolt` (a crossbow bolt, 14 × 6) at Zara, `firewood` (a tied bundle, 16 × 9) in
the winter camp, `biscuitSack` (13 × 11, the sack of biscuit some scenes ask for), `sack` (a looter's tied sack, 12 × 12) in the burned quarter (7.9: over a runner's
head, lying in the street, heaped at the pile and the posts; `story/walk/sackRace.ts`); anchored at
their foot, one variant each, palette-independent like the other
story items. They bob over the ground like tokens (easier to spot on the big errand stages). The
knight's kit, one piece hidden off the path in each dream errand (`systems/campaign/kit.ts`,
`story/walk/forage.ts`), is code-drawn too, one variant each, palette-independent, anchored at
the foot, at most 20 px wide (the Book shows them as icons in a 20 px slot): `kitPennon` (15 × 10),
`kitSpurs` (15 × 9), `kitSurcoat` (14 × 11), `kitLance` (20 × 8), `kitSaddle` (17 × 12),
`kitCoif` (13 × 12), `kitMittens` (15 × 9), `kitBridle` (15 × 11), `kitWhetstone` (13 × 7),
`kitSeal` (12 × 13), `kitHorseshoe` (12 × 11), `kitHorn` (16 × 10). Unlike the errands' things
they lie still and unseen until he is near (`HiddenItem`), with a glint. Story props are drawn per theme palette
(like ground tiles), so a file replacement should be neutral or one per theme. Each has `w × h`,
an anchor and a number of `variants`. To replace one, add
`file: 'sprites/tree.png'` — a horizontal strip with the variants side by side.

**World props** (the Vibrant art and 8 directions pack,
`zips/Supervillained_Mod1_Vibrant_Art_and_8_Directions.zip`): `public/sprites/world-props/`, one
strip per key at the manifest's size, palette-independent (`tests/worldPropArt.test.ts`): the
Green Zone's `treat`, `ball`, `poop` and `coin`; the story's `fortune`, `falcon`, `stag`,
`shard`, `relic`, `bowl`, `banner`, `flame` (three frames), `bee`, `tear`, `sword`, `shieldItem`,
`belt`, `lamp`, `horse` (`transport-horses.png`, three) and `steed` (`war-horses.png`, the 25
frames below), the errands' things above, `sandBucket` (`sand-bucket.png`) and `bigHelm`
(`great-helm.png`). `scripts/draw_world_art.py` made them. The strips for `mask` and `halo` are
delivered and still wired (loaded at boot), but nothing shows them now: the story HUD's three meter icons are `hudTear`, `hudMask` and `hudHalo`:
drawn in code (the `tear`, `mask` and `halo` cases of `placeholders/storyArt.ts`), bright and in
their bars' colours, as in the pack's own previews, over any ground; the delivered `tear` stays the
walk's pickup and the Book's (the beat games no longer show it). The beat games (4.1, 4.3,
`ui/minigames/rhythmView.ts`) raise the delivered `banner` (both variants) beside the track for
each beat struck, placed by its top-left corner, not by its anchor at the foot, and show Zampanò
at the board's left in his dream costume's own sheet (`ui/minigames/beatFigure.ts`: in 4.1 his
`walk` frames, a step for each beat struck; in 4.3 his `sit` frames, with an oar, a plank and a
strip of sea drawn in code); a delivered pose would replace them ("Wanted: the mini-games' painted
art", below). The knight's kit has no delivered art.

The siege of Constantinople (7.3, 7.7) adds two code-drawn pieces. `steed` (48 × 40, anchor
(24, 38), 25 variants) is the war horse of the charge, ridden by Zampanò and the battalions
(`entities/steed.ts`): five housings (who rides it) times five frames (stand, then four of the
canter), seen from the side and mirrored for the left; the delivered `war-horses.png` in that
variant order (the code-drawn fallback is `placeholders/steedArt.ts`). The flying bridge (7.7,
`ui/minigames/bridgeView.ts`) is drawn with Graphics each frame, like the other mini-game views:
the tower in the stage's wall palette, the ship, the bridge and its ropes, the axe-man, and the
crowned Bagnaskiz's half-size portrait on his hillock (his `bagnaskizEmperor` art; with
`?as=bagnaskiz`, who wears that armour at the ropes, the crowned king's `king` sheet, in the same
40-px cell and anchor: `bridgeEmperor`).

**Mini-game layers** (the same pack), `public/minigame-art/`, loaded when their mini-game starts
(`tryLoadTexture`; the drawn scene stays if one is missing): `flying-bridge-dawn.png` (2172 × 724,
the dawn sky and the far shore behind the tower, 7.7), `golden-horn.png` (360 × 120) and
`golden-horn-skiff.png` (104 × 24) for 7.1's rowing tug, `breach.png` (360 × 120, the rubble
ledge of 7.7's tug) and `zara-masonry.png` (96 × 48, the wall the ladders game scrolls over).
`golden-horn-skiff.png` is also the skiff of 4.2's boat, drawn at its own size (its waterline is
its row 18) in a scene otherwise drawn in code (`ui/minigames/boatView.ts`: the dusk sea and the
fleet far off, the horse transport's hull and door, the hay and the cask aboard; Zampanò rowing
and Watson bailing are their own sheets); a drawn skiff stands in until it loads. The tug's two
layers are painted at twice the logical resolution and drawn at a uniform half scale (180 × 60:
`TUG_ART_W`, `TUG_ART_H` in `ui/minigames/sideways.ts`), reduced to it once when the tug starts
(each pixel the mean of the four it covers, `core/util/resample.ts`; the run below cut first with
`cropRGBA`, then reduced the same way) and drawn 1:1; where the image cannot be read back they are
drawn at half scale with nearest sampling, as before. Anchored on the right (the breach's hole
where Aleaume goes in). Where the view is wider, a plain run cut from the layer is repeated to its
left (`FILL` in `ui/minigames/tugView.ts`, in the art's px: `breach.png` x 58, 142 wide;
`golden-horn.png` x 13, 122 wide). A repainted layer must keep those columns plain, joining
themselves without a seam: the breach's battlements, wall and rubble; the golden horn's tower, wall
and roofs over the sea. The hole and the moon stay outside them. `flying-bridge-dawn.png` is
reduced in the game to the size it is drawn at (387 to 1119 px wide, as wide as the view and down
to the sea), when the bridge starts and again when the screen turns: each pixel the area-weighted
mean of the pixels it covers, over the part the view shows only (`core/util/resample.ts`,
`core/assets/downscale.ts`; `bridgeSky` in `ui/minigames/bridgeView.ts`), drawn 1:1. So a
replaced sky of any size or proportion needs no other step. The delivered file stays in
`public/minigame-art/` and still ships; nothing was replaced, so nothing moved to `art-archive/`.

**Wanted: the mini-games' painted art** (the owner's Pixel Lab pass; nothing delivered yet: the
boards stay drawn in code, and a missing file keeps today's drawing, `tryLoadTexture` as for
`golden-horn-skiff.png`; `docs/BACKLOG.md`, "Mini-games: the owner's calls", 1 and 2). Nothing is
wired yet: each file below says where it plugs in. Every file goes in `public/minigame-art/`,
drawn at the game's own scale (1 art px = 1 logical px, nearest sampling, never scaled), on a
transparent background, with no drop shadow, lit from the top left.

The boards:

| File | Size (px) | What it is | Placed | Plugs in |
|---|---|---|---|---|
| `boat-transport.png` | 80 × 76, 1 frame | 4.2's horse transport, its stern end seen from the side. Cap rail on rows 0-1; posts 2 px wide every 14 px from x 6, rows 1-6; the rail on row 7; the hull curving in 8 px from the rail to the waterline (row 71); a dark wale on rows 21-23; the horses' door at x 20-41 (`BOAT_DOOR`), rows 29-60, framed, with two iron hinges; the rope at x 12 (`BOAT_ROPE_X`), rows 7-69; rows 72-75 sit under the sea's front strip. Columns 46-79 plain planking: the screen's edge cuts it anywhere from x 52 (upright at 192 px) to x 64. Palette: planks #4a3026 #5f3f30 #7a5236, rail #c49356, door #2a1a16 framed #8a6040, outline #1d1216, rope #d6ac74 (the browns of `golden-horn-skiff.png`) | anchor (0, 7), the rail's left end, at (`hullX`, `hullTop`). Upright the sea's line is row 71; sideways it is 50 to 64 px under the rail (rows 57 to 71), so the art is cut at the sea's line + 4 there and the door's top must read alone | `boatView.ts` `drawHull` |
| `boat-load.png` | 30 × 10 | the bale of hay (17 × 8, at its left, from row 2) and the water cask (10 × 10, at its right). Hay #c9a548 #f0d37a #8a6a2a, cask #7a4c2e #a06a40 #3a2a24 | top-left at (skiff x + 38, skiff y + 2) | `boatView.ts` `drawSkiff` |
| `boat-fleet.png` | 40 × 16, two 20 × 16 variants | a far ship: hull, one mast and a lateen sail, nearly black against the dusk (#0e1428, sail #3a4a6a) | anchor (0, 16) on the horizon, at (round(0.12 w) or round(0.42 w), `seaY`) | `boatView.ts` `drawBackdrop` |
| `beat-board.png` | 48 × 24, two 24 × 24 cells | the beat games' box: 0 the parade (4.1), crimson cloth with a gold border (#ff2a3a #ffe23a); 1 the rowing (4.3), dark oak with iron corners. A nine-slice with 8-px borders: the edges plain along their length (they are stretched), the centre flat at about 60 % opacity | over `RhythmLayout.box` | `rhythmView.ts`, a `NineSliceSprite` in place of `retroBox` |
| `beat-frame.png` | 60 × 30, two 30 × 30 frames | the hit frame: at rest a 24 × 24 ring with 3 px clear round it; on the beat the whole 30 × 30 ring, brighter | anchor (15, 15) at (`hitX`, `hitY`) | `rhythmView.ts` `draw`, in place of `frameRect` |
| `beat-cue.png` | 88 × 14, two 44 × 14 plates | 0 a pennant for RAISE (4.1), 1 an oar blade for ROW (4.3). The cue word (white with a black outline, up to 40 × 8) is drawn over it, so the plate's middle 40 × 8 is flat and dark | anchor (22, 7) at each cue's middle | `rhythmView.ts`, under each cue's word |

Zampanò's poses: `public/minigame-art/poses/<skin>-<pose>.png`, a strip of 40 × 40 cells, the
anchor (20, 36) in every cell (the feet or the seat, as in the sheets: the sprites' anchor 0.5,
0.9). The figure is as big as in his sheet (`zampanoKnight` sit E: 24 × 30 px, feet on row 35) and
uses only that sheet's colours (17 in sit E: steel greys #2c2f33 to #c9cbcf, cream fur #eedec5
#fdf1e0, teal #03282b #3d5c5d #a6c0bf). Skins: `zampanoKnight` is required (the dream's costume);
`sbrimbrulonKnight` and `bagnaskizEmperor` are optional (`?as=`), and a missing one keeps today's
anim. Generate each from the named frame of his sheet as reference.

| Pose | Size (px) | Frames | Used by, in place of | Reference |
|---|---|---|---|---|
| `row` | 160 × 40 | catch, drive, finish, recover; facing E, seated. The oar stays drawn in code from his paws, so keep them, within 1 px, at (33, 27), (31, 27), (27, 26) and (30, 27) in the four cells: (13, −9), (11, −9), (7, −10) and (10, −9) from the anchor (today a fixed point: the boat's (11, −9), the beat board's `OAR_FROM` (10, −9) in `beatFigure.ts`, which then reads the frame's point from a table) | 4.2 and 7.1 in place of `sit` E; 4.3's figure on the beat board too, in place of its `sit` frames, under the oar it draws. A frame by the stroke's phase: `sinceStroke` / 0.34 (`OAR_STROKE`) under 0.33 drive, under 0.66 finish, under 1 recover, else catch | sit E |
| `raise` | 160 × 40 | the banner held low, the same swaying, lifting, raised high (the pole's top no higher than row 5, 31 px over the anchor, `RHYTHM_FIGURE`'s room: upright the box's top is 34 px over his foot; the cloth like the `banner` prop's); facing E, standing | 4.1's figure on the beat board, in place of `BeatFigure`'s march: frames 0 and 1 alternate on the beat; each beat struck plays 2 for 0.1 s, then 3 for 0.25 s | idle E |
| `climb` | 200 × 40 | four climb frames (left paw up, both, right paw up, both) and one struck frame; facing N, on the rungs (the ladder stays drawn in code) | 5.2 in place of walk N: one cycle every 4 rungs, the struck frame while `hitT` > 0 | walk N |
| `pull` | 160 × 40 | brace, heave, heave deeper, dragged a step forward; facing E, leaning back, paws forward, nothing held drawn | 7.7's tug in place of run E | run E |
| `haul` | 120 × 40 | both ropes held, hauling the left (turned NW), hauling the right (NE); facing N | 7.7's bridge in place of idle N / NW / NE (frame 2 or 3 for `HAUL_LEAN` 0.25 s after a haul) | idle N |
| `watsonKnight-bail` | 160 × 40 | the bucket in his lap, scooping over the side, lifting, throwing (the water's arc inside the cell); facing W, seated | 4.2's mate in place of sit W and the bucket drawn in code; the last three frames at about 9 a second while BAILING OUT | `watsonKnight` sit W |

Where the beat games' figure stands (`RhythmLayout.figureX`, `figureY` in
`ui/minigames/sideways.ts`: the anchor's point, his foot): upright at (box x + 4 + 16, hit line's y
+ 15), sideways at (box x + 8 + 16, hit line's y + 14), the box's left, facing the hit frame. The
layouts keep `RHYTHM_FIGURE` clear round that point for him: 16 px to his left, 31 above, 33 to his
right (the oar, its tip and its splash) and 5 below (the plank and the sea), checked at every
upright and sideways size the tests know; a delivered `raise` or `row` must stay inside it.

`exitLandmark` is the palette-aware threshold family for physical exits. It covers the park, ivy lane,
gangplank, campaign entrance, scorched courtyard, palace, breach, shattered dream, Zara storehouse,
winter camp and Constantinople's broken gate. Each style has NE/NW orientations and separate back and
front pieces in a 72 × 68 frame with a (36, 60) anchor. The central passage is non-solid and the player
sorts between the pieces. `environmentLandmarks.ts` draws the threshold with the active chapter palette.
`scripts/export_gate_art.py` exports the transparent frames, including city gates and garden wickets.

What Zampanò wears on his head (story/headGear.ts; the delivered world props `sand-bucket.png` and
`great-helm.png`, the code-drawn fallbacks in `src/core/assets/placeholders/headGear.ts`; one variant
each, palette-independent):

| key | size (px) | anchor (px) | what it is |
|-----|----------:|------------:|------------|
| `sandBucket` | 20 × 17 | (10, 8), its middle | 1.1: a child's red plastic sand bucket, **upside down** (its base on top, the rolled rim at the bottom), a yellow star sticker, the yellow handle hanging just under the rim. Knocked off at the slap it spins and lies on its side (rotated 90°) |
| `bigHelm` | 26 × 20 | (13, 10), its middle | 2.1: a crusader's great helm far too big for him, dull steel: flat top, eye slit with a cross-shaped nasal bar, breaths on the right cheek, rivets round the rim |

Both are anchored at their middle so they can spin. How they sit is data in the manifest:
`GEAR_FIT[key].rest` (px from his eyes to the anchor while it is pushed up: the lowest pixel
must stay 2 px over his eyes) and `HEAD_FITS` (where each skin's eyes are, per direction, and how
much lower they go when he sniffs). A replacement drawn to another size needs those two looked at;
`tests/headGear.test.ts` checks them against the delivered sheets (pushed up his eyes show,
slid down `STORY.HEAD_GEAR.DROP` px the rim covers them and the top still covers his head).

Texture names: `${key}_${variant}` (e.g. `tree_2`); characters: `${key}_${anim}_${dir}_${frame}`
(e.g. `zampano_walk_NE_2`).

## Ground tiles

Tiles are 32 × 16 diamonds (2:1), anchored at the top vertex. They are generated per zone from the
level `palette` (`grass_0..3`, `tallGrass_0..2` (32 × 21, blades poke 5 px above), `path_<mask>_<v>`
(16 edge masks: bit 1 = top-right neighbor is not path, 2 = bottom-right, 4 = bottom-left,
8 = top-left), `water_0..1`, `forest_0..2`, pollution overlay `dirt_0..3`, `fresh_0`, `exitRing_0`).
Story grounds add `floor`, `stone`, `sand`, `snow`, `deep` (animated), `wall`, `dock`, `carpet`, colored
per theme (`story/maps.ts`). Replacing tiles follows the same principle (register a texture under the same name); a file-based
tile set is not wired yet because tiles are palette-driven per zone.

## Sounds and music

Recorded audio lives in `assets/` (uploaded to `main`) and is bundled with the build, so it works
offline. Each file is wired in `src/core/audio/files.ts`, except the levels' own tracks (2 to 8),
wired in `src/core/audio/storyMusic.ts` and added by the story (the Green Zone test edition, which
has no story, ships without them):

| File | Plays when |
|------|-----------|
| `music/intro-music.mp3` | every reading screen: title, options, level and scene cards, the walk's briefing and score, the Professor's asides, the ending |
| `music/greenzone-music.mp3` | only while playing in the Green Zone: the 1.0 walk and the scenes of level 1 |
| `music/Level-2_SLY-Disco-Weapon.mp3` | while playing the scenes of level 2 (On the edge of dreams) |
| `music/Level-3_HM-Plenty-Good-Lovin.mp3` | while playing the scenes of level 3 (Venice) |
| `music/Level-4_CRI-Brother-Sister-(RM-Remix).mp3` | while playing the scenes of level 4 (The sea) |
| `music/Level-5_Casiopea-Space-Road.mp3` | while playing the scenes of level 5 (Zara) |
| `music/Level-6_Casiopea-Midnight-Rendezvous.mp3` | while playing the scenes of level 6 (The long winter) |
| `music/Level-7_Casiopea-Time-Limit.mp3` | while playing the scenes of level 7 (Constantinople) |
| `music/Level-8_The-Forest-Of-My-Heart.mp3` | while playing the scenes of level 8 (Back to the Greenzone) |
| `sounds/dog-bark.mp3` | Zampanò barks (arcade and story) |
| `sounds/food-collect.mp3` | a treat is eaten (TREATS +1); story pickups |
| `sounds/poos.mp3` | a poop (POOPS +1) |
| `sounds/pees-drop.mp3` | a pee (PEES +1); a marking adds a short chime |
| `sounds/pees-collect.wav` | pee charges refilled at a puddle or fountain |
| `sounds/water.mp3` | stepping into a puddle |
| `sounds/cat-meow.mp3` + `sounds/cash-after-cat.mp3` | a cat caught: the meow, then the cash; the cash also plays for coins |
| `sounds/ball.mp3` | a magnet ball appears |
| `sounds/alarm-greenzone-under-attack.mp3` | GREEN ZONE UNDER ATTACK starts |
| `sounds/siren.mp3` | loops (quieter) while the attack lasts; the fire in Constantinople (7.4) |
| `sounds/laser-eyes.mp3` | Bagnaskiz knocks Zampanò |

Leading silence is skipped automatically, and per-file loudness trims are in `config/` (audio.ts)
(`AUDIO.FILE_GAIN`; music: `AUDIO.MUSIC_FILE_GAIN`, which brings the louder level tracks down to the
Green Zone track's level: the difference of their mean volumes, `ffmpeg -i <file> -af volumedetect
-f null -`, as a gain 10^(-dB/20); a quieter track plays as recorded). To replace a sound, overwrite
the file with the same name (mp3 or wav). A level's music is its chapter's `music`
(`src/content/campaign/chapters/chN.ts`). All the music in the game is re-encoded (MP3 VBR, about
130 kbit/s: `ffmpeg -i <original> -codec:a libmp3lame -q:a 5 <file>`) to keep the app small; the
files as uploaded are kept in `assets/music/originals/` (not bundled). A new track: put the original
there and the re-encoded copy in `assets/music/` (spaces in the uploaded names become dashes). Every
level now has a recorded track, so the synthesized medieval loop (`src/core/audio/medievalMusic.ts`,
the `'medieval'` track) plays nowhere; its code is kept. Interface sounds (clicks, glitch
transitions, stars, jingles, game over, the `boom` under the band's big NOW!) stay synthesized in
`src/core/audio/patches.ts`.

### The One-Dog Band (story only)

Zampanò's One-Dog Band (docs/STORY.md) has its own sounds and drawings, all made in code on first
use and only in the full game (the Green Zone test edition has no story and ships none of them):

- **Sounds**: `src/core/audio/bandSounds.ts`, handed to the AudioEngine by StoryFlow
  (`addSounds`). The Echo Bucket is the first woof of `sounds/dog-bark.mp3` made hollow and low
  once decoded (`bucketBark`, pure; a synthesized woof plays until then); the pulley's ee-YIK, the
  trumpet's BAH, the chalk's skritch-ka, the pot's KLANG, the mail's chik-a-chik and the radiator's
  knock are synthesized (`core/audio/synth.ts`). They play at the SOUNDS level and are silent when
  sound is off. A recorded replacement: a file in `assets/sounds/` wired in `files.ts`, then the
  instrument's entry in `BAND_SOUNDS` made a `DerivedSound` that reads it, as the bucket's is
  (`from: <its name>`, `make: (d) => d` to play it as recorded, the synthesized sound kept as the
  `fallback` until the file is decoded).
- **The Book's close-ups** (the pads of the band's page, and the close-up over the walk when a
  thing is played): `src/ui/story/band/bandArt.ts`, one drawing per instrument plus the radiator
  (the pulley in 4 frames, the mail in 2, the rest in 1), and two moving parts drawn apart, the
  chalk stub and the pestle (`PART_REST`: where each rests on its drawing; the close-up lays it
  there, `closeUpArt`). A locked pad shows a ? and its level, no drawing.
- **On the stage**: `src/ui/story/band/bandWorldArt.ts` (the hoist and pulley, the trumpet raised
  and lowered, the chalk stub and Zara's account board, the pot with its crescent dent and pestle,
  the radiator, the pink note over a thing not yet played), placed by `story/bandThing.ts`. Each
  drawing's feet are its `WORLD_ANCHOR`; a delivered PNG would replace a `drawWorld…` function with
  the same size and anchor.

### The beat games' music (story only)

The beat games (4.1, 4.3) play their own accompaniment on their own beats, under the level's track,
which is held down while they run: `src/core/audio/beatSounds.ts` (`BEAT_SOUNDS`: `beatChant` a
plainchant voice on G3, `beatDrone` a G-D drone, `beatDrum` a galley drum, `beatCall` a horn on D4),
synthesized, handed to the AudioEngine by StoryFlow (`addSounds`, beside the One-Dog Band's;
`AddedSoundName` in `patches.ts`), so the Green Zone test edition ships none of it. The notes are
scores in `src/systems/story/beatScore.ts`: 4.1 the hymn *Veni Creator*'s plainchant melody, without
words (public-domain chant: the Liber Usualis, 1961, p. 885, as transcribed at GregoBase, chant
2923; `docs/STORY-SOURCES.md`), measured to the game's beats; 4.3 a horn call on the count-in and a
drum on every beat (invented). They play on the SOUNDS level, not MUSIC (they are the game's beat),
and are silent at SOUNDS 0. A recorded replacement: a file in `assets/sounds/` wired in `files.ts`,
then the sound's entry in `BEAT_SOUNDS` made a `DerivedSound` that reads it (`addSounds` takes
either), as the band's bucket is; every note is played at the score's pitch by its playback rate
(`pitchRate`, from the sound's own pitch), so a recorded chant note must be a G3.

## Title page art

`assets/starting-page-images/` holds the pictures of the title page and the level ends:

- `Zampano-Samemala-4.gif`: Zampanò over the title's buttons, **animated** (110 frames, about
  4 s, 1024 × 1536, transparent; `src/core/assets/titleAnim.ts`). The app bundles `app/Zampano-Samemala-4.webp`,
  the same animation as a lossless animated WebP (identical visible pixels and delays, checked
  frame by frame; 3.0 MB instead of 7.5 MB; made with Pillow: `save(..., save_all=True,
  lossless=True, method=6, duration=<the GIF's delays>, loop=0)`). Replacing the GIF means redoing
  that copy. The browser decodes its frames one after
  another (WebCodecs `ImageDecoder`: Chromium and the Android WebView) and each frame plays as
  soon as it is ready, so the dog moves about a second after the title appears. Every frame is
  cropped to the same box (the first frame's dog plus `TITLE.DOG_CROP_MARGIN`) and scaled to the
  title's size. Without `ImageDecoder` (Safari, the dev server opened over plain http on the
  LAN) the first frame stays still. The earlier `Zampano-Samemala-1.gif`, `-2.gif` and `-3.gif`
  (the portrait until the owner chose `-4`, which keeps its pose, place and timing) are kept,
  unused.
- `Retro-16-Bit Ivory Dog Sprite-3-4-front.png`: the first portrait (a still), kept, no longer used.
- `Youve_Been_Supervillained_Logo.png`: not on the title page; it snaps in at the end of every
  level, before the final info (`src/ui/screens/supervillainedScene.ts`).

They are scaled down in the browser to the exact size each screen needs, so replacing a file
(same name, transparent background) is all it takes; another GIF needs only its name changed in
`titleAnim.ts`. Tuning in `config/ui.ts`: `TITLE` (portrait, glitch, old-film look) and
`SUPERVILLAINED` (size, snap, flash, shake, glow, sprite burst, hold time).

## App icon and logo

`branding/` holds two sources, and `npm run android:icons` (the same script as `npm run
ios:icons`, `scripts/gen-android-assets.mjs`) builds everything else from them:

- **The app icon**: `app-icon-source.png`, the owner's logo (1254 × 1254 RGB): the mint-green
  brush strokes and tree on a solid dark purple, full bleed. The script reads the purple from its
  corners (#3E2846) and builds the Android square icon (the whole art) and round icon (the art
  clipped to a disc; the shape reaches 83 % of its radius), the adaptive icon (a foreground with the
  shape alone on transparency, cut from the purple by colour distance with its soft edges kept,
  inside the 66 dp safe zone of the 108 dp canvas, on the purple as the adaptive background colour
  in `res/values/ic_launcher_background.xml`), the web icons in `public/` (192/512 and the Apple
  touch icon: the whole art; the favicons 32/64: the shape cropped closer on the purple, so it
  reads at that size), the iOS app icon (1024, opaque, RGB without an alpha channel) and
  `app-icon.png` (the same 1024 square, for stores and documents).
- **The splash screens**: `logo.png` (the earlier blue shape on pure white, cropped to its edges;
  `logo-source.webp` is its original) gives the white Android splash screens and the iOS launch
  images with the logo in the middle.

To change the icon, replace `branding/app-icon-source.png` (a square 8-bit RGB or RGBA PNG, the
shape on a plain background that fills it, the shape clear of the corners) and run the command
again; to change the splash, replace `branding/logo.png` (the shape on white, cropped). The
previous `app-icon.png` (the blue shape on white) is kept in `art-archive/branding/`.
