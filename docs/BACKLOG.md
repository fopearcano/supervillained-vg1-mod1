# Backlog

What is known to be left, by kind, most important first in each section. Fixed items move to
`DECISIONS.md` (what changed and why); new findings are added here with the file and line that
shows them. Nothing here is a new feature idea: every entry is a bug that was observed in the
code, a structural cost, something a design document asks for, or release work. The game is the Godot
one (`godot/`) since the switch-over; the TypeScript game is kept under the tag `web-ts-final`. The last section, the
work list, holds what the Godot port found.

Last passes: the foundations cleanup (attempts, settings, transitions, Back button), the
backlog fixes (one confirm rule, Escape, keyboard mini-games, unknown saves, music helper) and the
open bugs fixed (long upright cards, the locks' frame clock, stacked bones, scripted spots inside
solid things, scene cleanup), then the mini-games finished and the owner's calls on them decided;
see `DECISIONS.md`.

Closed on 2026-12-13 by deciding the owner's calls on the mini-games (`DECISIONS.md`, "The
mini-games: the owner's calls decided for him"): MG-07 (which games can be lost; the beat games'
retry), the ladders' short climb, the rewards of the games that cannot be lost, W12 and W13 (the
word games' fail states and difficulty, what the letter means), B2 (mashing the bridge's drop), A1
(the bridge's sky), MG-08 and M1 (the beat games' music), O1's beat-game part (Zampanò on the beat
board), W11 (a game's objective after it), MG-09's layout part (the upright horse transport), and
the eight bullets of "What the reviews left as it is": the SQUIRE steady tapper, two emperors on
the bridge, the ladders on tall phones, `coin` and `star` together, the rumour's banner, views
under 192 px wide, views under 198 px tall sideways, a notice over a beat game's title. Found on
the way and fixed: the rumour's meter notice over its notes (a result is now applied as the end's
hold is over). Found by the review and fixed: SQUIRE's rowing's second tap after its last beat
reaching TRY AGAIN / GO ON (`STORY.MINI.RETRY_DELAY` 1.7), a double tap in the rumour counting
as a slip (a placement holds taps for `STORY.CHOICE_GUARD`), the beat figure standing still
through the count-in. Also done: the tug's painted layers reduced by area as the bridge's sky is
(they were drawn at half scale with nearest sampling, one pixel of four), and 6.2's pieces put in
the order the envoys give the offer in Villehardouin, obedience to Rome first (a reader of the
chronicle was counted a slip).

Closed on 2026-12-12 by the mini-game pass (`DECISIONS.md`, "The mini-games finished"):

- 1.1, the mini-game hints that said TAP to everyone: every game words its hints and its
  objective for the input in use (`MiniGame.touch`, `keyObjective`), again when that changes.
- 2.1, its word-games part: `ButtonPicker` picks with `tapHit`, the menus' rule
  (`INPUT.TAP_MARGIN`).
- Deferred 2 (as the list was numbered then), the mini-games: finished. What is left is the
  owner's, in "Mini-games: the owner's calls" below.
- 5.11, its mini-game part: `StoryScene.resize` lays a running game out again at once
  (`Step.resize`: `fit`, then `redraw`), under the pause too.

## 1. Confirmed bugs (not fixed yet)

Found by reading the code; each one is reproducible as described.

None open (1.1 was closed on 2026-12-12, above).

## Deferred by the owner

1. **Combat** (the fights of 2.3, 5.3, 7.2 and the BARK / SWORD / SHIELD modes) is a draft the
   owner has not played yet: no balancing or rework until then. Open question kept for that
   pass: shield by gesture is a pulse (one blow), shield by key a hold (`walk_step.gd` →
   `Combat.raise_shield`, `godot/src/story/walk/`).
2. **The Professor in the dream?** The owner has not decided whether the Professor (Alex Bearder)
   appears in the dream. If he does, `Barbero_Medieval_8_Directions_Game.zip` (in `zips/`: him in
   medieval dress, eight directions, seven actions: idle, walk, run, sit, talk, eat, drink) is ready to integrate like his modern delivery
   (`godot/src/core/assets/professor_character.gd`, `ASSETS.md`); until then it stays out of the game.

## Mini-games: the owner's calls

Decided for the owner on 2026-12-13 (`DECISIONS.md`, "The mini-games: the owner's calls decided
for him", subsections 1 to 6): the beat games offer TRY AGAIN / GO ON when lost and play their own
music with Zampanò on the board; the games that cannot be lost pay less when played roughly; a
game's objective goes with it; 5.2 is a climb of 99 rungs; a mashed bridge drop waits longer;
the letter (5.4) pays by how the whole of it reads; the view keeps to the sizes the layouts are
made for. What is left: the art, which the owner makes, and the notes below. The ids in brackets
are the mini-game survey's.

1. **Painted art for the beat games' and the boat's boards** (MG-09). Specified in `ASSETS.md`
   ("Wanted: the mini-games' painted art"), waiting for the owner's Pixel Lab pass; until then
   drawn in code: the beat games draw plain boxes over the stage (the track, the hit frame, the
   `banner` prop), the boat's scene is drawn round the delivered `golden-horn-skiff.png` (the
   upright transport's layout was fixed on 2026-12-13: its door whole, the skiff tying up at its
   rope; `DECISIONS.md`, subsection 1).
2. **Zampanò's poses in the games** (O1, X5). Specified in `ASSETS.md` (row, raise, climb, pull,
   haul; Watson's bail), waiting for the art. Today the beat games show him on their board in his
   own sheet's frames (4.1 marches on his walk, a step for each beat struck; 4.3 sits with an oar
   drawn in code and pulls a stroke for each beat struck: `godot/src/ui/minigames/beat_figure.gd`); the boat
   sits him rowing (`sit`, E) with an oar drawn in code; the ladders use his walk facing up (N);
   the tug in the boat (7.1) sits him rowing too (`sit`, E, an oar drawn in code), the tug at the
   breach (7.7) uses his run (E); the bridge his idle, turned NW or NE for `HAUL_LEAN` 0.25 s
   after a haul. None is an animation made for its game.
3. **Notes left open** (each said in its subsection of `DECISIONS.md`):
   - `?as=bagnaskiz`: the stage's emperors (7.3 Alexios III, 7.6 the usurper, 7.9's crowned toll
     and the hold's fight) still wear the player's sheet, `bagnaskizEmperor`; only the flying
     bridge gives Mourtzouphlos another face (`bridgeEmperor`: the crowned `king`). The stage would
     need a face with the toll's `eat` clip, which `king` lacks (subsection 5).
   - Windows under 192 x 310 device px upright, or with a short side under 198 held sideways,
     still give smaller views; nothing is made to fit there (the boat's keyboard caption wraps
     under 184 px wide, the bridge's < HAUL overflows its zone under about 186; subsection 1).
   - Near the top of 5.2's wall a stone can still start above the parapet, over drawn masonry,
     as with 16 rungs (subsection 4).

## 1b. Next gameplay pass (found or deferred in gameplay passes 1 and 2)

Done in round 2 (`DECISIONS.md`): the tips queue, the hide ring, goal names on one line, walking on
the spot against walls, the facing flicker, the sideways view.

1. **Green Zone, after playing**: the ambush timings (§5.3), the attack's grace (`ATTACK_GRACE`), surge
   stains as cleaning targets, the ball's magnet arming time. Hunger, the RUN meter and the pees are
   the owner's numbers now (played on a phone); a treat's worth (6 of the bar) was kept as it was.
2. **Level 1 scene fixes, after the owner's rewrite of the story** (the owner: later, once the
   story has been redeveloped): 1.1's bucket starts down then lifts at once
   (`godot/src/content/campaign/chapters/ch1.gd`, `stillT` starts at 0); the lecture lines in 2.3 (and the Professor's at the opening of
   the new 1.2) go by while the leader walks (the leader should pause); a `guide` walk option for
   1.3's hedge gap and the lull walks (3.3, 7.8; 2.2's has its arrow, `places`). 1.2, 1.4 and 1.5 were rewritten by the owner
   (save version 3, `DECISIONS.md`); the dog bed is the owner's art now; still to come from the
   owner: a verdict on the dream's hold at the end of 7.9 (fights, +10
   Supervillained each, until 90): the full playtest with the first choices reaches 7.9 at 95, so
   it is met only after poor choices.
