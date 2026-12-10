import { STORY } from '../../../config';
import type { PropEntity } from '../../../entities/prop';
import { discoverInstrument, playInstrument } from '../../../story/band';
import { carry, dropCarried } from '../../../story/steps/carry';
import { putOnHeadGear, takeOffHeadGear } from '../../../story/steps/headGear';
import { ask, prof, say } from '../../../story/steps/dialogue';
import { branch, call, fx, wait } from '../../../story/steps/control';
import { card } from '../../../story/steps/card';
import { face, move, stage } from '../../../story/steps/stage';
import { flash, shake, sound } from '../../../story/steps/effects';
import type { StoryScene } from '../../../story/engine/storyScene';
import { walk } from '../../../story/walk/walkStep';
import { C } from '../../../ui/widgets/retro';
import { CHAPTER_TITLES } from '../titles';
import type { ChapterDef } from '../types';
import { bark, blockGap, distTo, followLeader, placeObject } from './helpers';

/** Heads popping up along the fences to watch (Jack calls them). */
function heads(ctx: StoryScene): void {
  ctx.addActor('h1', 'crowdA', '3', { kind: 'idle', face: 'player' });
  ctx.addActor('h2', 'crowdB', '4', { kind: 'idle', face: 'player' });
  for (const n of ['h1', 'h2']) ctx.actor(n).emote('bark');
}

/**
 * Level 1 — The Greenzone (reality). Zampanò walks home through a neighborhood where every other
 * dog can walk straight to the water bowl. Nothing in this level is a dream: it plants what the
 * dream will use (the bucket that will be a helmet, the bowl's clang that will be a harbor bell,
 * the gates that will be walls, the knight's lessons of the Professor's lecture, Santina's ball)
 * and ends when he falls asleep in his dog bed under the Professor's desk (docs/STORY.md).
 */
