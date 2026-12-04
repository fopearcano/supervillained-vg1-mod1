import { createHash } from 'node:crypto';
import { deflateSync, inflateSync } from 'node:zlib';

/** An image in memory: RGBA8, row-major, `data.length === width * height * 4`. */
export interface Rgba {
  width: number;
  height: number;
  data: Uint8Array;
}

const SIGNATURE = [137, 80, 78, 71, 13, 10, 26, 10];

/** The Adam7 passes: first column, first row, column step, row step. */
const ADAM7: readonly (readonly [number, number, number, number])[] = [
  [0, 0, 8, 8],
  [4, 0, 8, 8],
  [0, 4, 4, 8],
  [2, 0, 4, 4],
  [0, 2, 2, 4],
  [1, 0, 2, 2],
  [0, 1, 1, 2],
];

/** Samples per pixel for each PNG colour type. */
const CHANNELS: Record<number, number> = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 };

/** The bit depths the PNG specification allows for each colour type. */
const DEPTHS: Record<number, readonly number[]> = {
  0: [1, 2, 4, 8, 16],
  2: [8, 16],
  3: [1, 2, 4, 8],
  4: [8, 16],
  6: [8, 16],
};

/** A sanity limit on decoded images (pixels), so a corrupt header cannot ask for gigabytes. */
const MAX_PIXELS = 1 << 28;

/**
 * How much inflated data past the last row is tolerated (and ignored), as libpng and Pillow do;
 * more is refused, so a small file cannot inflate to gigabytes.
 */
const EXTRA_DATA = 1 << 16;

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

