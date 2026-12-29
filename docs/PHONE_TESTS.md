# What to test on the phone

**Manual checks pending for the campaign revision.** Record the commit, build, phone, OS, orientation and
difficulty with each result. For a failure, include the scene number, the last input and what appeared.
Use a test save for NEW GAME, SKIP SCENE and both ending routes. Keep the player's existing save safe.

The game is the Godot one (the TypeScript game's apps are gone: tag `web-ts-final`). Two Android apps, both built
into `build/apk/` and signed with the repository's key (`godot/keystores/port-debug.keystore`), version 188 "2.1.7":

| App | Id | The APK to hand out | The test build |
|---|---|---|---|
| **SUPERVILLAINED: CRUSADER** (the game) | `com.zampano.supervillained` | `SUPERVILLAINED-release.apk` (`npm run android:release`) | `SUPERVILLAINED-debug.apk` (`npm run android:apk`) |
| **SV GREEN ZONE TEST** (the Green Zone walk alone) | `com.zampano.supervillained.greenzone` | `SUPERVILLAINED-greenzone-release.apk` (`npm run android:release:greenzone`) | `SUPERVILLAINED-greenzone-debug.apk` (`npm run android:apk:greenzone`) |

A release build has no DEBUG menu and runs on 64-bit and 32-bit ARM phones; a test (debug) build is for 64-bit phones,
and the game's test build has the DEBUG menu (the Green Zone app has none, in either build). Each installs over the
other build of the same app and keeps its saves.

**Keep existing saves.** Try an in-place update first. The old TypeScript apps used these IDs with a different
signing key, so Android can refuse that update. Uninstalling deletes local progress. Use another device or a
fresh test profile for an incompatible build. The old SV GODOT and SV GZ GODOT apps stored their saves separately.

For a browser check of the working copy, run `npm run build` and `npm run web:serve` on the computer.
Open the printed network address in Chrome on the phone over the same Wi-Fi. GitHub Pages hosts a
separate Green Zone test. Hold the phone upright unless a test says otherwise. In a browser the sound
starts after the first tap.

## The apps
- **Install** each release APK. If Android refuses, record the error and the version already installed.
- **The icon**: the purple square with the mint-green strokes and tree; on Android 13 and later with themed icons on
  (the wallpaper's colours), it turns to the theme's colours (the shape in one colour).
- **The splash**: opening the app shows the system splash (the icon's shape) and then the white screen with the blue
  logo in the middle, before the title.
- **The Green Zone app from its own icon**: the title (a glitch entrance, the music and the disco lights once the music
  plays, Zampanò's portrait, PLAY / OPTIONS / QUIT, TEST: THE GREEN ZONE under CRUSADER, the lives counter: tap it, and
  SUPERVOID.CODE at the bottom). OPTIONS: SOUND, MUSIC, SOUNDS, CONTROLS (the walk's alone), ART (the title comes back
  in the other bank), WORLD, LANDSCAPE, BACK. PLAY → the briefing → tap → the walk to the exit: the "You've been
  supervillained" snap, then Level End (stars one by one, RETRY and TITLE both ask first). Starve twice: Game Over,
  RETRY (asks first). MENU in the walk: the pause (RESUME, RESTART and QUIT TO TITLE ask first, the sound rows,
  CONTROLS).
- **The game's app**: the same title with NEW GAME / CONTINUE / COUCH / OPTIONS / GLOSSARY / QUIT.
- **Back on every screen**: on the title it is QUIT (the app closes); on OPTIONS, CONTROLS, a question, the pause,
  Level End and Game Over it goes back one step; in the walk it pauses, on the pause it resumes.
- QUIT closes the app; SUPERVOID.CODE opens the browser.
- Full screen (no status or navigation bar; after a swipe from the edge, the app goes back to full screen), the screen
  stays on during play. The notch or the camera hole: nothing of the title or the HUD under it.
- Send the app to the background during the walk (home button), come back: the walk is paused and the sound comes back.
- **LANDSCAPE** (OPTIONS, on by default): with the phone's rotation lock off, turn the phone: the title, the briefing,
  the walk, the pause and Level End lay out sideways; with the lock on, the app stays upright (more in "Sideways" below).
- **No DEBUG menu in a release build**: holding a finger on the SUPERVILLAINED lettering for two seconds (or F2) opens
  nothing (nor in either build of the Green Zone app). In the game's test build it opens the DEBUG menu (SPRITES,
  SOUNDS, ART, STAGES, GREEN ZONE, STORY UI, PLAY SCENE, BAND, GAMES); Back closes it.
- **Smoothness**: NEW GAME to an ending, and a level of each kind (a walk with a fight, an errand, a beat game, a word
  game, the flying bridge, the city of level 7): say how smooth it is, on which phone (model and Android version), and
  where it stutters.

## M1 — Scaffold and movement
- In the right-handed layout, put your thumb on the joystick side. Zampanò should walk in the direction
  you push. With RUN set to PUSH STICK, push all the way to run. Check the mirrored left-handed layout too.
- **A resting thumb**: put your thumb on the joystick's side and keep it quite still for a second, then push: he walks. Lift
  it, push again: he walks. The same in the band's fright half way: bark with the other thumb while the first one rests
  on the joystick, then push (in 2.1.4 and before, nothing moved him any more, even after SKIP SCENE).
- **A thumb put down during a card**: pick something up and, while its card shows, lift your thumb and put it back; or rest it
  on the joystick's side while the other thumb taps a scene's first lines away. When the walk is on, push without lifting:
  he walks. With RUN: HOLD (CONTROLS), RUN held through a card still runs after it.
- Walk behind a tree: the tree turns semi-transparent. Camera follows with a slight lag and sway.
- No pinch-zoom, no page scroll, no long-press menu. Text and pixels look crisp (not blurry).

## M2 — Core loop and HUD
- Walk the main road to the exit, then try the side lanes and loops. Look for groups of Treats on both
  routes. The park holds 160 in total.
- Half way: voices from off-screen ("HE'S COMING!", "GET READY!"), written only, with no bark (they
  are hiding, waiting for him), then a big NOW! fills the screen
  and Bagnaskiz, Jack and Watson rush in from the sides, frighten Zampanò, poop around him, run off.
- Eat bones: TREATS goes up, the hunger bar refills; after about 29 bones (each fills the digestion
  by 3.5 of 100) a poop bubble appears, then a poop: try doing it on the path (big brown stain) vs. in a bush/tall grass (tiny stain).
- Press PEE on a stain: the area turns green again; next to a tree/pole/bush you get "MARKING!".
- Watch the stars drop in half steps when the park gets dirty; let the hunger run out (−1 life).
- Walk into a puddle or next to a fountain with missing pee charges: they refill.

## M3 — Scenes
- Title (glitch entrance, disco lights: coloured beams sweeping, mirror-ball specks, a flash on
  every beat of the title music once it plays: at once in the app, after the first tap in a browser) → tap → briefing → tap → play. MENU (top right): resume, restart,
  sound, music, sounds, quit. Switch app / lock the screen during play: it comes back paused.
- With a saved story, tap NEW GAME twice, fast: NEW GAME? shows and stays, the story is still there (NO). The same on SKIP
  SCENE in the pause: the question stays.
- Walk through the EXIT gate. Watch the stars and bonuses, then check NEXT in the campaign and
  TITLE in the standalone Green Zone test. Try RETRY in both. Starve twice and try RETRY from GAME OVER.

## M4 — Threats and bonuses
- Cats run away around trees: run to catch them (+5 coins); BARK at a cat makes it freeze.
- A tennis ball pulls you in (pulsing rings): walk away and it wins, run away and you escape.
  Touching it = 2 s fetch, +5 s on the timer.
- Past halfway (or with a dirty park): "GREEN ZONE UNDER ATTACK", brown/glitchy world, Bagnaskiz
  the pug dirties the grass. Face him and BARK 3 times; then pee until the alarm stops.

## M5 — Polish
- Sound (in a browser from the first tap): barks, pee, poop, treats, alarm, stars, game over, music.
  Check the SOUND, MUSIC and SOUNDS items in the pause menu and in OPTIONS (saved across
  restarts): MUSIC changes only the music, SOUNDS only the effects (with a click at the new
  level), OFF silences each alone, SOUND: OFF silences both.
- Feel: shake on poop/hits, squash on eating, dust when running, leaves in bushes, splashes.
- Balance: a full walk should take 2–3 minutes and you should need several treats.

## M6 — Android
- Fullscreen (no status/navigation bar; swipe to peek), upright, screen stays on, the launcher icon as in "The apps"
  above.
- Hardware Back during play opens the pause menu, Back again resumes. Home → return: paused.
- Check 60 fps feel while running through the forest edges and during the attack effect.

## VG1 — Story mode

Start a fresh **test campaign** in the full app. Play without opening the Book on the first run.
At each chapter break, note what Zampanò wanted, where he was going and why the route changed.
Record any point where an optional line, a missed popup or a prior playthrough was needed to understand the next task.

### Getting through a scene

- Choose NEW GAME. The Green Zone opens with one level card. Later chapters combine their opening and
  the first scene cue on one card. Check that long cards can be read in both orientations.
- Tap during a line to finish the typing, then tap to advance. Double tap as a choice opens. The choice should
  wait for a fresh press. Turn the phone with the question open and check that all answers remain reachable.
- Collect the last item in different orders in **2.3, 3.1, 4.2, 4.3, 5.3, 6.1, 7.1, 7.4 and 8.2**.
  Read each card through to the end. The final card should appear once before the next scene action.
  Keep a thumb down through two cards in one walk, then move. Check that the selected action still works.
- In **1.2, 2.3, 3.1, 3.4, 5.2 and 7.2**, walk away from the leader. When the leader waits out of
  sight, follow the yellow arrow and name back. A house hiding Pierre in Venice can leave just his name
  above the roof. Check GLOBE, CURVED and FLAT upright and sideways. In **3.1**, the bell's CLONG. should stay
  clear of PIERRE WAITS. In **6.3**, the arrow should lead to the missing men first.
- With a keyboard connected, press the round button and Space together in **1.1**, then try B at the same
  time. Listen for a single bucket echo per press. A new press should work immediately. Try DRINK with the
  button and Space together in **8.3** and check for a single sip and sound.

### 1 — The park, the bowl and the ball

- **1.0–1.2** Finish the Green Zone walk. In the sandpit, stop or bark under the bucket, then walk to lift it.
  Try both routes to the ivy gate. Follow the Professor, walk steadily to the dark corner, race to the desk
  and finish the lessons. Check the five lessons in the Book on a later pass.
- **1.3** Watch Sbrimbrulòn drink. Try the bowl with and without barking during the scare. Bagnaskiz
  covers it, Watson slides it away with one CLONG. and Jack blocks the straight road. Follow the arrow
  through the hedge to Santina's gate. On replay, leave the pug, return and press the button when prompted.
  The optional paw question should appear only once.
- **1.4–1.5** Bark near Gomona three times and Menomale once. Take Santina's ball to her gate and watch
  Zampanò run off with it. Try either answer at bedtime. Look for the ball beside him and read his reason
  for wanting to be a knight before the sail appears.

### 2–4 — From Champagne to the Adriatic

- **2.1–2.3** Try the gaps and the moving columns under the slipping helmet. VOW in a lull at each of
  the three rings. On the road, bark Jack's group away. Leave a foe behind until he is offscreen and
  use the arrow to find him. Collect sword, belt and shield. Block a squire's swing, then strike.
- **3.1–3.2** Follow Pierre to Venice. Inspect the ships and count the empty berths. Take the collecting
  bowl to six tents, then try the island fares and the lords' plate. Check whether the player understands
  why the fleet is ready but the pilgrims cannot pay.
- **3.3–3.4** WEEP twice in the pauses in Saint Mark's. On the Lido, collect the food, follow the bread
  seller and deliberately get caught. Both should restart at the last safe checkpoint. Listen by the
  council awning, leave the ring and return. The five seconds should accumulate only within earshot.
  Check that the bargain over Zara is clear even if the whispered fragments were missed.
- **4.1–4.3** Load the galleys, raise shields to the beat and row the skiff. Feed all three horses.
  Hear four rumours, ask the Marshal where the fleet is going, retrieve the scattered stores and row
  into harbour. Compare his explanation with the bargain heard in **3.4**.

### 5–6 — Zara, winter and Corfu

- **5.1–5.2** Carry the objection and reply across the quay. After climbing the wall, leave the ladder
  and stand still elsewhere for more than three seconds. The hold should stay empty and point back.
  Return, stand still for three seconds, then follow the stolen red cloth.
- **5.3–5.5** Hear the three claims, choose whom to obey, get through the brawl and bring back the crosses.
  Compare barking with landing a sword blow on a Christian. Only the sword hit should cost Grace.
  Send a letter to Rome, stow the sail and use CHALK near the board to uncover the debt.
- **6.1–6.3** Take rations to the tents. Share the last loaf or play dice and note the choice for **7.7**.
  Follow the talk from the cook to the council. Each clue should reveal the next, with the last heard
  before the puzzle. At Corfu, help Pierre gather his men and advise him before loading the ships.

### 7 — Constantinople

- **7.1–7.2** Inspect the walls, roofs and domes. Watch who looks back. Row the prince, then follow the
  Doge's banner under the bolts. Hold for 18 seconds or rout all three axe-men. With a foe still standing,
  move more than six tiles away and wait. Check for the paused hold and the arrow back. Return to finish,
  then carry word past the fire to the land camp.
- **7.3** Ride at Pierre's right shoulder. Follow the calls to walk, gallop and halt. The place ring turns
  blue when level. Fall behind until Nerve breaks and check that the retry puts him beside Pierre.
  Watch who turns back across the canal and whether a blow is struck.
- **7.4–7.5** Visit four sights. Try the bread seller's lane and sit in the ring. Her loaf adds a Book
  entry and leaves the four-sight requirement unchanged. On the next visit, collect both chests and
  read the third, empty chest at the harbour. Lead the woman through smoke to the familiar courtyard.
  Outrun her, follow the arrow back and check that the gate waits for both.
- **7.6** Walk in and out with the envoys. Running in returns you to the entrance. On the way out,
  try running, being caught, and running into a guard at a doorway. A simultaneous catch should give
  only THE AXES CROSS and one reset to the previous doorway. Turn back and check the arrow follows
  the room you occupy. Walk out through the side rooms.
- **7.7** Listen to the oath, lower the bridge, then try to hold Aleaume by the foot. The tug always ends
  with him getting free. Sharing the loaf in **6.1** gives his voice and a visible route. Otherwise follow
  the rattle of mail without a goal marker.

### Two endings and the return home

Use separate test campaigns for the two full routes. A replay lets you try another choice within a scene
while preserving the original campaign outcome.

| Check | THE KNIGHT | THE WITNESS |
|---|---|---|
| **7.8** After the page turns from Clari to Niketas | Get close and use CALL once in a lull. The pilgrim hears Zampanò. | Wait through the 16-second window, or call only while the street is loud. Niketas intervenes once. |
| **8.2** Who made them listen? | He quotes his own call. | He credits Niketas, even if his own call was drowned out. |
| **After 8.4** | The ending card reads THE KNIGHT. | The ending card reads THE WITNESS. |

- **7.8** In both cases Jack lets go and the girl gets away. Check the Book for the line they heard.
  Try a drowned call followed by a heard one in the same window. Only the heard call should count.
- **7.9** Try declaring the lamp and hiding it. Gather the treasures and intercept sacks. A sack in his
  mouth slows him and muffles his bark. Deliver it at a post or the pile. If he hides the lamp and
  returns most of the sacks, Aleaume should acknowledge only the sacks. Neither choice changes who spoke
  in **7.8**. Below 90 Supervillained, fight through the dream trials until he can wake.
- **8.1–8.2** Gather 16 dream scraps. Steer through scrambled controls until they settle. In the study,
  compare four objects with the wonders seen in the dream. Check the account of the lamp and the drawing
  choices. The bowl drawing should always be available.
- **8.3–8.4** Walk unarmoured to the bowl. Stop and bark, then walk on. When Bagnaskiz steps aside,
  use DRINK beside it and watch the bowl slide back before the title appears. Eat 27 Treats on the way
  to Santina. PUSH her ball through the bars. Watch the background while she asks who told him.
  Can the player see the next dog reach the same bowl and drink before the cut? Record the answer
  separately in portrait and landscape.

## Mini-games
Play each one upright, then again with the phone held sideways (OPTIONS > LANDSCAPE).
- Every game: the joystick and the walk's buttons are gone while it runs; MENU still opens the
  pause, and a press on it plays nothing. A finger counts when it goes down, not when it lifts.
  A line that names an input says where to tap on a touch screen and names the keys on a keyboard.
  At the end a banner holds its line on the board for 1.5 s (the `star` sound when won, the
  `empty` one when lost: the tugs, a beat game short of 8), then the scene goes on; the letter
  goes on at once, with no banner. A won game played roughly (the boat, the ladders, the rumour,
  the bridge) ends on a yellow-framed banner with what went wrong and A SMALLER REWARD (the
  rumour words its own: IN ORDER, AT LAST). The HUD's objective goes when the game ends; the meter
  notices come after the board's hold, never over it. SKIP SCENE during a game's end keeps its
  reward. Turn the phone during a game, and
  again under the pause: the board is laid out again and nothing is lost.
- **4.1 and 4.3, the beat games**: the level's music drops low while they run and comes back
  after, and each game plays its own: 4.1 a drone and a chanted *Veni Creator* from just before
  the first beat to the last; 4.3 a two-note horn on the count-in, then a drum every beat. The
  clicks are softer after the count-in. All of it is on the SOUNDS level: silent at SOUNDS 0. A
  small Zampanò (or the `?as=` dog) at the board's left marches (4.1) or pulls an oar (4.3) for
  each beat struck; the stage's dog is hidden during the game and back after it. At SQUIRE they
  are slower: 61 and 54 BPM (72 and 64 at KNIGHT). On the shortest phones (192 x 310 to 216 x 348)
  the board's title disappears under a notice and comes back when it goes. The first cue slides in from the far end of the track, then two count-in clicks (the
  frame pulses on them) before it reaches the frame. A tap anywhere on the screen counts. The score reads "n/12  NEED 8" and turns
  green at 8. One tap a beat: tapping all the time loses beats and cannot win. A second tap for
  a beat already tapped says ONE PRESS A BEAT and loses the next beat, except a quick double tap
  (within a tenth of a second) and a tap on the beat after one TOO EARLY, which cost nothing; a
  tap late for a beat missed says TOO LATE and costs nothing more. A banner rises beside the track for each beat
  struck and fades, never over the box or the track. The hint reads TAP ON THE BEAT (SPACE ON THE
  BEAT on a keyboard). The endings: THE BANNERS RISE AS ONE or THE FLEET SAILS ALL THE SAME (4.1);
  IN STROKE, INTO THE HARBOUR or INTO THE HARBOUR, OUT OF TIME (4.3). Lose one (tap nothing):
  after a moment TRY AGAIN and GO ON appear under the banner. Taps during that moment do nothing,
  and a finger already down then picks nothing when lifted. TRY AGAIN starts it again from the
  count-in; GO ON goes on with the small reward. With keys the first Enter only lights TRY AGAIN;
  the arrows move between them. Lose twice: both buttons are still there. Upright and sideways,
  nothing is off the screen.
- **4.2, the boat**: a drawn dusk scene in place of the stage: the skiff with Zampanò rowing and
  Watson in the bow, the transport's hull on the right. Tap slowly: the DISTANCE bar's frame is
  yellow when a stroke is safe. Too fast: TOO FAST: WATER IN THE BOAT; a full boat: SWAMPED! HALF
  THE WAY LOST, and Watson bails (BAILING OUT...) before a stroke counts again. ALONGSIDE! at the
  end. Does the caption stay on screen? Upright, the transport's end stands on the right with its
  door whole and some hull past it; at ALONGSIDE! the skiff's bow is at its rope. Mash until it
  swamps, then finish: SWAMPED ONCE / A SMALLER REWARD under ALONGSIDE!, +2 SENTIMENT (+4 with no
  swamp).
- **5.2, the ladders**: tap the middle to climb, a side to change ladder (keys: UP or Space, and
  < >). Upright the bar's two lines are the climb and the sides, never split in the middle of
  one; the count leads the climb (on a view under 200 px wide it ends the sides instead). A stone that hits him (STONE!) slides him down 4 whole rungs. Upright the warnings blink
  just under the HUD, clear of the meters; sideways the three tap zones are named along the
  bottom. UP AND OVER! at the top. 99 rungs: about 20 s for a quick thumb, about 35 s for a slow
  one. A press climbs at most five rungs a second; a tap too soon waits its turn and is not lost.
  The stones come faster near the top. Upright he stands in the lower middle and the wall scrolls
  from the first rung; on a tall phone the climbed ladder shows below him, with the ground (earth)
  at the wall's foot at the start. A stone blinks over its ladder and reaches him equally late on
  every phone, upright or sideways, low or high on the wall. Take two stones or more: UP AND OVER!
  over 'N STONES TAKEN' and A SMALLER REWARD on a yellow frame, +2 SUPERVILLAINED instead of +4.
  Does the climb feel too long, or the pace sluggish?
- **5.4, the letter**: tap a word to change it (its left third steps it back), then READ IT ALOUD
  AND SEND IT. The answer from Rome comes on the paper in red ink (sideways, on a paper of its
  own; on a 16:10 tablet across the table in the letter's place), with WRITE IT AGAIN and HEAR
  THE ANSWER OUT under it. A double tap on SEND does not also
  press the next button. With the keys: the first arrow or Enter only lights a button; on a lit
  word < > step it. Every button is on screen, even on a short phone. The whole letter counts:
  after it, +4 GRACE −2 STANDING and AN HONEST LETTER (TOOK THE CITY, OUR DEBT TO VENICE, PENITENT
  or DEEPLY SORRY), +1 GRACE +2 STANDING and A LETTER OF EXCUSES (none of those), else +2 GRACE and
  A HALF-HONEST LETTER; the envoy says how the barons took it; the answer from Rome is the same.
- **6.2, the rumour**: the pieces arrive one at a time; tap them in the order they happened. A
  piece out of turn blinks red and GARBLED: THAT CAME LATER takes the heading's place, with no
  notice over the paper. A piece out of turn is a slip (tapping it again is not another; double-tapping the right piece
  is none: the pieces wait a moment after each one is placed). With one
  slip at most: THE WHOLE OFFER on a green plate, +3 SUPERVILLAINED; more: IN ORDER, AT LAST on a
  yellow plate, +2. The plate stands above the paper in the heading's place (the heading goes),
  one line; the meter notice comes only after the board goes. On the shortest phone (192 x 310)
  and a 16:10 tablet sideways (320 x 198), does it touch the HUD's objective or any of the six
  lines?
- **7.1 and 7.7, the tug**: tap anywhere (or Space) to row the prince, then to hold Aleaume back;
  the caption over the board is worded for taps or for SPACE. Both are lost by design: THE
  SHOUTS SEND THE BOAT BACK, HE WRIGGLES FREE. The painted Golden Horn and breach are not
  stretched, and the wall repeated to their left joins with no seam; sideways the caption at the
  breach sits above the art (in 7.1 it sits under the prince, as upright).
- **7.7, the flying bridge**: before the drop a tap anywhere drops the bridge (the bar reads DROP
  in all three places), and the arrow keys do nothing (no click); once it bites, taps on the sides
  haul her ropes (< HAUL, OVER n/6, HAUL >).
  On a keyboard the bar names SPACE. Sideways, Mourtzouphlos's tents and his head stay under the
  HUD, clear of the meters and MENU, and his shout never covers his face. The board holds THE
  BRIDGE HOLDS for 1.5 s, then the card. Tap again and again while the end is low: no notice
  appears; the bar's middle reads TOO LOW (orange) with a strip that empties, then STEADY! (red)
  with a longer strip and a dull sound, and the sides go blank during the wait. A well-timed drop
  shows only THE BRIDGE BITES. A torn bridge reads TORN! on the bar, with no notice. Double-tap
  the card before the game: the first moment's taps do not count as a miss. The dawn sky reads
  smooth, with no speckle, upright, sideways and after turning the phone. The last man over makes
  one sound (the star). With `?story=7.7&as=bagnaskiz` (the web build's address), the crowned
  Bagnaskiz is at the ropes and a crowned king on the hillock. Miss twice or more (or tear and miss), then finish: THE BRIDGE
  HOLDS over 'MISSED TWICE' and A SMALLER REWARD on a yellow frame, +2 SUPERVILLAINED.

## Saves, meters and replays

- **CONTINUE** Close the app during a story scene. Reopen it and check that CONTINUE starts the first
  unfinished scene. Complete it once. Check that the next scene opens and its predecessor appears in cyan
  under OPTIONS → LEVELS (REPLAY). On a completed campaign, CONTINUE from the title should open LEVELS.
- **Migrated saves** If a test save contains gaps, compare the earliest missing scene in LEVELS with the
  CONTINUE destination. Finish it. Previously finished scenes should stay complete and the player should
  have to finish any remaining gaps before seeing the ending.
- **Replay** Note the campaign meters, purse, story choices and Book entries. Replay a finished scene and
  make different choices. On returning to LEVELS, compare the saved values. Only newly discovered One-Dog
  Band instruments, the radiator and knight's kit pieces should carry over from a completed story replay.
  Replay the Green Zone and compare the campaign coins and play time on COUCH. Both should stay unchanged.
- **Restart and skip** In a test save, collect a reward and restart before finishing. Check that the reward
  can only be earned once. Where SKIP SCENE is available, check that it asks first and keeps what was already
  earned. Skip **2.3** before getting the sword. COUCH should show ARMOUR, and sword and shield should work
  in the next dream fight. In **8.2**, check which drawings are available after skipping a scene with marvels.
- **Sentiment** In levels 2–7, check the fade of up to two points at each scene start. Restarting should
  not stack the loss. Check the cost and lock at **5.1** (10 to speak up) and **6.1** (8 to share).
  In **7.8**, a heard call costs 5 if available. Below 5 the call still works and the reserve stays intact.
- **Grace and Standing** Compare the way he tells the story in **8.2** with his Grace. The ending has one
  line each for Grace and Standing. Changing these should leave the ending chosen in **7.8** intact.
- **Pause** Try every TEXT speed and check it survives reopening the app. In WONDERS BOOK, check section
  icons, the AT HOME section and the last lines of each page. Look for headings separated from their entries.
- **Music** Check the intro on reading screens, Green Zone music in level 1 and the chapter tracks in
  levels 2–8. Note any overlap or silence after pause, restart or return to the title.

## Errands
- Each level from 2 to 8 has one or two errands: a big stage of its own, things to gather and
  foes to bark off or fight. The objective line ends with the count ("... - FOOD 12/40") and the
  fight bar says ROUTED n/N.
- 2.2: the alms on the tournament field (bark only, three cutpurses and Bagnaskiz). 2.3: bread and water at the
  farms on the road south (Jack, three lads, five farm dogs; the stream crossed at the roads and
  two fords). 3.2: the fares over the whole camp on Saint Nicholas; 3.4: the boats' food at the
  landing. 4.1: the stores to the galleys; 4.3: from deck to deck after the squall. 5.2: the
  quarrels below the walls (stray dogs); 5.3: the torn-off crosses in the streets (a sword blow
  on a man costs Grace, as in the brawl). 6.1: bread, water and firewood in the winter camp;
  6.3: the ships' stores at Corfu. 7.9: the burned quarter and its looters, then the pile on the
  same stage. 8.1: the scraps of the dream; 8.4: treats on the long way round to Santina's gate,
  her ball in his mouth (bark only).
- Bagnaskiz's toll (2.2, 3.2, 5.2, 6.1, 7.9; crowned in 7.9): a few tiles off he trots to a store
  near you, a violet ring round it, and puts his paw over it; bark (or strike) before the ring
  fills, or take that store first. Is the ring easy to see, and is the store he goes for on screen?
  Let him take a store, suffer a knockdown and continue. The stolen store should stay gone and there
  should still be enough to finish the errand.
- The things bob over the ground; the pointer at the edge goes to the nearest one. Once enough are
  gathered and a foe is still standing, it points to him ("STILL STANDING").
- Knocked down in an errand: UP AGAIN where you fell (not back at the start), and the foes you
  routed stay gone.
- Does gathering feel like the Green Zone's treats (about two to three minutes a level)? Too long
  or too short somewhere? Note the scene.

## Treats in the dream, the bullies at the treats, the knight's kit
- Follow the groups of Treats on the lawn and in the study. Check that the quiet stretches stay clear,
  including the church in 3.3, the ride in 7.3, the throne room in 7.6, the breach in 7.7 and the
  return to the bowl in 8.3. In 8.4 the Treats are the errand's own things. Eating one should produce
  the Treat sound and hop without a hunger bar or score. After about 29 look for a poop bubble,
  POOP IN A BUSH! (once a scene when cover is close), the
  hiding rings round the nearest bush, then the squat and the pile, as in the park. The digestion
  carries over from one scene to the next. Carrying a sack in 7.9 he eats nothing.
- In a quiet walk (no sight cones, no chasers, no nerve), about ten seconds in, a bully in his
  dream costume (Jack, Watson; the Emperor in level 7) comes in from 9-13 tiles off: "... IS AT
  YOUR TREATS: BARK!". He goes for the treats nearest you, eats them and jeers. Two barks near him: YELP!, he
  runs off and fades. Is he easy to find? Does he come too often, or too rarely?
- Each errand from 2.2 to 8.1 hides one piece of the knight's kit, far off the errand's path,
  beside a wall or a thing. Within about 7 tiles: "A SCENT... SOMETHING OF A KNIGHT" and wisps;
  near it, a glint. Picking it up shows it close up and "THE KNIGHT'S KIT: NAME (n/12)". The
  Wonders Book has THE KNIGHT'S KIT and the treats eaten, poops and bullies barked off.
- Is the kit too hard to find on a phone, or too easy? Note the errand.

## Sideways (OPTIONS > LANDSCAPE)
- With the phone's auto-rotate ON and OPTIONS > LANDSCAPE: ON (the default), turn the phone: the
  game turns with it and lays out sideways (title: lettering and dog on the left, buttons on the
  right; menus in two columns; the walk with the joystick and buttons at the bottom corners).
  Turn it back: upright as before. With auto-rotate OFF the game stays as the phone is locked.
- OPTIONS > LANDSCAPE: OFF: the app goes back upright at once and stays upright, held any way.
  It is remembered: the next launch starts upright.
- Sideways, try every screen once: OPTIONS, CONTROLS, the pause menus, a dialogue with choices,
  a card, the LEVELS menu, the WONDERS BOOK, COUCH, GLOSSARY, a mini-game, a fight, the level end.
  Anything cut off, overlapping or hard to reach with the thumbs? Note the screen.
- Turn the phone in the middle of a walk, a dialogue and a mini-game: nothing is lost, the
  controls still answer.
- On a phone with a camera hole (Android 15 or later): held sideways, turn it end for end to the other sideways without
  stopping upright: within a second the game stands clear of the hole on its new side, with no black strip on the old one.
- On a 320-px phone at a pixel ratio of 1.75 the game is 270 px wide at 2x with thin bars at the
  sides, and 270 tall held sideways. On an old 384-px Android at 1.5 it is unchanged upright (192
  wide at 3x) and 270 tall at 2x held sideways, with thin bars above and below. Where the view
  changed, the joystick and buttons are a third smaller than before.

## iPhone

In GitHub → Actions → iOS build → Run workflow, choose the branch containing the exact revision under test.
Check the commit on the run before using its artifacts. The workflow builds
`SUPERVILLAINED-ios-unsigned.ipa` (sideload it with your Apple ID: Sideloadly or AltStore) and a simulator app (README,
iPhone / iPad). The app is **SUPERVILLAINED: CRUSADER** (`com.zampano.supervillained`): upright, full screen, no status
bar, the screen kept on, the logo on white at launch. QUIT shows the goodbye card (iOS apps do not close themselves).
Then the checks above that are not Android's own (Back is Android's).

## The web builds

During a walk, switch to another tab or another app, wait, come back: the music stopped meanwhile, and the walk is PAUSED. On a
computer, hold an arrow and click another window: PAUSED too, and he does not walk on by himself.

Both are installable pages (a PWA): in Chrome on Android, the menu's "Install app" (or "Add to Home screen") puts the
game on the home screen, full screen; on an iPhone, Safari's Share > Add to Home Screen. Installing needs a secure page:
the Green Zone test on GitHub Pages installs; the build served on the LAN over plain http plays but does not install.
Once played on a secure page, it opens with no network (from the copy the browser keeps; open it from the installed
icon or from the address ending in `index.html`). The first time the Godot page opens where the TypeScript page was (the
Green Zone test on GitHub Pages), it takes over the TypeScript game's saves of that browser (the settings, the Green
Zone's bests and coins, the story), once: check that the bests and the settings are still there. The old page's saves
stay as they were.
