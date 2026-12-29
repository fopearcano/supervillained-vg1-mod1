# SUPERVILLAINED — the story (canonical)

The eight [chapter scripts](../godot/src/content/campaign/chapters/) implement this story.
Treat a disagreement with this guide as a bug. [Story sources](STORY-SOURCES.md) identifies
the historical witnesses, editions and inventions. Code paths below start at `godot/src/`.

## Premise

Zampanò is a small Maltese dog. He has just watched Sbrimbrulòn drink for free. When he
tries, Bagnaskiz covers the water with his paw. Jack blocks the lane and Watson drags the
bowl out of reach.

Santina says nothing matters. She does want her red ball back. Zampanò gets it away from
Gomona and Menomale, brings it right up to Santina's gate and runs off with it himself.
At bedtime the ball lies beside him under his father's desk. Professor Alex Bearder, a
medieval historian, is rehearsing his lecture on what it took to be a knight. Zampanò takes
every word personally. “If I were a knight, they'd let me drink.”

He dreams of **the Fourth Crusade**, from the preaching in Champagne to the sack of
Constantinople. He takes the place of **Robert de Clari, a minor knight of Picardy**.
Clari signs up, is counted, is told little, follows his lord, sees marvels, gets the coarse
silver, and later writes it all down "the strict truth" as he understood it. The leaders' room
belongs to **Geoffroi de Villehardouin**, the marshal, who signed the contracts and tells the
story of agreements kept and broken. The city's side belongs to **Niketas Choniates**, a
Byzantine official and historian, who watches the strangers arrive, loses his house and writes
the sack as grief. The three accounts are kept distinct and are allowed to disagree.

Zampanò learns how little a small knight decides, what a promise costs, and how to tell
the story at his real size. He wakes *supervillained* when his meter reaches 90 or more.
On the lawn he
walks the direct path to the bowl beside his friends, and Bagnaskiz steps aside. The player
moves the bowl back into reach. After returning Santina's ball, Zampanò stays to hear her
question. Behind him, the same dog who drank at the start walks up and drinks again.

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

- **Sentiment** grows with wonder, weeping and caring. It fades a little at the start of each
  dream scene. Speaking up at Zara (5.1) and sharing the last ration (6.1) cost Sentiment.
  In 7.8 the player can always call out. Only a heard call spends the five points, and only
  when he has them. Silence and a drowned attempt both leave the intervention to Niketas.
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
  wonder, and the knight's lessons of 1.2. In 8.2 the chair leg, lampshade, rug and desk lamp
  recall the corresponding marvels he actually saw (`content/campaign/home.gd`). The
  book's last marvel is **an empty pedestal**: splendour becomes something taken, melted, missing.
- **Costumes**: in reality he is only himself (the rag cross of version 2 is gone: he falls asleep
  in his dog bed); the dream dresses him itself, in a coat of mail two sizes too big, worn from
  2.1 (the helmet that slips is the bucket of 1.1); the
  sword and shield come at 2.3. Completing 2.3 by skipping also makes them available in later
  fights. COUCH shows the same equipment, including on an older save. The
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
- **Who leads waits**: where he follows someone (1.2, 2.3, 3.1, 3.4, 5.2, 7.2), the leader stands and
  waits when he is left behind, and is pointed at while he cannot be seen: YOUR FATHER WAITS, PIERRE
  WAITS, THE SELLER WAITS, THE CLOTH WAITS, THE DOGE WAITS (`Helpers.follow_leader`). In 6.3 the
  arrow names Pierre whenever he waits, seen or not, and his men before him (`stragglers.gd`).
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

Each row connects the player's actions with their consequences. The last two columns separate
the sources from the game's inventions. See [Story sources](STORY-SOURCES.md) for editions and references.

