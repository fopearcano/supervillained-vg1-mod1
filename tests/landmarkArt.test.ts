import { readFileSync } from 'node:fs';
import { Texture } from 'pixi.js';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { LEVEL_1 } from '../src/content/levels/level1';
import { textures } from '../src/core/assets';
import { parseLandmarks } from '../src/core/assets/environment';
import {
  EXIT_LANDMARK_FRAME,
  EXIT_LANDMARK_FRAME_NAMES,
  EXIT_LANDMARK_VARIANTS,
  drawExitLandmark,
  exitLandmarkArt,
  exitLandmarkFrameName,
  exitLandmarkVariant,
  type DeliveredLandmark,
} from '../src/core/assets/environmentLandmarks';
import { spriteName } from '../src/core/assets/manifest';
import { PixelBuffer } from '../src/core/assets/pixelBuffer';
import { alphaOf, rgba } from '../src/core/util/color';
import { PropEntity } from '../src/entities/prop';
import { decodePng } from './pngPixels';

/**
 * The exit thresholds' delivered drawings (E4 of the level 3 design): each bank may list them in a
 * `landmarks` supplement of its own (landmarks.png + frames `exit_<style>_<NE|NW>_<back|front>`);
 * a listed piece replaces its drawing in code, an absent one keeps it, and the threshold stays
 * scenery that blocks nothing.
 */

const { w: W, h: H, anchorX: AX, anchorY: AY } = EXIT_LANDMARK_FRAME;
const BANKS = ['environment-ink', 'environment-ink-vibrant'] as const;

/** A delivered piece: a post at the frame's left, nothing over the passage. */
function delivered(color = '#8a6440'): DeliveredLandmark {
  const image = new PixelBuffer(W, H);
  image.rect(4, 10, 6, 50, rgba(color));
  return { w: W, h: H, anchorX: AX, anchorY: AY, image };
}

interface BankLandmarks { image: string; frames: Record<string, { x: number; y: number; w: number; h: number; anchorX: number; anchorY: number }> }

function bankLandmarks(bank: string): BankLandmarks | undefined {
  return (JSON.parse(readFileSync(`public/${bank}/manifest.json`, 'utf8')) as { landmarks?: BankLandmarks }).landmarks;
}

/** The pixels of a frame of a bank's landmarks atlas, as a PixelBuffer. */
function framePixels(bank: string, image: string, f: { x: number; y: number; w: number; h: number }): PixelBuffer {
  const sheet = decodePng(`${bank}/${image}`);
  const pb = new PixelBuffer(f.w, f.h);
  for (let y = 0; y < f.h; y++) {
    for (let x = 0; x < f.w; x++) {
      const p = ((f.y + y) * sheet.w + f.x + x) * 4;
      pb.set(x, y, sheet.rgba.readUInt32LE(p));
    }
  }
  return pb;
}

/** The two rules the drawn pieces keep (tests/exitLandmarkArt.test.ts): the feet's passage open. */
function passageProblems(back: PixelBuffer | undefined, front: PixelBuffer | undefined): string[] {
  const problems: string[] = [];
  let opaque = 0;
  let samples = 0;
  for (let y = AY - 9; y <= AY + 2; y++) {
    for (let x = AX - 4; x <= AX + 4; x++) {
      samples++;
      if ([back, front].some((image) => image && alphaOf(image.get(x, y)) > 0)) opaque++;
    }
  }
  if (opaque >= samples * 0.45) problems.push(`the passage is ${opaque} of ${samples} px opaque`);
  if (front) {
    let feet = 0;
    for (let y = AY - 4; y <= AY + 2; y++) for (let x = AX - 3; x <= AX + 3; x++) if (alphaOf(front.get(x, y)) > 0) feet++;
    if (feet) problems.push(`the front piece covers the feet (${feet} px)`);
  }
  return problems;
}

