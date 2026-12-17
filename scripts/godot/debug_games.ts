/**
 * The TS twin of the Godot port's DEBUG > GAMES (godot/src/automation/debug_games.gd, written after this module as its
 * port, statement for statement; README D13: a development aid of the debug builds, not game UI): each mini-game of the
 * levels played alone, as a `mini()` step in a StoryScene on its scene's stage, so that it can be tried on a phone
 * before (and after) the level that holds it is ported, and so that the screenshots of scripts/godot/ts_shots.mjs
 * (mg-ladders, mg-tug-row, mg-tug, upright and -landscape) show the same moment as the Godot ones (npm run
 * godot:compare). Imported in the booted game's page (the harness) and mounted as its only scene (`mountDebugGame`,
 * through window.__sv's game); it changes nothing in src/.
 *
 * Every step is copied from its level's script (src/content/campaign/chapters/ch4.ts, ch5.ts, ch7.ts) as level data:
 * the steps that set the stage the game is played on (a `stage()`, or the `call()` that sets it), then the `mini()`
 * with the options and rewards the chapter gives it. No new game text: the HUD shows the sub-level's id and title, as
 * in the level.
 *
 *   parade   PARADE (4.1)   ch4.ts 4.1: stage('ship', [watson at '7' N, trumpeter (venetian) at '8' SE], { at: '4' }),
 *                           mini(parade, { won: { sentiment: 8, marvel }, lost: { sentiment: 2, marvel } })
 *   skiff    SKIFF (4.2)    ch4.ts 4.2: stage('ship', [watson at '5' W], { at: '1' }),
 *                           mini(BoatGame({ objective, won: 'ALONGSIDE!', mate: 'watson' }), { won: 4, rough: 2 })
 *   rowing   ROWING (4.3)   ch4.ts 4.3: call(setStage('deckToDeck', { at: 'S', face: 'N' }), the marshal at '1'),
 *                           mini(rowing, { won: { sentiment: 4 }, lost: { sentiment: 1 } })
 *   ladders  LADDERS (5.2)  ch5.ts 5.2: stage('zara', [], { at: '4' }),
 *                           mini(LaddersGame({ rungs: 99, ... }), { won: { supervillained: 4 }, rough: 2 })
 *   tug-row  TUG ROW (7.1)  ch7.ts 7.1: call(setStage('city', { at: CITY_SPOTS.start71 }), bleach -0.6),
 *                           mini(TugGame({ ..., friend: 'prince' }), { lost: { sentiment: 3 } })
 *   bridge   BRIDGE (7.7)   ch7.ts 7.7: stage('breach', [the legate, Aleaume, Jack]),
 *                           mini(BridgeGame, { won: { supervillained: 3 }, rough: { supervillained: 2 } })
 *   tug      TUG (7.7)      ch7.ts 7.7: stage('breach', [the legate, Aleaume, Jack]),
 *                           mini(TugGame({ ..., friend: 'confusioneKnight' }), { lost: { sentiment: 6 } })
 *
 * The scene: `new StoryScene(game, newCampaign(), debugGameChapter(key), debugGameSub(key), hooks)` (a fresh campaign
 * of its own, never saved: no flow commits it), the chapter's number, theme and music as its level's (the number is what
 * the scene reads: the palette, the costumes, the Sentiment fade on entering a scene of the dream). Its hooks: on
 * finished and on menu, back to where it came from (the Godot DEBUG menu); in the page, nothing (`mountDebugGame`).
 */
import type { Game } from '../../src/core/app/game';
import { CHAPTER_TITLES } from '../../src/content/campaign/titles';
import type { ChapterDef, SubLevelDef } from '../../src/content/campaign/types';
import { CITY_SPOTS } from '../../src/content/maps/cityPlan';
import type { Step } from '../../src/story/engine/step';
import { StoryScene, type StoryHooks } from '../../src/story/engine/storyScene';
import { BoatGame, BridgeGame, LaddersGame, TugGame, mini, parade, rowing } from '../../src/story/minigames';
import { call } from '../../src/story/steps/control';
import { stage } from '../../src/story/steps/stage';
import { newCampaign } from '../../src/systems/campaign/rules';

/** A game of DEBUG > GAMES, by its key. */
export type DebugGameKey = 'parade' | 'skiff' | 'rowing' | 'ladders' | 'tug-row' | 'bridge' | 'tug';

/** What DEBUG > GAMES shows and builds for a game: its row, and the level and sub-level it is copied from. */
export interface DebugGame {
  readonly label: string;
  readonly chapter: number;
  readonly theme: string;
  readonly music: string;
  readonly id: string;
  readonly title: string;
}

/** The games, in the list's order. */
export const DEBUG_GAMES: Readonly<Record<DebugGameKey, DebugGame>> = {
  parade: { label: 'PARADE (4.1)', chapter: 4, theme: 'sea', music: 'level4', id: '4.1', title: 'Veni Creator' },
  skiff: { label: 'SKIFF (4.2)', chapter: 4, theme: 'sea', music: 'level4', id: '4.2', title: 'Horses below deck' },
  rowing: { label: 'ROWING (4.3)', chapter: 4, theme: 'sea', music: 'level4', id: '4.3', title: 'Rumours on deck' },
  ladders: { label: 'LADDERS (5.2)', chapter: 5, theme: 'zara', music: 'level5', id: '5.2', title: 'A cross above the wall' },
  'tug-row': { label: 'TUG ROW (7.1)', chapter: 7, theme: 'constantinople', music: 'level7', id: '7.1', title: 'Looking both ways' },
  bridge: { label: 'BRIDGE (7.7)', chapter: 7, theme: 'constantinople', music: 'level7', id: '7.7', title: 'The hole in the wall' },
  tug: { label: 'TUG (7.7)', chapter: 7, theme: 'constantinople', music: 'level7', id: '7.7', title: 'The hole in the wall' },
};

