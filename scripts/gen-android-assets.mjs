/**
 * The apps' icons and boot splash, from the icon art (branding/app-icon-source.png: the logo's shape on a solid
 * background, full bleed, square) and the logo (branding/logo.png: the shape on white, cropped).
 *
 *   npm run icons
 *
 * The icon art's background colour is read from its corners. Writes branding/app-icon.png (1024 px, opaque: for stores
 * and documents) and every image the Godot project's export presets and project settings name, in godot/branding/:
 *  - icon-192.png: the project icon and Android's main launcher icon (the whole art);
 *  - adaptive-foreground-432.png, adaptive-background-432.png, adaptive-monochrome-432.png: Android's adaptive icon
 *    at 432 px (108 dp at 4x): the shape alone on transparency (cut from the background by colour distance, soft edges
 *    kept) inside the 66 dp safe circle, the art's background colour, and the shape's coverage in white (Android 13's
 *    themed icon tints it);
 *  - ios/icon-<n>.png: the iOS icons at every size the "iOS" preset names (the whole art, opaque, no alpha channel, as
 *    the App Store requires);
 *  - web/icon-<n>.png: the web build's PWA icons at 144, 180 and 512 (the whole art);
 *  - splash.png: Godot's boot splash (Android, iOS's launch screen, the web page while it loads): white, the logo in
 *    the middle, on a 1080 x 1920 screen (the boot splash keeps the image's aspect, on white).
 * Until the switch-over (port phase 18) it also wrote the TypeScript game's app icons (android/, ios/) and its web
 * page's icons (public/), tag web-ts-final: the Godot files are byte for byte what it wrote then.
 * No dependencies: a small PNG decoder/encoder over node:zlib and an area-average resize.
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import zlib from 'node:zlib';

const ICON_ART = 'branding/app-icon-source.png';
const APP_ICON = 'branding/app-icon.png';
const LOGO = 'branding/logo.png';
const GODOT_PROJECT = 'godot/project.godot';
const GODOT_BRANDING = 'godot/branding';
/** The iOS icon sizes of the Godot "iOS" preset (iphone, ipad, notification, settings, spotlight, ios, app store). */
const GODOT_IOS_SIZES = [40, 58, 60, 76, 80, 87, 114, 120, 128, 136, 152, 167, 180, 192, 1024];
/** The PWA icons of the Godot web presets. */
const GODOT_WEB_SIZES = [144, 180, 512];
/** Godot's boot splash: a phone screen (it is shown keeping its aspect on white, so any screen sees the same logo). */
const GODOT_SPLASH = { w: 1080, h: 1920 };
const WHITE = [255, 255, 255, 255];
const CLEAR = [0, 0, 0, 0];
/** Colour distance from the background: up to CUT_NOISE a pixel is background, from CUT_SOLID all shape. */
const CUT_NOISE = 12;
const CUT_SOLID = 128;
/** A pixel at least this opaque in the cut belongs to the shape (its box, its reach). */
const SHAPE_ALPHA = 32;
/** The adaptive icon's shape stays within this radius of its 108 dp canvas (the 66 dp safe circle, less 1 dp). */
const SAFE_RADIUS_DP = 32;

// ------------------------------------------------------------------ PNG
const CRC = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();

function crc32(buf) {
  let c = 0xffffffff;
  for (const b of buf) c = CRC[(c ^ b) & 255] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}

