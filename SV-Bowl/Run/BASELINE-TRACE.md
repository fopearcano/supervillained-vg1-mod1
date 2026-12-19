# Baseline trace (prompt 00): what the accepted Godot game does before any edit

Base: `63faa6f` (accepted port `a48eab3` + the committed kit). Static reading of the live source unless a line says
"run". Items from two read-only helper reports are marked **(helper)**; I spot-checked the constants and the 2.2 errand
against `config.gd` and `ch2.gd`, and the validator at `errand.gd:185`. Anything not read or not run is marked PENDING.

## 1. The two lawn layouts (same map, two staging sets)

Both visits to the bowl use the stage `neighborhood` (`godot/data/maps/neighborhood.json`, 26 x 24, theme greenzone).
The lane is rows 1-5 (x 8-17 is the "common lawn" room between the garden gates at marker 2 (7.5,3.5) and marker 5
(18.5,3.5)); Santina's gate is marker 8 (21.5,3.5) with the bars at (22.5,3.5) and her at marker 9 (23.5,3.5). Row 6 is
a hedge with two openings: marker 6 (12.5,6.5) straight below the bowl room, and an unmarked gap at x 20.5 (y 6.5). The
south half (rows 7-22) is the park lawn with its fenced ring and the lower lane (rows 10-11) that joins the two
openings. `STORY_MAP_KEYS` also lists a second map `lawn` (18 x 26); **no chapter loads it** (only the debug stage
walker and frozen fixtures name it).

| | 1.3 (`ch1.gd:332`) | 8.3 (`ch8.gd:272`) |
|---|---|---|
| Player start | (10.5, 3.5) facing E | marker S (2.5, 3.5) facing E |
| Bowl | placed at marker 1 (13.5, 3.5); moved to (14.6, 2.4) by the CLONG step | placed at (14.6, 2.4) from the start |
| Bagnaskiz | (13.5, 2.6) facing S; steps to (13.2, 3.1) with a bark emote | (13.5, 3.4) facing the player; later goto (14.5, 4.6) at speed 1.4 |
| Jack | (16.5, 4.5) facing the player; later teleported to (18.5, 3.5) to cut the east gate | (12.5, 2.4) facing the player |
| Watson | marker 7 (14.5, 2.5) facing SW | (15.3, 2.6) facing W |
| Other dog / friends | Sbrimbrulon (13.5, 4.2) walks to (20.5, 4.5) "drinks" | Sbrimbrulon (3.4, 4.4) and Confusione (3.4, 2.4) follow, wait if he flinches |
| Lines | "DRINK, SBRIMBRULON. TAKE YOUR TIME."; paw line with YOU KNOW THE TOLL; Jack "EVERYBODY! COME AND WATCH!" | "THROUGH THE OPEN DOOR, THE BOWL..."; "SIGNOR VILLANO. THE PAW. YOU KNOW THE TOLL."; Jack "PAAARDON..."; Watson "OOPS, MAN..." |
| Player's task | `S.ask` (offer paw -3 Supervillained + `pawOffered`, or look at the water), CLONG, Watson, then a walk to marker 8 with checkpoint 6 | walk to (12.4, 3.5) with `noRun`, flinch waits friends, Bagnaskiz steps aside, DRINK walk, bowl back to (13.5, 3.5) |
| Baseline autopilot time | 22 s (16 s in the walk) | 8 s (3 s in the walk) |

Real route of the 1.3 escape (`ch1.gd:374-381` pilot and the map): bowl room -> hedge gap 6 (12.5, 6.5) -> down to the
lower lane (rows 10-11) -> east -> up the far gap (x 20.5) -> marker 8. The upper shortcut (gate 5, x 17.4-18.9, y 2-5) is
blocked by `Helpers.block_gap` with Jack teleported to (18.5, 3.5), "NOT THIS WAY, SIGNOR!" and the one-time notice
"JACK CUTS HIM OFF. THE HEDGE IS ALWAYS OPEN". Respawn anchor: checkpoint "6". In the lower lane a joke cycles every 2.4 s
("AND THEN HE OFFERED THE OTHER PAW!" ...).

