# Acceptance and production checks

## Baseline

Use the verified local Phase 18 commit as the reference. The dialogue inventory comes from the earlier manuscript. The godot-port branch records the completed switch-over. The archived first and random playtest reports each show zero Treats eaten in 1.3. These are diagnostic examples, not human timing data. Both omit the separate park. Neither proves whether a particular bone was reachable.

## Check comprehension independently

Use the questions and evidence notes at the end of [the story review](STORY.md). No dialogue percentage, reading-time quota or mandated word cut applies. Track main-path visibility for the Story paragraph of each scene. An action, label or voice only in optional content is insufficient for a core idea. For a route-dependent result check the correct variant. Never reveal skipped dialogue or award unearned outcomes to meet this test.

- Compare a first run with a replay that already has the five lesson entries. Test a race loss, an unwise jump, looking away and realistic rapid movement through the gate.
- On a muted phone-sized run skip the Book, extra conversations and bonus detours. Check the three walks, the two bowls, the divided city, the two vows, the response actually heard and the second dog. Repeat with sound. Do not count passing a technical check as a successful comprehension test.
- Check every oath outcome with both lamp outcomes. Also test a call lost in the noise followed by timeout. The ending, memory, retelling and last card must agree. Check both sides of the dream exit threshold so understanding the title never depends on a remedial fight.
- Record where a player struggled without immediately supplying the answer. Preserve a line or adjust staging if the point rests entirely on one fleeting cue. Confirm readability with touch and keyboard. Record understanding as pending if no human evidence exists.

## What counts as success

Compare like-for-like human runs on the original and revised versions. Match the route, decisions, entry, hardware and level of familiarity. Include 1.0, all intervening story, the same ending and the actual time a person needs to read it. Use equivalent fresh players or counterbalance the order where possible. Record both directions of any practice effect. No timing claims without observed results.

1. **Ordinary run**  Follow objectives. Pick up what is on the way. Skip deliberate side trips and the optional conversation. Compare to the original non-apology path. The whole game should take at least as long, with more time actively playing, less forced reading and a majority of time under meaningful control. Count timed observation and deliberate silence only when the player is actually making a decision. A gain in percentage alone fails.
2. **Direct run**  Ignore the optional sweeps. Pursue the objectives efficiently without a speedrun exploit. Check that the ordinary path itself has substantial play. Require the matched direct campaign to hold its original duration too. Incidental automatic pickups are allowed. The existing required collection rules in 1.0 and 8.4 still apply.
3. **Explore**  Take the richer arcs, seek out gear, test a missed turn, defend Treats and finish the route. Record what more the player did. Extra time here cannot compensate for a shorter ordinary or direct campaign.
4. **Account fairly**  Record elapsed time without loading, idle, pauses, extra failures, grinding, optional reading, replay or credits. Keep automatic motion and forced text in elapsed time but out of active play. Log voluntary detours separately. Count real movement, opponent responses, navigation and minigame decisions. Report extra attempts or difficulty spikes separately. Never manufacture duration by making the camera, hero, dialogue, timers or speed slower.
5. **Correct shortfalls**  Compare after each chapter and again after the shared framing pass. One quiet scene may get shorter. When campaign time falls, find the biggest loss. Expand a designated Extend route through a distinct existing play space. Move a required objective group across an existing obstacle, set up a choice around a rival or move an existing chase into open ground. Preserve story logic, controls, map and task counts. Run the same tests again. Reject edits that add dead walking, repetitive chores or compulsory collection. If the goal is unmeasured, report duration pending. If still missed, report the gap openly and keep the branch in playtest status. Never substitute the automated floor for the human goal.

Check the finished README, CLAUDE instructions, docs/AUTOMATION.md, docs/STORY.md, docs/STORY-SOURCES.md, DECISIONS.md, docs/BACKLOG.md and package scripts. Capture the initial Git revision, tool versions, route, controls, viewport, seed, skill, choices and ending policy. Use isolated test saves. Store reports in a local working directory outside the tracked project or its established ignored report path. Use the same entry points in both runs. Keep normal shipped builds free of measurement code. Record any pre-existing failure before comparing revisions.

Expected post-switch commands are listed below. Confirm names, flags and artefact behaviour with the finished port. Use the equivalents if renamed and record them. Do not start a build that publishes anything. Set up separate clean test profiles and use explicit temporary output paths where supported. Do not overwrite another build or the owner’s saves.

- Inspect `git status --short --branch`, `git rev-parse HEAD`, `git branch --list`, `npm run` and the installed Godot version first.
- Core gates include `npm test`, `npm run test:tools`, `npm run lock -- check`, `npm run smoke` and `npm run verify`. Check what verify already covers.
- Use `npm run playtest` for the port’s documented first and random policies. Run an explicit silent route too. Read the actual flags before use. If no flag enables it, use a test-only case through the existing harness and a separate human run.
- Use `npm run screens` and the port’s UI checks for affected states. Use local debug builds for the main and Greenzone editions if supported. Never install over an owner’s app or uninstall it. Missing hardware is an unverified check.
- Check normal entry including Start, Continue and replay. A debug scene launch skips part of the text. Re-open old and new saves, test pause and restart, exit during an attempt, then complete and reload.

