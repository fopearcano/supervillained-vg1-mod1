# SUPERVILLAINED  /  An action game about bullying and growing up

Give the player a reason to run. The same opening in the hedge can mean being sent the long way round or the freedom to choose a route. Ordinary action carries much of the story. Protect the words that explain why the action matters. The [story review](STORY.md) defines the connections required across all scenes and both endings.

## Priority when editing

Keep the story and original mechanics coherent. Retain the five tests and their meaning, the repeated exclusion, the wish to be a knight, the debts and diversions, the witnesses’ disagreements, the oath, the identity of the intervening speaker, the lamp, the walk and the ball. A direct player must have access to those connections. Preserve the different attitudes of characters who describe the same thing. Use the Book for additional texture. Cut a duplicate forecast, direction or recap before removing anything that changes what a player can infer.

The Story paragraphs are for development. Do not copy them into the game or label a scene as a lesson in bullying. Present a necessary line in a calm moment, through a visible action with a short readable cue or in a real exchange. Restore a brief existing dialogue step when an essential cue cannot be read safely in motion. Keep the bowl encounter playable and free of forced advances on its direct path. Never solve a timing issue by speeding up the text.

For the first two lessons keep the Professor and the dog’s answer. There is a reason to say something about fear twice, early and late. A callback changes its meaning on the second encounter. At the oath let the witnesses speak in turn. At the return stay with the movement. No compulsory encounter relies on finding a secret, opening a menu or voluntarily talking to the pug.

## How to use the scene notes

Each scene opens with a direction for play. Read that first, then the dialogue table. **Extend** means give the ordinary route more steering, pursuit, interception or contested collection. **Shape** means organise the things already in play to make the options clear. **Quiet** means keep a decision, puzzle or emotional beat free of extra demands. **Anchor** is the opening park and **Payoff** is the return to the bowl. A successful redesign increases ordinary playing time across the campaign. Do not force every scene to grow.

## Treats lead the player

- Put an inviting short line on the natural route. Show the start of the next group at the bend. An alternate arc should be visible before committing, reward skill or curiosity and rejoin ahead. Let players carry speed through a group. Avoid dead ends, invisible gates, repetitive laps and trails through hazards without a readable way out.
- Build the primary path through the existing objective locations, encounters and movement. For example, spread the existing supplies across distinct accessible farm areas so the task itself involves navigating between dogs and buildings. A first-time player skipping the rich outer line must still play a substantial route. Extra Treats are a reason to take a risk. No new Treat quotas or need to empty a map.
- Favour nearby readable groups over higher total counts. Reposition a share of the existing stage allocation first. Use the existing patterns, pickup, effects, digestion, Book counters and save logic. Keep placement deterministic. The chosen track must work with touch and keyboard at normal speed. Never spend the same Treat twice. Keep rewards away from exit and item clearance zones, choice triggers and actor collisions.
- In the dream, a bully competing for a group creates a reason to bark. Keep their original chapter, cooldown and walk eligibility. Do not spawn a second copy of a story character. Respect protected walks, escorts and minigames. Never change story flags for eating an ordinary Treat.
- No new mechanics, enemies, maps, combat rules, currencies, chores, progression gates, tutorials or controls. Use the existing movement, scares, bark, chase, dodge, escort, search, collection and response systems. Story comes first where the player must hear or decide something important. No speech during a dodge that the player must read to survive.

## Godot implementation

The port already lays Treats. Check these files on the local completed checkout. In the reviewed godot-port source, the layer in `godot/src/story/walk/forage.gd` lays them on the first enabled walk and clears conflicts on later walks. `godot/src/systems/story/forage.gd` provides the stage seed and reachable area. `godot/src/story/walk/walk_step.gd` controls walk eligibility. Inspect the placement helper and the map before changing anything. A new first walk can change later placements.

Use a scene-local arrangement where supported. If necessary add only a narrow opt-in placement input which reserves some existing positions for valid curves and fills the remainder as before. Keep a no-input path identical to baseline. Never layer a second collection system on the same stage. Preserve re-entry, stage memory, pickup clearance, normal effects and retry semantics. Verify encounters on a real route, since reachability alone ignores a scripted blocker. On the approach in 1.3 use the existing placement path and test that the later walk does not erase the planned arc. A local action hook can disable raiders. Keep dream free walks free.

Keep the park’s hunger, pee, ambush and deposits specific to 1.0. In 1.3 reuse the scare and bark response only. No eating on the mounted ride or while carrying a sack. The 8.4 errand already uses Treats as task items and ordinary forage stays off there. Preserve the 27-of-34 condition, digestion and single pickup feedback. The gameplay and text plans refer to the same scene. PILOT.md governs the optional interaction in 1.3.

