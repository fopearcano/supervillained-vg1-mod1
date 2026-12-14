import type { Dir8 } from '../math/projection';
import { GOMONA_CHARACTER } from './gomonaCharacter';
import { MENOMALE_CHARACTER } from './menomaleCharacter';
import { PROFESSOR_CHARACTER } from './professorCharacter';
import { DOGE_CHARACTER, HUMAN_CAST } from './nativeCast';
import { EXIT_LANDMARK_FRAME, EXIT_LANDMARK_VARIANTS } from './environmentLandmarks';
import { BRIEF_STRIPS } from './briefArt';

/**
 * Sprite manifest: the single place that describes every sprite the game uses.
 *
 * Game logic only ever asks for textures by name (see `textureName`). Each entry here says
 * how big a frame is, where its anchor is, which animations/directions exist and — optionally —
 * which PNG to load instead of the code-generated placeholder. See ASSETS.md.
 *
 * Texture names:
 *   characters: `${key}_${anim}_${dir}_${frame}`   e.g. zampano_walk_NE_2
 *   sprites:    `${key}_${variant}`                e.g. tree_1
 */

export const ANIMS = ['idle', 'walk', 'run', 'sniff', 'pee', 'poop', 'eat', 'bark', 'fetch', 'hurt', 'sit', 'tired'] as const;
export const COMBAT_ANIMS = ['slash', 'guard'] as const;
export type AnimName = (typeof ANIMS)[number] | (typeof COMBAT_ANIMS)[number];

/** Row order of directions inside a sprite sheet. */
export const SHEET_DIRS: readonly Dir8[] = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

export interface AnimDef {
  frames: number;
  fps: number;
  loop: boolean;
  /** Optional authored frame holds, in playback order. */
  frameDurationsMs?: readonly number[];
}

function timedAnimation(frameDurationsMs: readonly number[], loop = true): AnimDef {
  const frames = frameDurationsMs.length;
  const durationMs = frameDurationsMs.reduce((sum, ms) => sum + ms, 0);
  return { frames, fps: frames * 1000 / durationMs, loop, frameDurationsMs };
}

export interface CharacterDef {
  key: string;
  frameW: number;
  frameH: number;
  /** Anchor in pixels from the frame's top-left: the ground contact point between the feet. */
  anchorX: number;
  anchorY: number;
  anims: Partial<Record<AnimName, AnimDef>>;
  /**
   * The delivered sprite sheet (path relative to /public); without one the art is procedural.
   * Layout: one row per (anim, dir) in the order of `anims` x SHEET_DIRS, one column per frame.
   * Anims in `animSheets` are skipped here; anims past the sheet's last row (an animation it
   * predates) show the idle frames.
   */
  sheet?: string;
  /** Anims delivered as sheets of their own (8 rows = SHEET_DIRS, one column per frame). */
  animSheets?: Partial<Record<AnimName, string>>;
  /**
   * Instead of sheets: one packed atlas (path of its .json, relative to /public; the PNG beside
   * it), its frames trimmed and placed by their offset in the frameW x frameH cell, with the
   * 40 x 40 dialogue face (`<key>_portrait`). scripts/pack_cast_atlas.py; the human cast.
   */
  atlas?: string;
  /**
   * A figure bigger than the 40 x 40 cast (the Professor): its cull box (pixels from the anchor),
   * which is also what it hides, and its collision radius (tiles); it stands on the big shadow and
   * fades like a tall prop while Zampanò is behind it. Without it, the cast's (no fade).
   */
  body?: { box: { x: number; y: number; w: number; h: number }; radius: number };
}

export interface SpriteDef {
  key: string;
  w: number;
  h: number;
  anchorX: number;
  anchorY: number;
  variants: number;
  /** Optional PNG strip (variants side by side, each w x h), path relative to /public. */
  file?: string;
}

/**
 * A sprite the art brief asks for (docs/art-brief/): its delivered strip once the importer lists
 * one (core/assets/briefArt.ts), else none, and it keeps its drawing in code.
 */
function brief<D extends SpriteDef>(def: D): D {
  const file = BRIEF_STRIPS[def.key];
  return file ? { ...def, file } : def;
}

/** The story cast (generated on demand; same 40x40 frame and anchor as Zampanò). */
export const CAST_KEYS = [
  'zampanoCross',
  'zampanoKnight',
  'sbrimbrulon',
  'sbrimbrulonKnight',
  'jack',
  'jackKnight',
  'watson',
  'watsonKnight',
  'santina',
  'santinaKnight',
  // Level 1.4's two bullies (their own delivery, with its own timing: gomonaAnimationTiming.ts).
  'gomona',
  'menomale',
  'confusione',
  'confusioneKnight',
  'doge',
  'king',
  'emir',
  'legate',
  'cellarer',
  'clerkA',
  'clerkB',
  'preacher',
  'stranger',
  'lady',
  'greek',
  'knight',
  'varangian',
  'marquis',
  'prince',
  'burgher',
  'crowdA',
  'crowdB',
  'crowdC',
  'bagnaskizMarshal',
  'bagnaskizEmperor',
  'bear',
  'leopard',
  'hound',
  // Dedicated portraits and actors from the character-list pixel-art delivery.
  'professor',
  'niketas',
  'fulk',
  'clerk',
  'abbot',
  'envoy',
  'bishop',
  'cook',
  'sailmaker',
  'householdWoman',
  'pilgrim',
  'venetian',
] as const;
export type CastKey = (typeof CAST_KEYS)[number];
export type CharacterKey = 'zampano' | 'bagnaskiz' | 'cat' | CastKey;