## What to measure

Fill a separate row per scene, route, entry path and build using the supplied measurement header. Keep human and automated records separate. Leave fields blank if unavailable. Note every substitution for a measured run. Trace screens through existing test hooks or review footage. Keep test-only code isolated. Do not add product analytics.

| Measure | Definition and decision |
|---|---|
| Compulsory story words | Count rendered narration and dialogue through the real path including the chapter frame, scene entry, interruptions, choice echoes, Professor and ending. Exclude unused branches. Count a rendered line once regardless of typewriter frames. Assign frames to the following scene on entry and the preceding scene on exit. Report the actual change. Remove unnecessary repetition. Protect meaning even where an individual scene needs more words. |
| Other text | Record instructions, choice options, puzzle terms and ambient dialogue separately. Count all text forced into view as a second check. Keep voluntary Book and glossary reading separate. Avoid moving the entire old speech into bubbles. |
| Advances | Count taps or keys used to finish typing and advance reading, each separately. Exclude meaningful answers, movement, game actions and pauses. Target fewer total advances per route. Distinguish automatic cards, time on screen and forced taps. |
| First action | Time from scene entry including cards to the first live, consequential movement, timing input or decision. Record loading separately. Aim for one short entry cue before play in movement-led scenes. Flag long waits and explain retained exceptions. |
| Interruptions | Count modal stretches, longest consecutive reading run, and longest uninterrupted period of control. Flag more than two consecutive exposition screens for review. Protect punchlines, witness turns, true choices and lessons. |
| Active play | Measure walk and minigame time using the port’s own counters. Retain the 150-second floor per whole level for 2–8 in the reference checks. Measure 1.0 separately. Keep the existing stricter check if different. Do not impose a floor per scene. |
| Human time | Time live, actionable control in a normal run separately from load, idle, pause, automatic motion and forced reading. Include intentional waiting during the oath. Compare control share and absolute input opportunities. Apply the campaign tests above. Keep the actual time in control and the time between interruptions separate. |

These are editing targets. No percentage is a playtest result. Report human pacing as pending without a human run. If comprehension fails, repair it before trimming more text. If pacing suffers, inspect repeated directions and interruptions first.

## Route matrix

| Run | Exercise | Required result |
|---|---|---|
| Park | New Game, pause while moving, freeze with and without bark, complete, replay and standalone edition | Hunger, cleaning, coins, ambush, warning and exit timings behave as before. No duplicate purse credit. |
| Lane | First and second in 1.2, three biscuit answers, both mirror answers, Jack fallback, bowl scare with and without bark, skipping and both optional paw answers, both bully orders, both promises | Every shard, value, flag, meter and memory lands once. The gate and ball move when earned. |
| Cost | Go below, exactly to and above each configured spend. Reference values are 10 for 5.1 and 8 for 6.1. | Locks and explanations survive. Spending occurs once. The separate 7.8 five-point attempt never forbids a successful call on low reserves. |
| Voyage | Miss vows, parry, count empty berths, both collections, weep early, break stealth, rough sailing, retry rhythm | Objective, pilot, currency, Clari’s 36,000 and the Marshal’s 34,000 stay distinct. Completion and rough outcomes match. |
| Zara | Both loyalties in 5.1, clean and rough ladder, the three debts, sword in both fights, every letter tone and cause | Mercy cost, clothRoute, letter and letterTone, counters and later responses match. Preserve the chalk action. |
| Winter | Share or dice, assemble with mistakes, both Corfu answers | No cost bypass. Sharing sets the earlier comradeship flag and unlocks the voiced guide. Both routes grant the Comradeship value after the breach in 7.7. Both sail east. |
| City | Forced rowing loss, shield hold, broken formation, escort reunion, embassy run, rough bridge and foot loss | Preserve all restarts, resets and scripted losses. No invented victory on either forced loss. |
| Oath | Heard call during lull, unheard call only, no input through timeout, call with low reserves | Both routes rescue. Only enforced maps to knight. Otherwise the internal alpha maps to THE WITNESS. No double credit at timeout. |
| Pile | Both lamp answers, successful and lost sacks, four vs five delivered, enter the hold below and at 90 | Preserved flash, showcase, independent loot counters and lamp outcome. Trial gain 10 until exit. Cap 99 until 7.9 is complete, then 100. Verify the actual configured ash population. The notes disagree on availability. Preserve 12 required. |
| Home | Cross oath and lamp results independently. Use bare and populated Book states, all Grace tiers, skip and find radiator, change drawings | No physical souvenir. Recall the actual speaker. Preserve eligibility and the free bowl. Retreat, DRINK, pose, PUSH, ball, extra dog and unanswered question all work. |
| Finish | Both titles, Grace around 40 and 70, Standing around 35 and 60, reopen after credits | Title follows oath only. The two notes, values, marvels and meter counts fit and agree with saves. |
| Replay | Test old saves through supported migrations, reset a test attempt, replay and discover kit or instrument | Preserve previous progress and the replay exception for newly found Band, radiator and kit. Keep all original raw Book strings. Preserve abandoned-attempt time semantics. |

