# Drift between the kit and the accepted port (prompt 00)

Kit = `SV-Bowl/` as committed in `63faa6f`. Port = the live game. The port is authoritative (START-HERE, BOWL.md, INVENTORY.md all say so).

## Repository and process drift

| # | Kit says | Actual | Handling |
|---|---|---|---|
| R1 | "Leave the kit untracked", "never stage this kit" | `SV-Bowl/` is **tracked and committed** in HEAD `63faa6f` ("Add files via upload", 37 files, also at `origin/godot-port` and `origin/claude/blissful-darwin-201yw1`). It is the only commit after the port's ledger `a48eab3`; `git diff a48eab3 HEAD -- . ':!SV-Bowl'` is empty. | The rule becomes: no batch commit touches `SV-Bowl/` (stage by explicit paths, never `git add -A`). `SV-Bowl/Run/` is untracked and kept out of `git status` by `.git/info/exclude` (local, not committed). |
| R2 | work on a local branch `bowl-and-character` | created at `63faa6f`. The session also names `claude/blissful-darwin-201yw1` (same SHA) as its development branch; nothing was committed or pushed on either in prompt 00. | Later prompts commit on `bowl-and-character` only (the user's instruction); no push. |
| R3 | "godot-port records the completed switch-over" | local `godot-port` is at `a48eab3` (stale by the kit commit); `origin/godot-port` is `63faa6f`. | Base = `63faa6f` = `a48eab3` + kit. |
| R4 | Windows checkout, extract the ZIP | this session is a Linux cloud container (bash); the project's own scripts are bash, so the same npm scripts ran. | Recorded. Windows behaviour not exercised (PENDING: the owner's machine). |
| R5 | a previous revision kit may have been used | none found: the repo is shallow (79 commits), no commit after `a48eab3` except the kit, no `SV-Bowl/Run`, no story/chapter change since the port (chapter files last touched by the port; `4bc1610` changed 5 type annotations only). | Nothing to isolate or carry over. |
| R6 | links to GitHub `godot-port` files | read locally instead (network not needed). | none |

## Content drift (kit vs. live)

| # | Kit | Live | Effect |
|---|---|---|---|
| C-ids | 37 scene IDs, titles, categories | **identical** (`baseline/scene-id-comparison.txt`) | none |
| C-inv | 292 say, 117 cards, 11 asks across 36 scripted scenes | 282 `say` + 10 `prof` = 292, 117 cards, 11 asks (skeleton fixtures, held equal to live scripts by `test_chapter_scripts.gd`, 2382 tests green) | none |
| C-eng | 8 chapter frames, 2 endings | all 8 `ch.intro` / `ch.professor.text` exist; endings THE KNIGHT (`oath=="enforced"`) / THE WITNESS (`alpha`) | live copy differs from FRAMING.md's proposals; that is the work of 13 |
| C-1.5 | the sentence belongs at 1.5·01, after the Venice aside | absent; the slot is between the last `S.prof` and `S.wait(0.8)` (`ch1.gd:555-556`); there is **no** `S.say("zampano", ...)` in that position today | 02 |
| C-1.3a | "reuse existing drinking pose" for the other dog | Sbrimbrulon has no drinking behaviour (only `goto`); no pug/other-dog `drink` clip exists; Zampano's `drink` is his `eat` clip | 01 must reuse `eat` or a gesture; no new art |
| C-1.3b | scare: gang springs out, Watson shoves, "bark to recover early" | no scare exists in story code; the Green Zone ambush is park-only (`systems/green_zone/`) | 01 builds it from walk hooks (`onUpdate`, `onAction`, `set_behavior`, `start_action("scared")`); the 1.3 walk has no `onAction` today, so BARK = `Combat.bark` ("WOOF!") |
| C-1.3c | "no dialogue to dismiss after entry" | today: sub-level card (tap) + timed card + 4 says + a forced `S.ask` before the first live walk | 01 |
| C-1.3d | memory "THERE WAS A BOWL..." shown once without an extra dismissal | live: `S.card("THE LONG WAY"...)` (2 s) then `S.say("zampano", ..., remembered)`, a tap-advanced line | 01 must carry the remembered string through the card or a non-blocking effect |
| C-1.3e | pug "stays put until deliberately returned to" | the pug is placed idle; the optional `S.ask` would need `ctx.interrupt`-style re-entry; 1.3 has no interact trigger today and whether the engine has a reusable 'interact with actor' hook was not checked (PENDING, read `story_scene.gd` interrupt path in 01) | 01 (PILOT.md checks) |
| C-1.2/1.3 | "align last 1.2 movement marker with 1.3 start so the player never walks the same gate twice" | 1.2 ends at marker 1 (13.5, 3.5); 1.3 re-places the dog at (10.5, 3.5) after two glitches and a card | 01/02 |
| C-8.4 | "verify the bowl still exists after the neighbourhood reload" | it does not: `set_stage` destroys the world; 8.4 places only Santina and the ball | 12 (stage the same bowl with `Helpers.place_object` at the accessible spot) |
| C-8.3 | "wait for the real path to open" | live: Bagnaskiz `goto` (14.5, 4.6) at speed 1.4 then a forced card+say; the lane is opened before the DRINK walk starts, but a `say("bag","...")` and card precede it | 12 |
| C-toll-5 | "5.2 spent bolts" | `QUARRELS_ERRAND` calls them bolts/quarrels | naming only |
| C-toll-79 | "7.9 ash pickups" | `ASHES_ERRAND` things are plunder (enamel, paten, reliquary, samite) + church lamps; **count PENDING** (literal reads 13; validator needs >= need+2 = 14; helper said 16) | read at runtime before 11 |
| C-toll-lean | "match the toll actor's short lean or paw pose where legible" | no lean or paw pose exists; the toll uses facing + the `eat` clip; lawn pug "paw over the bowl" is a text line + `emote("bark")` | 03-07, 11 may reuse `eat`; leave if it reads |
| C-toll-snd | "distinct bell and bucket sounds" (QA 03-07, 11) | the toll plays "warning"/"laser"/"hit"; "CLONG." is text + "hit"; the harbour bell/bucket recognition is a text popup only in 3.1 (+"clang" sound every 3.2 s) and 4.2 | note for 04/05 |
| C-recorder | "Godot-side recording process" for changed reference data | no recorder exists for `campaign/{skeleton,text,literals}` fixtures (they are TS-recorded goldens); `record_config.gd` exists for config only | 01 must write the smallest test-only recorder or mark the gate pending; **any script edit fails `test_chapter_scripts.gd` until then** |
| C-replay | lesson notices readable on replay | hidden on replay (held Book entries do not notify) | see CUES.md B |
| C-AUTO | "skill 0.7 / seed 1 / knight" diagnostics | the archived reports are exactly that (`docs/baselines/playtest-*.md`): 1.3 = 22 s (walk 16), 8.3 = 8 s (walk 3), level 1 = 77 s (36 s action) | baseline for the floor |
| C-lawn | "two lawn layouts" | `neighborhood` staged two ways (1.3 vs 8.3; BASELINE-TRACE 1). The map key `lawn` (18 x 26) exists but no chapter loads it. Interpretation assumed: the two *stagings*; PENDING if the owner meant the unused map. | recorded |