## Reading the sheets

Each level file in the Scenes folder has draft English copy and fixture-specific decisions. IDs are strings. Read the entire scene and its branches before making edits. Categories beside the title describe the main design intervention.

- **Open** starts the current activity earlier.
- **Join** connects activities using an existing objective, reaction or visible result.
- **Protect** reduces surrounding text but leaves room for a decision, puzzle, joke or deliberate pause.

Codes in the tables apply to original text at the same speaker or card. Row numbers locate fixture material. They are never array indices for a patch. An anchor is a shortened original excerpt. Match scene, speaker, full local wording, predicate and neighbours. Check new, moved and missing rows against the actual port. Never patch multiple matches blindly.

| Code | Instruction |
|---|---|
| KEEP | Preserve the complete original. Keep each answer, lock, cost, choice echo and effect. For the optional exchange in 1.3 follow its response rows. |
| EDIT | For 1.5·01 follow [BOWL.md](BOWL.md) and move the approved thought to the bedside. Otherwise use the supplied copy at the same beat, polishing editable dialogue under VOICE.md. A card uses BIG / SMALL. An empty side stays empty. Preserve any separate upper line, effects and style. |
| CUT | Omit only the repeated presentation. Preserve triggers, actor motion, meaningful silence, audio, flash, reward, item and story consequence. Where that step was the only carrier of a necessary fact, attach it to the indicated surviving beat. |
| PLAY | Use an existing objective or a readable cue in motion. Preserve a safe reading window for a required story beat. Delete its old blocking step. An essential cue must remain readable for the task. Avoid overlap with interact labels, hazards and each other. Prefer dropping duplicate banter to racing the reader. |
| BOOK | Remove the modal line. At the same earned point apply the exact original remembered string through the existing effects route. Keep its rendering in the Wonders Book and its old save identity. No popup, automatic page opening or new storage. |

An asterisk means a line was a remembered string in the reference. KEEP* preserves display and storage once. For the special 1.3 exit use PILOT.md to preserve the same text and storage in the existing transition. BOOK* preserves storage alone. Verify all dynamic entries separately. The voice sample is a line to protect, sometimes in the Book, a conditional branch, a pickup or a live action. Never add a second copy or force a condition to make it appear.

## Staging

Keep the arch exit in 1.1, the rank question after the vows and the final handover in 8.4. Use the paired bowl scenes described in PILOT.md. The player can leave 1.3 without a conversation. An intentional return to the pug retains the original optional responses. The routes through the surrounding chapters are where the extra play belongs.

## Protect the writing

Keep Zampanò’s literal conclusions, Watson’s MAN, Santina’s dry logic, the Professor’s confidence, the Marshal’s arithmetic and the contradictions between witnesses. Keep the bark that goes unheard. Keep the rhythm of “THERE WAS…” in the Book and at pivotal moments. Preserve exact historical attributions and source text as documentation. Treat the new dialogue as adaptation. Do not invent historical quotations, harmonise figures or append lore to the existing credited glossary entry THE CRUSADE. Use the established game character set, accents through the name renderer, existing colours and localisation rules.

## Technical limits

Use the finished Godot project and its normal content factories. In the reviewed snapshot the anchors are under `godot/src/content/campaign/chapters/`, `godot/src/story/steps/`, `godot/src/story/walk/` and `godot/src/core/state/`. `S.say`, `S.card`, `S.ask`, `S.walk`, `S.fx` and `S.call_fn` are useful leads. Find the final implementations before changing them. Do not create a replacement narrative engine, general dispatcher, save migration, input path, settings toggle, persistent analytics, menu or content format.

Preserve state at original points. Dialogue can trigger gestures, effects and exact memory entries. Cards may be timed or tap-driven and can carry audio, upper text or a flash. Keep meaningful motion visible when removing the wait that previously allowed it. Retain authored response windows, anti-skip guards, retries, difficulty, skill rewards and intended losses. Never auto-confirm a choice. Leave one readable prompt for each distinct control. Keep story actions and the park bindings separate.

Use [RUNTIME.md](RUNTIME.md) for conditional edits, [FRAMING.md](FRAMING.md) for the UI outside each script, [PILOT.md](PILOT.md) for the first experiment and [QA.md](QA.md) for acceptance. The table supplies the line decisions and draft wording. Use VOICE.md when refining the editable dialogue. This brief sets behaviour. If they conflict with the working port, preserve the game rule, make the smallest compatible copy adjustment and document the discrepancy.
