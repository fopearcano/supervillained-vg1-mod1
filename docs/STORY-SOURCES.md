# The story's sources, inventions and save migration

Appendix to [`STORY.md`](STORY.md). Every scene's `source` field in `godot/src/content/campaign/chapters/` gives
its references in short form; this page says which texts those references point to, how much of
each scene is history, and what happened to old saves.

## What was available

- **The brief** for the rewrite (Robert de Clari as the viewpoint; Villehardouin and Niketas
  Choniates as supplementary voices; the list of episodes to remove).
- **Alessandro Barbero's lecture on the Fourth Crusade** (an Italian transcript, `barbero - 4a
  crociata.txt` in the repository root, added after the first version of this rewrite; the text
  is in it twice, one copy after the other). It
  tells the crusade through the same three witnesses and is used for: the **period words** the
  dream's characters speak (below), the start of the fire of 1203 at the mosque (7.5) and
  Niketas's flight from the city (7.8). Barbero renders the chronicles in Italian; lines the game
  takes from those renderings are English versions of his Italian, marked "after Barbero" below,
  not quotations of an edition.
- **Not available:** the second transcript the brief names, `barbero - sogno nel medioevo(1).txt`
  (not in the repository, on `main` or on the build machine). Nothing in the game relies on it.
  The Professor's lines are original writing in a lecturer's voice, not quotations of any
  lecturer.
- **The chronicles**, read online in English translation (below). Page and chapter references in
  the game are to these editions only. Where a passage could not be checked, it is marked
  unverified here and the game treats the scene as adaptation.

## Editions consulted

| Text | Edition read | How the game cites it |
|---|---|---|
| Geoffroi de Villehardouin, *The Conquest of Constantinople* | Tr. Frank T. Marzials, *Memoirs of the Crusades* (Everyman's Library, J. M. Dent, 1908), as transcribed in the Internet Medieval Sourcebook: `sourcebooks.fordham.edu/basis/villehardouin.asp` | "VILLEHARDOUIN P. n" = page of the Dent edition as marked in that transcription. |
| Robert de Clari, *The Conquest of Constantinople* (excerpts) | D. C. Munro, *Translations and Reprints from the Original Sources of European History* III.1, in the Internet Medieval Sourcebook: `sourcebooks.fordham.edu/source/clari1.asp` (chapters XI–XIII, XVI–XVII, XXXIII, LVI, LIX, LXXII–LXXIII) | Roman chapter numbers, "(MUNRO)". |
| Robert de Clari, complete | "Robert of Clari's account of the Fourth Crusade", De Re Militari (`deremilitari.org/2014/01/robert-of-claris-account-of-the-fourth-crusade/`, and the older `deremilitari.org/RESOURCES/SOURCES/clari1–4.htm`). The page does not name its translator. | Arabic chapter numbers, "(DEREMILITARI)". |
| Niketas Choniates, the sack of 1204 | Munro, *Translations and Reprints* III.1, pp. 15–16, in the Internet Medieval Sourcebook: `sourcebooks.fordham.edu/source/choniates1.asp` | "CHONIATES, THE SACK (MUNRO PP. 15-16)". |
| Niketas Choniates, the destroyed statues | English excerpt at `myriobiblos.gr/afieromata/1204/choniates2_en.html` (cites "op. cit., pp. 647–51"; translator not named) | "CHONIATES, DESTROYED MONUMENTS (PARAS. n)". |

Clari chapters 49–60 and 82–90 of the De Re Militari text were not read closely; no scene
relies on them.

One piece of music is taken from a source, not a text: 4.1's beat game plays the plainchant
melody of the hymn *Veni Creator Spiritus*, mode 8, as transcribed at GregoBase (chant 2923,
`gregobase.selapa.net`, the Solesmes version; its sources: The Liber Usualis, Solesmes, 1961,
p. 885; the Graduale Romanum, 1961, p. 150*; the Liber antiphonarius, 1960, p. 500). The melody
only: no word of the hymn is shown or sung (`godot/src/systems/story/beat_score.gd`, `VENI_CREATOR`).

## How true is each part

Categories used below and in the `source` fields:

- **Attested** — the event or detail is in a consulted source.
- **Claim** — a chronicler's own figure or judgement, presented as his (Clari's numbers; Clari's
  "no mischief was done"; his "strict truth").
- **Kept disagreement** — two sources differ and the game shows both.
- **Lecture** — the Professor's framing: original lines, no quotations.
- **Adaptation** — invented for the game: every dream transformation, every Greenzone face,
  every task Zampanò performs, and all dialogue not listed under "Quotations".

### Kept disagreements (on purpose)

| Point | One source | The other |
|---|---|---|
| Still owed to Venice after the collections (3.2, 5.5) | Villehardouin: 34,000 marks (pp. 15–16) | Clari: 50,000, then 36,000 (XI–XII) |
| The fleet contract | Villehardouin: 85,000 marks (pp. 6–7) | Clari 6: 87,000 (not used in game text) |
| Whom the pope absolved after Zara (5.4) | Villehardouin: the pilgrims (pp. 26–27) | Clari 15: "all the pilgrims and all the Venetians" |
| The deaths of January 1204 (7.6) | Villehardouin: Alexios IV strangled, Isaac dies (pp. 55–56) | Clari 61–62: Mourtzouphlos has both strangled |
| The taking of the city (7.8) | Clari 80: "no mischief was done to poor or to rich" | Choniates: "No one was without a share in the grief" |
| Pierre's order as they ride at the emperor (7.3) | Barbero's rendering of Clari: "in God's name, at a walk" | Clari 47 (De Re Militari): "Ride ye forward in God's name, at full speed!" (the dream rides both, one call after the other) |

### Quotations in the game

Only these phrases are quoted (in `source` fields, cards or Professor lines); everything else
said by a historical person in the game is original dialogue.

| Phrase | Where it comes from | Used in |
|---|---|---|
| "knelt at the feet of the people, weeping many tears" | Villehardouin p. 8 | 3.3 source |
| "a great cotton hat" | Villehardouin p. 17 | 3.4 source (card: "sewn on his great cotton hat") |
| "on the part of the Pope of Rome" | Villehardouin p. 21 (the abbot of Vaux) | 5.1 source |
| "more than forty people told him" | Villehardouin pp. 41–43 | 7.2 source and the marshal's line |
| "Thus was there division between the Greeks and the Franks" | Villehardouin pp. 51–52 | 7.5 source |
| "No one in the army knew this plan, except the leaders" | Clari XIII (Munro) | 3.4 source and card |
| "none save the men of highest estate" | Clari 13 (De Re Militari) | paraphrased by the Professor, level 4 |
| "whereby all the pilgrims and all the Venetians were absolved" | Clari 15 | 5.4 source |
| "Bah! What have we to do in Constantinople?" | Clari 31–33 (Pierre d'Amiens's camp at Corfu) | 6.3 |
| "a good work of great merit" | Clari 39 (the bishops) | 6.3 source |
| "copper pots and with pestles" | Clari 45 | 7.3 source |
| "turn back one step" | Clari 47 | 7.3 source |
| "nor was there a horse that was not covered with emblazoned trappings" | Clari 47–48 | 7.3 source (every horse of the charge in its housings) |
| "at the tails of the horses" | Clari 47–48 (the serjeants of foot) | 7.3 source |
| "so well ranged and close pressed that there was none so rash as to dare ride before another" | Clari 47–48 | 7.3 source (riding level with Pierre) |
| "Ride ye forward in God's name, at full speed!" | Clari 47 | 7.3 source; Pierre's call AT FULL SPEED |
| "the sea, which is never quiet" | Clari 74 (the Bishop of Soissons' ship falling foul of a tower) | 7.7 source; the flying bridge (7.7) |
| "with feet and hands" | Clari 74 (Andrew of Dureboise going in) | 7.7 source |
| "the other knight came in after the first, and after him came in folk a plenty" | Clari 74 | 7.7 source; the bridge's lines |
| "Go thither! Come hither!" | Clari 74 (Mourtzouphlos on his hillock) | 7.7 source; the emperor's shout in the bridge game |
| "his own transport to carry his horses" | Clari 13 | 3.1 source |
| "it seemed as if our warriors were angels" | Clari 47 (the ladies at the palace windows) | 7.3 (paraphrased: the ladies at the windows); Zampanò's version in 8.4 |
| "portrayed and written" | Clari 92 (the pillars) | 7.4 source |
| "no mischief was done to poor or to rich" | Clari 80 | 7.8 card and source; the Professor, level 7 |
| "No one was without a share in the grief" | Choniates (Munro pp. 15–16) | 7.8 card; the Professor, level 7 |
| "Robert of Clari, knight"; "the strict truth" | Clari 120 | 2.3 and 8.2 sources; the Professor, level 8 |

The Doge's rebuke of Alexios IV (Clari LIX, "wretched boy, we have raised you from the mire") is
paraphrased in 7.5, not quoted.

### Period words (after Barbero)

Words and turns of phrase the witnesses use, as Barbero explains or renders them in his lecture.
They are coloured amber in the dialogue box (`OLD_WORDS` in `godot/src/story/names.gd`; a test checks
that each is spoken in the dream).

| Word | What Barbero says | Who says it in the game |
|---|---|---|
| THE HOLY VOYAGE, THE GENERAL PASSAGE | "Crusade" is a modern word; they said *il santo viaggio* or *il passaggio generale* | Fulk (2.2); Aleaume (2.3) |
| CRUCESIGNATI | The Latin sources' *crucesignati*, "signed with the cross": a cross sewn on the clothes when you vow to go | The clerk at the list (2.2) |
| PILGRIMS | What the witnesses called themselves | Aleaume (2.3) and throughout |
| MESSIRE | *Messer* Pierre d'Amiens, as Clari names his lord | Zampanò (2.3) |
| DROMONS, UISSIERS | Clari's technical names for the ships at Venice: "the rich ships, the great dromons and the *uissiers* to carry the horses, and the galleys" | Pierre (3.1); the transports' marvel text; Watson (4.2) |
| A WEIGHT OF SILVER | The mark was not a coin but a weight of silver (about a quarter of a kilo) | The marshal (3.2) |
| OUR COMPANY | The Doge's offer, after Villehardouin: "as long as our company lasts", conquests and booty shared half and half | The marshal (3.2) |
| IN THRALL TO THE TURKS, OUTREMER | The envoys' plea at Saint Mark's, after Villehardouin: Jerusalem "in servaggio dei Turchi", "the Holy Land of Oltremare" | The marshal; the weeping in 3.3 |
| THE LOMBARD | Boniface of Montferrat, "a Lombard, as they would have said" | The cook (6.2) |
| LI RIKE HOMME, LI POVRE CHEVALIER | Clari's two worlds in his northern French: the rich men, and "we", the poor knights | The glossary (KNIGHT). No scene speaks them since SV-Bowl prompts 07 and 11 (the TS's Aleaume in 6.1 and Zampanò at the pile in 7.9: both lines cut by the kit; at the pile the card GOLD FOR THE RICH. COARSE SILVER FOR POOR KNIGHTS. and the remembered GOLD, THEN SILVER, THEN ME carry it) |
| IN GOD'S NAME (AT A WALK) | Pierre d'Amiens to his men, in Barbero's rendering of Clari: "ride, in God's name, at a walk" (the De Re Militari translation of Clari 47 has "at full speed": a kept disagreement, above) | Pierre (7.3) |
| THOSE OF THE WEST, LATINS, BARBARIANS | Niketas's names for the crusaders; they shave, so they look young | Niketas (7.1) |
| ROMANS | What the Byzantines call themselves | Niketas (7.1) |
| THE YEAR 6711 | Niketas dates the arrival "the beginning of July 6711", counting from the creation of the world | Niketas (7.1) |
| ON THE SAINTS | Before the last assault they made everyone swear "on the saints" | The bishop (7.7) |
| MERVEILLE | Clari's word, coming back again and again in his pages on the city | Zampanò, looking (7.8) |

Lines taken from Barbero's renderings: the Doge's "for a year and a half no merchant of mine has
traded" (3.4, after Clari); "Lord God, keep them today, and all their company" (7.3, the camp
watching Pierre, after Clari); the axe-bearing barbarians, Danes and English (7.2, Niketas's name
for the Varangian guard); "these things the armies of the West did to a Christian people" (7.8,
after Niketas).

### Told by Barbero, not checked in an edition

- Niketas's flight from the city (7.8), from Niketas's account as Barbero tells it: his palace
  burned in 1203, so he shelters with friends in a house with a dark entrance; a Venetian friend
  keeps the looters away and leads them out; the girls smear mud on their faces and walk in the
  middle; a crusader drags a girl into a house; other crusaders who speak a little Greek help;
  Niketas reminds the man of the oath to leave women alone and he lets her go. The game keeps
  that shape; Zampanò's call and Jack's part are invented.
- The start of the fire of 1203 (7.5): crusaders set out to burn the mosque of the city's Muslim
  quarter, the Greeks come to defend their Muslim neighbours, and in the fight the fire starts
  that burns the Forum of Constantine and part of the Hippodrome.

### 1.2, the knight's lessons (after Barbero)

1.2 ("What a knight is made of") teaches five knightly values under the Professor's desk. The
Professor's lines are original writing, paraphrasing episodes Barbero tells in the repository
transcript (`barbero - 4a crociata.txt`, an automatic Italian transcript; positions are
percentages of its first copy). Nothing is quoted, no page is given, and the Professor is never
Barbero. The judgements Barbero relays belong to the chroniclers he reads.

| Lesson (Wonders Book) | Episode, as Barbero tells it | Transcript | Whose judgement |
|---|---|---|---|
| COURAGE: GO ON, EVEN TREMBLING | Before Constantinople nobody was so brave that his flesh did not tremble; when the emperor's army turned back, nobody was so brave that he was not glad of it. | ~63%, ~77% | Villehardouin's |
| A GREAT HEART: SIZE DOES NOT COUNT | The old blind Doge, who could have stayed at home, took the cross and at the assault had himself put ashore first with Saint Mark's banner. | ~50%, ~70% | Villehardouin's ("a great heart"); Niketas thought otherwise |
| WISDOM: ASK IF IT IS PRUDENT | The count of Flanders' counsellors ask whether it is prudent to go and meet the emperor. Barbero does not say which choice was wise; the game's lesson (ask first, take counsel) is its own. | ~73–75% | the counsellors' |
| SELF-RESPECT: A POOR KNIGHT IS STILL A KNIGHT | Clari is a poor knight, one of the vassals, not of *li rike homme*; he still tells the story himself. | ~41% | Clari's own division of the world |
| HONOUR: DO NOT TURN BACK | Appeals to honour and to wiping away shame had real force; the others call the count's turning back shameful and he comes back "for shame"; and the knights' vanity (they thought they were very handsome). | ~33%, ~72–76% | Barbero's comment; Clari's vanity |

Self-respect, and the owner's "love for yourself", are **the game's reading**: no Barbero source
found teaches self-love; the poor knight's dignity and honour as a sense of one's own worth are
the honest mappings. The lessons teach the ideal without claiming that real knights lived it
(Barbero keeps showing the gap: pay, plunder, the sack after the oath). The Roland and Oliver
contrast and any "code of chivalry" list are not used: neither is in the transcript.

### Invented

- Niketas visiting with the crusaders, his courtyard, the lamp and the purple cushion.
- Level 1's reality (the owner's design): Santina the nihilist nerd, Gomona and Menomale, the
  stolen ball and "SORRY! I CAN'T STOP IT!!" (1.4), the dog bed (1.5), and the bullies' return in
  8.4.
- The dream's hold at the end of 7.9 (the owner's rule: Supervillained 90 to leave the dream).
- The treats on every stage and his digestion in the story's walks, the bullies in costume who
  come for the treats in the dream (Jack, Watson, Bagnaskiz in the Emperor's face), and the
  knight's kit hidden on the twelve dream errands' stages (the owner's design; `docs/STORY.md`,
  Systems). No source: the kit's pieces (pennon, spurs, surcoat, lance, war saddle, mail coif,
  mail mittens, bridle, whetstone, seal, horseshoe, horn) are ordinary gear of a knight of the
  time, chosen for the dream, not things any chronicle puts in those places.

### Scene-by-scene status

| Scene | Attested core | Adaptation |
|---|---|---|
| 1.0–1.5 | — (reality; the lecture plants names and the knight's lessons, 1.2: see above) | All. |
| 2.1 | The leaders' secret objective, Egypt (Villehardouin p. 8; Clari XIII) | Jerusalem's gate, the helmet, the columns that step aside. |
| 2.2 | Fulk's preaching; Écri; the counts take the cross; six envoys (Villehardouin pp. 1–4) | The vow in the lulls, and the three places it is heard at; the clerk's list; the alms on the tournament field (errand); Bagnaskiz's toll in the errand (ADAPTATION; no source). |
| 2.3 | Pierre d'Amiens is Clari's lord; Aleaume his brother, a clerk (Clari 75–76, 120) | The borrowed armour, the road, the charge; bread and water from the farms (errand). |
| 3.1 | Too few came (Clari XI, a claim in its numbers); horse transports (Clari 13); other ports (Villehardouin pp. 13–16) | The side door; the bell; the way through the campi to the quay; the Wonders Book. |
| 3.2 | The treaty terms and sums (Villehardouin pp. 6–7, 15–16; Clari XI–XII); the pilgrims lodged on the island of Saint Nicholas (Villehardouin pp. 13–14) | The collecting bowl round; the market on the island; the fares across the camp on Saint Nicholas (errand); Bagnaskiz's toll in the errand (ADAPTATION; no source). |
| 3.3 | The envoys ask the people in the church of Saint Mark (Villehardouin p. 7) and weep before them, 1201 (pp. 7–8) | Playing it as a recollection; the chant, the crowd's noise and the spreading tears. |
| 3.4 | The island, the food threat, Zara, secrecy (Clari 10–13 / XI–XIII); on a Sunday the Doge speaks to the people in Saint Mark's from the reading-desk and takes the cross (Villehardouin pp. 16–17) | The bread seller; the eavesdropping; the market on the island; the food at the landing (errand); where the ambo stands in the church (conjecture). |
| 4.1 | *Veni Creator* from the ships' castles (Clari 13); sailing October 1202 (Villehardouin p. 19); the hymn's plainchant melody, mode 8 (Liber Usualis, 1961, p. 885; transcribed at GregoBase, chant 2923): melody only, no text quoted | The beat game; the melody measured to the beat game's beats, lines 1, 2 and 4 of the first strophe (ADAPTATION); Watson; the stores carried to the galleys (errand). |
| 4.2 | Horse transports exist (Clari 10, 13) | The whole task. |
| 4.3 | Zara and the arrival on the eve of Saint Martin (Villehardouin pp. 16, 19–20; Clari 13–14) | The rumours; the squall and the stores from deck to deck (errand); Watson's dirty trick in the errand (ADAPTATION; no source); the rowing's horn and drum (ADAPTATION; no source). |
| 5.1 | The abbot's prohibition; the divided host (Villehardouin pp. 20–21); Zara's papal letter (Clari 14) | Carrying the messages; the choice. |
| 5.2 | Siege, surrender, division of the city (Villehardouin pp. 21–22) | The ladder, the bolt of cloth; the spent quarrels below the wall (errand); Bagnaskiz's toll in the errand (ADAPTATION; no source). |
| 5.3 | The fray between Venetians and pilgrims (Villehardouin p. 22; Clari 15) | The three speeches; the choice; the crosses torn off in the night (errand). |
| 5.4 | Envoys to Rome; the absolution (Villehardouin pp. 26–27; Clari 15) | The writing table (LetterGame): which words own or excuse what was done and what the letter is worth; the envoy's lines on how the barons took it. |
| 5.5 | Wintering at Zara; no money for Egypt (Clari 13, 16 / XVI) | The sail, the board. |
| 6.1 | Desertions; a ship to Syria (Villehardouin pp. 25–26); hardship (Clari XVI) | Rations, dice, the shared loaf; the stores and firewood of the winter camp (errand); Bagnaskiz's toll in the errand (ADAPTATION; no source). |
| 6.2 | The young Alexios's offer; only twelve swear (Villehardouin pp. 23–25); Boniface knew him (Clari XVII) | The trail of talk; the garbled pieces and the slips. |
| 6.3 | Corfu; Pierre's camp wants to stay; the chiefs kneel; Michaelmas; Pentecost sailing (Villehardouin pp. 27–30; Clari 31–33, 39) | Zampanò's advice; Pierre's six men, their words and their turning back; the ships' stores before Pentecost (errand); Watson's dirty trick in the errand (ADAPTATION; no source). |
| 7.1 | The city watching; the prince shown and not recognised (Clari 40–41; Villehardouin pp. 35–36) | Niketas on the walls; the walk along the quay, the four men on it and their words; the rowing. |
| 7.2 | 17 July 1203; the Doge and the standard (Villehardouin pp. 41–45); Arras-sized fire (Clari 46) | Following the banner under the towers' bolts; carrying word by the tents, the straight road on fire. |
| 7.3 | The battalions ride out, every horse in its housings; Flanders turns back and sends messengers; Pierre and Saint-Pol go on; pots and pestles; the ladies; Flanders, shamed, overtakes them; the great canal (Clari 45–48); Alexios III comes out, then returns to the city (Villehardouin pp. 43–44) | Zampanò in the saddle; the ride level with Pierre at his calls (the nerve gauge); the two waters the line bends round; the pull of the herd; Jack as an envoy and his taunt; the emperor's words; Santina's face and the red ball. |
| 7.4 | Alexios III flees; Isaac restored; Alexios IV crowned 1 August 1203 (Villehardouin pp. 45–48); the Lion's Mouth palace (Clari 80); the pillars (Clari 92); the Hercules (Choniates) | The visit; the courtyard and lamp; the bread seller. |
| 7.5 | Unpaid sums; the Doge's rebuke (Clari LVI, LIX); riot and two-day fire (Villehardouin pp. 48–53); the mosque (Barbero) | The chests; the woman led home; the streets the fire closes on their way. |
| 7.6 | The defiance at Blachernae; fire-ships; Mourtzouphlos's coup (Villehardouin pp. 53–56; Clari 61–62) | The walking rule; Bagnaskiz's crown. |
| 7.7 | The oath on booty, women and clergy (Clari 68); the failed Friday, absolution (Clari 70–73); the Bishop of Soissons' ship at the tower, Andrew of Dureboise, Mourtzouphlos's scarlet tents (Clari 70) and Mourtzouphlos on his hillock (Clari 74); the breach and the foot (Clari 75–79); 12 April 1204 (Villehardouin pp. 59–63) | Zampanò at the flying bridge's ropes (BridgeGame: the sea's swing, the axe-man, the hold); Bagnaskiz's words as the emperor; the tug; the voice or the rattle. |
| 7.8 | Clari 80; Choniates's sack; Niketas's flight and the girl let go (Barbero, after Niketas) | Zampanò's call; Jack; what lies in the streets, the stall with nobody at it. |
| 7.9 | Treasure under guard, coarse silver for poor knights (Clari 81, 105); Aleaume's share (Clari 98); a knight hanged for keeping things back (Villehardouin pp. 65–66); statues melted (Choniates) | The lamp; the walk; the pile scene; the burned quarter and its looters (errand); the sacks running for the ships, the posts where they are declared, Watson among the runners and Bagnaskiz's wave from a ship (ADAPTATION; the oath, Clari 68, and the things kept back, Villehardouin pp. 65–66, played as a chase); Bagnaskiz's toll in the errand, crowned (ADAPTATION; no source); the treasures in the ashes (an enamel of the Archangel Michael, a paten, a reliquary of the Cross, samite) and the bronze horses and Tetrarchs by the pile, claimed for Venice (ADAPTATION; the Professor's line on where they are now is present-day fact, not a quotation). |
| 8.1–8.4 | Clari's "strict truth" (8.2) | All (the scraps of the dream, 8.1, and the long way round, 8.4, are errands). |

## The glossary

The title's GLOSSARY (`godot/src/ui/screens/glossary_entries.gd`) has pages from two sources besides the
game's own word (*supervillained*):

- **THE CRUSADE** (crusader, knight, journey/pilgrimage), after Barbero's lecture (the transcript
  above). Paraphrased, never quoted: "crusade" is a modern word, they said the holy voyage or the
  general passage; the *crucesignati* had a cross sewn on their clothes when they vowed to go, so
  that all could see it; the Pope promised the pardon of all confessed sins to those who served
  God a year, "a concrete thing, worth risking your skin"; in their system of values it was not
  absurd to die for Jerusalem; the witnesses called themselves pilgrims, because it was a
  pilgrimage; to the peasants a knight is a lord, but Clari divides the world into *li rike
  homme* and the poor knights; honour and shame; the count of Flanders asks the honour of the
  front rank, "to show who you are and win glory"; turning back is shameful; the rich men took
  the best houses and the precious booty, the common people got the silver; a knight paid his
  passage; Robert came home to Picardy with relics that he gave to his parish. The circled
  VALUES on each page are the game's summary of these, marked "after A. Barbero".
- **BULLYING** (37 entries: key words, roles, dynamics, power, what to do), from the owner's
  *Glossario — Io dico no al bullismo* (an Italian and English table of 37 entries drawn from
  Alberto Pellai and Barbara Tamborini, *Io dico no al bullismo*, Mondadori, 2021). The game uses
  the file's English, shortened to fit the card; the "in the book" story of each key word is the
  file's own. Not checked against the book itself.

## Save migration

Saves are versioned (`CampaignState.version`, `godot/src/systems/campaign/model.gd`). Version 1 is the
earlier anthology dream (43 scenes); version 2 is this story (37) with the old Level 1; version 3
is this story with Level 1 rewritten by the owner. A save is migrated the first time the game
reads it (`godot/src/core/state/campaign_save.gd`, unit-tested in `godot/tests/unit/test_campaign.gd`).

**Version 2 → 3** (`migrate_v2`):

- **Renamed:** the meters Commozione and Supervillain become Sentiment and Supervillained (same
  values); the item MERAVIGLIA, THE BOOK OF MARVELS becomes THE WONDERS BOOK. If the dream is not
  over (7.9 not done), Supervillained above 99 is brought back to 99 (it is full only after the
  dream).
- **Played again:** 1.2, 1.4 and 1.5, rewritten (`replay_level1`): their completions go, with what
  only they gave: the lecture scraps (now the knight's lessons), the flag `santinaBall`, their
  remembered lines and the `cross` ability (the rag cross is gone; the dream dresses him itself),
  and the item THE RAG CROSS the old 8.2 gave back. Everything else is kept, the dream scenes
  included, and the story does not play a finished scene again: after the three, CONTINUE goes on
  to the first scene not yet played (`next_unfinished`, `godot/src/systems/campaign/progression.gd`).
- **Nothing is lost:** the untouched version-2 save is copied once to the storage item
  `story-v2-backup` (`user://storage/story-v2-backup.json`; the TypeScript game's `supervillained:story-v2-backup`).