### Level 1 — The Greenzone (reality)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 1.0 The Green Zone | "EAT THE TREATS BEFORE HUNGER WINS." Find the park exit before hunger wins. The park holds 160 Treats in small groups. Avoid the cats and clean up with pee. Zampanò poops roughly every 29 Treats. Coins go to the purse. A quarter of the way in, silent captions give away three dogs lying in wait. At halfway, "NOW!" sends Bagnaskiz, Jack and Watson rushing in from the sides. They bark, frighten him, leave piles around him and run off. **Bark back** to break the freeze, turn towards the nearest bully and knock back any in range. This cuts the scare short and can prevent piles. A bark also frees him after a bump from the roaming pug. | The park walk in `docs/history/SPEC.md`. | Reality. The gang makes a game of frightening him. |
| 1.1 A bucket on his head | Zampanò wakes by the sandpit with a red bucket over his eyes. Walk to lift it. Stop or bark and the view narrows to a slit. Treats lead up the lawn and fork around the trees. Both paths meet at the ivy gate. Confusione slaps off the bucket. "THE WHOLE LANE SAW." / "I WAS KEEPING MY HEAD UP." The bucket rolls away as Zampanò walks under the arch. The Book keeps the memory. | — | Reality. The bucket anticipates the helmet in 2.1. The fork and the One-Dog Band's Echo Bucket are adaptations. Bark under the bucket for its BWOOF. |
| 1.2 What a knight is made of | The Professor rehearses his lecture. Zampanò acts out five lessons, each recorded once in the Wonders Book. **Courage** earns +3 Supervillained for walking into the creaking corner without stopping, charging or turning back. Behind the armchair he finds the Professor's slipper. **A great heart** means racing Confusione to the desk like the old blind Doge going ashore first (+3 for first, +1 for second). **Wisdom** earns +3 for looking before jumping for a biscuit or asking for help (+2 Sentiment for help). Jumping earns nothing. **Self-respect** earns +3 and +2 Sentiment for standing tall in the glass, like the poor knight Robert de Clari who wrote his own story. **Honour** earns +3 for getting past Jack. "AND HONOUR. THE COUNT OF FLANDERS TURNED BACK. SHAME BROUGHT HIM ROUND AGAIN." Jack lets another dog through, then says "EVERYBODY EXCEPT YOU." Bark three times up close or keep pressing forward. Follow the Treats through his gate to (10.5, 3.5), where 1.3 begins. | Barbero's lecture on courage, prowess, largesse, counsel, dignity and shame, paraphrased in `STORY-SOURCES.md` under 1.2. | Reality. The exercises and Treat trail are adaptations. The game interprets Clari's dignity as self-respect. |
| 1.3 The toll at the bowl | Sbrimbrulòn drinks freely. Approach the same bowl and Bagnaskiz covers it with his paw. "YOU KNOW THE TOLL." Holding forward cannot carry Zampanò past them. Back away and the gang waits for him to return. The scare lasts 2.4 seconds unless he barks. Watson slides the bowl from (13.5, 3.5) to (14.6, 2.4) with one "CLONG." Jack laughs unless a bark made the gang recoil. Even after an immediate bark, Jack blocks the straight road. The pointer leads through the hedge at checkpoint 6. Treats mark a short bend and a longer sweep to Santina's gate. **Optional** — leave the pug, return, stand by him and press the action button for "THE PAW, ZAMPANO." Offering a paw costs 3 Supervillained and sets `pawOffered`. Looking past him costs nothing. He asks once at most. Both routes set `longWay` at gate 8 and show the Book's line once. "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY." | — | Reality. The scare, optional exchange, Treat paths and caption are adaptations. The clang returns as Venice's harbour bell. The gang, shifted bowl and demand return in 8.3. |
| 1.4 Santina's ball | "THEY TOOK MY BALL. NOTHING MATTERS. IT WAS RED." Gomona and Menomale play keep-away inside a ring of Treats. Bark at close range to rout them, three times for Gomona and once for Menomale (+5 Supervillained, `bulliesRouted`). Pick up the ball and take it to Santina's gate. "IT STILL MEANS NOTHING. BUT IT IS MY NOTHING." Instead of passing it through the bars, Zampanò runs off with it. "SORRY! I CAN'T STOP IT!!" The Book keeps the memory and `santinaBall` becomes `ranOff`. | — | Reality. The chase and Treat ring are adaptations. What he owes Santina comes due in 8.4. |
| 1.5 His own bed | Home with the ball, Zampanò can promise Confusione "I WILL GIVE IT BACK. TOMORROW." (+3 Sentiment, `ballPromise`) or hold it tighter. Either way, walk to his bed under the desk and put the ball beside him. The Book keeps the bed memory. The Professor finishes with Venice, the ships and the missing money. Zampanò thinks **IF I WERE A KNIGHT, THEY'D LET ME DRINK.** The hem of his father's trousers becomes a sail. | — | Reality until the final card. The author's sentence appears exactly once, with no Book entry or reward. The dream supplies the armour. |