/** Skins with the complete action set needed by the player controller.
 * Campaign scripts still select Zampanò's costumes; the other dogs are ready for authored
 * playable sections without adding or changing any story progression here.
 */
export const PLAYABLE_CHARACTER_KEYS = [
  'zampano', 'zampanoCross', 'zampanoKnight',
  'sbrimbrulon', 'sbrimbrulonKnight',
  'bagnaskiz', 'bagnaskizEmperor',
] as const satisfies readonly CharacterKey[];
export type PlayableCharacterKey = (typeof PLAYABLE_CHARACTER_KEYS)[number];

/** Zampanò's costumes: plain, and the armour (`zampanoCross` is an alias of the knight's sheet). */
export type ZampanoCostume = 'zampano' | 'zampanoCross' | 'zampanoKnight';
/** Who the player controls: Zampanò, or (`?as=`, for authored sections and testing) another dog. */
export type PlayAs = 'zampano' | 'sbrimbrulon' | 'bagnaskiz';
export const PLAY_AS: readonly PlayAs[] = ['zampano', 'sbrimbrulon', 'bagnaskiz'];

/** The skins in armour: they carry the sword and the shield (story/walk/combat.ts). */
export const ARMOURED_SKINS: ReadonlySet<CharacterKey> = new Set(['zampanoKnight', 'sbrimbrulonKnight', 'bagnaskizEmperor']);

/**
 * The skin for a costume of Zampanò's when someone else is played: Sbrimbrulòn wears his own
 * armour in the dream, Bagnaskiz the Byzantine one (he is the emperors' face). Pure (tested).
 */
export function costumeFor(playAs: PlayAs, costume: PlayableCharacterKey): PlayableCharacterKey {
  if (playAs === 'zampano' || !(['zampano', 'zampanoCross', 'zampanoKnight'] as const).includes(costume as ZampanoCostume)) return costume;
  const armoured = costume === 'zampanoKnight';
  if (playAs === 'sbrimbrulon') return armoured ? 'sbrimbrulonKnight' : 'sbrimbrulon';
  return armoured ? 'bagnaskizEmperor' : 'bagnaskiz';
}

/**
 * The armour each of the cast wears in the dream (levels 2 to 7): their delivered armoured
 * sheets, with the same twelve actions as the plain ones. Zampanò's costume follows the campaign
 * (core/state/campaignSave.ts dreamSkin); Bagnaskiz is not here: his dream faces (the marshal, the
 * emperors) are chosen by the scripts. The rule: core/state/campaignSave.ts dreamCostume.
 */
export const DREAM_ARMOUR: Readonly<Partial<Record<CharacterKey, CastKey>>> = {
  jack: 'jackKnight',
  watson: 'watsonKnight',
  santina: 'santinaKnight',
  confusione: 'confusioneKnight',
  sbrimbrulon: 'sbrimbrulonKnight',
};

const tired = (path: string) => ({ tired: path });

const BATTLE_ANIMS = {
  slash: timedAnimation([38, 40, 56, 46, 40], false),
  guard: timedAnimation([160, 120, 160, 190]),
} satisfies Record<(typeof COMBAT_ANIMS)[number], AnimDef>;

const BATTLE_COSTUMES: Partial<Record<string, string>> = {
  zampanoCross: 'zampanoKnight',
  zampanoKnight: 'zampanoKnight',
  sbrimbrulonKnight: 'sbrimbrulonKnight',
  bagnaskizEmperor: 'bagnaskizEmperor',
};

/**
 * Smaller characters without a dedicated delivery. Their repainted eight-direction sheets use
 * the same frame and anchor as the older cast art; the ambient cat keeps its 28 px cell.
 */
const SUPPORTING_CAST = [
  'king', 'emir', 'legate', 'cellarer', 'clerkA', 'clerkB', 'preacher', 'stranger', 'lady',
  'burgher', 'crowdA', 'crowdB', 'crowdC', 'bear', 'leopard', 'hound',
] as const satisfies readonly CastKey[];