## 2. The 1.2 -> 1.3 handoff

- 1.2 stage `neighborhood` from `S` (2.5, 3.5) facing NE; Jack at marker 2 and a passing dog (`crowdC`); two walks end
  at marker 1 (13.5, 3.5). Last lines: "I WAS LEAVING ANYWAY.", Honour shard + Supervillained gain, then
  `THERE WAS A GATE, AND IT WAS A CHIHUAHUA.` (remembered).
- Between the scenes the flow does: `_finish_sub` -> `Progression.next_unfinished` in the same chapter -> glitch ->
  `_show_sub(ch, 1.3, with_chapter_card=false)` -> **the 1.3 sub-level card (tap-driven, `happens` text: "...A PAW, AND
  THE USUAL APOLOGY... PAY IT, OR FIND ANOTHER WAY HOME.")** -> glitch -> `start_sub` -> a new `StoryScene` -> `set_stage`.
- So control does **not** carry over: the world is destroyed and rebuilt, the dog reappears at (10.5, 3.5), three tiles
  west of where 1.2 left him (13.5, 3.5, the bowl marker). Nothing makes him walk the gate twice, but he does not keep the
  position either. The same applies to the standalone default 1.3 spawn (debug entry) - same (10.5, 3.5).
- Ordinary-path text before the first live control in 1.3: sub-level card (tap) -> card "THE BOWL / THE BAND'S TOLL" (1.6 s)
  -> say Bagnaskiz -> walk of 2 s (`S.move`) -> say paw/toll -> say Jack -> **ask THE PAW, ZAMPANO. (must answer)** -> CLONG
  -> say Watson -> walk. Roughly 4 taps + 1 forced choice before the walk.

## 3. The last moments of 1.5 (`ch1.gd:520-558`)

Order: stage `study` (bed at marker 0, Confusione at 6, Professor at 2) -> carry ball -> card HOME / "TIRED OF THE RUNS AND
THE BULLIES" (1.8 s) -> Professor "...AND THEN THEY WENT TO SLEEP..." -> ask "IS THAT HER BALL?" (promise: +3 Sentiment,
`ballPromise`; or hold it tighter) -> reply -> walk "FIND YOUR DOG BED" (`noRun`, yawn at 1.2 s) -> `drop_carried` -> ball
placed at bed + (0.35, 0.1) (**unconditional: both answers**) -> remembered "THERE WAS A BED, AND IT WAS THE ONLY PLACE THAT
WAS MINE." -> Professor "...AND IN THE SPRING THEY SET OFF FOR VENICE, WHERE THE SHIPS WERE. THE MONEY WAS ANOTHER
MATTER." -> `S.wait(0.8)` -> card UNDER THE DESK (no `seconds`: tap-driven). The kit's slot for the approved sentence
(after the Venice aside, before the hem card) is therefore **between the last Professor step and `S.wait(0.8)`**; no
Zampano line exists there today. The kit row 1.5.05 anchor ends "SOMETHING"; the port's is "...NOW SHE BELIEVES IN SOMETHING."
(consistent). 8.2 re-places bed and ball at the same marker (`ch8.gd:170-173`).

## 4. How 8.4 loads its props (`ch8.gd:347-453`)

- First stage `longWayRound` (errand: 34 treat pickups, need 27, seed 84, `"walk": {"forage": false}`, 7 foes, no toll).
- Then `set_stage("neighborhood", at (19.5,3.5))`. `StoryStage.set_stage` (`story/engine/stage.gd:48`) **destroys the old
  world** and builds a fresh one from the map rows; props enter only through `Helpers.place_object`. 8.4 places only Santina
  (marker 9) and the ball (21.4, 4.2). **No bowl is placed in 8.4** (the only `"bowl"` placements in the tree: 1.3, 8.3 and
  4.2 `ch4.gd:193`). The "another dog takes a drink" is a `crowdC` actor walking from (9.5,3.5) to (12.6,3.5) plus the voice
  line; there is no bowl to drink from and no drinking pose. **Drift vs. the kit** (BOWL.md: "verify the bowl still exists
  after the neighbourhood reload"): it does not. Static reading; runtime confirmation PENDING (no screenshot recipe exists
  for 8.4, see 9).
