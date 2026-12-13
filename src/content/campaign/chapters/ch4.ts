import { STORY } from '../../../config';
import { carry, dropCarried } from '../../../story/steps/carry';
import { BoatGame, mini, parade, rowing } from '../../../story/minigames';
import { call, fx } from '../../../story/steps/control';
import { card } from '../../../story/steps/card';
import { say } from '../../../story/steps/dialogue';
import { stage } from '../../../story/steps/stage';
import { bandSpot, bandWalk, placeThing, playInstrument } from '../../../story/band';
import type { BandThing } from '../../../story/bandThing';
import { walk } from '../../../story/walk/walkStep';
import { C } from '../../../ui/widgets/retro';
import { CHAPTER_TITLES } from '../titles';
import type { ChapterDef } from '../types';
import { errand, TRICK_LINES } from './errand';
import { JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS } from './raiders';
import { bark, placeObject } from './helpers';

/**
 * Level 4 — The sea, autumn 1202: a departure with conditions. The fleet leaves Venice singing
 * (Clari 13) and crosses the Adriatic to Zara. On deck Zampanò does small practical jobs and
 * collects rumours about the destination until the marshal names the one that counts. The
 * shipboard tasks are invented connective scenes (docs/STORY.md marks them as adaptation), and so
 * are the level's two errands (errand.ts): the stores carried over the quays of Venice to the
 * galleys on the day of sailing (4.1), and the stores a squall scattered over the fleet, gathered
 * from deck to deck (4.3; stages in content/maps/errands/level4.ts).
 */
/** Where the 4.1 trumpeter holds his trumpet: a little in front of him (tiles) and up at his mouth (px). */
const TRUMPET_HAND = { x: 0.12, y: 0.12, z: 62 };

