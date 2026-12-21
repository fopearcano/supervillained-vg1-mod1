# FINAL-VOICE (untracked, prompt 09): proposed overrides for the editable dialogue of 7.7-7.9, 8.1-8.4 and FRAMING.md

Written 2026-12-20 by prompt 09 (Sonnet 5.5 High) for prompts 10 to 13. **Notes only: no later game file was edited.** Each entry is a line-ID or frame-specific
override of the scene sheet's draft (`SV-Bowl/Scenes/07.md`, `08.md`, `FRAMING.md`): where an entry is absent, the sheet's draft stands (or the row is KEEP/CUT).
Read against the earlier scenes as they now play (01 to 09: `REVISION-LOG.md`). The line test of `VOICE.md` applies: a replacement only where it improves voice,
clarity or timing; where the sheet flattened a better line of the game, the original phrase comes back and the explanation around it stays cut.
Nothing here is observed by a person: every "reads better" is the editor's reading, PENDING a human playback.

## Locked, by reference (do not touch, do not restate in a draft)
| What | Where it lives | Rule |
|---|---|---|
| The approved 1.5 thought | `ch1.gd` (the `S.say("zampano", ...)` after the Professor's Venice aside, before the hem becomes a sail); BOWL.md "One sentence, once" | once, exact wording, not at HOME (8.x), not in the credits, no second rendering |
| The two lawn demands | 1.3: the popup over the pug at the rim (`ch1.gd`, `ctx.say("YOU KNOW THE TOLL." ...)`); 8.3·02 | the same four words on both visits. 8.3·02's PLAY ("YOU KNOW THE TOLL.") is identical to 1.3's: **no override**. The live script's longer 8.3 form (SIGNOR VILLANO. THE PAW. ...) goes |
| The two bowl memories | 1.3: THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.; 8.3·11: THERE WAS A BOWL, AND ANY DOG COULD REACH IT. | two memories, two keys, never merged, never shown together; 8.4 has no bowl memory |
| The silence at Santina's gate | 8.4·20 (AND WHO TOLD YOU THEY SAID THAT?), then 8.4·21's drink and 8.4·22's CUT. | Zampanò opens his mouth and no reply is written; no narration over the sip (the fallback ANOTHER DOG DRINKS. SANTINA WAITS. only where the sip cannot be read); `courtesy84` stays `unanswered` |
| The pairs | VOICE.md: 1.3/8.3, 1.4/8.4, 1.2/7.3/8.3 (AT A WALK), 2.2/7.7/7.8, 3.2/3.3, 6.1/7.7, 7.8/8.2 | read each pair across the override below |

## 7.7 The hole in the wall (10)
| Line | Sheet's draft | Override | Why |
|---|---|---|---|
| 7.7·01 bishop | DECLARE EVERYTHING YOU TAKE. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS. | BRING IN EVERYTHING YOU TAKE, AND DECLARE IT. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS. | 7.9 says WE SWORE TO BRING EVERYTHING IN (7.9·01, 7.9·06, 7.9·18's sworn pile) and 7.8 quotes NO HAND ON A WOMAN! YOU SWORE!; the oath must contain the words they later break, both of them, once |
| 7.7·04 card | FRIDAY FAILS / "WOOF! WOOF!" FROM THE WALLS. ON SUNDAY THE BISHOPS ABSOLVE THEM. | FRIDAY FAILS / "WOOF! WOOF!" FROM THE WALLS. HE HAS HEARD THAT BEFORE. SUNDAY: THE BISHOPS ABSOLVE THEM. | the original's HE HAS HEARD THAT BEFORE is the lawn's laugh (1.3: Jack laughs) coming back from the walls; the draft kept the bark and dropped the only line that says whose laugh it is |
| 7.7·07 emperor | YOU, LITTLE DOG, AT THE ROPES. SIT. | GO THITHER! COME HITHER! YOU, LITTLE DOG, AT THE ROPES: SIT. | the chronicle's order of the sources (Clari 74) is the emperor's whole manner on the hillock; the dog-command joke lands harder on top of it. Keep the source line's order, never reword it |
| 7.7·13, 7.7·14, 7.7·16, 7.7·11, 7.7·12 | as drafted / KEEP | no change | BROTHER first teases (6.1: BROTHER, AT ABOUT MIDNIGHT) and here, after the bread, helps in the act; ONLY THE RATTLE OF MAIL is the fair other half of FOLLOW MY VOICE |

## 7.8 Whose street was it? (10: the scene that decides the ending)
| Line | Sheet's draft | Override | Why |
|---|---|---|---|
| 7.8·02 card | TURN THE PAGE / NIKETAS. THE GREAT ALTAR BROKEN UP. NO ONE WITHOUT A SHARE IN THE GRIEF. | TURN THE PAGE / NIKETAS WRITES: THE GREAT ALTAR BROKEN UP. NO ONE WITHOUT A SHARE IN THE GRIEF. | parallel with 7.8·01's CLARI WRITES, so the page turn is between two writers |
| 7.8·05 jack | I WAS ONLY... CARRYING HER. FOR SAFETY. | ALL RIGHT! ALL RIGHT! I WAS ONLY... CARRYING HER. FOR SAFETY. | Jack's signature (the looters' rout lines, the dream's hold, 7.9's runners) and the audience he plays to: the draft cut the only part that is the rhythm of Jack |
| 7.8 stage (no text) | the family stood by `greek` actors | stage `householdWoman` (met in 7.4 in the courtyard, led home in 7.5) among Niketas's family at the departing group, with the lamp (a held label or the existing lamp prop); no new line | prompt 09 made the family recognisable on the second pass; this is the third. No explanation in 7.8·03: the player sees her |
| 7.8·03, 7.8·04, 7.8·06, 7.8·07, 7.8·08 | as drafted | no change | 7.8·07 (ZAMPANO HEARD EVERY WORD NIKETAS SAID.) never says he made no attempt: right on a branch that may include a drowned one. WHO MADE THEM LISTEN (7.8·08) is the line 8.2·03 asks back. Keep both |

## 7.9 The common pile (11: the last toll)
| Line | Sheet's draft | Override | Why |
|---|---|---|---|
| 7.9·02 confusione | ANOTHER HOUSE, THEN. NOT BY US. | IT WILL END UP IN SOMEBODY ELSE'S HOUSE. NOT BY US. (the original, with BUT cut) | prompt 09 burned the lamp's own house in 7.5 (the woman: THE HOUSE AND FIG TREE ARE GONE.): SOMEBODY ELSE'S HOUSE is now pointed; the draft lost it and left NOT BY US without its subject |
| 7.9·08 emperor (scripted opening taunt) | EVEN NOW, SIGNOR VILLANO. | as the sheet, **and the full demand is reserved for a live toll** | the scripted line is only the crowned pug's presence before the pursuit; the full demand (SIGNOR VILLANO. YOU KNOW THE TOLL., the shared `Errand.TOLL_LINES`) is heard only if a toll actually starts, so that it lands once and is never back to back with a scripted copy. Tell 11 to check the gap between the opening taunt and a live demand on the narrowest walk, and not to add the demand to the opening |
| 7.9·14 venetian | THE FOUR BRONZE HORSES GO TO VENICE. | THE FOUR BRONZE HORSES GO TO VENICE, ON OUR SHIPS. | the horses sailed in 4.2 (seasick, on the ships Venice built, 3.1's empty berths); ON OUR SHIPS is the callback and costs three words |
| 7.9·16 zampano | CUT | (TOO BIG FOR A SACK.) | VOICE: keep Zampanò's literal conclusions; the one thing he says in the Venetian exchange; THEY NEED A SHIP. THEY HAVE ONE. can stay cut (the Venetian has just said ON OUR SHIPS) |
| 7.9·18 confusione | A CLERK GOT A KNIGHT'S SHARE. I DID NOT ARGUE. | A CLERK GOT A KNIGHT'S SHARE. SAINT-POL SAID SO. I DID NOT ARGUE. | 7.9·03's hanging is the reason not to argue: the callback is the joke, and it leaves I DID NOT ARGUE a subject |
| 7.9·20 zampano (CUT) | cut | note only: the cut retires the period words LI RIKE HOMME and LI POVRE CHEVALIER (`test_campaign.gd`'s `UNSPOKEN_ON_PURPOSE`, as 07 did for THE LOMBARD); decide with the owner whether the glossary holds them | the remembered line (GOLD, THEN SILVER, THEN ME) carries the meaning without them |
| 7.9·03, 7.9·04, 7.9·11, 7.9·12, 7.9·13, 7.9·15, 7.9·17, 7.9·19 | as drafted | no change | |

## 8.1 Falling to pieces (12)
No change. 8.1·04 (HE CAN ONLY KEEP WHAT HE CAN TELL.) keeps the original's ONLY WHAT HE CAN TELL, which 8.2 pays off; 8.1·06 is fine.

## 8.2 What he can tell (12: after any oath, any lamp, any drawing)
| Line | Sheet's draft | Override | Why |
|---|---|---|---|
| 8.2·06 confusione | YOU BARK IN YOUR SLEEP. | I HEARD YOU. YOU BARK IN YOUR SLEEP. | the whole story asks whose voice was heard; the original's I HEARD YOU credits the heard call on its own branch (7.8) and answers 8.4's WHO HEARD THEM?; the draft dropped the verb |
| 8.2·10 zampano (lamp kept) | I KEPT THE LAMP. IT WAS NEVER MINE. | I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE. | the project rule: nothing physical comes back from the dream; IT IS NOT HERE is the only line that says so on the kept branch |
| 8.2·02, 8.2·03, 8.2·05, 8.2·08, 8.2·11, 8.2·13 | as drafted | no change | 8.2·08's HIS WORDS is the Niketas branch's credit, 8.2·11 asks WHOSE HOUSE IS IT IN NOW? after the house of 7.5 |

## 8.3 The vanguard of the lawn (12)
| Line | Sheet's draft | Override | Why |
|---|---|---|---|
| 8.3 objective (8.3·05) | NO ARMOUR. WALK TO THE BOWL. KEEP PACE. | NO ARMOUR. AT A WALK, TO THE BOWL. | VOICE: 1.2, 7.3 and 8.3 use the same phrase AT A WALK (1.2's lesson, 7.3's HUD label and Pierre's calls); the draft objective loses it. Keep the pace display as 7.3's |
| 8.3·08 watson (CUT) | cut | optional: MAN. HE STEPPED ASIDE. kept as a popup (not a modal line) over Watson one beat after the pug has moved | Watson mutters MAN after something moves; it is the only voice that says out loud that the lane yielded, and Bagnaskiz's own retreat stays silent. 12 decides (the sheet says let the retreat be silent: the pug's, not a bystander's) |
| 8.3·02, 8.3·10, 8.3·11, 8.3 second objective (DRINK. LEAVE THE BOWL FOR THE NEXT DOG.) | as drafted | no change | |

## 8.4 At Santina's gate, again (12)
| Line | Sheet's draft | Override | Why |
|---|---|---|---|
| 8.4·10 zampano (`vanguard` branch only) | WE WENT ON. AT A WALK. | THEY WERE SHOUTING. WE WENT ON. AT A WALK. | Santina's WHO HEARD THEM? needs the shouters before it; 7.3's own recap of the shouting is cut and does not reach this branch. Stays conditional on `vanguard` |
| 8.4·11 zampano | THE LADIES ON THE WALLS THOUGHT I LOOKED LIKE AN ANGEL. | AND THE LADIES ON THE WALLS... THEY THOUGHT I LOOKED LIKE AN ANGEL. (the original) | 7.3 gives the boast as THE LADIES ON THE WALLS THOUGHT WE LOOKED LIKE ANGELS. ESPECIALLY ONE OF US.; the original's hesitation and the move from WE to I is the inflation VOICE asks for (small, proud, slightly inflated), and the pause is what makes WHO HEARD THEM? dry |
| 8.4·15, 8.4·16, 8.4·17, 8.4·18, 8.4·19, 8.4·20, 8.4·21, 8.4·22 | as drafted | no change | I STAYED. is the gate line; the ranOff reply and the bulliesRouted reply stay conditional; the last question stays unanswered |

## FRAMING.md
| Frame | Draft | Override | Why |
|---|---|---|---|
| Level 7 entry cue | CONSTANTINOPLE, JUNE 1203. THE CITY LOOKS BACK. | CONSTANTINOPLE, JUNE 1203. | 7.1 now shows the city looking back (the roofs' card and Niketas's FAIR THAT HAS LOST ITS WAY); the entry cue forecasts the turn in the view before it happens: PLAYBOOK, cut a duplicate forecast. Date and place only |
| Level 7 Bearder after play | NO HARM, SAYS CLARI. ASK NIKETAS IN HIS OWN DOORWAY. | as drafted | 7.4 stands Niketas in his gateway, and the door is the same threshold in 7.4 and 7.5; the frame pays that off. No change |
| The two ending frames, the meter table, the other levels' cues and Bearder lines | as drafted | no change | the 3.2 figures stay distinct in level 3's line; the Witness frame's HIS WORDS matches 8.2·08 |

## Open for 10-13 (not decisions)
- 7.9's toll (11): the shared `Errand.TOLL_LINES` is still every errand's; 09 leaves it. The scripted opening taunt and the live demand must not both say SIGNOR VILLANO within seconds on the narrowest view (a `check_spot` of the gap, not a longer wait).
- 8.4 has no bowl (12); the shared entry cards (`happens`) of 7.4-7.6 stay the TS's (13): 7.4's still says ... WALK THE CITY WITH WATSON AND LOOK AT EVERYTHING: A PALACE, A BRONZE GIANT, A COLUMN NOBODY CAN READ, A COURTYARD WITH A LAMP IN IT. REMEMBER THE STREET. HE WILL NEED IT.; 7.5's previews the fire and the woman; 7.6's the whole walk and the dream running short of faces.
