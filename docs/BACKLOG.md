# Backlog

What is known to be left, by kind, most important first in each section. Fixed items move to
`DECISIONS.md` (what changed and why); new findings are added here with the file and line that
shows them. Nothing here is a new feature idea: every entry is a bug that was observed in the
code, a structural cost, something a design document asks for, or release work.

Last passes: the foundations cleanup (attempts, settings, transitions, Back button) and the
backlog fixes (one confirm rule, Escape, keyboard mini-games, unknown saves, music helper); see
the last sections of `DECISIONS.md`.

## 1. Confirmed bugs (not fixed yet)

Found by reading the code; each one is reproducible as described.

1. **Mini-game hints say TAP to everyone.** The keyboard now reaches every outcome of every
   mini-game, but the on-screen hints still speak to touch only: the letter's "(TAP A WORD TO
   CHANGE IT)", the rumour's "TAP THE PIECES IN THE ORDER THEY HAPPENED...", the ladders' "TAP
   MIDDLE: CLIMB SIDES: LADDER", "ROW! (TAP)", "TAP ON THE BEAT" (`story/minigames/`). Choose the
   wording with `input.usingTouch`, as the Briefing and the walk do. Matters for a desktop build.
2. **Two pixel locks depend on the captures run before them.** `gz-poop` and `gz-pee`
   (`scripts/lockCaptures.mjs`, the `gz-hud` recipe) give one image when the whole capture list
   runs (`npm run lock -- check pixels`) and another with `--only gz-pee,gz-poop`, though each
   recipe has its own browser context and saved data and the Math.random draws are the same; the
   difference is a few tufts of tall grass and one line of the radar. Each way is the same on every
   run, so the full `record` matches the full `check`; a check with `--only` on these two fails.
   Probably an asynchronous texture decode that finishes at a different step once the dev server
   is warm: make the harness wait for decodes too (`settle` in `scripts/harness.mjs`).
3. **Upright, a long story card can run under TAP TO CONTINUE on a short phone.** The upright
   `StoryCardScene` does not page (the sideways card does, `planSidewaysCard`). Since the text
   revision no scene card is that long: the longest are 24 lines of 24 letters (7.7) and 26 of 22,
   and they end clear of the prompt (h - 24) down to 216 x 432 (18:9) and the screenshots' 200 x
   430. But `tests/campaign.test.ts` still allows 32 lines, so a card can grow back under the
   prompt without a test failing (32 lines end at about y 434 on a 216 px wide view: under the
   prompt at 216 x 456, past the bottom at 216 x 432). The **ending card** (`showEnding`, the same
   scene) already reaches it: at 200 x 430 THE KNIGHT's THE END is under the prompt for every Grace
   and Standing (with the start's meters, THE END at y 387 to 411, the prompt at 401 to 417), as
   before the revision, and THE WITNESS is one line longer since the revision on views 196 to 211
   px wide, so it reaches the prompt there with low Grace and high Standing (the card's height
   depends on the ending notes); on 1080 x 1920 phones (216 x 384) both endings run under it for
   most meters, before the revision too. Page the upright card when its body does not fit above
   h - 28, as sideways: that fixes the ending card too.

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

1. **A tip queued during an attack that lasts to the exit is never shown** (the attack's own hint
   keeps the line). Rare; drop or shorten such tips if it matters.
2. **Green Zone, after playing**: the ambush timings (§5.3), the attack's grace (`ATTACK_GRACE`), surge
   stains as cleaning targets, the ball's magnet arming time. Hunger, the RUN meter and the pees are
   the owner's numbers now (played on a phone); a treat's worth (6 of the bar) was kept as it was.
3. **Level 1 scene fixes, after the owner's rewrite of the story** (the owner: later, once the
   story has been redeveloped): 1.1's bucket starts down then lifts at once
   (`ch1.ts`, stillT starts at 0); the lecture lines in 2.3 (and the Professor's at the opening of
   the new 1.2) go by while the leader walks (the leader should pause); a `guide` walk option for
   1.3's hedge gap and the lull walks (2.2, 3.3, 7.8). 1.2, 1.4 and 1.5 were rewritten by the owner
   (save version 3, `DECISIONS.md`); the dog bed is the owner's art now; still to come from the
   owner: a verdict on the dream's hold at the end of 7.9 (fights, +10
   Supervillained each, until 90): the full playtest with the first choices reaches 7.9 at 95, so
   it is met only after poor choices.
4. **Phone UX**: done (the resting joystick, CONTROLS in the Green Zone's pause, confirmations before
   RESTART / SKIP SCENE, and, on the owner's word, before QUIT TO TITLE and RETRY too).
5. **After the owner's Green Zone tuning** (`DECISIONS.md`): arcs, circles and the diamond of 5 can
   still put two bones about 10 px apart straight up the screen (they turn every way; rows and S
   trails do not); `groupTurns` in `systems/greenZone/placement.ts` is the one place to fix it. The
   droplets' arc on the PEE button is local constants (`touchButtons.ts`): move them to
   `config/ui.ts` when the HUD block is made.
6. **Movement numbers still written in the code**: terrain speeds (0.85 / 0.8 / 0.7), the stick
   magnitude for a full walk (0.55), the fetch speed, the knockback decay, the squash spring and the
   camera sway. Move each into `config/` when it is next tuned.

## 2. Remaining structural problems

None blocks work; fix each when the code around it is next changed.

1. **`scenes/overlays.ts` holds nine scenes (~950 lines).** Title, Briefing, Pause, Level End,
   Game Over, Options, Controls, Confirm, Goodbye. Split by screen when one of them is next
   reworked; not worth a move on its own.
2. **The choice wheel (`story/ui.ts`) re-implements `ui/menu.ts`** with a different tap margin,
   and the GLOSSARY / COUCH cards copy their close logic. (Their keys now agree:
   `Input.consumeContinue`.)
3. **`Flow.gameScene` keeps the last Green Zone scene referenced after it is destroyed**
   (JS heap only; every use is guarded). Clear it when the story takes over.
4. **Per-scene filters are not destroyed** (title glitch, blur, attack, bleach). They hold no
   textures, so this is ordinary garbage; destroy them if a GPU profile ever points there.
5. **The art deliveries are committed as zips at the repository root (~300 MB)**, as delivered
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
   trial"), on a device. Then: the chosen bank becomes `public/environment-ink/` (the other moves
   to `art-archive/`), the ART row, `Settings.newArt`, `?art=`, `SV_ART` and the second bank in
   `environment.ts` go, and `docs/screens/environments/` keeps one set. A saved `newArt` is then
   simply ignored (`loadSettings` keeps only known fields), so no migration is needed.
2. **Watson's art, for a later delivery**: his sheets (plain and armoured) draw four views, the
   diagonal rows reusing the side profiles, where the other dogs have eight; and armoured Watson's
   clips are not drawn at one scale (walk 27 px tall against plain Watson's 25, idle 22 against
   26, run, sniff, eat, fetch, bark and sit likewise 10-15 % smaller), so he would grow when he
   starts walking. Visible now that he wears it in the dream (4.1, 4.2, 7.4: he follows Zampanò
   in 4.1 and 7.4); the next delivery should draw every armoured clip at plain Watson's scale. `tests/castAnimations.test.ts` records the four views.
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