export const CH4: ChapterDef = {
  number: 4,
  title: CHAPTER_TITLES[3],
  intro: 'THE FLEET LEAVES VENICE IN THE AUTUMN OF 1202. EVERY SHIP IS SINGING, EVERY HORSE IS SEASICK, AND EVERY MAN ON DECK HAS HEARD A DIFFERENT NAME FOR WHERE THEY ARE GOING.',
  cast: 'WATSON AS A VENETIAN SAILOR; BAGNASKIZ AS THE MARSHAL; JACK, SPREADING RUMOURS',
  theme: 'sea',
  music: 'level4',
  // The bullies in costume at the treats, in turn (story/walk/forage.ts).
  raiders: [WATSON_AT_THE_TREATS, JACK_AT_THE_TREATS],
  professor: {
    text: 'NOT ALL THE MEN OF THE HOST KNEW OF THE PLAN, CLARI SAYS: ONLY THE MEN OF HIGHEST ESTATE. HE WRITES IT DOWN QUITE CALMLY, YOU UNDERSTAND, AS IF IT WERE THE WEATHER.',
  },
  subLevels: [
    {
      id: '4.1',
      title: 'Veni Creator',
      happens:
        "THE FLEET SAILS TODAY, AND IT IS NOT LOADED YET. CARRY BISCUIT FROM THE OVENS, WATER FROM THE WELLS AND ROPE FROM THE ROPEWALK TO THE GALLEYS, PAST THE STRAYS OF THE QUAY, THE TOUGHS OF THE TAVERNS AND JACK'S DICE PLAYERS. THEN THE PRIESTS CLIMB INTO THE CASTLES OF THE SHIPS AND SING VENI CREATOR SPIRITUS, AND THE TRUMPETS ANSWER. WALK THE DECK AND RAISE SHIELDS AND BANNERS ON THE BEAT. A SAILOR HE KNOWS WILL KEEP HIM IN TIME.",
      source:
        "CLARI 13 (DEREMILITARI): THE PRIESTS AND CLERKS GO UP INTO THE CASTLES OF THE SHIPS AND CHANT THE 'VENI CREATOR SPIRITUS'; SILVER TRUMPETS; BANNERS ON THE CASTLES. VILLEHARDOUIN P. 19: THE FLEET SAILS IN OCTOBER 1202. THE SAILOR AND THE RHYTHM ARE ADAPTATION. THE STORES ON THE QUAYS, THE DOGS, THE TOUGHS AND JACK'S DICE ARE ADAPTATION. THE TRUMPETER WHO ANSWERS A BARK (THE ONE-DOG BAND) IS ADAPTATION. THE HYMN'S PLAINCHANT MELODY, MODE 8 (THE LIBER USUALIS, 1961, P. 885, AS TRANSCRIBED AT GREGOBASE, CHANT 2923), PLAYED WITHOUT ITS WORDS; ITS MEASURING TO THE GAME'S BEATS IS ADAPTATION.",
      script: () => {
        // The One-Dog Band: after the singing, a trumpeter on the deck with his silver trumpet
        // still out; he lowers the bell at Zampano, and a bark gets an answer (ADAPTATION). Never
        // needed: the stern ends the walk either way.
        let trumpet: BandThing | null = null;
        const blast = bandSpot({
          id: 'silver-trumpet',
          at: (ctx) => {
            const t = ctx.actor('trumpeter');
            return { x: t.gx, y: t.gy };
          },
          // A bark is heard as far as he lowers the bell (and asks for it), not only up close.
          radius: STORY.BAND.LOWER_RADIUS,
          hintRadius: STORY.BAND.LOWER_RADIUS,
          hint: 'HIS TRUMPET IS STILL OUT. BARK?',
          thing: () => trumpet,
          play: (ctx) => bark(ctx),
          answer: {
            after: STORY.BAND.ANSWER_DELAY,
            play: (ctx) => {
              trumpet?.strike();
              playInstrument(ctx, 'silver-trumpet');
              ctx.say('BAH!', { x: trumpet?.gx ?? ctx.player.gx, y: trumpet?.gy ?? ctx.player.gy }, C.yellow);
            },
          },
        });
        return [
        // The day of sailing: the stores on the quays (an errand, the Green Zone's treats and bully): ADAPTATION.
        call((ctx) => {
          ctx.setStage('sailingQuays', { at: 'S', face: 'N' });
          ctx.addActor('watson', 'watson', '1', { kind: 'idle', face: 'player' });
        }),
        card('A FAMILIAR FACE', 'WATSON IS A VENETIAN SAILOR HERE. HE STILL SAYS "MAN".', { color: C.cyan, seconds: 2.2 }),
        card('THE DAY OF SAILING', 'THE GALLEYS ARE READY. THE STORES ARE STILL ON THE QUAYS.', { color: C.cyan, seconds: 2.4 }),
        say('watson', 'BISCUIT FROM THE OVENS, WATER FROM THE WELLS, ROPE FROM THE ROPEWALK, MAN. ALL OF IT TO THE GALLEYS BEFORE THE PRIESTS START SINGING.'),
        say('watson', 'MIND THE DOGS ON THE QUAY, MAN. AND THE TOUGHS FROM THE TAVERNS, WHO WANT THE STORES MORE THAN WE DO. AND JACK, WHO IS PLAYING DICE FOR THEM.'),
        errand({
          objective: 'CARRY THE STORES TO THE GALLEYS BEFORE THE FLEET SAILS',
          counter: 'STORES',
          seed: 41,
          kit: 'saddle',
          things: [
            // Biscuit from the bakers' ovens (west), water skins from the wells of the square
            // (middle), rope from the ropewalk (east) and at three pier heads, by the galleys.
            { sprite: 'biscuitSack', label: 'A SACK OF BISCUIT', count: 11, area: { x: 1, y: 13, w: 17, h: 42 } },
            { sprite: 'waterskin', label: 'A WATER SKIN', count: 7, area: { x: 20, y: 17, w: 17, h: 38 } },
            { sprite: 'rope', label: 'A COIL OF ROPE', count: 5, area: { x: 39, y: 13, w: 16, h: 42 } },
            { sprite: 'rope', label: 'A COIL OF ROPE', at: [{ x: 13.5, y: 3.5 }, { x: 31.5, y: 3.5 }, { x: 48.5, y: 3.5 }] },
          ],
          need: 22,
          foes: [
            { who: 'hound', at: { x: 12.5, y: 15.5 } },
            { who: 'hound', at: { x: 45.5, y: 14.5 } },
            { who: 'hound', at: { x: 6.5, y: 41.5 } },
            { who: 'hound', at: { x: 53.5, y: 50.5 } },
            { who: 'jack', at: { x: 29.5, y: 29.5 }, cutOff: true },
            { who: 'pilgrim', at: { x: 32.5, y: 27.5 } },
            { who: 'venetian', at: { x: 7.5, y: 24.5 } },
            { who: 'venetian', at: { x: 46.5, y: 22.5 } },
            { who: 'venetian', at: { x: 45.5, y: 43.5 } },
          ],
          fight: { hp: 1, speed: 1.3, health: 6, routLines: ['MAD DOG IN A TIN COAT!', 'KEEP YOUR BISCUIT, FRANK!', 'MY DICE! MY DICE!', 'THE DOGE WILL HEAR OF THIS!', 'YIP! YIP!'] },
        }),
        say('watson', 'ALL ABOARD, MAN. NOW THEY SING.'),
        stage(
          'ship',
          [
            { name: 'watson', who: 'watson', at: '7', face: 'N' },
            { name: 'trumpeter', who: 'venetian', at: '8', face: 'SE' },
          ],
          { at: '4' },
        ),
        call((ctx) => {
          ctx.actor('watson').setBehavior({ kind: 'follow', target: ctx.player, distance: 1.2, speed: 2.6, side: 0.8 });
          // His trumpet, raised while they sing (its note shows only once it can be played).
          const t = ctx.actor('trumpeter');
          trumpet = placeThing(ctx, 'trumpet', { x: t.gx + TRUMPET_HAND.x, y: t.gy + TRUMPET_HAND.y }, TRUMPET_HAND.z);
          trumpet.cue = false;
        }),
        walk({ objective: 'WALK THE LENGTH OF THE DECK', goal: { reach: '3', label: 'THE BOW' } }),
        say('watson', 'WHEN THEY SING, MAN, YOU RAISE THE SHIELD. ON THE BEAT. I WILL BE RIGHT HERE.'),
        mini(parade, { won: { sentiment: 8, marvel: 'THE FLEET LEAVING VENICE' }, lost: { sentiment: 2, marvel: 'THE FLEET LEAVING VENICE' } }),
        call((ctx) => ctx.actor('trumpeter').setBehavior({ kind: 'idle', face: 'player' })),
        bandWalk(blast, {
          objective: 'GO TO THE STERN AND WATCH VENICE GO',
          action: 'BARK',
          goal: { reach: '4', label: 'THE STERN' },
          // He lowers the bell at Zampano when he comes near, the trumpet on the side he is on.
          onUpdate: (ctx) => {
            const t = ctx.actor('trumpeter');
            if (!trumpet) return;
            const near = Math.hypot(t.gx - ctx.player.gx, t.gy - ctx.player.gy) < STORY.BAND.LOWER_RADIUS;
            trumpet.lowered = near;
            trumpet.mirrored = near && ctx.player.gx - ctx.player.gy < t.gx - t.gy;
          },
        }),
        call(() => {
          if (trumpet) trumpet.lowered = false;
        }),
        card('THE SAIL FILLS', 'AND CRACKS LIKE A RAG IN THE WIND', { color: C.cyan, seconds: 2.2 }),
        say('zampano', 'WHERE ARE WE GOING?'),
        say('watson', 'WHERE THE DOGE STEERS, MAN.'),
        say('zampano', 'THERE WAS A SHIP, AND IT WAS SINGING.', { remembered: true }),
        ];
      },
    },
    {
      id: '4.2',
      title: 'Horses below deck',
      happens:
        'THE HORSES ARE IN THE TRANSPORTS, SEASICK AND THIRSTY, AND SOMEBODY SMALL HAS TO SEE TO THEM. EASE A SKIFF OF HAY AND WATER ALONGSIDE WITHOUT SWAMPING IT, THEN FEED THE HORSES BELOW DECK. IT IS THIRSTY WORK, AND NOBODY THANKS HIM. WATSON IS MINDING THE BUCKET.',
      source:
        'ADAPTATION: AN INVENTED CONNECTIVE SCENE. CLARI 10 AND 13 NAME THE TRANSPORTS THAT CARRY THE HORSES (EACH GREAT MAN HAS HIS OWN); NOTHING HERE IS CLAIMED AS SOMETHING CLARI RECORDS HIMSELF DOING.',
      script: () => [
        stage('ship', [{ name: 'watson', who: 'watson', at: '5', face: 'W' }], { at: '1' }),
        say('watson', 'THE HORSES ARE IN THE UISSIERS, MAN, AND THEY ARE THIRSTY. THE SKIFF IS ALREADY LOADED. GENTLY.'),
        mini(() => new BoatGame({ objective: 'EASE THE SKIFF ALONGSIDE THE TRANSPORT WITHOUT SWAMPING IT', won: 'ALONGSIDE!', mate: 'watson' }), { won: { sentiment: 4 }, rough: { sentiment: 2 } }),
        carry('HAY AND WATER'),
        call((ctx) => {
          // The horses stand where he feeds them: grey, bay, and Pierre's tall chestnut.
          ['8', '2', '7'].forEach((m, k) => placeObject(ctx, 'horse', m, undefined, k));
        }),
        walk({
          objective: 'FEED THE HORSES BELOW DECK',
          pickups: [
            { at: '8', kind: 'spot', label: 'A GREY HORSE', text: 'HE EATS FROM THE PAW, THEN BITES IT A LITTLE' },
            { at: '2', kind: 'spot', label: 'A BAY HORSE', text: 'TOO SICK TO EAT. HE DRINKS' },
            { at: '7', kind: 'spot', label: "PIERRE'S HORSE", text: 'TALLER THAN EVERYONE. HE LOOKS DOWN AT THE DOG' },
          ],
        }),
        dropCarried(),
        call((ctx) => {
          const b = placeObject(ctx, 'bowl', { x: ctx.player.gx + 0.8, y: ctx.player.gy + 0.4 });
          ctx.insert([
            say('zampano', '(NOW I AM THIRSTY TOO.)'),
            call((c) => {
              b.setPosition(b.gx + 1.6, b.gy + 0.8);
              c.game.audio.play('hit');
              c.say('CLONG.', { x: b.gx, y: b.gy }, '#c8d0ff');
            }),
            say('watson', '(HE DRAGS THE BUCKET JUST OUT OF REACH.) OOPS, MAN.'),
          ]);
        }),
        say('zampano', 'THERE WAS A BUCKET, AND IT WAS ALWAYS ONE STEP AWAY.', { remembered: true }),
      ],
    },
    {
      id: '4.3',
      title: 'Rumours on deck',
      happens:
        "NOBODY HAS TOLD THE MEN WHERE THE FLEET IS GOING, SO EVERY MAN ON DECK HAS HEARD: EGYPT, ALEXANDRIA, JERUSALEM BY TUESDAY. ASK THEM ALL, THEN ASK THE MARSHAL AT THE BOW, WHO KNOWS. IN THE NIGHT A SQUALL SCATTERS THE STORES, AND IN THE DREAM THE SHIPS SAIL SO CLOSE THAT A DOG CAN WALK FROM DECK TO DECK: GATHER THE BISCUIT, ROPE AND WATER, PAST JACK'S DICE, THE SAILORS, WATSON AND HIS DIRTY TRICK, AND THE SHIP'S DOG. THEN ROW THE FLEET INTO HARBOUR.",
      source:
        "VILLEHARDOUIN P. 8 (THE LEADERS' REAL OBJECTIVE: BABYLON, THAT IS EGYPT) AND PP. 16, 19-20 (ZARA, HELD BY THE KING OF HUNGARY; ARRIVAL ON THE EVE OF SAINT MARTIN, 10 NOVEMBER 1202). CLARI 13-14: WINTER; ZARA; ARRIVAL ON THE NIGHT OF SAINT MARTIN. THE RUMOURS AND THE ROWING, ITS HORN AND DRUM, ARE ADAPTATION. THE SQUALL, THE WALK FROM DECK TO DECK, THE SCATTERED STORES, JACK'S DICE AND WATSON'S DIRTY TRICK ARE ADAPTATION.",
      script: () => [
        stage('ship', [
          { name: 'm1', who: 'knight', at: '8', face: 'S' },
          { name: 'm2', who: 'pilgrim', at: '1', face: 'E' },
          { name: 'jack', who: 'jack', at: '2', face: 'W' },
          { name: 'm4', who: 'knight', at: '7', face: 'N' },
          { name: 'marshal', who: 'bagnaskizMarshal', at: '3', face: 'S' },
        ], { at: 'S' }),
        say('voice', 'A CROWDED DECK. EVERYONE KNOWS WHERE THEY ARE GOING. NOBODY AGREES.'),
        walk({
          objective: 'ASK THEM WHERE THE FLEET IS GOING',
          pickups: [
            { at: { x: 8.5, y: 6.9 }, kind: 'spot', label: 'A SERGEANT', text: '"BABYLON. THAT IS EGYPT, MY COUSIN SAYS."' },
            { at: { x: 8.5, y: 9.9 }, kind: 'spot', label: 'A PILGRIM', text: '"ALEXANDRIA. THE RICHEST PORT IN THE WORLD."' },
            { at: { x: 11.5, y: 9.9 }, kind: 'spot', label: 'JACK', text: '"JERUSALEM! BY TUESDAY! I HEARD IT FROM A COOK!"' },
            { at: { x: 11.5, y: 11.9 }, kind: 'spot', label: 'A KNIGHT', text: '"NOWHERE, UNTIL THE DEBT IS PAID."' },
          ],
        }),
        walk({ objective: 'ASK THE MARSHAL AT THE BOW', goal: { reach: '3', radius: 1.1, label: 'THE MARSHAL' } }),
        say('marshal', 'ZARA. A CITY ON THIS COAST THAT THE KING OF HUNGARY TOOK FROM VENICE. WE TAKE IT BACK FOR THE DOGE, AND HE WAITS FOR HIS MONEY.'),
        say('zampano', 'AND JERUSALEM?'),
        say('marshal', 'IF THE HOST BREAKS UP, NOBODY GOES ANYWHERE. KEEP THE HOST TOGETHER. THAT IS THE WHOLE ART.'),
        fx({ flags: { heardZara: true } }),
        // The last nights at sea: the stores a squall scattered (an errand, the Green Zone's treats and bully): ADAPTATION.
        card('A SQUALL IN THE NIGHT', 'IN THE DREAM THE SHIPS SAIL SO CLOSE THAT A DOG CAN WALK FROM DECK TO DECK', { color: C.cyan, seconds: 2.8 }),
        call((ctx) => {
          ctx.setStage('deckToDeck', { at: 'S', face: 'N' });
          ctx.addActor('marshal', 'bagnaskizMarshal', '1', { kind: 'idle', face: 'player' });
        }),
        say('marshal', 'THE WIND HAS THROWN THE STORES ALL OVER THE FLEET: BISCUIT, ROPE, WATER SKINS. A HOST THAT STARVES BREAKS UP. GO FROM DECK TO DECK AND BRING THEM BACK.'),
        say('marshal', "JACK IS ALREADY PLAYING DICE FOR THE BISCUIT. THE SAILORS HAVE THEIR OWN IDEAS, WATSON MOST OF ALL, AND SO HAS THE SHIP'S DOG."),
        errand({
          objective: 'GATHER THE STORES THE SQUALL SCATTERED, DECK BY DECK',
          counter: 'STORES',
          seed: 43,
          kit: 'coif',
          things: [
            { sprite: 'biscuitSack', label: 'A SACK OF BISCUIT', count: 8 },
            { sprite: 'rope', label: 'A COIL OF ROPE', count: 6 },
            { sprite: 'waterskin', label: 'A WATER SKIN', count: 5 },
          ],
          need: 18,
          foes: [
            { who: 'jack', at: { x: 3.5, y: 11.5 }, cutOff: true },
            { who: 'pilgrim', at: { x: 5.5, y: 12.5 } },
            { who: 'venetian', at: { x: 18.5, y: 8.5 } },
            { who: 'venetian', at: { x: 33.5, y: 9.5 } },
            // Watson's dirty trick (systems/combat/dirtyTrick.ts): ADAPTATION.
            { who: 'watson', at: { x: 33.5, y: 28.5 }, trick: true },
            { who: 'hound', at: { x: 5.5, y: 28.5 } },
          ],
          fight: {
            hp: 1,
            speed: 1.3,
            health: 6,
            routLines: ['MY DICE! MY DICE!', 'KEEP YOUR BISCUIT, FRANK!', 'MAD DOG IN A TIN COAT!', 'YIP! YIP!'],
            trickLines: { ...TRICK_LINES, yuck: 'MIND THE DECK, MAN.' },
          },
        }),
        say('marshal', 'GOOD. THAT IS WHAT KEEPING THE HOST TOGETHER LOOKS LIKE, MOSTLY. BISCUIT.'),
        mini(rowing, { won: { sentiment: 4 }, lost: { sentiment: 1 } }),
        card('ZARA', 'THE EVE OF SAINT MARTIN, 1202', { color: C.orange, seconds: 2.2 }),
        say('zampano', 'THERE WERE FOUR DESTINATIONS, AND WE WENT TO A FIFTH.', { remembered: true }),
      ],
    },
  ],
};
