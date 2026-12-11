import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { animationDuration, animationFrame } from '../src/core/assets/animationTiming';
import { ARMOURED_SKINS, CHARACTERS, COMBAT_ANIMS, PLUNDER_KEYS, RUN_ICON, SHEET_DIRS, SPRITES, type AnimName, type CharacterDef, type SpriteDef } from '../src/core/assets/manifest';
import { HUMAN_CAST_KEYS } from '../src/core/assets/nativeCast';
import { decodePng, lowestRow, visibleCell } from './pngPixels';

/** Width and height from a PNG's IHDR. */
function pngSize(path: string): { w: number; h: number } {
  const b = readFileSync(join('public', path));
  expect(b.subarray(1, 4).toString('ascii')).toBe('PNG');
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
}

const defs = Object.values(CHARACTERS as Record<string, CharacterDef>);
const withSheet = defs.filter((d) => d.sheet);

describe('sprite sheets match the manifest layout', () => {
  it('uses a PNG sheet or packed atlas for every character', () => {
    expect(defs.filter((def) => !(def.sheet || def.atlas)).map((def) => def.key)).toEqual([]);
  });

  it('supplies eight nonempty, distinct views in every active support and combat frame', () => {
    const directions = SHEET_DIRS.length;
    for (const def of withSheet.filter((def) => def.sheet!.includes('/supporting-cast/'))) {
      const sheet = decodePng(def.sheet!);
      Object.entries(def.anims).forEach(([anim, clip], index) => {
        for (let frame = 0; frame < clip.frames; frame++) {
          expectDistinct(def, sheet, index * directions, frame, anim);
        }
      });
    }
    for (const key of ARMOURED_SKINS) {
      const def = CHARACTERS[key];
      for (const anim of COMBAT_ANIMS) {
        const sheet = decodePng(def.animSheets![anim]!);
        for (let frame = 0; frame < def.anims[anim]!.frames; frame++) {
          expectDistinct(def, sheet, 0, frame, anim);
        }
      }
    }
  });

  it('one row per (anim, direction), anims with a sheet of their own left out', () => {
    for (const d of withSheet) {
      const own = d.animSheets ?? {};
      const anims = (Object.keys(d.anims) as AnimName[]).filter((a) => !own[a]);
      const { w, h } = pngSize(d.sheet!);
      expect(h, d.key).toBe(anims.length * SHEET_DIRS.length * d.frameH);
      expect(w, d.key).toBeGreaterThanOrEqual(Math.max(...anims.map((a) => d.anims[a]!.frames)) * d.frameW);
      for (const [anim, path] of Object.entries(own)) {
        const s = pngSize(path!);
        expect(s.h, `${d.key} ${anim}`).toBe(SHEET_DIRS.length * d.frameH);
        expect(s.w, `${d.key} ${anim}`).toBe(d.anims[anim as AnimName]!.frames * d.frameW);
      }
    }
  });

  it('the 120 px men are packed atlases (scripts/pack_cast_atlas.py), every frame inside its image and its cell', () => {
    const packed = defs.filter((d) => d.atlas).map((d) => d.key).sort();
    expect(packed).toEqual([...HUMAN_CAST_KEYS].sort());
    expect(packed).toEqual(
      ['bishop', 'clerk', 'cook', 'envoy', 'fulk', 'greek', 'householdWoman', 'knight', 'pilgrim', 'prince', 'sailmaker', 'venetian'],
    );
    for (const d of defs.filter((c) => c.atlas)) {
      expect(d.sheet, d.key).toBeUndefined();
      expect(d.atlas, d.key).toBe(`sprites/cast/${d.key}.json`);
      expect([d.frameW, d.frameH, d.anchorX, d.anchorY], d.key).toEqual([120, 120, 60, 108]);
      const a = JSON.parse(readFileSync(join('public', d.atlas!), 'utf8')) as {
        key: string; image: string; cell: number[]; anchor: number[];
        clips: Record<string, number>; frames: Record<string, number[][][]>; portrait?: number[];
      };
      expect(a.key).toBe(d.key);
      expect(a.cell).toEqual([d.frameW, d.frameH]);
      expect(a.anchor).toEqual([d.anchorX, d.anchorY]);
      const img = pngSize(`sprites/cast/${a.image}`);
      expect(Math.max(img.w, img.h), d.key).toBeLessThanOrEqual(2048);
      // Every clip the game plays, eight directions, the manifest's frame count.
      expect(Object.keys(a.frames).sort(), d.key).toEqual((Object.keys(d.anims) as AnimName[]).sort());
      for (const [anim, rows] of Object.entries(a.frames)) {
        expect(rows.length, `${d.key} ${anim}`).toBe(SHEET_DIRS.length);
        expect(a.clips[anim], `${d.key} ${anim}`).toBe(d.anims[anim as AnimName]!.frames);
        for (const row of rows) {
          expect(row.length, `${d.key} ${anim}`).toBe(d.anims[anim as AnimName]!.frames);
          for (const [x, y, w, h, ox, oy] of row as Array<[number, number, number, number, number, number]>) {
            expect(w > 0 && h > 0 && x >= 0 && y >= 0, `${d.key} ${anim}`).toBe(true);
            expect(x + w <= img.w && y + h <= img.h, `${d.key} ${anim}: in the image`).toBe(true);
            expect(ox >= 0 && oy >= 0 && ox + w <= d.frameW && oy + h <= d.frameH, `${d.key} ${anim}: in the cell`).toBe(true);
          }
        }
      }
      const [px, py, pw, ph] = a.portrait!;
      expect([pw, ph], d.key).toEqual([40, 40]);
      expect(px! + pw! <= img.w && py! + ph! <= img.h, d.key).toBe(true);
    }
  });

  it('the plunder of 1204 (7.9): a world sprite and its close-up for each of the six objects', () => {
    for (const key of PLUNDER_KEYS) {
      const def = SPRITES[key];
      const size = pngSize(def.file!);
      expect(size.w % def.w, key).toBe(0);
      expect(size.h, key).toBe(def.h);
    }
    expect(PLUNDER_KEYS.filter((k) => k.endsWith('Detail'))).toHaveLength(6);
  });

  it('the RUN icon exists', () => {
    expect(pngSize(RUN_ICON)).toEqual({ w: 13, h: 11 });
  });
});