3. **Phone UX**: done (the resting joystick, CONTROLS in the Green Zone's pause, confirmations before
   RESTART / SKIP SCENE, and, on the owner's word, before QUIT TO TITLE and RETRY too).
4. **After the owner's Green Zone tuning** (`DECISIONS.md`): the droplets' arc on the PEE button is
   local constants (`_DROP_GAP`, `_DROP_ARC` in `godot/src/ui/touch/touch_buttons.gd`): move them into the config
   (`godot/src/config/config.gd`) when the HUD block is made. A
   circle of 7 treats can never keep its bones `TREAT.MIN_SCREEN_GAP` apart (one of its seven steps
   always runs nearly up the screen), so a 7 drawn is laid as a 6 (the Green Zone's park never had
   one): drop 7 from the circle sizes in `TREAT.GROUPS` (the random draws change, so the whole park
   moves) or lay a 7 a little wider. The owner's call.
5. **Movement numbers still written in the code**: terrain speeds (0.85 / 0.8 / 0.7), the stick
   magnitude for a full walk (0.55), the fetch speed, the knockback decay, the squash spring and the
   camera sway. Move each into `godot/src/config/config.gd` when it is next tuned (then `npm run record-config`:
   the config lock's golden, named in the commit and in `DECISIONS.md`).

- **The walks' arrow, small things** (2026-12-28; every walk's, seen as the follow walks got theirs): its direction is right from
  the middle of the view, but it stands higher or lower on the edge than whoever is just off the side (its height is the sine of the
  angle times the view's, then kept in: 3.1's Pierre 64 px under it); in 3.1 it can lie over the bell's CLONG.; with OPTIONS > WORLD:
  GLOBE a target some twenty tiles up the screen gets an arrow that points down (the dome's drop is added to a place out of the
  view). `godot/src/systems/story/goal_pointer.gd`, `WalkStep._draw_goal`, `godot/src/content/campaign/chapters/ch3.gd`.

## 2. Remaining structural problems

None blocks work; fix each when the code around it is next changed.

1. **The GLOSSARY and COUCH cards copy their close logic** (Escape / Back, the guard, a continue
   key, a tap outside the card or within 6 x 5 px of CLOSE; `godot/src/ui/screens/glossary_scene.gd`,
   `couch_scene.gd`). The choice wheel now picks with the
   menus' `PickList` and tap rule (`DECISIONS.md`, "The dialogue's choices take taps as the
   menus do"), and so do the word games' buttons (closed 2026-12-12, above).
2. **The art deliveries are committed as zips in `zips/` (about 800 MB)**, as delivered
   (`DECISIONS.md`, sprite updates). Every clone pays for them; Git LFS or release attachments
   would keep the history smaller. Owner's decision.

## 3. Specified but not implemented

From the design documents (`docs/history/SPEC.md`, the VG1 PDFs as summarised in `DECISIONS.md`).

1. **The optional Jack race ("honour against craft")** from the VG1 design is not implemented
   (`DECISIONS.md`, "Interpretations where the PDF leaves a choice").
2. **The shop**: coins are counted and saved for it (`Records.add_coins` in
   `godot/src/core/state/records.gd`, the story's purse) but the SPEC (`docs/history/SPEC.md`) keeps it out of scope
   for now.
3. **Tiled import** for levels, as the SPEC put it (`docs/history/SPEC.md` §4: the loader reading Tiled maps): not
   implemented, out of scope. The maps are edited in Tiled through the tools instead (`npm run tiled:export`,
   `npm run tiled:import`, docs/TILED.md), which write the game's data files.
4. **The art from ChatGPT** (`DECISIONS.md`, "Art from ChatGPT, maps by Claude"): no art is made by
   code any more. The big city's 93 kinds of building show as plain labelled blocks
   (`godot/src/core/assets/placeholders/building_art.gd`) until their drawings are delivered (the zone
   `ch07_constantinople`'s `buildings` atlas in both banks; ASSETS.md); then `godot/tests/unit/test_clear_near.gd`
   (`npm test -- clear_near`) measures 7.9's Aleaume and lamp on the drawings (it fails until it is changed to) and 7.9's start
   is looked at again. The rest of the code-made art (the list in that entry: the exit thresholds,
   the kit, the band, the mini-game boards, the terrain atlases, the vibrant recolour, the gates,
   eleven world-prop strips, the supporting cast and combat sheets...) is replaced level by level,
   starting with level 3 (Venice), whose brief is ready (section 7: what is still to do, level by
   level).

## 4. Story revisions awaiting direction

The story is `docs/STORY.md` (canonical) and `docs/STORY-SOURCES.md`; the cleanup changed none of
it. When a revision comes, change together: the chapter scripts (`godot/src/content/campaign/chapters/`), the
maps they use (`godot/data/maps/`), `docs/STORY.md`, and, if saved scene ids change meaning, a
new save version with a migration and its test (CLAUDE.md, "Saves and progression").

Announced by the owner, to come: the story and the dialogue rewritten, the gameplay and the level
design improved, starting from Level 1, which defines Zampanò (bullied by Bagnaskiz's band, filled
with history by the Professor, his human dad, and hopeless with girls). **Santina's part (1.4)
has been changed** (Gomona and Menomale, the ball he runs off with; save version 3). The Green Zone walk got the band's ambush and more treats first (see
`DECISIONS.md`).

**Who wears armour, and where.** The owner's decision: in the dream (levels 2-7) the cast wear
their armour throughout, on the stage and in the dialogue portraits: Sbrimbrulòn, Confusione,
Jack, Watson (a Venetian sailor, 4.1, 4.2, 7.4) and Santina (a woman on the walls of
Constantinople, 7.3), whatever the script names (`dream_costume` in `godot/src/systems/campaign/costumes.gd`); plain on
the lawn and in the study. Bagnaskiz keeps his dream faces (the marshal, the emperors) until his
announced redesign. For the story rewrite: the armour carries a crusader's red cross, also on
Watson the Venetian and Santina the Greek woman; and in 2.3 Jack, who wants the armourer's things,
already wears his own.

**The city is the same stage before and after the fire and the sack** (`city`, the big
Constantinople: `DECISIONS.md`, "The big Constantinople"). Two of the lines that pointed at things
the stage did not show are answered: 7.9's "AN EMPTY PEDESTAL" (the bronze Hercules is swapped for
its pedestal as 7.9 starts, `World.replace_building`) and 7.4's "A PALACE BY THE SEA" (the
Boukoleon stands on the sea wall with its harbour). Still open: Niketas's house stands whole in
7.8 and 7.9 though 7.5's woman says it has burned (a burned drawing of it, swapped the same way,
or the line kept as it is; the owner's call), and the fig tree 7.4 names in his courtyard is left
out of the map on purpose (7.5's woman finds it gone).

## 5. Polish and release

0. **Before the final release: switch off SKIP SCENE** (`DEV.SKIP_SCENE = false` in
   `godot/src/config/config.gd`, one switch for both pause menus; then `npm run record-config`), as the owner asked.

1. **OPTIONS > ART is a temporary testing option**: the owner chooses between the current
   environment art and the vibrant recolour (`DECISIONS.md`, "Vibrant environment art on
   trial"), on a device. Since the Vibrant art and 8 directions pack, VIBRANT (NEW) is what fresh
   settings start with, and both banks carry the pack's terrain art; CURRENT stays one press
   away. Once the owner settles it: the chosen bank becomes `godot/art/environment-ink/` (the other moves
   to `art-archive/`), the ART row, `Settings.new_art`, `?art=` (`--art=` on the desktop), `npm run screens`'
   `--art=new` and the second bank in `godot/src/core/assets/environment.gd` go, and
   `docs/screens/environments/` keeps one set. A saved `newArt` is then
   simply ignored (`load_settings` keeps only known fields), so no migration is needed. One thing
   to look at when choosing, now that VIBRANT is what most players see: in Champagne the vibrant
   bank's tall grass (`tallGrass_0..2`) is not the meadow's purple, so each tall-grass tile shows as
   a diamond of its own: olive in `ch02_road` (2.3's `road` and `farms`), dark teal in
   `ch02_darkwood` (2.2's `fair` and `tourney`, 78 tiles on the tourney field). The current bank's
   is the meadow's purple; the atlas frames are the vibrant recolour's, unchanged by the pack.
2. **Watson's art**: his four diagonal views are drawn now (the Vibrant art and 8 directions
   pack; before, the diagonal rows reused the side profiles). Still to check on a device: the pack
   kept his delivered straight and side frames, and armoured Watson's clips were not drawn at one
   scale (walk 27 px tall against plain Watson's 25, idle 22 against
   26, run, sniff, eat, fetch, bark and sit likewise 10-15 % smaller), so he would grow when he
   starts walking. Visible now that he wears it in the dream (4.1, 4.2, 7.4: he follows Zampanò
   in 4.1 and 7.4); the next delivery should draw every armoured clip at plain Watson's scale.
3. **The Green Zone ambush needs playing by a person**: its numbers were set by eye and checked
   by scripts, not by play. Timings in `AMBUSH` (`godot/src/config/config.gd`: how often the voices come, the
   fright's length, six poop piles, the grace before Bagnaskiz comes back, where they rush in
   from and how fast, the big NOW!'s timing, and his bark-back (2026-12-14: `BARK_BACK_*`,
   `SCARE_MIN`; measured by script, three barks at the cooldown end the fright in about 1 s with 1
   or 2 piles instead of 6: maybe too kind)); where it starts and springs (25 % / 50 %) and the
   lines in the level data (`LEVEL_1.events.ambush`, `godot/data/levels/level1.json`). The voices are barks until recorded lines
   exist. The doubled treats (88) mean up to about 12 poops for a dog that eats everything on the
   road: worth feeling on a phone.
4. **Android release signing**: `npm run android:release` signs with the port's key, committed in the repository
   (`godot/keystores/port-debug.keystore`, used by `scripts/godot/export.sh`). A store upload needs a
   real upload key, kept out of the repository.
5. **Application id** `com.zampano.supervillained` is marked as a placeholder in `DECISIONS.md`
   (M6); fix it before the first store upload, since it cannot change afterwards.
6. **APK size** (the release APK about 137 MB, 64-bit and 32-bit ARM; the Green Zone edition's 63 MB; the debug
   APKs, 64-bit only, 113 MB and 39 MB in phase 17): mostly the recorded music (`godot/art/music`: 9 tracks, about
   40 MB) and the cast. The Green Zone test edition ships two tracks.
   **Memory**: the twelve men's atlases are loaded at boot and stay resident (about 85 MB
   decoded as measured in the TS game, DECISIONS.md "The human cast at 120 px"). If a phone struggles, load a level's men
   while its level card shows (the stage must still find them ready: it builds actors
   synchronously), and keep the locks' stepped runs independent of load timing.
7. **Device checks**: `docs/PHONE_TESTS.md` is the list to play through on a phone before handing out an APK (Back
   on every screen, the background, turning the phone, every mini-game, the rumour (6.2)); play through once on a
   device also double taps on QUIT / SKIP / CONTINUE and turning or resizing while paused. The owner confirmed Back on
   an installed build of the TS game; the Godot game's list is his to play (docs/godot-port/STATUS.md, phase 17).
8. **The committed screenshots in `docs/screens/`** are the Godot game's since the switch-over (the TS game's stay
   under the tag); regenerate them after visual changes (`npm run screens`) and look at them.
