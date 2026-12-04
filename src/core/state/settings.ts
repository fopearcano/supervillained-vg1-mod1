/** Persistent player settings and records (localStorage, guarded). */
import { AUDIO, DIFFICULTIES, LIVES, type Difficulty } from '../../config';
import { clampLives } from '../../systems/greenZone/lives';
import { storage } from './storage';

export type TextSpeed = 'slow' | 'normal' | 'fast' | 'instant';

export const TEXT_SPEEDS: readonly TextSpeed[] = ['slow', 'normal', 'fast', 'instant'];

/** The MUSIC and SOUNDS levels OPTIONS and the walk's pause menu step through (0 is OFF). */
export const LEVEL_STEPS: readonly number[] = [0, 0.25, 0.5, 0.7, 1];

/**
 * The next MUSIC / SOUNDS level: the next step up, and after the loudest, OFF. A level between
 * steps (hand-edited storage) goes to the step just above it. Pure (tested).
 */
export function nextLevel(level: number): number {
  const i = LEVEL_STEPS.findIndex((v) => v > level + 0.01);
  return LEVEL_STEPS[i < 0 ? 0 : i]!;
}

/** A saved level, or `fallback` when it is missing or not a number; kept within 0..1. */
function validLevel(v: unknown, fallback: number): number {
  return typeof v === 'number' && Number.isFinite(v) ? Math.max(0, Math.min(1, v)) : fallback;
}

/**
 * OPTIONS > WORLD, a trial: the stages drawn flat (as always), or curved like a dome centred on
 * the middle of the screen, gently (CURVED) or strongly (GLOBE). Only the drawing changes
 * (core/stage/worldCurve.ts); the game plays the same.
 */
export type WorldLook = 'flat' | 'curved' | 'globe';

export const WORLD_LOOKS: readonly WorldLook[] = ['flat', 'curved', 'globe'];

/** The next WORLD look (after GLOBE, FLAT). Pure (tested). */
export function nextWorldLook(look: WorldLook): WorldLook {
  return WORLD_LOOKS[(WORLD_LOOKS.indexOf(look) + 1) % WORLD_LOOKS.length]!;
}

/**
 * The WORLD look of this visit: `?world=flat|curved|globe` in the page's query (not saved), or
 * the saved one. Pure (tested).
 */
export function worldLookFor(saved: WorldLook, search: string): WorldLook {
  const v = new URLSearchParams(search).get('world');
  return WORLD_LOOKS.includes(v as WorldLook) ? (v as WorldLook) : saved;
}

/** The next DIFFICULTY in the OPTIONS row (after CRUSADER, SQUIRE). Pure (tested). */
export function nextDifficulty(d: Difficulty): Difficulty {
  return DIFFICULTIES[(DIFFICULTIES.indexOf(d) + 1) % DIFFICULTIES.length]!;
}

/**
 * The DIFFICULTY of this visit: `?difficulty=squire|knight|crusader` in the page's query (not
 * saved; the playtest's --difficulty), or the saved one. Pure (tested).
 */
export function difficultyFor(saved: Difficulty, search: string): Difficulty {
  const v = new URLSearchParams(search).get('difficulty');
  return DIFFICULTIES.includes(v as Difficulty) ? (v as Difficulty) : saved;
}

/** The next story text speed (after INSTANT, SLOW). Pure (tested). */
export function nextTextSpeed(speed: TextSpeed): TextSpeed {
  return TEXT_SPEEDS[(TEXT_SPEEDS.indexOf(speed) + 1) % TEXT_SPEEDS.length]!;
}

/** What a gesture does (CONTROLS): the action button, BARK, the SWORD, the SHIELD, the mode switcher, RUN on/off. */
export type GestureBinding = 'off' | 'action' | 'bark' | 'sword' | 'shield' | 'switch' | 'run';

export const GESTURE_BINDINGS: readonly GestureBinding[] = ['off', 'action', 'bark', 'sword', 'shield', 'switch', 'run'];

/** The next gesture binding in the CONTROLS list. Pure (tested). */
export function nextBinding(b: GestureBinding): GestureBinding {
  return GESTURE_BINDINGS[(GESTURE_BINDINGS.indexOf(b) + 1) % GESTURE_BINDINGS.length]!;
}

/**
 * The bindings that do something in the Green Zone walk, where he has no SWORD, no SHIELD and no
 * switcher (the walk's action button barks): CONTROLS of the walk alone (the test edition).
 */
export const WALK_GESTURE_BINDINGS: readonly GestureBinding[] = ['off', 'action', 'bark', 'run'];

/** What a binding does in the walk: itself, or nothing (OFF) for the knight's and the switcher's. Pure (tested). */
export function walkBinding(b: GestureBinding): GestureBinding {
  return WALK_GESTURE_BINDINGS.includes(b) ? b : 'off';
}

/** The next binding in the walk's CONTROLS list, after what `b` does there. Pure (tested). */
export function nextWalkBinding(b: GestureBinding): GestureBinding {
  const list = WALK_GESTURE_BINDINGS;
  return list[(list.indexOf(walkBinding(b)) + 1) % list.length]!;
}

/**
 * How he runs (CONTROLS > RUN): 'stick', push the joystick to its rim (INPUT.STICK_RUN_AT; no RUN
 * button on screen); 'hold', hold the RUN button; 'toggle', tap RUN to switch running on and off.
 * Shift and K run in every mode.
 */
export type RunMode = 'stick' | 'hold' | 'toggle';

/** The RUN modes in the order the CONTROLS row cycles them: PUSH STICK, HOLD, TAP ON/OFF. */
export const RUN_MODES: readonly RunMode[] = ['stick', 'hold', 'toggle'];