### Level 2 — On the edge of dreams (1199–1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 2.1 One step from Jerusalem | "JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY PREACHED." Walk to lift the oversized helmet, as with the bucket. Standing still or barking lowers it. Twenty Treats mark the bends of the long way through the south and west gaps. The shortcut crosses five rows of columns that step sideways. A collision knocks him back and drops his visor. On either route a voice behind a door says "...EGYPT FIRST..." followed by "...NOT A WORD TO THE MEN." The gate recedes 1.5 tiles in a second. "NOBODY SAID ANYTHING ABOUT EGYPT." / "NOBODY SAID ANYTHING TO YOU." The Book remembers a city always one step away. | Villehardouin says the leaders planned for Egypt while the people heard only "overseas". | Dream prologue. The helmet, voices, paths, columns and receding gate are adaptations. Jerusalem stays out of reach throughout the dream. |
| 2.2 Names on a list | At the tournament in Champagne, Fulk preaches Jerusalem. Shout the vow during a pause, inside the yellow ring at the tents, the joust and finally before Fulk (+2 Sentiment each). "THE LITTLE ONE TOO?" On the third success he gains +5 Grace, unlocks `sermon` and sets `vow`. The pilgrims look at him, part around the aisle and turn to the counts of Champagne and Blois as they take the cross. The clerk puts him last either way. Asking for a place near the top gives +3 Supervillained and −2 Standing. Accepting his place gives +3 Sentiment and +2 Standing. Bagnaskiz plays Villehardouin, the Marshal, one of six men going to Venice to hire ships. On the field (`tourney`), gather 16 of 18 deniers from six pockets and bark twice to rout each cutpurse. The pug can steal one denier at the lists. Bark or get there first. "GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS." The Book remembers the list. | Villehardouin on Fulk of Neuilly, the tournament at Écri, the counts and the six envoys. | The three calls, the list, the alms and the theft are adaptations. The pug demanding his toll on the field plays a different role from the Marshal negotiating passage. |
| 2.3 A coat of mail too big | Aleaume calls out "BROTHER, I BORROWED A SWORD, A BELT AND A SHIELD. FETCH!" Zampanò has mail but no arms. Jack claims the road just as he claimed the gate. Bark him and his two lads away. Collect all three pieces in any order to unlock `knight` and earn +8 Supervillained. "WOOF. (DEEPER.)" / "IT IS THE HELMET. IT ECHOES." Mail slows walking during the charge. Pierre's three squires parry early strikes. Raise the shield as the red ring fills and strike when they stagger. Follow Pierre south as he repeats a rumour that Venice is already paid. Gather 40 of 44 loaves and water skins on the farms and by the stream (`farms`), past Jack, three lads and five dogs. "THE SHIPS WILL COST MORE THAN BREAD." The Book remembers the coat of mail. | Clari's brother Aleaume, a clerk, and his lord Pierre d'Amiens. | Confusione plays Aleaume and Sbrimbrulòn plays Pierre. The borrowed arms, road, fighting, sparring and supply run are adaptations. |

### Level 3 — Venice (1201–1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 3.1 Look at those ships | Follow Pierre from the shipyard through Campo Bragora, San Zaccaria and San Provolo to the Piazza, Piazzetta and Molo (`venice`, see [Venice](VENICE.md)). The bowl's "CLONG." now comes from the harbour bell. Its caption moves from Zampanò to the campanile when the tower comes into view and stays clear of Pierre's arrow. Record the horse transports, galleys and great ships in any order in the Wonders Book (+3 Sentiment each). Treats lead south to the optional Squeaking Pulley. Pierre says "NOW TURN AROUND. COUNT THE EMPTY BERTHS." Count three along the Castello shore. "THE SHIPS WERE ALL HERE / TOO FEW MEN CAME TO PAY." | Clari describes the shortfall in arrivals. His figures are his own estimate. Villehardouin records departures from other ports. | The walk through the campi, the bell and the One-Dog Band's Squeaking Pulley on the last pier are adaptations. |
| 3.2 The price of passage | At the Lido landing (`lido`), the Marshal asks "I SIGNED FOR 85,000 MARKS. WHERE IS MY ARMY?" Carry the collecting bowl to six tents, then show him. "SIX TENTS? THE WHOLE ISLAND, LITTLE KNIGHT." From San Nicolò, gather 26 of 30 fares across the camps and shore, past two Venetians, three dogs and the pug. Treats trace a detour around his toll at the second battalion. Only fares are at risk. They fill the bowl and never enter the purse. **Clari** reckons 50,000 marks still due. Collect valuables from five lords and he puts the balance at 36,000 (`shortfall`). Hand over the bowl and **Villehardouin** says 34,000. "THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED." | Villehardouin's treaty and collections. Clari's figures. Both describe the camp on the isle of Saint Nicholas (Villehardouin pp. 13–14). | The disagreement is deliberate. The market, fare hunt, empty pitches, toughs, dogs and toll are adaptations. |
| 3.3 The art of weeping | "SAINT MARK'S, 1201" opens the Marshal's memory. Zampanò takes his place before the presbytery (`stMarks`). Kneel and WEEP twice in the pauses between chants. A drowned sob earns nothing. The first heard sob moves one Venetian. The second brings the church to "YES! YES!" Each earns +5 Sentiment and the second sets `weptWell`. There are no Treats in the church. "THEY PROMISED THE SHIPS. WE PROMISED THE MONEY." The return to the island in 1202 leaves the bill unpaid. The Book remembers weeping in somebody else's story. | Villehardouin pp. 7–8 on the envoys' appeal to the council and then to the people in Saint Mark's, where the six kneel and weep. | Zampanò was absent. The chant, the crowd's noise and the spreading tears are adaptations. |
| 3.4 Nobody leaves the Lido | The Doge threatens to cut off bread. His boatmen unload it anyway. Gather 16 of 18 biscuits, loaves and water skins on the Lido, from the jetties and market to the monks' well. Treats mark a safer south road around two boatmen and two dogs. Pierre asks "HALF A LOAF FOR US. WHO'S THAT SELLER TAKING THE REST TO?" Follow the bread seller unseen. Wait for the guard to turn away. If caught, return to the seller's last checkpoint. The pointer marks the council awning. Listen inside its 1.8-tile ring for five seconds in total. Progress pauses outside it. Whatever fragments Zampanò hears, the card gives the bargain. "THE LEADERS' SECRET. TAKE ZARA FOR VENICE AND THE DEBT CAN WAIT." This sets `zaraDeal`. Return to the gangplank. On Sunday the Doge takes the cross on his cotton hat in Saint Mark's. "WHERE ARE THE TURKS?" / "FIRST ZARA." | Clari on the island, the food threat, the deliveries and the leaders' secret. Villehardouin pp. 16–17 on Zara, the Doge's Sunday speech and his hat. | The market, supplies, boatmen, dogs and stealth walk are adaptations. The position of the ambo is conjectural. |