/** Replaced art is archived in art-archive/. The software drawings are emergency fallbacks. */
const DELIVERED: Partial<Record<string, Pick<CharacterDef, 'sheet' | 'animSheets'>>> = {
  zampano: { sheet: 'sprites/zampano.png', animSheets: tired('sprites/zampano-tired.png') },
  // The crusader costume is the armour: the old rag-cross sheet (sprite update 2) is archived.
  zampanoCross: { sheet: 'sprites/zampanoKnight.png', animSheets: tired('sprites/zampanoKnight-tired.png') },
  zampanoKnight: { sheet: 'sprites/zampanoKnight.png', animSheets: tired('sprites/zampanoKnight-tired.png') },
  // The Bagnaskiz 8-directions delivery, in full colour (the pixel cast's 32-colour copies lose
  // his yellow eyes); the Byzantine armour is the emperors' face (Alexios III and V).
  bagnaskiz: { sheet: 'sprites/bagnaskiz.png', animSheets: tired('sprites/bagnaskiz-tired.png') },
  bagnaskizMarshal: { sheet: 'sprites/pixel-cast/bagnaskizMarshal.png' },
  bagnaskizEmperor: { sheet: 'sprites/bagnaskizArmoured.png', animSheets: tired('sprites/bagnaskizArmoured-tired.png') },
  sbrimbrulon: { sheet: 'sprites/sbrimbrulon.png', animSheets: tired('sprites/sbrimbrulon-tired.png') },
  sbrimbrulonKnight: { sheet: 'sprites/sbrimbrulonKnight.png', animSheets: tired('sprites/sbrimbrulonKnight-tired.png') },
  // The Jack, Watson, Santina and Confusione animation deliveries: the twelve actions, plain and
  // in armour (helm, mail, red cross on the back). The pixel cast's sheets are archived.
  ...Object.fromEntries(
    ['jack', 'jackKnight', 'watson', 'watsonKnight', 'santina', 'santinaKnight', 'confusione', 'confusioneKnight'].map((key) => [
      key,
      { sheet: `sprites/${key}.png`, animSheets: tired(`sprites/${key}-tired.png`) },
    ]),
  ),
  varangian: { sheet: 'sprites/pixel-cast/varangian.png' },
  marquis: { sheet: 'sprites/pixel-cast/marquis.png' },
  // The rest of the pixel cast; the humans with native deliveries and the Doge are nativeCast.ts
  // (their pixel-cast sheets archived in art-archive/pixel-cast-replaced/).
  ...Object.fromEntries(['niketas', 'abbot'].map((key) => [key, { sheet: `sprites/pixel-cast/${key}.png` }])),
  ...Object.fromEntries(SUPPORTING_CAST.map((key) => [key, { sheet: `sprites/supporting-cast/${key}.png` }])),
};

/** RUN button icon (sprite update 1; without it the button draws chevrons in code). */
export const RUN_ICON = 'sprites/runIcon.png';

/** Complete current plain and knight animation layout, including the separate tired sheet. */
const ZAMPANO_ANIMS = {
  idle: timedAnimation([100, 110, 120, 110, 100, 110, 120, 110]),
  walk: timedAnimation([90, 80, 90, 110, 90, 80, 90, 110]),
  run: timedAnimation([50, 60, 60, 50, 60, 50, 50, 50]),
  sniff: { frames: 2, fps: 5, loop: true },
  pee: timedAnimation([120, 100, 130, 250, 360, 280, 140, 180], false),
  poop: timedAnimation([120, 130, 150, 220, 360, 220, 140, 180], false),
  eat: timedAnimation([110, 100, 100, 90, 180, 90, 90, 120]),
  bark: { frames: 2, fps: 10, loop: false },
  fetch: { frames: 4, fps: 13, loop: true },
  hurt: { frames: 2, fps: 10, loop: true },
  sit: timedAnimation([120, 120, 150, 120, 120, 120, 150, 120]),
  tired: { frames: 2, fps: 4, loop: true },
} satisfies Partial<Record<AnimName, AnimDef>>;

/**
 * The rest of the delivered dog cast, plain and armoured: Sbrimbrulòn, Bagnaskiz's emperor, Jack,
 * Watson, Santina and Confusione (a cat: his `bark` is a meow or a hiss, his `pee` a crouch).
 * Zampanò's twelve actions and holds, in the same atlas row order, except that fetch and hurt
 * play once (an actor plays them as actions and then goes back to what it was doing).
 */
const CAST_ANIMS = {
  ...ZAMPANO_ANIMS,
  fetch: { frames: 4, fps: 13, loop: false },
  hurt: { frames: 2, fps: 10, loop: false },
} satisfies Partial<Record<AnimName, AnimDef>>;

/** The cast with the twelve actions (CAST_ANIMS); the others have idle, walk, run, bark, hurt. */
const FULL_SET_KEYS: ReadonlySet<string> = new Set([
  'sbrimbrulon', 'sbrimbrulonKnight', 'bagnaskizEmperor',
  'jack', 'jackKnight', 'watson', 'watsonKnight', 'santina', 'santinaKnight', 'confusione', 'confusioneKnight',
]);

/** Story characters: idle / walk / run / bark, 40x40, anchored like Zampanò. */
function castDefs<K extends string>(keys: readonly K[]): Record<K, CharacterDef> {
  const out = {} as Record<K, CharacterDef>;
  for (const key of keys) {
    const costume = DELIVERED[key];
    const combat = BATTLE_COSTUMES[key];
    const anims = key === 'zampanoKnight' || key === 'zampanoCross' ? ZAMPANO_ANIMS : FULL_SET_KEYS.has(key) ? CAST_ANIMS : {
      idle: { frames: 2, fps: 3, loop: true },
      walk: { frames: 4, fps: 9, loop: true },
      run: { frames: 4, fps: 13, loop: true },
      bark: { frames: 2, fps: 8, loop: true },
      hurt: { frames: 2, fps: 10, loop: true },
    };
    out[key] = {
      key,
      frameW: 40,
      frameH: 40,
      anchorX: 20,
      anchorY: 36,
      ...costume,
      anims: combat ? { ...anims, ...BATTLE_ANIMS } : anims,
      animSheets: combat ? {
        ...costume?.animSheets,
        slash: `sprites/combat/${combat}-slash.png`,
        guard: `sprites/combat/${combat}-guard.png`,
      } : costume?.animSheets,
    };
  }
  return out;
}