- Last steps: voice line about the other dog and Santina's paw -> `fx {ballReturned, courtesy84: "unanswered"}` -> card
  "CUT." (1.6 s, dim 1) -> `ctx.apply({"remembered": "WHO TOLD YOU THEY SAID THAT?"})`.

## 5. Toll rules, banter, lean, eligible items in 2.2, 3.2, 5.2, 6.1, 7.9 (helper, spot-checked)

Mechanism: `Errand.errand(DEF)` with a foe entry `"toll": true` writes `fight.toll` and `fight.tollLines`; rule
`systems/combat/toll.gd`, walk integration `story/walk/combat.gd` (`_update_toll` l.754-835), eligible stores
`story/walk/walk_step.gd` l.320-340. Constants (`Config.COMBAT.TOLL`, `config.gd:936`): MIN 2.4, RANGE 6.0, REACH 5.0,
TARGET_MIN 2.5, SEEN 4.6, TAKE 1.5 s (contest window), BITES 2, FIRST 3.0 s, COOLDOWN 8.0, AGAIN 4.0, RETRY 0.25,
TAKES 2, KEEP 1, SPOT_SLACK 0.35, SPEED 3.2.

| Scene | Def | Toll foe | Stores / need / margin | Notes |
|---|---|---|---|---|
| 2.2 | `Ch2.ALMS_ERRAND` (`ch2.gd:22`) | `bagnaskiz` (21.5,17.5), 2nd of 4 | 18 coins (deniers) / 16 / 2 | one take effectively (second refused when spare drops to 1); bark only |
| 3.2 | `Ch3.FARES_ERRAND` (`ch3.gd:74`) | `bagnaskiz` (59.5,16.5) | 30 / 26 / 4 | fares |
| 5.2 | `Ch5.QUARRELS_ERRAND` (`ch5.gd:26`) | `bagnaskiz` (23.5,18.5) | 26 bolts / 24 / 2 | spent bolts |
| 6.1 | `Ch6.RATIONS_ERRAND` (`ch6.gd:31`) | `bagnaskiz` (11.5,14.5), 1st of 6 | 44 / 40 / 4 | rations |
| 7.9 | `Ch7.ASHES_ERRAND` (`ch7.gd:173`) | `bagnaskizEmperor` (21.5,34.5) | need 12; **count PENDING**: my read of the `things` literal gives 13 (7 plunder north + 3 pinned lamps + samite + paten + lamp) but the validator needs `pickups - need > KEEP` (>=14) and the helper reported 16; read at runtime | 3 church lamps are pinned near the toll spot "his toll has stores to take"; Jack `cutOff` foe blocks tolls while he rushes |