### Level 4 — The sea (autumn 1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 4.1 Veni Creator | "BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN." Gather 22 of 26 stores on the quays (`sailingQuays`). Look for biscuit at the western ovens, water at the southern wells and rope at the eastern ropewalk or pier heads. Two trails of Treats skirt Jack's plaza. Four dogs, Jack, a dice player and three Venetians contest the stores. Walk to the bow with Watson and raise shields to the beat. Hit 8 of 12 beats for +8 Sentiment. After a loss, retry from the count-in or sail on with +2. Both outcomes record THE FLEET LEAVING VENICE. At the stern Zampanò asks "WHERE ARE WE GOING?" Watson answers "WHERE THE DOGE STEERS, MAN." | Clari on the clergy singing *Veni Creator* from the ships' castles, the trumpets and banners. Villehardouin dates the departure to October 1202. | Watson plays a Venetian sailor. The supply run and rhythmic setting of the wordless chant are adaptations. After the parade, bark when the trumpeter lowers his bell for the One-Dog Band's optional Silver Trumpet. |
| 4.2 Horses below deck | Row hay and water alongside the transport at dusk. Strokes too close together let water in. If the skiff swamps, Watson bails it out and Zampanò loses half his progress. He can always finish, earning +4 Sentiment on a clean crossing or +2 after swamping. Feed the grey, the bay and Pierre's tall chestnut in any order. After the last horse has its turn, Zampanò thinks "(NOW I AM THIRSTY TOO.)" Watson pulls the bucket out of reach, echoing the bowl on the lawn. "CLONG." / "OOPS, MAN." The player owes no toll and gets no DRINK prompt. | Clari on the horse transports. | The skiff, Watson bailing, the horses' reactions and the bucket trick are adaptations. The last stall determines where the trick happens. |
| 4.3 Rumours on deck | Hear all four rumours in any order. A sergeant says Babylon in Egypt, a pilgrim Alexandria, Jack Jerusalem by Tuesday and a knight nowhere until the debt is paid. The Marshal at the bow admits "WE AGREED TO TAKE ZARA FOR VENICE. THE DOGE WILL WAIT FOR HIS MONEY." Asked about Jerusalem, he defends keeping the host together. This sets `heardZara`. A squall scatters biscuit, rope and water skins across six ships (`deckToDeck`). Gather 18 of 19. Treats trace the gangplanks past Jack, a dice player, two sailors, Watson's dirty trick and a dog. "THAT IS WHAT HOLDS US TOGETHER. BISCUIT." Row on the beat. Hit 8 of 12 for +4 Sentiment, retry a loss from the count-in or continue with +1. The last stroke brings up Zara on the eve of Saint Martin. "THERE WERE FOUR DESTINATIONS, AND WE WENT TO A FIFTH." | Villehardouin and Clari on Zara, the King of Hungary and arrival on 10 November 1202. | The rumours, squall, deck crossings, scattered stores, Jack's dice, Watson's trick and the rowing horn and drum are adaptations. |