export const CHARACTERS = {
  zampano: {
    key: 'zampano',
    frameW: 40,
    frameH: 40,
    anchorX: 20,
    anchorY: 36,
    ...DELIVERED.zampano,
    anims: ZAMPANO_ANIMS,
  },
  bagnaskiz: {
    key: 'bagnaskiz',
    frameW: 40,
    frameH: 40,
    anchorX: 20,
    anchorY: 36,
    ...DELIVERED.bagnaskiz,
    anims: {
      ...CAST_ANIMS,
      // The Green Zone bully remains stunned for longer than this two-frame clip.
      hurt: { ...CAST_ANIMS.hurt, loop: true },
    },
  },
  cat: {
    key: 'cat',
    frameW: 28,
    frameH: 28,
    anchorX: 14,
    anchorY: 25,
    sheet: 'sprites/supporting-cast/cat.png',
    anims: {
      idle: { frames: 2, fps: 3, loop: true },
      walk: { frames: 4, fps: 9, loop: true },
      run: { frames: 4, fps: 14, loop: true },
    },
  },
  ...castDefs(CAST_KEYS),
  // Their deliveries carry their own holds (the timing modules), so they replace castDefs' entry.
  gomona: GOMONA_CHARACTER,
  menomale: MENOMALE_CHARACTER,
  // His delivery: a man three times the dog's height, 120 x 120 frames (professorCharacter.ts).
  professor: PROFESSOR_CHARACTER,
  // The native deliveries: twelve humans at the Professor's scale (packed atlases) and the Doge.
  ...HUMAN_CAST,
  doge: DOGE_CHARACTER,
} satisfies Record<string, CharacterDef> as Record<CharacterKey, CharacterDef>;

