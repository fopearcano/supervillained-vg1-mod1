import { existsSync, readFileSync } from 'node:fs';
import { Texture } from 'pixi.js';
import { describe, expect, it } from 'vitest';
import { textures } from '../src/core/assets';
import { BRIEF_STRIPS } from '../src/core/assets/briefArt';
import { BAND_STRIP_KEYS, SPRITES, STORY_ITEM_KEYS, spriteName, type SpriteDef } from '../src/core/assets/manifest';
import { EDITION_FILES } from '../src/greenZoneEdition';
import { BAND_ART, deliveredPulley } from '../src/ui/story/band/bandArt';
import { deliveredWorldArt, worldArt } from '../src/ui/story/band/bandWorldArt';
import { decodePng } from './pngPixels';

/**
 * The sprite strips the art brief delivers (E5, E6 of the level 3 design): the knight's kit pieces
 * and the band's pulley, note and the Book's pulley close-up. core/assets/briefArt.ts lists the
 * strips delivered (scripts/art/import_brief.py writes it); a listed sprite loads its strip, an
 * absent one keeps its drawing in code and no file is asked for.
 */

const SPRITE_DEFS = SPRITES as Record<string, SpriteDef>;
const KIT_KEYS = Object.keys(SPRITES).filter((k) => k.startsWith('kit'));
const BRIEF_KEYS = [...KIT_KEYS, ...BAND_STRIP_KEYS];

describe('the art brief\'s delivered strips', () => {
  it('lists only sprites the brief asks for, each with its strip in public/ at the manifest\'s size', () => {
    for (const [key, file] of Object.entries(BRIEF_STRIPS)) {
      expect(BRIEF_KEYS, key).toContain(key);
      expect(file, key).toMatch(/^sprites\/[a-z-]+\/[A-Za-z0-9_-]+\.png$/);
      expect(existsSync(`public/${file}`), file).toBe(true);
      const def = SPRITE_DEFS[key]!;
      const sheet = decodePng(file);
      expect([sheet.w, sheet.h], key).toEqual([def.w * def.variants, def.h]);
      for (let v = 0; v < def.variants; v++) {
        let visible = 0;
        for (let y = 0; y < def.h; y++) for (let x = 0; x < def.w; x++) if (sheet.rgba[(y * sheet.w + v * def.w + x) * 4 + 3]! > 0) visible++;
        expect(visible, `${key} frame ${v}`).toBeGreaterThan(0);
      }
    }
  });

  it('gives a sprite its file only once delivered (a kit piece or a band strip): never a file that is not there', () => {
    expect(KIT_KEYS).toHaveLength(12);
    for (const key of BRIEF_KEYS) expect(SPRITE_DEFS[key]!.file, key).toBe(BRIEF_STRIPS[key]);
    // The frames the brief asks for (docs/art-brief/level3/catalogue.json): the kit's and the band's.
    expect([SPRITES.kitSurcoat.w, SPRITES.kitSurcoat.h, SPRITES.kitSurcoat.anchorX, SPRITES.kitSurcoat.anchorY]).toEqual([14, 11, 7, 9]);
    expect([SPRITES.kitLance.w, SPRITES.kitLance.h, SPRITES.kitLance.anchorX, SPRITES.kitLance.anchorY]).toEqual([20, 8, 9, 6]);
    expect([SPRITES.bandPulley.w, SPRITES.bandPulley.h, SPRITES.bandPulley.variants]).toEqual([24, 36, 4]);
    expect([SPRITES.bandNote.w, SPRITES.bandNote.h, SPRITES.bandNote.anchorX, SPRITES.bandNote.anchorY, SPRITES.bandNote.variants]).toEqual([10, 11, 5, 11, 2]);
    expect([SPRITES.bookPulley.w, SPRITES.bookPulley.h, SPRITES.bookPulley.variants]).toEqual([34, 36, 4]);
  });

  it('keeps them the story\'s: kit pieces are story items, the band\'s strips not shipped in the Green Zone edition', () => {
    for (const key of KIT_KEYS) expect(STORY_ITEM_KEYS as readonly string[], key).toContain(key);
    for (const key of BAND_STRIP_KEYS) expect(STORY_ITEM_KEYS as readonly string[], key).not.toContain(key);
    for (const file of Object.values(BRIEF_STRIPS)) expect(EDITION_FILES, file).not.toContain(file);
  });

  it('is written in the one format the importer reads and rewrites', () => {
    const source = readFileSync('src/core/assets/briefArt.ts', 'utf8');
    const body = /export const BRIEF_STRIPS: Readonly<Record<string, string>> = \{\n([\s\S]*?)\n\};\n/.exec(source);
    expect(body).not.toBeNull();
    for (const line of body![1]!.split('\n')) expect(line).toMatch(/^ {2}(\/\/ .*|[a-zA-Z][a-zA-Z0-9]*: '[^'\n]+',)$/);
  });
});

describe('the band\'s drawings from delivered strips', () => {
  it('draws the pulley and the note from their strips once loaded, the rest always in code', () => {
    expect(deliveredWorldArt('pulley', 2)).toBeNull();
    expect(deliveredWorldArt('note', 1)).toBeNull();
    const turned = new Texture();
    const bob = new Texture();
    textures.set(spriteName('bandPulley', 2), turned);
    textures.set(spriteName('bandNote', 1), bob);
    expect(deliveredWorldArt('pulley', 2)).toBe(turned);
    expect(worldArt('pulley', 6)).toBe(turned);
    expect(worldArt('note', 3)).toBe(bob);
    expect(deliveredWorldArt('pulley', 1)).toBeNull();
    expect(deliveredWorldArt('pot', 0)).toBeNull();
  });

  it('shows the Book\'s pulley close-up from its strip once loaded', () => {
    expect(deliveredPulley(3)).toBeNull();
    const close = new Texture();
    textures.set(spriteName('bookPulley', 3), close);
    expect(deliveredPulley(7)).toBe(close);
    expect(BAND_ART.pulley(3)).toBe(close);
  });
});
