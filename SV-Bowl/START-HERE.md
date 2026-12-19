# SUPERVILLAINED  /  The bowl and the knight

This edition replaces the earlier SUPERVILLAINED Story, Action and Pacing kits. Use only this folder. Extract SUPERVILLAINED-Bowl-Kit.zip at the project root so SV-Bowl/START-HERE.md exists. Open Claude Code at the root of the finished Godot checkout. Leave the kit untracked. Use the existing port and its actual project instructions. Keep the 37 scenes and both endings.

## Preset schedule

| Prompts | Claude Code | Job |
|---|---|---|
| 00–09 | Sonnet 5.5 · High | Establish a baseline, build the bowl pilot and reshape routes and dialogue through 7.6. Finish the dialogue notes for the last chapters in 09. |
| 10–14 | Opus 5.5 · High | Integrate the oath, lamp and homecoming, test the shared screens and review the complete game. |
| Recovery | Opus 5.5 · High | Resume only a stopped or failed batch with the saved evidence. |

Choose the indicated model manually with `/model`. On Claude Code 2.1.284 or later, enter `/effort ultracode off` and `/effort high` as separate commands. Check both settings again at the change to Opus before 10 and in a new session. The header in each file is a reminder. A prompt cannot select its own model. Copy only its body from the offline picker, or paste the entire corresponding .txt file.

Check `/usage` before and after each batch, especially the pilot. Use the local log to stop between batches. If the remaining allowance is tight, resume with the next pending number after reset. There is no guarantee this fits in a single allowance. Keep one active batch at a time. Never launch all prompts together.