export const SPRITES = {
  // Props (level palette)
  tree: { key: 'tree', w: 40, h: 60, anchorX: 20, anchorY: 56, variants: 3 },
  forestTree: { key: 'forestTree', w: 36, h: 56, anchorX: 18, anchorY: 52, variants: 2 },
  bush: { key: 'bush', w: 26, h: 18, anchorX: 13, anchorY: 14, variants: 2 },
  pole: { key: 'pole', w: 12, h: 52, anchorX: 6, anchorY: 50, variants: 1 },
  fountain: { key: 'fountain', w: 18, h: 26, anchorX: 9, anchorY: 22, variants: 1 },
  exitFlag: { key: 'exitFlag', w: 26, h: 40, anchorX: 6, anchorY: 38, variants: 1 },
  // Items
  treat: { key: 'treat', w: 13, h: 8, anchorX: 6, anchorY: 7, variants: 1, file: 'sprites/world-props/treat.png' },
  ball: { key: 'ball', w: 9, h: 9, anchorX: 4, anchorY: 8, variants: 1, file: 'sprites/world-props/ball.png' },
  poop: { key: 'poop', w: 10, h: 9, anchorX: 5, anchorY: 8, variants: 1, file: 'sprites/world-props/poop.png' },
  coin: { key: 'coin', w: 7, h: 7, anchorX: 3, anchorY: 3, variants: 1, file: 'sprites/world-props/coin.png' },
  // Shadows
  shadow: { key: 'shadow', w: 20, h: 7, anchorX: 10, anchorY: 3, variants: 1 },
  shadowSmall: { key: 'shadowSmall', w: 10, h: 4, anchorX: 5, anchorY: 2, variants: 1 },
  shadowBig: { key: 'shadowBig', w: 24, h: 8, anchorX: 12, anchorY: 4, variants: 1 },
  // FX / popups
  rainbow: { key: 'rainbow', w: 26, h: 14, anchorX: 13, anchorY: 13, variants: 1 },
  thought: { key: 'thought', w: 13, h: 14, anchorX: 6, anchorY: 13, variants: 1 },
  wave: { key: 'wave', w: 16, h: 16, anchorX: 8, anchorY: 8, variants: 8 },
  sparkle: { key: 'sparkle', w: 5, h: 5, anchorX: 2, anchorY: 2, variants: 1 },
  tri: { key: 'tri', w: 7, h: 6, anchorX: 3, anchorY: 3, variants: 1 },
  cross: { key: 'cross', w: 5, h: 5, anchorX: 2, anchorY: 2, variants: 1 },
  ring: { key: 'ring', w: 6, h: 6, anchorX: 3, anchorY: 3, variants: 1 },
  pixel: { key: 'pixel', w: 2, h: 2, anchorX: 1, anchorY: 1, variants: 1 },
  // HUD
  star: { key: 'star', w: 11, h: 11, anchorX: 0, anchorY: 0, variants: 3 },
  dogFace: { key: 'dogFace', w: 17, h: 14, anchorX: 0, anchorY: 0, variants: 1 },
  peeIcon: { key: 'peeIcon', w: 9, h: 11, anchorX: 4, anchorY: 5, variants: 1 },
  barkIcon: { key: 'barkIcon', w: 13, h: 11, anchorX: 6, anchorY: 5, variants: 1 },
  drop: { key: 'drop', w: 5, h: 7, anchorX: 2, anchorY: 3, variants: 2 },
  // Story props (zone palette)
  column: { key: 'column', w: 16, h: 52, anchorX: 8, anchorY: 48, variants: 1 },
  desk: { key: 'desk', w: 40, h: 30, anchorX: 20, anchorY: 22, variants: 1 },
  shelf: { key: 'shelf', w: 32, h: 48, anchorX: 16, anchorY: 42, variants: 1 },
  house: { key: 'house', w: 40, h: 58, anchorX: 20, anchorY: 48, variants: 2 },
  tent: { key: 'tent', w: 40, h: 40, anchorX: 20, anchorY: 34, variants: 2 },
  galley: { key: 'galley', w: 72, h: 60, anchorX: 36, anchorY: 44, variants: 2 },
  rock: { key: 'rock', w: 24, h: 18, anchorX: 12, anchorY: 14, variants: 1 },
  statue: { key: 'statue', w: 20, h: 50, anchorX: 10, anchorY: 46, variants: 1 },
  crate: { key: 'crate', w: 20, h: 20, anchorX: 10, anchorY: 16, variants: 1 },
  palm: { key: 'palm', w: 36, h: 56, anchorX: 18, anchorY: 52, variants: 1 },
  altar: { key: 'altar', w: 28, h: 26, anchorX: 14, anchorY: 20, variants: 1 },
  stall: { key: 'stall', w: 36, h: 40, anchorX: 18, anchorY: 32, variants: 1 },
  throne: { key: 'throne', w: 28, h: 40, anchorX: 14, anchorY: 34, variants: 1 },
  vine: { key: 'vine', w: 26, h: 24, anchorX: 13, anchorY: 20, variants: 1 },
  gate: { key: 'gate', w: 64, h: 66, anchorX: 32, anchorY: 58, variants: 1 },
  /** A garden gate in a hedge (the neighborhood). */
  wicket: { key: 'wicket', w: 30, h: 24, anchorX: 15, anchorY: 20, variants: 1 },
  /** Scene-specific, non-solid walk-through thresholds (two pieces, two orientations per style). */
  exitLandmark: { key: 'exitLandmark', ...EXIT_LANDMARK_FRAME, variants: EXIT_LANDMARK_VARIANTS },
  bones: { key: 'bones', w: 22, h: 10, anchorX: 11, anchorY: 6, variants: 1 },
  table: { key: 'table', w: 40, h: 24, anchorX: 20, anchorY: 16, variants: 1 },
  wallBlock: { key: 'wallBlock', w: 32, h: 40, anchorX: 16, anchorY: 32, variants: 2 },
  // Story specials (palette-independent)
  fortune: { key: 'fortune', w: 26, h: 66, anchorX: 13, anchorY: 63, variants: 2, file: 'sprites/world-props/fortune.png' },
  falcon: { key: 'falcon', w: 18, h: 12, anchorX: 9, anchorY: 6, variants: 2, file: 'sprites/world-props/falcon.png' },
  stag: { key: 'stag', w: 48, h: 46, anchorX: 24, anchorY: 42, variants: 1, file: 'sprites/world-props/stag.png' },
  shard: { key: 'shard', w: 9, h: 13, anchorX: 4, anchorY: 12, variants: 1, file: 'sprites/world-props/shard.png' },
  relic: { key: 'relic', w: 12, h: 12, anchorX: 6, anchorY: 11, variants: 1, file: 'sprites/world-props/relic.png' },
  /** The water bowl on the common lawn (1.3, 8.3). */
  bowl: { key: 'bowl', w: 14, h: 8, anchorX: 7, anchorY: 6, variants: 1, file: 'sprites/world-props/bowl.png' },
  banner: { key: 'banner', w: 12, h: 26, anchorX: 2, anchorY: 25, variants: 2, file: 'sprites/world-props/banner.png' },
  flame: { key: 'flame', w: 16, h: 22, anchorX: 8, anchorY: 20, variants: 3, file: 'sprites/world-props/flame.png' },
  /** The Professor's face (dialogue box and aside cards): cut from his delivered front idle frame. */
  professorFace: { key: 'professorFace', w: 40, h: 40, anchorX: 0, anchorY: 0, variants: 1, file: 'sprites/professor/professorFace.png' },
  bee: { key: 'bee', w: 5, h: 4, anchorX: 2, anchorY: 2, variants: 1, file: 'sprites/world-props/bee.png' },
  tear: { key: 'tear', w: 5, h: 7, anchorX: 2, anchorY: 3, variants: 1, file: 'sprites/world-props/tear.png' },
  mask: { key: 'mask', w: 9, h: 7, anchorX: 4, anchorY: 3, variants: 1, file: 'sprites/world-props/mask.png' },
  halo: { key: 'halo', w: 9, h: 7, anchorX: 4, anchorY: 3, variants: 1, file: 'sprites/world-props/halo.png' },
  /**
   * The story HUD's meter icons, drawn in code (the `tear`, `mask` and `halo` cases of
   * placeholders/storyArt.ts): bright, in their bars' colours, over any ground. The three keys above
   * are the delivered world props, a quieter ink: `tear` is the walk's pickup and the Book's; `mask`
   * and `halo` are delivered and loaded but shown nowhere now.
   */
  hudTear: { key: 'hudTear', w: 5, h: 7, anchorX: 2, anchorY: 3, variants: 1 },
  hudMask: { key: 'hudMask', w: 9, h: 7, anchorX: 4, anchorY: 3, variants: 1 },
  hudHalo: { key: 'hudHalo', w: 9, h: 7, anchorX: 4, anchorY: 3, variants: 1 },
  // Things to pick up or tend in the story walks (code-drawn): the arms of 2.3, the horses of 4.2,
  // the lamp of 7.5 and 7.9. His purple dog bed under the desk (1.5, 8.2) is the owner's art.
  dogBed: { key: 'dogBed', w: 40, h: 24, anchorX: 20, anchorY: 16, variants: 1, file: 'sprites/dogBed.png' },
  sword: { key: 'sword', w: 20, h: 12, anchorX: 10, anchorY: 10, variants: 1, file: 'sprites/world-props/sword.png' },
  shieldItem: { key: 'shieldItem', w: 14, h: 17, anchorX: 7, anchorY: 16, variants: 1, file: 'sprites/world-props/shield.png' },
  belt: { key: 'belt', w: 16, h: 9, anchorX: 8, anchorY: 7, variants: 1, file: 'sprites/world-props/belt.png' },
  lamp: { key: 'lamp', w: 14, h: 13, anchorX: 7, anchorY: 11, variants: 1, file: 'sprites/world-props/lamp.png' },
  horse: { key: 'horse', w: 40, h: 34, anchorX: 20, anchorY: 31, variants: 3, file: 'sprites/world-props/transport-horses.png' },
  /** The war horses of 7.3, ridden (entities/steed.ts): five housings, with a stand and four canter frames each. */
  steed: { key: 'steed', w: 48, h: 40, anchorX: 24, anchorY: 38, variants: 25, file: 'sprites/world-props/war-horses.png' },
  // The errands' things to gather (content/campaign/chapters/errand.ts): bread and water on the
  // road, ship's biscuit and rope at sea, cloth crosses and crossbow bolts at Zara, firewood in the
  // winter camp (the city's are relics and lamps; Venice's are coins).
  loaf: { key: 'loaf', w: 13, h: 8, anchorX: 6, anchorY: 7, variants: 1, file: 'sprites/world-props/loaf.png' },
  waterskin: { key: 'waterskin', w: 11, h: 11, anchorX: 5, anchorY: 10, variants: 1, file: 'sprites/world-props/waterskin.png' },
  biscuit: { key: 'biscuit', w: 10, h: 7, anchorX: 5, anchorY: 6, variants: 1, file: 'sprites/world-props/biscuit.png' },
  biscuitSack: { key: 'biscuitSack', w: 13, h: 11, anchorX: 6, anchorY: 10, variants: 1, file: 'sprites/world-props/biscuit-sack.png' },
  rope: { key: 'rope', w: 14, h: 8, anchorX: 7, anchorY: 6, variants: 1, file: 'sprites/world-props/rope.png' },
  clothCross: { key: 'clothCross', w: 11, h: 11, anchorX: 5, anchorY: 9, variants: 1, file: 'sprites/world-props/cloth-cross.png' },
  bolt: { key: 'bolt', w: 14, h: 6, anchorX: 7, anchorY: 4, variants: 1, file: 'sprites/world-props/bolt.png' },
  firewood: { key: 'firewood', w: 16, h: 9, anchorX: 8, anchorY: 7, variants: 1, file: 'sprites/world-props/firewood.png' },
  /** A looter's sack (7.9): over a runner's head, lying in the street, heaped at a post. */
  sack: { key: 'sack', w: 12, h: 12, anchorX: 6, anchorY: 11, variants: 1, file: 'sprites/world-props/looters-sack.png' },
  // The knight's kit (systems/campaign/kit.ts): twelve pieces of harness, one hidden on each dream
  // errand's stage and found by the nose (story/walk/forage.ts); drawn in code (placeholders/storyArt.ts)
  // until the art brief delivers a piece (`brief`: level 3's surcoat and lance are asked).
  kitPennon: brief({ key: 'kitPennon', w: 15, h: 10, anchorX: 7, anchorY: 8, variants: 1 }),
  kitSpurs: brief({ key: 'kitSpurs', w: 15, h: 9, anchorX: 7, anchorY: 8, variants: 1 }),
  kitSurcoat: brief({ key: 'kitSurcoat', w: 14, h: 11, anchorX: 7, anchorY: 9, variants: 1 }),
  kitLance: brief({ key: 'kitLance', w: 20, h: 8, anchorX: 9, anchorY: 6, variants: 1 }),
  kitSaddle: brief({ key: 'kitSaddle', w: 17, h: 12, anchorX: 8, anchorY: 10, variants: 1 }),
  kitCoif: brief({ key: 'kitCoif', w: 13, h: 12, anchorX: 6, anchorY: 10, variants: 1 }),
  kitMittens: brief({ key: 'kitMittens', w: 15, h: 9, anchorX: 7, anchorY: 8, variants: 1 }),
  kitBridle: brief({ key: 'kitBridle', w: 15, h: 11, anchorX: 7, anchorY: 9, variants: 1 }),
  kitWhetstone: brief({ key: 'kitWhetstone', w: 13, h: 7, anchorX: 6, anchorY: 5, variants: 1 }),
  kitSeal: brief({ key: 'kitSeal', w: 12, h: 13, anchorX: 6, anchorY: 11, variants: 1 }),
  kitHorseshoe: brief({ key: 'kitHorseshoe', w: 12, h: 11, anchorX: 6, anchorY: 9, variants: 1 }),
  kitHorn: brief({ key: 'kitHorn', w: 16, h: 10, anchorX: 8, anchorY: 8, variants: 1 }),
  // The plunder of Constantinople (Constantinople_1204_Objects.zip, as delivered in
  // public/sprites/plunder/): in the world, four small treasures to gather in 7.9's ashes and two
  // big ones at the common pile; their detail drawings shown close up (ui/story/showcase.ts).
  enamel: { key: 'enamel', w: 12, h: 12, anchorX: 6, anchorY: 11, variants: 1, file: 'sprites/plunder/world/archangel_michael_enamel.png' },
  diskos: { key: 'diskos', w: 12, h: 12, anchorX: 6, anchorY: 11, variants: 1, file: 'sprites/plunder/world/halberstadt_diskos.png' },
  staurotheke: { key: 'staurotheke', w: 12, h: 12, anchorX: 6, anchorY: 11, variants: 1, file: 'sprites/plunder/world/limburg_staurotheke.png' },
  samite: { key: 'samite', w: 12, h: 12, anchorX: 6, anchorY: 11, variants: 1, file: 'sprites/plunder/world/samite_silk.png' },
  tetrarchs: { key: 'tetrarchs', w: 44, h: 36, anchorX: 22, anchorY: 32, variants: 1, file: 'sprites/plunder/world/four_tetrarchs.png' },
  bronzeHorses: { key: 'bronzeHorses', w: 64, h: 48, anchorX: 32, anchorY: 44, variants: 1, file: 'sprites/plunder/world/hippodrome_horses.png' },
  enamelDetail: { key: 'enamelDetail', w: 96, h: 96, anchorX: 48, anchorY: 48, variants: 1, file: 'sprites/plunder/detail/archangel_michael_enamel.png' },
  diskosDetail: { key: 'diskosDetail', w: 96, h: 96, anchorX: 48, anchorY: 48, variants: 1, file: 'sprites/plunder/detail/halberstadt_diskos.png' },
  staurothekeDetail: { key: 'staurothekeDetail', w: 96, h: 96, anchorX: 48, anchorY: 48, variants: 1, file: 'sprites/plunder/detail/limburg_staurotheke.png' },
  samiteDetail: { key: 'samiteDetail', w: 96, h: 96, anchorX: 48, anchorY: 48, variants: 1, file: 'sprites/plunder/detail/samite_silk.png' },
  tetrarchsDetail: { key: 'tetrarchsDetail', w: 128, h: 96, anchorX: 64, anchorY: 48, variants: 1, file: 'sprites/plunder/detail/four_tetrarchs.png' },
  bronzeHorsesDetail: { key: 'bronzeHorsesDetail', w: 128, h: 96, anchorX: 64, anchorY: 48, variants: 1, file: 'sprites/plunder/detail/hippodrome_horses.png' },
  // Worn on his head (entities/headGear.ts), anchored at their middle so they can spin: the child's
  // sand bucket of 1.1 (upside down, its handle hanging) and the far-too-big great helm of 2.1.
  sandBucket: { key: 'sandBucket', w: 20, h: 17, anchorX: 10, anchorY: 8, variants: 1, file: 'sprites/world-props/sand-bucket.png' },
  bigHelm: { key: 'bigHelm', w: 26, h: 20, anchorX: 13, anchorY: 10, variants: 1, file: 'sprites/world-props/great-helm.png' },
  // The One-Dog Band's drawings the art brief asks for (ui/story/band/): the pulley's hoist on the
  // pier (its four turns), the note over a thing not yet played (its two bobs), the Wonders Book's
  // close-up of the pulley. Each is drawn in code (bandWorldArt.ts, bandArt.ts) until its strip is
  // delivered; only then is it loaded (BAND_STRIP_KEYS). The anchors are where the scene sets them
  // (src/story/bandThing.ts: WORLD_ANCHOR 0.7, 0.97 for the pulley; 0.5, 1 for the note).
  bandPulley: brief({ key: 'bandPulley', w: 24, h: 36, anchorX: 17, anchorY: 35, variants: 4 }),
  bandNote: brief({ key: 'bandNote', w: 10, h: 11, anchorX: 5, anchorY: 11, variants: 2 }),
  bookPulley: brief({ key: 'bookPulley', w: 34, h: 36, anchorX: 0, anchorY: 0, variants: 4 }),
} satisfies Record<string, SpriteDef>;

