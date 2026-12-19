# 1.3 pilot: before / after playback checklist (for the pilot playtest; prompt 01 stops here)

Nothing below has been observed by a person. Tick a box only from an observation; the "automated" notes say what a script already proved.

## What to play, in this order

1. **Reference first** (`SV-Bowl/Run/reference-web-63faa6f/`, serve it: `npm run web:serve -- SV-Bowl/Run/reference-web-63faa6f --port 5201`, or `?story=1.3` in a debug build): the old 1.3 from the gate to the card "THE LONG WAY". Do not explain anything to the player.
2. **Pilot build**: this branch (`bowl-and-character`), `npm run play -- --story=1.3` (a window) or `npm run build` and serve `build/web`. Same device, same orientation, volume off, then on.
3. Both from **NEW GAME** at least once (entry cards and the park before it), and once as `?story=1.3` for the scene alone.

## Observe (muted first)

| # | Question | Pass looks like | Result |
|---|---|---|---|
| 1 | Who drinks first? | the player says another dog was drinking before Zampanò came up (sip animation + the invitation bubble) | pending |
| 2 | Who is singled out, and how can you tell? | the pug steps over the water in the same pose as the dream's deniers; "YOU KNOW THE TOLL." is read before the fright | pending |
| 3 | What happened to the bowl, and was it an accident? | "Watson dragged it away" (hit + slide + CLONG; Jack laughing after) | pending |
| 4 | Did you know you could bark? Did you? | the BARK BACK! cue is read; barking frees him at once; waiting frees him after about 2.4 s | pending |
| 5 | Why did you go round by the hedge? | Jack stands in the east gate; the Treats lead down through the gap | pending |
| 6 | Did you take the inside bend or the sweep? Did you see the sweep before choosing? | the first bones at the hedge mouth, the fork at the corner, the south opening visible | pending |
| 7 | At gate 8: what did the caption say? Could you read it without tapping? | "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY." for 2.6 s, gone by itself | pending |
| 8 | Without prompting: did anyone go back to the pug? If so, did the exchange open only then? | no question for a player who leaves; the question (paw / look past) for one who returns and presses | pending |
| 9 | Retelling, in the player's words: what happened at the water, and where did he go? | pending (record spontaneous and prompted answers apart) | pending |
| 10 | Touch pass: bark button during the fright; the round button at the pug; the stick held through the recovery | pending (no device here) | pending |
| 11 | Sideways pass (OPTIONS > LANDSCAPE) | rim, pug, Watson, Jack and the dog all below the HUD band | automated: in view at 216x400, 430x200, 341x211 (`test_bowl_pilot.gd`); human: pending |

## What the scripts already proved (all on the pilot commit; see REVISION-LOG.md entry 01)

- The prank needs no tap and runs in order (sip invitation, the demand, the fright, one hit, one CLONG, the laugh), 2.4 s of fright when he waits, a bark frees him at once and keeps Jack from laughing, an early bark is only a bark.
- The paw: never asked on the ordinary route; not on a press at the pug without having left him; not on a press queued with the arming; once after a deliberate return; apology -3 Supervillained + `pawOffered`, refusal free; no second question.
- The way home: 20 Treats as before, 17 of them reserved on the arcs; direct walk eats 10, inside bend 10, outer sweep 13; the exit caption closes by itself and the Book keeps the line once; `longWay` on every path.
- Jack covers the straight road (told once, bounced), no joke is heard below, the pilot goes straight through the gap.

## Before / after (numbers from the scripts; human time pending)

| | before (63faa6f) | after |
|---|---|---|
| taps forced on the ordinary path of the scene | 6 before the walk (4 say lines, the forced question and its reply; 2 more on the apology) and 1 after it (the memory line) = 7 or 8 | 0 (the entry card before the scene is unchanged) |
| compulsory dialogue and cards on the ordinary path | 2 cards, 5 say lines, the ask with its reply, the memory line: about 75 words on one path (2 cards, 6 to 7 lines, a forced choice) | 1 timed caption (10 words); bubbles in motion 15 words ("DRINK, SBRIMBRULON. TAKE YOUR TIME.", "YOU KNOW THE TOLL.", "CLONG.", "HA! HE JUMPED!") |
| live control (autopilot, seconds) | walk 16, of which about 7 the pilot stood in the hedge gap | walks 10 (frightened 2.4 of it for the pug's, 0.2 when the pilot barks) |
| direct route (scripted, steps at 60/s) | not measured | 295 steps to the gate (4.9 s) |
| collector's routes | not measured (the old arcs did not exist) | inside 281 steps eating 10; outer sweep 373 steps eating 13 |
| Treats eaten by the autopilot | 0 | 10 |
