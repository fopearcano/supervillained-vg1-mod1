# SUPERVILLAINED — the story (canonical)

This is the story the game plays: chapter files `godot/src/content/campaign/chapters/ch1.gd` … `ch8.gd` are its
implementation (the code paths below are under `godot/src/`), and where this document and the code disagree the
code is a bug. Sources, editions, what is attested and what is invented, and how old saves are migrated:
[`STORY-SOURCES.md`](STORY-SOURCES.md).

## Premise

Zampanò is a small Maltese dog in a neighborhood where every other dog can walk straight to the
water bowl and he cannot. Bagnaskiz, the pug, takes a toll at the bowl; Jack mimics him; Watson
drags the bowl out of reach. Santina, a nerd who believes in nothing, has had her ball stolen by
Gomona, a rich, fat Pomeranian, and her thin, hysterical shadow Menomale. His father, the
Professor, Alex Bearder, is a medieval historian rehearsing a lecture on the Fourth Crusade: before the
crusade, what was a knight? Under the desk, Zampanò takes every word personally.

Tired of the runs and the bullies, Zampanò falls asleep in his own dog bed under the
Professor's desk, with Santina's ball (which he could not help running off with), and dreams **one
story: the Fourth Crusade, 1202–1204**, from the preaching in Champagne to the sack of
Constantinople. He dreams it from the position of **Robert de Clari, a minor knight of Picardy**:
a man who signs up, is counted, is told little, follows his lord, sees marvels, gets the coarse
silver, and later writes it all down "the strict truth" as he understood it. The leaders' room
belongs to **Geoffroi de Villehardouin**, the marshal, who signed the contracts and tells the
story of agreements kept and broken. The city's side belongs to **Niketas Choniates**, a
Byzantine official and historian, who watches the strangers arrive, loses his house and writes
the sack as grief. The three accounts are kept distinct and are allowed to disagree.

The dream does not make Zampanò a hero of history. It makes him a small knight who learns how
little a small knight decides, what a promise costs, and that the most honest thing he can bring
home is a story told at his real size. He wakes *supervillained*: with character (the dream
does not let him go before he has enough of it: 90 or more). On the lawn he
walks the direct path to the bowl beside his friends, and Bagnaskiz steps aside.

Two things never happen: nothing physical comes back from the dream, and no other crusade or
dream cuts in. 1203 and 1204 are kept apart, and the three emperors called Alexios are kept
apart: Alexios III (who flees in 1203), the young Alexios IV (the prince on credit, crowned 1203,
strangled January 1204) and Alexios V Mourtzouphlos (who takes the throne in 1204 and flees).

## Who is who

