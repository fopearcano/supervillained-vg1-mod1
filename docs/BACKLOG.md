# Backlog

What is known to be left, by kind, most important first in each section. Fixed items move to
`DECISIONS.md` (what changed and why); new findings are added here with the file and line that
shows them. Nothing here is a new feature idea: every entry is a bug that was observed in the
code, a structural cost, something a design document asks for, or release work.

Last passes: the foundations cleanup (attempts, settings, transitions, Back button), the
backlog fixes (one confirm rule, Escape, keyboard mini-games, unknown saves, music helper) and the
open bugs fixed (long upright cards, the locks' frame clock, stacked bones, scripted spots inside
solid things, scene cleanup); see `DECISIONS.md`.

## 1. Confirmed bugs (not fixed yet)

Found by reading the code; each one is reproducible as described.

1. **Mini-game hints say TAP to everyone.** The keyboard now reaches every outcome of every
   mini-game, but the on-screen hints still speak to touch only: the letter's "(TAP A WORD TO
   CHANGE IT)", the rumour's "TAP THE PIECES IN THE ORDER THEY HAPPENED...", the ladders' "TAP
   MIDDLE: CLIMB SIDES: LADDER", "ROW! (TAP)", "TAP ON THE BEAT" (`story/minigames/`). Choose the
   wording with `input.usingTouch`, as the Briefing and the walk do. Matters for a desktop build.

## Deferred by the owner

1. **Combat** (the fights of 2.3, 5.3, 7.2 and the BARK / SWORD / SHIELD modes) is a draft the
   owner has not played yet: no balancing or rework until then. Open question kept for that
   pass: shield by gesture is a pulse (one blow), shield by key a hold (`walk.ts` →
   `combat.raiseShield`).
2. **Mini-games** are a side problem for now (item 1.1 above included).
3. **The Professor in the dream?** The owner has not decided whether the Professor (Alex Bearder)
   appears in the dream. If he does, `Barbero_Medieval_8_Directions_Game.zip` (in `zips/`: him in
   medieval dress, eight directions, seven actions: idle, walk, run, sit, talk, eat, drink) is ready to integrate like his modern delivery
   (`professorCharacter.ts`, `ASSETS.md`); until then it stays out of the game.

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
   menus do"). The word games' `ButtonPicker` still takes a tap inside a button only (mini-games:
   Deferred 2).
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
    LEFT. Known rough edges, small, seen in the sideways captures and left as they are:
    `StoryScene.resize` does not lay out a running mini-game again (the game re-fits itself at its
    next step, `MiniGame.fit`); on the 4:3 tablet (341 x 211) the Green Zone's Level box goes to the
    bottom middle and can cover a dog walking there (`g-ambush-rush`, `m4-attack-title`), and the
    world can put the goal under a round button (1.1's ivy gate under BARK, `c1-walk`); pickups
    can pass under the objective's lines at the top (3.4, `world-3.4-*`); two in-world shouts can
    land on each other (`c7-doorway`: GOLD!); in a costly choice the two choices and the dialogue
    take the bottom half, so the speakers stand in the top strip under the HUD (`p-costly-choice`).
    The `m6` capture taps the card and the briefing after fixed waits: once in five sideways runs a
    tap was lost and `m6-phone-back-pause` showed the briefing (Back is ignored there); it should
    wait for the scene it needs (`scripts/screenshot.mjs`).
