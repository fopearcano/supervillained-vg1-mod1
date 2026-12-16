/**
 * DEBUG > STORY UI's timeline (godot/src/automation/story_ui_scene.gd; godot/tests/unit/test_story_ui_scene.gd),
 * computed in the harness's Chromium on the booted game (its textures, its Input, its art bank) with the module the
 * Godot scene ports, scripts/godot/story_ui.ts: its scene (`storyUiScene`, on a fresh campaign, with hooks recording
 * what fires) made, resized to the view and entered by hand (never pushed: the page's title stays where it is), then
 * stepped as the game's loop steps it (the inputs of STORY_UI_INPUTS applied after their step, as ts_shots.mjs gives
 * them: a tap `pushTap(x, y)` (the `sideways` spot sideways), a key a keydown and a keyup of its code dispatched on the
 * window; then `game.input.update(1/60)`, `scene.update(1/60)`, `scene.render(1, 1/60)`), to STORY_UI_FINISHED and
 * TAIL steps more. Math.random is the harness's stream seeded with SEED just before the scene is made (ts_shots.mjs:
 * seed 1, the mount the first thing to draw), and counted.
 *
 * - `run_upright` (the view 200 x 430, a phone held upright) and `run_sideways` (430 x 200): { view, seed, inputs,
 *   moments, finished, bank (the art bank the stage is drawn in), steps, draws, discrete, continuous, problems, checks,
 *   fired, finishedAt }:
 *   - `draws`: the draws so far after the mount (step 0) and after each step;
 *   - `discrete`: the record after the mount and after each step, kept only when it changed: [[step, row]],
 *     row = [the running step's kind (a ResumeStep's: "ResumeStep/<inner kind>"), the queue's length, finished,
 *     the dialogue [visible, speaker's name, its full line, typing, the choice buttons [[label, locked]]], the card
 *     layer [visible, what it shows (big) or null, TAP visible], the notices [[words, visible]], the HUD's objective
 *     shown, the meters [sentiment, supervillained, grace, standing], the carried labels in the world, the head gear
 *     [[kind, worn, mode]], the visor's style, the showcase visible, the player [anim, facing], the actors [[name,
 *     anim, dir]], the hooks fired so far, the stage's map key ('' for none), the player's skin (his animator's key),
 *     the card shown [small, color, dim, above] or null, the HUD's objective text, the carried labels' texts, the
 *     showcase [caption, its picture's width, height] while visible, the actors' characters (their animators' keys)];
 *   - `continuous` (bits): the same way, [[step, row]], row = [the dialogue's `shown`, the visor, the fog, the
 *     showcase's alpha, the camera's x, y, the player's gx, gy, each actor's gx, gy, each notice's alpha];
 *   - `problems`: at each moment of STORY_UI_MOMENTS, what ts_shots.mjs's check says is wrong with it (null: nothing);
 *   - `checks`: the same check of every moment (and of an unknown one, CHECKED's last) after the mount and after each
 *     step, whichever moment the scene is at (its every message: wrong step, line still typing, the card without its
 *     TAP, the notices, the showcase fading, the visor on its way...), kept only when it changed: [[step, row]], row =
 *     one problem (or null) per name of CHECKED;
 *   - `fired`: the hooks [name, step]; `finishedAt`: the first step after which the runner is finished.
 */
import type { Game } from '../../../src/core/app/game';
import { ensureCharacters } from '../../../src/core/assets/build';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { CharacterKey } from '../../../src/core/assets/manifest';
import { CarriedLabel } from '../../../src/entities/carriedLabel';
import { HeadGear } from '../../../src/entities/headGear';
import type { Step } from '../../../src/story/engine/step';
import type { StoryHooks, StoryScene } from '../../../src/story/engine/storyScene';
import { STORY_UI_FINISHED, STORY_UI_INPUTS, STORY_UI_MOMENTS, storyUiScene, type StoryUiMoment } from '../story_ui';
import { d, dBits, enc, fixture, seeded, type Fixture } from './_lib';