/** The CRC-32 of a PNG chunk (over its type and data). */
function crc32(bytes: Uint8Array, start: number, end: number): number {
  let c = 0xffffffff;
  for (let i = start; i < end; i++) c = CRC_TABLE[(c ^ bytes[i]!) & 0xff]! ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function readU32(bytes: Uint8Array, at: number): number {
  return ((bytes[at]! << 24) | (bytes[at + 1]! << 16) | (bytes[at + 2]! << 8) | bytes[at + 3]!) >>> 0;
}

function paeth(a: number, b: number, c: number): number {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}

interface Header {
  width: number;
  height: number;
  depth: number;
  type: number;
  interlace: number;
}

/**
 * Decodes a PNG of any standard kind into RGBA8: colour types 0, 2, 3, 4 and 6, bit depths
 * 1/2/4/8 (where valid) and 16 (the high byte is kept), PLTE, tRNS, Adam7 interlacing and
 * several IDAT chunks. Other ancillary chunks are ignored. The signature and every chunk's CRC
 * are checked; errors start with `name`.
 */
export function decodePng(buf: Uint8Array, name = 'png'): Rgba {
  function fail(message: string): never {
    throw new Error(`${name}: ${message}`);
  }
  if (buf.length < 8 || SIGNATURE.some((b, i) => buf[i] !== b)) fail('not a PNG file (bad signature)');

  let header: Header | null = null;
  let palette: Uint8Array | null = null;
  let trns: Uint8Array | null = null;
  const idat: Uint8Array[] = [];
  let ended = false;

  for (let at = 8; at < buf.length && !ended; ) {
    if (at + 12 > buf.length) fail(`truncated chunk header at byte ${at}`);
    const length = readU32(buf, at);
    const type = String.fromCharCode(buf[at + 4]!, buf[at + 5]!, buf[at + 6]!, buf[at + 7]!);
    if (!/^[A-Za-z]{4}$/.test(type)) fail(`bad chunk type at byte ${at}`);
    const dataStart = at + 8;
    const dataEnd = dataStart + length;
    if (length > 0x7fffffff || dataEnd + 4 > buf.length) fail(`truncated ${type} chunk at byte ${at}`);
    if (crc32(buf, at + 4, dataEnd) !== readU32(buf, dataEnd)) fail(`bad CRC in ${type} chunk at byte ${at}`);
    const data = buf.subarray(dataStart, dataEnd);
    if (!header && type !== 'IHDR') fail(`the first chunk is ${type}, not IHDR`);
    switch (type) {
      case 'IHDR': {
        if (header) fail('more than one IHDR chunk');
        if (length !== 13) fail(`IHDR is ${length} bytes, not 13`);
        const h: Header = {
          width: readU32(data, 0),
          height: readU32(data, 4),
          depth: data[8]!,
          type: data[9]!,
          interlace: data[12]!,
        };
        if (h.width === 0 || h.height === 0 || h.width > 0x7fffffff || h.height > 0x7fffffff) {
          fail(`bad size ${h.width} x ${h.height}`);
        }
        if (h.width * h.height > MAX_PIXELS) fail(`image too large (${h.width} x ${h.height})`);
        const depths = DEPTHS[h.type];
        if (!depths) fail(`unknown colour type ${h.type}`);
        if (!depths.includes(h.depth)) fail(`bit depth ${h.depth} is not valid for colour type ${h.type}`);
        if (data[10] !== 0) fail(`unknown compression method ${data[10]}`);
        if (data[11] !== 0) fail(`unknown filter method ${data[11]}`);
        if (h.interlace > 1) fail(`unknown interlace method ${h.interlace}`);
        header = h;
        break;
      }
      case 'PLTE':
        if (length === 0 || length % 3 !== 0 || length > 768) fail(`bad PLTE length ${length}`);
        palette = data;
        break;
      case 'tRNS':
        trns = data;
        break;
      case 'IDAT':
        idat.push(data);
        break;
      case 'IEND':
        ended = true;
        break;
      default:
        // Ancillary chunks (lowercase first letter) are skipped; an unknown critical one is not.
        if (type.charCodeAt(0) < 97) fail(`unknown critical chunk ${type}`);
    }
    at = dataEnd + 4;
  }

  if (!header) fail('no IHDR chunk');
  if (!ended) fail('no IEND chunk (truncated file?)');
  if (idat.length === 0) fail('no IDAT chunk');
  const { width, height, depth, type, interlace } = header;
  if (type === 3 && !palette) fail('palette image without a PLTE chunk');

  const channels = CHANNELS[type]!;
  const bitsPerPixel = channels * depth;
  const bpp = Math.max(1, bitsPerPixel >> 3);
  // The passes that hold pixels (one for a plain image), and the filtered data they take.
  const passes: { x0: number; y0: number; dx: number; dy: number; passWidth: number; passHeight: number; rowBytes: number }[] = [];
  let expected = 0;
  for (const [x0, y0, dx, dy] of interlace ? ADAM7 : [[0, 0, 1, 1] as const]) {
    const passWidth = Math.ceil((width - x0) / dx);
    const passHeight = Math.ceil((height - y0) / dy);
    if (passWidth <= 0 || passHeight <= 0) continue;
    const rowBytes = Math.ceil((passWidth * bitsPerPixel) / 8);
    passes.push({ x0, y0, dx, dy, passWidth, passHeight, rowBytes });
    expected += passHeight * (1 + rowBytes);
  }

  let raw: Uint8Array;
  try {
    raw = inflateSync(concat(idat), { maxOutputLength: expected + EXTRA_DATA });
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === 'ERR_BUFFER_TOO_LARGE') {
      fail(`too much image data (more than ${expected + EXTRA_DATA} bytes for ${expected} bytes of rows)`);
    }
    return fail(`bad image data (${(error as Error).message})`);
  }
  if (raw.length < expected) fail(`image data too short (${raw.length} bytes for ${expected} bytes of rows)`);

  const out = new Uint8Array(width * height * 4);
  const convert = pixelReader(header, palette, trns, fail);

  let at = 0;
  for (const { x0, y0, dx, dy, passWidth, passHeight, rowBytes } of passes) {
    let prev: Uint8Array | null = null;
    for (let py = 0; py < passHeight; py++) {
      const filter = raw[at]!;
      const row = raw.subarray(at + 1, at + 1 + rowBytes);
      unfilter(filter, row, prev, bpp, fail);
      const y = y0 + py * dy;
      for (let px = 0; px < passWidth; px++) convert(row, px, out, (y * width + x0 + px * dx) * 4);
      prev = row;
      at += 1 + rowBytes;
    }
  }
  return { width, height, data: out };
}