### Level 5 — Zara (November 1202)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 5.1 A small favour for Venice | The same crosses appear on Zara's towers and the pilgrims' backs. The abbot of Vaux invokes the Pope's ban on attacking Christians. The Doge wants his city back. Cross the lawn or follow the Treats round camp. Carry the pilgrims' objection to the marshal, then bring back his answer, “NO ZARA, NO SHIPS, NO JERUSALEM.” He crosses the quay to hear Zampanò's own answer. Speaking up costs 10 Sentiment (locked below 10) and sets `dissent`, Standing −12, Supervillained +5 and Grace +4. Backing the Doge earns Standing +5. The siege begins either way. | Villehardouin on the abbot's prohibition and the divided host. Clari 14 on Zara's letter from Rome. | ADAPTATION. Zampanò carries the messages and takes a side. |
| 5.2 A cross above the wall | Switch between three ladders over 99 rungs. Each stone knocks him down four. He gets over the wall for Supervillained +4, or +2 after multiple hits. Now hold the ladder for a smaller climber. Stand still for three seconds within 1.4 tiles of the ladder. Moving resets the count. Leaving the spot shows a marker back to it. After Zara surrenders, follow red cloth from a home to the common pile (`clothRoute`, 5 coins). Only then does the toll return. On `zarawalls`, recover 24 of 26 spent bolts past five strays. The roads lead to all 24 outside the pug's reach. Take the shortcut for the other two, bark or beat him to the bolt. Fighting dogs costs no Grace. | Villehardouin on the siege, surrender and division of Zara. | ADAPTATION. The climb and hold, red cloth, spent bolts, strays and toll. The cloth returns in the oath and at the pile in 7.7 and 7.9. |
| 5.3 Whose orders? | Hear all three claims. Tell Aleaume whom Zampanò owes (`zaraOwe`). Choosing the Pope gives Grace +5 and Standing −3, the host Standing +4, or Venice Supervillained +2 and Grace −3. Get Aleaume back to quarters through the brawl. At dawn collect 30 of 34 torn crosses on `zarastreets` for him to sew back on. Six lie along the north and east sides of the fight. Treats lead round Jack's square. In both fights **each sword hit costs 1 Grace**. Shield or bark instead. Two barks drive off a looter in the morning. “TORN CROSSES, BROTHER. EVERY ONE OF THEM WAS A VOW.” | Villehardouin and Clari 15 on the fray between Venetians and pilgrims. The Pope's prohibition in 5.1. | ADAPTATION. The three claims, choice, brawl mechanics, Grace cost, torn crosses, looters and Jack. |
| 5.4 A letter for Rome | Compose the barons' letter, read it aloud and revise it until ready to send. Owning the deed means TOOK THE CITY, the cause OUR DEBT TO VENICE, and the penance PENITENT or DEEPLY SORRY. All three give an honest letter (Grace +4, Standing −2). None gives excuses (Grace +1, Standing +2). Anything between, including the first draft, gives a mixed letter (Grace +2). The whole letter sets `letterTone`. Its cause alone sets `letter` to `named` or `necessity`. The envoy reacts to the actual draft. The marshal says the Pope absolved the pilgrims. The camp says the Venetians too. The Doge can wait. | Villehardouin pp. 26–27 and Clari 15 disagree on who received absolution. | ADAPTATION. The writing table, the envoy's words and the rewards. The game quotes no papal reply. |
| 5.5 Winter at Zara | Carry the last rolled sail to the storehouse. Use CHALK beside the board to reveal what stands under JERUSALEM. “36,000 OWED. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.” On the way back, a bend of Treats leads west to the worn stub. Listen to the scrape or go straight to camp. | Clari 13 and 16 on winter at Zara and the shortage of food and money. | ADAPTATION. The sail, board, storehouse and optional One-Dog Band instrument, The Last Piece of Chalk. |

### Level 6 — The long winter (1202–1203)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 6.1 Short rations | Bring in 40 of 44 loads of bread, biscuit, water and wood on `wintercamp`. The road offers enough supplies beyond the pug's reach. His yard holds two tempting loaves. Five strays guard the other routes. Forty loads leave half a loaf each. Carry yours round three tents and hear about poor rations, desertion and the cost of Egypt. Jack calls from the dice. At the last tent Aleaume has already given his share to a boy from Arras. Sharing costs 8 Sentiment, adds 8 Supervillained and gives *Comradeship* (`comradeship` true). They eat back to back. Playing dice adds 4 Standing instead. Aleaume walks away (`comradeship` false). | Villehardouin on the divided city and winter desertions. Clari 16 on hunger. | ADAPTATION. The camp route, stores, dogs, toll, dice and shared bread. This choice determines how Aleaume guides him at the breach in 7.7. |
| 6.2 A prince on credit | Follow four clues from the cook to the council. Reassemble the prince's offer to restore his father. In return he promises obedience to Rome, 200,000 marks, food for a year and men for Egypt. A misplaced piece counts once while the same piece is due. At most one slip earns Supervillained +3, otherwise +2. Only a dozen leaders swear. Now Zampanò asks, “ALEXIOS GETS A SHIP TO CONSTANTINOPLE. HIS FATHER ISAAC GETS HIS THRONE BACK. WHO PAYS FOR THE SHIP?” The marshal answers, “THE PRINCE. AS SOON AS HIS FATHER IS BACK ON THE THRONE.” | Villehardouin pp. 23–25 on the terms and the twelve. Clari XVII on Boniface meeting the prince. | ADAPTATION. The trail of rumours, puzzle and slips. |
| 6.3 On their knees at Corfu | In spring 1203 young Alexios promises payment for restoring Isaac. Pierre wants to stay and send for ships to Syria. Follow him along the shore and through the wood. Bark to gather three men at each stop and fetch stragglers before they leave. The leaders kneel before the dissenters. Advise Pierre to stay with the host (`corfu` = `stay`, Standing +6) or insist on Syria (`syria`, Supervillained +3, Standing −3). His reply changes, then he settles it. “WE SAIL WITH THEM UNTIL MICHAELMAS. THAT WAS THE BARGAIN.” Load 20 of 22 stores on `corfu` between springs and ovens, past Jack, Watson and two island dogs. On Pentecost Eve the fleet sails for Constantinople. | Clari 31–33 and 39 on the objections. Villehardouin pp. 27–30 on the kneeling leaders and Michaelmas covenant. | ADAPTATION. The six men, Zampanò's advice, loading route, dice, trick and dogs. |