[Model and effort controls](https://code.claude.com/docs/en/model-config) · [Workflow controls](https://code.claude.com/docs/en/workflows)

## How to run

1. Extract the ZIP once in the root of your finished local Windows checkout. Check that `SV-Bowl/START-HERE.md` is one level below the repository root. Start Claude Code from that root. Keep the whole folder available throughout.
2. Open [SUPERVILLAINED-Prompts.html](SUPERVILLAINED-Prompts.html) in a browser. Choose 00, set the controls in Claude Code and click Copy. Alternatively open an individual [text prompt](Prompts/00-Baseline.txt) or use [the full list](PROMPTS.md). Each contains the same task.
3. Run 00 once for a fresh revision. After 01, try the scare with and without a bark, without opening the Book. Check that the player understands why the gang laughed and sees the route out. Use 02 when ready. Work through 14 in order. Change model before 10. The final manual comparison can remain pending while technical checks run.
4. Use [Recovery.txt](Prompts/Recovery.txt) only for an interrupted or failed batch with a recorded base. If 00 never established the base, rerun 00. A normal stop between completed prompts needs only the next number. Preserve the local log when starting a new session. If resuming after Recovery, return to that number’s normal preset for the next task.

## The new direction

Read [BOWL.md](BOWL.md) alongside the assigned scene. The fixed sentence belongs to Zampanò at bedtime. The paw over something he needs recurs during play. The most important change in the ending is visible in the background. Give the next dog time to drink.

## Scope

**Read [STORY.md](STORY.md) first.** On an ordinary run with no optional reading, the player should understand what Zampanò wanted, where the expedition went wrong and what has changed at the bowl. Every chapter sheet contains a short Story paragraph for each scene. It describes what must reach the player, never a block of text to put in the game.

Keep action predominant, cut repeated explanation and increase actual time playing. Keep both the ordinary campaign and a direct run at least as long as their original counterparts. There is no dialogue quota and no word reduction target. Essential dialogue can occupy a whole exchange. A clear gesture can carry another scene. Give the player time to absorb decisive lines without collecting, dodging or watching a count-in at the same time.

Test the story, duration and technical behaviour separately. Use the existing commands and human playtests described in [QA.md](QA.md). A high score or long run cannot establish comprehension. A human observation that has not been made stays pending.

Each chapter sheet has a new direction for play at the start of every scene. Implement these alongside the dialogue edits. Keep the existing game mechanics. Work in a separate local branch after the port. Leave the old kits out of the workflow. If work has already started, preserve it. First identify what was applied and reconcile only the affected differences in a separate local checkout. Never replay a completed batch blindly.

- [PLAYBOOK.md](PLAYBOOK.md) defines the route rules, Treat placement and dialogue edits.
- [VOICE.md](VOICE.md) carries the writing direction and the pairs of scenes that must be read together.
- [PILOT.md](PILOT.md) describes the two approaches to the bowl and the separate park.
- [RUNTIME.md](RUNTIME.md) covers callback, pickup and conditional text. [FRAMING.md](FRAMING.md) covers the Professor and endings.
- [QA.md](QA.md) sets the baseline, per-batch checks and final comparisons. [MEASUREMENTS.csv](MEASUREMENTS.csv) is a blank form. Use a copy per build and route, removing the SV- prefix when matching game IDs.
- [INVENTORY.md](INVENTORY.md) records reference coverage from the original in-progress snapshot. Trust the finished port for current behaviour and branch state.

## Chapter files

- [01  /  The Greenzone](Scenes/01.md)
- [02  /  On the edge of dreams](Scenes/02.md)
- [03  /  Venice](Scenes/03.md)
- [04  /  The sea](Scenes/04.md)
- [05  /  Zara](Scenes/05.md)
- [06  /  The long winter](Scenes/06.md)
- [07  /  Constantinople](Scenes/07.md)
- [08  /  Back to the Greenzone](Scenes/08.md)

## Batch contract

1. Read the active project rules, this brief, the relevant story checks and the last entry in SV-Bowl/Run/STATUS.md. Use the clean local branch bowl-and-character from the verified completed port. 00 creates the branch and the log. If an earlier kit was started, identify those changes and isolate the accepted port in a separate clean local worktree if needed. Do not reset or discard existing user work.
2. Before any edit, record the starting SHA, batch number and exact scope in the local log. Work on one scene at a time. Use the relevant chapter section, the actual port and surrounding callbacks. Check the baseline for what the player can do, what changes on completion and where input begins and ends. Keep the official version of each state key, response and saved phrase.
3. Apply the designated route and text changes. Use the recorded scenes as editorial direction, never as blind line-number patches. Use the dialogue notes from 09 for prompts 10–13 only where they preserve these story checks. Reconcile drift with the real port. Use existing mechanics to expand play. Never add filler tasks. Where a blocked presentation safely disappears, retain its intended effects, sounds, gestures and state exactly once.
4. After each scene, capture the tests run, evidence, still-pending steps and affected files in the local log. Verify the intended changes to movement and the retained gameplay consequences. Check both branches when applicable. Recheck the edited dialogue in context. Before the batch ends, run the matching QA.md tests and the mandatory repository checks. Repair regressions inside scope. If still blocked, preserve a clear reproduction, mark the batch incomplete and stop. Never report a missing human/device observation as a pass.
5. For a verified batch, update only the affected active documentation and intentionally changed fixtures using the approved process. Examine the actual diff. Keep one reviewable local commit under repository conventions. Record its SHA, exceptions, sample exchange, measurements and next prompt. Never stage the kit, personal data or unrelated work. Do not publish, push, tag, deploy, sign, install, or modify another branch. Stop after the named batch.


## Individual files

| Prompt | Assignment | Model | Effort | Ultracode |
|---|---|---|---|---|
| [00-Baseline.txt](Prompts/00-Baseline.txt) | Phase 18 and all 37 scenes | Sonnet 5.5 | High | Off |
| [01-Bowl.txt](Prompts/01-Bowl.txt) | 1.3 · The scare and the escape | Sonnet 5.5 | High | Off |
| [02-Greenzone.txt](Prompts/02-Greenzone.txt) | 1.0–1.2, 1.4–1.5 · The wish | Sonnet 5.5 | High | Off |
| [03-Vow.txt](Prompts/03-Vow.txt) | 2.1–2.3 · The first toll in the dream | Sonnet 5.5 | High | Off |
| [04-Venice.txt](Prompts/04-Venice.txt) | 3.1–3.4 · The collecting bowl | Sonnet 5.5 | High | Off |
| [05-Sea.txt](Prompts/05-Sea.txt) | 4.1–4.3 · Watson and the bucket | Sonnet 5.5 | High | Off |
| [06-Zara.txt](Prompts/06-Zara.txt) | 5.1–5.5 · The ladder and the bolts | Sonnet 5.5 | High | Off |
| [07-Winter.txt](Prompts/07-Winter.txt) | 6.1–6.3 · Half a loaf | Sonnet 5.5 | High | Off |
| [08-Pierre.txt](Prompts/08-Pierre.txt) | 7.1–7.3 · At Pierre’s shoulder | Sonnet 5.5 | High | Off |
| [09-Courtyard.txt](Prompts/09-Courtyard.txt) | 7.4–7.6 · The family and the lamp | Sonnet 5.5 | High | Off |
| [10-Oath.txt](Prompts/10-Oath.txt) | 7.7–7.8 · Whose voice was heard? | Opus 5.5 | High | Off |
| [11-Lamp.txt](Prompts/11-Lamp.txt) | 7.9 · The last toll | Opus 5.5 | High | Off |
| [12-Homecoming.txt](Prompts/12-Homecoming.txt) | 8.1–8.4 · The next dog drinks | Opus 5.5 | High | Off |
| [13-Endings.txt](Prompts/13-Endings.txt) | Chapter entries and both endings | Opus 5.5 | High | Off |
| [14-Verification.txt](Prompts/14-Verification.txt) | All 37 scenes and both endings | Opus 5.5 | High | Off |
| [Recovery.txt](Prompts/Recovery.txt) | Optional · A failed or interrupted batch only | Opus 5.5 | High | Off |
