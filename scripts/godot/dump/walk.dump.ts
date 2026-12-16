/**
 * The stage walk's fixtures (godot/src/automation/stage_walk_scene.gd and walk.gd; godot/tests/unit/test_stage_walk.gd),
 * computed in the harness's Chromium with the TS twin of the port's walk scene (scripts/godot/stage_walk.ts: the World
 * as story/engine/stage.ts or greenZoneScene.ts builds it, Zampano driven as the walks drive him, the touch controls)
 * on the booted game: its textures, its Input, its loop (the page's art bank "new", its 200 x 430 view, flat).
 *
 * - `walk_<key>` (greenzone, venice, city): the walk mounted as the game's only scene (`mountStageWalk`), then
 *   WALK_STEPS steps of the walk runner's input (WALK_INPUT, from the top: the joystick of the game's Input held with its
 *   base where the resting joystick shows, ghostJoystickAt(view, left hand), and its knob at (x, y) times
 *   INPUT.JOYSTICK_RADIUS from it; let go at (0, 0)), each step `game.loop.stepNow(1)`: one logic step (Input.update
 *   reads the joystick, the scene walks him) and one frame (World.render, the controls). The binary `walk_<key>.bin`
 *   holds per step what is continuous (compared within 1e-6: README, section 6): his gx, gy, the camera's x, y, his
 *   energy's fraction, the Input's move x, y. The JSON per step what is discrete (compared exactly): his facing,
 *   running (0/1), state, the Input's moveAnalog and stickRun (0/1), and the view's origin (the world root's position,
 *   negated: whole pixels). Also Zampano's start and how many entities the World holds after the walk (the apron's
 *   decoration is added as the view first reaches it), and `controls`: the touch controls as the walk set them once
 *   mounted (its constructor's configure and setActionMode, resize's layout, enter's setEnabled), before the first
 *   step: TouchControls' private state [peeVisible, runAllowed, storyExtras, knight (0/1), mode, modeIndex,
 *   modeCount, root visible (0/1)], the action button's caption, the Input's four buttons the controls own (pee, bark,
 *   run, switch: [action, x, y, r, enabled (0/1)]), its joystick and gesture zones (x, y, w, h each) and whether the
 *   joystick and the gestures are on (0/1).
 */
import { INPUT } from '../../../src/config';
import { environmentArtBank } from '../../../src/core/assets/environment';
import type { Input } from '../../../src/core/input/input';
import { ghostJoystickAt } from '../../../src/ui/touch/touchLayout';
import { mountStageWalk, WALK_INPUT, type StageWalkScene } from '../stage_walk';
import { binary, d, fixture, type Fixture } from './_lib';

const AREA = 'walk';
const SRC = 'scripts/godot/stage_walk.ts (src/core/stage/world.ts, src/entities/zampano.ts, src/core/input/input.ts)';
const STAGES = ['greenzone', 'venice', 'city'];
const WALK_STEPS = 600;
const FIELDS = ['gx', 'gy', 'cameraX', 'cameraY', 'energy', 'moveX', 'moveY'];

interface Sv {
  game: import('../../../src/core/app/game').Game;
}

/** WALK_INPUT's segment for step k (the script repeats). */
function segmentAt(k: number): readonly [number, number, number] {
  const total = WALK_INPUT.reduce((a, s) => a + s[2], 0);
  let at = k % total;
  for (const s of WALK_INPUT) {
    if (at < s[2]) return s;
    at -= s[2];
  }
  return WALK_INPUT[0]!;
}

/** TouchControls' private members the walk sets (read at run time: the dump only reads them). */
interface ControlsPrivate {
  peeVisible: boolean;
  runAllowed: boolean;
  storyExtras: boolean;
  knight: boolean;
  mode: string;
  modeIndex: number;
  modeCount: number;
  barkBtn: { caption: { content: { text: string }[] } };
}

/** The touch controls as the walk set them (see the header: `controls`). */
function controlsState(scene: StageWalkScene, input: Input): unknown {
  const c = scene.controls as unknown as ControlsPrivate;
  const flag = (b: boolean): number => (b ? 1 : 0);
  const zone = (z: { x: number; y: number; w: number; h: number }) => [d(z.x), d(z.y), d(z.w), d(z.h)];
  return {
    state: [flag(c.peeVisible), flag(c.runAllowed), flag(c.storyExtras), flag(c.knight), c.mode, d(c.modeIndex),
      d(c.modeCount), flag(scene.controls.root.visible)],
    caption: c.barkBtn.caption.content.map((s) => s.text).join(''),
    buttons: ['pee', 'bark', 'run', 'switch'].map((id) => {
      const b = input.buttons.get(id);
      return b ? [b.action, d(b.x), d(b.y), d(b.r), flag(b.enabled)] : null;
    }),
    zones: [...zone(input.joystickZone), ...zone(input.gestureZone)],
    enabled: [flag(input.joystickEnabled), flag(input.gesturesEnabled)],
  };
}

export function dump(): Fixture[] {
  const bank = environmentArtBank();
  if (bank !== 'new') throw new Error(`walk dump: the page's art bank is ${bank}, not "new"`);
  const game = (window as unknown as { __sv: Sv }).__sv.game;
  if (game.width !== 200 || game.height !== 430) throw new Error(`walk dump: the view is ${game.width}x${game.height}`);
  if (game.worldLook !== 'flat') throw new Error(`walk dump: the WORLD look is ${game.worldLook}`);
  const input = game.input;
  const out: Fixture[] = [];
  for (const key of STAGES) {
    const scene = mountStageWalk(game, key);
    const w = scene.world;
    const p = w.player;
    const start = [d(p.gx), d(p.gy), p.facing];
    const controls = controlsState(scene, input);
    const values: number[] = [];
    const steps: unknown[] = [];
    for (let k = 0; k < WALK_STEPS; k++) {
      const [x, y] = segmentAt(k);
      const j = input.joystick;
      if (x === 0 && y === 0) j.active = false;
      else {
        const at = ghostJoystickAt(game.width, game.height, input.leftHanded);
        j.active = true;
        j.baseX = at.x;
        j.baseY = at.y;
        j.knobX = at.x + x * INPUT.JOYSTICK_RADIUS;
        j.knobY = at.y + y * INPUT.JOYSTICK_RADIUS;
      }
      game.loop.stepNow(1);
      values.push(p.gx, p.gy, w.camera.x, w.camera.y, p.energy.fraction, input.move.x, input.move.y);
      steps.push([p.facing, p.running ? 1 : 0, p.state, input.moveAnalog ? 1 : 0, input.stickRun ? 1 : 0,
        d(-w.root.position.x), d(-w.root.position.y)]);
    }
    input.joystick.active = false;
    out.push(fixture(AREA, `walk_${key}`, SRC, { entities: w.entities.length, start, controls, steps }));
    out.push(binary(AREA, `walk_${key}_trace`, SRC, { fields: FIELDS, steps: WALK_STEPS }, values));
  }
  // The page as it was: an empty stage (the walk leaves the stack; the scripts after this one open their own page).
  game.scenes.all.length && game.scenes.remove(game.scenes.top!);
  return out;
}