9. **Gameplay feel and balance are not covered by any check.** The playtest proves every scene
   can be finished by the autopilot, not that it is fun or fair at human speed.
10. **OPTIONS > WORLD is a trial** (`DECISIONS.md`, "The curved world, a trial"): the owner tries
    FLAT / CURVED / GLOBE on a phone. Check the frame rate on a slow device (the ground shader
    runs on every pixel) and the known approximations (sparks a few px off at the corners, wall
    steps, the void at the top corners of a map). Then keep it
    (tune `WORLD_CURVE`, maybe one look) or remove it: the row, `Settings.world` (a saved value is
    then ignored, no migration), `?world=` (`--world=` on the desktop), `Sv.world()`,
    `godot/src/core/stage/world_curve.gd`, `godot/src/core/render/filters/curve_filter.gd` with
    `godot/shaders/curve.gdshader`, `godot/src/core/math/curve.gd`, the effects' `ground` and the popups'
    `ground_y`, `World.stand_layer` with `Standing` (the flames), the lock
    captures `gz-walk-curved` and `story-3.4-globe`.
11. **Sideways play (OPTIONS > LANDSCAPE) needs a phone**: every screen was checked in screenshots held sideways
    (the TS game's at 860 x 400, 915 x 412 and 1024 x 768; the Godot game's with `npm run screens -- --landscape`
    and `--size=WxH`), not on a device. Turn a phone with auto-rotate on and off, with the
    row ON and OFF, during a walk, a dialogue, a mini-game and a pause; and with CONTROLS > HAND:
    LEFT. Known rough edges, small, seen in the sideways captures and left as they are (a running
    mini-game is now laid out again at once, closed 2026-12-12, above): on the 4:3 tablet
    (341 x 211) the Green Zone's Level box goes to the bottom middle and can cover a dog walking
    there (`g-ambush-rush`, `m4-attack-title`), and the world can put the goal under a round
    button (1.1's ivy gate under BARK, `c1-walk`); pickups can pass under the objective's lines at
    the top (3.4, `world-3.4-*`); two in-world shouts can land on each other (`c7-doorway`: GOLD!);
    in a costly choice the two choices and the dialogue take the bottom half, so the speakers stand
    in the top strip under the HUD (`p-costly-choice`).

## 6. Level 3 (Venice) and the art briefs

1. **The autopilot leaves most kit pieces where they lie**: it follows a knight's scent only within
   `STORY.KIT.SCENT` 7 tiles, and then only with the chance `STORY.PILOT.FORAGE.KIT_FOLLOW`, so a
   playtest finds neither of level 3's (9 of 12 over the whole campaign: the new Lido hides the
   lance where its route does not pass). That is the pilot's choice, not a bug: `npm run
   smoke -- kit` proves level 3's two pieces (3.2's surcoat, 3.4's lance) are hidden by their walks
   and found where they lie. Other levels' pieces could join its list (`PIECES` in
   `godot/src/automation/smoke_band.gd`).
2. **The `venice` apron north of the stage** is a flat pale plain of wall ground (its fill) until
   `wallBase_0` (and the zone's other frames) are delivered (the first delivery, 2026-12-15, did not
   bring it: it is a wall block, a later kit); the khaki of that plain also shows along the edges of
   the '%' masonry. The apron's galleys sail only on open sea (`APRON_OPEN_SEA`), never up a canal
   run out past the edge, and no two within `APRON_GALLEY_GAP` (3) tiles of each other (2026-12-15:
   pairs were drawn into each other; `godot/src/systems/world/apron.gd`).
3. **Smoke, screens and lock with the landmarks and band supplements** once something is
   delivered: the `buildings` supplement of `ch03_venice`, the zone's props and backdrop and the two
   kit pieces of `BRIEF_STRIPS` came with the first delivery (2026-12-15) and are in the smoke, the
   screens and the locks since; the `landmarks` supplement and the band's strips are not delivered
   yet, so they are covered only by unit tests, the importer's `--self-test` (with
   `godot/tools/check_import.gd`) and the builds.
4. **Briefs for the other levels** can reuse `scripts/art/` (the catalogue format, `brief_pages.py`,
   `import_brief.py`, `brief_overview.py`), written for level 3 / `ch03_venice` today: the constants
   `BRIEF` and the zone in the scripts, and the importer's floor-design step (`FLOOR_PLAN`: level 3's
   `scripts/venice/plan.py` and `write.py`; the city's would be `scripts/city/`).
5. **The briefs the catalogue only lists**: `hound`, `tear`, `mask`, `halo` and the HUD icons
   `hudTear`, `hudMask`, `hudHalo` (`target: "other"` in `docs/art-brief/level3/catalogue.json`)
   wait for briefs of their own, which do not exist yet; the importer refuses them meanwhile.
6. **Floors and terrain cells come back one PNG a cell**: a band strip may now be delivered whole,
   but a floor or terrain sheet may not (a sheet's cells cannot be found reliably in a drawing laid
   out freely). The sheets print each cell's whole key, and the short names are accepted.
7. **Closed at the switch-over: the main JS chunk's size warning** (the TypeScript game's bundle, gone with it).
8. **Closed 2026-12-14, the owner's call: soften 3.4's follow** (`DECISIONS.md`, "3.4's follow
   softened"). Every CRUSADER catch was the seller walking the dog into the guard's cone as the
   guard stopped facing the road; the seller now waits at the edge of the guard's beat for his back
   and hurries across (`followLeader`'s `waitForGuards`), and a catch puts both back at the last
   checkpoint the seller passed (`checkpoints`, `godot/src/systems/story/follow.gd`). 3.4 at CRUSADER, seeds 1-8,
   alone and with level 3 whole: no restart. Checked again with the screens and the locks at
   `492c603` (DECISIONS.md, "The owner's three calls closed"): level 3 at CRUSADER, seeds 1-4, no
   restart; the whole campaign at KNIGHT, 3.4 85 s (from 83) with no restart; the lock baselines
   recorded again. Left as it is: the fares errand (3.2) knocks the autopilot down once.
9. **The city's block labels keep their codes** (level 7's `label_words` in
   `godot/src/core/assets/placeholders/building_art.gd`, cut mid-word on a narrow block): only level 3's blocks were given names in whole words, so the city's pixels and its
   locks do not change; its blocks go as its drawings arrive.
10. **Closed 2026-12-14, the owner's call: no in-game credit for OpenStreetMap** (DECISIONS.md, D14).
    Level 3's plan took one coastline (the Lido's outline, `scripts/venice/osm/lido.json`) and a
    handful of anchors from OpenStreetMap; nothing of it is fetched or loaded by the game. The
    repository keeps its attribution, "Map data © OpenStreetMap contributors (ODbL 1.0)"
    (`scripts/venice/osm/README.md`, `lido_trace.py`, `plan.py`, docs/VENICE.md; the TS game's `venicePlan.ts`
    had it in its header), as it is; the shipped game shows none (no line in the GLOSSARY, no credits page).
11. **Closed 2026-12-15 by the first delivery: every kind level 3 places is drawn**, so none of its
    blocks shows and no label is drawn (`godot/tests/unit/test_venice_plan.gd` now holds the label rules on the
    blocks still undelivered: none today).
    What was written here before: **Level 3's labels no view reads whole** (the TS game's `venicePlan.test.ts`, now
    `godot/tests/unit/test_venice_plan.gd`, "their buildings'
    labels": a label's pixel counts where its own block is drawn last and where the camera can bring
    it below the HUD: `World.walkableBounds(4)` grown by `CAMERA.BOUNDS_MARGIN` and, at the top, by a
    story stage's reach past it, `CAMERA.STORY_TOP_REACH`, less `STORY.GOAL_POINTER.VISIBLE_TOP`
    along the top and `VISIBLE_BOTTOM` along the bottom). Since the owner's call of 2026-12-14 (the
    camera goes past a stage's top by the HUD's band and a margin, DECISIONS.md, "The story camera
    past a stage's top"), the Arsenale's gate (ARSENALE GATE) and its shed (SHED, on its roof) read
    whole, as do four of Saint Mark's walls that did not (one `smWallE`, three `smWallN`), and Saint
    Mark's apse reads whole back under its eaves (APSE; its walls' lowest rows, the `low` placement
    the old reach needed, are gone). 51 of the 56 named labels read whole (45 before); the other 5
    are hidden whole, none in part:
    - behind blocks (no camera reach changes these): the canonica's (`sanMarcoCanonica`, walled in by
      the Basilica and the palace, a strip of roof showing: no wall or roof placement on the block
      reads) and one of the two galleys moored side by side at the Molo (`vGalleyI` at (24, 54),
      behind the other; its walls' lowest rows, tried, show in part);
    - at `stMarks`'s back corner, where the stage's top and left edges meet: two `smWallE` (at (0, 0)
      and (4, 0)) and one `smWallN` (at (0, 2)). Those walls are 112 px tall: their WALL, under the
      eaves, stands above anything the camera brings below the band. Their lowest rows are behind
      the next wall in front, and a placement is per kind (the same kind's other walls read whole
      where they are).
    Of the 36 HOUSE labels, 9 lie where no view shows them whole below the HUD: 3 at `venice`'s back
    corner (the Arsenale's quarter, `vh3x3b` (0, 0), `vh4x2b` (3, 0), `vh4x2a` (3, 2): their roofs,
    where every house has its HOUSE, above what the camera brings below the band) and 6 past its left edge by the
    Piazza's west end, where the sides keep their old stop (two of them in part, whole as far as they
    show). Of the other 27, 22 read whole and 5 are partly hidden by a block in front (one behind San
    Zaccaria at about half, four at about 90 %). What would show the rest: the plan moving those
    blocks in from the stages' corners and edges, or their drawings. The camera's reach is in the
    screens (the environments, the exits, the story scenes upright and sideways) and in the lock
    captures since 2026-12-14 (DECISIONS.md, "The owner's three calls closed"); what stays open here
    is those 5 named labels and 9 houses.
12. **A building at x4 shifted far on its canvas is called another footprint**: a drawing at x4
    shifted 16 px or more (4 px at 1:1) so that a side corner is cut by the canvas's edge is taken
    at x4 by `exact_misfit`, then held by the corner check as "Redraw: wrong footprint" (its cut
    corner reads 4 px or more off the diamond): the drawing is right and its canvas is not. Up to
    12 px across and 8 px up it comes in as drawn (DECISIONS.md, "Level 3's rooms"). The report could
    name the cut canvas, or the drawing be put back by its other corner. A ChatGPT canvas is an exact
    multiple of five frames only, so it is mostly a hand-drawn delivery's case.
13. **The first delivery's redraws** (`zips/Venice_Art_Complete.zip`, 2026-12-15; DECISIONS.md,
    "Level 3's first delivery"). Imported, in the game, and wrong in the drawing itself: a chat of
    the kit gets each key's sentence below with its worklist entry (`chatgpt/WORKLIST.md`), and the
    zip comes back as `zips/Venice_Art_NN_redo1.zip` (the redo replaces the drawing in the game).
    - `vHullOnStocks` (major): the hull floats tilted like a banana, the blocks hang under it. Redraw
      it lying level along the box's long diagonal on squat timber blocks on the ground, the lower
      strakes planked, the upper ribs bare, a few slanting props and one ladder; nothing in the air.
    - `smPier` (major): reads as broken (a jagged top, an arch snapped off). Redraw it whole: a
      clustered pale-marble pier to the top of the box with a clean carved capital, a short smooth
      arch toward the upper left ending at the box's edge, one lamp on a straight chain.
    - `sanGeminiano`: a pink smudge where the apse should be, a roof in two planes that do not meet.
      Redraw it broad (its words were changed to fit its 4 x 3 footprint): one straight roof whose
      ridge runs from the middle of the wide left wall back to the upper right, a semicircular apse
      under a half-cone roof on that wall, a side door and two small windows on the short right wall,
      a bell-gable at the ridge's far end.
    - `sanMarco`: mushroom-cap domes. Low half-spheres inside the rims of short drums, plain brick red
      or lead grey, the middle one larger; the two loose sticks on the roofs removed.
    - `vBannerBlue`, `vBannerGreen`, `vBannerRed`: blotchy crosses, the red pennant reads white. A flat
      field of the colour, a clean cream cross two game pixels thick, a pennant a fifth of the pole's
      height, a solid dark outline, no dithering.
    - `smApse`, `smWallN`, `smWallE`, `smCiborium`: no gold. The apse's half-dome, the saints' band on
      both walls and the altarpiece in the palette's gold (`palette.accents.gold`, now in their image
      prompts); on the apse, Christ in a dark robe with a pale face and hands.
    - `galley_1`: the masts cut to stubs. Two full masts to the top of the box, each with a long yard
      lowered at a slant.
    - `vGalleyI`, `vGalleyJ`: read as cargo hulls. A row of oars raised at a slant on the near side, a
      spur at the bow at the waterline, a fighting platform with a rail at the stern.
    - `kitSurcoat`, `kitLance`: the cross does not show; the lance reads as a fish bone. A folded white
      surcoat with one bold red cross; one straight ash shaft with a dark iron tip and a small
      red-and-white pennon, no side spikes.
    - `arsenaleGate`: no crenellations, the slip roofs rest on the wall. Square merlons along the top,
      the slip roofs set back to rise behind the wall.
    - Cosmetic, only if a redraw round happens anyway: `tent_0` (plain off-white canvas, a small red
      cross on the door flap), `vh3x3b` (its roofs slope down toward the court and the street, not
      open like box flaps), `vine_0` (leaves on a low trellis with visible posts), `smPierCut` and
      `forestTree` (looked at only).
14. **The first delivery's nits left in the game** (2026-12-15): the transports at anchor have no
    mooring lines; the backdrop is rarely seen (only through the stages' holes); the lance hides by
    the water at the Lido's NNE tip (item 1: it is where the camp's road ends); the current bank's
    teal floors under the drawings are the bank's look, by design; 4.1's `sailingQuays` (zone
    `ch03_venice`) still shows the zone's older frames that were not in this delivery (`wallBlock_0`
    / `_1`, `house_0` / `_1`, `column_0`, `statue_0`, `table_0`: a later kit).

## 7. The art to come, the next maps and the park (after the level 3 pilot)

The owner's way of working since the pilot: the maps are coded for walking round, exploring and
action, on the real places where they are known; the art is drawn by hand from a brief and never
by code (`DECISIONS.md`, the sections of 2026-12-14). Level 3 is done that way; the rest is not.

1. **Level 3's art brief is ready for its artist**: `docs/art-brief/level3/` (README: the rules, how
   to deliver and the priorities, **first** 159 keys, **next** 87, **later** 253; `catalogue.json`,
   506 keys; a page per key; the three stages' overviews). The first delivery came on 2026-12-15
   (`zips/Venice_Art_Complete.zip`: 83 drawings, every building and ship the stages place, the
   props, the backdrop, the surcoat and the lance; `IMPORT.md`: 416 of 499 still missing, the floor
   tiles, wall blocks, edges, band strips and 4.1's dressed ships among them); its redraws are
   section 6.13. A delivery goes in by CLAUDE.md's "Art from the brief (a delivery)", then a look at
   4.1's quays (item 2).
2. **What 4.1 needs** (the level 3 design's "What 4.1 will need"):
   - `sailingQuays` (`godot/data/maps/sailingQuays.json`) is drawn with the `ch03_venice` zone: every
     frame and floor level 3's delivery redraws (`wallBase_0`'s masonry too) changes its look as well.
     Look at it after each delivery (`npm run screens:environments`, `npm run screens -- cutoff`, the
     lock's `story-4.1`).
   - **The dressed ships**: the six `...Dressed` kinds (`godot/data/buildings.json`: shields
     on the rails, red-cross pennants, the horses aboard, the doors shut; October 1202, the
     departure) are in the catalogue and placed nowhere, on purpose: 4.1 places them when its stage
     is planned the level 3 way. Level 3's plain ships are the summer of 1202 (nothing loaded).
   - **ROPEWALK**: the state ropewalk (the Tana) is of 1303, not yet there in 1202. 4.1's card
     (`ch4.gd:52`), Watson's line (`ch4.gd:90`) and a comment (`ch4.gd:99`;
     `godot/src/content/campaign/chapters/`) name it; the design suggests ROPEMAKERS' YARD (rope was made in private yards), drawn as open-air
     sheds, not the long Tana. A story text change: the owner's call, then docs/STORY.md.
   - **The two columns of the Molo**: LIKELY in 1202 (raised under Doge Ziani, 1172-1178, by
     tradition), as plain shafts without the lion and Saint Theodore (later). Left out of level 3
     (D8); 4.1 may raise them on the Molo of its own stage.
   - The fleet sailed from the Lido's port in October 1202: 4.1 could later use the `lido`'s jetties
     and the ships at anchor.
3. **The next levels' maps**, each the level 3 way: a plan on the real place where one is known
   (Zara, `zara`, `zarawalls` and `zarastreets`, and Constantinople first, as the owner asked; the
   big city is planned on the real one by `scripts/city/`, but its 93 kinds have no brief yet and
   show as labelled blocks), written by a script, never by hand (`scripts/venice/` is the model:
   `plan.py`, `write.py`, both banks' floor designs); a test as `godot/tests/unit/test_venice_plan.gd` (every
   marker and place reachable, no man covering a dog who speaks or another man, the scripted
   lines clear); the level's scenes smoked and played (its action time at least 150 s); then its
   art brief from `scripts/art/` (section 6.4), and the code-made art of that level (`DECISIONS.md`,
   the art's section of 2026-12-14, "What is still made by code") replaced as it is delivered.
   Every other story stage (30 of the 33 in `godot/data/maps/`, the Green Zone's aside, the errands' included: all
   but `venice`, `stMarks` and `lido`) is still as it was.
4. **The Green Zone's park (1.0), redesigned**: the owner asked for it after the pilot. The park of
   `godot/data/levels/level1.json` coded the same way (its paths, places and props for walking round,
   exploring and the walk's action; its art from a brief), the walk's rules as they are unless the
   owner says otherwise. It changes every `gz-*` lock capture and the title's park, and the test
   edition's files (`godot/data/green_zone_edition.json`, `python3 -I scripts/godot/edition_filter.py`,
   `npm run smoke:greenzone`). Not started. The redesign
   may want the story's camera reach past the stage's top (`Camera.top_reach`, `CAMERA.STORY_TOP_REACH`,
   DECISIONS.md, "The story camera past a stage's top"): the walk keeps its camera inside the park's
   bounds today, its own HUD over the top of the view; giving it a reach is one option of `World`
   (`top_reach`), from its own HUD's band (`godot/src/ui/hud/green_zone_hud.gd`).

## Work list (since the switch-over to Godot)

Improvements and bugs found during the Godot port (docs/godot-port/). The port kept the game as it was, bugs included,
so anything a port session would have liked to change waited here; now that the game is free to change, each waits
for a session. One entry each: what, where (the Godot file), the phase of the port that found it. Names are written as
the TypeScript game had them (the Godot files mostly use the same names in snake_case); "the TS" is that game, kept
under the tag `web-ts-final`, which the port reproduced. A fix that changes what a fixture or a lock records
re-records it on purpose and names it in the commit and in `DECISIONS.md` (CLAUDE.md, "Fixtures are frozen goldens").

Left out when the list became the work list (they concerned only the TS game or the port's TS-side tools, both gone):
the TS's typing of `insideDiamond` and `clearRun`, `areaDownscale`'s fractional sizes (Godot's are ints), the TS
manifest's stale comments and copied tables, `titleTexture`'s loop, the plain-object lookups (`blockTint`, `speakerOf`
and the others), the data dump's stale check, the TS sprite viewer and its wall-clock captures, `BAND_ART.mail`'s
cache, `followLeader`'s repeated read, the TS story smoke's "ok", the TS environment captures' hidden dialogue, the TS
screenshots' staleness, the frozen TS game's brief strips.

- `rgba`'s parse cache key is `hex + a` with no separator, so `('#abcde', 1255)` and `('#abcde1', 255)` share an entry;
  `rgba` does not mask r, g, b with `& 255`, so a negative parse spills into the other channels; `mixHex` clamps neither
  t nor the channels (t outside [0, 1] gives text that is no colour). Only malformed input or t outside [0, 1] reaches
  them; the game never does. `godot/src/core/util/color.gd`; phase 01.
- `dirFromScreenVector` with a NaN component indexes `DIRS_BY_ANGLE[NaN]`, not a direction (the TS returned undefined,
  the port would log an out-of-bounds error). Not reached. `godot/src/core/math/projection.gd`; phase 01.
- `new Rng(0)`, `new Rng(2 ** 32)`, `new Rng(NaN)` and `new Rng(0x9e3779b9)` draw the same stream
  (`seed >>> 0 || 0x9e3779b9`); `Rng.pick` on an empty array gives null (the TS's undefined despite its `!`). Harmless
  for the game's seeds. `godot/src/core/util/rng.gd`; phase 01.
- `Emitter`: one unsubscribe removes every registration of the same function (one added twice included), and a handler
  unsubscribed during an emit is still called in that emit. Kept and tested. `godot/src/core/util/emitter.gd`; phase 01.
- `compareDepth`'s 1e-6 tolerance (`EPS`) is not a strict weak order (a ~ b and b ~ c without a ~ c), so near ties in
  the painter's sort depend on the sorting algorithm (docs/godot-port/README.md, D8: visual only, accepted).
  `godot/src/core/math/depth.gd`; phase 01.
- Speed: `SvRandom.random()` takes about 1.4 us a draw and `Rng.hash2` about 3.6 us in headless Godot (both through
  `JsMath.imul`, which takes doubles); a playtest's 580,000 draws cost about 0.8 s. An int-only imul could halve it if a
  phone ever needs it (output-neutral). `godot/src/port/sv_random.gd`, `godot/src/core/util/rng.gd`; phase 01.
- `logoWidth` counts a character it has no glyph for 6 wide (plus the gap), but `logoTexture` draws it as the 3-wide
  space, so its canvas comes out wider than the lettering. Only unknown letters reach it.
  `godot/src/ui/widgets/logo.gd`; phase 02.
- The first moments of the title (0.6 s), LEVELS and a level's scenes (0.3 s), COUCH and GLOSSARY (0.25 s), Game Over (0.8 s)
  and the goodbye card (0.5 s) delay a tap rather than drop it: made then, it picks as soon as the screen starts listening.
  (OPTIONS, CONTROLS, the pauses and the questions drop it since 2026-12-28, `Overlay.TapGuard`: a double tap on NEW GAME
  answered YES.) A key still within its 0.25 s life waits on all of them. `godot/src/ui/screens/`; phase 02.
- On the lowest view (320 x 198, a 16:10 tablet on its side) OPTIONS' rows go 4 px past each side, their boxes' edges only,
  and CONTROLS' help ends 5 px below the glass. `godot/src/ui/screens/{options,controls}_scene.gd`;
  2026-12-28.
- In a `PickList` with no buttons an arrow makes the selection NaN for good (`(k + 1) % 0`) until its owner sets it.
  Never reached (every list has buttons). `godot/src/ui/widgets/pick_list.gd`; phase 02.
- A character whose delivered sheet fails to load could show a visible placeholder instead of the white texture; a
  palette no bank gives could be baked from the THEMES colours. `godot/src/core/assets/build.gd`; phase 03.
- Speed (output-neutral, measure on the phone first): the labelled blocks take about 0.5 s for the city's 93 kinds on a
  desktop (cache them across stage loads, or precompute the colour words); `Build.baked` recomputes the palette's
  canonical JSON for each of its ~144 calls in a level build (about 50 ms a build); the title's frames are made
  synchronously at boot (about 0.2 s upright, 0.7 to 1 s at a sideways width, on a desktop): make them lazily or on a
  thread, or cache each width in `user://`. `godot/src/core/assets/placeholders/building_art.gd`,
  `godot/src/core/assets/build.gd`, `title_anim.gd`; phase 03.