/** The game's script: its scene's stage, then its mini-game (see the header). A fresh list every time. */
export function debugGameScript(key: DebugGameKey): Step[] {
  switch (key) {
    case 'parade':
      // ch4.ts 4.1 (the deck before the singing; the walk to the bow and the trumpet left out).
      return [
        stage(
          'ship',
          [
            { name: 'watson', who: 'watson', at: '7', face: 'N' },
            { name: 'trumpeter', who: 'venetian', at: '8', face: 'SE' },
          ],
          { at: '4' },
        ),
        mini(parade, { won: { sentiment: 8, marvel: 'THE FLEET LEAVING VENICE' }, lost: { sentiment: 2, marvel: 'THE FLEET LEAVING VENICE' } }),
      ];
    case 'skiff':
      // ch4.ts 4.2.
      return [
        stage('ship', [{ name: 'watson', who: 'watson', at: '5', face: 'W' }], { at: '1' }),
        mini(() => new BoatGame({ objective: 'EASE THE SKIFF ALONGSIDE THE TRANSPORT WITHOUT SWAMPING IT', won: 'ALONGSIDE!', mate: 'watson' }), { won: { sentiment: 4 }, rough: { sentiment: 2 } }),
      ];
    case 'rowing':
      // ch4.ts 4.3 (the decks after the squall; the errand left out).
      return [
        call((ctx) => {
          ctx.setStage('deckToDeck', { at: 'S', face: 'N' });
          ctx.addActor('marshal', 'bagnaskizMarshal', '1', { kind: 'idle', face: 'player' });
        }),
        mini(rowing, { won: { sentiment: 4 }, lost: { sentiment: 1 } }),
      ];
    case 'ladders':
      // ch5.ts 5.2 (its card left out).
      return [
        stage('zara', [], { at: '4' }),
        mini(() => new LaddersGame({ rungs: 99, objective: 'CLIMB THE LADDER, AVOID THE STONES', won: 'UP AND OVER!' }), { won: { supervillained: 4 }, rough: { supervillained: 2 } }),
      ];
    case 'tug-row':
      // ch7.ts 7.1 (the quay outside the sea wall; the walk, the card and the lines left out).
      return [
        call((ctx) => {
          ctx.setStage('city', { at: CITY_SPOTS.start71 });
          ctx.bleach = -0.6;
        }),
        mini(
          () =>
            new TugGame({
              objective: 'ROW THE YOUNG ALEXIOS ALONG THE WALLS',
              label: { touch: 'ROW! (TAP)', keys: 'ROW! (SPACE)' },
              lost: 'THE SHOUTS SEND THE BOAT BACK',
              friend: 'prince',
            }),
          { lost: { sentiment: 3 } },
        ),
      ];
    case 'bridge':
      // ch7.ts 7.7 (the breach; the oath, the cards and the tug left out).
      return [
        stage('breach', [
          { name: 'legate', who: 'bishop', at: '3', face: 'SE' },
          { name: 'conf', who: 'confusioneKnight', at: '4', face: 'SW' },
          { name: 'jack', who: 'jackKnight', at: { x: 9.5, y: 10.5 }, face: 'N' },
        ]),
        mini(() => new BridgeGame(), { won: { supervillained: 3 }, rough: { supervillained: 2 } }),
      ];
    case 'tug':
      // ch7.ts 7.7 (the breach; the oath, the cards and the flying bridge left out).
      return [
        stage('breach', [
          { name: 'legate', who: 'bishop', at: '3', face: 'SE' },
          { name: 'conf', who: 'confusioneKnight', at: '4', face: 'SW' },
          { name: 'jack', who: 'jackKnight', at: { x: 9.5, y: 10.5 }, face: 'N' },
        ]),
        mini(
          () =>
            new TugGame({
              objective: 'HOLD ALEAUME BACK BY THE FOOT',
              label: { touch: 'MASH TO HOLD HIM BACK!', keys: 'SPACE! HOLD HIM BACK!' },
              lost: 'HE WRIGGLES FREE',
              friend: 'confusioneKnight',
            }),
          { lost: { sentiment: 6 } },
        ),
      ];
  }
}

/** The game's sub-level: its level's id and title (the HUD shows them); its card is never shown. */
export function debugGameSub(key: DebugGameKey): SubLevelDef {
  const g = DEBUG_GAMES[key];
  return { id: g.id, title: g.title, happens: '', source: '', script: () => debugGameScript(key) };
}

/** Its level: the number, title, theme and music of the level it is copied from. */
export function debugGameChapter(key: DebugGameKey): ChapterDef {
  const g = DEBUG_GAMES[key];
  return {
    number: g.chapter,
    title: CHAPTER_TITLES[g.chapter - 1],
    intro: '',
    cast: '',
    theme: g.theme as ChapterDef['theme'],
    music: g.music as ChapterDef['music'],
    subLevels: [debugGameSub(key)],
    professor: { text: '' },
  };
}

/** The scene on a fresh campaign, with `hooks` (the Godot DEBUG menu's: back to it on finished and on menu). */
export function debugGameScene(game: Game, key: DebugGameKey, hooks: StoryHooks): StoryScene {
  const chapter = debugGameChapter(key);
  return new StoryScene(game, newCampaign(), chapter, chapter.subLevels[0], hooks);
}

/** The scene as the game's only scene (Game.start without the loop, which the harness holds stopped); its hooks do nothing. */
export function mountDebugGame(game: Game, key: DebugGameKey): StoryScene {
  const scene = debugGameScene(game, key, { onFinished: () => {}, onMenu: () => {} });
  game.scenes.replaceAll(scene);
  return scene;
}