- **Told once:** if one of the three scenes had been played, CONTINUE first shows LEVEL 1 HAS BEEN
  REWRITTEN.

**Version 1 → 2** (`migrate_v1`; a version-1 save then goes through `replay_level1` too, so of
Level 1 only the walk, 1.0, and the bowl, 1.3, stay played, and the card THE DREAM HAS BEEN
REWRITTEN says so):

- **Kept:** the scenes whose meaning did not change — 1.0 (the Green Zone walk), 1.2, 1.3, 1.4 —
  with their flags (`pawOffered`, `longWay`, `santinaBall`), their lecture scraps and remembered
  lines; coins, play time and the last-saved date. A save from before the walk became 1.0 that had
  reached 1.1 counts 1.0 as walked.
- **Played again:** 1.1 and 1.5 (rewritten) and every dream scene. Meters start fresh (with the
  kept 1.3 choice's own −3 Supervillained if he offered the paw); the book, values, items and
  marvels are emptied; the armour is earned again in 2.3; the ending
  flag is cleared.
- **Nothing is lost:** the untouched version-1 save is copied once to the storage item
  `story-v1-backup` (the TypeScript game's `supervillained:story-v1-backup`) before the migrated save replaces it.
- **Told once:** when any played scene is being replayed, CONTINUE (or the story menu) first shows
  THE DREAM HAS BEEN REWRITTEN, saying what was kept; the notice is then cleared and saved.
- COUCH, the story menu and replays read the migrated save like any other; replays still play on a
  copy and save nothing.
- **A save this game cannot read** (written by a newer version, or with no or a garbled version)
  is not migrated: the game starts a fresh story, but the save is first copied once, untouched, to
  `story-unknown-backup` (the TypeScript game's `supervillained:story-unknown-backup`; never overwritten by a
  later one), so a newer build can still recover it.