### Level 7 — Constantinople (June 1203 – April 1204)

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 7.1 Looking both ways | From the quay, look at the walls, roofs and domes in any order (+3 Sentiment each). Four working men look up if Zampanò does. The Venetian stops counting oars and starts counting towers. When Zampanò looks at the roofs, the people of the city appear and look back. Niketas Choniates, their historian, wonders whom the fleet is bringing. Row young Alexios along the walls. Shouts force the boat back every time (+3 Sentiment). Niketas speaks for the people on the walls. “WHO IS THAT BOY? WE ROMANS HAVE AN EMPEROR.” | Clari and Villehardouin on the city's spectators, the crews' wonder and the showing of the prince. | ADAPTATION. The quay walk, Treat lines, four men and their words. Niketas has a face of his own. |
| 7.2 The Doge's banner | On 17 July 1203 the old, blind Doge insists on landing first, echoing the great heart of 1.2. Follow his banner ashore. Take cover beside it or shield when the bolt rings fill. Three axe-men appear at the parapet. Defend the banner there for 18 seconds or rout all three. Beyond six tiles the clock pauses and the arrow points back. Returning resumes the hold. The marshal admits he heard about the banner on the tower from more than forty people. Carry word to the land camp. The straight road burns, so run under the bolts to the tents and take the lower road. Alexios III has ridden out. | Villehardouin pp. 41–45 on Saint Mark's standard, the towers and the marshal's secondhand account. Clari 44 and 46 on the horsemen and fire. | ADAPTATION. The volleys, defense against the axe-men, burning road, Treats and detour. |
| 7.3 Stay beside Pierre | Alexios III, the prince's uncle, wears Bagnaskiz's face. Flanders retreats. His horses pull Zampanò back and Jack jeers. Ride at Pierre's right shoulder on the `plain`. Hold, walk round the water, gallop, walk and gallop again, then halt on the hillock. The place ring turns blue in formation. A long hesitation breaks Nerve and puts him back beside Pierre. The cooks come with pots and pestles. Flanders catches up. Across the canal the emperor's line turns away without a blow. This earns Supervillained +15, *Physical courage* and `vanguard`. Zampanò boasts that the ladies saw angels. The wind swallowed the words of the woman with Santina's face. | Clari 45–48 on Pierre, Saint-Pol, Flanders, the cooks, the ladies and the canal. The ride uses both Barbero's walk and Clari's full speed. | ADAPTATION. The bends, calls, herd, Jack's taunt, red ball and window. The optional cook's pot joins the One-Dog Band. The walk returns in 8.3 and Santina challenges the boast in 8.4. |
| 7.4 A city to visit | Alexios III flees. Isaac II returns to the throne. His son becomes Alexios IV. Explore with Watson. Visit four sights in any order. The palace, bronze Hercules and unreadable column give 3 Sentiment each and Niketas's courtyard gives 4. A lamp, fig tree and purple cushion recall home. Niketas points out whose money the prince pledged (`visitedCity`). Treats mark the corner leading to the household's gate. Before finishing the four sights, follow Watson's nose up the bread lane, stop inside the ring and sit. The seller gives a hot loaf for free (*Bread Nobody Paid For*, +3 Sentiment). She will stand in the pilgrims' way in 7.5. | Villehardouin pp. 45–48 on the succession. Clari 80 and 92 on the palace and pillars. Choniates on Hercules. | ADAPTATION. The visit, courtyard, household, lamp, Treats and optional bread seller. The carved column becomes legible only in hindsight. |
| 7.5 Unpaid promises | Carry Alexios IV's first payment from the palace. Find a full and a half-full chest in either order. The last, by the harbour, is empty. The Doge threatens the prince. Pilgrims try to burn the mosque, Greek neighbours defend it and the fire lasts two days. Escort the woman from Niketas's household through smoke. Fire blocks the familiar corner and the second shortcut. Go west under the walls and back up the Sphorakion. The arrow turns to her if she falls behind. Wait at her gate until she is beside him. “THE HOUSE AND FIG TREE ARE GONE. THE LAMP IS HERE.” She sends Zampanò back to his own people. | Clari LVI and LIX on payment and the Doge. Villehardouin pp. 48–53 on the fire and division. Barbero on the mosque. | ADAPTATION. The chests, street confrontation, rescue route, blocked streets and household lamp. |
| 7.6 A third Alexios | Walk in with the envoys. The marshal challenges Alexios IV over the unpaid debt. The prince says nothing. The axe-men close the carpet. Walk out through the side door, library, garden and far hall. Running sends him to the entrance on the way in or the last doorway on the way out. A catch takes precedence if both happen at once. The Venetians tow the fire ships clear. The January 1204 card names the deaths of Alexios IV and Isaac II and the accession of Mourtzouphlos as Alexios V. Bagnaskiz wears another crown and orders the pilgrims out. | Villehardouin pp. 53–56 on the defiance and coup. Clari 61–62 gives another account of the deaths. | ADAPTATION. The walking rule, guarded detour and familiar face under the new crown. |
| 7.7 The hole in the wall | Swear to declare everything taken and protect women, priests and nuns (Grace +5, `sworn`). Jack crosses his fingers. The red cloth from Zara returns if `clothRoute` is set. Friday's assault fails. The bishops grant absolution on Sunday. On Monday, 12 April 1204, lower the flying bridge onto an open part of the tower and hold it against the sea while Andrew of Dureboise and the others cross. Retry a miss or tear. Earn Supervillained +3, or +2 after more than one. Try to hold Aleaume by the foot. He always wriggles free and enters first (Sentiment +6). Shared bread in 6.1 earns his voice and a visible goal. Otherwise follow the rattle of mail alone. Neither route has Treats. Both give Supervillained +10, *Comradeship* and `followed`. Mourtzouphlos flees that night. | Clari 68–79 on the oath, bridge and breach, including Robert holding Aleaume's foot. Villehardouin pp. 59–63 on the assaults. | ADAPTATION. Zampanò works the ropes. Aleaume enters the breach first. His mail rings are an optional One-Dog Band instrument. |
| 7.8 Whose street was it? | Clari reports no harm. Look at the Great Church and Hippodrome (+5 Sentiment each). Optional LOOK spots reveal Watson's sack, a table outside a house, a cold loaf and a torn cross. The seller is gone. The page turns to Niketas's account of the broken altar and shared grief. His household flees with the lamp as Jack, **one of Zampanò's own knights**, drags a girl away. Once control returns, call in a lull within range or wait. No Treats or other tasks compete. A drowned call costs nothing and can be retried. A heard call wins even on the last tick of 16 seconds. It spends 5 Sentiment if available. Below 5 the reserve stays intact and HE FINDS HIS VOICE ANYWAY. It sets `oath` to `enforced`, adds Supervillained +15 and Grace +5, costs 6 Standing and earns *Kept oaths*. Otherwise Niketas calls (`silent`). A pilgrim answers the speaker, Jack flees and the girl returns either way. The Book records the words that got through. | Clari 80 and Choniates on the sack (Munro pp. 15–16). Barbero on Niketas's flight and reminder of the oath. | ADAPTATION. The scattered possessions, Jack's part and Zampanò's intervention. Only Zampanò's heard call selects **THE KNIGHT**. Silence and unheard attempts lead to **THE WITNESS**. |
| 7.9 The common pile | The woman watches from her courtyard. Her lamp lies outside the gate, DROPPED AS THEY FLED. STILL WARM. Declare it (`lamp` = `declared`, Grace +6, *An honest share*) and Aleaume asks, “THE PILE GETS HER LAMP. WHAT DOES SHE GET?” Hide it (`kept`, Grace −8, 3 coins) and hear what Saint-Pol did to a knight who kept loot. Revisit the empty pedestal (+4 Sentiment) and the column everyone now claims to understand (`columnAgain`). In `burnedQuarter`, gather 12 of 16 treasures, face six looters and the crowned pug, and intercept eight sacks bound for the ships. Carry sacks slowly to a post or the pile. No eating or barking with a full mouth. Five or more declared earn Grace +2. With the lamp hidden, Aleaume says “MOST OF THE SACKS, BROTHER. I'M ONLY COUNTING SACKS.” Otherwise he credits the oath. Lay a declared lamp on the pile. The rich take gold, poor knights get coarse silver and the bronze horses and porphyry emperors go to Venice. He receives 2 coins. Below 90 Supervillained the dream sends further fights (+10 each, capped at 99). JERUSALEM stays on LOADING. | Clari 81, 92, 98 and 105 on the pile, column and shares. Villehardouin pp. 65–66 on theft. Choniates on the destroyed monuments. | ADAPTATION. The lamp, burned quarter, looters, sacks, dream trials and the Venetian's account of the sculptures at San Marco. The crowned pug's toll can take at most two ash pickups. It cannot touch the household lamp, sacks or Treats. |