const AREA = 'story_ui_scene';
const SRC = 'scripts/godot/story_ui.ts (DEBUG > STORY UI), src/story/engine/storyScene.ts';
const DT = 1 / 60;
/** The seed of the harness's stream at the mount (ts_shots.mjs: seed 1). */
const SEED = 1;
/** The names `checks` asks the moment check about: every moment, then one it does not know. */
const CHECKED: readonly string[] = [...Object.keys(STORY_UI_MOMENTS), 'none'];
/** Steps after STORY_UI_FINISHED. */
const TAIL = 5;
/** The views: the shots' logical views upright (400 x 860 at scale 2) and sideways (860 x 400). */
const VIEWS: readonly { name: string; w: number; h: number; sideways: boolean }[] = [
  { name: 'upright', w: 200, h: 430, sideways: false },
  { name: 'sideways', w: 430, h: 200, sideways: true },
];

interface Sv {
  game: Game;
}

function sv(): Sv {
  return (window as unknown as { __sv: Sv }).__sv;
}

/** Runs `fn` with Math.random seeded (`seeded`) and counted: `draws()` is the number of draws so far. */
function counted<T>(seed: number, fn: (draws: () => number) => T): T {
  return seeded(seed, () => {
    const inner = Math.random;
    let n = 0;
    Math.random = () => {
      n++;
      return inner();
    };
    try {
      return fn(() => n);
    } finally {
      Math.random = inner;
    }
  });
}

function textOf(t: unknown): string {
  return (t as { content: { text: string }[] }).content.map((s) => s.text).join('');
}

type Cur = (Step & { inner?: Step; speaker?: string; text?: string; views?: { label: string; locked?: string }[] }) | null;

/** The scene's private members the dump reads (read at run time: it only reads them). */
interface ScenePrivate {
  runner: { queue: Step[]; current: Cur; finished: boolean };
  notices: { items: readonly { words: string; text: { visible: boolean; alpha: number } }[] };
}

interface BoxPrivate {
  root: { visible: boolean };
  full: string;
  shown: number;
  speakerText: unknown;
  typing: boolean;
  choiceList: { buttons: { text: unknown; locked: boolean }[] };
}

/**
 * ts_shots.mjs's storyUiMomentProblem (scripts/godot/ts_shots.mjs), on the scene: what is wrong with the state the
 * moment must show, or null.
 */
