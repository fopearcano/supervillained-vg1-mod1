# Backlog

What is known to be left, by kind, most important first in each section. Fixed items move to
`DECISIONS.md` (what changed and why); new findings are added here with the file and line that
shows them. Nothing here is a new feature idea: every entry is a bug that was observed in the
code, a structural cost, something a design document asks for, or release work.

Last passes: the foundations cleanup (attempts, settings, transitions, Back button), the
backlog fixes (one confirm rule, Escape, keyboard mini-games, unknown saves, music helper) and the
open bugs fixed (long upright cards, the locks' frame clock, stacked bones, scripted spots inside
solid things, scene cleanup), then the mini-games finished; see `DECISIONS.md`.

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
   pass: shield by gesture is a pulse (one blow), shield by key a hold (`walk.ts` →
   `combat.raiseShield`).
2. **The Professor in the dream?** The owner has not decided whether the Professor (Alex Bearder)
   appears in the dream. If he does, `Barbero_Medieval_8_Directions_Game.zip` (in `zips/`: him in
   medieval dress, eight directions, seven actions: idle, walk, run, sit, talk, eat, drink) is ready to integrate like his modern delivery
   (`professorCharacter.ts`, `ASSETS.md`); until then it stays out of the game.

## Mini-games: the owner's calls

Open, not implemented: the owner decides. Each says what the game does today, which stays until
then (`DECISIONS.md`, "The mini-games finished"). The ids in brackets are the mini-game survey's.

1. **Which games can be lost, and a retry** (MG-07). Today the parade (4.1) and the rowing (4.3)
   are won or lost at 8 of 12 beats; the two tugs (7.1, 7.7) are always lost, as the story has
   it; the boat (4.2), the ladders (5.2), the letter (5.4), the rumour (6.2) and the flying bridge
   (7.7) cannot be lost. A lost game is not offered again: the pause's RESTART SCENE replays the
   whole scene. What a game is worth is the chapter's (`mini(..., { won, lost })`).
2. **5.2's ladders are a short climb.** A longer one? Today: 16 rungs (`ch5.ts`), one a press,
   at most one every `LADDERS.CLIMB_GAP` 0.12 s (about 2 s at the fastest); a stone costs four
   rungs.
3. **The rewards of the games that cannot be lost**, which every player gets. Today: the boat
   Sentiment +4, the ladders Supervillained +4, the letter Grace +4 whichever way it is written,
   the rumour Supervillained +3, the bridge Supervillained +3.
4. **The word games' fail states and difficulty, and what the letter means** (W12, W13). Today a
   wrong rumour piece only blinks red (`RUMOUR.MISTAKE` 1.2 s) and the game goes on; the letter
   cannot fail; neither reads OPTIONS > DIFFICULTY. The letter's flag (`named` or `necessity`) is
   decided by its second word alone (OUR DEBT TO VENICE: named), and only the notice after it in
   `ch5.ts` reads it; the answer from Rome is the same either way.
5. **A penalty for mashing the bridge's drop** (B2). Today a drop short of the tower or on the
   stone waits `BRIDGE.RECOIL` 0.7 s before the next, on the axe-man `AXE_RECOIL` 1.3 s, and each
   says so in a notice. Upright, a masher's three notices push Mourtzouphlos's shout down to the
   openings' row.
6. **The bridge's sky at the game's pixel scale** (A1). Today the delivered
   `minigame-art/flying-bridge-dawn.png` (2172 x 724) is shrunk to cover the view down to the sea,
   with nearest sampling, centred on the tower; only its crop changed.
7. **The beat games and the level's music** (MG-08, M1): a hymn cue, the beat synced to the track.
   Today the music is held down while a beat game runs (`hushMusic`, to `STORY.BAND.HUSH`); the
   count-in is two clicks and the beat is the game's own clock and click, not the track's.
8. **Painted art for the beat games' and the boat's boards** (MG-09). Today the beat games draw
   plain boxes over the stage (the track, the hit frame, the `banner` prop); the boat's scene is
   drawn in code round the delivered `golden-horn-skiff.png`, and upright the horse transport is a
   30 px sliver of hull, its door cut by the screen's edge.
9. **Zampanò's poses in the games** (O1, X5). Today the beat games have no figure of their own
   (the stage stands behind the board); the boat sits him rowing (`sit`, E) with an oar drawn in
   code; the ladders use his walk facing up (N); the tug in the boat (7.1) sits him rowing too
   (`sit`, E, an oar drawn in code), the tug at the breach (7.7) uses his run (E); the bridge his
   idle, turned NW or NE for `HAUL_LEAN` 0.25 s after a haul. None is an animation made for its
   game.