describe('authored Zampanò timing', () => {
  const { idle, sit, pee, poop } = CHARACTERS.zampano.anims;

  it('holds the first idle frames for their authored durations and loops both idles', () => {
    expect(animationFrame(idle!, 0.099)).toBe(0);
    expect(animationFrame(idle!, 0.100)).toBe(1);
    expect(animationFrame(idle!, 0.209)).toBe(1);
    expect(animationFrame(idle!, 0.210)).toBe(2);
    for (const clip of [idle!, sit!]) {
      expect(animationFrame(clip, animationDuration(clip) - 0.005)).toBe(7);
      expect(animationFrame(clip, animationDuration(clip) + 0.005)).toBe(0);
    }
  });

  it('holds the final standing transition on bathroom one-shots', () => {
    for (const clip of [pee!, poop!]) {
      const end = animationDuration(clip);
      expect(animationFrame(clip, end + 0.005)).toBe(7);
      expect(animationFrame(clip, end + 0.005, true)).toBe(0);
    }
  });

  it('uses the complete authored layout for the knight costume', () => {
    expect(CHARACTERS.zampanoKnight.anims).toMatchObject(CHARACTERS.zampano.anims);
    expect(CHARACTERS.zampanoKnight.anims.slash!.loop).toBe(false);
    expect(CHARACTERS.zampanoKnight.anims.guard!.loop).toBe(true);
    expect(CHARACTERS.zampanoKnight.anims.sit!.frames).toBe(8);
    // The old rag-cross sheet is retired: the crusader costume is the armour.
    expect(CHARACTERS.zampanoCross.sheet).toBe(CHARACTERS.zampanoKnight.sheet);
    expect(CHARACTERS.zampanoCross.anims).toEqual(CHARACTERS.zampanoKnight.anims);
  });
});

function expectDistinct(def: CharacterDef, sheet: ReturnType<typeof decodePng>, row: number, frame: number, anim: string): void {
  const views = SHEET_DIRS.map((dir, index) => {
    const cell = visibleCell(sheet, row + index, frame, def.frameW);
    expect(lowestRow(cell, def.frameW), `${def.key} ${anim} ${dir} frame ${frame}`).toBeGreaterThanOrEqual(0);
    return cell.toString('base64');
  });
  expect(new Set(views).size, `${def.key} ${anim} frame ${frame}`).toBe(SHEET_DIRS.length);
}

describe('the story HUD meter icons', () => {
  it('are drawn in code, apart from the delivered world props of the same things', () => {
    for (const key of ['hudTear', 'hudMask', 'hudHalo'] as const) expect((SPRITES[key] as SpriteDef).file, key).toBeUndefined();
    expect([SPRITES.hudTear.w, SPRITES.hudTear.h]).toEqual([SPRITES.tear.w, SPRITES.tear.h]);
    expect([SPRITES.hudMask.w, SPRITES.hudMask.h]).toEqual([SPRITES.mask.w, SPRITES.mask.h]);
    expect([SPRITES.hudHalo.w, SPRITES.hudHalo.h]).toEqual([SPRITES.halo.w, SPRITES.halo.h]);
  });
});