function momentProblem(s: StoryScene, m: StoryUiMoment): string | null {
  const priv = s as unknown as ScenePrivate;
  const d0 = s.dialogue as unknown as BoxPrivate & { visible: boolean };
  let cur = priv.runner.current;
  while (cur && cur.constructor.name === 'ResumeStep') cur = cur.inner as Cur;
  const kind = cur?.constructor.name ?? null;
  const shown = (): string => (d0.visible ? `${d0.typing ? 'typing ' : ''}${JSON.stringify(d0.full)}` : 'nothing');
  /** A line said by `speaker`, fully typed (the step's own text). */
  const line = (speaker: string): string | null => {
    if (kind !== 'SayStep' || cur!.speaker !== speaker) return `the step is ${kind} (${cur?.speaker ?? '-'}), not ${speaker}'s line`;
    if (!d0.visible || d0.typing || d0.full !== cur!.text) return `the dialogue shows ${shown()}, not the whole line`;
    return null;
  };
  const SENTIMENT_LEFT = 10;
  switch (m) {
    case 'line':
      return line('watson');
    case 'line-old-word':
      return line('confusione');
    case 'prof':
      return line('professor');
    case 'choice': {
      if (kind !== 'AskStep') return `the step is ${kind}, not the choice`;
      const v = cur!.views!;
      if (d0.choiceList.buttons.length !== 3 || v.length !== 3) return `${d0.choiceList.buttons.length} options shown`;
      if (!v[0]!.label.endsWith('(-10 SENTIMENT)') || v[0]!.locked) return `the first option is ${JSON.stringify(v[0])}`;
      if (v[1]!.locked) return `the second option is locked (${v[1]!.locked})`;
      if (v[2]!.locked !== 'HE NEVER LOOKED AT THE SHIPS' || !d0.choiceList.buttons[2]!.locked) return `the third option is ${JSON.stringify(v[2])}`;
      return null;
    }
    case 'choice-picked': {
      const p = line('zampano');
      if (p) return p;
      if (d0.full !== 'WE TOOK THE CROSS TO GO TO JERUSALEM.') return `Zampano says ${JSON.stringify(d0.full)}`;
      if (s.state.meters.sentiment !== SENTIMENT_LEFT) return `Sentiment is ${s.state.meters.sentiment}, not ${SENTIMENT_LEFT}`;
      return null;
    }
    case 'card': {
      const cards = s.cards as unknown as { visible: boolean; shown: { big: string } | null; tap: { visible: boolean } };
      if (kind !== 'CardStep' || !cards.visible || cards.shown?.big !== 'JERUSALEM') return `the step is ${kind}, the card ${JSON.stringify(cards.shown)}`;
      return cards.tap.visible ? null : 'the card shows no TAP';
    }
    case 'notice': {
      const ns = priv.notices.items;
      const words = ns.map((n) => n.words);
      if (JSON.stringify(words) !== JSON.stringify(['+3 SUPERVILLAINED', '-2 STANDING'])) return `the notices are ${JSON.stringify(words)}`;
      if (!ns.every((n) => n.text.visible && n.text.alpha === 1)) return 'a notice is not showing in full';
      if (!(s.hud as unknown as { objectiveShown: boolean }).objectiveShown) return 'no objective in the HUD';
      if (!s.world!.entities.some((e) => e.constructor.name === 'CarriedLabel')) return 'no carried label';
      return null;
    }
    case 'showcase':
      return s.showcase.visible && s.showcase.alpha === 1 ? null : `the showcase is ${s.showcase.visible ? `at alpha ${s.showcase.alpha}` : 'hidden'}`;
    case 'visor': {
      const gear = s.world!.entities.find((e) => e.constructor.name === 'HeadGear') as HeadGear | undefined;
      if (!gear?.worn || gear.kind !== 'bucket') return 'no bucket on his head';
      return s.visor === 0.86 && s.visorStyle === 'bucket' ? null : `the visor is at ${s.visor} (${s.visorStyle})`;
    }
    case 'fog':
      return s.fog === 0.82 ? null : `the fog is at ${s.fog}`;
  }
  return `no moment ${m}`;
}

