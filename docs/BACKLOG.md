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

## Deferred by the owner

1. **Combat** (the fights of 2.3, 5.3, 7.2 and the BARK / SWORD / SHIELD modes) is a draft the
   owner has not played yet: no balancing or rework until then. Open question kept for that
   pass: shield by gesture is a pulse (one blow), shield by key a hold (`walk.ts` →
   `combat.raiseShield`).
2. **Mini-games** are a side problem for now (item 1.1 above included).

## 1b. Next gameplay pass (found or deferred in gameplay pass 1)

1. **Green Zone tips can be lost**: a surge within 3 s of the digestion warning replaces POOP IN A
   BUSH!, and a tip that fires during an attack is hidden while the countdown runs; each tip shows
   once, so it is gone. Queue them.
2. **The hide ring is faint** (green on grass) and drawn under the characters.
3. **Goal names wrap**: `GOAL_POINTER.CAPTION_MAX_W` 96 is 12 letters, so THE HEDGE GAP, SANTINA'S
   GATE and THE CHAIR LEG take two lines; 104-112 would keep them on one.
4. **He walks on the spot against walls**: the walk animation, his facing and the camera's look-ahead
   follow the stick, not his actual motion (pushed into a hedge he plays a full walk without moving).
5. **The sideways view is short on a portrait phone**: 4.5 tiles walking, 3.9 running (22 tiles up);
   a horizontal look-ahead of about 40 px gives 5.3 / 4.6. Belongs with the level-design pass.
6. **His facing flickers when the thumb sits near a sector edge** (2-3 changes a second); hysteresis
   must not break the keyboard diagonals (up+right is only 4 degrees inside its sector).
7. **Green Zone, after playing**: the ambush timings (§5.3), the attack's grace (`ATTACK_GRACE`), surge
   stains as cleaning targets, the ball's magnet arming time. The hunger numbers were set with bots
   (`tests/balance.test.ts` and the probes), not by play: play them on a phone.
8. **Level 1 scene fixes, with the owner's rewrite**: 1.1's bucket starts down then lifts at once
   (`ch1.ts`, stillT starts at 0); the lecture lines in 1.2 and 2.3 go by while the leader walks (the
   leader should pause); a `guide` walk option for 1.3's hedge gap and the lull walks (2.2, 3.3, 7.8).
9. **Phone UX, menus**: a resting ghost joystick (decide after a phone test), CONTROLS in the Green
   Zone's pause, a confirmation before RESTART SCENE / SKIP SCENE.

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
is to be changed.** The Green Zone walk got the band's ambush and more treats first (see
`DECISIONS.md`).

**Who wears armour, and where.** The owner's decision: in the dream (levels 2-7) the cast wear
their armour throughout, on the stage and in the dialogue portraits: Sbrimbrulòn, Confusione,
Jack, Watson (a Venetian sailor, 4.1, 4.2, 7.4) and Santina (a woman on the walls of
Constantinople, 7.3), whatever the script names (`dreamCostume` in `campaign/state.ts`); plain on
the lawn and in the study. Bagnaskiz keeps his dream faces (the marshal, the emperors) until his
announced redesign. For the story rewrite: the armour carries a crusader's red cross, also on
Watson the Venetian and Santina the Greek woman; and in 2.3 Jack, who wants the armourer's things,
already wears his own.

## 5. Polish and release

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
6. **APK size** (~40 MB debug): mostly the recorded music (`assets/music`, ~6 MB a track).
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
