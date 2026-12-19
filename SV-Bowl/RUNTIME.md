# Dialogue and cards created during play

Apply these edits in the corresponding Godot chapter alongside its scene plan. The numbered script omits steps created inside callbacks. A pickup with `text` interrupts the walk with a card. Its label alone floats over the action. Keep pickup effects, keys, art, callbacks and objective updates intact. Leave short ambient `ctx.say` reactions in motion. See PILOT.md for the deliberate change to the timing of the 1.3 choice. Preserve choice labels, costs, locks and the selected response even when only the question appears in the list.

## Chapters 1–3

- **1.2** Verify all five lesson notices on first acquisition. Ensure the Professor’s short lines and actions still convey them without notices on repeat play. Keep the pace failure and reset. Under HE RAN BACK use “KEEP WALKING. DON'T STOP, CHARGE OR TURN BACK.”
- **1.4** Keep the inserted walk to the dropped ball’s actual position. The objective already explains the pickup.
- **1.3 and 8.3** Keep the same challenge and the opposing remembered lines visible even on the direct route. Check the original actor, gesture and timing of the toll in 2.2, 3.2, 5.2, 6.1 and 7.9. Leave each encounter conditional.
- **2.3** Let the sword, belt and shield labels carry the names. For the sword use “BLUNT. HE HOLDS IT LIKE A BONE.” Give the belt “TWO SIZES TOO BIG. CLINK.” Leave the shield at “STILL WET.”
- **3.1–3.2** Under THE HORSE TRANSPORTS use “UISSIERS. HORSES WALK IN THE SIDE DOOR. KNIGHTS WILL RIDE OUT.” Keep the galley and great ship observations. Empty berths, pilgrims and lords already use floating labels.
- **3.4** Keep the guard warning and its actual return point, start or checkpoint. Restore the seller with the dog.

## Chapters 4–6

- **4.2** For the grey use “HE BITES THE PAW A LITTLE.” For the bay keep “TOO SICK TO EAT. HE DRINKS.” For Pierre’s horse use “HE LOOKS DOWN A LONG WAY.” After unloading, keep “(NOW I AM THIRSTY TOO.)” Then let the scripted bucket shift, hit and CLONG play. Trim Watson to “OOPS, MAN.”
- **4.3** Keep each rumour at its speaker, including Babylon as Egypt, Alexandria’s wealth, Jack’s Tuesday boast and the knight’s debt objection. Leave Zara to the marshal.
- **5.3** Shorten the abbot to “YOU OWE THE POPE AN APOLOGY. YOU OWE THIS CITY MORE.” Keep the marshal’s argument for unity and the Venetian’s 36,000 marks before the choice.
- **5.4** After the playable reading, preserve the tone notice. Use the envoy’s matching reaction. Honest gets “THE BARONS WINCED AT EVERY WORD.” Mixed gets “THE BARONS NODDED AT HALF. ROME WILL READ IT ALL.” Excusing gets “THE BARONS NODDED. NOBODY DID ANYTHING.” Keep the mixed fallback, rewards and conflicting reports of absolution.
- **6.1–6.2** Keep the horse’s better meals, departure for Syria and doubts about provisions. Preserve the sequentially spawned Boniface clues and their speaker or location. Leave the council game’s words intact.

## Chapters 7–8

- **7.1, 7.4, 7.8** Retain the brief marvel observations. Shorten the palace to “MORE ROOMS THAN THE CAMP HAS TENTS.” Keep the lamp, fig tree and familiar purple cushion together. Preserve the courtyard’s distinct book key and the column’s first mystery.
- **7.3, 7.6** Keep Pierre’s rejoin and both envoy walk resets with their correction cards. A run still returns the dog to marker S.
- **7.5** Keep the full, half-full and empty chest punchlines. Retain the fire interruption and escort feedback.
- **7.9** Preserve the warm lamp, empty pedestal and `columnAgain`. Pair “NOBODY KNOWS WHAT IT MEANS.” in 7.4 with “NOW EVERYONE SAYS THEY KNEW.” here. Any lost sack triggers the emperor’s “EVERYONE PAYS, SIGNOR VILLANO. SOME PAY ME.” Independently, `race.kept` gets “MOST REACHED THE PILE. WE KEPT OUR OATH.” and its existing grace effect. Otherwise retain the actual loss count and “WE SWORE. THEY DID NOT.” Keep the separate hidden lamp callback.
- **7.9** In `dreamHold`, retain first and repeat titles. Shorten the body to “SUPERVILLAINED {current}. {shortfall} SHORT OF {exit}. STAND.” Bind existing values. Preserve the exit check, fight, cleanup, gain and recheck.
- **8.2** Preserve each study object’s plain or recognised version, optional radiator response and rug route. Ask “WHAT GOES UNDER THE DESK FOR TOMORROW?” Keep ships, city and pedestal drawing eligibility, the always available bowl, item and `drawing` writes. Keep `told`, sentiment, `tellingTier`, all three distinct telling cards and the high-tier sparkle.

In 7.8 either a drowned attempt or no attempt can end with Niketas intervening. Both the scene and 8.2 must credit the words others heard. Never say Zampanò made no attempt on a path that may include one. Keep the existing oath values, original memory keys and both titles.

### Cues with dependencies

- In 1.1 protect the idle timing for the approaching paw. In 1.2 let Jack finish moving into the gap and let the other dog pass before EVERYBODY EXCEPT YOU. Preserve the fifth lesson and the two independent memories.
- In 3.2 label both figures from Clari. Preserve the contracted sum separately from who paid. In 5.5 retain the upper caption SOMEONE HAS ALREADY WRITTEN above JERUSALEM.
- In 7.8 preserve the page change and attribution. Record the successful shout under its original full key with the IN HIS OWN WORDS qualifier, or the overheard Niketas key, and separately record the doorway. Silence can follow an unsuccessful shout. Only a heard call counts. Both branches rescue the girl.
- In 7.9 keep the zoomed horses and Tetrarchs, their held showcases, the hide call, coin award and dream test. Keep the glitch and flash when removing the last caption. In 8.1 transfer the shattering flash at the original movement change. In 8.3 let the actor physically clear the lane and preserve the title card with its upper line.
- In 8.4 keep the bowl visible after the scene reload. Show the final dog reaching the water and drinking before CUT. Follow BOWL.md. The stored question is WHO TOLD YOU THEY SAID THAT? without the spoken AND. The brief closing caption describes only what cannot already be seen. No choice or spoken answer follows it.


## Recurring gesture

Follow [BOWL.md](BOWL.md). Test the demand and the drink with sound disabled. The two lawn demands stay fixed. Preserve the existing conditional errand lines and their active speaker. In 7.9 the short scripted taunt leaves room for any live demand. Preserve the actual loss response. On a working toll, keep the same rules and improve staging only where the sightline or reachable approach needs it. In 8.3 verify the asynchronous movement has visibly cleared the route. In 8.4 check the loaded props before placing anything.