function concat(parts: Uint8Array[]): Uint8Array {
  if (parts.length === 1) return parts[0]!;
  const total = parts.reduce((sum, p) => sum + p.length, 0);
  const out = new Uint8Array(total);
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.length;
  }
  return out;
}

/** Reverses a row's filter in place; `prev` is the previous row of the same pass, already unfiltered. */
function unfilter(
  filter: number,
  row: Uint8Array,
  prev: Uint8Array | null,
  bpp: number,
  fail: (message: string) => never,
): void {
  const n = row.length;
  switch (filter) {
    case 0:
      return;
    case 1:
      for (let i = bpp; i < n; i++) row[i] = (row[i]! + row[i - bpp]!) & 255;
      return;
    case 2:
      if (prev) for (let i = 0; i < n; i++) row[i] = (row[i]! + prev[i]!) & 255;
      return;
    case 3:
      for (let i = 0; i < n; i++) {
        const a = i >= bpp ? row[i - bpp]! : 0;
        const b = prev ? prev[i]! : 0;
        row[i] = (row[i]! + ((a + b) >> 1)) & 255;
      }
      return;
    case 4:
      for (let i = 0; i < n; i++) {
        const a = i >= bpp ? row[i - bpp]! : 0;
        const b = prev ? prev[i]! : 0;
        const c = prev && i >= bpp ? prev[i - bpp]! : 0;
        row[i] = (row[i]! + paeth(a, b, c)) & 255;
      }
      return;
    default:
      fail(`unknown row filter ${filter}`);
  }
}

/** Writes pixel `x` of an unfiltered row into `out` at byte `o` as RGBA8. */
type PixelReader = (row: Uint8Array, x: number, out: Uint8Array, o: number) => void;

function pixelReader(
  header: Header,
  palette: Uint8Array | null,
  trns: Uint8Array | null,
  fail: (message: string) => never,
): PixelReader {
  const { depth, type } = header;
  const max = (1 << depth) - 1;
  /** Sample `i` of a row at its full precision (packed bits, a byte or a big-endian 16-bit word). */
  const sample =
    depth === 16
      ? (row: Uint8Array, i: number) => (row[i * 2]! << 8) | row[i * 2 + 1]!
      : depth === 8
        ? (row: Uint8Array, i: number) => row[i]!
        : (row: Uint8Array, i: number) => {
            const bit = i * depth;
            return (row[bit >> 3]! >> (8 - depth - (bit & 7))) & max;
          };
  /** A full-precision sample brought to 8 bits: the high byte of 16, low depths scaled up. */
  const to8 = depth === 16 ? (v: number) => v >> 8 : depth === 8 ? (v: number) => v : (v: number) => (v * 255) / max;

  switch (type) {
    case 0: {
      const key = trns && trns.length >= 2 ? (trns[0]! << 8) | trns[1]! : -1;
      return (row, x, out, o) => {
        const v = sample(row, x);
        const g = to8(v);
        out[o] = g;
        out[o + 1] = g;
        out[o + 2] = g;
        out[o + 3] = v === key ? 0 : 255;
      };
    }
    case 2: {
      const key =
        trns && trns.length >= 6
          ? [(trns[0]! << 8) | trns[1]!, (trns[2]! << 8) | trns[3]!, (trns[4]! << 8) | trns[5]!]
          : null;
      return (row, x, out, o) => {
        const r = sample(row, x * 3);
        const g = sample(row, x * 3 + 1);
        const b = sample(row, x * 3 + 2);
        out[o] = to8(r);
        out[o + 1] = to8(g);
        out[o + 2] = to8(b);
        out[o + 3] = key && r === key[0] && g === key[1] && b === key[2] ? 0 : 255;
      };
    }
    case 3: {
      const plte = palette!;
      const entries = plte.length / 3;
      const alpha = new Uint8Array(entries).fill(255);
      if (trns) alpha.set(trns.subarray(0, entries));
      return (row, x, out, o) => {
        const index = sample(row, x);
        if (index >= entries) fail(`palette index ${index} out of range (${entries} colours)`);
        out[o] = plte[index * 3]!;
        out[o + 1] = plte[index * 3 + 1]!;
        out[o + 2] = plte[index * 3 + 2]!;
        out[o + 3] = alpha[index]!;
      };
    }
    case 4:
      return (row, x, out, o) => {
        const g = to8(sample(row, x * 2));
        out[o] = g;
        out[o + 1] = g;
        out[o + 2] = g;
        out[o + 3] = to8(sample(row, x * 2 + 1));
      };
    default:
      return (row, x, out, o) => {
        out[o] = to8(sample(row, x * 4));
        out[o + 1] = to8(sample(row, x * 4 + 1));
        out[o + 2] = to8(sample(row, x * 4 + 2));
        out[o + 3] = to8(sample(row, x * 4 + 3));
      };
  }
}