### Level 8 — Back to the Greenzone

| Scene | Play → consequence | Basis | Dream / invention |
|---|---|---|---|
| 8.1 Falling to pieces | Collect 16 of 24 dream scraps on `dreamScraps` while four strays give chase. Nine islands of remembered places float in the dark. “HE CAN ONLY KEEP WHAT HE CAN TELL.” As the dream shatters, steer with scrambled controls towards the knocking radiator and the scent of the purple bed. Jerusalem always moves away. The chair leg leads back to the study and the floor holds still. | Waking frame. | ADAPTATION. The scraps, bridges and strays. The sounds come from the room and the street. Nothing physical comes home. |
| 8.2 What he can tell | Zampanò wakes in his bed beside Santina's ball. Look at the chair leg, lampshade, rug and desk lamp. Each recalls a marvel only if he saw it. The radiator knocks back if played. Confusione asks who made the pilgrims listen. With an enforced oath Zampanò quotes his own call. Otherwise he quotes Niketas and credits him, including after an unheard attempt. He accounts for the hidden or declared lamp. Choose a drawing of the ships, city or empty pedestal if seen. The bowl is always available. Telling the story gives Sentiment +10 and sets `told`. Grace determines how much he embellishes (`tellingTier`). | Clari 120 on his claim to have told the truth. | ADAPTATION. Ordinary study furniture, the retelling and `drawing`. The radiator is the optional drummer of the One-Dog Band. |
| 8.3 The vanguard of the lawn | Return unarmoured to the lawn as 1.3 left it. Sbrimbrulòn and Confusione walk beside Zampanò and wait when he hesitates. The pug covers the water and says “YOU KNOW THE TOLL.” Walk on as Pierre did. Bagnaskiz steps aside and Jack steps back. A bark cannot open the lane. Once it clears, walk the last stretch and use DRINK within 1.6 tiles of the bowl. Zampanò drinks and slides the bowl back into everyone's reach. The player sees it settle before YOU HAVE BEEN SUPERVILLAINED. Both endings earn *Resistance*, Supervillained +25 and `lawnHeld`. “THERE WAS A BOWL, AND ANY DOG COULD REACH IT.” | The original lawn and title. Pierre's walk in 7.3. | ADAPTATION. Both visits share the bowl, gang positions and demand. Offering a paw in 1.3 is optional. |
| 8.4 At Santina's gate, again | Carry the ball along `longWayRound`. Eat 27 of 34 Treats, with six hearts and only a bark against five strays and two cats. Two forks offer a shortcut past a stray or a safer detour. At the gate Zampanò recalls the walk if `vanguard` is set and boasts that the ladies thought he looked like an angel. Santina asks who heard them. PUSH the ball through the bars. “THANK YOU, ZAMPANO.” “I STAYED.” Her statistical joke follows `ranOff`. With `bulliesRouted`, Gomona and Menomale retreat and she admits she liked the quiet. “AND WHO TOLD YOU THEY SAID THAT?” He opens his mouth. Behind them Sbrimbrulòn walks up to the same bowl and drinks freely. The scene cuts without an answer (`ballReturned`, `courtesy84` = `unanswered`). | Zampanò's version of the ladies on the walls in Clari 47. | ADAPTATION. The long way home, bullies' retreat and last drink. The bowl stays at the rim after the lawn reloads, with no second interaction or reward. |