10. **Is a game's objective cleared when it ends?** (W11). Today it is not: the HUD keeps it until
    the next step sets one (`MiniGameStep.stop` does not touch it).
11. **What the reviews left as it is:**
    - At SQUIRE a hand tapping steadily at about three quarters of the beat can win the parade
      (gaps of 0.55-0.7 s win about 4 games in 100, 0.6-0.66 s about 9), and so can one tapping
      every beat and a half (1.22-1.27 s, about 7 in 100); at KNIGHT the first wins about 1 game in
      10,000, CRUSADER and the rowing nothing. Both come from SQUIRE's window being wider than a
      quarter beat: closing them means a narrower SQUIRE window or NEED 9 (`DECISIONS.md`, the
      beat games).
    - `?story=7.7&as=bagnaskiz` shows two `bagnaskizEmperor` figures on the bridge: the dog at the
      ropes and Mourtzouphlos.
    - On tall upright phones (taller than about 455 px) the ladders' stones start higher: up to
      about 2 s to reach him. On the lowest rungs, before the wall scrolls, higher still: 3.4
      rungs (0.4 s) over `FALL_FROM` at 216 x 400, 7 (0.8 s) at 216 x 480, 14.4 (1.7 s) at
      270 x 643.
    - The bridge's last man over plays `coin`, and the frame's win `star`, in the same step.
    - The rumour's won banner stands under its paper (`RumourGame.bannerTop`); where a short
      upright screen has no room under it, it goes back across the middle, over the paper.
    - Views under 192 px wide upright: `computeViewport` gives 180 to 191 at `MAX_ASPECT` (a
      usable width of 542 to 575 device px, where half passes `DISPLAY.MAX_WIDTH` and it takes a
      third), and 135 to 191 for a window 437 to 617 px tall at a pixel ratio of 1. The beat
      games fit 180 x 291 and 187 x 302 (tested); there the boat's keyboard caption (SPACE,
      SLOWLY, TO ROW) wraps to two lines, the flying bridge's < HAUL overflows its zone and its
      tower fails the test that keeps it under a first notice (those tests stop at 192 x 310).
    - Sideways the mini-games are tested down to 320 x 198 (a 16:10 tablet). A short side of 542
      to 575 device px would give 180 to 191 px tall (333 x 187, say): there the flying bridge's
      tower and the ladders' tap zones fail their checks, and the rumour's pieces end off the
      screen.
    - On the shortest phones a notice left from the step before can print over a beat game's
      board title for its last second.

## 1b. Next gameplay pass (found or deferred in gameplay passes 1 and 2)

Done in round 2 (`DECISIONS.md`): the tips queue, the hide ring, goal names on one line, walking on
the spot against walls, the facing flicker, the sideways view.

1. **Green Zone, after playing**: the ambush timings (§5.3), the attack's grace (`ATTACK_GRACE`), surge
   stains as cleaning targets, the ball's magnet arming time. Hunger, the RUN meter and the pees are
   the owner's numbers now (played on a phone); a treat's worth (6 of the bar) was kept as it was.
2. **Level 1 scene fixes, after the owner's rewrite of the story** (the owner: later, once the
   story has been redeveloped): 1.1's bucket starts down then lifts at once
   (`ch1.ts`, stillT starts at 0); the lecture lines in 2.3 (and the Professor's at the opening of
   the new 1.2) go by while the leader walks (the leader should pause); a `guide` walk option for
   1.3's hedge gap and the lull walks (2.2, 3.3, 7.8). 1.2, 1.4 and 1.5 were rewritten by the owner
   (save version 3, `DECISIONS.md`); the dog bed is the owner's art now; still to come from the
   owner: a verdict on the dream's hold at the end of 7.9 (fights, +10
   Supervillained each, until 90): the full playtest with the first choices reaches 7.9 at 95, so
   it is met only after poor choices.