export const CH1: ChapterDef = {
  number: 1,
  title: CHAPTER_TITLES[0],
  menuTitle: 'The Greenzone',
  intro: 'ZAMPANO IS A SMALL WHITE DOG IN A NEIGHBOURHOOD WHERE EVERY OTHER DOG WALKS STRAIGHT TO THE WATER BOWL. HE GOES THE LONG WAY ROUND.',
  cast: 'EVERYONE AS THEMSELVES',
  theme: 'greenzone',
  music: 'greenzone',
  professor: {
    text: 'CLARI, YOU UNDERSTAND, WAS A SMALL KNIGHT FROM PICARDY. HE HEARD MOST THINGS AFTER OTHER PEOPLE HAD DECIDED THEM, AND WROTE THEM DOWN AS IF HE HAD BEEN IN THE ROOM.',
  },
  subLevels: [
    {
      id: '1.0',
      title: 'The Green Zone',
      happens:
        'ZAMPANO IS A SMALL WHITE DOG IN A NEIGHBOURHOOD WHERE EVERY OTHER DOG WALKS STRAIGHT TO THE WATER BOWL. HE GOES THE LONG WAY ROUND. TODAY, A WALK IN THE PARK: EAT THE TREATS BEFORE HUNGER WINS, PEE CLEAN WHAT THE POOPS SPOIL, CATCH CATS FOR COINS, AND DO NOT LOOK AT THE BALLS. WHEN BAGNASKIZ THE PUG COMES TO FOUL THE ZONE, BARK HIM OFF.',
      source: 'SPEC: THE GREEN ZONE (FROM THE VIDEO). BOARD: THE GREENZONE, BAGNASKIZ THE BULLY. REALITY.',
      greenZone: 1,
      script: () => [],
    },
    {
      id: '1.1',
      title: 'A bucket on his head',
      happens:
        "HE DOZES OFF ON THE LAWN AFTER THE WALK, AND WAKES IN THE DARK: SOMEBODY HAS DROPPED A CHILD'S SAND BUCKET OVER HIS HEAD. THE IVY GATE AND HOME ARE SOMEWHERE AHEAD. KEEP WALKING AND THE BUCKET RIDES UP; STOP OR BARK, AND IT SLIDES DOWN OVER HIS EYES. THE WHOLE LANE IS WATCHING. KEEP YOUR HEAD UP.",
      source: "ORIGINAL GREENZONE SCENE, REWORKED FROM THE OLD PREMATURE JERUSALEM DREAM: CONFUSIONE'S SLAP (BOARD PHOTOS, 16 NOVEMBER). THE BUCKET PLANTS THE HELMET OF 2.1. THE BUCKET'S BWOOF (THE ONE-DOG BAND'S ECHO BUCKET) IS ADAPTATION.",
      script: () => [
        // On the park's lawn by the children's sandpit, below the lane: the ivy gate is a long walk up.
        stage('neighborhood', [{ name: 'watson', who: 'watson', at: { x: 4.5, y: 19.4 }, face: 'NW' }], { skin: 'plain', at: { x: 3.5, y: 18.5 }, face: 'E' }),
        // Keep the original creation point (before the card) for deterministic entity order. The
        // walk goal below asks for the same key and StoryStage deduplicates it.
        call((ctx) => ctx.ensureExitLandmark({ style: 'ivy', orientation: 'NE' }, ctx.marker('6'))),
        card('', 'AFTER THE WALK, ON THE LAWN, HE DOZES OFF...', { color: C.green, seconds: 1.8, dim: 0.9 }),
        sound('hit'),
        shake(3),
        call((ctx) => {
          // The bucket lands on his head, right down over his eyes.
          putOnHeadGear(ctx, 'bucket');
          ctx.visor = STORY.VISOR.MAX;
        }),
        card('CLONK', 'SOMETHING HAS COME DOWN OVER HIS HEAD', { color: C.yellow, seconds: 1.6, dim: 0.2 }),
        say('watson', 'OOPS, MAN. THE KIDS LEFT THEIR SAND BUCKET. IT SUITS YOU.'),
        walk({
          objective: 'WALK HOME TO THE IVY GATE. KEEP YOUR HEAD UP',
          goal: { reach: '6', label: 'THE IVY GATE', landmark: { style: 'ivy', orientation: 'NE' } },
          noRun: true,
          action: 'BARK',
          onAction: (ctx, w) => {
            // Every bark in here is the bucket's: hollow and low, never an ordinary bark under it.
            // The first is heard cleanly (the music lowered) and joins the One-Dog Band.
            ctx.player.startAction('bark', 0.3);
            playInstrument(ctx, 'echo-bucket');
            ctx.say('BWOOF! (IT ECHOES INSIDE THE BUCKET.)', { x: ctx.player.gx, y: ctx.player.gy });
            if (!w.data.bwoof) {
              w.data.bwoof = true;
              ctx.hushMusic();
            }
            discoverInstrument(ctx, 'echo-bucket');
            w.data.bow = 0.8;
          },
          onUpdate: (ctx, w, dt) => {
            // The bucket slips down whenever he lowers his head: standing still or barking.
            const V = STORY.VISOR;
            const p = ctx.player;
            const still = Math.hypot(p.vx, p.vy) < 0.2;
            const stillT = still ? ((w.data.stillT as number) ?? 0) + dt : 0;
            const bow = Math.max(0, ((w.data.bow as number) ?? 0) - dt);
            w.data.stillT = stillT;
            w.data.bow = bow;
            const down = stillT > V.STILL_AFTER || bow > 0;
            ctx.visor = down ? Math.min(V.MAX, ctx.visor + V.DOWN_RATE * dt) : Math.max(0, ctx.visor - V.UP_RATE * dt);
            if (!w.data.told && w.time > 0.6) {
              w.data.told = true;
              ctx.notice('WALK ON TO PUSH THE BUCKET UP. STOP AND IT SLIDES DOWN', C.cyan);
            }
          },
        }),
        call((ctx) => ctx.addActor('conf', 'confusione', { x: ctx.player.gx + 2.6, y: ctx.player.gy - 1.4 }, { kind: 'goto', to: { x: ctx.player.gx + 0.6, y: ctx.player.gy - 0.3 }, speed: 8, run: true })),
        card('', 'A PAW COMES IN FROM OUTSIDE THE FRAME', { color: C.green, seconds: 0.9, dim: 0 }),
        sound('hurt'),
        flash(),
        shake(8),
        call((ctx) => {
          // Slapped off: it tumbles away from the paw across the lane and lies there.
          ctx.visor = 0;
          const paw = ctx.actor('conf');
          takeOffHeadGear(ctx, 'knock', { x: paw.gx, y: paw.gy });
        }),
        card('SLAP!', 'THE BUCKET ROLLS AWAY ACROSS THE LANE', { color: C.red, seconds: 1.4, dim: 0.2 }),
        say('confusione', 'YOU WERE WALKING INTO THE HEDGE WITH A BUCKET ON. THE WHOLE LANE SAW.'),
        say('zampano', 'I WAS KEEPING MY HEAD UP.'),
        say('confusione', 'THE GATE IS RIGHT HERE. IT IS ALWAYS RIGHT HERE. GO HOME.'),
        // Home through the ivy gate: up to the gap, then under the arch to the lane beyond.
        move('zampano', { x: 12.5, y: 7.4 }),
        move('zampano', { x: 12.5, y: 5.4 }),
        say('zampano', 'THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.', { remembered: true }),
      ],
    },
    {
      id: '1.2',
      title: 'What a knight is made of',
      happens:
        'PROFESSOR ALEX BEARDER, HIS FATHER, IS A MEDIEVAL HISTORIAN, AND HE IS REHEARSING A LECTURE: BEFORE THE FOURTH CRUSADE, WHAT WAS A KNIGHT? UNDER THE DESK, ZAMPANO TAKES EVERY WORD PERSONALLY. FIVE LESSONS, FIVE SMALL TESTS: A DARK CORNER, A RACE TO THE DESK, A BISCUIT TOO HIGH, A DOG IN THE GLASS. THE FIFTH IS WAITING OUTSIDE BETWEEN TWO GARDEN GATES, AND IT IS JACK.',
      source:
        "ADAPTATION. THE PROFESSOR'S LECTURE IS ORIGINAL WRITING AFTER EPISODES A. BARBERO TELLS IN HIS LECTURE ON THE FOURTH CRUSADE (THE REPOSITORY TRANSCRIPT; PARAPHRASE, NOT QUOTATION): NOBODY SO BRAVE THAT HIS FLESH DID NOT TREMBLE (VILLEHARDOUIN, AS BARBERO READS HIM); THE OLD BLIND DOGE'S GREAT HEART, PUT ASHORE FIRST; THE COUNT OF FLANDERS' COUNSELLORS ASKING WHETHER IT WAS PRUDENT, AND HIS RETURN FOR SHAME; CLARI A POOR KNIGHT, NOT ONE OF THE RICH MEN; HONOUR AND SHAME AS REAL FORCES, AND KNIGHTLY VANITY. THE LESSONS PLANT 7.3 (AT A WALK, NOT TURNING BACK). SELF-RESPECT AS A KNIGHTLY VALUE IS THE GAME'S READING, NOT BARBERO'S.",
      script: () => {
        const L = STORY.LESSONS;
        let echoes = 0;
        let open = false;
        let bumps = 0;
        let turnedBack = false;
        let lostRace = false;
        // Jack in the gap between the two garden gates (he stands at marker '2', 7.5 3.5).
        const jackGate = blockGap({ x0: 6.55, x1: 8.45, y0: 2, y1: 5 });
        const letThrough = (ctx: StoryScene) => {
          if (open) return;
          open = true;
          ctx.say('CREAK...', { x: 1.5, y: 1.5 }, '#f0d8a0');
        };
        const DESK = { x: 4.5, y: 3.6 };
        const CORNER = { x: 3.5, y: 12.4 };
        return [
          call((ctx) => {
            ctx.setStage('study', { skin: 'plain', at: 'S', face: 'NW' });
            ctx.addActor('prof', 'professor', { x: ctx.marker('S').x - 0.8, y: ctx.marker('S').y - 0.6 }, { kind: 'idle', face: 'player' });
            ctx.addActor('conf', 'confusione', '5', { kind: 'idle', face: 'player' });
          }),
          say('professor', 'NOW. BEFORE THE FOURTH CRUSADE: WHAT WAS A KNIGHT? NOT WHAT YOU THINK. AGAIN, FROM THE TOP.'),
          followLeader({
            objective: 'FOLLOW YOUR FATHER INTO THE STUDY',
            leader: 'prof',
            path: ['3', '7'],
            speed: 1.4,
            onReach: (ctx, k) => {
              const lines = ['A KNIGHT, YOU UNDERSTAND, FOUGHT ON A HORSE, AND EXPECTED TO BE PAID FOR IT.', 'AND HE HAD IDEAS ABOUT HIMSELF. THE IDEAS ARE THE INTERESTING PART.'];
              ctx.sayOver(ctx.actor('prof'), lines[k % lines.length]!, '#f0d8a0');
            },
          }),
          call((ctx) => ctx.actor('prof').setBehavior({ kind: 'idle', face: 'player' })),

          // I. Courage: going on, afraid (at a walk: no charging, no turning back).
          card('I. COURAGE', '', { color: C.yellow, seconds: 1.2 }),
          prof('BEFORE THE WALLS OF CONSTANTINOPLE, NOBODY WAS SO BRAVE THAT HE DID NOT TREMBLE. COURAGE WAS NOT HAVING NO FEAR. IT WAS GOING ON WITH IT. AT A WALK. NOT CHARGING LIKE A FOOL.'),
          say('confusione', 'SOMETHING IS MOVING IN THE DARK CORNER, BEHIND THE ARMCHAIR. GO AND SEE, SIR KNIGHT.'),
          walk({
            objective: 'GO TO THE DARK CORNER. TREMBLE IF YOU MUST. DO NOT STOP, DO NOT CHARGE',
            goal: { reach: CORNER, label: 'THE DARK CORNER' },
            pace: { pressure: L.FEAR, broken: { title: 'HE RAN BACK', text: 'GO ON AFRAID: NO STOPPING, NO CHARGING, NO TURNING BACK' } },
            onUpdate: (ctx, w, dt) => {
              const t = ((w.data.creak as number) ?? L.CREAK_EVERY) - dt;
              w.data.creak = t;
              if (t <= 0) {
                w.data.creak = L.CREAK_EVERY;
                ctx.say('CREAK.', CORNER, '#9aa4c0');
                ctx.shake(1.5);
              }
            },
          }),
          card('', "IT IS ONE OF THE PROFESSOR'S SLIPPERS.", { color: '#f0d8a0', seconds: 1.8 }),
          say('zampano', 'I TREMBLED ALL THE WAY. I WENT ANYWAY.'),
          fx({ shard: 'COURAGE: GO ON, EVEN TREMBLING', supervillained: L.GAIN }),

          // II. Bravery: a great heart in an old blind body, first ashore.
          card('II. A GREAT HEART', '', { color: C.yellow, seconds: 1.2 }),
          prof('THE DOGE OF VENICE WAS OLD AND BLIND. HE COULD HAVE STAYED AT HOME. HE TOOK THE CROSS, AND AT THE ASSAULT HE HAD HIMSELF PUT ASHORE FIRST, WITH THE BANNER. THE CHRONICLER CALLS IT A GREAT HEART.'),
          say('confusione', 'A GREAT HEART, IN THAT LITTLE BODY? RACE YOU TO THE DESK. FIRST ASHORE.'),
          call((ctx) => ctx.actor('conf').setBehavior({ kind: 'goto', to: { x: DESK.x + 0.9, y: DESK.y + 0.4 }, speed: L.RACE_SPEED, run: true })),
          walk({
            objective: 'FIRST TO THE DESK!',
            goal: { reach: DESK, label: 'THE DESK' },
            onUpdate: (ctx) => {
              const c = ctx.actor('conf');
              if (Math.hypot(c.gx - DESK.x - 0.9, c.gy - DESK.y - 0.4) < 0.4) lostRace = true;
            },
          }),
          // First ashore: the whole lesson; second, a little of it.
          call((ctx) => ctx.apply({ shard: 'A GREAT HEART: SIZE DOES NOT COUNT', supervillained: lostRace ? 1 : L.GAIN })),
          branch(
            () => !lostRace,
            [say('confusione', 'ASHORE FIRST. WELL. THE HEART WAS BIGGER THAN THE LEGS.')],
            [say('confusione', 'SECOND ASHORE. STILL ASHORE. THE DOGE WOULD HAVE WAITED FOR YOU.')],
          ),

          // III. Wisdom: is it prudent? Counsel before glory.
          card('III. WISDOM', '', { color: C.yellow, seconds: 1.2 }),
          prof("WHEN THE EMPEROR CAME OUT AGAINST THEM, THE COUNT OF FLANDERS' COUNSELLORS ASKED HIM: IS IT PRUDENT TO GO AND MEET HIM? A KNIGHT TOOK COUNSEL BEFORE HE CHARGED, AND THEN HE STILL HAD TO CHOOSE. GLORY WAS NOT THE ONLY THING."),
          say('confusione', '(ON THE DESK) HALF A BISCUIT UP HERE. A REAL KNIGHT WOULD JUST JUMP.'),
          ask('confusione', 'WELL, SIR KNIGHT?', [
            {
              label: '(JUMP FOR IT. GLORY!)',
              then: [sound('hurt'), shake(4), say('voice', 'THE DESK IS VERY HIGH. HE IS VERY SMALL. HE LANDS ON HIS BACK.'), say('confusione', 'GLORY. MM.')],
            },
            {
              label: '(LOOK FIRST. IS IT PRUDENT?)',
              effects: { supervillained: L.GAIN },
              then: [say('voice', 'HE LOOKS. THE CHAIR IS A STEP. CHAIR, THEN DESK, THEN BISCUIT.'), say('confusione', 'HUH. A KNIGHT WHO THINKS.')],
            },
            {
              label: 'COUNSEL, PLEASE: PUSH IT DOWN TO ME.',
              effects: { supervillained: L.GAIN, sentiment: 2 },
              then: [say('confusione', '(HE PUSHES IT OFF THE EDGE.) COUNSEL. HOW MEDIEVAL.')],
            },
          ]),
          fx({ shard: 'WISDOM: ASK IF IT IS PRUDENT' }),

          // IV. Self-respect: the poor knight is still a knight (the game's reading).
          card('IV. A POOR KNIGHT', '', { color: C.yellow, seconds: 1.2 }),
          prof('CLARI WAS A POOR KNIGHT, YOU UNDERSTAND. NOT ONE OF THE RICH MEN, WHO KEPT THE GOLD. AND STILL HE CALLED HIMSELF A KNIGHT, AND HE WROTE THE STORY HIMSELF, AS HE SAW IT.'),
          walk({ objective: 'LOOK IN THE GLASS OF THE BOOKCASE', goal: { reach: '2', label: 'THE GLASS' } }),
          face('zampano', 'N'),
          say('voice', 'IN THE GLASS: A SMALL WHITE DOG. VERY SMALL. QUITE WHITE. ONE EAR INSIDE OUT.'),
          ask('voice', 'WHAT DOES HE SEE?', [
            {
              label: '(STAND UP STRAIGHT. SMALL, AND A KNIGHT.)',
              effects: { supervillained: L.GAIN, sentiment: 2 },
              then: [say('zampano', '(HE STANDS UP STRAIGHT. SO DOES THE DOG IN THE GLASS.) GOOD DOG.')],
            },
            {
              label: '(LOOK AWAY. TOO SMALL FOR ALL THAT.)',
              then: [say('confusione', 'THE POOR KNIGHT WROTE THE WHOLE BOOK, SMALL ONE. NOBODY GAVE HIM PERMISSION.')],
            },
          ]),
          fx({ shard: 'SELF-RESPECT: A POOR KNIGHT IS STILL A KNIGHT' }),

          // V. Honour: shame of turning back (and vanity). Put to the test at Jack's gate.
          card('V. HONOUR', '', { color: C.yellow, seconds: 1.2 }),
          prof('AND HONOUR. THEY MINDED SHAME MORE THAN WOUNDS. WHEN THE COUNT OF FLANDERS TURNED BACK, THE OTHERS CALLED IT SHAMEFUL, AND HE CAME BACK, FOR SHAME. VAIN, TOO: THEY THOUGHT THEY WERE VERY HANDSOME.'),
          say('professor', 'DREAMS ARE FURNISHED WITH DAILY LIFE, YOU KNOW. A SAILOR DREAMS ROPES; A COMMUTER DREAMS TRAINS AND SUITCASES.'),
          say('zampano', 'AND A DOG DREAMS LECTURES.', { remembered: true }),
          call((ctx) => {
            ctx.setStage('neighborhood', { skin: 'plain', at: 'S', face: 'NE' });
            ctx.addActor('jack', 'jack', '2', { kind: 'idle', face: 'W' });
            ctx.addActor('d1', 'crowdC', { x: 4.5, y: 3.5 }, { kind: 'goto', to: { x: 11.5, y: 3.5 }, speed: 2 });
          }),
          card('OUTSIDE', 'TWO GARDEN GATES, AND JACK IN BETWEEN', { color: C.green, seconds: 1.8 }),
          call((ctx) => ctx.actor('jack').setBehavior({ kind: 'goto', to: { x: 8.5, y: 4.5 }, speed: 3 })),
          say('jack', 'GO ON, GO ON. EVERYBODY PASSES. (THE OTHER DOG TROTS THROUGH.)'),
          call((ctx) => ctx.actor('jack').setBehavior({ kind: 'goto', to: ctx.marker('2'), speed: 3 })),
          wait(0.6),
          say('jack', 'EVERYBODY EXCEPT YOU.'),
          walk({
            objective: 'GET THROUGH THE GARDEN GATES TO THE BOWL. DO NOT TURN BACK',
            goal: { reach: '1', label: 'THE BOWL' },
            pilot: (ctx) => (open ? null : { target: { x: 6.2, y: 3.5 }, act: distTo(ctx, { x: 6.2, y: 3.5 }) < 1.2, hold: true }),
            onAction: (ctx) => {
              bark(ctx, 'WOOF!');
              if (open || distTo(ctx, ctx.marker('2')) > 3) return;
              echoes++;
              const j = ctx.actor('jack');
              ctx.say(echoes === 1 ? 'WOOF!' : echoes === 2 ? 'WOOF! WOOF!' : '"WOOF," HE SAYS. "WOOF!"', { x: j.gx, y: j.gy }, '#f0b060');
              j.emote('bark');
              if (echoes === 2) heads(ctx);
              if (echoes >= 3) letThrough(ctx);
            },
            onUpdate: (ctx, w) => {
              // The window creaked: Jack steps aside (below), then the way to the bowl is free.
              if (open) {
                w.complete = true;
                return;
              }
              // Honour: walking away from the gate would be the count of Flanders turning back.
              if (!turnedBack && ctx.player.gx < ctx.marker('S').x - 0.2) {
                turnedBack = true;
                ctx.notice('TURN BACK? THE COUNT OF FLANDERS CAME BACK, FOR SHAME', C.orange);
              }
              if (!jackGate(ctx)) return;
              bumps++;
              ctx.say('NOPE!', ctx.marker('2'), '#f0b060');
              ctx.actor('jack').emote('bark');
              if (bumps === 3 || bumps === 8) ctx.notice('JACK WILL NOT MOVE. BARK?', C.orange);
              // Nobody stays stuck: pushing long enough gets him through too.
              if (bumps >= 14) letThrough(ctx);
            },
          }),
          call((ctx) => ctx.actor('jack').setBehavior({ kind: 'goto', to: { x: 8.5, y: 4.5 }, speed: 2.5 })),
          say('jack', "(A CREAK FROM THE PROFESSOR'S WINDOW. HE STEPS ASIDE.) I WAS LEAVING ANYWAY."),
          fx({ shard: 'HONOUR: DO NOT TURN BACK', supervillained: L.GAIN }),
          walk({
            objective: 'GO THROUGH TO THE BOWL',
            goal: { reach: '1', label: 'THE BOWL' },
          }),
          say('zampano', 'THERE WAS A GATE, AND IT WAS A CHIHUAHUA.', { remembered: true }),
        ];
      },
    },
    {
      id: '1.3',
      title: 'The toll at the bowl',
      happens:
        "THE WATER BOWL ON THE COMMON LAWN IS EVERYBODY'S. BAGNASKIZ THE PUG DECIDES WHO EVERYBODY IS. FOR ZAMPANO THERE IS A TOLL: A PAW, AND THE USUAL APOLOGY, WITH JACK TO CALL THE FENCES TO WATCH AND WATSON TO MIND THE BOWL. PAY IT, OR FIND ANOTHER WAY HOME.",
      source: "ORIGINAL GREENZONE SCENE: BAGNASKIZ'S CHARACTER CARD (BOARD, 11:52:06). THE BOWL'S CLANG BECOMES THE HARBOR BELL OF VENICE; THE BOWL ALWAYS ONE STEP AWAY, THE FLEET BOUGHT ON CREDIT.",
      script: () => {
        let bowl: PropEntity | null = null;
        let cutOff = 0;
        // The second garden gate on the lane, where Jack cuts him off.
        const cutGate = blockGap({ x0: 17.4, x1: 18.9, y0: 2, y1: 5 });
        let jokeT = 0;
        const jokes = ['AND THEN HE OFFERED THE OTHER PAW!', 'HA HA HA!', 'THE OTHER PAW!', 'HA HA!'];
        let j = 0;
        return [
          call((ctx) => {
            ctx.setStage('neighborhood', { skin: 'plain', at: { x: 10.5, y: 3.5 }, face: 'E' });
            bowl = placeObject(ctx, 'bowl', '1');
            ctx.addActor('bag', 'bagnaskiz', { x: 13.5, y: 2.6 }, { kind: 'idle', face: 'S' });
            ctx.addActor('sbrim', 'sbrimbrulon', { x: 13.5, y: 4.2 }, { kind: 'idle', face: 'N' });
            ctx.addActor('jack', 'jack', { x: 16.5, y: 4.5 }, { kind: 'idle', face: 'player' });
            ctx.addActor('watson', 'watson', '7', { kind: 'idle', face: 'SW' });
          }),
          card('THE BOWL', "THE BAND'S TOLL", { color: C.orange, seconds: 1.6 }),
          say('bagnaskiz', 'DRINK, SBRIMBRULON. TAKE YOUR TIME.'),
          call((ctx) => ctx.actor('sbrim').setBehavior({ kind: 'goto', to: { x: 20.5, y: 4.5 }, speed: 1.6 })),
          move('zampano', { x: 12.4, y: 3.5 }, 2),
          call((ctx) => {
            const b = ctx.actor('bag');
            b.setPosition(13.2, 3.1);
            b.emote('bark');
          }),
          say('bagnaskiz', '(HE PUTS HIS PAW OVER THE BOWL.) SIGNOR VILLANO. YOU KNOW THE TOLL. THE USUAL APOLOGY.'),
          say('jack', 'EVERYBODY! COME AND WATCH!'),
          call((ctx) => heads(ctx)),
          ask('bagnaskiz', 'THE PAW, ZAMPANO.', [
            {
              label: '(OFFER THE PAW) PARDON.',
              effects: { supervillained: -3, flags: { pawOffered: true } },
              then: [say('jack', '(OFFERING A PAW, VERY SLOWLY) PAAARDON...'), say('bagnaskiz', 'AND THE OTHER ONE.')],
            },
            { label: '(LOOK PAST HIM AT THE WATER)', then: [say('bagnaskiz', 'THE WATER IS NOT LOOKING AT YOU.')] },
          ]),
          call((ctx) => {
            if (bowl) bowl.setPosition(14.6, 2.4);
            ctx.game.audio.play('hit');
            ctx.say('CLONG.', { x: 14.6, y: 2.4 }, '#c8d0ff');
          }),
          say('watson', '(HE DRAGS THE BOWL JUST OUT OF REACH.) OOPS, MAN.'),
          walk({
            objective: "GO HOME BY SANTINA'S GATE. ANY WAY YOU CAN",
            goal: { reach: '8', label: "SANTINA'S GATE" },
            checkpoints: ['6'],
            pilot: (ctx) => {
              // Through the hedge gap, along the lower lane, up through the far gap.
              const p = ctx.player;
              if (p.gy < 6 && p.gx < 19) return { target: { x: 12.5, y: 7.5 } };
              if (p.gy >= 6 && p.gx < 19.8) return { target: { x: 20.5, y: 7.6 } };
              return null;
            },
            onUpdate: (ctx, _w, dt) => {
              const p = ctx.player;
              // Jack cuts him off at the next opening on the direct path.
              if (cutGate(ctx)) {
                const jack = ctx.actor('jack');
                jack.setPosition(18.5, 3.5);
                jack.emote('bark');
                ctx.say('NOT THIS WAY, SIGNOR!', { x: 18.5, y: 3.5 }, '#f0b060');
                if (cutOff++ === 0) ctx.notice('JACK CUTS HIM OFF. THE HEDGE IS ALWAYS OPEN', C.orange);
              }
              // From the lower lane he can hear Jack telling the same joke on the other side.
              if (p.gy > 6.6) {
                jokeT -= dt;
                if (jokeT <= 0) {
                  jokeT = 2.4;
                  ctx.say(jokes[j++ % jokes.length]!, { x: p.gx - 0.5, y: 5.4 }, '#f0b060');
                }
              }
            },
          }),
          fx({ flags: { longWay: true } }),
          card('THE LONG WAY', "TO HIS OWN NEIGHBOUR'S GATE", { color: C.orange, seconds: 2 }),
          say('zampano', 'THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.', { remembered: true }),
        ];
      },
    },
    {
      id: '1.4',
      title: "Santina's ball",
      happens:
        "AT SANTINA'S GATE, GOMONA (A POMERANIAN WHOSE DADDY BOUGHT HALF THE LANE) AND MENOMALE (HER THIN, HYSTERICAL SHADOW) ARE PLAYING KEEP-AWAY WITH SANTINA'S RED BALL. SANTINA BELIEVES IN NOTHING, SO SHE SAYS IT DOES NOT MATTER. BARK THE TWO OF THEM OFF, PICK UP THE BALL AND CARRY IT BACK TO HER GATE. IT IS ONLY A BALL.",
      source: "ORIGINAL GREENZONE SCENE (THE OWNER'S REWRITE OF THE OLD 1.4; GOMONA AND MENOMALE ARE NEW CHARACTERS). THE COURAGE OF 1.2 PUT TO THE TEST, AND THE DOG STRONGER THAN THE KNIGHT. HE BRINGS THE BALL BACK IN 8.4; THE WINDOW OF 7.3 REMEMBERS IT.",
      script: () => {
        let ball: PropEntity | null = null;
        const B = STORY.BULLIES;
        // Barks still needed to send each bully running: Gomona stands her ground, Menomale panics.
        const left: Record<string, number> = { gomona: B.GOMONA_BARKS, menomale: B.MENOMALE_BARKS };
        const runOff = (ctx: StoryScene, name: 'gomona' | 'menomale'): void => {
          const a = ctx.actor(name);
          a.setBehavior({ kind: 'goto', to: { x: 1.5, y: name === 'gomona' ? 3.5 : 4.4 }, speed: B.FLEE_SPEED, run: true });
          ctx.say(name === 'gomona' ? 'THIS LANE IS NOT EVEN NICE!' : 'AAAH! I KNEW IT! I KNEW TODAY WAS THE DAY!', { x: a.gx, y: a.gy - 0.6 }, name === 'gomona' ? '#f16b8c' : '#f1a58f');
        };
        return [
          call((ctx) => {
            ctx.setStage('neighborhood', { skin: 'plain', at: { x: 20.4, y: 3.5 }, face: 'W' });
            ctx.addActor('santina', 'santina', '9', { kind: 'idle', face: 'W' });
            ctx.addActor('gomona', 'gomona', { x: 16.2, y: 3.4 }, { kind: 'wander', speed: B.WANDER_SPEED, center: { x: 16.2, y: 3.5 }, radius: 0.9 });
            ctx.addActor('menomale', 'menomale', { x: 15.2, y: 4.1 }, { kind: 'flail', speed: B.WANDER_SPEED * 1.6, center: { x: 15.4, y: 3.8 }, radius: 1.1 });
            ball = placeObject(ctx, 'ball', { x: 16.9, y: 3.7 }, 0xff4040);
          }),
          card("SANTINA'S GATE", 'SOMEBODY HAS HER BALL', { color: C.hotPink, seconds: 1.8 }),
          say('gomona', 'MINE NOW, FOUR-EYES. MY DADDY BOUGHT HALF THIS LANE. THE OTHER HALF IS SCARED OF ME.'),
          say('menomale', "WE'RE SO MEAN. I HATE IT. I LOVE IT. GOMONA, AM I BEING MEAN ENOUGH?"),
          say('gomona', 'BARELY, MENOMALE.'),
          say('santina', '(BEHIND HER GATE, NOT LOOKING UP FROM HER BOOK) IT DOES NOT MATTER. A BALL IS A SPHERE ROLLING TOWARDS THE HEAT DEATH OF THE UNIVERSE.'),
          say('santina', 'HELLO, ZAMPANO. THEY TOOK MY BALL. NOTHING MEANS ANYTHING. IT WAS RED.'),
          say('zampano', '(SHE SAYS IT DOES NOT MATTER. THEN IT HAS TO MATTER TO SOMEBODY ELSE. GO ON, EVEN TREMBLING.)'),
          walk({
            objective: 'BARK GOMONA AND MENOMALE AWAY FROM THE BALL',
            action: 'BARK',
            pilot: (ctx) => {
              const p = ctx.player;
              const near = (['menomale', 'gomona'] as const)
                .filter((n) => left[n]! > 0)
                .map((n) => ctx.actor(n))
                .sort((a, b) => Math.hypot(a.gx - p.gx, a.gy - p.gy) - Math.hypot(b.gx - p.gx, b.gy - p.gy))[0];
              if (!near) return null;
              return { target: { x: near.gx, y: near.gy }, act: distTo(ctx, { x: near.gx, y: near.gy }) < B.RANGE * 0.8 };
            },
            onAction: (ctx, w) => {
              bark(ctx, 'WOOF!');
              for (const name of ['gomona', 'menomale'] as const) {
                if (left[name]! <= 0) continue;
                const a = ctx.actor(name);
                if (distTo(ctx, { x: a.gx, y: a.gy }) > B.RANGE) continue;
                left[name]!--;
                a.emote('hurt', 0.5);
                if (left[name]! <= 0) runOff(ctx, name);
                else ctx.say(left[name] === 1 ? 'TWICE? YOU WOULD NOT DARE A THIRD!' : 'HOW DARE YOU! DO YOU KNOW WHO MY DADDY IS?', { x: a.gx, y: a.gy - 0.6 }, '#f16b8c');
              }
              if (left.gomona! <= 0 && left.menomale! <= 0) w.complete = true;
            },
            onUpdate: (ctx, w) => {
              // Keep-away: the ball stays at Gomona's paws until she runs.
              if (ball && left.gomona! > 0) {
                const g = ctx.actor('gomona');
                ball.setPosition(g.gx + 0.45, g.gy + 0.25);
              }
              if (!w.data.told && w.time > 0.8) {
                w.data.told = true;
                ctx.notice('GET CLOSE AND BARK. GOMONA NEEDS MORE THAN ONE', C.cyan);
              }
            },
          }),
          fx({ supervillained: B.COURAGE, flags: { bulliesRouted: true } }),
          call((ctx) => {
            for (const n of ['gomona', 'menomale']) ctx.removeActor(n);
          }),
          // Gomona dropped it where she stood.
          call((ctx) => {
            const at = ball ? { x: ball.gx, y: ball.gy } : { x: 16.6, y: 3.7 };
            ctx.insert([walk({ objective: "PICK UP SANTINA'S BALL", goal: { reach: at, label: 'THE BALL' } })]);
          }),
          call((ctx) => {
            if (ball) {
              ctx.world?.removeEntity(ball);
              ball = null;
            }
            ctx.game.audio.play('ball');
          }),
          carry("SANTINA'S BALL"),
          walk({ objective: 'BRING IT BACK TO SANTINA', goal: { reach: '8', label: "SANTINA'S GATE" } }),
          face('zampano', 'E'),
          say('santina', 'OH. YOU GOT IT BACK. IT STILL MEANS NOTHING. BUT IT IS MY NOTHING.'),
          say('santina', 'YOU CAN PUT IT THROUGH THE BARS.'),
          card('', 'THE BALL IS RED. THE BALL IS ROUND. THE BALL IS IN HIS MOUTH.', { color: C.hotPink, seconds: 2 }),
          shake(4),
          say('zampano', "SORRY! I CAN'T STOP IT!!"),
          move('zampano', { x: 2.5, y: 3.5 }, 7.5, true),
          say('santina', '...OBVIOUSLY. EVERYTHING ROUND LEAVES.'),
          fx({ flags: { santinaBall: 'ranOff' } }),
          say('zampano', 'THERE WAS A BALL, AND IT WAS STRONGER THAN ME.', { remembered: true }),
        ];
      },
    },
    {
      id: '1.5',
      title: 'His own bed',
      happens:
        "HOME AT LAST, WITH SANTINA'S BALL STILL IN HIS MOUTH AND THE WHOLE DAY IN HIS LEGS: THE WALK, THE BUCKET, THE BOWL, THE BULLIES. THE PROFESSOR IS STILL REHEARSING. FIND THE DOG BED UNDER THE DESK, PUT THE BALL IN IT AND CURL UP. THE LECTURE GOES ON OVER HIS HEAD. SOME OF IT GETS IN.",
      source: "ORIGINAL GREENZONE SCENE (THE OWNER'S REWRITE: NO RAG CROSS; THE DREAM DRESSES HIM ITSELF). THE SLEEP BOUNDARY: EVERYTHING AFTER THE LAST CARD IS DREAM. HIS CUSHION RETURNS IN 8.1.",
      script: () => [
        call((ctx) => {
          ctx.setStage('study', { skin: 'plain', at: '5', face: 'NE' });
          ctx.addActor('conf', 'confusione', '6', { kind: 'idle', face: 'player' });
          ctx.addActor('prof', 'professor', '2', { kind: 'idle', face: 'player' });
          placeObject(ctx, 'dogBed', '0');
        }),
        carry("SANTINA'S BALL"),
        card('HOME', 'TIRED OF THE RUNS AND THE BULLIES', { color: '#f0d8a0', seconds: 1.8 }),
        prof('...AND THEN THEY WENT TO SLEEP, YOU UNDERSTAND. EVEN KNIGHTS SLEEP. ESPECIALLY KNIGHTS.'),
        ask('confusione', 'IS THAT HER BALL?', [
          {
            label: 'I WILL GIVE IT BACK. TOMORROW.',
            effects: { sentiment: 3, flags: { ballPromise: true } },
            then: [say('confusione', "TOMORROW. THE KNIGHT'S FAVOURITE DAY.")],
          },
          {
            label: '(HOLD IT TIGHTER.)',
            then: [say('confusione', 'SO THE KNIGHT ROBS A GIRL WHO BELIEVES IN NOTHING. NOW SHE BELIEVES IN SOMETHING.')],
          },
        ]),
        walk({
          objective: 'FIND YOUR DOG BED',
          goal: { reach: '0', label: 'HIS BED' },
          noRun: true,
          onUpdate: (ctx, w) => {
            if (!w.data.yawn && w.time > 1.2) {
              w.data.yawn = true;
              ctx.say('(YAWN.)', { x: ctx.player.gx, y: ctx.player.gy }, '#f0d8a0');
            }
          },
        }),
        dropCarried(),
        call((ctx) => {
          // He drops the ball in the bed and curls up beside it.
          placeObject(ctx, 'ball', { x: ctx.marker('0').x + 0.35, y: ctx.marker('0').y + 0.1 }, 0xff4040);
        }),
        say('zampano', 'THERE WAS A BED, AND IT WAS THE ONLY PLACE THAT WAS MINE.', { remembered: true }),
        prof('...AND IN THE SPRING THEY SET OFF FOR VENICE, WHERE THE SHIPS WERE. THE MONEY WAS ANOTHER MATTER.'),
        wait(0.8),
        card('UNDER THE DESK', "IN THE DARK, THE HEM OF HIS FATHER'S TROUSERS BECOMES THE EDGE OF A SAIL. THE UNDERSIDE OF THE DESK IS THE BOTTOM OF A SHIP. HE IS ASLEEP.", { color: '#f0d8a0' }),
      ],
    },
  ],
};