## After prompt 01 (1.3 pilot)

| # | Status |
|---|---|
| C-1.3a | the other dog: `eat` clip + drink sound + invitation bubble (no new clip); sip readability PENDING (human) |
| C-1.3b | the scare is composed from walk hooks (`onUpdate`, `onBlow`, `start_action("scared")`, `Config.AMBUSH.SCARE_TIME`); no park code, no new helper |
| C-1.3c | no dialogue, ask or card between the entry card and the walk home; one timed caption at the exit |
| C-1.3d | memory via `S.fx({"remembered"})` + a 2.6 s caption (tap skips after 0.4 s, none asked); stored once (tested) |
| C-1.3e | the optional exchange uses `onPerform` (the band spot's pattern: a deliberate press beside it) with its own guards; `ctx.interrupt([S.ask])`; 1.3 had no interact trigger and the engine has no generic one: a purpose-built guard, kept inside the scene |
| C-1.2/1.3 | recorded for 02 in REVISION-LOG entry 01 (nothing changed in 1.2) |
| C-recorder | `godot/tools/record_chapter_fixtures.gd` written, byte-faithful on five unchanged scenes; later prompts re-record their scenes with it (`--only=<ids> --literals=<stem>`); `chapters.json` (metadata) is not written by it: a change of a scene's title/`happens`/`source` also needs `story_chapters/chapters.json` and must be done by a recorder extension (13) |
| new | `test_ch1_hooks.gd`'s TS-recorded `1.3-lane` case is retired (test names it); `docs/AUTOMATION.md` untouched (no new Sv name) |
| new | the entry card (`happens`) of 1.3 still says "FOR ZAMPANO THERE IS A TOLL: A PAW, AND THE USUAL APOLOGY ... PAY IT, OR FIND ANOTHER WAY HOME": it now reads as an invitation to an optional act; left for the framing pass (13) |

## After prompt 02 (the park and the neighbourhood)

| # | Status |
|---|---|
| C-1.2/1.3 | done on the 1.2 side: the last walk ends within 0.8 of (10.5, 3.5), 1.3's spawn; 1.3 untouched; he arrives heading SE (along the lane), 1.3 sets E across the glitch and card: the turn is not shown |
| C-1.5 | the sentence is in 1.5 between the Professor's Venice aside and the sail card (a normal say, once, no Book entry, no reward) |
| C-recorder | `record-chapters` now has `--meta=<id>` (campaign/chapters.json) and may end a literals range at a chapter's last sub-level; `story_chapters/chapters.json` and the card-layout goldens are deliberately NOT re-recorded (the card renderer is held to the TS's texts; `test_summary.gd` names the one deliberate difference, 1.0's `happens`) |
| new | the kit's entry cues for 1.1, 1.2, 1.4, 1.5 are not applied: their `happens` is unchanged (the shared entry card is the framing pass's, prompt 13); only 1.0's was edited, as the kit directs |
| new | the TS hook cases (`level_1/hooks`) stay, with PICKS / RENAMED / ADDED_* / TS_RANGES in `test_ch1_hooks.gd`; nothing retired |
| new | stage Treat totals with arcs: 1.1 15 (baseline 14), 1.2 16 (15), 1.4 17 (14): the stage's nominal count, which the baseline's clusters under-filled |
| new | 7 pixel captures differ by design and are not re-recorded (REVISION-LOG entry 02, Locks) |
| open | 1.3's entry card still reads FOR ZAMPANO THERE IS A TOLL (framing, prompt 13); 8.4 has no bowl (prompt 12) |


## After prompt 03 (the vow and the armour)