/** RGBA, or RGB with `alpha: false` (the alpha channel dropped: for opaque images only). */
function encodePng(img, { alpha = true } = {}) {
  const ch = alpha ? 4 : 3;
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(img.w, 0);
  ihdr.writeUInt32BE(img.h, 4);
  ihdr[8] = 8;
  ihdr[9] = alpha ? 6 : 2; // RGBA : RGB
  const raw = Buffer.alloc((img.w * ch + 1) * img.h);
  for (let y = 0; y < img.h; y++) {
    raw[y * (img.w * ch + 1)] = 0;
    for (let x = 0; x < img.w; x++) {
      for (let c = 0; c < ch; c++) raw[y * (img.w * ch + 1) + 1 + x * ch + c] = img.data[(y * img.w + x) * 4 + c];
    }
  }
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

/** 8-bit, non-interlaced RGB / RGBA / grey PNGs (what image editors and Pillow write). */
function decodePng(buf, name) {
  let p = 8;
  let w = 0;
  let h = 0;
  let type = 0;
  const idat = [];
  while (p < buf.length) {
    const len = buf.readUInt32BE(p);
    const kind = buf.toString('ascii', p + 4, p + 8);
    const data = buf.subarray(p + 8, p + 8 + len);
    if (kind === 'IHDR') {
      w = data.readUInt32BE(0);
      h = data.readUInt32BE(4);
      if (data[8] !== 8 || data[12] !== 0) throw new Error(`${name}: only 8-bit non-interlaced PNGs are supported`);
      type = data[9];
    } else if (kind === 'IDAT') idat.push(data);
    p += 12 + len;
  }
  const ch = { 0: 1, 2: 3, 4: 2, 6: 4 }[type];
  if (!ch) throw new Error(`${name}: unsupported PNG colour type ${type} (save it as RGB or RGBA)`);
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = w * ch;
  const out = new Uint8Array(w * h * 4);
  let prev = new Uint8Array(stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)];
    const line = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
    const cur = new Uint8Array(stride);
    for (let x = 0; x < stride; x++) {
      const a = x >= ch ? cur[x - ch] : 0;
      const b = prev[x];
      const c = x >= ch ? prev[x - ch] : 0;
      let v = line[x];
      if (f === 1) v += a;
      else if (f === 2) v += b;
      else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) {
        const pp = a + b - c;
        const pa = Math.abs(pp - a);
        const pb = Math.abs(pp - b);
        const pc = Math.abs(pp - c);
        v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      cur[x] = v & 255;
    }
    for (let x = 0; x < w; x++) {
      const o = (y * w + x) * 4;
      const s = x * ch;
      if (ch >= 3) out.set([cur[s], cur[s + 1], cur[s + 2], ch === 4 ? cur[s + 3] : 255], o);
      else out.set([cur[s], cur[s], cur[s], ch === 2 ? cur[s + 1] : 255], o);
    }
    prev = cur;
  }
  return { w, h, data: out };
}

// ------------------------------------------------------------------ images
function blank(w, h, rgba = CLEAR) {
  const data = new Uint8Array(w * h * 4);
  for (let k = 0; k < w * h; k++) data.set(rgba, k * 4);
  return { w, h, data };
}

/**
 * Area-average resize (each output pixel is the mean of the source area it covers). Colours are
 * weighted by their opacity, so a transparent pixel's colour never bleeds into a soft edge; on an
 * opaque image this is the plain mean.
 */
function resize(src, dw, dh) {
  const sx = src.w / dw;
  const sy = src.h / dh;
  const out = new Uint8Array(dw * dh * 4);
  for (let y = 0; y < dh; y++) {
    const y0 = y * sy;
    const y1 = y0 + sy;
    for (let x = 0; x < dw; x++) {
      const x0 = x * sx;
      const x1 = x0 + sx;
      const acc = [0, 0, 0, 0];
      let total = 0;
      let opaque = 0;
      for (let j = Math.floor(y0); j < Math.ceil(y1); j++) {
        const wy = Math.min(j + 1, y1) - Math.max(j, y0);
        for (let i = Math.floor(x0); i < Math.ceil(x1); i++) {
          const wx = Math.min(i + 1, x1) - Math.max(i, x0);
          const wgt = wx * wy;
          const o = (Math.min(j, src.h - 1) * src.w + Math.min(i, src.w - 1)) * 4;
          const cw = wgt * (src.data[o + 3] / 255);
          for (let c = 0; c < 3; c++) acc[c] += src.data[o + c] * cw;
          acc[3] += src.data[o + 3] * wgt;
          total += wgt;
          opaque += cw;
        }
      }
      const p = (y * dw + x) * 4;
      for (let c = 0; c < 3; c++) out[p + c] = opaque > 0 ? Math.round(acc[c] / opaque) : 0;
      out[p + 3] = Math.round(acc[3] / total);
    }
  }
  return { w: dw, h: dh, data: out };
}