3. **Phone UX**: done (the resting joystick, CONTROLS in the Green Zone's pause, confirmations before
   RESTART / SKIP SCENE, and, on the owner's word, before QUIT TO TITLE and RETRY too).
4. **After the owner's Green Zone tuning** (`DECISIONS.md`): the droplets' arc on the PEE button is
   local constants (`touchButtons.ts`): move them to `config/ui.ts` when the HUD block is made. A
   circle of 7 treats can never keep its bones `TREAT.MIN_SCREEN_GAP` apart (one of its seven steps
   always runs nearly up the screen), so a 7 drawn is laid as a 6 (the Green Zone's park never had
   one): drop 7 from the circle sizes in `TREAT.GROUPS` (the random draws change, so the whole park
   moves) or lay a 7 a little wider. The owner's call.
5. **Movement numbers still written in the code**: terrain speeds (0.85 / 0.8 / 0.7), the stick
   magnitude for a full walk (0.55), the fetch speed, the knockback decay, the squash spring and the
   camera sway. Move each into `config/` when it is next tuned.

## 2. Remaining structural problems

None blocks work; fix each when the code around it is next changed.

1. **The GLOSSARY and COUCH cards copy their close logic** (Escape / Back, the guard, a continue
   key, a tap outside the card or within 6 x 5 px of CLOSE). The choice wheel now picks with the
   menus' `PickList` and tap rule (`DECISIONS.md`, "The dialogue's choices take taps as the
   menus do"), and so do the word games' buttons (closed 2026-12-12, above).
2. **The art deliveries are committed as zips at the repository root (~300 MB)**, as delivered
   (`DECISIONS.md`, sprite updates). Every clone pays for them; Git LFS or release attachments
   would keep the history smaller. Owner's decision.

## 3. Specified but not implemented

From the design documents (`SPEC.md`, the VG1 PDFs as summarised in `DECISIONS.md`).

1. **The optional Jack race ("honour against craft")** from the VG1 design is not implemented
   (`DECISIONS.md`, "Interpretations where the PDF leaves a choice").
2. **The shop**: coins are counted and saved for it (`settings.ts` `addCoins`, the story's
   purse) but SPEC.md keeps it out of scope for now.
3. **Tiled import** for levels: the loader is ready for it (SPEC.md §4), not implemented, out of
   scope.

## 4. Story revisions awaiting direction

The story is `docs/STORY.md` (canonical) and `docs/STORY-SOURCES.md`; the cleanup changed none of
it. When a revision comes, change together: the chapter scripts (`src/content/campaign/chapters/`), the
maps they use (`src/content/maps/storyMaps.ts`), `docs/STORY.md`, and, if saved scene ids change meaning, a
new save version with a migration and its test (see "Saves" in `CLAUDE.md`).

Announced by the owner, to come: the story and the dialogue rewritten, the gameplay and the level
design improved, starting from Level 1, which defines Zampanò (bullied by Bagnaskiz's band, filled
with history by the Professor, his human dad, and hopeless with girls). **Santina's part (1.4)
has been changed** (Gomona and Menomale, the ball he runs off with; save version 3). The Green Zone walk got the band's ambush and more treats first (see
`DECISIONS.md`).

**Who wears armour, and where.** The owner's decision: in the dream (levels 2-7) the cast wear
their armour throughout, on the stage and in the dialogue portraits: Sbrimbrulòn, Confusione,
Jack, Watson (a Venetian sailor, 4.1, 4.2, 7.4) and Santina (a woman on the walls of
Constantinople, 7.3), whatever the script names (`dreamCostume` in `systems/campaign/costumes.ts`); plain on
the lawn and in the study. Bagnaskiz keeps his dream faces (the marshal, the emperors) until his
announced redesign. For the story rewrite: the armour carries a crusader's red cross, also on
Watson the Venetian and Santina the Greek woman; and in 2.3 Jack, who wants the armourer's things,
already wears his own.

## 5. Polish and release

0. **Before the final release: switch off SKIP SCENE** (`DEV.SKIP_SCENE = false` in
   `src/config/dev.ts`, one switch for both pause menus), as the owner asked.