## Between scenes

The entry card gives the player a first task. A fresh chapter opens with its title and a single
line above that task. The park in 1.0 has its own page. Resuming midway, including after a
save migration, takes the player straight to the next scene's cue. The title, chapter list
and COUCH all follow the same story order.

When a walk ends, its instruction disappears. A pickup card still gets its full reading time
if collecting that item finishes the walk. When two cards open together, the first pickup
speaks first. Controls return after both cards. The Professor speaks after the chapter is saved.

| Chapter | Opening | Professor Bearder's closing observation |
|---|---|---|
| 1 | Eat the Treats before hunger wins. | Clari usually heard about decisions afterwards. |
| 2 | The Fourth Crusade. Dreaming, Zampanò takes Clari's place. | Villehardouin signed for the ships. Little knights like Clari had to pay. |
| 3 | Venice, summer 1202. | The Marshal says they owed 34,000 marks. Clari says 36,000. |
| 4 | Autumn 1202. Every horse is seasick. | Only the great men knew the plan, says Clari. |
| 5 | The same cross on his back and their towers. | Even our two chroniclers disagree about who was absolved. |
| 6 | Zara, winter 1202–03. | A prince promised two hundred thousand marks. You would have believed him too. |
| 7 | Constantinople, June 1203. | No harm, says Clari. Ask Niketas in his own doorway. |
| 8 | The dream is coming apart. | Clari swore he told the truth. I think he believed it. |

## Endings

The girl gets back to her family either way. What changes is whose words stopped Jack.
The call in 7.8, the line in the Wonders Book and the account under the desk in 8.2
must agree. Both paths return the bowl to the lane and the ball to Santina.

| What the street heard | Ending after the Professor's last aside |
|---|---|
| Zampanò called during a lull (*enforced*) | **THE KNIGHT** — Zampanò spoke when the street fell quiet. Tomorrow he can do it again. |
| Niketas intervened after silence or an unheard call (*silent*) | **THE WITNESS** — Niketas spoke. Under the desk, Zampanò gave him back his words. |

The game still uses *alpha* internally for the Witness. The ending also shows a line for Grace
and one for Standing, followed by the counts of Values and Marvels, Supervillained and Grace.

| Meter | Range | Ending note |
|---|---|---|
| Grace | 70–100 | He kept even the promises nobody checked. |
| Grace | 40–69 | He kept most. The rest needs a long explanation. |
| Grace | 0–39 | Everyone forgave him. He hasn't quite managed it. |
| Standing | 60–100 | The camp remembers him fondly. |
| Standing | 35–59 | The camp remembers him. More or less. |
| Standing | 0–34 | The Marshal remembers who spoke against him. |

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
