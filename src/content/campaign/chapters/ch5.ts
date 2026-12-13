import { STORY } from '../../../config';
import { carry, dropCarried } from '../../../story/steps/carry';
import { LaddersGame, LetterGame, mini, type LetterOptions } from '../../../story/minigames';
import { ask, say } from '../../../story/steps/dialogue';
import { call, fx } from '../../../story/steps/control';
import { card } from '../../../story/steps/card';
import { stage } from '../../../story/steps/stage';
import { bandSpot, bandWalk, placeThing, playInstrument } from '../../../story/band';
import type { BandThing } from '../../../story/bandThing';
import { walk } from '../../../story/walk/walkStep';
import type { LetterTone } from '../../../systems/story/letter';
import { C } from '../../../ui/widgets/retro';
import { CHAPTER_TITLES } from '../titles';
import type { ChapterDef } from '../types';
import { errand, type ErrandDef } from './errand';
import { JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS } from './raiders';
import { distTo, followLeader } from './helpers';

/**
 * 5.2's errand: the spent quarrels below the walls of Zara, the strays, and Bagnaskiz's toll
 * among them (ADAPTATION). Exported for tests/errand.test.ts.
 */
export const QUARRELS_ERRAND: ErrandDef = {
  objective: 'GATHER THE SPENT QUARRELS BELOW THE WALLS',
  counter: 'QUARRELS',
  seed: 52,
  kit: 'mittens',
  // The strip under the wall and the siege lines, where the shooting was.
  area: { x: 6, y: 5, w: 41, h: 22 },
  things: [{ sprite: 'bolt', label: 'A CROSSBOW QUARREL', count: 26 }],
  need: 24,
  foes: [
    { who: 'hound', at: { x: 15.5, y: 7.5 } },
    { who: 'hound', at: { x: 33.5, y: 8.5 } },
    { who: 'bagnaskiz', at: { x: 23.5, y: 18.5 }, toll: true },
    { who: 'hound', at: { x: 41.5, y: 22.5 } },
    { who: 'hound', at: { x: 9.5, y: 30.5 } },
    { who: 'hound', at: { x: 44.5, y: 38.5 } },
  ],
  // Hungry, not fierce: two barks or one blow send a stray running.
  fight: { hp: 1, speed: 1.5, routLines: ['YIP! YIP!', 'GRRR... YIP!', '(IT RUNS FOR THE WOODS)'] },
};

/**
 * 5.4: what the barons' letter is worth, by how the whole of it reads (LetterGame: each word owns
 * what was done at Zara or excuses it; ADAPTATION). Honest, Grace as before and Standing lost: the
 * barons did not want it read. Excusing, the barons like it; it still asks forgiveness. Between, the
 * barons' own draft among them, half of it.
 */
const LETTER_REWARDS: NonNullable<LetterOptions['rewards']> = {
  honest: { grace: 4, standing: -2 },
  mixed: { grace: 2 },
  excusing: { grace: 1, standing: 2 },
};
/** 5.4: the letter named after it is read, in yellow. */
const LETTER_NOTICE: Record<LetterTone, string> = {
  honest: 'AN HONEST LETTER',
  mixed: 'A HALF-HONEST LETTER',
  excusing: 'A LETTER OF EXCUSES',
};
/** 5.4: the envoy on how the barons took it (invented dialogue, ADAPTATION). */
const LETTER_BARONS: Record<LetterTone, string> = {
  honest: 'THE BARONS WINCED AT EVERY WORD. ROME WILL KNOW WHAT WE DID, AND WHY.',
  mixed: 'THE BARONS NODDED AT HALF OF IT. ROME WILL READ ALL OF IT.',
  excusing: 'THE BARONS NODDED AT EVERY WORD. IN THIS LETTER, NOBODY DID ANYTHING.',
};

/**
 * Level 5 — Zara, November 1202 to spring 1203: the first diversion. A Christian city, held by
 * the King of Hungary, is attacked for the Venetians in exchange for time on the debt. The pope
 * forbids it; the host is divided; the city falls; the host quarrels inside it and winters there,
 * still owing the money (Villehardouin pp. 16-27; Clari 13-16).
 */
