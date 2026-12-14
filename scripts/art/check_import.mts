/**
 * The game's own loader on an import (development only; scripts/art/import_brief.py --self-test
 * runs it): `npx tsx scripts/art/check_import.mts <root> [--keys k1,k2,...]`.
 *
 * Serves <root>/public to src/core/assets/environment.ts as a browser would (fetch, Image and a
 * canvas, stubbed over the files), loads both art banks and checks that what the importer wrote is
 * what the game takes: every building of the zone's supplement at the frame build.ts accepts, the
 * landmarks, the delivered floor, native and terrain frames, no warning about them, the same pixels
 * in both banks; and that every strip <root>/src/core/assets/briefArt.ts lists is in <root>/public
 * at its sprite's size. `--keys` names the keys the import must have brought.
 */
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { inflateSync } from 'node:zlib';

const args = process.argv.slice(2);
const root = resolve(args[0] ?? '.');
const keysAt = args.indexOf('--keys');
const keys = keysAt >= 0 ? (args[keysAt + 1] ?? '').split(',').filter(Boolean) : [];
const repo = resolve(new URL('../..', import.meta.url).pathname);
const failures: string[] = [];
function check(ok: boolean, what: string): void {
  console.log(`${ok ? 'ok   ' : 'FAIL '} ${what}`);
  if (!ok) failures.push(what);
}

/** A PNG's RGBA pixels (8-bit RGBA or RGB, not interlaced: what the importer and the banks write). */
function decodePng(path: string): { w: number; h: number; rgba: Uint8ClampedArray } {
  const png = readFileSync(path);
  const w = png.readUInt32BE(16);
  const h = png.readUInt32BE(20);
  const channels = png[25] === 6 ? 4 : png[25] === 2 ? 3 : 0;
  if (png[24] !== 8 || !channels || png[28] !== 0) throw new Error(`${path}: not an 8-bit RGBA / RGB PNG`);
  const parts: Buffer[] = [];
  for (let o = 8; o < png.length;) {
    const n = png.readUInt32BE(o);
    if (png.toString('ascii', o + 4, o + 8) === 'IDAT') parts.push(png.subarray(o + 8, o + 8 + n));
    o += n + 12;
  }
  const raw = inflateSync(Buffer.concat(parts));
  const stride = w * channels;
  const rows = Buffer.alloc(stride * h);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)]!;
    for (let x = 0; x < stride; x++) {
      const v = raw[y * (stride + 1) + 1 + x]!;
      const a = x >= channels ? rows[y * stride + x - channels]! : 0;
      const b = y > 0 ? rows[(y - 1) * stride + x]! : 0;
      const c = x >= channels && y > 0 ? rows[(y - 1) * stride + x - channels]! : 0;
      const p = a + b - c;
      const pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
      const pred = f === 0 ? 0 : f === 1 ? a : f === 2 ? b : f === 3 ? (a + b) >> 1 : pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      rows[y * stride + x] = (v + pred) & 255;
    }
  }
  const rgba = new Uint8ClampedArray(w * h * 4);
  for (let i = 0; i < w * h; i++) {
    for (let k = 0; k < 3; k++) rgba[i * 4 + k] = rows[i * channels + k]!;
    rgba[i * 4 + 3] = channels === 4 ? rows[i * 4 + 3]! : 255;
  }
  return { w, h, rgba };
}

// A browser over <root>/public: the game's loader fetches the manifest and decodes the atlases.
const base = pathToFileURL(`${root}/public/`).href;
const g = globalThis as Record<string, unknown>;
g.fetch = async (url: URL | string) => {
  const path = new URL(String(url)).pathname;
  try {
    const text = readFileSync(decodeURIComponent(path), 'utf8');
    return { ok: true, status: 200, json: async () => JSON.parse(text) };
  } catch {
    return { ok: false, status: 404, json: async () => ({}) };
  }
};
class FileImage {
  decoding = '';
  src = '';
  naturalWidth = 0;
  naturalHeight = 0;
  pixels?: ReturnType<typeof decodePng>;
  async decode(): Promise<void> {
    this.pixels = decodePng(decodeURIComponent(new URL(this.src).pathname));
    this.naturalWidth = this.pixels.w;
    this.naturalHeight = this.pixels.h;
  }
}
g.Image = FileImage;
g.document = {
  baseURI: base,
  createElement: () => {
    let drawn: FileImage | undefined;
    return {
      width: 0,
      height: 0,
      getContext: () => ({
        imageSmoothingEnabled: false,
        drawImage: (image: FileImage) => { drawn = image; },
        getImageData: (x: number, y: number, w: number, h: number) => {
          const p = drawn!.pixels!;
          const data = new Uint8ClampedArray(w * h * 4);
          for (let j = 0; j < h; j++) data.set(p.rgba.subarray(((y + j) * p.w + x) * 4, ((y + j) * p.w + x + w) * 4), j * w * 4);
          return { data };
        },
      }),
    };
  },
};
console.info = () => {};
const warned: string[] = [];
console.warn = (...m: unknown[]) => { warned.push(m.join(' ')); };