/**
 * Where a dog's eyes are in each direction, in px from its frame's anchor (the feet), and how much
 * lower they go while it sniffs: measured on the delivered sheets (tests/headFit.test.ts checks
 * them against the pixels). The bucket and the great helm sit on them (entities/headGear.ts).
 */
export interface HeadFit {
  eyes: Readonly<Record<Dir8, readonly [number, number]>>;
  sniff: Readonly<Partial<Record<Dir8, number>>>;
}

/** Zampanò in armour: the conical helmet's tip is 11 px over the eyes, the head near the middle. */
const KNIGHT_HEAD: HeadFit = {
  eyes: { N: [0, -18], NE: [4, -18], E: [3, -17], SE: [3, -19], S: [0, -18], SW: [-1, -18], W: [-3, -17], NW: [-3, -19] },
  sniff: { NE: 3, E: 7, SE: 4, SW: 6, W: 7, NW: 2 },
};

/** Per skin; the others (other dogs played with `?as=`) use the knight's, close enough. */
const HEAD_FITS: Partial<Record<CharacterKey, HeadFit>> = {
  // The plain Maltese: a big fluffy head, its top 10 px over the eyes; lower and pushed forward
  // in the three-quarter views (looking down: the eyes lower still under the fringe).
  zampano: {
    eyes: { N: [0, -21], NE: [5, -19], E: [5, -20], SE: [7, -13], S: [0, -21], SW: [-9, -13], W: [-5, -19], NW: [-6, -18] },
    sniff: { N: 2, NE: 4, E: 5, S: 4, W: 5, SE: 1 },
  },
  zampanoKnight: KNIGHT_HEAD,
  zampanoCross: KNIGHT_HEAD,
};

