/**
 * The TS filters on a test card, for the side-by-side sheets of phase 02, step C (docs/godot-port/phases/02-runtime-core.md):
 *
 *   node scripts/godot/filter_cards.mjs                       # 1. TS: build/shots/filters/{card,ts-<name>}.png + cards.json
 *   flock build/godot.lock timeout 120 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path godot \
 *     --rendering-driver opengl3 --audio-driver Dummy --resolution 400x400 -s res://tools/filter_cards.gd \
 *     -- --out="$PWD/build/shots/filters"                     # 2. Godot: godot-<name>.png from the same card
 *   python3 -I scripts/godot/filter_sheets.py                 # 3. the sheets: docs/screens-godot/compare/filter-<name>.png
 *
 * The TS game boots in the deterministic harness (scripts/harness.mjs: the Vite dev server, Playwright Chromium with
 * SwiftShader, the game's loop stopped); scripts/godot/filter_cards_page.ts, imported in the page, draws the card and
 * renders it through each filter with the game's own renderer at the uniforms it lists (CARDS). This script writes the
 * card (RGBA, not premultiplied), each filter's output as read from the GPU (premultiplied RGBA) and cards.json (the
 * list, the card's size, PIXI's default scale mode) that the Godot tool reads.
 *
 * SV_FILTER_PORT: the dev server's port (5250 by default; the bake uses 5240, the dump 5230).
 */
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { crc32, deflateSync } from 'node:zlib';
import { launchBrowser, openStepped, startServer, stopServer } from '../harness.mjs';

const PORT = Number(process.env.SV_FILTER_PORT ?? 5250);
const OUT = 'build/shots/filters';

if (!existsSync('package.json') || !existsSync('godot/project.godot')) {
  console.error('filter_cards: run from the repository root');
  process.exit(2);
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'latin1'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(td) >>> 0);
  return Buffer.concat([len, td, crc]);
}

/** A PNG of `rgba` (width * height * 4 bytes): colour type 6, 8 bits, filter 0. */
function encodePng(width, height, rgba) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;
  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) Buffer.from(rgba.slice(y * stride, (y + 1) * stride)).copy(raw, y * (stride + 1) + 1);
  const sig = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  return Buffer.concat([sig, chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

const server = await startServer(PORT);
const browser = await launchBrowser();
const errors = [];
try {
  const page = await openStepped(browser, { port: PORT, seed: 1, onError: (e) => errors.push(e) });
  const r = await page.evaluate(async () => {
    const m = await import('/scripts/godot/filter_cards_page.ts');
    return { ...m.renderCards(), cards: m.CARDS, width: m.CARD_W, height: m.CARD_H };
  });
  mkdirSync(OUT, { recursive: true });
  writeFileSync(`${OUT}/card.png`, encodePng(r.width, r.height, Uint8Array.from(r.card)));
  for (const [name, px] of Object.entries(r.out)) writeFileSync(`${OUT}/ts-${name}.png`, encodePng(r.width, r.height, Uint8Array.from(px)));
  writeFileSync(`${OUT}/cards.json`, `${JSON.stringify({ width: r.width, height: r.height, scaleMode: r.scaleMode, cards: r.cards }, null, 1)}\n`);
  console.log(`filter_cards: ${Object.keys(r.out).length} TS cards in ${OUT} (PIXI's default scale mode: ${r.scaleMode})`);
} finally {
  await browser.close();
  stopServer(server);
}
if (errors.length) {
  console.error(`filter_cards: errors in the page:\n${errors.join('\n')}`);
  process.exit(1);
}
