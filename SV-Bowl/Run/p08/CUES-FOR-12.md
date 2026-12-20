# 7.3's rehearsal of 8.3: framing and movement cues (recorded by prompt 08, for prompt 12)

Measured, not observed by a person (every readability claim is PENDING). From `test_pierre.gd` (`SV_CUES=1 npm test -- test_pierre`, log `cues-73.log`),
the autopilot riding level with Pierre, knight state, seed 1, at 60 steps a second. `ch7.gd`: `YIELD_AT` 1.0 s, `YIELD_HOLD` 1.0 s, `yield_line`.

## What 7.3 does now at the halt
| t (s since Pierre called HALT) | what moves | what the player sees |
|---|---|---|
| 0 | Pierre stops on the hillock (10.5, 15.6); Zampano level with him at (12.1, 16.2), 1.7 tiles across; the HUD reads `NERVE - HALT`; popups: Pierre `HALT! HERE, ON THE HILLOCK.`, the emperor (over his spot, kept in view) `TURN BACK, SIGNOR VILLANO. YOUR COUNT DID.`; a notice `THE GREAT CANAL LIES BETWEEN THEM.` | the line across the canal still faces him (emperor facing (0.32, 0.95)) |
| 1.0 | **the opposing line moves first**: emperor (11.5, 5.5), axe-men (7.5, 6.5) and (15.5, 6.5), riders (7.5, 7.5), (15.5, 7.5), (11.5, 8.5) turn their backs and ride off north (emperor facing (0, -1)) at 2.0-2.4 tiles/s; no blow, nobody in the line is a foe | the line withdraws while he only stands level |
| 2.5 | the halt has been held 2.5 s (`STORY.CHARGE.HALT`): the ride ends, the reward is applied once (+15 Supervillained, *Physical courage*, flag `vanguard`); the line has gone 2.9 tiles (emperor to (11.5, 3.6)); the HUD clears | he is still; they are still going |
| 2.5 - 3.5 | `S.wait(1.0)` (`YIELD_HOLD`): nothing is said | the time to see it before any dialogue |
| 3.5 | the card THE EMPEROR TURNS BACK / NOBODY STRIKES A BLOW., then Pierre's WE WENT ON. AT A WALK, AND THEN NOT AT A WALK. | |
If the player breaks the line before the yield, the yield waits for the halt to be held 1.0 s again; once it has begun it is not undone (a hesitation after it only restarts the 2.5 s).
A skipped scene (debug skip) runs `yield_line` in the step after the ride, so the line has always gone before the card.

## Framing (the camera follows Zampano; screen px of the isometric projection)
At the halt the player is at (12.10, 16.23), Pierre at (10.50, 15.64). The line lies 7.8 to 10.8 tiles north (up-right on screen).
| view (logical px) | camera rect | the line in view at the halt |
|---|---|---|
| 216 x 400 (the narrowest upright) | x -142..74, y -7..393 | axe-man at (7.5, 6.5), rider (7.5, 7.5), rider (11.5, 8.5): **three of six; the emperor, the second axe-man and the second rider are off the right edge** (the emperor's screen x is 96 against the rect's 74) |
| 270 x 480 | x -169..101 | emperor, axe-man, two riders: four of six |
| 430 x 200, 341 x 211, 642 x 270 (sideways) | wide | all six |
So on the narrowest phone held upright the emperor himself is **not** on the screen when he turns; the three men who are in view turn with him and the card names him. Pending (human): whether that reads. 12 should
not rely on a figure that stands more than about 100 px (6 tiles of screen x) to one side of the player in the 216 px view: the bowl and the pug of 8.3 must be in the view when the pug moves aside.

## The hesitation (the autopilot, as a floor)
Falling back the herd's way at the hold for 40 steps (0.67 s): 2.4 tiles from Pierre, nerve 0.75 at the lowest, rides back, no break. For 80 steps (1.33 s): 4.1 tiles, nerve **0.13** at the lowest (close to a break;
the autopilot catches up at the walk), no break. For longer, the nerve runs out (`NERVE` 0, the card OUT OF THE LINE / BACK BESIDE PIERRE: RIDE AT HIS CALL, he is put beside Pierre with his nerve full, one restart),
and the ride is finished from there with the same reward once. 8.3's own rule is gentler: its friends wait after 0.6 s of flinching and nothing breaks (`ch8.gd` `beside`, `flinchT`).

## For 8.3 (12 decides; 7.3 only rehearses)
- The pattern to mirror: **the opposing figure moves because he stood steady, a beat before anyone speaks, and then there is a silent hold before the card.** In 8.3 the pug now steps aside *after* the walk's goal is
  reached (`goto` after `S.walk`, then `...`, then the card BAGNASKIZ STEPS ASIDE): the sheet asks for the lane to be physically open before the last walk to the bowl.
- Movement numbers 7.3 uses: the yield starts after 1.0 s of steadiness, the line moves 2-3 tiles at 2.0-2.4 tiles/s (about 1.3 s), the beat after is 1.0 s. A pug stepping aside is a shorter walk: the same 1.0 s beat after it.
- The same words: `AT A WALK` is in Pierre's HUD label (`NERVE - AT A WALK`), his call and his line; 8.3's card says NO ARMOUR. AT A WALK.
- 8.4: the angel boast is kept in 7.3 (ANGELS / WHO TOLD YOU THAT? / I COULD TELL.) with the window's scraps and the wind's line; 8.4 retells the shouting (THERE WERE A LOT OF THEM, AND THEY WERE SHOUTING. AND WE
  WENT ON. AT A WALK.) and asks WHO HEARD THEM?: 7.3's own cut of the shouting line (the recap) does not reach 8.4's branch (`vanguard` still set once).