Compare dream Sentiment fade for each entry in 2–7. Check detours for the Band in 1.1, 3.1, 4.1, 5.5, 7.3, 7.7 and 8.2. Test reward-free runs too. Play once muted. Check held stick, simultaneous touch, keys, pause, Android Back, shortest and longest strings upright and sideways. A blocked label, premature answer, loss of a visible clue or inaccessible goal is a regression.

## Safe delivery

For each change review the diff of the affected text, chapter literals, skeletons, timing traces and screenshots. Preserve the clean baseline. Use the completed project’s Godot-side recording process for only deliberately changed reference data. If a matching recorder is missing, implement the smallest test-only equivalent under existing conventions or leave that gate explicitly pending. Explain every expected difference before accepting it. No bulk rewrite of baselines, deleted assertions, hidden failure, tolerance change or edits to historical port records.

Update the active story documentation with the approved text, placement, action and timing changes, including which file holds the live canon. Maintain the historical source notes and mark adapted dialogue as such. Follow DECISIONS.md for changes to locked content. Keep one coherent local commit per verified batch, with named fixtures and tests. Exclude the kit, credentials, local output and unrelated files. No push, merge, deployment, tags or release signing. If a batch fails, correct or isolate only its own changes and report the last good revision. Never discard work outside this task.

## When to run checks

- **00** records a clean baseline once, including script, UI, save and route checks. Record tool versions and the exact invocations in the local log. Reuse existing test outputs when they are from the same commit, profile and settings.
- **01–13** run the affected scene and branch checks, text-fit checks, and any gates required by the repository. Include a neighbouring scene or later callback where relevant. Check the diff against the previous pass. Avoid repeating a full campaign or generating unrelated screenshots in every prompt. If shared logic is implicated, widen the tests before continuing.
- **14** reruns the full acceptance set from this document. Compare against 00, including both endings and the separate park. Audit in-game word counts and confirm that shorter text did not shift compulsory reading into notices.
- **Every batch** captures a failing case before an attempted repair, fixes only the current change, then reruns it. If still blocked, preserve a precise local checkpoint and mark the batch incomplete. Never bypass a failing test. Resume that same batch first.

## Gameplay regression checks

Keep required plot outcomes, endings, lock rules, original choice effects, Book keys, unlocks, score rules, costs and replay semantics. Compare like-for-like outcomes. Treat totals, digestion, bully counts, movement, timing, position and the optional encounter can differ for documented reasons. Save why. Never erase a difference in a fixture just to turn it green.

Test new trails for legal terrain, reachable start and end, gaps, one pickup per Treat, no duplicates on return, no re-laying on subsequent walks, normal digestion, no stuck eating or forced input, consistent placement for the same seed and no changes on unselected stages. Test raids on eligible dream walks and their absence during protected tasks. Verify that pickup-heavy turns do not mask a required hint. Try held bark, early action, rapid taps, stopping at a trigger, backing out, respawn, pause and reload. Record both a mobile and a keyboard pass where available.

**1.3**  On the ordinary path there is no dialogue to dismiss after entry. The player can steer, flinch, bark, recover and leave. Verify the optional exchange and a clean bypass. The unoffered route cannot charge the cost or forge a choice event. A deliberate apology must charge once. Protect the normal first and random policy runs by adding explicit optional-path tests rather than deleting the old coverage. Confirm the dream threshold and both title outcomes. Replay the later 8.3 with either saved history.


## Evidence for the bowl

Keep a compact record in the local Run folder. For each check give the route, result, relevant observed state and capture or test reference. Mark missing observations pending. Keep the proof of gameplay separate from a fresh player’s interpretation.

| Prompt | What to verify |
|---|---|
| 01–02 | Mute audio and take the short path. Show one dog drinking, the paw blocking Zampanò, the fright, the moving bowl and the readable escape. No forced answer or repeated gate. Check apology, refusal and bypass independently. |
| 02 | Both ball answers show “If I were a knight, they'd let me drink.” once after the ball drops, before the sail. Check rapid input, saved bed line, replay and the absence of a duplicate at HOME. |
| 03–07, 11 | Test each of the five conditional toll walks in BOWL.md. Record the target, actual counter, proximity, quota left after loss, safety margin and completion. Check the distinct bell and bucket sounds, plus recognition without sound. |
| 08–11 | Verify Pierre’s pace, the courtyard, aid and harm by the same army, both calls, both lamp outcomes and the voice earned by the bread. Verify nothing in an earlier choice wrongly selects a title. |
| 12–14 | With or without prior apology, pause, retreat and resume. Record the pug clearing the lane before the player reaches the bowl. Validate far and close DRINK, then verify the accessible prop after reload. Observe a second dog actually drinking behind the ball handover in each ending. Test normal and rapid advance on both screen orientations. |
| 14 | Compare the matched opening and closing shots, then ask a fresh player what the knight meant to him at bedtime and what changed on the lawn. Accept their own interpretation. Check who can drink, who chose to move and what Zampanò did about Santina’s ball. Never infer comprehension from scripts. |