function run(view: (typeof VIEWS)[number]): Fixture {
  const game = sv().game;
  const speedWas = game.settings.textSpeed;
  game.settings.textSpeed = 'normal';
  game.input.clearPending();
  game.input.consumeTaps();
  game.input.consumePresses();
  return counted(SEED, (draws) => {
    let at = 0;
    const fired: unknown[][] = [];
    const hooks: StoryHooks = { onFinished: () => fired.push(['finished', at]), onMenu: () => fired.push(['menu', at]) };
    const scene = storyUiScene(game, hooks);
    scene.resize(view.w, view.h);
    const priv = scene as unknown as ScenePrivate;
    const box = scene.dialogue as unknown as BoxPrivate;
    const drawn: number[] = [];
    const discrete: unknown[] = [];
    const continuous: unknown[] = [];
    let lastD = '';
    let lastC = '';
    const checks: unknown[] = [];
    let lastK = '';
    const check = (): void => {
      const row = CHECKED.map((m) => momentProblem(scene, m as StoryUiMoment));
      const kText = JSON.stringify(row);
      if (kText !== lastK) {
        checks.push([at, row]);
        lastK = kText;
      }
    };
    const record = (): void => {
      const cur = priv.runner.current;
      const kind = cur ? (cur.constructor.name === 'ResumeStep' ? `ResumeStep/${cur.inner!.constructor.name}` : cur.constructor.name) : null;
      const cards = scene.cards as unknown as {
        root: { visible: boolean };
        shown: { big: string; small: string; color: string; dim: number; above: string } | null;
        tap: { visible: boolean };
      };
      const show = scene.showcase as unknown as { caption: unknown; picture: { texture: { width: number; height: number } } };
      const w = scene.world;
      const pl = w ? w.player : null;
      const m = scene.state.meters;
      drawn.push(draws());
      const row = [
        kind,
        priv.runner.queue.length,
        priv.runner.finished,
        [box.root.visible, textOf(box.speakerText), box.full, box.typing, box.choiceList.buttons.map((b) => [textOf(b.text), b.locked])],
        [cards.root.visible, cards.shown ? cards.shown.big : null, cards.tap.visible],
        priv.notices.items.map((n) => [n.words, n.text.visible]),
        (scene.hud as unknown as { objectiveShown: boolean }).objectiveShown,
        [d(m.sentiment), d(m.supervillained), d(m.grace), d(m.standing)],
        w ? w.entities.filter((e) => e instanceof CarriedLabel).length : null,
        w ? w.entities.filter((e) => e instanceof HeadGear).map((g) => [(g as HeadGear).kind, (g as HeadGear).worn, (g as unknown as { mode: string }).mode]) : null,
        scene.visorStyle,
        scene.showcase.visible,
        pl ? [pl.animator.anim, pl.facing] : null,
        [...scene.actors.values()].map((a) => [a.label, a.animator?.anim ?? null, a.animator?.dir ?? null]),
        fired.length,
        scene.mapKey ?? '',
        pl ? pl.animator.key : null,
        cards.shown ? [cards.shown.small, cards.shown.color, d(cards.shown.dim), cards.shown.above] : null,
        textOf((scene.hud as unknown as { objective: unknown }).objective),
        w ? w.entities.filter((e) => e instanceof CarriedLabel).map((e) => textOf((e as unknown as { caption: unknown }).caption)) : null,
        scene.showcase.visible ? [textOf(show.caption), show.picture.texture.width, show.picture.texture.height] : null,
        [...scene.actors.values()].map((a) => a.animator?.key ?? null),
      ];
      const dText = JSON.stringify(row);
      if (dText !== lastD) {
        discrete.push([at, row]);
        lastD = dText;
      }
      const c = [box.shown, scene.visor, scene.fog, scene.showcase.alpha, ...(w ? [w.camera.x, w.camera.y] : []),
        ...(pl ? [pl.gx, pl.gy] : []), ...[...scene.actors.values()].flatMap((a) => [a.gx, a.gy]),
        ...priv.notices.items.map((n) => n.text.alpha)].map(dBits);
      const cText = JSON.stringify(c);
      if (cText !== lastC) {
        continuous.push([at, c]);
        lastC = cText;
      }
    };
    scene.enter();
    record();
    check();
    const problems: unknown[] = [];
    let finishedAt: number | null = null;
    const steps = STORY_UI_FINISHED + TAIL;
    for (at = 1; at <= steps; at++) {
      game.input.update(DT);
      scene.update(DT);
      scene.render(1, DT);
      record();
      check();
      if (finishedAt === null && priv.runner.finished) finishedAt = at;
      for (const [moment, step] of Object.entries(STORY_UI_MOMENTS)) {
        if (step === at) problems.push([moment, momentProblem(scene, moment as StoryUiMoment)]);
      }
      for (const input of STORY_UI_INPUTS) {
        if (input.step !== at) continue;
        if ('key' in input) {
          window.dispatchEvent(new KeyboardEvent('keydown', { code: input.key, key: input.key }));
          window.dispatchEvent(new KeyboardEvent('keyup', { code: input.key, key: input.key }));
        } else {
          const [x, y] = view.sideways ? input.sideways : input.tap;
          game.input.pushTap(x, y);
        }
      }
    }
    const out = {
      view: [view.w, view.h],
      seed: SEED,
      inputs: enc(STORY_UI_INPUTS),
      moments: enc(STORY_UI_MOMENTS),
      finished: STORY_UI_FINISHED,
      bank: environmentArtBank(),
      steps,
      draws: drawn,
      discrete,
      continuous,
      problems,
      checks,
      fired,
      finishedAt,
    };
    scene.exit();
    game.settings.textSpeed = speedWas;
    game.input.clearPending();
    game.input.consumeTaps();
    game.input.consumePresses();
    return fixture(AREA, `run_${view.name}`, SRC, out);
  });
}

export async function dump(): Promise<Fixture[]> {
  // Every figure and portrait the scene shows, made first (Godot makes them at once).
  await ensureCharacters(['zampano', 'watson', 'confusione', 'professor', 'bagnaskizMarshal'] as CharacterKey[]);
  return VIEWS.map(run);
}
