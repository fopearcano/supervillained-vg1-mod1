/**
 * The manifest's timing fixture (godot/src/core/assets/animation_timing.gd; godot/tests/unit/test_sprites.gd), computed
 * in the harness's page with src/core/assets/animationTiming.ts over the booted game's CHARACTERS:
 * - `animation_frames`: every distinct clip of CHARACTERS (the first character and anim that has it, in the table's
 *   order), its `animationDuration` and its `animationFrame` at the game's clock times (`times`: 1/60 s added up step
 *   by step, as a clock does, for 12 s, then each multiple of 1/60 computed as k / 60 up to 12 s) and at the clip's own
 *   edges (`edges`: each hold's end, and each frame's end without holds, over two turns of the clip, as seconds and
 *   one ulp either side), each with the clip's own loop (`frames`), looped (`looped`) and held (`held`). A result is a
 *   string of digits, one per time, `times` first, then `edges` (every clip has fewer than ten frames).
 */
import { animationDuration, animationFrame } from '../../../src/core/assets/animationTiming';
import { CHARACTERS, type AnimDef, type CharacterDef } from '../../../src/core/assets/manifest';
import { d, fixture, type Fixture } from './_lib';

const SRC = 'src/core/assets/animationTiming.ts';

/** The next double up or down (x finite, not 0). */
function ulp(x: number, dir: 1 | -1): number {
  const view = new DataView(new ArrayBuffer(8));
  view.setFloat64(0, x);
  const b = view.getBigUint64(0);
  view.setBigUint64(0, (x > 0) === (dir > 0) ? b + 1n : b - 1n);
  return view.getFloat64(0);
}

function digits(def: AnimDef, times: readonly number[], loop?: boolean): string {
  return times.map((t) => {
    const f = loop === undefined ? animationFrame(def, t) : animationFrame(def, t, loop);
    if (!Number.isInteger(f) || f < 0 || f > 9) throw new Error(`manifest dump: frame ${f} is not one digit`);
    return String(f);
  }).join('');
}

/** The ends of the clip's frames over two turns, in seconds, and an ulp either side. */
function edges(def: AnimDef): number[] {
  const ends: number[] = [];
  let ms = 0;
  for (let turn = 0; turn < 2; turn++) {
    for (let f = 0; f < def.frames; f++) {
      ms += def.frameDurationsMs ? def.frameDurationsMs[f]! : 1000 / def.fps;
      ends.push(ms / 1000);
    }
  }
  const out: number[] = [];
  for (const t of ends) out.push(ulp(t, -1), t, ulp(t, 1));
  return out;
}

export function dump(): Fixture[] {
  const times: number[] = [];
  let clock = 0;
  for (let k = 0; k <= 720; k++) {
    times.push(clock);
    clock += 1 / 60;
  }
  for (let k = 1; k <= 720; k++) times.push(k / 60);
  const seen = new Set<string>();
  const clips: unknown[] = [];
  for (const def of Object.values(CHARACTERS as Record<string, CharacterDef>)) {
    for (const [anim, clip] of Object.entries(def.anims) as Array<[string, AnimDef]>) {
      const id = JSON.stringify(clip);
      if (seen.has(id)) continue;
      seen.add(id);
      const own = edges(clip);
      const all = [...times, ...own];
      clips.push({
        key: def.key,
        anim,
        duration: d(animationDuration(clip)),
        edges: own.map(d),
        frames: digits(clip, all),
        looped: digits(clip, all, true),
        held: digits(clip, all, false),
      });
    }
  }
  return [fixture('manifest', 'animation_frames', SRC, { times: times.map(d), clips })];
}
