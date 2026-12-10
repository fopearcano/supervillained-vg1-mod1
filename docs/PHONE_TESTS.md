# What to test on the phone

Run `npm run dev`, open the `Network` URL in Chrome on the phone (same Wi-Fi), portrait.
Or install the debug APK (see README → Android).

## M1 — Scaffold and movement
- Put your thumb anywhere on the left 60% of the screen: a joystick appears there; Zampanò walks
  in the exact on-screen direction you push (up = up the screen). Push all the way to run.
- Walk behind a tree: the tree turns semi-transparent. Camera follows with a slight lag and sway.
- No pinch-zoom, no page scroll, no long-press menu. Text and pixels look crisp (not blurry).

## M2 — Core loop and HUD
- Walk up the main gravel road: a bone every two or three steps all the way to the exit; plenty
  more out on the side lanes, spread over every loop and the quiet lane along the west and south
  edges (88 in all).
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
  every beat of the title music once it plays after the first tap) → tap → briefing → tap → play. MENU (top right): resume, restart,
  sound, music, sounds, quit. Switch app / lock the screen during play: it comes back paused.
- Walk through the EXIT gate (top of the map, two posts under an iron rail): stars pop one by one, bonuses, NEXT/RETRY; best score
  shows on the title. Starve twice → GAME OVER → RETRY.

## M4 — Threats and bonuses
- Cats run away around trees: run to catch them (+5 coins); BARK at a cat makes it freeze.
- A tennis ball pulls you in (pulsing rings): walk away and it wins, run away and you escape.
  Touching it = 2 s fetch, +5 s on the timer.
- Past halfway (or with a dirty park): "GREEN ZONE UNDER ATTACK", brown/glitchy world, Bagnaskiz
  the pug dirties the grass. Face him and BARK 3 times; then pee until the alarm stops.

## M5 — Polish
- Sound starts after the first tap: barks, pee, poop, treats, alarm, stars, game over, music.
  Check the SOUND, MUSIC and SOUNDS items in the pause menu and in OPTIONS (saved across
  restarts): MUSIC changes only the music, SOUNDS only the effects (with a click at the new
  level), OFF silences each alone, SOUND: OFF silences both.
- Feel: shake on poop/hits, squash on eating, dust when running, leaves in bushes, splashes.
- Balance: a full walk should take 2–3 minutes and you should need several treats.

## M6 — Android
- Install the APK: fullscreen (no status/navigation bar; swipe to peek), portrait locked, screen
  stays on, launcher icon is Zampanò's face.
- Hardware Back during play opens the pause menu, Back again resumes. Home → return: paused.
- Check 60 fps feel while running through the forest edges and during the attack effect.

## VG1 — Story mode
- Title → NEW GAME (or LEVELS → 1 THE GREENZONE: the list has no BEGIN row). Level card, then each sub-level card ("what happens" +
  source). Tap advances dialogue (a first tap finishes the typewriter). MENU pauses: resume,
  restart, skip, Wonders Book, sound, quit.
- **1.1** pastel Jerusalem in armour, walk to the city: it never gets closer; the slap wakes him.
  **1.2** pick up the memory shards falling from the Professor's sentences (they unlock levels in
  the story menu). **1.3** cross the lawn unseen (cones turn red when they see you; bushes hide you)
  or pay the toll. **1.4** bark Gomona and Menomale away, bring the ball back, and he runs off with it. **1.5** find the dog bed under the desk.
- **2.x** dark wood (evade the beasts), falcon chase + flying stag, the preacher (BARK = preach,
  spends Sentiment), Fortune's wheel.
- **3.1** wonder hunt (LOOK at sparkles; MARVEL popups fill the book). **3.3** weeping rhythm.
  **3.4** stealth: listen at the barons' tent for 6 s without being seen.
- **4.1** parade rhythm, **4.2** calm rescue, **4.3–4.5** black holes (purple cards, one value each).
- **5.2** ladders rehearsal, **5.4** the letter (pick euphemisms), **6.1** catapult (tap at the right
  power), **6.2** put the rumour in order, **6.4** thirst march: the lake moves away when you get
  close.
- **7.3 the vanguard (key test)**: walk at the usurper with the joystick at *walking* tilt. Full
  tilt = "DO NOT CHARGE", pulling back = "DO NOT TURN BACK", standing still also drains the NERVE
  bar; if it empties the line breaks and you restart. Sbrimbrulon and the count walk beside you.
- **7.4** sightseeing, then a fire spreads: run to the far corner. **7.5** sneak past a flailing
  emperor (no running). **7.6** walk in, speak, walk out — running restarts you. **7.7** mash to hold
  Confusione back (you are meant to lose), then follow him through the hole.
- **7.8 decides the ending**: BARK three times at Jack to make him let go (THE KNIGHT ending), or
  walk on to the pile (THE ALPHA-DOG). Then JERUSALEM / LOADING… never loads.
- **8.1** scrambled controls in a shattered dream with a hound behind you; they settle near the
  end. **8.2** place the relics (one per marvel) and the altar. **8.3** the lawn vanguard without
  armour → YOU HAVE BEEN SUPERVILLAINED. **8.4** the right answer is greyed out. Then the
  Professor, the ending card, THE END.
- Close the app mid-level and reopen: STORY → CONTINUE resumes at the first unfinished sub-level.
- Music: the intro on the reading screens, the Green Zone track in the 1.0 walk and level 1, each
  level's own recorded track in levels 2 to 8 (ASSETS.md, Sounds and music).

## Playability and systems pass
- At the start of each dream scene a grey notice says "-2 SENTIMENT: THE FEELING FADES". Looking
  at marvels and weeping on the beat fill it again.
- Big actions show their cost ("(-10 SENTIMENT)"). With too little the option is grey with
  "TOO UNMOVED: NEEDS 10 SENTIMENT" — try 4.4 (atone), 5.1 (speak up), 6.5, 6.6, 7.6. At 7.8 each
  bark at Jack costs 5.
- 7.3: with Standing below 45 the count of Saint-Pol keeps his distance; above 65 Flanders comes
  back beside you. The nerve bar drains less with more companions. 8.3: Watson crosses the lawn to
  you only with Standing 60+.
- 8.2: the altar card depends on Grace (glows / crooked / chew toys); the ending card has a Grace
  line and a Standing line.
- Ladders (5.2, 7.2) are longer now: tapping faster than about 8 per second does not help.
- 2.1: CHECKPOINT notices; being caught sends you back to the last one.
- Pause → TEXT: NORMAL/FAST/INSTANT/SLOW changes the dialogue speed (kept after restarting the app).
- Story menu → a level → its scene list: finished scenes in cyan can be replayed; the card says
  REPLAY and your meters/book do not change afterwards.
- Book (pause → WONDERS BOOK): icons per section, AT HOME first, no heading alone at the bottom
  of a page.

## Errands (every level holds the Green Zone walk's action time)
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
- The things bob over the ground; the pointer at the edge goes to the nearest one. Once enough are
  gathered and a foe is still standing, it points to him ("STILL STANDING").
- Knocked down in an errand: UP AGAIN where you fell (not back at the start), and the foes you
  routed stay gone.
- Does gathering feel like the Green Zone's treats (about two to three minutes a level)? Too long
  or too short somewhere? Note the scene.

## Treats in the dream, the bullies at the treats, the knight's kit
- Every story walk has treats in the Green Zone's little groups along the ways, the lawn and the
  study included (none on 7.3's ride; in 8.4 the treats are the errand's own things). Eating one: the treat sound and the hop, no
  hunger bar, no score. After about 29 a poop bubble, POOP IN A BUSH! (once a scene), the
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