/** The next RUN mode in the CONTROLS row (after TAP ON/OFF, PUSH STICK). Pure (tested). */
export function nextRunMode(m: RunMode): RunMode {
  return RUN_MODES[(RUN_MODES.indexOf(m) + 1) % RUN_MODES.length]!;
}

export interface ControlSettings {
  /** Right-hand gestures over the buttons. */
  swipeUp: GestureBinding;
  swipeDown: GestureBinding;
  doubleTap: GestureBinding;
  /** How he runs: a full push of the joystick, the RUN button held, or RUN tapped on and off. */
  run: RunMode;
  /** The small switcher next to the action button (changes what the action button does). */
  switcher: boolean;
  /** Which hand the buttons are for: right (joystick on the left) or left (mirrored). */
  hand: 'right' | 'left';
}

export const DEFAULT_CONTROLS: ControlSettings = {
  swipeUp: 'sword',
  swipeDown: 'shield',
  doubleTap: 'bark',
  run: 'stick',
  switcher: true,
  hand: 'right',
};

/** Fills gaps and drops unknown values (old saves, hand-edited storage). Pure (tested). */
export function validControls(raw: unknown): ControlSettings {
  const c = (raw && typeof raw === 'object' ? raw : {}) as Partial<Record<keyof ControlSettings, unknown>>;
  const binding = (v: unknown, d: GestureBinding): GestureBinding => (GESTURE_BINDINGS.includes(v as GestureBinding) ? (v as GestureBinding) : d);
  return {
    swipeUp: binding(c.swipeUp, DEFAULT_CONTROLS.swipeUp),
    swipeDown: binding(c.swipeDown, DEFAULT_CONTROLS.swipeDown),
    doubleTap: binding(c.doubleTap, DEFAULT_CONTROLS.doubleTap),
    run: RUN_MODES.includes(c.run as RunMode) ? (c.run as RunMode) : DEFAULT_CONTROLS.run,
    switcher: typeof c.switcher === 'boolean' ? c.switcher : DEFAULT_CONTROLS.switcher,
    hand: c.hand === 'left' ? 'left' : 'right',
  };
}

export interface Settings {
  /** SOUND: OFF silences everything; MUSIC and SOUNDS keep their levels for when it is back on. */
  muted: boolean;
  /** The music's level, 0 (OFF) to 1. */
  music: number;
  /** The sound effects' level, 0 (OFF) to 1. */
  sounds: number;
  /** Story dialogue typewriter speed. */
  textSpeed: TextSpeed;
  /**
   * OPTIONS > DIFFICULTY (the story's fights, sight cones and action mini-games; config/difficulty.ts):
   * KNIGHT unless chosen. Read when a fight, walk or mini-game starts.
   */
  difficulty: Difficulty;
  /** Lives for the Green Zone walk (the title's counter): more lives, less speed. */
  lives: number;
  /** Buttons and gestures (OPTIONS > CONTROLS). */
  controls: ControlSettings;
  /**
   * OPTIONS > ART, a temporary testing option: the new (vibrant v2) environment art instead of
   * the current Color Ink banks (core/assets/environment.ts). Off unless chosen. Read at boot; the
   * OPTIONS row (Flow.toggleArt) saves it and loads the other bank at once.
   */
  newArt: boolean;
  /** OPTIONS > WORLD, a trial: FLAT unless chosen. A running stage reads it at every frame. */
  world: WorldLook;
  /**
   * OPTIONS > LANDSCAPE: on a touch screen held sideways (a phone with auto-rotate on), the game
   * lays out sideways: wide view, HUD and controls at the sides. OFF keeps it portrait (on Android
   * the app stays upright). On by default; desktop browsers stay portrait either way.
   */
  landscape: boolean;
  /**
   * RUN's default moved from HOLD to PUSH STICK (owner request). A save without this field was made
   * while HOLD was the default, so its HOLD is switched to PUSH STICK once (loadSettings); from then
   * on (this is true, saved with the rest) HOLD is the player's own choice and stays.
   */
  runDefaultV2: boolean;
}

export function loadSettings(): Settings {
  const raw = storage.get<unknown>('settings', {});
  const s = (raw && typeof raw === 'object' ? raw : {}) as Partial<Settings> & { volume?: unknown };
  // Older saves had one VOLUME for everything: both levels start from it, so the player hears
  // what he heard before (the next save drops `volume`).
  const before = validLevel(s.volume, AUDIO.DEFAULT_VOLUME);
  // A save from before PUSH STICK was RUN's default has HOLD because HOLD was the default: it gets
  // the new default once (TAP ON/OFF was chosen, and stays). The next save marks it done.
  const controls = validControls(s.controls);
  if (s.runDefaultV2 !== true && controls.run === 'hold') controls.run = DEFAULT_CONTROLS.run;
  return {
    muted: typeof s.muted === 'boolean' ? s.muted : false,
    music: validLevel(s.music, before),
    sounds: validLevel(s.sounds, before),
    textSpeed: TEXT_SPEEDS.includes(s.textSpeed as TextSpeed) ? (s.textSpeed as TextSpeed) : 'normal',
    difficulty: DIFFICULTIES.includes(s.difficulty as Difficulty) ? (s.difficulty as Difficulty) : 'knight',
    lives: clampLives(typeof s.lives === 'number' ? s.lives : LIVES.START),
    controls,
    // Only `true` counts (an old save's `art: 'new'`, from the removed art versions, does not).
    newArt: s.newArt === true,
    world: WORLD_LOOKS.includes(s.world as WorldLook) ? (s.world as WorldLook) : 'flat',
    landscape: typeof s.landscape === 'boolean' ? s.landscape : true,
    runDefaultV2: true,
  };
}

export function saveSettings(s: Settings): void {
  storage.set('settings', s);
}