Eligible: only the walk's own `pickups` of kind `coin`/`relic` **without** `text` or `effects` (`_tollable`). So ordinary forage
Treats (never pickups), the walk goal, the kit piece, the story lamp pickup (it carries `text`: "STILL WARM FROM LAST
NIGHT"), carried sacks (sack-race hooks) are structurally outside it; **no code names a ball, water or purse exclusion**
(none is needed: they are not pickups). Note the small church lamps of the 7.9 errand *are* eligible; the story lamp is
not. `Toll.spare_for` / `toll_allowed` keep the quota and one spare; the take is silent (no sparkle/effect/onPickup) and
not counted; no hearts, meter, flag or Book line comes of it.
Flow: ready (FIRST 3 s) -> go (warning sound "warning", goto the stand 0.6 tiles behind the store, dotted tether + violet
ring) -> take (1.5 s, `eat` clip x2 bites, facing the store, ring fills) -> interrupts: bark/blow stagger or being shoved
> 0.35 tiles = "stopped" (cooldown 8), Zampano on the store = "foiled" (8), store no longer spare = abort (4) -> taken:
removal, sound "laser", line, resume chase. Retreat is the fight's normal rout ("SEE YOU AT THE BOWL.").
Banter (violet, rate limited 1.2 s): go "SIGNOR VILLANO. YOU KNOW THE TOLL."; take "THE USUAL APOLOGY."; again "AND THE
OTHER ONE."; stopped "..."; foiled "YOU CAN PAY, LATER."; routed "SEE YOU AT THE BOWL."; 7.9 overrides stopped "A
DIFFERENT CROWN, THEN." and foiled "EVERYONE WILL PAY, LATER."; one-time notices "BAGNASKIZ'S TOLL: BARK, OR TAKE IT FIRST"
and "HE TOOK HIS TOLL. THERE ARE STILL ENOUGH TO FIND".
**Actor lean / paw pose:** none exists. The toll actor faces the store (`face_toward`) and plays the pug's `eat` clip (8
frames, 110/100/100/90/180/90/90/120 ms, fitted to the 1.5 s take). The pug has no `drink` clip; Zampano's `drink` maps to
his `eat` clip (`entities/zampano.gd:45`). `bagnaskizMarshal` has no `eat` clip and is rejected by the validator.
**Sounds:** "warning", "laser", "hit", "flee"; there is no bell or bucket sound in the toll; "CLONG." is text plus "hit".
**What works already:** the full toll cycle with its pilot and tests (`test_toll.gd` ~40 tests, `test_errand.gd` per-scene
margins and lines, smoke group `toll`, screens scenario `toll`); the baseline playtest reports carry no toll column.

## 6. Forage, placement, bark and scare support (helper, spot-checked)

- `story/walk/forage.gd`: one layer per scene+stage; the first walk with `forage != false` lays treats
  (`ForageRules.forage_seed("<id>|<map>")` FNV-1a; count = round(reachable tiles x 0.047), max 160, groups
  row/arc/circle/diamond/s via `Placement.place_treats`), later walks only `_clear_around` the goal (2.5) and things (1.2).
  Stage memory (`LEFT[map]`) keeps eaten treats/piles within a scene; it does not cross scenes. Digestion persists in
  `state.belly`. Raiders need >= 6 treats, a "free" walk (no pace/onAction/noRun/...) and a chapter raider list (ch2-7;
  **none for ch1 and ch8**).
- **No narrow opt-in placement input exists**: `ForageWalk` carries only `lay, goal, things, kit, raiders`. The nearest
  existing path for a scene-placed treat is `S.walk({"pickups":[{... "sprite": "treat"}]})` (counts toward `collected`,
  feeds digestion through `ate_thing`, clears forage within 1.2).
- 1.3: no `forage`/`kit`/`onAction` key: its first walk is the "GO HOME BY SANTINA'S GATE" walk on seed `1.3|neighborhood`.
  Treats are laid (count PENDING at runtime; helper's estimate ~20 by tile count, ignoring clearance) but the autopilot
  pilot (`ch1.gd:374`) returns a target on its first legs and `_pilot_forage` stands down for a target hint, so the
  baselines eat 0 there (1.2 on the same map ate 5). **Kit claim confirmed: zero Treats eaten in 1.3 in both archived
  reports; it says nothing about reachability.**
- 8.4: `Errand._start` scatters the 34 treat pickups with `Rng(84)` (best-of-candidates, far from the player and from each
  other); `need` 27; ordinary forage off; digestion still fed.
- Bark: a story walk's BARK goes to `Combat.bark` (`combat.gd:330`: `start_action("bark")`, sound, "WOOF!") unless the walk
  has `onAction` named BARK, in which case `onAction` runs instead and **`onBlow` / `Forage.barked` do not fire**. The 1.4
  walk is the precedent for scaring actors from a story walk (per-actor bark counters, `emote("hurt")`, `goto` flee).
- Scare: the park's ambush (`systems/green_zone/ambush*.gd`, `threat_logic.gd`) is Green-Zone-only (no reference from
  `story/` or `content/`). Constants: SCARE_TIME 2.4, SCARE_MIN 0.6, BARK_BACK_RANGE 3.6, BARK_BACK_CUT 0.6, LEAVE_TIME 2.2.
  A story walk can reproduce the shape with existing hooks (`onUpdate`, `onAction`, `set_behavior`, `start_action("scared")`)
  but no generic story-side "scare" helper or state exists. `docs/baselines/gz-ambush-scare.png` shows the park's staging.

