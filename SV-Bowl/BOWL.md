# SUPERVILLAINED  /  Who gets to drink?

> If I were a knight, they'd let me drink.

**Zampanò, 1.5.** The player has just seen another dog drink for free. That is why this particular dog wants armour. By the time he is back on the lawn, the player has walked beside a knight who made a whole crowd give way, and seen what an army of knights can do to a household. Zampanò can carry himself differently without the suit. The next dog can drink without asking him.

Use the same paw, the rim sliding out of reach and the short demand as the recurring signs. Let the player recognise them in different combinations. Save the exact mirrored staging for the two visits to the lawn. This page governs the approved wording, timing and callbacks. The rules, saves and outcomes of the accepted port stay authoritative. Log any drift.

## The changes the player can see

| Chapter | Stage it | Put it in the player’s hands |
|---|---|---|
| 1 · Greenzone | Jack makes an exception at the gate. Sbrimbrulòn drinks. Bagnaskiz puts his paw over the same water for Zampanò. “YOU KNOW THE TOLL.” Fright, Watson’s shove, one CLONG, Jack laughs. | Approach, bark to recover early or let the scare pass. Steer between the hedge and the Treats. Leave the old paw exchange available on an intentional return only. |
| 2 · The vow | Jerusalem moves away just as the rim did. Now the paw comes down on a denier. | Keep moving to see through the visor. Speak in a lull. Defend the alms by getting there first or barking when permitted. |
| 3 · Venice | CLONG becomes the harbour bell. Zampanò carries the collecting bowl. His own side needs everyone to pay. The pug still takes his cut. | Make the two handoffs count. Steer between the tents, then choose a route among the contested island fares. Keep the two accounts of the debt. |
| 4 · At sea | Three horses have had his attention. His turn at the bucket comes last. Watson shifts it. “OOPS, MAN.” | Let the feeding order decide where the gag happens. One short visible action brings the lawn back aboard. |
| 5 · Zara | A small climber needs a steady ladder. Below, the pug is after the spent bolts. Household cloth ends up in the pile. | Hold for someone smaller. Route past the toll or interrupt it. Protect the choice over orders and the cost of disobeying. |
| 6 · Winter | The familiar paw reaches for provisions. Later it is Zampanò who has half a loaf and a hungry friend beside him. | Guard rations, then choose for yourself. Allow the dice. Let the bread affect what is heard later. |
| 7 · Constantinople | Pierre sets the pace. The lamp belongs to a household. Jack is among the men taking things. The pug wears a crown. | Walk with Pierre, return to the same house in smoke, decide whether to call out and what to do with the lamp. Keep the crowned toll confined to eligible ash pickups. |
| 8 · Home | Same angle. Same paw. Same demand. No armour. His friends wait when he hesitates. This time the pug moves. | Walk up. DRINK leaves the bowl within reach. Carry the red ball back, PUSH it through the gate and stay. Behind him a different dog drinks while Santina waits for an answer. |

## One sentence, once

Retire the HOME recap. Use its editorial slot **1.5·01** for one quiet Zampanò thought after the red ball is beside the bed, after the bed memory and the Professor’s Venice aside, immediately before the hem becomes a sail. This is the single exception to the usual EDIT placement rule. Use the exact English above. The port’s uppercase equivalent is `IF I WERE A KNIGHT, THEY'D LET ME DRINK.` Use one rendering only. Retain the normal speaker, text-fit and input guards. No timed HOME flash, second narrator, extra choice, score, Book entry or repetition in the credits. Both answers about the ball get the same thought.

## A playable toll

Inspect the local equivalents under `godot/src/` before editing. The reference has [the rule](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/systems/combat/toll.gd), [errand lines](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/content/campaign/chapters/errand.gd), [walk targets](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/story/walk/walk_step.gd) and [the gesture](https://github.com/fopearcano/supervillained-vg1-mod1/blob/godot-port/godot/src/story/walk/combat.gd). Inspect the chapter caller as well. Use existing scene data first.

- Use the existing walk’s toll activation, eligible target selection, warning ring, tether, contest window, permitted counters, release, loss and retreat. Preserve the exclusions with Jack, cooldown, loss limits and spare-item rule. No new opponent, water meter, currency, ability, quota, interaction button, save flag or special progression test.
- On the lawn, match the toll actor facing the object and the existing short lean or paw pose where legible. In the dream, give the targeted object enough clear space for that pose and the route into it. If the existing animation already works, leave it alone. Prefer a local position adjustment over any shared change. Keep the first view recognisable muted.
- Check **2.2 deniers, 3.2 island fares, 5.2 spent bolts, 6.1 rations and 7.9 ash pickups**. In each applicable walk test a prevented loss, an allowed loss and an uneventful route. Check the last legal pickup, retry and completion. Never force a theft or add a repeated taunt to guarantee recognition. Use reproducible test setups if the normal path avoids an encounter.
- Only allow the game’s original eligible objects. Keep ordinary Treats, the story lamp, carried sacks, the ball, water and the player’s purse outside the toll target list. Keep the existing safe surplus. Protect unique and scripted objects. Do not copy the park hunger loop into the dream.
- Build direct and richer routes around choices of path, timing, interruption and recovery. Let Treats show the possible turns. Keep optional pickups optional. Protect quiet scenes, witnesses, the two distinct vows, all five knightly traits and the separate ending outcomes. No thematic speeches over a chase.

## The final image

In 8.3 wait for the real path to open. Let the player walk the last distance. A valid DRINK moves the bowl and applies its existing effects once. In 8.4 verify the bowl still exists after the neighbourhood reload. If it does not, stage the same bowl at the accessible spot using the existing prop, with no second reward or interaction. Have the final dog reach the rim and visibly drink with the original pose. Keep the silhouette readable in portrait and landscape, briefly reframing within the existing transition if needed. No new input. The final question stays unanswered. Use the short fallback caption in the scene sheet only where the sip cannot be read or an accessibility description is needed.

Show a new player the complete route without explaining the motif. Ask what changed the second time they reached the water and what happened behind Zampanò at the gate. A player who just remembers beating the pug may have missed the last action. Fix the sightline first.