| # | Status |
|---|---|
| C-toll-lean | unchanged: the 2.2 pug takes his toll with the existing facing and the `eat` clip (a paw over the denier); the stand is 0.6 tiles up-screen of it and clear (tested for the pug's pocket); no new pose |
| C-toll-snd | unchanged: the toll plays "warning" at the go and "laser" at the take, the lawn's CLONG is text + "hit"; a bell/bucket distinction is for 04 and 05 |
| C-toll-79 / C-8.4 / C-8.3 | not touched (11, 12) |
| new | the kit's "frame the receding gate": there was no gate movement in 2.1 (only a card); the gate prop (the stage's `Q`) now slides 1.5 tiles away from marker 1 as he comes within 6 tiles (its collision stays where it was: the drawing moves) |
| new | the overheard Egypt plan was one long popup every 3.2 s (1.2 s on screen); it is two short popups from the house on the corridor, once. `levels_2_3/hooks` "2.1-helmet" is retired (named in `test_ch2_ch3_hooks.gd`), its helm assertions are in `test_vow_and_armour.gd` |
| new | the kit's alms "pockets" are six `area` things (two by the south entrance, one in each corner, the lists); the pennon's hideout moved with the things (`test_forage.gd` CHANGED_ON_PURPOSE) |
| new | the kit's "circuit of farms" was tried and reverted (shorter by a seventh): REVISION-LOG entry 03, Measurements |
| new | `scripts/godot/test.sh`: timeout 1800 s (the suite takes 15 min here) |
| new | `docs/STORY-SOURCES.md` / `Names.OLD_WORDS`: THE GENERAL PASSAGE and CRUCESIGNATI are no longer spoken in the dream (the kit's copy); they stay in the word list |
| open | the shared entry cards (`happens`) of 2.1-2.3 are still the TS's (13); the toll's line "SIGNOR VILLANO. YOU KNOW THE TOLL." still opens with the title the lawn dropped (the five errands share `Errand.TOLL_LINES`: 04-07 and 11 decide) |
| open | two pixel captures differ by design and wait for the owner's OK: `story-2.1-helm`, `story-2.3-second-pickup` |

## After prompt 04 (Venice and the debt)

| # | Status |
|---|---|
| C-toll-snd | the bell: 3.1's CLONG uses `clang` (the original sound) and now stands over the campanile when the tower is in the view; the lawn's CLONG is still text + "hit" (1.3); the bucket's is 05's |
| C-toll-lean | unchanged: 3.2's pug takes his fare with the existing facing and the `eat` clip, the stand 0.6 tiles up-screen of it; no new pose |
| new | the kit's "let bridges connect the stops with a clear line at the far end of each bridge": the Molo's piers are already docks off the quay, with bridges between the quay's blocks; nothing was changed in `venice.json` (the stage is written by `scripts/venice/`, never by hand); the LOOK stops are visible from their pier heads |
| new | the kit's "redistribute fares among camps": tried (five camps) and **reverted** (the errand's walk 9% shorter, 76 s against 83 s); the fares lie where the seed has always put them; the extra play in 3.2 is the Treat roads round the pug's pitch (+12 s of walking by the autopilot's clock, from the lure of the Treats) |
| new | one opt-in engine input: the walk option `treatClear` (`ForageWalk.clear_at`, `Forage._clear_near`, passed through `Helpers.follow_leader` with `treatArcs`): treats within a radius of named points are removed when a walk starts; used by 3.4's two stealth walks only |
| new | the stage's nominal Treat count is higher than the baseline's placement laid (venice: 19, the baseline laid 11, its clusters under-fill): with arcs the stage holds more |
| new | the kit's PLAY lines that were popups would race the reader (1.2 s for 50 characters): Pierre's order (3.4) and the Marshal's third order (3.2) are notices (readable in motion) and also in the objective |
| new | `levels_2_3/hooks` "3.1-venice" is retired (the bell's clock and Pierre's pace changed on purpose); `test_venice_debt.gd` holds what it held (the bell, Pierre's three lines) |
| open | the shared entry cards (`happens`) of 3.1-3.4 are the TS's (13): they still carry the ship catalogue, the long contract and "BREAD SELLER... COUNCIL AWNING" descriptions; 3.2's toll line still opens with SIGNOR VILLANO. (the five errands share `Errand.TOLL_LINES`: 05-07 and 11 decide) |
| open | three pixel captures differ by design and wait for the owner's OK: `story-3.4`, `story-3.4-new`, `story-3.4-globe` |

## After prompt 05 (the sea)

| # | Status |
|---|---|
| C-toll-snd | the bucket's CLONG. in 4.2 plays the `hit` sound with the text popup over the bucket (the lawn's own pair), distinct from 3.1's bell (`clang`); no new sound |
| C-toll-lean | unchanged: no toll in the sea (nothing here takes a toll; 4.1's and 4.3's foes are Jack, Watson's trick and the toughs) |
| new | the kit's "bucket appears beside him and moves out of reach automatically with the same clang as the bowl": Watson comes aboard after the skiff and follows; the bucket is the `bowl` prop; `Ch4.shove_plan` picks its side from where he stands (right first, as on the lawn); `ShoveStep` slides it 0.3 s |
| new | engine order, not changed: the card of the pickup that ends a walk is cut off by the walk's own end in the same update; worked round in 4.2's and 4.3's walks only (`Ch4.hold_last_card`); every other walk with a text pickup behaves as before (4.3's knight and 4.2's Pierre's horse were never heard in the TS) |
| new | the kit's "place stores at the ovens, wells and ropewalk so a player must cross between areas": already true by the 22-of-26 quota (12/8/6 per district); the seven water skins now lie in the south square behind Jack's lanes (a required group across a rival) |
| new | the kit's "run the trail along the turn around Jack, away from the narrowest approach": two sweeps of eight, six tiles from him, to the lane mouths; one sweep point is not laid (35.5, 29.0), the kit's "visible Treat arc on the approaches" in 4.3: 11 of 15 plank points laid, the rest fall within a pickup's clearance of a store |
| new | 4.3's four men moved from a knot at the bow to places along the deck (the marshal stays at marker 3) |
| new | the kit's CUT of the marshal's `KEEP THE HOST TOGETHER. THAT IS THE WHOLE ART.` is applied; the idea survives in THAT IS WHAT HOLDS US TOGETHER. BISCUIT. |
| open | the shared entry cards (`happens`) of 4.1-4.3 are the TS's (13): 4.2's still says IT IS THIRSTY WORK, AND NOBODY THANKS HIM. WATSON IS MINDING THE BUCKET.; 4.1's the long loading speech; 5.2's and 7.9's tolls (06, 11), `Errand.TOLL_LINES` still opens with SIGNOR VILLANO. |
| open | one pixel capture differs by design and waits for the owner's OK: `story-4.1` |

## After prompt 06 (Zara)