## 7. Untested camera and input assumptions for the pilot (helper + own reading)

1. Camera framing of the top lane in portrait vs landscape on the real map: tests use synthetic bounds
   (`test_core.gd:254-276`, `test_landscape_walk_hud.gd`); `STORY_TOP_REACH` 78 / `LANDSCAPE_STORY_TOP_REACH` 62.
   Nothing computes the view with the dog at y about 2.4 on `neighborhood`, so bowl clearance of the HUD band is unchecked.
2. BARK is a queued discrete action (`INPUT.ACTION_TTL`); `action_held` is only used for shield mode. A held BARK crossing
   a trigger radius is untested. The `onAction` path bypasses `onBlow`.
3. Action-button re-entry: `resume` keeps the mode after a pickup card; nothing tests a second press during the 0.8 s
   `eat` drink animation or double presses with a distance-gated `onAction` (8.3 DRINK).
4. Mid-walk inserts (`ctx.interrupt`, `ctx.insert`): only the pickup card is covered; not while a bark is queued, a
   forage warning/squat/raider is active, or a fight runs.
5. `start_action("scared")` for the story's Zampano is used only by the park; no story test.
6. 1.3 has no existing screenshot recipe; 8.3 and 8.4 neither (see 9).

## 8. What works already (do not rebuild)

Toll cycle and tests (5 above); the walk's forage and raiders for ch2-7; `S.ask` with costs/flags; `Helpers.block_gap`
(Jack's cut-off), `place_object`, `follow` behaviour for friends; the 8.3 DRINK/flinch/wait logic; the park ambush
constants; the autopilot pilot hints for 1.3, 8.3, 8.4; Book effects through `remembered`; replay semantics in
`StoryFlow` (see CUES.md).

## 9. Tooling inventory (actual names)

- Script factories: `S` (`story/steps/s.gd`) with the recording mode used by `test_chapter_scripts.gd`; frozen skeleton
  fixtures `godot/tests/fixtures/campaign/{skeleton,text,literals}` (36 scripted scenes; 1.0 has no script).
  Counts from the skeleton fixtures: 282 `say` + 10 `prof` = **292**, 117 cards, 11 asks, 72 walks, 9 minis: equals the
  kit's INVENTORY figures (292 / 117 / 11). See `baseline/script-inventory.md`.
- Dynamic inserts: `ctx.insert` in ch1 (1.4 ball walk), ch4 (4.2 bowl/bucket), ch5 (5.4 envoy reaction), ch7 x2, ch8 x4
  (8.2 radiator, drawings, telling cards; 8.4 none), `errand.gd:215`, `dialogue.gd:171`, `control.gd:62`.
- Entry cards: `StoryCards.level_card` (chapter title + `ch.intro`, first scene of a chapter, not on replay),
  `sub_level_card` (id + title + `happens`, plus REPLAY note), in `story_flow.gd:232`.
- Book effects: `remembered` (36 `"remembered": true` says in the chapters), `S.fx({"shard"/"marvel"/"value"})`, `ctx.apply
  ({"remembered": ...})` (8.4's last line).
- Playtest and golden tools: `npm run playtest` (`automation/playtest.gd`), `compare-playtest`, `compare-save`, `lock`
  (`scripts/godot/lock.mjs`, captures list `automation/captures.gd`), `trace`, `record-config` (`godot/tools/record_config.gd`),
  `tools-data`, `licenses`, `sounds:check`. No Godot-side recorder exists for the chapter skeleton/text fixtures
  (`test_chapter_scripts.gd` compares with TS-recorded goldens): any script change fails it until a recorder is written
  (CLAUDE.md "Behaviour changes"); this is a **known gate to plan for in 01**.
- Screens: `npm run screens` scenarios include `gz-ambush-*`, `story-1.1-*`, `story-2.1-helm` ...; **none for 1.2-1.5, 8.2-8.4**.