- A sound's `lastPlayed` is stamped before it is known to exist (as the TS did), so an unknown or refused play still
  throttles the name for 45 ms; an unknown name is an error (a warning would do); `bucketBark` depends on the device's
  sample rate; the recordings' leading silence could be trimmed once in the pipeline; stopping every player on quit
  would silence the exit's leak messages. `godot/src/core/audio/`; phase 03.
- The current bank's ch08_greenzone and ch08_shattered zone palettes are identical (the vibrant bank's differ): an art
  data slip, harmless. `godot/art/environment-ink/manifest.json`; phase 03.
- Port side, now that the TS is retired: `Format.format_saved_at` could take the time zone's offset at the saved date
  (Godot gives today's only, so a date across a summer-time change reads an hour off); `JsJson` could read decimals
  correctly rounded past Clinger's fast path and write JS's shortest digits; `Display.touch_screen` could ask for a phone
  or tablet (a desktop with a touch screen counts as one today, where the TS asked for a coarse primary pointer); the
  mouse's back and forward buttons could be read. `godot/src/ui/text/format.gd`, `godot/src/port/js_json.gd`,
  `godot/src/core/app/display.gd`, `godot/src/core/input/input.gd`; phase 02.
- `GameMap.lineClear` with a `step` of 0 loops forever; `circleBlocked` and `moveCircle` take a NaN position as never
  blocked. Neither is reached. `godot/src/systems/world/map.gd`; phase 04.
- Speed (output-neutral): `Apron.apron_ground` reads the map's width, height and ground through `Object.get()` on every
  call (the renderer's `groundAround` calls it for every apron tile): a typed GameMap path would give the same results;
  `Zampano.travel` builds a new `Travel` on every read (up to three a step); `buildingPieces` is computed again for each
  column of a building (a + b times). `godot/src/systems/world/apron.gd`, `godot/src/entities/zampano.gd`,
  `godot/src/entities/building.gd`; phase 04.
- `Zampano._run_wanted` is a bool or the String "scripted" (the TS's `boolean | 'scripted'`): an enum (off, held,
  scripted) would be plainer. `godot/src/entities/zampano.gd`; phase 04.
- Touch controls: `GestureHints.update`'s redraw key ignores where the rows go (`at`), right today only because
  `setLayout` calls `invalidate()`; `TouchControls.configure` hides PEE without clearing its `pressed`; `touchDevice` is
  asked once (a tablet switching pointers keeps the first answer); `update` joins the buttons' `pressed` with undefined
  written as an empty word. In the original renderer a path's last point after an arc was (undefined, undefined), so a
  `lineTo` right after an arc started from nowhere; `SvGraphics` keeps that (NaN), and the joystick works round it with
  a `moveTo`. `godot/src/ui/touch/`, `godot/src/port/sv_graphics.gd`; phase 04.
- Speed of a frame (output-neutral): the city's 2,565 props and building columns get `savePrev()` and an empty
  `update()` every step (1.2 to 1.7 ms of its step headless): entities that never move could be skipped; `Entity.sync`
  sets the position and alpha of every visible entity every frame (each a server call): set them only when they
  change. `godot/src/core/stage/world.gd`, `godot/src/entities/entity.gd`; phase 04.
- The apron's cover is lazy and costly where the view first passes a map's edge (the city: 25 ms for 896 tiles on the
  first frame, 16 to 32 ms at the step where the view first reaches past the bottom edge; about 35 us a tile through
  `groundAround`, the terrain edges and the decor): out-of-map ground could be memoized (it depends only on the map and
  the fill) and the cover spread over frames. The deep-water tick still queues a chunk redraw per changed tile (about
  2,000 calls in the city): one per chunk would halve the tick (the first tick, step 42, is the slowest: 8 to 12 ms
  headless). `godot/src/core/stage/map_renderer.gd`; phase 04.
- `Camera.update` draws two `Math.random()` every step even when the shake is 0, so the cosmetic shake moves the global
  random stream every step (kept as the TS did): draw only while shaking. `godot/src/core/stage/camera.gd`; phase 04.
- `World.render`'s cull loop in the port has `Entity.screen_rect` written out for speed: a check (lint or test) that no
  entity overrides `screen_rect` would guard it, and a debug-build check that each entity's parent is `object_layer`
  before `move_child`. `godot/src/core/stage/world.gd`; phase 04.
- DEBUG > STAGES: a WORLD / ART switch from inside the walk (today: back to the DEBUG menu, OPTIONS, then STAGES again);
  the dream costume per chapter (it walks the plain `zampano`); the walk runner could print its numbers as JSON.
  `godot/src/automation/stage_walk_scene.gd`, `walk.gd`; phase 04.
- The tests' time: the unit suite took about 2.3 min in phase 04 and 4 min 43 s in phase 05 (`scripts/godot/test.sh`'s
  timeout is 900 s since then; the wander test's 576,000 actor steps take 29 s, the walk's scene 34 s, the systems 13 to
  20 s, 10 s of it the 40-seed sweep), the gate (`npm run verify`) about 5 min 15 s in phase 04 (the stages smoke 85 s):
  a slow tier, or fewer seeds in the gate, would keep `npm run verify` short, and the gate could walk fewer steps curved
  and globe; the runner's closing "N failures" counts failing check messages, not failing tests.
  `scripts/godot/test.sh`, `scripts/godot/verify.sh`, `godot/tests/run_tests.gd`; phases 04 and 05.
- `fleeDirection` computes the 16 directions' cos and sin again on every call (32 trig calls): a table would be cheaper
  and free of the platforms' ulp differences; `AttackDirector` keeps `threshold` and `scriptedProgress` public (the
  scene reads `threshold`) and `cooldown` private; equal wave milestones fire in list order only because the sort is
  stable (say so in the level data's docs if levels with ties are ever written).
  `godot/src/systems/green_zone/threat_logic.gd`; phase 05.
- Speed: laying the Green Zone's park takes about 240 ms in GDScript (a few ms in V8): `edgeDistance` scans a 17 x 17
  window for each of about 5,000 candidate tiles, the nearest-treat update runs over every candidate for each of the
  160 treats, and `treatGroups` may lay the park twice; `Rules` lays it when the walk is built, so a phone may stall
  about 1 s there. Bake the park as data (it follows from the map and the seed; a test checks it) or compute the edge
  distance once per map with a distance transform; the same bits either way. `godot/src/systems/green_zone/placement.gd`;
  phase 05.
- `nearestHideSpot` never ends for a `maxDist` of Infinity (`r = Math.ceil(Infinity)`), and a NaN position or distance
  returns null only because the loop never runs: finite inputs and `r` capped by the map's size would make both
  explicit. Every caller passes `DIGESTION.HIDE_SEARCH`. `godot/src/systems/green_zone/hide_spot.gd`; phase 05.
- Speed: `offscreenEntry` takes 1 to 3 ms in GDScript when it finds a spot outside the view and 20 to 30 ms when it
  tries every line and gives null (a pocket of hedges), three times at the band's NOW!, so a phone may hitch a frame or
  two there: memoise `standsAt` per tile during a call, or test a run tile by tile (the same results).
  `godot/src/systems/green_zone/ambush_entry.gd`; phase 05.
- Robustness: `floori(NaN)` depends on the CPU (INT64_MIN on x86-64, 0 on ARM64, in bounds), where JS's
  `Math.floor(NaN)` never lands in bounds: the index helpers (`GameMap.circle_blocked`, `stands_at`, `progress_at`)
  could give their out-of-bounds answer for a NaN, as the TS did. No NaN reaches them.
  `godot/src/systems/world/map.gd`, `godot/src/systems/green_zone/ambush_entry.gd`; phase 05.
- `Cat.caught` is declared and never set or read; `Bagnaskiz.step` computes `Math.hypot(vx, vy)` up to four times a
  step (one local would do); its `if (mx || my)` guard before `moveCircle` only saves a call; the Ball's comment says it
  pulls Zampanò like a magnet, but the pull is `magnetPull` in the threats. `godot/src/entities/critters.gd`; phase 05.
- `Actor.setBehavior` resets neither `wanderTarget`, `think` nor `fleeDir` (a wanderer given a new centre first walks to
  the spot drawn for the old one, a fleer keeps its old direction up to 0.2 s); `fly` writes `z` every step and nothing
  puts it back when the behaviour changes (a falcon stays lifted); `patrol` with no points logs a modulo by zero (no
  script patrols with no points today). `godot/src/entities/actor.gd`; phase 05.
- `Threats.spawn` reads `exitDistance` at `map.index(floor(gx), floor(gy))` with only `?? -1` (a position past a row's
  end reads the next row's tile) where `startPollutionWave` checks `inBounds`: make them alike (the port keeps the TS's
  read). `godot/src/systems/green_zone/threats.gd`; phase 05.
- `Particles.burst` does not place the sprite: a pooled one keeps its last place (a new one sits at 0, 0) until the next
  `update`, and the footstep dust and the pee stream burst after `particles.update` in the same step, so such a
  particle shows for one frame at its old place or at the world's origin (set the position in `burst`);
  `Particle.spin` is never read; `Popups` pools its texts but makes and destroys a sprite for every icon.
  `godot/src/entities/effects/`; phase 05.
- The upright HUD computes the HUNGER bar's width itself (`Math.min(88, Math.floor(w * 0.42))`) instead of calling
  `hungerWidth(w)` as the sideways layout does: one rule in two places. `godot/src/ui/hud/green_zone_hud.gd`; phase 05.
- `GameScene.exit` leaves the touch controls on for whatever comes next (a screen pushed after it that sets no controls
  keeps the walk's joystick zone): it could turn them off, as `StageWalkScene.exit` does; `hudState` computes `rel` for
  every poop before checking `cleaned`. `godot/src/core/flow/green_zone/green_zone_scene.gd`; phase 05.
- Port side, the effects: `RingLayer.EllipseGraphics`' `ellipse` belongs in `SvGraphics` (an EllipseShape whose x, y
  are the centre, as the original renderer's, with `ellipse_points` beside `circle_points`; a `line_to` after an ellipse
  would then start where the original renderer started it, and the rings, the hide marker and the magnet rings use plain
  `SvGraphics`); `Popups.icon` and `text` read a `ground_y` of NAN as left out and an icon tag of "" as undefined (a
  caller passing either on purpose would differ from the TS; none does). `godot/src/entities/effects/ring_layer.gd`,
  `popups.gd`, `godot/src/port/sv_graphics.gd`; phase 05.
- Port side: `JsNumber.to_str` does not write JS's exponent form (1e21 and up, under 1e-6) and logs an error there;
  the scores and times never reach it. `godot/src/port/js_number.gd`; phase 05.
- Port side, the title: the lettering's text-glitch SubViewport and the footer glow's blur chain render every frame,
  even while the title is hidden under OPTIONS or a goodbye (the original renderer drew nothing hidden): their viewports
  could follow the title root's visibility (output-neutral; only time on a phone).
  `godot/src/ui/screens/title/title_logo.gd`, `title_scene.gd`; phase 06.
- Port side, the edition: the Green Zone presets' `exclude_filter` lists files (`edition_filter.py`), so every art
  delivery to `godot/art/` makes `--check` fail until the script runs again: the walk's art and the story's in folders
  of their own would let the presets use a few globs. `scripts/godot/edition_filter.py`; phase 06.
- Port side, the flow: WalkFlow makes Level End before the snap and pushes it when the snap finishes; the TS's collector
  freed an unpushed Level End, Godot's SvScene frees an unpushed scene's root on its own (NOTIFICATION_PREDELETE).
  Making Level End when the snap finishes would need neither (a change of the TS's order, free now).
  `godot/src/core/flow/walk_flow.gd` `_level_complete`, `godot/src/core/scene/scene.gd`; phase 06.
- The game: the full game's Level End after `?skip=game` counts the story's coins beside the run's (`Flow.savedCoins`
  reads `story.state.coins` whether or not the walk is the story's 1.0), and its RETRY question says the run's coins
  are not kept: outside the story nothing keeps them, as the test edition's questions say.
  `godot/src/core/flow/flow.gd`; seen in phase 06.
- `CardLayer`'s `above` line has no `maxWidth`: 5.5's long `above` overflows a 200-px-wide view ("OMEONE HAS ALREADY
  WRITTE" shows). `godot/src/ui/story/card_layer.gd`; phase 07.
- `loadCampaign` stops on a damaged version-1 save (flags that are no object, lecture scraps that are no array), after
  writing its backup and before saving, and `progressSummary` (COUCH) on a completed entry that is no string or on a
  null book list (the TS threw, and could not build its story flow; the port logs V8's message and goes on). Both
  should treat the bad value as empty. `godot/src/core/state/campaign_save.gd`,
  `godot/src/systems/campaign/progression.gd`; phase 07.
- The version-3 load cleans the band, the kit and the belly but not the meters, the coins, the book's lists or the
  completed list: a hand-edited "5" in a meter makes `applyEffects` concatenate (`"5" + 5` is "55"), a book list that is a
  string is tested for substrings. Clean them as the band is cleaned. `godot/src/core/state/campaign_save.gd`,
  `godot/src/systems/campaign/rules.gd`; phase 07.
- Steps: an `ask` with an empty option list shows no choices and waits forever (`views.every` is true on `[]`); `move`'s
  fixed 8 s limit also ends a Zampanò walk still short of its spot (a walk into a wall ends after 481 updates), and an
  unknown actor makes `move` fail every frame; `SayStep` has no `resume`, so a line cut in on by `interrupt` comes back
  with its box hidden (the cut-in's `stop` hid it) and still waits for a press. `godot/src/story/steps/`; phase 07.
- `apronFill` sends a symbol it does not know to the forest without a warning; `StoryEffects.bleach` is setter-only, and
  `clipToViewport` is refreshed only when the bleach is set (OPTIONS > WORLD switched mid-scene while bleached keeps the
  old clip until the next set). `godot/src/story/engine/`; phase 07.
- `DialogueBox` moves the speaker's name left for a speaker without a portrait only when the portrait's texture is null
  (`_PORTRAIT_TEXTURE_NULL`, always false): in the original renderer a Sprite's texture was never null, so the name never
  moves left for the sparkle or an empty face, and the port keeps it. `godot/src/ui/story/dialogue_box.gd`; phase 07.
- Port side: `JsNumber.to_str` writes at most 15 significant digits exactly as JS (17 where JS's shortest form has 16)
  and logs an error on the exponent forms (phase 05's entry above), so phase 07's labels and messages built from computed
  numbers go through `JsJson.number_text` (`CampaignRules._number_string`, `DialogueSteps._num`,
  `ScreensRunner._js_string`): one `to_str` that is Number::toString in full would leave one rule.
  `godot/src/port/js_number.gd`, `godot/src/port/js_json.gd`; phase 07.
- Port side, the drawing: `Showcase.FrameGraphics` (a stroke inside the shape, the original renderer's alignment 1) and
  `ScreenOverlay.CutGraphics` (the original renderer's `cut()` with earcut's bridge rule) belong in `SvGraphics` (a stroke
  alignment, holes per instruction; with earcut's triangulation the fog's crossing case would match too);
  `ScreenOverlay._player_on_screen` walks the Node2D parents, which a bleach's SubViewport cuts (no scene has a visor or a
  fog while bleached): the scene could hand it the player's screen point. `godot/src/ui/story/showcase.gd`,
  `godot/src/ui/effects/screen_overlay.gd`, `godot/src/port/sv_graphics.gd`; phase 07.
- On a short upright view (164 x 258) the Wonders Book's band page lays the drummer's pad over < BACK, so a tap on
  < BACK presses the drummer and the page stays. Kept by the port. `godot/src/ui/story/band/band_page.gd`; phase 09.
- Speed: GLOSSARY held sideways measures every page at every resize (`tallestPageSideways` inside `fitCardSideways`):
  about 110 ms of GDScript per resize on the desktop (upright 2 to 4 ms), more on a phone when it is turned. Memoizing
  the tallest page by (inner width, compact, heading) changes nothing drawn. `godot/src/ui/screens/glossary_entries.gd`;
  phase 09.
- The band's funk loop starts each note at the first fixed step at or after its time (0 to 1/60 s late: 9.6 ms on
  average, 2.5 to 15 ms, measured in phase 10), then at Godot's next audio mix; the TS's WebAudio started it on its
  sample. If the loop sounds uneven on a phone: start a voice due within the coming mix at that mix (a polyphonic
  stream and `AudioServer.get_time_to_next_mix()`), or mix the band's short notes into an `AudioStreamGenerator`
  sample by sample (not in the web's Sample playback). Changes no rule of the game. `godot/src/core/audio/audio_engine.gd`,
  `godot/src/ui/story/band/loop_player.gd`; phase 10.
- A scene left while a walk is suspended under a cut-in (the knockdown card, a pickup's card) stops only the running
  step: the suspended walk's `stop` never runs, so Combat.stop (piles, the foes' hostility, the markers) and the
  forage's end are skipped. Harmless today (the stage goes with the scene); `stop` of a ResumeStep's inner step on exit
  would close it. `godot/src/story/engine/runner.gd`; phase 10.
- Combat's `start` with two moves on one foe or two tolls leaves a half-armed fight (the TS threw and left the walk
  unstarted); an errand thing at a missing marker is placed at (0, 0) (the TS threw). The errand checks its defs and
  every runner fails on the error, so neither is reached; a check at load time (the chapters' tests) would make both
  impossible. `godot/src/story/walk/combat.gd`, `godot/src/content/campaign/chapters/errand.gd`; phase 10.
- The boat's board: the fleet's `if (sx + 20 > S.hullX) continue;` is dead code (no width, upright or sideways, ever
  reaches it); kept. `godot/src/ui/minigames/boat_view.gd`; phase 11.
- The beat games' `marchFrame` reads past a clip whose holds are shorter than its frames and would return a fractional
  frame for a fractional hit count; `rhythmScore` of NaN or an infinity writes them as JS does. None is reached (whole
  counts, delivered clips). `godot/src/ui/minigames/beat_figure.gd`, `rhythm_view.gd`; phase 11.
- The beat games' timing on phones: notes and clicks start at the logic step their beat reaches, then at the audio
  driver's next mix (phase 11 measured 0.7 to 17.3 ms to the step, 0 to 11.5 ms to the mix on PulseAudio, plus the
  driver's output latency). If the owner hears the beats late or uneven on the phone, schedule them ahead on the audio
  clock (the finer scheduler named for the band's loop, phase 10). `godot/src/story/minigames/rhythm.gd`; phase 11.
- The word games' and the bridge's rules lean on JS's undefined at edges no scene reaches: a letter's slot id of NaN or an
  infinity (`slotNaN`), a slot number past 2^53, a rumour shuffled with a draw outside [0, 1), the bridge's notice for a
  man over at a count of 0 or a fraction (undefined in the TS, the last or the floored notice in Godot). Guard or drop
  them. `godot/src/systems/story/letter.gd`, `rumour.gd`, `godot/src/story/minigames/bridge.gd`; phase 12.
- 6.1's `move('zampano', { x: 8.2, y: 12.85 }, 1.6)` gives a speed the move step ignores for Zampano (he walks at his own
  pace); ported as it is. Drop the argument or honour it. `godot/src/content/campaign/chapters/ch6.gd`; phase 12.
- The city's remaining slow moments (phase 13 measured them in the container; speed only, the same output wanted): the
  apron's first cover when the view first leaves the map (12 to 30 ms, once a stage: `MapRenderer.cover`'s
  `_tile_sprite` and terrain edges cost about 25 us a tile in GDScript; build the out-of-map ground ahead in pieces, or
  memoize it), the deep water's tick (about 3 ms every 0.72 s over the city's 2,280 deep tiles: animate only the
  visible chunks' tiles and bring the others up to date when their chunk shows, once nothing reads an off-screen tile's
  frame), a walk's start in the city (100 to 250 ms laying the treats: the candidate scan and the BFS), the autopilot's
  path search (6 to 21 ms every 0.25 s on the city: the autopilot only). `godot/src/core/stage/map_renderer.gd`,
  `godot/src/systems/green_zone/placement.gd`, `godot/src/story/pilot/autopilot.gd`; phase 13.
- The sack race's rules with a NaN position (no scene gives one): `choosePath` returns -1 and `stepSackRace` reads
  `starts[-1]` after the clock and the lock have moved (a TypeError in the TS; the port logs Chromium's message and
  starts no run). Guard the position. `godot/src/systems/story/sack_race.gd`; phase 13.
- `SackRace.clear()` hands `removeEntity` the props of a stage that is gone if the stage changes between the race's walk
  and `clear()` (7.9's errand keeps its stage, so it never does). `godot/src/story/walk/sack_race.gd`; phase 13.
- The playtest's `--save` output (the save written for the comparison with `docs/baselines/save-*.json`) reads the run's
  stored save back with Godot's JSON parser, which is not correctly rounded, then writes it again: a 17-digit number can
  come out an ulp apart (phase 14's alpha-ending run: `playTime` 2200.400000000406 against the stored and the TS's
  2200.4000000004066), though the stored save itself is the TS's to the bit (checked for the first, random and alpha
  runs). Re-indent the stored text keeping its number tokens, or read it with an exact decimal parser.
  `godot/src/automation/playtest.gd`; phase 14.
- Sprites placed with an anchor of 0.5 on an odd size at a whole pixel land on an exact half pixel; the original renderer
  (in Chromium) drew them at the lower pixel, Godot (with `2d/snap/snap_2d_transforms_to_pixel` and
  `snap_2d_vertices_to_pixel`) at the higher one, so they sit 1 px right or down of the TS's: seen in the Wonders Book's
  icons (`p-book`, `p-book-2`, phase 15) and the sprite viewer's scaled cells (phase 03). A deviation of the renderer,
  kept; floor the half pixel where it shows if the owner wants the TS's placement.
  `godot/src/ui/screens/story/book_scene.gd` (`icon.offset`); phase 15.
- The screens helpers' fresh page (`ScreensPage.open_game`) resets the run's game; the smoke's page checks boot the real
  entry per page (smoke.gd's PageContext). Now that `docs/screens/` is the Godot game's and the reference, move the
  helpers onto real pages too (each shot then starts exactly as a player's game does), and give every helper one model
  of the screenshot's lag (the boards' SHOT_LAG_STEPS; the other helpers moved their waits instead).
  `godot/src/automation/screens_page.gd`; phase 15.
- `ScreensRunner.shot` saves the logical view, which never shows the glitch transition (the material of `Game.present`);
  screens_walk.gd's m3-glitch-transition saves the window's frame instead (`_shot_through_transition`). Do that in
  `shot()` whenever a transition runs, so any recipe can catch one. `godot/src/automation/screens.gd`; phase 15.
- The tools' notes found in phase 16 (none changes the game): `scripts/venice/catalogue.py`'s `check_names()` (no
  Venetian kind named like a city one) is called by nothing but `tests/planWriters.test.ts`: wire it into
  `scripts/venice/plan.py`. Both plan writers take an unknown flag silently (`--chek` writes), and
  `scripts/venice/write.py --root` with no folder fails with a traceback, not the usage line. The Tiled export gives a
  map its `kind` (errand or story) from its data file's `source` line, the TS file it was exported from: a map added by
  hand after phase 16 is a `story` map whatever it is (the kind is informational: a `.tmj` property and the manifest's
  field); and `scripts/tiled/chapters.ts` counts a stage call for its sub-level only when `SubLevelDef.new`'s fifth
  argument names a function (a script written as a lambda there would count for its level only; no chapter does it).
  `scripts/art/brief_pages.py`'s page text still names the TS game's `terrainArt.ts` (`terrainEdgeFrames`): it should
  name `godot/src/core/assets/terrain_art.gd` (`terrain_edge_frames`) (rewording it rewrites the committed pages).
  Phase 16.
- The web build's service worker is Godot's own (`index.service.worker.js`, written by the export): it caches the files
  by name, so offline the page starts only at `index.html` (the installed app's start page, the manifest's start_url);
  the folder's address (`https://.../supervillained-vg1-mod1/`) offline is a network error, and the shell's splash
  image `index.png` is not in its cache (offline the loading screen shows no logo). A custom worker (the folder's
  address served from `index.html`, `index.png` cached) or a redirect of the folder to `index.html` in `pages.sh` would
  close both. `godot/export_presets.cfg`, `scripts/godot/pages.sh`; phase 17.
- The game ships its licences (`godot/LICENSES.txt`, packed in every export) but shows them nowhere: on iOS and the web
  no player can open the file. Godot's "Complying with licenses" suggests a credits or licences screen; a line in
  GLOSSARY or OPTIONS is the owner's call (docs/godot-port/README.md, section 11, question 8). Phase 17.
- `scripts/gen-android-assets.mjs` (`npm run icons`) encodes the opaque images (the iOS icons, the boot splash) without
  an alpha channel by dropping it: a logo or icon art delivered with transparency would come out with black where it
  was clear (today's `branding/logo.png` and `app-icon-source.png` are RGB). Blending onto white (the splash) or the
  art's background (the icons) first would make it safe. Phase 17.

- SV-Bowl prompt 02 (scenes 1.0, 1.1, 1.2, 1.4, 1.5; DECISIONS.md, "The park and the neighbourhood"): (1) seven pixel captures
  (`gz-card`, `story-1.1-visor`, `story-1.1-walking`, `story-pause`, `story-pause-resumed`, `story-snap`, `story-professor`) differ by
  design and are not re-recorded (`npm run lock -- record pixels --only <those ids>`, once the owner has seen the new copy, the lawn's
  Treats and 1.5 without its HOME card); (2) every human
  observation is pending (do the lessons read without the Book; the beat of IF I WERE A KNIGHT, THEY'D LET ME DRINK.; the arcs on a
  phone; held input on a device); (3) the autopilot's time in the four scenes fell (about 55 s to 48 s) and its walking did not grow
  (20.4 s to 19.9 s): if a human measure confirms it, QA.md step 5 applies to 1.1 and 1.4 (their Extend routes through the lawn's
  and the lane's existing ground), not slower movement; (4) 1.1, 1.2, 1.4 and 1.5 still open on their old entry cards (`happens`):
  the framing pass (prompt 13); (5) the sleep is no longer said on 1.5's last card (the card is shorter by the kit's copy).
- SV-Bowl prompt 14 (verification; DECISIONS.md, "The verification"): (1) **every human observation is pending**: comprehension
  (`SV-Bowl/STORY.md`, "How to test the meaning"), readability on a phone, and duration. The forced text of a run fell by about two
  thirds while the time in control is about the same (the figures are in DECISIONS.md), so a reader's whole run is probably shorter
  than the reference: QA.md's "at least as long" is not shown, and its step 5 (a longer route through existing ground, never slower
  movement or filler) waits for a human measure; (2) the owner's calls: the last dog is Sbrimbrulòn (8.4), LI RIKE HOMME and LI POVRE
  CHEVALIER are only in the glossary, the pilgrims' answer in 7.8 is a line with no gesture; (3) the device checks: touch, held input,
  Android Back, sound on a phone (docs/PHONE_TESTS.md); (4) `docs/screens/` still shows the game before the revision
  (`npm run screens` and `-- --landscape` pass; the pictures are not refreshed here: 300 files, the owner's call).