export function headFit(key: CharacterKey): HeadFit {
  return HEAD_FITS[key] ?? KNIGHT_HEAD;
}

/**
 * How each piece of head gear sits: `rest` is the px from his eyes to the sprite's anchor while it
 * is pushed up (its rim just over his eyes, so he can see); it slides STORY.HEAD_GEAR.DROP px lower
 * at the visor's MAX, the rim down over his eyes and the top still over his head (and the tip of
 * his own helmet): tests/headGear.test.ts checks both on the delivered sheets.
 */
export const GEAR_FIT = {
  sandBucket: { rest: -10 },
  bigHelm: { rest: -10 },
} as const satisfies Partial<Record<SpriteKey, { rest: number }>>;

export type SpriteKey = keyof typeof SPRITES;

/** The plunder of 1204 (Constantinople_1204_Objects.zip): each in the world and close up. */
export const PLUNDER_KEYS = [
  'enamel', 'diskos', 'staurotheke', 'samite', 'tetrarchs', 'bronzeHorses',
  'enamelDetail', 'diskosDetail', 'staurothekeDetail', 'samiteDetail', 'tetrarchsDetail', 'bronzeHorsesDetail',
] as const satisfies readonly SpriteKey[];

/**
 * The story's items (drawn in code; a delivered strip for some, the Professor's face). The Green
 * Zone test edition does not load their strips (`BootArt.storyStrips`) and does not ship them.
 */