| # | Status |
|---|---|
| C-toll-snd | no new sound: 5.2's toll is the errand's (the paw over a bolt, `eat` clip; his demand `SIGNOR VILLANO. YOU KNOW THE TOLL.`, THE USUAL APOLOGY.); the lawn's CLONG. has no twin here |
| C-toll-lean | unchanged: no new pose; the yard bolts have a clear stand and way for the pug from at least three of eight sides (tested) |
| decision | 5.2's toll line is left as the five errands share it (`Errand.TOLL_LINES`, SIGNOR VILLANO. ...): VOICE.md gives Bagnaskiz mock politeness in the dream and the short demand to the lawn; no local override, no shared change |
| new | the kit's "position eligible spent bolts so a clear turn offers an interception": two of the 26 bolts lie in the pug's yard (19.5, 17.5 and 27.5, 19.5), the 24 the walk needs beyond his range (six in the strip, five in each field, four by each of the two south-corner hounds), so a wide route by the roads (laid with Treats) never starts his toll; bark, interception, one allowed loss (spare 2 over KEEP 1) all tested |
| new | the kit's "distribute the required bolts to choose when to cross the dogs or go wide": the south corners are the hounds' ground (9.5, 30.5 and 44.5, 38.5); the layouts tried measured the field's walk by the autopilot's clock at 77.5 s (no south corners), 81.4 s (five in each corner) and 84.1 s (the one kept: 6/5/5/4/4) against the baseline's 85.5 s: none is longer |
| new | the kit's "spread crosses along two linked sides of the fight": six crosses along the north avenue and the east avenue of `zarastreets` in the north-east, 4 tiles apart at least; a heap of nine and then of eleven along the two avenues measured 9-10 s shorter (123.1 s and 121.6 s against 131.7 s) and was replaced by six spaced ones (137.0 s) |
| new | 5.3's first walk (three spot pickups, no goal) now runs through `Ch4.hold_last_card`: the last claim's card was cut off by the walk's end (the TS never showed whichever claim was last) |
| new | 5.1's marshal walks into earshot (`S.move_async` then `S.move` to marker 7, then `S.face`): the TS set him down beside the group; fixture case "5.1-marshal" retired for `test_zara.gd` |
| new | 5.5's stub moved from the board's doorstep (10.4, 7.2) to (5.2, 11.8), three tiles off both legs; `test_ch5_6_hooks.gd` translates the fixture's expectation (STUB_MOVED) |
| open | the shared entry cards (`happens`) of 5.1-5.5 are the TS's (13): 5.1's still says AN ABBOT READS OUT THE POPE'S PROHIBITION ... THE MARSHAL HAS A LONG MEMORY.; 5.2's still ends BAGNASKIZ TAKES HIS TOLL HERE TOO.; 7.9's toll (11) |
| open | the five scenes' pixel captures: only `story-5.4` exists (the letter table, the envoy's line skipped); expected unchanged |

## After prompt 07 (the winter camp)

| # | Status |
|---|---|
| C-toll-snd | no new sound: 6.1's toll is the errand's (the paw over a loaf, `eat` clip; his demand `SIGNOR VILLANO. YOU KNOW THE TOLL.`, THE USUAL APOLOGY.); no twin of the lawn's CLONG. here |
| C-toll-lean | unchanged: no new pose; the two loaves put in his yard have a clear stand and way for him from at least three of eight sides (tested) |
| decision | 6.1's toll line is left as the five errands share it (`Errand.TOLL_LINES`): 7.9's (11) is the last that decides |
| new | 6.1's baseline toll could start on one store only: of the four the seed put in the pug's yard, three (11.5, 17.5), (7.5, 15.5), (10.5, 12.5) had no clear stand for him from any of eight sides and only (15.5, 12.5) had one; two loaves are now placed there by hand (`YARD_LOAVES`, each with a stand from at least three sides) and the scatter's other six; the yard holds three stores (the third, (8.5, 13.5), is the scatter's and has no stand), the spare supply is four, at most two taken |
| new | the kit's "a tempting inner cluster near the existing dogs": four Treats by the hound in the middle of the camp (39.5, 20.5), three or four laid; the safe line is the road and the strip, outside his range |
| new | the kit's "keep Aleaume and the last half loaf clear of ambient food": the half loaf is a carried label over his head from the tally card to the choice (`S.carry`, not the mouth: eating stays possible on the tents' walk), the last approach lays nothing within 3.2 tiles of Aleaume (`treatClear`), and a 1.2 s settle follows the walk |
| new | the kit's "Jack's call competes with Aleaume's glance": it is a popup over Jack on the approach (his old line was a modal say after Aleaume's two); not at the choice |
| new | the kit's CUT of the cook's second telling: the first rumour moves to his feet (marker 6 was in the west, and the cook told it as well); the walk's start is one step from it; `test_ch5_6_hooks.gd` retires "6.2-trail" for `test_winter.gd` |
| new | engine order (05): the council tent's card (the fourth clue) was cut off by the walk's end, so the TS never showed it; it is heard now (6.2's `doneWhen`, as `Ch4.hold_last_card`); the tents' last stop (6.1) the same |
| new | the kit's "THE LEADERS KNEEL" caption and Pierre's objection keep the chronicle's words (BAH. WHAT HAVE WE TO DO IN CONSTANTINOPLE?) where the sheet's draft dropped them; the card A GOOD WORK, OF GREAT MERIT is the sheet's THE BISHOPS APPROVE (the scene's `source` keeps the reference) |
| new | the kit's "stagger the supply groups so both sides matter" (6.3): tried (biscuit in the north-west and by Watson's corner, water by Watson and beyond Jack's lane) and **reverted** (armed 11.2 s shorter, 58.1 s against 69.3 s); the groups lie where the seed has always put them, and the two arcs carry the sides (five stores within 11 tiles of Jack, six of Watson) |
| open | the BOOK rows (the THERE WAS lines of 6.1, 6.2, 6.3) are still remembered lines said at their beats, not silent `S.fx({"remembered"})`, as in 02 to 06 (13/14 decide) |
| open | the shared entry cards (`happens`) of 6.1-6.3 are the TS's (13): 6.1's still says ... AT THE FIRE THERE IS JACK, WITH DICE; AND ZAMPANO HAS HALF A LOAF OF HIS OWN.; 6.3's PIERRE WILL ASK WHAT ZAMPANO THINKS; 7.9's toll (11), 8.4 has no bowl (12) |
| open | pixel captures: see REVISION-LOG entry 07 (`story-6.2`, `story-6.3` are the two that exist for this level) |