function chunk(type: string, data: Uint8Array): Buffer {
  const out = Buffer.alloc(12 + data.length);
  out.writeUInt32BE(data.length, 0);
  out.write(type, 4, 'latin1');
  out.set(data, 8);
  out.writeUInt32BE(crc32(out, 4, 8 + data.length), 8 + data.length);
  return out;
}

function checkImage(img: Rgba, what: string): void {
  const { width, height, data } = img;
  if (!Number.isInteger(width) || !Number.isInteger(height) || width < 0 || height < 0) {
    throw new Error(`${what}: bad size ${width} x ${height}`);
  }
  if (data.length !== width * height * 4) {
    throw new Error(`${what}: ${data.length} bytes of data for ${width} x ${height} pixels (expected ${width * height * 4})`);
  }
}

/**
 * Encodes an image as an 8-bit RGBA PNG (colour type 6, not interlaced, zlib level 9, no
 * ancillary chunks). Each row's filter is the one with the smallest sum of absolute differences
 * (ties go to the lower filter number), so the same image always gives the same bytes.
 */
export function encodePng(img: Rgba): Buffer {
  checkImage(img, 'encodePng');
  const { width, height, data } = img;
  if (width === 0 || height === 0) throw new Error(`encodePng: a PNG cannot be ${width} x ${height}`);
  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  const sums = [0, 0, 0, 0, 0];
  for (let y = 0; y < height; y++) {
    const row = y * stride;
    const up = row - stride;
    let none = 0;
    let sub = 0;
    let upSum = 0;
    let average = 0;
    let paethSum = 0;
    for (let i = 0; i < stride; i++) {
      const x = data[row + i]!;
      const a = i >= 4 ? data[row + i - 4]! : 0;
      const b = y > 0 ? data[up + i]! : 0;
      const c = y > 0 && i >= 4 ? data[up + i - 4]! : 0;
      none += signedSize(x);
      sub += signedSize((x - a) & 255);
      upSum += signedSize((x - b) & 255);
      average += signedSize((x - ((a + b) >> 1)) & 255);
      paethSum += signedSize((x - paeth(a, b, c)) & 255);
    }
    sums[0] = none;
    sums[1] = sub;
    sums[2] = upSum;
    sums[3] = average;
    sums[4] = paethSum;
    let best = 0;
    for (let f = 1; f < 5; f++) if (sums[f]! < sums[best]!) best = f;
    const at = y * (stride + 1);
    raw[at] = best;
    for (let i = 0; i < stride; i++) {
      const x = data[row + i]!;
      const a = i >= 4 ? data[row + i - 4]! : 0;
      const b = y > 0 ? data[up + i]! : 0;
      const c = y > 0 && i >= 4 ? data[up + i - 4]! : 0;
      const predictor = best === 0 ? 0 : best === 1 ? a : best === 2 ? b : best === 3 ? (a + b) >> 1 : paeth(a, b, c);
      raw[at + 1 + i] = (x - predictor) & 255;
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;
  return Buffer.concat([
    Buffer.from(SIGNATURE),
    chunk('IHDR', ihdr),
    chunk('IDAT', deflateSync(raw, { level: 9 })),
    chunk('IEND', new Uint8Array(0)),
  ]);
}

/** The size of a filtered byte read as a signed difference (0..128). */
function signedSize(v: number): number {
  return v < 128 ? v : 256 - v;
}

/** A transparent image (every byte 0). */
export function blank(width: number, height: number): Rgba {
  if (!Number.isInteger(width) || !Number.isInteger(height) || width < 0 || height < 0) {
    throw new Error(`blank: bad size ${width} x ${height}`);
  }
  return { width, height, data: new Uint8Array(width * height * 4) };
}

/** The `w` x `h` rectangle of `src` at (x, y); the part outside `src` is transparent. */
export function crop(src: Rgba, x: number, y: number, w: number, h: number): Rgba {
  const out = blank(w, h);
  blit(out, src, x, y, w, h, 0, 0);
  return out;
}

/**
 * Copies the `sw` x `sh` rectangle of `src` at (sx, sy) to `dst` at (dx, dy), pixels replaced
 * as they are (no blending). The rectangle is clipped to both images; `dst` may be `src`.
 */
export function blit(dst: Rgba, src: Rgba, sx: number, sy: number, sw: number, sh: number, dx: number, dy: number): void {
  checkImage(dst, 'blit');
  checkImage(src, 'blit');
  for (const v of [sx, sy, sw, sh, dx, dy]) if (!Number.isInteger(v)) throw new Error(`blit: ${v} is not an integer`);
  let w = sw;
  let h = sh;
  if (sx < 0) {
    dx -= sx;
    w += sx;
    sx = 0;
  }
  if (sy < 0) {
    dy -= sy;
    h += sy;
    sy = 0;
  }
  if (dx < 0) {
    sx -= dx;
    w += dx;
    dx = 0;
  }
  if (dy < 0) {
    sy -= dy;
    h += dy;
    dy = 0;
  }
  w = Math.min(w, src.width - sx, dst.width - dx);
  h = Math.min(h, src.height - sy, dst.height - dy);
  if (w <= 0 || h <= 0) return;
  // Copying row by row inside one buffer could read rows already overwritten: copy them first.
  const overlap =
    src.data.buffer === dst.data.buffer &&
    src.data.byteOffset < dst.data.byteOffset + dst.data.length &&
    dst.data.byteOffset < src.data.byteOffset + src.data.length;
  const from = overlap ? src.data.slice() : src.data;
  for (let row = 0; row < h; row++) {
    const s = ((sy + row) * src.width + sx) * 4;
    dst.data.set(from.subarray(s, s + w * 4), ((dy + row) * dst.width + dx) * 4);
  }
}

/** True when both images have the same size and the same bytes. */
export function sameImage(a: Rgba, b: Rgba): boolean {
  if (a.width !== b.width || a.height !== b.height || a.data.length !== b.data.length) return false;
  return Buffer.from(a.data.buffer, a.data.byteOffset, a.data.length).equals(
    Buffer.from(b.data.buffer, b.data.byteOffset, b.data.length),
  );
}

/** The SHA-1 (hex) of an image's width, height (32-bit big-endian each) and RGBA bytes. */
export function imageHash(img: Rgba): string {
  const size = Buffer.alloc(8);
  size.writeUInt32BE(img.width, 0);
  size.writeUInt32BE(img.height, 4);
  return createHash('sha1').update(size).update(img.data).digest('hex');
}
