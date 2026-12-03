/**
 * The Professor, Alex Bearder: his delivered eight-direction animations (Barbero_8_Directions_3x.zip
 * at the repo root, with its README; the sheets renamed professor_*.png in public/sprites/professor/).
 * A man three times the dog's height: 120 x 120 frames, the feet at (60, 108); his talk is the
 * cast's `bark` slot (the dialogue gesture), with no bark sound. ASSETS.md, DECISIONS.md.
 */
import type { CharacterDef } from './manifest';

export const PROFESSOR_CHARACTER: CharacterDef = {
  key: 'professor',
  frameW: 120,
  frameH: 120,
  anchorX: 60,
  anchorY: 108,
  sheet: 'sprites/professor/professor_idle.png',
  animSheets: {
    walk: 'sprites/professor/professor_walk.png',
    run: 'sprites/professor/professor_run.png',
    bark: 'sprites/professor/professor_talk.png',
    hurt: 'sprites/professor/professor_hurt.png',
  },
  anims: {
    // Eyes open 1600 ms, a 120 ms blink.
    idle: { frames: 2, fps: 2000 / 1720, loop: true, frameDurationsMs: [1600, 120] },
    walk: { frames: 4, fps: 9, loop: true },
    run: { frames: 4, fps: 13, loop: true },
    bark: { frames: 2, fps: 8, loop: true },
    hurt: { frames: 2, fps: 10, loop: true },
  },
  // Every delivered frame lies inside x -33..33, y -97..0 of the feet; a man's step, not a dog's.
  body: { box: { x: -34, y: -98, w: 68, h: 102 }, radius: 0.45 },
};