describe('the exit thresholds drawn from delivered art', () => {
  it('names one frame per piece, the art brief\'s keys', () => {
    expect(EXIT_LANDMARK_FRAME_NAMES).toHaveLength(EXIT_LANDMARK_VARIANTS);
    expect(new Set(EXIT_LANDMARK_FRAME_NAMES).size).toBe(EXIT_LANDMARK_VARIANTS);
    expect(exitLandmarkFrameName(exitLandmarkVariant('gangplank', 'NE', 'back'))).toBe('exit_gangplank_NE_back');
    expect(exitLandmarkFrameName(exitLandmarkVariant('park', 'NW', 'front'))).toBe('exit_park_NW_front');
    for (const name of EXIT_LANDMARK_FRAME_NAMES) expect(name).toMatch(/^exit_[a-zA-Z]+_(NE|NW)_(back|front)$/);
  });

  it('uses a listed frame and falls back to the drawing for one absent or out of shape', () => {
    const v = exitLandmarkVariant('gangplank', 'NE', 'back');
    const piece = delivered();
    expect(exitLandmarkArt(LEVEL_1.palette, v, new Map([['exit_gangplank_NE_back', piece]]))).toBe(piece.image);
    // Another piece's frame, none, or a frame of another size: the drawing in code.
    const drawn = drawExitLandmark(LEVEL_1.palette, v).data;
    expect(exitLandmarkArt(LEVEL_1.palette, v, new Map([['exit_gangplank_NE_front', piece]])).data).toEqual(drawn);
    expect(exitLandmarkArt(LEVEL_1.palette, v, new Map()).data).toEqual(drawn);
    const small = { ...piece, h: H - 1, image: new PixelBuffer(W, H - 1) };
    expect(exitLandmarkArt(LEVEL_1.palette, v, new Map([['exit_gangplank_NE_back', small]])).data).toEqual(drawn);
    const shifted = { ...piece, anchorY: AY + 1 };
    expect(exitLandmarkArt(LEVEL_1.palette, v, new Map([['exit_gangplank_NE_back', shifted]])).data).toEqual(drawn);
  });

  it('reads a landmarks supplement, leaving out a frame it cannot use', () => {
    const frame = { x: 0, y: 0, ...EXIT_LANDMARK_FRAME };
    const { image, frames, problems } = parseLandmarks({
      image: 'landmarks.png',
      frames: { exit_gangplank_NE_back: frame, exit_gangplank_NE_front: { ...frame, x: 74 }, exit_nowhere_NE_back: frame, exit_park_NW_back: { ...frame, h: 60 } },
    });
    expect(image).toBe('landmarks.png');
    expect(frames.map(([name]) => name)).toEqual(['exit_gangplank_NE_back', 'exit_gangplank_NE_front']);
    expect(problems).toHaveLength(2);
    expect(problems[0]).toContain("unknown landmark frame 'exit_nowhere_NE_back'");
    expect(problems[1]).toContain("'exit_park_NW_back' is not 72 x 68");
    expect(() => parseLandmarks({ image: '../x.png', frames: {} })).toThrow('invalid landmarks atlas');
    expect(() => parseLandmarks({ image: 'landmarks.png', frames: { exit_park_NW_back: { ...frame, x: -1 } } }).frames).not.toThrow();
    expect(parseLandmarks({ image: 'landmarks.png', frames: { exit_park_NW_back: { ...frame, x: -1 } } }).problems[0]).toContain('bad x');
  });

  it('keeps the threshold scenery: a delivered picture goes on the same prop, which no map collides with', () => {
    // What the stage (story/engine/stage.ts) and the Green Zone's gate (entities/effects/exitMarker.ts)
    // build: a prop with no map prop, of the threshold's frame, whatever its picture.
    const v = exitLandmarkVariant('park', 'NW', 'back');
    const picture = new Texture();
    textures.set(spriteName('exitLandmark', v), picture);
    const prop = new PropEntity('exitLandmark', v, 3.5, 4.5, null, false);
    expect(prop.sprite.texture).toBe(picture);
    expect(prop.mapProp).toBeNull();
    expect(prop.cullBox).toEqual({ x: -AX, y: -AY, w: W, h: H });
  });
});