export const CH5: ChapterDef = {
  number: 5,
  title: CHAPTER_TITLES[4],
  intro: 'ZARA HAS CHURCH TOWERS WITH CROSSES ON TOP, LIKE THE ONE SEWN ON HIS BACK. THE HOST IS GOING TO TAKE IT FOR THE VENETIANS, BECAUSE OF THE DEBT. ZAMPANO WILL CLIMB A LADDER AND HEAR THE REASONS AFTERWARDS.',
  cast: 'BAGNASKIZ AS THE MARSHAL; THE DOGE; SBRIMBRULON AS PIERRE; CONFUSIONE AS ALEAUME; AN ABBOT WITH A LETTER',
  theme: 'zara',
  music: 'level5',
  // The bullies in costume at the treats, in turn (story/walk/forage.ts).
  raiders: [JACK_AT_THE_TREATS, WATSON_AT_THE_TREATS],
  professor: {
    text: "THE ABBOT FORBADE IT IN THE POPE'S NAME. THE CITY FELL ANYWAY. THEN THE ABSOLUTION CAME BACK FROM ROME, AND CLARI AND VILLEHARDOUIN DO NOT EVEN AGREE ON WHO IT WAS FOR.",
  },
  subLevels: [
    {
      id: '5.1',
      title: 'A small favour for Venice',
      happens:
        "AN ABBOT READS OUT THE POPE'S PROHIBITION: THE PEOPLE OF ZARA ARE CHRISTIANS. THE DOGE WILL NOT HEAR OF STOPPING. THERE ARE TWO GROUPS ON THE QUAY NOW, AND NEITHER WILL CROSS TO THE OTHER: CARRY THEIR MESSAGES. THEN HE WILL HAVE TO SAY ONE OF THEM ALOUD HIMSELF, WITH BOTH SIDES LISTENING. THE MARSHAL HAS A LONG MEMORY.",
      source:
        "VILLEHARDOUIN PP. 20-21: THE ABBOT OF VAUX FORBIDS THE ATTACK 'ON THE PART OF THE POPE OF ROME'; THE PARTY THAT WANTED THE HOST BROKEN UP; THE BARONS PERSIST. CLARI 14: ZARA HAS A LETTER FROM ROME THREATENING EXCOMMUNICATION, AND THE DOGE WILL NOT REFRAIN FOR IT. THE MESSENGER ROLE IS ADAPTATION.",
      script: () => [
        stage('zara', [
          { name: 'k1', who: 'knight', at: '8', face: 'E' },
          { name: 'k2', who: 'pilgrim', at: { x: 4.5, y: 9.5 }, face: 'E' },
          { name: 'abbot', who: 'abbot', at: { x: 6.5, y: 7.5 }, face: 'SE' },
          { name: 'marshal', who: 'bagnaskizMarshal', at: '9', face: 'W' },
          { name: 'doge', who: 'doge', at: { x: 15.5, y: 8.2 }, face: 'W' },
          // Between the two groups on the quay, where the start used to be (it moved to the camp).
        ], { at: { x: 15.5, y: 16.5 } }),
        say('voice', 'ABOVE THE WALLS: CHURCH TOWERS, AND CROSSES ON THEM.'),
        say('abbot', "(AN ABBOT, WITH A LETTER) LORDS, ON THE POPE'S BEHALF I FORBID YOU TO ATTACK THIS CITY. THE PEOPLE IN IT ARE CHRISTIANS."),
        say('doge', 'NOT FOR ALL THE LETTERS IN ROME. THIS CITY IS MINE AND IT WAS TAKEN FROM ME.'),
        say('voice', 'TWO GROUPS ON THE QUAY. NEITHER WILL WALK OVER TO THE OTHER. A SMALL DOG CAN.'),
        walk({ objective: 'HEAR THE FIRST GROUP', goal: { reach: '8', radius: 1.4, label: 'THE FIRST GROUP' } }),
        say('knight', 'WE TOOK THE CROSS TO GO TO JERUSALEM. NOT TO TAKE A CHRISTIAN CITY FOR VENICE. TELL THEM THAT.'),
        carry('THE MESSAGE'),
        walk({ objective: 'CARRY THE MESSAGE TO THE OTHER GROUP', goal: { reach: '9', radius: 1.4, label: 'THE MARSHAL' } }),
        say('marshal', 'TELL THEM THE HOST FALLS APART UNLESS WE HELP THE DOGE. NO ZARA, NO SHIPS, NO JERUSALEM.'),
        carry('THE ANSWER'),
        walk({ objective: 'CARRY THE ANSWER BACK', goal: { reach: '8', radius: 1.4, label: 'THE FIRST GROUP' } }),
        dropCarried(),
        call((ctx) => {
          ctx.actor('marshal').setPosition(ctx.marker('7').x, ctx.marker('7').y);
          ctx.actor('marshal').face('W');
        }),
        say('voice', 'NOW BOTH GROUPS ARE LISTENING TO THE DOG.'),
        ask('marshal', 'WELL, LITTLE KNIGHT? SAY IT OUT LOUD.', [
          {
            label: 'WE TOOK THE CROSS TO GO TO JERUSALEM.',
            cost: STORY.COST.SPEAK_UP,
            effects: { standing: -12, supervillained: 5, grace: 4, flags: { dissent: true } },
            then: [say('marshal', 'I WILL REMEMBER WHO SAID THAT.')],
          },
          { label: 'THE HOST FALLS APART UNLESS WE HELP THE DOGE.', effects: { standing: 5 }, then: [say('marshal', 'GOOD DOG.')] },
        ]),
        say('doge', 'A SMALL FAVOUR FOR VENICE. THEN JERUSALEM.'),
        card('THE SIEGE BEGINS', 'SOME LORDS PITCH THEIR TENTS AWAY FROM THE OTHERS', { color: C.orange, seconds: 2.2 }),
        say('zampano', 'THERE WAS A MESSAGE, AND IT WAS HEAVIER EACH WAY.', { remembered: true }),
      ],
    },
    {
      id: '5.2',
      title: 'A cross above the wall',
      happens:
        'THE ASSAULT ON ZARA, BY LADDER. CLIMB, THEN STEADY THE LADDER FOR THE NEXT SMALL BODY. WHEN THE CITY GIVES IN, ITS GOODS ARE CARRIED OUT: FOLLOW ONE BOLT OF RED CLOTH FROM ITS HOUSE TO THE COMMON PILE, AND REMEMBER THE HOUSE. BELOW THE WALLS THE SPENT QUARRELS LIE EVERYWHERE, AND NOBODY HAS MONEY FOR NEW ONES: GATHER THEM, PAST THE STRAYS OF THE SIEGE LINES. ONE OF THE STRAYS IS A PUG FROM THE LAWN. BAGNASKIZ TAKES HIS TOLL HERE TOO.',
      source:
        'VILLEHARDOUIN PP. 21-22: THE SIEGE, THE SURRENDER, THE CITY DIVIDED BETWEEN VENETIANS AND FRANKS. THE LADDER, THE STONES AND THE BOLT OF CLOTH ARE ADAPTATION; THE CLOTH PREPARES THE COMMON PILE OF 1204. THE QUARRELS BELOW THE WALLS AND THE STRAY DOGS (AN ERRAND) ARE ADAPTATION. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION.',
      script: () => {
        let clothT = 0;
        return [
          stage('zara', [], { at: '4' }),
          card('HIS CROSS CATCHES ON THE LADDER', '"GET A MOVE ON!"', { color: C.yellow, seconds: 1.8 }),
          mini(() => new LaddersGame({ rungs: 99, objective: 'CLIMB THE LADDER, AVOID THE STONES', won: 'UP AND OVER!' }), { won: { supervillained: 4 }, rough: { supervillained: 2 } }),
          call((ctx) => {
            ctx.setStage('zara', { at: { x: 9.5, y: 5.5 } });
            ctx.addActor('sbrim', 'sbrimbrulonKnight', { x: 10.5, y: 5.5 }, { kind: 'idle', face: 'W' });
          }),
          say('sbrimbrulon', 'HOLD IT STEADY, LITTLE ONE. THE NEXT ONE IS EVEN SMALLER THAN YOU.'),
          walk({
            objective: 'STEADY THE LADDER: STAND STILL',
            survive: 3,
            pilot: () => ({ target: { x: 9.5, y: 5.5 }, hold: true }),
            onUpdate: (ctx, w) => {
              ctx.hud.setMode({ label: 'STEADY...', value: Math.min(1, w.time / 3), color: 0x5ac8ff });
              if (Math.hypot(ctx.player.vx, ctx.player.vy) > 0.3) {
                w.time = 0;
                if (!w.data.warned) {
                  w.data.warned = true;
                  ctx.notice('IT WOBBLES! STAND STILL', C.orange);
                }
              }
            },
          }),
          card('THE CITY SURRENDERS', 'THE GOODS ARE CARRIED OUT', { color: C.orange, seconds: 2.4 }),
          call((ctx) => {
            ctx.setStage('zara', { at: { x: 5.5, y: 11.5 } });
            ctx.addActor('porter', 'burgher', '2', { kind: 'idle', face: 'player' });
          }),
          followLeader({
            objective: 'KEEP THE BOLT OF CLOTH IN VIEW, FROM THE HOUSE TO THE PILE',
            leader: 'porter',
            path: ['4', '6'],
            speed: 1.6,
            onUpdate: (ctx, _w, dt) => {
              clothT -= dt;
              if (clothT > 0) return;
              clothT = 1.4;
              const a = ctx.actor('porter');
              ctx.say('[A BOLT OF RED CLOTH]', { x: a.gx, y: a.gy }, '#ff6a6a');
            },
          }),
          card('THE COMMON PILE', 'ONE BOLT OF CLOTH, FROM A HOUSE TO THE PILE', { color: '#d8d8e8', seconds: 2.2 }),
          fx({ coins: 5, flags: { clothRoute: true } }),
          // Below the walls: the spent quarrels, the strays and Bagnaskiz's toll (an errand, the Green Zone's treats and bully): ADAPTATION.
          card('BELOW THE WALLS', 'THE SIEGE HAS LEFT THE GROUND BRISTLING WITH QUARRELS', { color: C.orange, seconds: 2.4 }),
          call((ctx) => {
            ctx.setStage('zarawalls', { at: 'S', face: 'N' });
            ctx.addActor('sbrim', 'sbrimbrulonKnight', '1', { kind: 'idle', face: 'player' });
            ctx.addActor('conf', 'confusione', '2', { kind: 'idle', face: 'player' });
          }),
          say('sbrimbrulon', 'EVERY QUARREL OUR CROSSBOWMEN SHOT AT ZARA IS LYING UNDER ITS WALLS, LITTLE ONE, AND NOBODY HAS THE MONEY FOR NEW ONES. BRING THEM BACK.'),
          say('confusione', 'THE STRAY DOGS OF THE SIEGE LINES ARE HUNGRY, BROTHER. BARK THEM OFF, OR THE SWORD: THE POPE SAID NOTHING ABOUT DOGS.'),
          say('voice', 'AMONG THE STRAYS, THE PUG FROM THE LAWN. THE POPE SAID NOTHING ABOUT HIM EITHER.'),
          errand(QUARRELS_ERRAND),
          say('sbrimbrulon', 'EVERY ONE COUNTED, LITTLE ONE. THE CROSSBOWMEN WILL SHOOT THEM AGAIN, AT WHOEVER THE DOGE NAMES NEXT.'),
          say('zampano', 'THERE WAS A CLOTH, AND I WATCHED IT ALL THE WAY.', { remembered: true }),
        ];
      },
    },
    {
      id: '5.3',
      title: 'Whose orders?',
      happens:
        'INSIDE THE CITY THE VENETIANS AND THE PILGRIMS FALL OUT, AND FIGHT IN THE STREETS ALL NIGHT. ON THE WAY THROUGH, THREE MEN TELL HIM WHAT HE OWES: AN ABBOT, THE MARSHAL, A VENETIAN. ALEAUME WILL ASK WHICH ONE HE BELIEVES. THEN GET HIM HOME THROUGH THE BRAWL WITH BARK AND SHIELD: THESE ARE CHRISTIANS, AND EVERY SWORD BLOW THAT LANDS COSTS GRACE. BY MORNING THE STREETS ARE FULL OF TORN-OFF CROSSES. PICK THEM UP, PAST JACK, THE BRAWLERS AND THE LOOTERS.',
      source:
        "VILLEHARDOUIN P. 22 (A FRAY BETWEEN VENETIANS AND FRANKS; PEACE AFTER A WEEK) AND PP. 20-21; CLARI 15 (A GREAT CONTENTION BETWEEN THE VENETIANS AND THE BASER SORT OF PILGRIMS, A NIGHT AND HALF A DAY). REPLACES THE OLD PENITENTIAL/URBAN II EXCURSUS. THE THREE SPEECHES, THE CHOICE, THE FIGHT THROUGH THE BRAWL AND THE GRACE IT COSTS TO USE THE SWORD ARE ADAPTATION. THE CROSSES TORN OFF IN THE FRAY, THE LOOTERS AND JACK IN THE STREETS (AN ERRAND) ARE ADAPTATION.",
      script: () => {
        let brawlT = 0;
        return [
          stage('zara', [
            // Beside the start, up and to the left of it.
            { name: 'conf', who: 'confusione', at: { x: 26.5, y: 27.5 }, face: 'NW' },
            // Off the tent at (10, 11), still face to face with b2 across the way.
            { name: 'b1', who: 'venetian', at: { x: 10.6, y: 12.4 }, face: 'E' },
            { name: 'b2', who: 'knight', at: { x: 11.5, y: 11.5 }, face: 'W' },
            { name: 'abbot', who: 'abbot', at: '6', face: 'S' },
            { name: 'marshal', who: 'bagnaskizMarshal', at: '2', face: 'S' },
            { name: 'venetian', who: 'venetian', at: '1', face: 'S' },
          ]),
          call((ctx) => {
            ctx.actor('conf').setBehavior({ kind: 'follow', target: ctx.player, distance: 1.2, speed: 3, side: 0.8 });
            for (const n of ['b1', 'b2']) ctx.actor(n).setBehavior({ kind: 'flail', speed: 1.4, center: { x: 11, y: 11.5 }, radius: 1.2 });
          }),
          say('confusione', 'BROTHER, THE VENETIANS AND OUR PEOPLE ARE FIGHTING IN THE STREETS. AND EVERYONE HAS AN OPINION ABOUT WHAT WE OWE.'),
          walk({
            objective: 'HEAR THE ABBOT, THE MARSHAL AND THE VENETIAN',
            pickups: [
              { at: { x: 13.5, y: 13.5 }, kind: 'spot', label: 'THE ABBOT', text: '"YOU WERE FORBIDDEN. YOU OWE THE POPE AN APOLOGY, AND THE PEOPLE OF THIS CITY MORE."' },
              { at: { x: 6.5, y: 9.5 }, kind: 'spot', label: 'THE MARSHAL', text: '"YOU OWE THE HOST. IF WE SCATTER, NOBODY GETS ANYWHERE."' },
              { at: { x: 9.5, y: 7.5 }, kind: 'spot', label: 'A VENETIAN', text: '"YOU OWE US THIRTY-SIX THOUSAND MARKS. THE REST IS SERMONS."' },
            ],
            onUpdate: (ctx, _w, dt) => {
              brawlT -= dt;
              if (brawlT > 0) return;
              brawlT = 1.5;
              ctx.say(['YOU CHEATED US!', 'GET OFF MY STREET!', 'VENICE!', 'PICARDY!'][Math.floor(Math.random() * 4)]!, { x: 11, y: 11.5 }, C.orange);
            },
          }),
          ask('confusione', 'SO, BROTHER. WHO DO WE OWE?', [
            {
              label: 'THE POPE. WE WERE FORBIDDEN, AND WE DID IT.',
              effects: { grace: 5, standing: -3, flags: { zaraOwe: 'pope' } },
              then: [say('confusione', 'THEN WE HAVE ALREADY FAILED TO PAY. GOOD TO KNOW.')],
            },
            {
              label: 'THE HOST. WITHOUT IT NOBODY REACHES ANYTHING.',
              effects: { standing: 4, flags: { zaraOwe: 'host' } },
              then: [say('confusione', 'THE MARSHAL WILL BE PLEASED. THE MARSHAL IS ALWAYS PLEASED WITH THE HOST.')],
            },
            {
              label: 'VENICE. WE OWE THEM MONEY. THAT IS ALL.',
              effects: { supervillained: 2, grace: -3, flags: { zaraOwe: 'debt' } },
              then: [say('confusione', 'AT LEAST MONEY CAN BE COUNTED.')],
            },
          ]),
          call((ctx) => {
            ctx.addActor('b3', 'pilgrim', { x: 12.5, y: 12.5 }, { kind: 'idle', face: 'player' });
            ctx.notice('THE BRAWL SPILLS INTO YOUR STREET', C.orange);
          }),
          say('confusione', 'THE POPE FORBADE US TO DRAW ON CHRISTIANS, BROTHER. A BARK, A SHIELD. NOT THE SWORD.'),
          walk({
            objective: 'GET BACK TO YOUR QUARTERS THROUGH THE BRAWL',
            goal: { reach: 'S', label: 'QUARTERS' },
            fight: {
              foes: ['b1', 'b2', 'b3'],
              rout: 0,
              hp: 2,
              speed: 1.3,
              radius: 3.5,
              leash: 5,
              routLines: ['VENICE!', 'PICARDY!', 'NOT WORTH IT!'],
              swordCost: { grace: -1 },
              swordCostText: 'A SWORD ON A CHRISTIAN, AT ZARA: THE FORBIDDEN THING',
              knockedText: 'UP AGAIN. BARK THEM BACK OR RAISE THE SHIELD AND PUSH THROUGH.',
            },
          }),
          // The morning after: the crosses torn off in the fray (an errand, the Green Zone's treats and bully): ADAPTATION.
          card('THE NEXT MORNING', 'THE FRAY GOES ON INTO THE DAY. THE STREETS ARE FULL OF TORN-OFF CROSSES.', { color: C.orange, seconds: 2.6 }),
          call((ctx) => {
            ctx.setStage('zarastreets', { at: 'S', face: 'NE' });
            ctx.addActor('conf', 'confusione', '1', { kind: 'idle', face: 'player' });
          }),
          say('confusione', "LOOK, BROTHER: CROSSES. TORN OFF IN THE NIGHT, OURS AND THE VENETIANS' ALIKE. EVERY ONE OF THEM WAS A VOW."),
          say('confusione', 'PICK THEM UP AND I WILL SEW THEM BACK ON, HERE ON THE QUAY. JACK AND HIS KIND ARE GOING THROUGH THE HOUSES. BARK THEM OFF, AND THE SHIELD IF THEY COME TOO CLOSE: NOT THE SWORD.'),
          errand({
            objective: 'PICK UP THE CROSSES TORN OFF IN THE FRAY',
            counter: 'CROSSES',
            seed: 53,
            kit: 'bridle',
            things: [{ sprite: 'clothCross', label: 'A CLOTH CROSS', count: 34 }],
            need: 30,
            foes: [
              { who: 'jack', at: { x: 25.5, y: 29.5 }, cutOff: true },
              { who: 'venetian', at: { x: 14.5, y: 17.5 } },
              { who: 'venetian', at: { x: 27.5, y: 10.5 } },
              { who: 'pilgrim', at: { x: 38.5, y: 22.5 } },
              { who: 'pilgrim', at: { x: 47.5, y: 42.5 } },
              { who: 'crowdA', at: { x: 25.5, y: 46.5 } },
              { who: 'crowdB', at: { x: 38.5, y: 5.5 } },
            ],
            // Christians, as in the brawl: two barks send one running; a sword blow does it at once, and costs Grace.
            fight: {
              hp: 1,
              speed: 1.4,
              routLines: ['VENICE!', 'PICARDY!', 'NOT WORTH IT!', 'KEEP YOUR CROSSES!'],
              swordCost: { grace: -1 },
              swordCostText: 'A SWORD ON A CHRISTIAN, AT ZARA: THE FORBIDDEN THING',
              knockedText: 'UP AGAIN. BARK THEM OFF: THE SHIELD ONLY HOLDS THEM BACK.',
            },
          }),
          say('confusione', '(SEWING) THIRTY CROSSES. NOBODY WILL EVER KNOW WHICH BACK EACH ONE CAME OFF.'),
          card('A WEEK LATER', 'THE STREETS MAKE PEACE. NOBODY MAKES PEACE WITH THE DEBT.', { color: '#9aa4c0', seconds: 2.2 }),
          say('zampano', 'THERE WERE THREE DEBTS, AND I COULD ONLY PAY ONE.', { remembered: true }),
        ];
      },
    },
    {
      id: '5.4',
      title: 'A letter for Rome',
      happens:
        'THE BARONS ARE SENDING ENVOYS TO ROME TO ASK FORGIVENESS, AND THE LETTER IS NOT WRITTEN YET. ASSEMBLE THEIR ACCOUNT FROM THE WORDS ON THE WRITING TABLE AND READ IT ALOUD: IT CAN OWN WHAT WAS DONE AT ZARA, OR EXCUSE IT. THEN WAIT FOR THE ANSWER. THERE WILL BE MORE THAN ONE.',
      source:
        "VILLEHARDOUIN PP. 26-27: ENVOYS TO ROME; THE POPE ABSOLVES THE PILGRIMS. THE ENVOYS NAMED BY VILLEHARDOUIN: NEVELON BISHOP OF SOISSONS, JOHN OF NOYON, JOHN OF FRIAIZE AND ROBERT OF BOVES (WHO DOES NOT COME BACK). CLARI 15: LETTERS 'WHEREBY ALL THE PILGRIMS AND ALL THE VENETIANS WERE ABSOLVED'. THE TWO ACCOUNTS DIFFER AND THE SCENE KEEPS BOTH. NO PAPAL WORDS ARE QUOTED. THE WRITING TABLE, WHICH WORDS OWN OR EXCUSE WHAT WAS DONE, WHAT THE LETTER IS WORTH AND THE ENVOY'S WORDS ARE ADAPTATION.",
      script: () => [
        stage('zara', [{ name: 'envoy', who: 'envoy', at: '7', face: 'SE' }], { at: '1' }),
        say('envoy', "THE BARONS' WRITING TABLE. THE WORDS ARE ALL THERE. YOU READ IT ALOUD, LITTLE ONE; YOUR VOICE IS THE BIGGEST THING ABOUT YOU."),
        // The letter pays by how it reads, inside the game (LETTER_REWARDS): no `won` here.
        mini(() => new LetterGame({ rewards: LETTER_REWARDS })),
        call((ctx) => {
          const tone = (ctx.state.flags.letterTone as LetterTone | undefined) ?? 'mixed';
          // After the meters' notices (at 0 and 0.25 s).
          ctx.notice(LETTER_NOTICE[tone], C.yellow, 0.5);
          ctx.insert([say('envoy', LETTER_BARONS[tone])]);
        }),
        say('marshal', 'THE POPE HAS ABSOLVED THE PILGRIMS. THAT IS WHAT MATTERS.'),
        say('voice', '(THE CAMP) EVERYONE IS ABSOLVED. THE VENETIANS TOO, THEY SAY.'),
        say('doge', '(FROM THE QUAY) WE CAN WAIT.'),
        say('zampano', 'THERE WAS A LETTER, AND IT SAID WHAT I READ. THE ANSWER SAID TWO THINGS.', { remembered: true }),
      ],
    },
    {
      id: '5.5',
      title: 'Winter at Zara',
      happens:
        'NOBODY SAILS IN WINTER. ON THE QUAY THE SAILMAKERS ARE TAKING DOWN THE CANVAS: CARRY THE LAST ROLLED SAIL INTO THE STOREHOUSE. THE STREET WHERE THE GOODS WERE COUNTED IS THE WINTER CAMP NOW. THERE IS AN ACCOUNT BOARD IN IT, AND A PIECE OF CHALK. WRITE DOWN WHAT IS STILL OWED.',
      source:
        'CLARI 13 AND 16: IT IS WINTER; THE PILGRIMS WINTER AT ZARA AND LOSE HEART; THEY CANNOT REACH BABYLON OR ALEXANDRIA WITHOUT MONEY AND FOOD (CLARI XVI, MUNRO). THE SAIL, THE STOREHOUSE AND THE BOARD ARE ADAPTATION. THE LAST STUB OF CHALK (THE ONE-DOG BAND) IS ADAPTATION.',
      script: () => {
        // The One-Dog Band: the chalk is worn to a stub at the board's foot. LOOK at it, or walk
        // on to the camp (ADAPTATION; never needed).
        const BOARD = { x: 9.6, y: 6.6 };
        const STUB = { x: 10.4, y: 7.2 };
        let stub: BandThing | null = null;
        const scrape = bandSpot({
          id: 'last-chalk',
          at: () => STUB,
          hint: 'THE CHALK, WORN TO A STUB',
          thing: () => stub,
          play: (ctx) => {
            ctx.player.startAction('sniff', 0.6);
            stub?.strike();
            playInstrument(ctx, 'last-chalk');
            ctx.say('SKRITCH-KA.', STUB, '#f4f0e6');
          },
        });
        return [
        // The sailmaker brings the last sail out to him in the camp; the storehouse is in the town.
        stage('zara', [{ name: 'sailmaker', who: 'sailmaker', at: { x: 26.3, y: 28.9 }, face: 'E', behavior: { kind: 'idle', face: 'player' } }], { at: 'S' }),
        say('sailmaker', 'THE LAST SAIL. NOBODY SAILS IN WINTER. TAKE IT TO THE STOREHOUSE.'),
        carry('THE LAST ROLLED SAIL'),
        walk({ objective: 'CARRY THE LAST SAIL INTO THE STOREHOUSE', goal: { reach: '3', label: 'STOREHOUSE', landmark: { style: 'storehouse', orientation: 'NE' } } }),
        dropCarried(),
        card('THE WINTER CAMP', 'THE STREET WHERE THE GOODS WERE COUNTED', { color: '#9aa4c0', seconds: 2 }),
        call((ctx) => {
          placeThing(ctx, 'board', BOARD).cue = false;
        }),
        walk({
          objective: 'CHALK THE UNPAID BALANCE ON THE ACCOUNT BOARD',
          action: 'CHALK',
          goal: { reach: '1', label: 'ACCOUNT BOARD' },
          // Reaching the board is not enough: only the chalk finishes the walk.
          survive: 1e9,
          pilot: (ctx) => ({ target: ctx.marker('1'), hold: true, act: distTo(ctx, ctx.marker('1')) < 1.2 }),
          onAction: (ctx, w) => {
            if (distTo(ctx, ctx.marker('1')) > 1.5) return;
            w.complete = true;
          },
        }),
        card('JERUSALEM', 'STILL OWED TO VENICE: 36,000 MARKS. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.', { above: 'SOMEONE HAS ALREADY WRITTEN', color: '#f0f0f0' }),
        call((ctx) => {
          stub = placeThing(ctx, 'stub', STUB);
        }),
        bandWalk(scrape, { objective: 'LOOK AT THE CHALK STUB, OR GO ON TO THE CAMP', goal: { reach: '4', label: 'THE CAMP', landmark: { style: 'camp', orientation: 'NW' } } }),
        say('zampano', 'THERE WAS A BOARD, AND JERUSALEM WAS AT THE TOP OF IT.', { remembered: true }),
        ];
      },
    },
  ],
};