/** Paste `img` centred on `dst`. */
function pasteCentered(dst, img) {
  const ox = Math.round((dst.w - img.w) / 2);
  const oy = Math.round((dst.h - img.h) / 2);
  for (let y = 0; y < img.h; y++) {
    for (let x = 0; x < img.w; x++) {
      const tx = ox + x;
      const ty = oy + y;
      if (tx < 0 || ty < 0 || tx >= dst.w || ty >= dst.h) continue;
      dst.data.set(img.data.subarray((y * img.w + x) * 4, (y * img.w + x) * 4 + 4), (ty * dst.w + tx) * 4);
    }
  }
  return dst;
}

/** The square of `img` of the given side centred on (cx, cy); `fill` where it reaches past the image. */
function squareAround(img, cx, cy, side, fill) {
  const n = Math.round(side);
  const left = Math.round(cx - n / 2);
  const top = Math.round(cy - n / 2);
  const out = blank(n, n, fill);
  for (let y = 0; y < n; y++) {
    const sy = top + y;
    if (sy < 0 || sy >= img.h) continue;
    for (let x = 0; x < n; x++) {
      const sx = left + x;
      if (sx < 0 || sx >= img.w) continue;
      out.data.set(img.data.subarray((sy * img.w + sx) * 4, (sy * img.w + sx) * 4 + 4), (y * n + x) * 4);
    }
  }
  return out;
}

/** The logo scaled to fit a box (keeps the aspect ratio). */
function logoIn(logo, boxW, boxH) {
  const s = Math.min(boxW / logo.w, boxH / logo.h);
  return resize(logo, Math.max(1, Math.round(logo.w * s)), Math.max(1, Math.round(logo.h * s)));
}

// ------------------------------------------------------------------ the icon art
/** The background: the median colour of the four corners. */
function cornerColour(img) {
  const n = Math.max(4, Math.round(img.w / 50));
  const ch = [[], [], []];
  for (const [x0, y0] of [[0, 0], [img.w - n, 0], [0, img.h - n], [img.w - n, img.h - n]]) {
    for (let y = y0; y < y0 + n; y++) {
      for (let x = x0; x < x0 + n; x++) for (let c = 0; c < 3; c++) ch[c].push(img.data[(y * img.w + x) * 4 + c]);
    }
  }
  return [...ch.map((v) => v.sort((a, b) => a - b)[v.length >> 1]), 255];
}

/**
 * The shape alone on transparency. A pixel's opacity grows with its colour distance from the
 * background (none up to CUT_NOISE, full from CUT_SOLID); a soft edge pixel, part background,
 * gets its colour pushed away from the background to that full distance, so on the background
 * it looks as it did and the edge stays soft.
 */
function cutShape(img, bg) {
  const out = blank(img.w, img.h);
  for (let k = 0; k < img.w * img.h; k++) {
    const o = k * 4;
    const d = Math.hypot(img.data[o] - bg[0], img.data[o + 1] - bg[1], img.data[o + 2] - bg[2]);
    if (d <= CUT_NOISE) continue;
    const push = d < CUT_SOLID ? CUT_SOLID / d : 1;
    for (let c = 0; c < 3; c++) out.data[o + c] = Math.max(0, Math.min(255, Math.round(bg[c] + (img.data[o + c] - bg[c]) * push)));
    out.data[o + 3] = Math.round(255 * Math.min(1, (d - CUT_NOISE) / (CUT_SOLID - CUT_NOISE)));
  }
  return out;
}

/** The box around the shape's pixels (x1, y1 exclusive), or null. */
function shapeBox(shape) {
  let x0 = Infinity;
  let y0 = Infinity;
  let x1 = -Infinity;
  let y1 = -Infinity;
  for (let y = 0; y < shape.h; y++) {
    for (let x = 0; x < shape.w; x++) {
      if (shape.data[(y * shape.w + x) * 4 + 3] < SHAPE_ALPHA) continue;
      x0 = Math.min(x0, x);
      y0 = Math.min(y0, y);
      x1 = Math.max(x1, x + 1);
      y1 = Math.max(y1, y + 1);
    }
  }
  return x1 > x0 ? { x0, y0, x1, y1 } : null;
}