## After prompt 08 (Pierre and the city)

| # | Status |
|---|---|
| C-doge-line | the kit's EDIT of 7.2·02 (GIVE ME THE BANNER OF SAINT MARK. PUT ME ASHORE.) **kept with its first sentence**: I AM OLD AND BLIND. GIVE ME THE BANNER OF SAINT MARK. PUT ME ASHORE. The prompt asks the scene to echo the Doge's great heart (1.2: A GREAT HEART IN THAT LITTLE BODY? ... FIRST ASHORE!; STORY.md: "the old, blind Doge asks to be put ashore"), and the Book's line (A BLIND MAN WAS CARRYING IT) is not read on an ordinary run: without the sentence the blind man is only a sprite. DECISIONS.md records it |
| new | engine order (05) again: 7.1's walk ends on its last marvel, and the card of that pickup was cut off by the walk's end (`Ch4.hold_last_card`): with the roofs last, the roofs' EVERY ROOF IS FULL OF PEOPLE STARING BACK (the turn in the view) was never shown; it is heard now whichever marvel is last |
| new | the kit's "short line leading off the first viewpoint to another public site" (7.1): two arcs of Treats from the quay and the walls to the domes' road (the passage by the walls, or along the square), none within 8 tiles of the roofs |
| new | the kit's "turn around the camp by two approaches" (7.2): two ways back to the camp laid in Treats on the first walk's arcs (west road; middle road), clear of the fight round the banner; the middle way crosses the line he walks up (any way from the east does), so a treat there may be eaten on the way up |
| new | the kit's "let the opposing line move first, give the player time to see it" (7.3): `yield_line` at 1.0 s of the held halt; `S.wait(1.0)` before the card; **the emperor, the second axe-man and the second rider are off the right edge of the narrowest upright view (216 px) at the halt**: three of six in view, four at 270 px, all sideways (CUES-FOR-12.md) |
| new | 7.3's PLAY row (FLANDERS FIRST!) is a popup over Flanders at the walk's start, not a line the player waits for; the crowd notices are shorter; the pot's walk is LOOK AT THE POT OR RIDE TO THE CANAL. (`smoke_band.gd` matches LOOK AT THE POT) |
| new | `test_ch7_hooks.gd`: the TS-recorded cases got named tables (PICKS, RENAMED, ADDED_SAYS, STOP_AT, RETIRED): "7.2-landing" retired (the first walk's treats lie elsewhere), "7.3-charge" and "7.3-legs" stop before the yield |
| decision | the BOOK rows (the THERE WAS lines of 7.1-7.3) stay remembered lines said at their beats, as in 02-07 |
| decision | the shared entry cards (`happens`) of 7.1-7.3 are the TS's (13): 7.1's still says ... SO THAT THE CITY CAN SEE ITS PRINCE AND OPEN ITS GATES.; 7.3's still previews Flanders and the woman on the wall |
| open | 7.9's toll (11), 8.4 has no bowl (12), 1.3's entry card (13), the BOOK rows (13/14) |
| open | pixel capture `story-7.1` differs by design, not recorded (the owner's OK; DECISIONS.md "Pierre and the city") |

## After prompt 09 (the courtyard and the fire)

| # | Status |
|---|---|
| C-niketas-look | the kit's EDIT of 7.4·03 (YOUR PRINCE PROMISED THEM OUR MONEY. LOOK WHILE IT IS HERE.) **kept with YOU MAY LOOK. in front**: the remembered line (THERE WAS A CITY, AND IT LET ME IN TO LOOK.) answers it. DECISIONS.md records it |
| C-woman-line | the kit's EDIT of 7.5·04 (I CANNOT SEE MY STREET. TAKE ME BACK TO THE COURTYARD.) **kept with YOU WALKED IT.**: it is why she asks the small dog now that the objective no longer says ALONG THE STREET YOU LEARNED; the parenthesis naming her household and the sailor are cut as the kit says |
| new | engine order (05) again: 7.4's four sights and 7.5's three chests are walks that end on their last pickup, whose card was cut off by the walk's own end (`Ch4.hold_last_card`): the courtyard's LAMP, FIG TREE AND CUSHION card and the empty chest's EMPTY, WITH AN APOLOGY IN IT. were never heard when they came last; both are heard now whichever is last |
| new | the kit's "mark an early corner towards the courtyard using Treats and a recognisable existing prop" (7.4): the corner is where the Mese's colonnade ends (its last column, (43, 43)) and the Sphorakion street turns south to the door; `CORNER_ARCS` (9 points) lies on the way 7.5 leads the woman (tested within 2.2 tiles) and 7.5 lays it too; `VISIT_ARCS` (39 points) are the two ways from the landing (the Embolos; the south street) and the ways off to the column, Hercules and the palace. 160 Treats lie in the city in all; the autopilot eats 83 for 56 |
| new | the kit's "keep the household in view without adding a prop" (7.4 Bowl): a woman of Niketas's household (the actor 7.5 leads home) stands in the courtyard, and the door is drawn with the courtyard's threshold (the landmark 7.5's goal drew already, now `Ch7.COURTYARD_DOOR`), so that the family, the lamp's place and the doorway are recognisable the second time. No lamp prop: the lamp is the card's word |
| new | the kit's "show who starts the violence" (7.5): two pilgrims and a Greek neighbour in the Embolos up from the fire's start (`Ch7.MOB_AT`), idle, clear of the way, removed with the smoke; one pilgrim cries BURN IT! once (a popup). Not on the narrowest upright view at the start of the escort (the Embolos is 8.8 tiles away); on screen as he crosses its mouth |
| new | the kit's "Quiet" for 7.6: both walks `forage: false` (the baseline autopilot ate ten Treats in the throne room): a walk at a walk has nothing to turn aside for |
| new | each actor placed draws once from the global stream: the household woman (7.4) and the three in the Embolos (7.5) shift every later draw (`test_ch7_hooks.gd` `ADDED_DRAWS`); the whole-run playtests move on the shifted stream (level 8 +2 s first, +3 s random; 7.9 varied ±30 s in an intermediate run on another stream: that scene's length depends on its own random layout) |
| decision | the BOOK rows (the THERE WAS lines of 7.4-7.6) stay remembered lines said at their beats, as in 02-08 |
| decision | the shared entry cards (`happens`) of 7.4-7.6 are the TS's (13): 7.4's still says ... REMEMBER THE STREET. HE WILL NEED IT.; 7.5's previews the chests, the doge, the fire and the woman; 7.6's the whole walk and the dream running short of faces |
| open | 7.9's toll (11), 8.4 has no bowl (12), 1.3's entry card (13), the BOOK rows (13/14) |
| open | pixel captures `story-7.5` and `story-7.5-fog` differ by design, not recorded (the owner's OK; DECISIONS.md "The courtyard and the fire") |
| FINAL-VOICE | `FINAL-VOICE.md`: overrides for 7.7-7.9, 8.1-8.4 and FRAMING.md; nothing there was applied to a game file |

## After prompt 10 (the breach and the oath)

| # | Status |
|---|---|
| FINAL-VOICE applied | 7.7·01 (BRING IN EVERYTHING YOU TAKE, AND DECLARE IT. NO HAND ON A WOMAN, A PRIEST OR A NUN. SWEAR ON THE SAINTS.: the oath holds both terms 7.8 and 7.9 quote), 7.7·04 (FRIDAY FAILS keeps HE HAS HEARD THAT BEFORE., with Sunday's absolution inside the one card), 7.7·07 (GO THITHER! COME HITHER! YOU, LITTLE DOG, AT THE ROPES: SIT.), 7.8·02 (NIKETAS WRITES:), 7.8·05 (ALL RIGHT! ALL RIGHT! was already the game's line: unchanged); 7.7·13/14/16/11/12 and 7.8·03/04/06/07/08 as the sheet. The 7.8 stage override is applied for the woman only (see below) |
| C-pilgrim-speaker | the kit's 7.8·04 and 7.8·06 drop the parenthesis (THE PILGRIMS); the lines are now said by `pilgrim` (were `knight`): the pilgrim is the stage's `p1`, the one he calls to, so the box's label and portrait are the figure he called; HE IS RIGHT (his own call) and THE GREEK IS RIGHT (Niketas's) stay the two branches. DECISIONS.md records it |
| C-saidnothing | 7.8·07 is ZAMPANO HEARD EVERY WORD NIKETAS SAID. (the sheet's draft, as FINAL-VOICE says): the scene never says he made no attempt on a branch that may include a drowned one |
| new | 7.7: all three walks `forage: false` (a quiet scene: the kit says no Treat trail to the hidden path; two lay on the guide's walk and one on the gate's; the autopilot ate one) |
| new | 7.8: **the street is bare ground for the call**: the look keeps its Treats (147 on the city, the autopilot eats 36), and at the page turn `Forage.clear_near(ctx, stand, Ch7.OATH_BARE)` (a small additive static in `story/walk/forage.gd`, the `treatClear` rule at a page turn) removes those within 16 tiles of where he stands (12 lie there on the baseline, which the autopilot's route eats on its way: a person who took another way leaves them), and the call's walk is `forage: false` (no laying, no bully: level 7's bullies come for a Treat 10 s into a walk: none came in a 16 s silence even without the guard, so the guard is defensive) |
| new | 7.8: the household's `family` actor is the woman of 7.4 and 7.5 (`householdWoman`) where the TS stood a `greek`: no new line, no new actor, no new draw. **No lamp prop** in the street: the voice line says WITH THE LAMP and 7.9 (11) makes the lamp recognisable |
| new | 7.8: the objective LOOK AT THE CHURCH AND THE HIPPODROME. and CALL THEM TO THEIR OATH IN A LULL OR STAND SILENT. (the lull HUD and the drowned notice are 2.2's: A LULL: NOW!, the street is loud, the call lost under the noise) |
| decision | the clock of 16 s starts with real control (the walk, after the household line) and a call made in the step the clock runs out still wins (the press is handled before the clock is read): tested at the boundary |
| decision | the BOOK rows (7.7·18, 7.8·09) stay remembered lines said at their beats, as in 02-09 |
| decision | the shared entry cards (`happens`) of 7.7 and 7.8 are the TS's (13): 7.7's still previews the whole scene; **7.8's still says HE CAN SAY IT, OR STAND AND SAY NOTHING, which a drowned attempt contradicts** (13) |
| open | **8.2's silent branch says ...THAT WAS NIKETAS. IT WAS HIS DOORWAY. I SAID NOTHING.**, which is wrong on the branch with a drowned attempt: the sheet's 8.2·08 (...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.) is the fix, and 12 owns 8.2 (10 did not edit it; the scene test reads the baseline's words) |
| open | the pilgrims `p1`/`p2` wander, so the dialogue gesture (`DialogueGestures`: only an idle actor of the speaker's portrait gestures) does not play on their reply: the speaker is the box's label and portrait, not a gesture on the stage (12/13 if a human run shows it unclear) |
| open | Jack's crossed fingers (7.7) are a words-only gesture (SO HELP ME GOD. (FINGERS CROSSED.)): the cast has no such animation |
| open | 7.9's toll (11), 8.4 has no bowl (12), 1.3's entry card (13), the BOOK rows (13/14) |

## After prompt 11 (the lamp and the common pile)

| # | Status |
|---|---|
| C-toll-79 | **resolved**: the live errand lays **16** ash things (the literal reads 13 entries: the three church lamps by the crowned Bagnaskiz's spot are both placed (`at`) and scattered (`count: 3`), six lamps in all), **12 to find**, the toll's spare supply 4 (`COMBAT.TOLL.KEEP` 1, `TAKES` 2); the kit's notes disagreed (literal 13, validator 14, helper 16): the helper's 16 is right; docs/STORY.md already said 12 of 16. Kept as the TS's |
| new | engine order again (05, 07-10): **the lamp's card (STILL WARM FROM LAST NIGHT) and the pedestal/column walk's last card were never heard** (each ended its walk); `Ch4.hold_last_card` on both walks |
| new | the lamp's owner before the choice: the woman of 7.4/7.5/7.8 (`householdWoman`) at 7.4's courtyard spot, facing him, the gate drawn (`ensure_exit_landmark`, as 7.4/7.5/7.8); she turns NW (back into the courtyard) once he has chosen. No line, no lamp prop in the courtyard (the lamp is the street's) |
| new | what declaring does: the declared lamp is laid on the pile (a `lamp` prop at the pile marker + (0.8, -0.1)) before THE PILE card |
| new | the taunt: EVEN NOW, SIGNOR VILLANO. as a violet popup over the crowned pug (`ctx.say_over`), once, when his feet are 18 px inside the view's sides and 64 px below its top, only while his toll is `ready` (a toll started first spends it); then his toll's ready clock is held to 2.5 s at least (`Ch7.TAUNT_GAP`). The full demand stays the shared `Errand.TOLL_LINES` "go" (not changed). On the autopilot's route the toll never happens (it routs the pug); on scripted approaches the taunt comes first in 216x400, 430x200 and 341x211 |
| new | Treat arcs (`Ch7.ASH_ARCS`, 15 points two tiles apart, all laid; the stage's own count 95) east along the three avenues from the posts and the pile. A first set of 28 points cut the armed autopilot's walking by 10 s (171.1 -> 161.2 at Supervillained 90) and the whole-run 7.9 by 11 s (175 -> 164 walk, Treats eaten 79 -> 62): fewer of the stage's own lay off the route to turn aside for; 15 points: 170.7 armed, 164.7 unarmed |
| rejected | the kit's "space ash groups along these crossings" (Extend): three layouts measured (unarmed walking, Supervillained 90: 150.9, 152.7, 141.2 s against 162.3 with the TS scatter; baseline 160.3): every grouping shortened the gathering. The TS scatter stays |
| new | the level's treat raider (EMPEROR_AT_THE_TREATS: SIGNOR VILLANO. THE EMPEROR TAKES HIS SHARE.) came on one intermediate unarmed run's pile walk (a free walk, eligibility as before; the errand's foes are gone then: no second crowned pug at once). Not seen on the final runs |
| new | `record-chapters` for 7.9 needs `--only=7.1,...,7.9 --head`: `_dream_hold`'s card and `ASHES_ERRAND`'s objective are in the chapter's head; the head's literal entries are now numbered by their .gd line (the TS's provenance replaced, as the recorder does); 7.1-7.8 unchanged |
| decision | the BOOK row (7.9·21) stays the remembered line said at its beat, as in 02-10 |
| decision | the shared entry card (`happens`) of 7.9 is the TS's (13): it still previews the whole scene, BAGNASKIZ IS THERE UNDER ANOTHER CROWN, STILL TAKING HIS TOLL and the hold; the kit's cue THE LAMP FROM NIKETAS'S COURTYARD. DECLARE IT OR HIDE IT. is 13's |
| open (owner) | LI RIKE HOMME / LI POVRE CHEVALIER: no scene speaks them now (6.1's line went in 07, 7.9's in 11); the glossary's KNIGHT entry keeps both (`test_campaign.gd` `UNSPOKEN_ON_PURPOSE`). Whether the glossary keeps them is the owner's to decide |
| open | 8.2's silent branch I SAID NOTHING (12), 8.4 has no bowl (12), the shared entry cards (13), the BOOK rows (13/14) |

## After prompt 12 (the homecoming)

| # | Status |
|---|---|
| FINAL-VOICE applied | 8.1 (no change to the sheet), 8.2·06 (I HEARD YOU. YOU BARK IN YOUR SLEEP.: the original kept), 8.2·10 (I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE.), 8.2·08 (HIS DOORWAY. HIS WORDS.), 8.3's objective (NO ARMOUR. AT A WALK, TO THE BOWL.), 8.3·08 as a popup (MAN. HE STEPPED ASIDE. over Watson 0.8 s after the pug moves: the pug's retreat itself silent), 8.4·10 (THEY WERE SHOUTING. WE WENT ON. AT A WALK., on `vanguard`), 8.4·11 (AND THE LADIES ON THE WALLS... THEY THOUGHT I LOOKED LIKE AN ANGEL.: the original); the rest as the sheet |
| C-saidnothing | **resolved**: 8.2's non-enforced branch is ...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.; tested on silent and undecided and after real drowned attempts in 7.8 (`test_oath.gd`) |
| C-8.4-bowl | **resolved**: the neighbourhood reloaded for 8.4 has no bowl (props are per stage): `Ch8.stage_bowl` reuses a bowl prop the stage has, else places the same prop at the rim (13.5, 3.5); one bowl, no reward, nothing to press |
| C-8.4-dog | **decision for the owner**: the TS's last dog is `crowdC`, which has no `eat` clip (its sip could not be seen; no art by code). The dog is now Sbrimbrulòn, 1.3's drinker, with 1.3's sip (STAND past the rim, facing N, `eat`, the drink). If the owner prefers a stranger dog, a delivered drinking clip for `crowdC` (or another dog with `eat`) swaps in with one word |
| new | 8.3 staged as 1.3 left the lawn: the bowl at the drag spot (14.6, 2.4), the pug at the toll's stand over it (facing S), Jack at his spring spot (14.4, 4.3), Watson at (15.3, 2.6); the pug steps aside to the lane's upper edge (12.6, 2.0) (the bowl's corner is closed by the hedge, a tree and Watson: every other way out crosses the bowl or the lane), Jack back to (16.5, 4.5) |
| new | 8.3's yield rule: the demand up 1 s, Zampanò within 3.4 tiles of the pug and moving on (not stopped, not stepping back). A first version used "friends not waiting", which let the pug yield to a player who had just stopped: caught by the no-bark test, changed |
| new | 8.3's walks have no `doneWhen` end: a walk with neither goal nor pickups ends only by `w.complete` (`doneWhen` is an extra condition: the first run stuck the autopilot for 7 min) |
| new | 8.4's drink beat: the world's `camera_target` on a plain Entity at (18.75, 3.75) (between the rim and her gate: the bowl, him and Santina on the 216 px view), Sbrimbrulòn's two moves (round the bowl, then the sip spot), the sip, 1.8 s; moves and waits, never a card: rapid taps do not skip it (tested) |
| new | 8.4's long way round: twelve of the 34 on two forks (`Ch8.LONG_WAY_FORKS`), 22 scattered; a first layout (NE + SE) cut the autopilot's walk 126 -> 112 s and was rejected; the kept one (NE + NW) walks 126 s, as the scatter on this tree |
| new | 8.4: Gomona came in on top of the bowl (13.5, 3.5): she comes in at (13.5, 4.4) now; the bullies' flight along the lane still crosses the rim at a run (1.4's paths) |
| new | 8.2's TS fixtures kept in `tests/samples/campaign/ts/` for `test_chapter_scripts.gd`'s recorder proof (as 1.1's) |
| decision | the BOOK row (8.1·07) stays the remembered line said at its beat, as in 02-11 |
| decision | the shared entry cards (`happens`) of 8.1-8.4 are the TS's (13): 8.3's still lists the gang's three tricks and says NO ARMOUR, NO SWORD; 8.4's previews the whole errand and the gate |
| open (owner) | the `story-8.1` capture differs on purpose (the shorter objective): not recorded |
| open | the pilgrims' reply without a gesture (13 if a human run asks), the shared entry cards (13), the BOOK rows (13/14), LI RIKE HOMME / LI POVRE CHEVALIER (the owner) |

## After prompt 13 (the framing)

| # | Status |
|---|---|
| FINAL-VOICE applied | FRAMING rows: level 7's opening CONSTANTINOPLE, JUNE 1203. (date and place only); level 7's Professor, the two ending frames, the meter table, the other cues and asides as drafted |
| C-happens | **resolved**: all 37 entry cards are the scene sheets' cues (36 changed here; 1.0's in 02); 8.3's no longer lists the tricks, 8.4's no longer previews the gate, 7.8's no longer contradicts a drowned call, 7.4-7.9's no longer tell their scenes |
| new | the entry flow: `StoryCards.sub_level_card(ch, sub, replaying, with_chapter)` and `StoryFlow._show_sub` show a fresh level's opening over its first cue on one card (the level card's ground); `level_card` is kept as the TS's (the card fixtures' renderer) and no flow shows it |
| deviation | level 2's opening: the kit's THE FOURTH CRUSADE. IN HIS DREAM ZAMPANO TAKES CLARI'S PLACE. is 61 characters: past 60 (`StoryCardScene.LONG_TEXT`) a card text is a sideways body and the scene's id and cue would go in the left column under the level, out of reading order; now THE FOURTH CRUSADE. DREAMING, ZAMPANO TAKES CLARI'S PLACE. (57) |
| new | the recorder's `--chapter=<n>`: a level's `intro` and `professor` re-recorded in `campaign/chapters.json` in place; the literals re-recorded with `--head` for every chapter (the heads' entries numbered by their .gd line: ch1 3, ch8 24 provenance changes, no text change beyond the framing's) |
| new | the TS's endings' copy kept for the fixtures (`StoryChaptersFixture.TS_ENDING_BODY`, `TS_NOTES`), `ending_card` and `ending_notes` take the copy as a parameter (default the live one) |
| found | the save's play time is read back by Godot's float parser, not correctly rounded (10.716666666666779 saved, 10.71666666666678 read): a JSON comparison of a long real scene's state with its save differs in the last digit; the new flow test compares completion and flags (the known trap, CLAUDE.md) |
| gap (story check, observer's view) | with the previews gone: 5.3's brawl no longer says the Venetians and the pilgrims fell out (the objective says GET HOME THROUGH THE BRAWL); 5.5 no longer says nobody sails in winter (level 6's opening says ZARA, WINTER 1202-03.); 7.6's "the dream is running short of faces" is gone (the cards carry the emperors). Pending a human run; 14 if a player misses them |
| measured | the framing's words: 2,984 -> 378 (happens 2,478 -> 261; openings 242 -> 37; asides 264 -> 80); the endings 69 -> 13 and 56 -> 11 words; the notes 7-18 -> 5-9 words; 53 -> 46 cards between scenes in a whole run (7 taps and 7 glitches fewer); the autopilot never reads cards: the playtests and saves are identical |
| open (owner) | the `story-professor` capture differs on purpose (level 1's aside): not recorded |
| open | the BOOK rows kept as remembered lines (14), the last dog's casting (owner), LI RIKE HOMME / LI POVRE CHEVALIER (owner), the pilgrims' reply without a gesture (14 if a human run asks), the reference web build `reference-web-63faa6f/` is not in the restored notes (rebuild it from `63faa6f` for the human comparison) |