interface Item { key: string; target: string; size: [number, number]; anchor: [number, number]; footprint?: [number, number] }
const catalogue = JSON.parse(readFileSync(`${repo}/docs/art-brief/level3/catalogue.json`, 'utf8')) as { zone: string; items: Item[] };
const items = new Map(catalogue.items.map((e) => [e.key, e]));
const env = await import(pathToFileURL(`${repo}/src/core/assets/environment.ts`).href);
const { PixelBuffer } = await import(pathToFileURL(`${repo}/src/core/assets/pixelBuffer.ts`).href);
const { SPRITES } = await import(pathToFileURL(`${repo}/src/core/assets/manifest.ts`).href);
const { BUILDINGS, blockFrame } = await import(pathToFileURL(`${repo}/src/systems/world/buildings.ts`).href);
const palette = { environment: catalogue.zone };
const manifests = (['environment-ink', 'environment-ink-vibrant'] as const).map((bank) => JSON.parse(readFileSync(`${root}/public/${bank}/manifest.json`, 'utf8')));
const zone = manifests[0].zones[catalogue.zone];
const delivered: string[] = zone.delivered ?? [];

type Pixels = Map<string, Uint8ClampedArray>;
const seen: Pixels[] = [];
for (const bank of ['current', 'new'] as const) {
  await env.preloadEnvironmentArt(bank);
  const got: Pixels = new Map();
  const buildings = env.environmentBuildings(palette) as Map<string, { w: number; h: number; anchorX: number; anchorY: number; image: { data: Uint32Array } }>;
  for (const [kind, f] of buildings) {
    // build.ts (buildBuildingTextures) asks a kind's own zone's supplement and takes a drawing whose
    // width and anchor fit the kind's footprint in systems/world/buildings.ts; the brief asks the block's frame.
    const e = items.get(kind);
    const def = BUILDINGS[kind] as { a: number; b: number; height: number; zone: string } | undefined;
    const block = def ? blockFrame(def) : undefined;
    const accepted = !!def && def.zone === catalogue.zone && f.w === (def.a + def.b) * 16 && f.anchorX === def.a * 16 && f.anchorY === f.h;
    check(!!e && accepted && f.h === block!.h && f.h === e.size[1], `${bank}: building '${kind}' at the frame build.ts accepts (${f.w} x ${f.h}, anchor ${f.anchorX}, ${f.anchorY})`);
    got.set(`building:${kind}`, new Uint8ClampedArray(f.image.data.buffer.slice(0)));
  }
  for (const [name, f] of env.environmentLandmarks() as Map<string, { image: { data: Uint32Array } }>) got.set(`landmark:${name}`, new Uint8ClampedArray(f.image.data.buffer.slice(0)));
  // The zone's native frames and floors as the level's textures take them (withEnvironmentArt).
  const natives = delivered.filter((k) => items.get(k)?.target === 'zone').map((k) => {
    const e = items.get(k)!;
    return { name: k, image: new PixelBuffer(e.size[0], e.size[1]), anchorX: e.anchor[0], anchorY: e.anchor[1] };
  });
  const stubs = new Set(natives.map((n) => n.image));
  for (const entry of env.withEnvironmentArt(palette, natives) as { name: string; image: { data: Uint32Array } }[]) {
    if (stubs.has(entry.image)) continue;
    got.set(`frame:${entry.name}`, new Uint8ClampedArray(entry.image.data.buffer.slice(0)));
  }
  for (const t of env.environmentTerrain(palette) as { name: string; image: { data: Uint32Array } }[]) got.set(`terrain:${t.name}`, new Uint8ClampedArray(t.image.data.buffer.slice(0)));
  for (const key of keys) {
    const e = items.get(key);
    const where = e?.target === 'buildings' ? `building:${key}` : e?.target === 'landmarks' ? `landmark:${key}` : e?.target === 'terrain' ? `terrain:${key}` : `frame:${key}`;
    if (e && ['buildings', 'landmarks', 'terrain', 'zone', 'floor'].includes(e.target)) check(got.has(where), `${bank}: the loader serves '${key}' (${e.target})`);
  }
  for (const k of delivered) check(got.has(`frame:${k}`) || got.has(`terrain:${k}`), `${bank}: the delivered '${k}' is served`);
  const mine = warned.filter((w) => w.includes(catalogue.zone) || w.includes('landmarks') || w.includes('building'));
  check(mine.length === 0, `${bank}: no warning about the zone, its buildings or the landmarks${mine.length ? `: ${mine.join(' | ')}` : ''}`);
  seen.push(got);
}
const differ = [...seen[0]!.keys()].filter((k) => (k.startsWith('building:') || k.startsWith('landmark:') || delivered.includes(k.split(':')[1]!)) && !Buffer.from(seen[0]!.get(k)!).equals(Buffer.from(seen[1]!.get(k) ?? new Uint8ClampedArray())));
check(differ.length === 0, `the delivered art is the same in both banks${differ.length ? `: ${differ.join(', ')} differ` : ''}`);

// The strips briefArt.ts lists: in public/, at their sprite's size.
const { BRIEF_STRIPS } = await import(pathToFileURL(`${root}/src/core/assets/briefArt.ts`).href) as { BRIEF_STRIPS: Record<string, string> };
for (const [key, file] of Object.entries(BRIEF_STRIPS)) {
  const def = SPRITES[key];
  const png = decodePng(`${root}/public/${file}`);
  check(!!def && png.w === def.w * def.variants && png.h === def.h, `strip '${key}': ${file} is ${png.w} x ${png.h} (${def ? `${def.variants} x ${def.w} x ${def.h}` : 'no such sprite'})`);
}
for (const key of keys) {
  const e = items.get(key);
  if (e?.target === 'world-props') check(key in BRIEF_STRIPS, `briefArt.ts lists '${key}'`);
}
console.log(failures.length ? `check_import: ${failures.length} FAILED` : 'check_import: all passed');
process.exit(failures.length ? 1 : 0);