export const STORY_ITEM_KEYS = [
  'fortune', 'falcon', 'stag', 'shard', 'relic', 'bowl', 'banner', 'flame', 'professorFace',
  'bee', 'tear', 'mask', 'halo', 'dogBed', 'sword', 'shieldItem', 'belt', 'lamp', 'horse', 'steed',
  'loaf', 'waterskin', 'biscuit', 'biscuitSack', 'rope', 'clothCross', 'bolt', 'firewood', 'sack',
  'sandBucket', 'bigHelm',
  'kitPennon', 'kitSpurs', 'kitSurcoat', 'kitLance', 'kitSaddle', 'kitCoif',
  'kitMittens', 'kitBridle', 'kitWhetstone', 'kitSeal', 'kitHorseshoe', 'kitHorn',
  ...PLUNDER_KEYS,
] as const satisfies readonly SpriteKey[];

/**
 * The band's strips (SPRITES, `brief`): loaded at boot when delivered, never drawn there (their
 * drawings in code are the band's own, made on first use); the story's, so the Green Zone test edition
 * does not load them (`BootArt.storyStrips`).
 */
export const BAND_STRIP_KEYS = ['bandPulley', 'bandNote', 'bookPulley'] as const satisfies readonly SpriteKey[];

export function textureName(key: string, anim: AnimName, dir: Dir8, frame: number): string {
  return `${key}_${anim}_${dir}_${frame}`;
}

export function spriteName(key: SpriteKey, variant = 0): string {
  return `${key}_${variant}`;
}

/** Ground tile texture names (generated per level palette). */
export const TILE_VARIANTS = {
  grass: 4,
  tallGrass: 3,
  water: 2,
  forest: 3,
  /** Path: 16 edge masks x 2 variants → `path_${mask}_${v}`. */
  path: 2,
  dirt: 4,
} as const;
