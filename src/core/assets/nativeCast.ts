/**
 * The native animation deliveries of the story cast (zips/<Name>_Native_120px_Animations*.zip and
 * Blind_Doge_Dandolo_Native_40px_Animations.zip; ASSETS.md, "The human cast").
 *
 * The humans are three times the dog's height, like the Professor: 120 x 120 cells, the feet at
 * (60, 108), 93 px standing against Zampanò's 31. The game plays five of each pack's eight clips:
 * idle, walk, run, talk (the cast's `bark` slot: the dialogue gesture, and a foe's wind-up) and
 * hurt; the seated, eating and drinking clips stay in the zips (a registered `sit` would sit a
 * crowd down after three idle seconds). Each is packed, frames trimmed, into one atlas with its
 * 40 x 40 dialogue face by scripts/pack_cast_atlas.py: public/sprites/cast/<key>.png + .json.
 *
 * The Doge stays a dog: his 40 x 40 sheets as delivered, in public/sprites/blind-doge/.
 */
import type { AnimDef, CharacterDef } from './manifest';

/** The holds each delivery authored (animations.json), in playback order. */
function timed(frameDurationsMs: readonly number[], loop = true): AnimDef {
  const durationMs = frameDurationsMs.reduce((sum, ms) => sum + ms, 0);
  return { frames: frameDurationsMs.length, fps: (frameDurationsMs.length * 1000) / durationMs, loop, frameDurationsMs };
}

/** The same five clips and holds in every human pack. */
const HUMAN_ANIMS = {
  idle: timed([1400, 140, 140, 140, 140, 140, 140, 120]),
  walk: timed([150, 100, 100, 150, 150, 100, 100, 150]),
  run: timed([80, 70, 80, 90, 80, 70, 80, 90]),
  bark: timed([120, 100, 100, 120, 100, 100, 160, 100], false),
  // The last frame is the neutral stance, reached at 280 ms: before the usual 300 ms hit reaction ends.
  hurt: timed([80, 100, 100, 140], false),
} as const;

/**
 * Each human's measured box (pixels from the feet, every delivered frame inside it: the pack's
 * `suggested_body`), and the 0.45-tile step of a man; the pack it came from.
 */
const HUMANS: Record<string, { box: { x: number; y: number; w: number; h: number }; pack: string }> = {
  bishop: { box: { x: -41, y: -100, w: 83, h: 104 }, pack: 'Bishop' },
  cook: { box: { x: -54, y: -101, w: 111, h: 108 }, pack: 'Camp_Cook' },
  // The bread seller of Constantinople is the city's face: the Greek of the crowd (7.9's family).
  greek: { box: { x: -49, y: -100, w: 99, h: 105 }, pack: 'Constantinople_Bread_Seller' },
  householdWoman: { box: { x: -43, y: -101, w: 85, h: 106 }, pack: 'Household_Woman' },
  envoy: { box: { x: -51, y: -101, w: 100, h: 106 }, pack: 'Sly_Envoy' },
  venetian: { box: { x: -54, y: -100, w: 104, h: 104 }, pack: 'Venetian_Cloth_Merchant' },
  sailmaker: { box: { x: -55, y: -99, w: 99, h: 104 }, pack: 'Venetian_Sailmaker' },
  knight: { box: { x: -48, y: -103, w: 99, h: 108 }, pack: 'Weary_Knight' },
  prince: { box: { x: -45, y: -106, w: 100, h: 109 }, pack: 'Young_Alexios_IV' },
  pilgrim: { box: { x: -52, y: -101, w: 94, h: 105 }, pack: 'Hopeful_Pilgrim' },
  clerk: { box: { x: -40, y: -96, w: 77, h: 103 }, pack: 'Nervous_Clerk' },
  fulk: { box: { x: -48, y: -96, w: 88, h: 99 }, pack: 'Fulk_of_Neuilly' },
};

/** The human cast's keys, in the order above. */
export const HUMAN_CAST_KEYS = Object.keys(HUMANS);

/** Where a human's delivery came from (zips/<pack>_Native_120px_...). */
export function humanPack(key: string): string | undefined {
  return HUMANS[key]?.pack;
}

export const HUMAN_CAST: Record<string, CharacterDef> = Object.fromEntries(
  Object.entries(HUMANS).map(([key, h]) => [
    key,
    {
      key,
      frameW: 120,
      frameH: 120,
      anchorX: 60,
      anchorY: 108,
      atlas: `sprites/cast/${key}.json`,
      anims: HUMAN_ANIMS,
      body: { box: h.box, radius: 0.45 },
    } satisfies CharacterDef,
  ]),
);

/** Blind Doge Dandolo: a hound at the dogs' scale, his eight-frame clips with their holds. */
export const DOGE_CHARACTER: CharacterDef = {
  key: 'doge',
  frameW: 40,
  frameH: 40,
  anchorX: 20,
  anchorY: 36,
  sheet: 'sprites/blind-doge/doge_idle.png',
  animSheets: {
    walk: 'sprites/blind-doge/doge_walk.png',
    run: 'sprites/blind-doge/doge_run.png',
    bark: 'sprites/blind-doge/doge_bark.png',
    hurt: 'sprites/blind-doge/doge_hurt.png',
  },
  anims: {
    idle: timed([100, 110, 120, 110, 100, 110, 120, 110]),
    walk: timed([90, 80, 90, 110, 90, 80, 90, 110]),
    run: timed([50, 60, 60, 50, 60, 50, 50, 50]),
    bark: timed([90, 70, 70, 80, 100, 80, 100, 150], false),
    hurt: timed([80, 100, 100, 140], false),
  },
};