describe('the banks\' landmarks supplements', () => {
  const lists = BANKS.map(bankLandmarks);

  it('list the same pieces in both banks, from byte-identical atlases (one drawing, both banks)', () => {
    expect(lists[1]).toEqual(lists[0]);
    if (lists[0]) {
      expect(readFileSync(`public/${BANKS[1]}/${lists[1]!.image}`).equals(readFileSync(`public/${BANKS[0]}/${lists[0].image}`))).toBe(true);
    }
  });

  it('list only frames the game uses, inside their atlas, keeping the passage open', () => {
    BANKS.forEach((bank, n) => {
      const def = lists[n];
      if (!def) return;
      const { frames, problems } = parseLandmarks(def);
      expect(problems, bank).toEqual([]);
      const sheet = decodePng(`${bank}/${def.image}`);
      const pixels = new Map<string, PixelBuffer>();
      for (const [name, f] of frames) {
        expect(f.x + f.w <= sheet.w && f.y + f.h <= sheet.h, `${bank}/${name} inside ${def.image}`).toBe(true);
        pixels.set(name, framePixels(bank, def.image, f));
      }
      for (const name of EXIT_LANDMARK_FRAME_NAMES.filter((x) => x.endsWith('_back'))) {
        const pair = name.slice(0, -'_back'.length);
        const back = pixels.get(name);
        const front = pixels.get(`${pair}_front`);
        if (back || front) expect(passageProblems(back, front), `${bank}/${pair}`).toEqual([]);
      }
    });
  });
});

describe('the landmarks supplement in the loader', () => {
  afterEach(() => { vi.unstubAllGlobals(); vi.restoreAllMocks(); vi.resetModules(); });

  const frame = { x: 0, y: 0, w: 2, h: 2, anchorX: 1, anchorY: 1 };
  function manifest(landmarks?: unknown) {
    return {
      version: 1,
      chapterThemes: { '1': { greenzone: 'opening' } },
      themeFallbacks: { greenzone: 'opening' },
      zones: { opening: { image: 'opening.png', frames: { test_0: frame } } },
      ...(landmarks ? { landmarks } : {}),
    };
  }

  /** A browser that serves the manifest and decodes any image (white), as tests/environment.test.ts. */
  function browser(data: unknown) {
    const decoded: string[] = [];
    vi.stubGlobal('fetch', vi.fn(async () => ({ ok: true, json: async () => data })));
    vi.stubGlobal('Image', class {
      decoding = '';
      src = '';
      naturalWidth = 160;
      naturalHeight = 80;
      async decode() { decoded.push(this.src); }
    });
    vi.stubGlobal('document', {
      baseURI: 'https://example.test/game/index.html',
      createElement: () => ({
        width: 0, height: 0,
        getContext: () => ({
          imageSmoothingEnabled: false, drawImage: vi.fn(),
          getImageData: (_x: number, _y: number, w: number, h: number) => ({ data: new Uint8ClampedArray(w * h * 4).fill(255) }),
        }),
      }),
    });
    return decoded;
  }

  it('asks for the landmarks atlas only when the manifest lists it', async () => {
    const decoded = browser(manifest());
    const m = await import('../src/core/assets/environment');
    await m.preloadEnvironmentArt();
    expect(decoded).toEqual(['https://example.test/game/environment-ink/opening.png']);
    expect(m.environmentLandmarks().size).toBe(0);
    expect(m.environmentDiagnostics().warnings).toEqual([]);
  });

  it('decodes the listed pieces and warns about a frame out of the contract', async () => {
    const good = { x: 0, y: 0, ...EXIT_LANDMARK_FRAME };
    const decoded = browser(manifest({ image: 'landmarks.png', frames: { exit_gangplank_NE_back: good, exit_gangplank_NE_front: { ...good, w: 70 } } }));
    const m = await import('../src/core/assets/environment');
    await m.preloadEnvironmentArt();
    expect(decoded).toContain('https://example.test/game/environment-ink/landmarks.png');
    expect([...m.environmentLandmarks().keys()]).toEqual(['exit_gangplank_NE_back']);
    expect(m.environmentLandmarks().get('exit_gangplank_NE_back')!.image.w).toBe(W);
    expect(m.environmentDiagnostics().warnings.some((w) => w.includes("'exit_gangplank_NE_front' is not 72 x 68"))).toBe(true);
  });

  it('draws every threshold in code when the landmarks supplement is broken', async () => {
    browser(manifest({ image: 'landmarks.gif', frames: {} }));
    const m = await import('../src/core/assets/environment');
    await m.preloadEnvironmentArt();
    expect(m.environmentLandmarks().size).toBe(0);
    expect(m.environmentDiagnostics().warnings.some((w) => w.includes('invalid landmarks atlas'))).toBe(true);
    expect(m.environmentDiagnostics().loadedZones).toEqual(['opening']);
  });
});