| Greenzone | In the dream | Notes |
|---|---|---|
| Zampanò | a small knight of Picardy, in Robert de Clari's place | Not Clari himself: the dream borrows Clari's position (his lord, his brother, his share). |
| Confusione | Aleaume of Clari, a clerk, Robert's brother | Calls him "brother". The breach (7.7) is Aleaume's deed, not Zampanò's. In his mail throughout the dream, from the road (2.3) on (the owner's decision): at the breach its rattle guides Zampanò (7.7); at the pile he claims a knight's share (7.9). |
| Sbrimbrulòn | Pierre d'Amiens, his lord | The walk beside Pierre (7.3) is the dream's emotional centre. In his armour throughout the dream. |
| Bagnaskiz | the marshal, Geoffroi de Villehardouin; also the faces of Alexios III and Alexios V | "The dream runs out of faces": the bully gets every crown. In the dream he also comes back as himself, the bully of the lawn, in five errands (2.2, 3.2, 5.2, 6.1; crowned in 7.9) to take his toll (adaptation), until he steps aside at 8.3. Crowned, he jeers across the canal (7.3), shouts from his hillock at the bridge (7.7) and waves from a ship when a sack gets away (7.9). |
| Watson | a Venetian sailor; a companion in the city | Still says "MAN". In armour throughout the dream, like the rest of the cast (4.1, 4.2, 7.4). In two errands (4.3 deck to deck, 6.3 Corfu) a foe with his own dirty trick (adaptation): beside a store near him, on Zampanò's side, one pile away, "OOPS, MAN." In the burned quarter (7.9) he runs for the ships with a sack, and drops it the same way: "OOPS, MAN." |
| Jack | the lad who wants the helmet on the road (2.3), rumours on deck, the dice at Zara, one of Flanders's envoys in the charge (7.3), crossed fingers at the oath, the looter in 7.8 | The camp's worst impulses; invented. In arms throughout the dream, already on the road (2.3) (the owner's decision). |
| Santina | a woman on the walls (7.3) | A nihilist nerd: books, glasses, nothing means anything. Her ball is stolen in 1.4; on the walls only "something about a red ball" reaches him through the wind; answered at her gate (8.4). In armour on the walls, like the rest of the cast in the dream. |
| Gomona | — | A Pomeranian, rich, fat and a bully ("MY DADDY BOUGHT HALF THIS LANE"); steals Santina's ball (1.4), takes three barks to run; turns back at the sight of him in 8.4. Reality only (the owner's design). |
| Menomale | — | A Chinese crested, very thin, hysterical and depressed, Gomona's "slave" friend; one bark and she runs (1.4, 8.4). Reality only (the owner's design). |
| The Professor (Alex Bearder) | himself; asides at the end of each level | Lecture voice: "YOU UNDERSTAND". On stage, a whole man three times the dog's height (1.2, 1.5, 8.2: the owner's eight-direction animations); in the dream, only his voice (whether he appears there is the owner's open question). |
| — | the Doge Enrico Dandolo, "an old, blind, very shrewd dog" | |
| — | Niketas Choniates, as himself | No lawn face: "the dream has no face to lend him". |
| — | the young Alexios (IV), Fulk of Neuilly, the abbot of Vaux, a bishop, envoys, a clerk, a cook, a sailmaker | Figures of the crowd. |

## Systems, as the story uses them

- **Sentiment** (being moved; *Commozione* before save version 3): filled by wonder, weeping and
  caring; fades a little at the start of every dream scene (levels 2–7); big actions spend it:
  speaking up at Zara (5.1), sharing the last ration (6.1), calling the pilgrims to their oath
  (7.8). An unmoved Zampanò cannot act.
- **Supervillained** (character; *Supervillain* before version 3): what a knight is made of. It
  starts with the knight's lessons under the desk (1.2) and the barks at Gomona and Menomale
  (1.4), and rises with nerve, comradeship and kept oaths. **In the dream it stops at 99**: it
  can be full (100) only once the dream is over (7.9 done). **He cannot leave the dream below
  90**: at the end of 7.9, short of 90, the dream holds him and sends what he must stand up to
  (fights, +10 each) until he has 90 (`supervillained_cap`, `can_leave_dream` in
  `systems/campaign/rules.gd`; the owner's rule). From 90 he cannot be pushed off the lawn.
- **Grace**: the *forms* he swore to or was given — his vow (2.2), the pope's prohibition at Zara
  (5.1, 5.3), the confession of the letter to Rome (5.4), the oath before the assault (7.7),
  declaring what he picks up (7.9). Breaking a form
  costs Grace even when every authority forgives. It measures observance, not divine favour, and
  shows in how straight he tells the story in 8.2 and in the ending.
- **Standing**: what the camp and its leaders think of him; dissent costs Standing, not the level.
- **The Wonders Book** (*Meraviglia* before version 3; opened in 3.1): what he looks at with
  wonder, and the knight's lessons of 1.2. In 8.2 every
  marvel turns out to be furniture of the study that the dream borrowed (`content/campaign/home.gd`). The
  book's last marvel is **an empty pedestal**: splendour becomes something taken, melted, missing.
- **Costumes**: in reality he is only himself (the rag cross of version 2 is gone: he falls asleep
  in his dog bed); the dream dresses him itself, in a coat of mail two sizes too big, worn from
  2.1 (the helmet that slips is the bucket of 1.1); the
  arms, a sword and a shield, come at 2.3 (the `knight` mark: sword and shield in fights). The
  vow (2.2) is recorded as the `sermon` mark. The cast wear their armour throughout the dream
  (levels 2–7; the owner's decision): Sbrimbrulòn, Confusione, Jack, Watson and Santina, on the
  stage and in their dialogue portraits (`dream_costume` in `systems/campaign/costumes.gd`); on the lawn and in
  the study (levels 1 and 8) they are plain. Bagnaskiz keeps the faces the dream lends him (the
  marshal, the emperors). The toll is taken only by his own face and the emperor's, never the
  marshal's.
- **Remembered lines** ("THERE WAS A …, AND IT WAS …"): the dream's grammar, collected in the book.
- **Fighting** (adaptation): BARK from the start, SWORD and SHIELD once he wears the borrowed
  armour (2.3). Nobody dies: beaten foes are *routed*, and a knocked-down Zampanò starts the
  fight again. Fights: Jack's lads and Pierre's squires (2.3), the Zara brawl, where a sword blow
  on a Christian costs Grace (5.3), the stand by the Doge's banner (7.2). The assault on the
  emperor's army (7.3) stays without a blow, and the breach (7.7) stays Aleaume's deed.
- **Jack cuts across** (adaptation; the owner's decision): in the dream errands where he is a foe
  (2.3 farms, 4.1 quays, 4.3 deck to deck, 5.3 Zara streets, 6.3 Corfu, 7.9 burned quarter) Jack
  does not only close in and swing. A few tiles off he stops, shouts ("NOT THIS WAY, SIGNOR!", as at
  the gate in 1.3), a red lane fills on the ground across where Zampanò is going (straight at him
  when he comes for Jack: a charge), and he dashes down it: step out of the lane (he runs past and
  stands winded, open to the sword), raise the shield (the run breaks on it), or close in and bark
  first. Caught in it: a heart, and a shove off the lane. Not in the 2.3 road fight (the bark
  tutorial), not in the dream's hold (7.9), never on the lawn or in the study (levels 1 and 8), and
  never in the Green Zone (1.0). No flag, meter or book line comes of it
  (`systems/combat/cut_off.gd`).
- **Watson's dirty trick** (adaptation; the owner's decision): in the dream errands where he is a
  sailor of the fleet (4.3 deck to deck, 6.3 Corfu), Watson breaks off ("BACK IN A MINUTE, MAN."),
  trots to a spot beside a store near him on Zampanò's side (an orange ring) and squats; the ring
  fills. A bark or a blow before it is full, a shield shove off the spot, or taking that store
  first stops him ("ALL RIGHT, MAN. ALL RIGHT.", "FAST, MAN."). Otherwise a pile is left ("OOPS,
  MAN.", as with the bowl in 1.3 and the bucket in 4.2), never on a store, a gangplank or in a
  narrow way. Stepped in: YUCK, a recoil and a flinch, never a heart. Twice at most until a
  knockdown, which clears the piles; never while Jack cuts across, and Jack never while he is at
  it. Not in 4.1 (he hands out the errand there), not in Zara's streets (5.3), not in the dream's
  hold (7.9), never on the lawn or in the study (levels 1 and 8), never in the Green Zone (1.0,
  whose piles and pee are its own). No flag, meter or book line comes of it
  (`systems/combat/dirty_trick.gd`).
- **Bagnaskiz's toll** (adaptation; the owner's decision: the dream is obsessed with bullying, and
  above all with Bagnaskiz, a bully nightmare that keeps coming back in other shapes, without
  crowding out the play): the lawn's bully returns as himself in five errands, among the cutpurses
  (2.2), the island dogs (3.2), the strays below Zara's walls (5.2) and in its winter quarters
  (6.1), and crowned among the looters of the burned quarter (7.9), each time in the place of one
  of their foes, never one more. A few tiles off he breaks off ("SIGNOR VILLANO. YOU KNOW THE
  TOLL.", the bowl of 1.3), trots to a store near him, on screen, and stands behind it with his
  paw over it (a violet ring round it, a tether from his feet); the ring fills. A bark or a blow before it is full, a shield
  shove off his spot, or taking that store first stops him ("...", "YOU CAN PAY, LATER."; crowned:
  "A DIFFERENT CROWN, THEN.", "EVERYONE WILL PAY, LATER."). Otherwise the store is gone, not
  counted ("THE USUAL APOLOGY.", then "AND THE OTHER ONE."); routed, "SEE YOU AT THE BOWL." He
  takes only stores the quota can spare (more than one over it) and two a walk at most, so the
  errand can always be finished; never while Jack cuts across, and Jack never while he is at it.
  Not in 2.3, in level 4 (Watson's tricks and errand), in 6.3, in the dream's hold (7.9), never on
  the lawn or in the study (levels 1 and 8, where 8.3 resolves him), never in the Green Zone (1.0).
  Nothing comes back from the dream: no flag, meter or book line comes of it
  (`systems/combat/toll.gd`).
- **Zampanò's One-Dog Band** (adaptation; the owner's design): seven things in seven scenes
  make a sound he can keep, each played only by a deliberate press of the action button (or B)
  beside it, in a calm moment he can walk out of without playing it. A pink note bobs over a
  thing on the stage until it is played (the bucket on his head and Aleaume's sleeve have none).
  The first time it is a find, kept on the Wonders Book's last page,
  THE ONE-DOG BAND, where each pad plays its sound once per tap (`systems/campaign/band.gd`,
  `story/band.gd`). Like everything a scene does, a find is saved with the scene's attempt: SKIP
  SCENE never grants one but keeps one played before it, RESTART SCENE and QUIT TO TITLE drop it,
  and a replay adds only what is new. It is never a pickup, a meter, a
  marvel or a flag, and nothing in the story depends on it. The instruments: the **Echo Bucket**
  (1.1: a bark inside the bucket, a hollow BWOOF), the **Squeaking Pulley** (3.1: a hoist on the
  pier, sniffed, ee-YIK), the **Silver Trumpet** (4.1: after the parade, the trumpeter lowers
  his bell as Zampanò comes near; a bark, and the trumpet answers, BAH!), **The Last Piece of Chalk** (5.5: the stub left at the
  account board, skritch-ka; "THEY RAN OUT OF CHALK FIRST."), **The Cook's Campaign Pot** (7.3:
  after the ride, the pot with the crescent dent, KLANG), **Aleaume's Mail Rings** (7.7: inside
  the wall he shakes the wall's grit out of his sleeve, chik-a-chik; his voice line, kept or
  rattled, is unchanged). The seventh is not an instrument: the **Professor's radiator** (8.2) knocks a
  slightly uneven beat; struck, it is the band's drummer, and with all six instruments and the
  radiator the Book plays the whole band's funk loop.
- **Errands** (adaptation): each level from 2 to 8 holds at least the Green Zone walk's action
  time (two to three minutes of play; `npm run playtest` checks every level). Its long walks are
  errands on stages of their own, bigger than the scene's: period things to gather (bread and
  water on the road, the crowd's alms...) and foes to bark off or fight (cutpurses, Jack's lads,
  farm dogs...), like the treats and the bully of the Green Zone. Knocked down in an errand, he
  gets up where he fell, and the foes he routed stay routed (`content/campaign/chapters/errand.gd`).
- **Treats** (adaptation; the owner's design: treats stay the collectible in the dream too, a dog
  dreaming of food): every stage a walk runs on has the Green Zone's bones, laid as the park lays
  them (in rows, arcs, circles, diamonds and S trails over all the ground he can reach, at the
  park's density, 160 at most) by the stage's first walk, from where it starts, and never on a
  walk's goal or its things. A bone eaten stays eaten for the walks after it on the same stage,
  and when the scene comes back to that stage.
  They are never a pickup: no quota, pointer, toll or trick counts them, and none on 7.3's ride
  (he is on horseback) or in 8.4's errand (its treats are its things, and eaten all the same).
  Eaten, they fill his **digestion** exactly as in the Green Zone (a poop every ~29 treats): the
  thought bubble, the nearest bush or tall grass pulsing where a stage has some, the squat, the
  pile and its stain; the meter goes on from scene to scene (as through a day). No hunger, no pee,
  no score: the Green Zone's pee and its cleaning stay its own, and Watson's piles (his trick) stay
  his. With a sack in his mouth (7.9) or on horseback he cannot eat, nor squat; in a walk that
  holds his nerve (a pace) the warning waits. The Wonders Book counts the treats, the poops and
  the bullies barked off them (`story/walk/forage.gd`, `systems/campaign/belly.gd`).
- **The bullies at the treats** (adaptation; the owner's design: the cast's bullies in costume are
  the ones to bark at, the lawn's bully pug's job in the dream): in the dream's levels (2–7) a
  bully in the level's armour comes for the treats in a free walk (no sight cones, nobody chasing
  him to catch him, no nerve to hold, no action of the scene's own, not on horseback), ten
  seconds in: Jack (from level 2), Watson (from level 3), Bagnaskiz in the Emperor's face (level 7),
  in turn, never one whose figure already stands on the stage (Jack cutting across, Watson's trick,
  the toll). He comes in a few tiles off ("JACK IS AT YOUR TREATS: BARK!"), eats the bones
  nearest Zampanò that he can walk to straight (under his nose; else his own nearest), jeering in his own voice ("TOO SLOW, LITTLE KNIGHT!",
  "FINDERS KEEPERS, MAN.", "TRIBUTE, LITTLE DOG."), and two barks near him send him running
  ("YELP!"); he is back later while treats are left. Never hostile, never a fight's foe: no
  heart, no flag, meter or book line beyond the count of bullies barked off
  (`content/campaign/chapters/raiders.gd`, `story/walk/forage.gd`).
- **The knight's kit** (adaptation; the owner's design: collectibles to become a knight, found by
  going round the stage as a dog does): twelve pieces of a knight's harness, one hidden on each
  dream errand's stage, off the beaten track: among the farthest ground he can reach from where
  the errand starts, beside a wall or a thing where it can be, clear of the errand's things. It
  is unseen until he is near; within seven tiles its scent rises (a pale wisp; the first time he
  sniffs, "A SCENT... SOMETHING OF A KNIGHT") and he can follow his nose to it. The pieces: a
  **pennon** (2.2, the tourney field), **gilt spurs** (2.3, the farms), a **surcoat** (3.2, the
  Lido, the market's jetty), a **lance** (3.4, the Lido, the road's end at its north tip), a **war saddle** (4.1, the quays), a **mail coif**
  (4.3, deck to deck), **mail mittens** (5.2, below Zara's walls), a **bridle** (5.3, Zara's
  streets), a **whetstone** (6.1, the winter camp), a **knight's seal** (6.3, Corfu), a
  **horseshoe** (7.9, the burned quarter) and a hunting **horn** (8.1, the dream's last scraps).
  Found, it is shown close up and kept on its own section of the Wonders Book, THE KNIGHT'S KIT
  n/12, each piece drawn with its line. Like the band's finds, a piece is saved with the scene's
  attempt, a replay adds only what is new, and nothing in the story depends on it: no meter,
  marvel, flag or choice, and nothing physical comes back from the dream (it is in the Book, not
  in the study). The 2.3 arms (sword, belt and shield, the `knight` mark) stay as they were
  (`systems/campaign/kit.gd`, `story/walk/forage.gd`).
- **Period words**: the dream's characters speak a few of the witnesses' own words (the holy
  voyage, *crucesignati*, pilgrims, *messire*, dromons and *uissiers*, *li rike homme* and *li
  povre chevalier*, Latins and barbarians, the year 6711, *merveille*…), taken from Barbero's
  lecture and coloured amber in the dialogue box. The list and where each comes from:
  `STORY-SOURCES.md`, "Period words".

## The scenes

Each row: what the player does → what it changes; the historical basis (details and exact
references in `STORY-SOURCES.md`); what the dream makes of it. *Adaptation* = invented for the game.

### Level 1 — The Greenzone (reality)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 1.0 The Green Zone | The walk in the park (`docs/history/SPEC.md`): treats, pee, cats, Bagnaskiz. Its entry card (SV-Bowl prompt 02) is the level, its title and one cue, EAT THE TREATS BEFORE HUNGER WINS. (and the replay note on a replay): the neighbourhood preamble and the preview of the bowl are cut; the briefing and the park's own tips teach hunger, cleaning and barking. The treats lie here and there in small groups, like Sonic's rings (160; a poop every ~29 eaten, so 5 for all of them). Coins go to the purse. **The band's ambush** (the owner's design): Bagnaskiz, Jack and Watson are out of sight; from a quarter of the way their voices ("HE'S COMING! HE'S COMING!", "GET READY!") come from off-screen, more and more often, written only and silent (they are hiding, waiting for him: no bark before the NOW!); when Zampanò reaches the middle a big "NOW!" fills the screen and, in that same moment, they rush in from outside the view, from the sides, barking, frighten him (frozen for a moment), poop all around him and run off. He cleans up with his pee. Frightened (or bumped by the roaming pug) he can still **bark back** (the owner): the bark frees him at once, turned to the nearest of them; the ones it reaches yelp, are pushed off and hold their next pile, and each bark-back cuts the fright short (fewer piles); a dog who never barks is frozen as long as ever. | — | Reality: the bullying that defines him. |
| 1.1 A bucket on his head | Wakes from a doze on the park's lawn, by the children's sandpit, with a sand bucket over his head; walk up through the park to the ivy gate in the hedge while it slips over his eyes (SV-Bowl prompt 02: the walk opens on the lawn, a line of Treats up to the left opening of the lane, then a rising curve over the yard past the trees and a shorter turn along the foot of it, both meeting at the strip that climbs to the gap; ADAPTATION); Confusione slaps it off ("THE WHOLE LANE SAW." / "I WAS KEEPING MY HEAD UP.") and he goes home through the gate by two automatic moves; the memory goes straight to the Book. | — | Reality. The red bucket is drawn upside down on his head: walking pushes it up, standing still or barking it tips down over his eyes and the view narrows to a slit round him (the inside of the bucket). At the slap it tumbles across the lane and lies there. The ivy gate (two stone posts and an arch overgrown with ivy, over the hedge gap) stands there in this scene only; he walks under its arch to end the scene. The bucket plants the helmet of 2.1. Replaces the old premature Jerusalem dream. One-Dog Band: a bark with the bucket on is the Echo Bucket's BWOOF (adaptation). |
| 1.2 What a knight is made of | The Professor rehearses "before the Fourth Crusade, what was a knight?" and Zampanò acts out each lesson under the desk, each one a line in the Wonders Book (THE KNIGHT'S LESSONS) and Supervillained +3: **courage** (go on to the dark corner while the floor creaks: walking on even trembling, no stopping, no charging, no turning back; the slipper was a slipper), **a great heart** (race Confusione to the desk like the old blind Doge going ashore first: +3 if first, +1 if second; size does not count), **wisdom** (ask whether a jump is prudent: look first or take counsel, +3; jumping gains nothing), **self-respect** (stand up straight in the bookcase glass: a poor knight is still a knight, +3 and Sentiment +2), **honour** (outside, Jack blocks the gap between two garden gates; turning back would be a shame, so go through: +3). SV-Bowl prompt 02: no heading screens, each lesson is named by the Professor or Confusione in the exchange (COURAGE? EVEN THE BRAVEST TREMBLED. THEY WENT ON AT A WALK. / A GREAT HEART IN THAT LITTLE BODY? / A WISE KNIGHT TOOK COUNSEL. / A POOR KNIGHT IS STILL A KNIGHT. / AND HONOUR. FLANDERS TURNED BACK.) and by the lesson notice on a first win (none on a replay); Confusione's corner cue is spoken at the armchair while he walks; Jack steps aside for another dog, who trots through before EVERYBODY EXCEPT YOU. The outdoor lane has a short line of Treats up to Jack's gate and three just past him towards the water (ADAPTATION); the scene ends on (10.5, 3.5), the spot 1.3 begins on, so neither the gate nor a stretch of Treats is walked twice. | Alessandro Barbero's lecture on the knights of the time (paraphrased; `STORY-SOURCES.md`, "1.2"): fear felt and overcome; prowess and largesse, not size; prudence and counsel; the poor knight's dignity; shame and honour. | Reality; every exercise is adaptation. Loving himself (standing up straight in the glass) is the game's reading, not Barbero's. The lecture still plants the dream's voices. |
| 1.3 The toll at the bowl | No dialogue to dismiss: objective REACH THE WATER BOWL. Sbrimbrulòn sips (the pug's "DRINK, SBRIMBRULON. TAKE YOUR TIME." once, as a bubble); as he comes up the pug steps over the rim in the toll's own pose (the `eat` clip at the stand 0.6 tiles up-screen, as in the dream's errands) and says "YOU KNOW THE TOLL."; the gang springs out (Zampanò frightened for `AMBUSH.SCARE_TIME`, or freed at once by a bark, which also sends the gang recoiling and keeps Jack from laughing), Watson drags the rim to (14.6, 2.4) once (hit, slide, one "CLONG."), Jack laughs "HA! HE JUMPED!". Then REACH SANTINA'S GATE.: Jack covers the straight road (checkpoint 6, "NOT THIS WAY, SIGNOR!"), the hedge is always open; Treats show the turns (an inside bend, an outer sweep through the south opening, both rejoining at the far gap). At gate 8 a timed caption shows "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY." and the Book keeps it once. The old paw question ("THE PAW, ZAMPANO.": (OFFER THE PAW) PARDON. −3 Supervillained, flag `pawOffered`, reply "AND THE OTHER ONE."; (LOOK PAST HIM AT THE WATER), reply "THE WATER IS NOT LOOKING AT YOU.") is asked only if he leaves the pug, comes back to stand by him and presses the action button; once. Flag `longWay` on every path. | — | Reality. The bowl's CLONG becomes Venice's harbour bell. ADAPTATION (the SV-Bowl pilot): the scare, the optional paw, the Treat arcs and the exit caption; the play-through of the old demand is the same demand, no longer compulsory. |
| 1.4 Santina's ball | At Santina's gate Gomona and Menomale play keep-away with her red ball (more ground to range over, and a ring of Treats round the outside of it: ADAPTATION; their banter, AM I BEING MEAN ENOUGH? / BARELY, MENOMALE., is said in motion); Santina says it does not matter ("THEY TOOK MY BALL. NOTHING MATTERS. IT WAS RED."). BARK them away (Gomona needs three barks, Menomale one; each runs off down the lane; Supervillained +5, flag `bulliesRouted`); pick up the ball and bring it to her gate. At her gate she admits it ("IT STILL MEANS NOTHING. BUT IT IS MY NOTHING."); right there he cannot resist it: "SORRY! I CAN'T STOP IT!!" and he runs off with it (flag `santinaBall: ranOff`); the memory goes to the Book. | — | Reality (the owner's design). Answered in 8.4. |
| 1.5 His own bed | Home with the ball in his mouth (no HOME card). The Professor says even knights slept; Confusione asks about the ball: "I WILL GIVE IT BACK. TOMORROW." (Sentiment +3, flag `ballPromise`) or hold it tighter. Walk (no running left in him) to his dog bed under the desk, put the ball in it (the bed memory goes to the Book) and curl up. After the Professor's last remark (IN SPRING, VENICE. THE SHIPS WERE THERE. THE MONEY WAS ANOTHER MATTER.) Zampanò thinks, once, after either answer, **IF I WERE A KNIGHT, THEY'D LET ME DRINK.** (the author's own sentence, approved as written; a normal dialogue line, no Book entry, no reward), and the hem of his father's trousers becomes a sail. | — | Reality (the owner's design). **The sleep boundary**: everything after the last card is dream. No rag cross: the dream dresses him itself. |

### Level 2 — On the edge of dreams (1199–1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 2.1 One step from Jerusalem | The Professor names the city (JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY PREACHED.), then he walks, with no card first, to Jerusalem's gate along the bends of a long way round: the gap in the south wall, the corridor, the climb through the west gap, the opening in the tree wall and the plain (SV-Bowl prompt 03: twenty Treats lie on the bends, a little to either side of the line, so that keeping the helmet up and turning on the move is what collects them; ADAPTATION). As he passes the house on the corridor two short voices come from behind its door, once, with the whole of the way still ahead of him: "(BEHIND A DOOR) ...EGYPT FIRST..." and 1.4 s later "...NOT A WORD TO THE MEN." As he comes up to the gate, it goes back one step (a tile and a half, in one second), as the bowl did; then the card ONE STEP AWAY / THE GATE MOVES BACK., "NOBODY SAID ANYTHING ABOUT EGYPT." / "NOBODY SAID ANYTHING TO YOU." and the memory (Book, the same text). | The leaders' real objective was Egypt; the people were told "overseas" (Villehardouin). | Prologue image; the helmet is the bucket: a great helm far too big, drawn over his own helmet, has slipped over his eyes (a steel slit round him) before he moves, rises while he walks, slides down when he stands or barks (first slip: THE HELMET SLIPS DOWN. WALK ON TO PUSH IT UP) and lifts off when the walk ends. The overheard plan, its two lines and the gate that moves are adaptation. Jerusalem never loads, to the end. |
| 2.2 Names on a list | CHAMPAGNE / THE TOURNAMENT, Fulk: "TAKE THE CROSS FOR JERUSALEM! WHOEVER GOES, GOES FORGIVEN." Shout his vow in the pauses of the preaching (unlock `sermon`, Grace +5, flag `vow`; +2 Sentiment for each of three, the third also says A VOW. HE HAS SAID IT ALOUD.); the crowd turns two at a time and makes room; then the same faces turn to the counts ("THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS.": a notice, with 1.6 s before the clerk asks); the clerk asks NAME, AND WHOSE MAN YOU ARE. and puts him at the bottom (RANK FIRST. YOU GO AT THE BOTTOM. / (AT THE BOTTOM, VERY SMALL.)); a card names Bagnaskiz as Villehardouin, the Marshal ("SIX OF US GO TO VENICE TO HIRE SHIPS."; CAN I COME?; "YOU CAN PAY, LATER. EVERYONE WILL PAY, LATER."). Errand on the tournament field (`tourney`, straight from that line): GET THE ALMS TO THE BOX BEFORE THE CUTPURSES DO. (16 of 18 deniers; bark only: BARK TWICE card), in six pockets round the field: two by the south entrance, three in each of the four corners (the ring road and the grass outside it with them) and four on the lists, where the pug stands; the treats run outside the ring from corner to corner (SV-Bowl prompt 03: ADAPTATION). Among the cutpurses, Bagnaskiz himself, who takes his toll as he does on the lawn (YOU KNOW THE TOLL.): a bark or a blow staggers him, taking the denier first foils him; if he gets it he has one denier, and no second (the alms can spare no more). Fulk counts: "GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS."; the list memory goes to the Book. | Fulk of Neuilly; the tourney of Écri; six envoys (Villehardouin). | The list and the vow-in-the-lull are adaptation; so are the alms in the mud, the cutpurses and Bagnaskiz's toll among them (ADAPTATION). |
| 2.3 A coat of mail too big | CONFUSIONE / ALEAUME, CLARI'S BROTHER: "BROTHER. FETCH YOUR SWORD, BELT AND SHIELD." Already in mail but unarmed: on the approach Jack calls over the road ("THE ROAD IS OURS. LIKE THE GATE.", once) and he barks Jack and two lads off it (the first fight, bark only: BARK card); gets the sword ("BLUNT. HE HOLDS IT LIKE A BONE."), the sword belt ("TWO SIZES TOO BIG. CLINK.") and the shield ("STILL WET."), in any order (unlock `knight`, Supervillained +8 once); WOOF. (DEEPER.) / IT IS THE HELMET. IT ECHOES.; CHARGE! RUN DOWN THE ROAD. (walking in the mail is slower, a run is not); SBRIMBRULON / PIERRE D'AMIENS, YOUR LORD: "TRY SOMETHING THAT HITS BACK. MY SQUIRES HAVE STICKS."; SWORD AND SHIELD and RED RING cards; spar with the squires (sword and shield; they parry); TO THE CRUSADE! / THE HOLY VOYAGE, BROTHER. WE ARE PILGRIMS.; FOLLOW PIERRE TO VENICE. (his order, GOOD. NOW WALK. VENICE IS A LONG WAY., as he sets off, then the rumour that Venice is paid). Errand on the road south (`farms`): BREAD FROM FARMS. WATER FROM THE STREAM. (40 of 44; bread over the farms, water skins by the stream, past Jack (who cuts across), three lads and five farm dogs; three treats on the approach and three after the bend). He ends on "THE SHIPS WILL COST MORE THAN BREAD."; the mail memory goes to the Book. | Clari's lord (Pierre d'Amiens) and brother (Aleaume, a clerk). | Invented road, arms, lads and sparring; Confusione becomes Aleaume, Sbrimbrulòn Pierre. The farms, the bread and the dogs are adaptation ("every pilgrim pays for his own bread" is the game's line). |

### Level 3 — Venice (1201–1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 3.1 Look at those ships | Follow Pierre through Venice to the quay (`venice`, laid out on the real Castello shore and San Marco, docs/VENICE.md), the walk beginning on Pierre's first step (no speech before it): from the squero by the Arsenale through Campo Bragora, over the bridges to Campo San Zaccaria and San Provolo, behind the Basilica, across the Piazza and the Piazzetta to the Molo, the harbour bell clanging all the way (the bowl's CLONG, the same sound; the caption is over Zampanò while the bell is only heard, and over the campanile itself, at once, when the tower comes into the view); then Pierre keeps beside him. The Wonders Book opens with one card (LOOK TO RECORD A MARVEL.) and he LOOKs, in any order, at the horse transports, the galleys, the great ships, each named at its pier (+3 Sentiment each); a trail of Treats turns south from the last pier along the quay to the Squeaking Pulley. Pierre: NOW TURN AROUND. COUNT THE EMPTY BERTHS.; back east along the riva over its bridges to count the empty berths at the Castello shore; the card THE SHIPS WERE ALL HERE / TOO FEW MEN CAME TO PAY.; the ships memory goes to the Book without a line. | Far fewer came than the fleet was built for (Clari; his numbers are a claim). | The bell clangs like the bowl; the way through the campi to the quay is adaptation. One-Dog Band: the Squeaking Pulley, a hoist on the Molo's last pier to sniff while he looks at the ships (adaptation). |
| 3.2 The price of passage | On the Lido (`lido`: the north end of the island of 1202, docs/VENICE.md), the marshal at the landing says it in one line (I SIGNED FOR 85,000 MARKS. WHERE IS MY ARMY?) and the bowl goes round twice (the bowl over his head from the first walk to the handoff at the end); Clari's count says 36,000 still owed, the marshal's 34,000. Flag `shortfall`. Round one: TAKE THE BOWL ROUND SIX TENTS. (Treats along the roads round the second battalion's pitch, outside the pug's range, show the way round), then show the marshal the bowl (SIX TENTS? THE WHOLE ISLAND, LITTLE KNIGHT.); it goes on as an errand over the whole island from San Nicolo's front (the beach and the dunes, San Nicolo's precinct, the camp's road and lanes, the lords' quarter, the battalions, the empty pitches, the landing and the Venetian market): every pilgrim's fare (26 of 30 coins, the bowl over his head), past two Venetian toughs who say the money is Venice's already, three island dogs and Bagnaskiz, who takes his toll with his paw over the bowl in the second battalion. The coins only fill the bowl (no meter, no purse, no Treat; the toll can take a fare, never a Treat). Clari's 50,000 STILL OWED. Round two (AGAIN. THE GREAT LORDS THIS TIME. TAKE THEIR PLATE., a notice): the five lords' pavilions; Clari's 36,000; the bowl handed to the marshal where he stands, who says THIRTY-FOUR THOUSAND STILL OWED.; I COUNTED THIRTY-SIX.; THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED. | Villehardouin's treaty and collections; Clari's figures; the camp on the isle of Saint Nicholas (Clari); the pilgrims lodged on the island of Saint Nicholas (Villehardouin pp. 13-14). | Both counts kept, on purpose. The market on the island is adaptation. The fares gathered over the whole island, the empty pitches, the toughs, the dogs and Bagnaskiz's toll (ADAPTATION) are adaptation. |
| 3.3 The art of weeping | Play the envoys' 1201 plea as the marshal tells it, inside Saint Mark's (`stMarks`, docs/VENICE.md): a dated frame (SAINT MARK'S, 1201 / THE MARSHAL REMEMBERS. ZAMPANO WASN'T THERE.), the marshal: NO MONEY. JUST A PLEA FOR JERUSALEM. TAKE MY PLACE.; take the marshal's place at the front before the presbytery (the WEEP button only appears there), kneel, wait until the church falls quiet (a cantor chants by the ambo, five Venetians murmur round the crossing, the envoys behind the marshal; a press in the chant is lost), weep (the first Venetian sobs, no notice), weep again (+5 each); the whole church answers (YES! YES!); THEY PROMISED THE SHIPS. WE PROMISED THE MONEY.; THE ISLAND, 1202. No treats in the church. Flag `weptWell`. | The envoys ask the council, then the people, in Saint Mark's (Villehardouin p. 7); "The six envoys knelt at the feet of the people, weeping" (Villehardouin). | A recollection, not something Zampanò saw. The chant, the crowd's noise and the spreading tears are adaptation. |
| 3.4 Nobody leaves the Lido | The Doge, at the landing, threatens the bread, and his boats unload it all the same: errand on the Lido from the Venetian market (`lido`): ship's biscuit along the shore and its jetties, bread at the market and the boats' jetty, water from the monks' well in San Nicolo's precinct, for Pierre's men (16 of 18; Pierre: HIS BOATMEN UNLOAD IT ANYWAY. GET IT TO OUR TENTS., straight from the Doge's ban, no recap; a short arc of Treats on the south road, the safer edge), past two Venetian boatmen who want it back until they are paid and two hungry island dogs. HALF A LOAF TODAY. TOMORROW TOO. Then follow a bread seller (FOLLOW THE BREAD SELLER. STAY HIDDEN.; no Treat lies on his way or at the awning) unseen from the market up the camp's road, across a guard's beat (he knows it: he waits on the road for the guard to turn his back, then hurries across; seen, Zampanò goes back to the last checkpoint the seller passed, the seller waiting there for him), to the council awning in the lords' quarter; overhear the debt, winter, Hungary, Zara (STAY CLOSE TO HEAR THE COUNCIL.: the five seconds pause when he leaves earshot) and, whatever was whispered, the card ZARA / ONLY THE LEADERS KNOW. TAKE ZARA FOR VENICE AND THE DEBT CAN WAIT. (flag `zaraDeal`); back to the gangplank, the stub off the main jetty beside the Doge's galley. In Saint Mark's, on a Sunday, before the Venetians in the church, the Doge speaks from the ambo and takes the cross on his cotton hat: I AM OLD AND BLIND. I WILL GO. SOMEBODY HAS TO STEER.; WHERE ARE THE TURKS?; FIRST ZARA. | The island, the food threat (the food still arrives), Zara, "no one in the army knew this plan, except the leaders" (Clari); the Doge speaks to the people in Saint Mark's on a Sunday and takes the cross, the hat (Villehardouin pp. 16-17). | Stealth walk is adaptation (the seller who waits for the guard's back, the checkpoints too); so are the market on the island, the biscuit, the boatmen and the dogs. Where the ambo stands in the church is conjecture. |

### Level 4 — The sea (autumn 1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 4.1 Veni Creator | Errand on the quays of Venice on the day of sailing (`sailingQuays`: the basin with six piers and the moored galleys, the long quay, two canals and their bridges, the bakers' ovens, the square with its wells, the ropewalk, a shipyard): carry the stores to the galleys (22 of 26: sacks of biscuit from the ovens in the west, water skins from the wells of the south square behind Jack's lanes, coils of rope from the ropewalk in the east and from three pier heads; no district can be left out), past four stray dogs on the quays, Jack (who cuts across) and a dice player, and three Venetian toughs who want the stores (one sword blow or two barks rout each one); two sweeps of Treats curve round Jack's plaza (SV-Bowl prompt 05, ADAPTATION). No card or speech before the walk: Watson's first order (BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN.) is said over him and is the objective. Then walk the deck with Watson (SHIELD UP ON THE BEAT, MAN.), raise shields and banners on the beat (a beat game, RhythmGame: the clergy's *Veni Creator* is heard as the game's own music, its plainchant measured to the beat, and Zampanò on the board marches a step for each beat struck; 8 of 12 beats to win: THE BANNERS RISE AS ONE, Sentiment +8; short of it, TRY AGAIN from the count-in or GO ON: THE FLEET SAILS ALL THE SAME, Sentiment +2; the marvel, the fleet leaving Venice, either way). | Priests sing *Veni Creator* from the ships' castles; trumpets, banners (Clari). | Watson as a Venetian sailor. The hymn measured to the beat (ADAPTATION; the melody is the plainchant's, without words). The stores on the quays, the dogs, the toughs and Jack's dice are adaptation. One-Dog Band: after the parade, whatever its result, the trumpeter lowers his bell as Zampanò comes near; a bark, and the trumpet answers, BAH! (the Silver Trumpet; adaptation). |
| 4.2 Horses below deck | Ease a skiff of hay and water alongside a horse transport at dusk (the boat game, drawn in place of the stage: Zampanò rows; Watson, in his dream armour, minds the bucket in the bow and bails after a swamp; strokes too close together let water in, a full skiff swamps and half the way is lost; it cannot be lost: ALONGSIDE!, Sentiment +4; swamped on the way, Sentiment +2, the end saying how often (SWAMPED ONCE) and A SMALLER REWARD); feed three horses (each answers at its stall: HE BITES THE PAW A LITTLE. / TOO SICK TO EAT. HE DRINKS. / HE LOOKS DOWN A LONG WAY.; the last horse's card is no longer cut off by the walk's end); then, whichever horse was the last, his thirst (NOW I AM THIRSTY TOO.) and the bucket beside him slides out of reach as the bowl did on the lawn (Watson's sideways shift: the hit, the slide on the screen's width, CLONG., the same direction where the deck allows), OOPS, MAN.; no DRINK, no toll, no question (SV-Bowl prompt 05). | Horse transports (Clari). | Invented connective scene. The skiff at dusk, Zampanò rowing and Watson bailing are ADAPTATION; so is the bucket's trick, the lawn's bowl brought aboard. |
| 4.3 Rumours on deck | Ask four men where the fleet is going, each at his own place along the deck from the stern to the bow (a sergeant: Babylon, that is Egypt; a pilgrim: Alexandria; Jack: Jerusalem by Tuesday; a knight: nowhere until the debt is paid); the marshal at the bow says ZARA FOR VENICE. IN RETURN THE DOGE WAITS FOR HIS MONEY. (flag `heardZara`) and IF THE HOST BREAKS UP, NOBODY GOES ANYWHERE. Errand from deck to deck (one order, BRING BACK BISCUIT, ROPE AND WATER SKINS., in the objective and over the marshal; Treats lie along the gangplanks) (`deckToDeck`: six ships in two rows of three, joined by gangplanks): gather the biscuit, rope and water skins a squall scattered over the fleet (18 of 19), past Jack (who cuts across) and a dice player, two sailors, Watson (his dirty trick) and the ship's dog. Row into the harbour on the eve of Saint Martin (a beat game: a horn calls the stroke and a drum keeps it, and Zampanò on the board pulls an oar for each beat struck; 8 of 12 beats to win: IN STROKE, INTO THE HARBOUR, Sentiment +4; short of it, TRY AGAIN from the count-in or GO ON: INTO THE HARBOUR, OUT OF TIME, Sentiment +1). | Zara, the King of Hungary, arrival 10 November 1202 (Villehardouin, Clari). | The rumours are adaptation; so are the squall, the scattered stores, Jack's dice, Watson's dirty trick and the walk from deck to deck (in the dream the ships sail so close that a dog can cross from one to the next); the horn and the drum of the rowing are adaptation. The marshal's last word (THAT IS WHAT HOLDS US TOGETHER. BISCUIT.) goes straight into the rowing's count-in; the place card lands after the last stroke. |

### Level 5 — Zara (November 1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 5.1 A small favour for Venice | The abbot of Vaux reads the prohibition; the Doge refuses; carry messages between the two parties, then say one aloud: "We took the cross for Jerusalem" (costs Sentiment; Standing −12, Supervillained +5, Grace +4, flag `dissent`) or "the host falls apart unless we help the Doge" (Standing +5). | The abbot of Vaux "on the part of the Pope of Rome" (Villehardouin); Zara's letter from Rome (Clari). | Messenger role is adaptation. |
| 5.2 A cross above the wall | Climb the ladder (the ladders game, CLIMB THE LADDER, AVOID THE STONES: 99 rungs, the stones coming faster near the top, three ladders side by side to change between, a stone slides him down 4 rungs; it cannot be lost: UP AND OVER!, Supervillained +4, +2 if he took more than one stone), steady it for the next; follow one bolt of red cloth to the common pile (flag `clothRoute`). Errand below the walls (`zarawalls`: the wall with its towers and gate, the ditch and its three causeways, the siege lines, the host's camp, the fleet at the quay): gather the spent crossbow quarrels for the crossbowmen (24 of 26), past five stray dogs of the siege lines and a pug from the lawn among them, Bagnaskiz, who takes his toll. Bark or sword, and no Grace cost: the pope's prohibition was about the Christians of Zara, not its dogs ("THE POPE SAID NOTHING ABOUT DOGS"). | Siege, surrender, the city divided (Villehardouin). | The cloth prepares 7.9's pile. The quarrels below the walls, the strays, Bagnaskiz's toll (ADAPTATION) and "nobody has the money for new ones" are adaptation. |
| 5.3 Whose orders? | Hear what the abbot, the marshal and a Venetian say he owes; tell Aleaume which one he believes (`zaraOwe`: pope Grace +5 / host Standing +4 / debt Grace −3); get Aleaume back to their quarters through the brawl (a fight: bark or shield the brawlers aside; every sword blow that lands costs Grace −1). Errand the next morning, the fray still going on, in the streets of Zara (`zarastreets`: the port and its galleys, the goods and the market by the quay, blocks of houses round their yards, the square and the church): pick up the crosses torn off in the night for Aleaume to sew back on (30 of 34), past Jack (who cuts across), two Venetians, two pilgrims and two looters. The brawl's rule holds: they are Christians, so every sword blow that lands costs Grace −1, and two barks see each one off for nothing (the shield only holds them back). | The fray between Venetians and pilgrims, a night and half a day (Villehardouin, Clari 15); the pope's prohibition (5.1). | Three speeches, the fight and its Grace cost are adaptation; so are the torn-off crosses, the looters and Jack in the streets. Replaces the old penitential/Urban II excursus. |
| 5.4 A letter for Rome | Assemble the barons' account from the words on the writing table and read it aloud (LetterGame; it cannot be lost). The whole letter counts: each of its three words owns what was done at Zara or excuses it. The deed: TOOK THE CITY owns it; WERE COMPELLED, CORRECTED THE CITY, STAYED A WHILE excuse it. The cause: OUR DEBT TO VENICE owns it; NECESSITY, THE WINTER, A MISUNDERSTANDING excuse it. The penance: PENITENT or DEEPLY SORRY owns it; AVAILABLE FOR PENANCE, STILL PILGRIMS excuse it. All three owned: AN HONEST LETTER (Grace +4, Standing −2; the envoy: the barons winced at every word). None: A LETTER OF EXCUSES (Grace +1, Standing +2; the barons nodded at every word). Between: A HALF-HONEST LETTER (Grace +2), which is the barons' own draft as it lies on the table (WERE COMPELLED, BY NECESSITY. WE ARE PENITENT.). Flags `letterTone` (`honest` / `mixed` / `excusing`) and, as before, `letter`: `named` (the second word is OUR DEBT TO VENICE) or `necessity`. The absolution comes back the same whatever was written, in two versions: the marshal's (the pilgrims) and the camp's (everyone, Venetians too). | Villehardouin vs Clari on whom the pope absolved. | No papal words quoted. The writing table, which words own or excuse the deed, what the letter is worth and the envoy's words are adaptation: Grace follows what the letter owns, though every answer forgives. |
| 5.5 Winter at Zara | Carry the last sail into store; chalk the balance: 36,000 still owed; someone has written JERUSALEM at the top. | Wintering at Zara; no money for Egypt (Clari). | The board is adaptation. One-Dog Band: after JERUSALEM, the chalk stub left at the board (The Last Piece of Chalk; adaptation). |

### Level 6 — The long winter (1202–1203)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 6.1 Short rations | Errand in the winter quarters at Zara (`wintercamp`, the pilgrims' edge of the divided city: its walls and gate, the quay with the stores and the laid-up ships, the camp's tents, wells and fires, a wood, a black ditch across the south): bread from the quay and from the ovens by the south road, ship's biscuit, water skins at the wells and firewood in the wood (40 of 44), past five stray dogs and Bagnaskiz, who takes his toll (only dogs: at Zara the sword stays off Christians, 5.3). Then hand out half loaves; a ship leaves for Syria; at the last tent Aleaume has nothing. Share your half loaf (costs Sentiment; Supervillained +8, value *Comradeship*, flag `comradeship`) or go to Jack's dice (Standing +4). | Desertions over the winter (Villehardouin); hunger (Clari). | **New setup** read at the breach (7.7). The host wintered in the divided city (Villehardouin); the camp by its walls, the errand, the stores, the stray dogs and Bagnaskiz's toll (ADAPTATION) are adaptation. |
| 6.2 A prince on credit | Follow the talk from the cook to the council; piece together the offer (RumourGame; it cannot be lost: a piece picked out of turn blinks, GARBLED: THAT CAME LATER, and counts as a slip, once per piece while the same piece is next; with one slip at most, THE WHOLE OFFER, Supervillained +3; with more, IN ORDER, AT LAST, Supervillained +2), in the order the envoys put it in Villehardouin: the Greek church under Rome, 200,000 marks, food, men for Egypt; only a dozen swear. | Villehardouin's terms; Boniface had met the young man (Clari). | Garbled pieces and the slips are adaptation. |
| 6.3 On their knees at Corfu | Meet the young Alexios; follow Pierre to the camp that wants to stay; the leaders kneel weeping; tell Pierre stay (Standing +6) or Syria (Supervillained +3, Standing −3) (flag `corfu`). The bishops call it a good work. Errand on the island before Pentecost (`corfu`: the citadel and the town, the shore road with the piers and the fleet at anchor, the two camps, springs, the olive hills): biscuit from the town's ovens and water skins from the springs for the ships (20 of 22), past Jack at his dice (he cuts across), Watson (his dirty trick) and two island dogs. The fleet sails at Pentecost. | Corfu; "Bah! What have we to do in Constantinople?" (Clari); the kneeling chiefs, Michaelmas covenant (Villehardouin). | Zampanò's advice is adaptation; Pierre decides. The ships filled with water and biscuit, Jack's dice, Watson's dirty trick and the dogs are adaptation. |

### Level 7 — Constantinople (June 1203 – April 1204)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 7.1 Looking both ways | LOOK at the walls, the roofs, the domes (three marvels); Niketas watches back; row the young Alexios along the walls (TugGame, lost by design: ROW THE YOUNG ALEXIOS ALONG THE WALLS; THE SHOUTS SEND THE BOAT BACK, Sentiment +3) — nobody recognises him. | The city watching; the showing of the prince (Clari, Villehardouin). | Niketas has no lawn face. |
| 7.2 The Doge's banner | 17 July 1203: follow the banner of Saint Mark through the landing; the axe-men come down from the parapet: hold your ground by the banner (a fight, 18 s, shield up) until the Venetians take the towers; carry word that the emperor has come out. | The Doge with the standard; "more than forty people told him"; the Venetians take towers (Villehardouin). | The marshal admits he did not see it. The stand is adaptation. |
| 7.3 Stay beside Pierre | Alexios III comes out (Bagnaskiz's face). **The charge, ridden** (the `plain`): every horse in its housings, Zampanò on one of them (`entities/steed.gd`). The Count of Flanders rides first, then turns back for the camp: his battalion streams past and the herd pulls Zampanò's horse with it; his envoys ride up to fetch them back, one of them with Jack's face, who taunts him (LAST ONE HOME IS PIERRE'S LAPDOG!) and pulls harder while he speaks. Pierre will not turn back one step: ride level with his shoulder at the pace he calls (hold, AT A WALK, AT FULL SPEED, HALT on the hillock; out of step, the nerve drains). Cooks with pots and pestles; a woman with Santina's face on the walls, her words lost but for something about a red ball. Flanders, shamed, overtakes them. Across the great canal the emperor jeers (YOUR COUNT DID) and turns back; no blow. Value *Physical courage*, flag `vanguard`. | Pierre and Saint-Pol refuse to turn back; pots and pestles; the ladies who thought them angels; Flanders rides up beside them again; the great canal (Clari 45–48). "At a walk" (Barbero) and "at full speed" (Clari 47): a kept disagreement, and the dream rides both. | The ride, the calls, the herd, Jack as an envoy, the emperor's words, the window, Santina's face and the red ball are adaptation. One-Dog Band: after the ride, the cook's pot with its crescent dent, KLANG (adaptation). |
| 7.4 A city to visit | Alexios III has fled; Isaac restored, Alexios IV crowned. Visit with Watson: the Palace of the Lion's Mouth, the bronze Hercules, the carved column, a lamp in Niketas's courtyard (four marvels; flag `visitedCity`). | Clari's palace and pillars; Choniates's Hercules. | **The column**: carved scenes nobody can read yet. |
| 7.5 Unpaid promises | Carry the chests, lighter each time; the Doge's rebuke; some pilgrims go to burn the mosque, the Greek neighbours defend it, and a fire burns for two days; lead a woman of Niketas's household home along the street you learned, along the Mese and up the Sphorakion street to the gate, while the fire comes up the Embolos from Perama, where the mosque was (the house has burned). She tells him not to come back. | The unpaid sums; the fire; "division between the Greeks and the Franks" (Villehardouin, Clari); the mosque (Barbero). | Replaces the old Cligès episode. |
| 7.6 A third Alexios | Walk in with the envoys who carry the defiance, out at the same pace; fire-ships; Mourtzouphlos becomes Alexios V, Alexios IV is strangled. Bagnaskiz again, under a different crown. | Villehardouin's defiance and coup; Clari's version of the deaths. | "The dream runs out of faces." |
| 7.7 The hole in the wall | Swear the oath: booty declared, no hand on women or clergy (Grace +5, flag `sworn`); Friday fails, mockery; Sunday absolution; **Monday, the ships at the towers**: Mourtzouphlos (Bagnaskiz) on his hillock under his scarlet tents, sending his men GO THITHER! COME HITHER!; Zampanò at the ropes of the Bishop of Soissons' flying bridge (BridgeGame, DROP THE BRIDGE ON THE TOWER, THEN HOLD HER THERE: drop it on the tower when the sea bears its end high against an opening the axe-man does not hold, then hold her against the roll and the gusts while Andrew of Dureboise, the other knight and folk a plenty go over; torn loose, drop it again; a miss shows on the bar (TOO LOW, ON STONE, AXES!) and misses in a row wait longer (STEADY!); it cannot be lost; Supervillained +3, +2 with more than one miss or tear; the board holds 1.5 s on THE BRIDGE HOLDS, then the card THE TOWER IS TAKEN). Below the wall, Aleaume goes through the hole on hands and feet — try to hold his foot (TugGame, lost by design: HOLD ALEAUME BACK BY THE FOOT; HE WRIGGLES FREE, Sentiment +6). With `comradeship` his voice guides you in; without it, only the rattle of his mail. Mourtzouphlos flees. | Clari 68–79: the agreement, the failed Friday, the bridge at the tower (74), the breach, Robert holding Aleaume's foot. | The deed is Aleaume's. Zampanò at the bridge's ropes and the bridge as a game are adaptation. One-Dog Band: inside the wall, by either route, Aleaume shakes the wall's grit out of his sleeve, chik-a-chik (Aleaume's Mail Rings; adaptation). |
| 7.8 Whose street was it? | The city taken: LOOK at the Great Church and the Hippodrome; turn the page to Niketas's account; at his doorway Jack drags a girl from the departing household. **In a lull, call the pilgrims to their oath** (costs Sentiment; Supervillained +15, Grace +5, Standing −6, value *Kept oaths*, flag `oath: enforced`) **or stand silent** while Niketas calls them himself (`oath: silent`). Either way they let her go. | Clari's "no mischief was done to poor or to rich" against Choniates's sack and grief, side by side; Niketas's flight, the girls with mud on their faces, the girl let go when he recalls the oath (Barbero, after Niketas). | Zampanò's call and Jack are adaptation. **Decides the ending.** |
| 7.9 The common pile | Pick up the lamp from Niketas's courtyard; declare it (Grace +6, value *An honest share*) or hide it (Grace −8, coins +3; Saint-Pol hangs a knight who kept things back). The Hercules is gone: **an empty pedestal**; the carved column now "says what everyone knew all along". Errand in the burned quarter on the way to the pile (`burnedQuarter`: streets, a wide avenue with overturned market stalls, blocks of houses, a palace garden, the burned forum, the quay with the Venetian galleys): gather the city's treasures and church lamps the looters left in the ashes (12 of 16), as sworn: an enamel of the Archangel Michael, a silver paten, a reliquary of the Cross, a bolt of samite (`Constantinople_1204_Objects`; each shown close up when picked up), and see off six looters, Jack among them (he cuts across; a fight: one sword blow or two barks each), and Bagnaskiz under a different crown, the emperor's, who takes his toll ("EVEN NOW"). **The sacks** (`story/walk/sack_race.gd`): eight looters run for the ships along the streets with sacks, from the door nearest him, Watson among them ("OOPS, MAN."); a touch, a bark or a swing and one drops his sack; carry it (slowly, no run, no bark: MMPH!) to the pile or to one of the two posts on the middle street; knocked down, it falls where he fell; a runner who reaches the quay gets away with his. Five declared or more: "MOST OF IT REACHED THE PILE" (Grace +2); fewer: "WE SWORE. THEY DID NOT."; any lost, the crowned Bagnaskiz waves from the deck of a ship ("SOME OF THEM PAY ME"); Aleaume goes ahead to wait at the pile, in the forecourt of the abbey where the booty is gathered under guard. With the lamp hidden, everything else goes to the pile; "under the cloak, one lamp does not". At the pile: gold under guard, coarse silver for poor knights. Beside it, too big for a sack, the four bronze horses of the Hippodrome and the four porphyry emperors (the Tetrarchs), each shown close up: a Venetian claims them for Venice and San Marco ("A CORNER OF SAN MARCO IS WAITING FOR THEM"; Zampanò: "TOO BIG FOR A SACK. THEY NEED A SHIP. THEY HAVE ONE."), and the Professor says where they are today: the horses and the Tetrarchs at San Marco, a reliquary of the Cross at Limburg, a paten at Halberstadt; none of them went back. **The dream's hold**: short of Supervillained 90 the dream will not let him go, and sends trials (fights against faces it has used: Jack and two knights, Bagnaskiz as the emperor with two Varangians, Watson, Jack and a knight; +10 each) until he has 90. JERUSALEM: LOADING… never loads. | Clari 81, 92, 98, 105; Villehardouin on things kept back; Choniates on statues melted for coin. | **The Wonders Book transformed**: splendour → lost possession. The column is an inscription read after the fact, not a prophecy machine. The hold is adaptation (the owner's rule). The burned quarter, the treasures and lamps in its ashes and the fight with the looters are adaptation (the oath to bring everything in: Clari 68, sworn in 7.7); so are the horses and the Tetrarchs at the pile and the Venetian's claim (they went to Venice after 1204 and stand at San Marco: the Professor's line states where they are now, no chronicle is quoted); so are the sacks running for the ships and the posts (the things kept back: Villehardouin pp. 65–66, played as a chase), and Bagnaskiz's toll among them (ADAPTATION). |

### Level 8 — Back to the Greenzone

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 8.1 Falling to pieces | Errand on the last of the dream (`dreamScraps`): nine scraps of its places (Champagne, Venice, the sea, Zara, the courtyard, the winter, the plain, the city, the Great Church) float in the dark, joined by white bridges; pick up the scraps of them (16 of 24) before four strays do (the street's dogs, barking outside the window); they run through his paws all the same. Then scrambled legs; follow the knock and the smell of his bed (the purple cushion of the courtyard: his bed is purple) to the chair leg; Jerusalem moves away. | — | Waking continues the dream in the body; nothing can be carried out of it. The scraps and the strays are adaptation. |
| 8.2 What he can tell | No armour: only his bed, with the red ball in it; nothing came back. LOOK at the study: chair leg, lampshade, rug, desk lamp are what the dream made of them only if he saw those marvels. Tell the oath as it happened (his words, or Niketas's); the lamp, if he kept or declared it; leave one drawing (ships / city / an empty pedestal / the bowl — locked unless he saw it). Grace sets how straight he tells it (`tellingTier`). | Clari swears he told "the strict truth". | Replaces the old relic altar and chapel: no medieval object enters reality. One-Dog Band: the Professor's radiator by the left wall, knocked on during the looking or, if not, after it, when it knocks by itself (TONK-TONK. TONK., a little uneven) and a short walk to the rug lets him knock back: the band's drummer (adaptation). |
| 8.3 The vanguard of the lawn | Walk the direct path to the bowl at a walk; Sbrimbrulòn and Confusione fall in beside him and wait if he flinches; Bagnaskiz steps aside; drink and leave the bowl where any dog can reach it. Value *Resistance*. | — | Pierre's walk (7.3) on the lawn. YOU HAVE BEEN SUPERVILLAINED. |
| 8.4 At Santina's gate, again | Errand on the long way round to her gate (`longWayRound`: lanes, walled gardens, the park and its pond, the common lawn), the Green Zone as it was in the morning, with her ball in his mouth: eat the treats (27 of 34) and bark off five strays and two cats (bark only, six hearts). Back at the gate with the ball he ran off with ("I HAD ACCEPTED ITS LOSS"). He tells her his day, up to the ladies on the walls; she asks who heard them. Push the ball through the bars; this time he does not run. "Thank you, Zampanò" (and, if he ran off in 1.4: "STATISTICALLY, THAT IS ALMOST A MEANING"). If he barked them off in 1.4, Gomona and Menomale come down the lane, see him and run. | His story of the ladies is his version of Clari 47. | Her question stays unanswered. The bullies' return is adaptation; so are the long way round, its treats, strays and cats. |

## Endings

Decided only by 7.8 (`ending()` in `systems/campaign/rules.gd`); Grace and Standing add a line each.

- **THE KNIGHT** (`oath: enforced`): he called the pilgrims to their oath in his own words and tells
  it that way under the desk. Not a hero: a small knight who said one true thing at the right
  moment.
- **THE WITNESS** (internal key `alpha`, kept for save compatibility): he stood silent while
  Niketas called them, and under the desk he gives the line back to its owner. The girl is with
  her family either way; what differs is the story he can honestly tell.

In both, Bagnaskiz steps aside on the lawn and the lane stays open.

## Old → new (save version 2 → 3)

Level 1 rewritten by the owner, and the meters and the book renamed. `migrate_v2`
(`core/state/campaign_save.gd`) keeps everything else; the save before it is kept aside
(`story-v2-backup`) and a one-time notice says what changed. After the three replayed scenes
the story goes on to the first scene not yet played: nothing finished is played again as new.

| Old | Now |
|---|---|
| 1.2 Under the Professor's desk (three lecture scraps, Jack at the gates) | 1.2 What a knight is made of (the knight's lessons). Played again. |
| 1.4 Santina wants her ball back (he performs; she wants the ball) | 1.4 Santina's ball (Gomona and Menomale; he runs off with it). Played again. |
| 1.5 A cross of rag (unlock `cross`) | 1.5 His own bed (no rag; the dream dresses him itself). Played again; the `cross` ability, and the item THE RAG CROSS of the old 8.2, are dropped. |
| Commozione, Supervillain | Sentiment, Supervillained (same values). Supervillained above 99 is brought back to 99 if the dream is not over (7.9 not done). |
| Meraviglia, the book of marvels (the item *MERAVIGLIA, THE BOOK OF MARVELS*) | The Wonders Book (the item *THE WONDERS BOOK*). |
| Lecture scraps (1.2) | The knight's lessons (1.2); the old scraps are removed with the scene. |

A version 1 save is migrated to version 2 first (below), then to version 3.

## Old → new (save version 1 → 2)

| Old scene | Now |
|---|---|
| 1.0, 1.2, 1.3, 1.4 | Kept (same meaning; saves keep them). |
| 1.1 One step from Jerusalem | 1.1 A bucket on his head (reality); the Jerusalem image moved to 2.1 (dream). |
| 1.5 Taking the cross (Louis IX reenactment) | 1.5 A cross of rag (the sleep boundary); since version 3, 1.5 His own bed. |
| 2.1 Three beasts (Dante), 2.2 The falcon and the suitcase (Charles VI), 2.3 The preacher's bees (Leutard), 2.4 Who sent this dream?, 2.5 Fortune's hands (Christine de Pizan) | Removed. Level 2 is now 2.1 One step from Jerusalem, 2.2 Names on a list (Fulk, from old 2.3's preacher), 2.3 A coat of mail too big (the knight unlock, relocated). |
| 3.1–3.4 | Kept, rewritten (3.3 is the marshal's recollection). |
| 4.1 | Kept. |
| 4.2 The parcel in the water, 4.3 The cellarer's vote, 4.4 Friday at the emir's table, 4.5 The empty place at the oar (Joinville) | Removed. 4.2 Horses below deck (the boat game), 4.3 Rumours on deck (the rowing). |
| 5.1, 5.2, 5.4 | Kept, rewritten. |
| 5.3 What do I owe? (penitentials, Urban II) | 5.3 Whose orders? |
| 5.5 Too late for Egypt | 5.5 Winter at Zara. |
| 6.1 The white tablecloth (Joinville's catapult) | 6.1 Short rations (comradeship setup). |
| 6.2 | Kept, rewritten. |
| 6.3 The road of the poor, 1096–97 (Anna Komnene), 6.4 Hattin, 6.5 Living with a saint (Louis IX), 6.6 A comrade's wake (Joinville) | Removed. 6.3 On their knees at Corfu. |
| 7.1–7.3, 7.6–7.8 | Kept, rewritten. |
| 7.4 Tourists and fire (the mosque) | 7.4 A city to visit (the fire moved to 7.5; the mosque omitted). |
| 7.5 The usurper's wedding night (Cligès) | 7.5 Unpaid promises. |
| — | 7.9 The common pile (new). |
| 8.1, 8.3, 8.4 | Kept, rewritten. |
| 8.2 Relics for the parish | 8.2 What he can tell. |

Retired with the old story: the "black hole" cuts into other crusades and dreams; relics, the
chapel and the altar in 8.2; the calm-rescue and catapult mini-games. 43 scenes became 37
(1.0 + 36).