/** How far the shape reaches from (cx, cy): its farthest pixel's far corner. */
function reach(shape, cx, cy) {
  let r = 0;
  for (let y = 0; y < shape.h; y++) {
    for (let x = 0; x < shape.w; x++) {
      if (shape.data[(y * shape.w + x) * 4 + 3] < SHAPE_ALPHA) continue;
      r = Math.max(r, Math.hypot(Math.max(Math.abs(x - cx), Math.abs(x + 1 - cx)), Math.max(Math.abs(y - cy), Math.abs(y + 1 - cy))));
    }
  }
  return r;
}

/** The image's coverage in white (an adaptive icon's monochrome layer: the launcher keeps its alpha and tints it). */
function whiteOf(img) {
  const out = blank(img.w, img.h);
  for (let k = 0; k < img.w * img.h; k++) out.data.set([255, 255, 255, img.data[k * 4 + 3]], k * 4);
  return out;
}

const hex = (rgb) => `#${rgb.slice(0, 3).map((v) => v.toString(16).padStart(2, '0').toUpperCase()).join('')}`;

// ------------------------------------------------------------------ build
for (const file of [ICON_ART, LOGO]) {
  if (!existsSync(file)) {
    console.error(`${file} not found.`);
    process.exit(1);
  }
}
const art = decodePng(readFileSync(ICON_ART), ICON_ART);
const logo = decodePng(readFileSync(LOGO), LOGO);
if (art.w !== art.h) {
  console.error(`${ICON_ART} must be square (it is ${art.w} × ${art.h}).`);
  process.exit(1);
}
const bg = cornerColour(art);
const shape = cutShape(art, bg);
const box = shapeBox(shape);
if (!box) {
  console.error(`${ICON_ART}: no shape found on the background ${hex(bg)}.`);
  process.exit(1);
}
const cx = (box.x0 + box.x1) / 2;
const cy = (box.y0 + box.y1) / 2;
/** The adaptive icon's 108 dp canvas around the shape, its reach scaled to SAFE_RADIUS_DP. */
const foreground = squareAround(shape, cx, cy, (reach(shape, cx, cy) * 108) / SAFE_RADIUS_DP, CLEAR);
let count = 0;
// The 1024 px icon: for stores and documents, and the iOS icon of the App Store.
const icon1024 = encodePng(resize(art, 1024, 1024), { alpha: false });
writeFileSync(APP_ICON, icon1024);
count++;
// The Godot project's: the project icon, Android's launcher icons, the iOS icons, the PWA icons and the boot splash.
if (existsSync(GODOT_PROJECT)) {
  mkdirSync(join(GODOT_BRANDING, 'ios'), { recursive: true });
  mkdirSync(join(GODOT_BRANDING, 'web'), { recursive: true });
  const fg432 = resize(foreground, 432, 432);
  for (const [file, png] of [
    ['icon-192.png', encodePng(resize(art, 192, 192))],
    ['adaptive-foreground-432.png', encodePng(fg432)],
    ['adaptive-background-432.png', encodePng(blank(432, 432, bg))],
    ['adaptive-monochrome-432.png', encodePng(whiteOf(fg432))],
    ...GODOT_IOS_SIZES.map((n) => [`ios/icon-${n}.png`, n === 1024 ? icon1024 : encodePng(resize(art, n, n), { alpha: false })]),
    ...GODOT_WEB_SIZES.map((n) => [`web/icon-${n}.png`, encodePng(resize(art, n, n))]),
    [
      'splash.png',
      encodePng(pasteCentered(blank(GODOT_SPLASH.w, GODOT_SPLASH.h, WHITE), logoIn(logo, GODOT_SPLASH.w * 0.5, GODOT_SPLASH.h * 0.42)), {
        alpha: false,
      }),
    ],
  ]) {
    writeFileSync(join(GODOT_BRANDING, file), png);
    count++;
  }
} else console.warn(`${GODOT_PROJECT} not found: the Godot icons skipped.`);
console.log(`wrote ${count} images: icons from ${ICON_ART} (background ${hex(bg)}), splash screens from ${LOGO}`);