1. **OPTIONS > ART is a temporary testing option**: the owner chooses between the current
   environment art and the vibrant recolour (`DECISIONS.md`, "Vibrant environment art on
   trial"), on a device. Since the Vibrant art and 8 directions pack, VIBRANT (NEW) is what fresh
   settings start with, and both banks carry the pack's terrain art; CURRENT stays one press
   away. Once the owner settles it: the chosen bank becomes `public/environment-ink/` (the other moves
   to `art-archive/`), the ART row, `Settings.newArt`, `?art=`, `SV_ART` and the second bank in
   `environment.ts` go, and `docs/screens/environments/` keeps one set. A saved `newArt` is then
   simply ignored (`loadSettings` keeps only known fields), so no migration is needed. One thing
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
   by scripts, not by play. Timings in `AMBUSH` (`config/greenZone.ts`: how often the voices come, the
   fright's length, six poop piles, the grace before Bagnaskiz comes back, where they rush in
   from and how fast, the big NOW!'s timing); where it starts and springs (25 % / 50 %) and the
   lines in the level data (`LEVEL_1.events.ambush`). The voices are barks until recorded lines
   exist. The doubled treats (88) mean up to about 12 poops for a dog that eats everything on the
   road: worth feeling on a phone.
4. **Android release signing**: `android:release` signs with the debug key
   (`android/app/build.gradle`, `signingConfig signingConfigs.debug`). A store upload needs a
   real upload key, kept out of the repository.
5. **Application id** `com.zampano.supervillained` is marked as a placeholder in `DECISIONS.md`
   (M6); fix it before the first store upload, since it cannot change afterwards.
6. **APK size** (about 64 MB debug once the level 5-8 tracks are in, about 100 MB with the twelve
   120 px men's atlases, 36 MB): mostly the recorded music (`assets/music`: 9 tracks, about 40 MB)
   and the cast. The Green Zone test edition ships two tracks (12 MB release).
   **Memory**: the twelve men's atlases are loaded at boot and stay resident (about 85 MB
   decoded, DECISIONS.md "The human cast at 120 px"). If a phone struggles, load a level's men
   while its level card shows (the stage must still find them ready: it builds actors
   synchronously), and keep the locks' stepped runs independent of load timing.
7. **Device checks**: the owner confirmed Back works on an installed build from before these
   passes. The newer changes (Back on a level's scene list, the double-tap guard, the MENU
   corner, Escape on OPTIONS / NEW GAME?, the wrapped rumour heading) were checked in a desktop
   Chromium with phone emulation and the same `svback` event the app sends, not on a phone.
   Play through once on a device: Back on every screen, double taps on QUIT / SKIP / CONTINUE,
   rotate or resize while paused, the rumour (6.2).
8. **The committed screenshots in `docs/screens/` were stale** (older art in several) until this
   pass regenerated them; regenerate after visual changes (`npm run screens`).
9. **Gameplay feel and balance are not covered by any check.** The playtest proves every scene
   can be finished by the autopilot, not that it is fun or fair at human speed.
10. **OPTIONS > WORLD is a trial** (`DECISIONS.md`, "The curved world, a trial"): the owner tries
    FLAT / CURVED / GLOBE on a phone. Check the frame rate on a slow device (the ground shader
    runs on every pixel) and the known approximations (sparks a few px off at the corners, wall
    steps, the void at the top corners of a map). Then keep it
    (tune `WORLD_CURVE`, maybe one look) or remove it: the row, `Settings.world` (a saved value is
    then ignored, no migration), `?world=`, `__sv.world()`, `core/stage/worldCurve.ts`,
    `core/render/filters/curveFilter.ts`, `core/math/curve.ts`, the effects' `ground` and the popups'
    `gy`, `World.standLayer` with `Standing` (the flames), the lock
    captures `gz-walk-curved` and `story-3.4-globe`.
11. **Sideways play (OPTIONS > LANDSCAPE) needs a phone**: every screen was checked in a desktop
    Chromium with a touch viewport held sideways (`SV_LANDSCAPE=1 npm run screens` at 860 x 400,
    915 x 412 and 1024 x 768), not on a device. Turn a phone with auto-rotate on and off, with the
    row ON and OFF, during a walk, a dialogue, a mini-game and a pause; and with CONTROLS > HAND:
    LEFT. Known rough edges, small, seen in the sideways captures and left as they are (a running
    mini-game is now laid out again at once, closed 2026-12-12, above): on the 4:3 tablet
    (341 x 211) the Green Zone's Level box goes to the bottom middle and can cover a dog walking
    there (`g-ambush-rush`, `m4-attack-title`), and the world can put the goal under a round
    button (1.1's ivy gate under BARK, `c1-walk`); pickups can pass under the objective's lines at
    the top (3.4, `world-3.4-*`); two in-world shouts can land on each other (`c7-doorway`: GOLD!);
    in a costly choice the two choices and the dialogue take the bottom half, so the speakers stand
    in the top strip under the HUD (`p-costly-choice`).
    The `m6` capture taps the card and the briefing after fixed waits: once in five sideways runs a
    tap was lost and `m6-phone-back-pause` showed the briefing (Back is ignored there); it should
    wait for the scene it needs (`scripts/screenshot.mjs`).
