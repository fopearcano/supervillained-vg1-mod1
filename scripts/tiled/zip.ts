/**
 * A small ZIP reader and writer for the Tiled tools (scripts/tiled/), with no dependency beyond
 * Node's built-ins. Plain ZIP only: entries stored (method 0) or deflated (method 8), no zip64,
 * no encryption. The writer is deterministic (a fixed date, fixed attributes), so the same entries
 * always give the same bytes; the reader is defensive (unsafe names, CRCs, size caps).
 */
import { closeSync, constants, lstatSync, mkdirSync, openSync, statSync, writeFileSync } from 'node:fs';
import { isAbsolute, join, relative, resolve, sep } from 'node:path';
import { deflateRawSync, inflateRawSync } from 'node:zlib';

/** One file of an archive: its path inside the archive ('/' separated) and its bytes. */
export interface ZipEntry {
  name: string;
  data: Uint8Array;
}

const SIG_LOCAL = 0x04034b50;
const SIG_CENTRAL = 0x02014b50;
const SIG_END = 0x06054b50;
const SIG_ZIP64_LOCATOR = 0x07064b50;
const LOCAL_SIZE = 30;
const CENTRAL_SIZE = 46;
const END_SIZE = 22;
const FLAG_ENCRYPTED = 0x0001;
const FLAG_UTF8 = 0x0800;
const METHOD_STORED = 0;
const METHOD_DEFLATE = 8;
const MAX_16 = 0xffff;
const MAX_32 = 0xffffffff;
/** Version made by: host 3 (unix), spec 2.0. */
const MADE_BY = (3 << 8) | 20;
/** External attributes: a regular file, rw-r--r--. */
const FILE_ATTRS = (0o100644 << 16) >>> 0;
const HOST_UNIX = 3;
const UNIX_TYPE_MASK = 0o170000;
const UNIX_DIR = 0o040000;
const UNIX_SYMLINK = 0o120000;
const DOS_DIR = 0x10;
const UNICODE_PATH_EXTRA = 0x7075;
const DEFAULT_MAX_TOTAL = 512 * 1024 * 1024;
const DEFAULT_MAX_ENTRIES = 20000;

/** Names of the compression methods other tools use, for the error that refuses them. */
const METHOD_NAMES: Record<number, string> = {
  1: 'shrink',
  6: 'implode',
  9: 'deflate64',
  12: 'bzip2',
  14: 'lzma',
  93: 'zstd',
  95: 'xz',
  98: 'ppmd',
  99: 'AES encryption',
};

/** Bytes 0x80-0xFF of code page 437, the encoding of old names without the UTF-8 flag. */
const CP437_HIGH =
  'ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐' +
  '└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■ ';

// ignoreBOM keeps a leading U+FEFF, which is part of a name (TextDecoder drops it by default).
const UTF8 = new TextDecoder('utf-8', { ignoreBOM: true });
const UTF8_STRICT = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true });

let crcTable: Uint32Array | null = null;

/** The CRC-32 table (polynomial 0xEDB88320), built on first use. */
function crcTableOf(): Uint32Array {
  if (crcTable) return crcTable;
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  crcTable = t;
  return t;
}

/** The CRC-32 of the bytes, as ZIP (and PNG, gzip) use it: an unsigned 32-bit number. */
export function crc32(data: Uint8Array): number {
  const t = crcTableOf();
  let c = 0xffffffff;
  for (let i = 0; i < data.length; i++) c = t[(c ^ data[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

/** An entry name as it shows in an error. */
function shown(name: string): string {
  return JSON.stringify(name);
}

/** A checked entry name: the '/' separated path, and whether the name ends with '/' (a folder). */
interface SafeName {
  path: string;
  dir: boolean;
}

/**
 * Normalises an entry name (backslashes to '/', '.' and empty segments dropped) and throws,
 * naming the entry, when it is unsafe: empty, absolute, with a drive letter, a '..' segment or a NUL.
 */
function safeName(raw: string): SafeName {
  const name = raw.replace(/\\/g, '/');
  const unsafe = (why: string): Error => new Error(`zip: unsafe entry name ${shown(raw)}: ${why}`);
  if (name === '') throw unsafe('the name is empty');
  if (name.includes('\0')) throw unsafe('it contains a NUL character');
  if (name.startsWith('/')) throw unsafe('it is an absolute path');
  if (/^[A-Za-z]:/.test(name)) throw unsafe('it starts with a drive letter');
  const segments = name.split('/').filter((s) => s !== '' && s !== '.');
  if (segments.includes('..')) throw unsafe("it has a '..' segment");
  const dir = name.endsWith('/');
  if (segments.length === 0 && !dir) throw unsafe('the name is empty');
  return { path: segments.join('/'), dir };
}

/**
 * Throws on a duplicate path, or on a path that is a file for one entry and a folder on the way for
 * another ('maps' and 'maps/a.tmx'): no file system can hold both. Sorted with '/' as the lowest
 * character (checked paths hold no NUL), a file comes right before the paths inside it, so one pass
 * over neighbours finds both, in time linear in the names (no set of every folder prefix; and a Set of
 * long names is slow: V8 hashes strings over 16K characters by their length alone). With `clashes`
 * false, only duplicates are refused.
 */
function checkPaths(paths: string[], clashes = true): void {
  // split/join gives flat strings, which sort fast (a regex replace leaves slow ropes on long names).
  const keys = paths.map((p) => p.split('/').join('\0')).sort();
  const path = (key: string): string => shown(key.split('\0').join('/'));
  for (let i = 1; i < keys.length; i++) {
    const prev = keys[i - 1];
    if (keys[i] === prev) throw new Error(`zip: duplicate entry ${path(prev)}`);
    if (clashes && keys[i].startsWith(`${prev}\0`)) {
      throw new Error(`zip: entry ${path(prev)} is a file, but ${path(keys[i])} needs it as a folder`);
    }
  }
}

/** Files other systems leave in archives: macOS resource forks (__MACOSX/) and Finder's .DS_Store. */
function isJunk(path: string): boolean {
  if (path === '__MACOSX' || path.startsWith('__MACOSX/')) return true;
  return path.slice(path.lastIndexOf('/') + 1) === '.DS_Store';
}

/** A date as MS-DOS time and date fields (local time, 2 s steps, clamped to 1980-2107). */
function dosStamp(when: Date): { time: number; date: number } {
  if (Number.isNaN(when.getTime())) throw new Error('zip: invalid date');
  let y = when.getFullYear();
  let mo = when.getMonth() + 1;
  let d = when.getDate();
  let h = when.getHours();
  let mi = when.getMinutes();
  let s = when.getSeconds();
  if (y < 1980) [y, mo, d, h, mi, s] = [1980, 1, 1, 0, 0, 0];
  else if (y > 2107) [y, mo, d, h, mi, s] = [2107, 12, 31, 23, 59, 58];
  return { time: (h << 11) | (mi << 5) | (s >> 1), date: ((y - 1980) << 9) | (mo << 5) | d };
}

/**
 * Writes a ZIP archive of the entries, in the given order. Each entry is deflated (level 9) unless
 * storing it is smaller; names are UTF-8 (flag bit 11), normalised to '/' separators; every entry
 * carries the same date (default 2026-01-01 00:00, local DOS time) and unix permissions 0644, so the
 * same entries always give the same bytes. Folders are implied by the paths (no folder entries).
 * Throws on an unsafe or duplicate name, a folder name (ending with '/'), a path that is both a file
 * and a folder of another entry, or anything needing zip64.
 */
export function writeZip(entries: ZipEntry[], opts: { date?: Date } = {}): Buffer {
  const stamp = dosStamp(opts.date ?? new Date(2026, 0, 1, 0, 0, 0));
  if (entries.length >= MAX_16) {
    throw new Error(`zip: ${entries.length} entries would need zip64, which is not supported`);
  }
  const paths = entries.map((entry) => {
    const { path, dir } = safeName(entry.name);
    if (dir) throw new Error(`zip: entry ${shown(entry.name)} is a folder name (folders are implied by file paths)`);
    return path;
  });
  checkPaths(paths);
  const parts: Uint8Array[] = [];
  const centrals: Buffer[] = [];
  let offset = 0;
  for (const [i, entry] of entries.entries()) {
    const path = paths[i];
    const name = Buffer.from(path, 'utf8');
    if (name.length > MAX_16) throw new Error(`zip: entry name ${shown(path)} is too long`);
    const size = entry.data.length;
    if (size >= MAX_32 || offset >= MAX_32) {
      throw new Error(`zip: entry ${shown(path)} would need zip64, which is not supported`);
    }
    const deflated = deflateRawSync(entry.data, { level: 9 });
    const stored = deflated.length >= size;
    const body = stored ? entry.data : deflated;
    const method = stored ? METHOD_STORED : METHOD_DEFLATE;
    const needed = stored ? 10 : 20;
    const crc = crc32(entry.data);

    const local = Buffer.alloc(LOCAL_SIZE + name.length);
    local.writeUInt32LE(SIG_LOCAL, 0);
    local.writeUInt16LE(needed, 4);
    local.writeUInt16LE(FLAG_UTF8, 6);
    local.writeUInt16LE(method, 8);
    local.writeUInt16LE(stamp.time, 10);
    local.writeUInt16LE(stamp.date, 12);
    local.writeUInt32LE(crc, 14);
    local.writeUInt32LE(body.length, 18);
    local.writeUInt32LE(size, 22);
    local.writeUInt16LE(name.length, 26);
    local.writeUInt16LE(0, 28);
    name.copy(local, LOCAL_SIZE);

    const central = Buffer.alloc(CENTRAL_SIZE + name.length);
    central.writeUInt32LE(SIG_CENTRAL, 0);
    central.writeUInt16LE(MADE_BY, 4);
    central.writeUInt16LE(needed, 6);
    central.writeUInt16LE(FLAG_UTF8, 8);
    central.writeUInt16LE(method, 10);
    central.writeUInt16LE(stamp.time, 12);
    central.writeUInt16LE(stamp.date, 14);
    central.writeUInt32LE(crc, 16);
    central.writeUInt32LE(body.length, 20);
    central.writeUInt32LE(size, 24);
    central.writeUInt16LE(name.length, 28);
    // Extra field length, comment length, disk number, internal attributes: all 0.
    central.writeUInt32LE(FILE_ATTRS, 38);
    central.writeUInt32LE(offset, 42);
    name.copy(central, CENTRAL_SIZE);

    parts.push(local, body);
    centrals.push(central);
    offset += local.length + body.length;
  }
  const cdSize = centrals.reduce((sum, c) => sum + c.length, 0);
  if (offset >= MAX_32 || cdSize >= MAX_32) {
    throw new Error('zip: the archive would need zip64, which is not supported');
  }
  const end = Buffer.alloc(END_SIZE);
  end.writeUInt32LE(SIG_END, 0);
  end.writeUInt16LE(entries.length, 8);
  end.writeUInt16LE(entries.length, 10);
  end.writeUInt32LE(cdSize, 12);
  end.writeUInt32LE(offset, 16);
  return Buffer.concat([...parts, ...centrals, end]);
}

/** The name stored in an Info-ZIP Unicode Path extra field (0x7075), if it matches the raw name. */
function unicodePath(raw: Uint8Array, extra: Uint8Array): string | null {
  const v = new DataView(extra.buffer, extra.byteOffset, extra.byteLength);
  for (let p = 0; p + 4 <= extra.length; ) {
    const id = v.getUint16(p, true);
    const len = v.getUint16(p + 2, true);
    const body = p + 4;
    if (body + len > extra.length) break;
    if (id === UNICODE_PATH_EXTRA && len >= 5 && extra[body] === 1 && v.getUint32(body + 1, true) === crc32(raw)) {
      try {
        return UTF8_STRICT.decode(extra.subarray(body + 5, body + len));
      } catch {
        return null;
      }
    }
    p = body + len;
  }
  return null;
}

/**
 * An entry name: UTF-8 when flag bit 11 says so, else the Unicode Path extra field, else UTF-8
 * when the bytes are valid UTF-8 (Info-ZIP on Linux, macOS), else code page 437.
 */
function decodeName(raw: Uint8Array, flags: number, extra: Uint8Array): string {
  if (flags & FLAG_UTF8) return UTF8.decode(raw);
  const unicode = unicodePath(raw, extra);
  if (unicode !== null) return unicode;
  try {
    return UTF8_STRICT.decode(raw);
  } catch {
    let s = '';
    for (const b of raw) s += b < 0x80 ? String.fromCharCode(b) : CP437_HIGH[b - 0x80];
    return s;
  }
}

/** A central directory record, as much of it as the reader uses. */
interface CentralRecord {
  name: string;
  flags: number;
  method: number;
  crc: number;
  csize: number;
  usize: number;
  localOffset: number;
  /** A folder by its attributes (unix mode, or the MS-DOS folder bit) even without a trailing '/'. */
  dirAttrs: boolean;
  symlink: boolean;
}

/**
 * The offset of the end of central directory record, searched back past a trailing comment: the
 * earliest signature whose comment ends exactly at the end of the file (a copy of the signature
 * inside the comment is part of the comment), else the last one whose comment fits in the file.
 */
function findEnd(v: DataView): number {
  const last = v.byteLength - END_SIZE;
  const first = Math.max(0, last - MAX_16);
  let exact = -1;
  let fits = -1;
  for (let p = last; p >= first; p--) {
    if (v.getUint32(p, true) !== SIG_END) continue;
    const stop = p + END_SIZE + v.getUint16(p + 20, true);
    if (stop === v.byteLength) exact = p;
    else if (stop < v.byteLength && fits === -1) fits = p;
  }
  if (exact !== -1) return exact;
  if (fits !== -1) return fits;
  throw new Error('zip: not a zip archive (no end of central directory record)');
}

/** A cap given in the options: the default when missing, else a number of 0 or more (Infinity: none). */
function capOf(value: number | undefined, fallback: number, what: string): number {
  if (value === undefined) return fallback;
  if (typeof value !== 'number' || Number.isNaN(value) || value < 0) {
    throw new Error(`zip: ${what} must be 0 or more (got ${String(value)})`);
  }
  return value;
}

/** Inflates raw deflate data, refusing more output than the declared size. */
function inflate(raw: Uint8Array, size: number, name: string): Uint8Array {
  let out: Buffer;
  try {
    out = inflateRawSync(raw, { maxOutputLength: Math.max(1, size) });
  } catch (err) {
    if ((err as { code?: string }).code === 'ERR_BUFFER_TOO_LARGE') {
      throw new Error(`zip: entry ${shown(name)} inflates to more than its declared ${size} bytes`);
    }
    throw new Error(`zip: entry ${shown(name)} has corrupt deflate data (${(err as Error).message})`);
  }
  // A small result may sit in Node's shared buffer pool: copy it out then.
  return out.byteLength === out.buffer.byteLength ? new Uint8Array(out.buffer, out.byteOffset, out.length) : new Uint8Array(out);
}

/**
 * Reads a ZIP archive through its end of central directory record and central directory (sizes
 * and CRCs from there, so entries written with data descriptors read too). Returns the files in
 * archive order, with names normalised to '/' and checked; folder entries, __MACOSX/ and .DS_Store
 * are skipped. Throws on unsafe or duplicate names, encrypted entries, zip64, methods other than
 * stored and deflate, CRC or size mismatches, more than `maxEntries` entries (default 20000) or more
 * than `maxTotal` uncompressed bytes (default 512 MB; checked on the declared sizes before
 * inflating anything, and on the actual sizes after).
 */
export function readZip(buf: Uint8Array, opts: { maxTotal?: number; maxEntries?: number } = {}): ZipEntry[] {
  const maxTotal = capOf(opts.maxTotal, DEFAULT_MAX_TOTAL, 'maxTotal');
  const maxEntries = capOf(opts.maxEntries, DEFAULT_MAX_ENTRIES, 'maxEntries');
  const v = new DataView(buf.buffer, buf.byteOffset, buf.byteLength);
  const end = findEnd(v);
  const disk = v.getUint16(end + 4, true);
  const cdDisk = v.getUint16(end + 6, true);
  const onDisk = v.getUint16(end + 8, true);
  const count = v.getUint16(end + 10, true);
  const cdSize = v.getUint32(end + 12, true);
  const cdOffset = v.getUint32(end + 16, true);
  const locator = end >= 20 && v.getUint32(end - 20, true) === SIG_ZIP64_LOCATOR;
  if (locator || cdSize === MAX_32 || cdOffset === MAX_32) {
    throw new Error('zip: zip64 archives are not supported');
  }
  if (disk !== 0 || cdDisk !== 0 || onDisk !== count) {
    throw new Error('zip: split (multi-volume) archives are not supported');
  }
  if (count > maxEntries) {
    throw new Error(`zip: the archive has ${count} entries, more than the limit of ${maxEntries} (maxEntries)`);
  }
  // Bytes before the archive (a self-extractor stub) shift every offset by the same amount.
  const base = end - cdSize - cdOffset;
  if (base < 0) throw new Error('zip: corrupt archive (the central directory does not fit before its end record)');
  const cdStart = cdOffset + base;

  const records: CentralRecord[] = [];
  let q = cdStart;
  for (let i = 0; i < count; i++) {
    if (q + CENTRAL_SIZE > end || v.getUint32(q, true) !== SIG_CENTRAL) {
      throw new Error(`zip: corrupt central directory (record ${i + 1} of ${count})`);
    }
    const host = v.getUint8(q + 5);
    const nameLen = v.getUint16(q + 28, true);
    const extraLen = v.getUint16(q + 30, true);
    const commentLen = v.getUint16(q + 32, true);
    const attrs = v.getUint32(q + 38, true);
    const next = q + CENTRAL_SIZE + nameLen + extraLen + commentLen;
    if (next > end) throw new Error(`zip: corrupt central directory (record ${i + 1} of ${count})`);
    const raw = buf.subarray(q + CENTRAL_SIZE, q + CENTRAL_SIZE + nameLen);
    const extra = buf.subarray(q + CENTRAL_SIZE + nameLen, q + CENTRAL_SIZE + nameLen + extraLen);
    const flags = v.getUint16(q + 8, true);
    const usize = v.getUint32(q + 24, true);
    const unixMode = host === HOST_UNIX ? attrs >>> 16 : 0;
    const unixType = unixMode & UNIX_TYPE_MASK;
    records.push({
      name: decodeName(raw, flags, extra),
      flags,
      method: v.getUint16(q + 10, true),
      crc: v.getUint32(q + 16, true),
      csize: v.getUint32(q + 20, true),
      usize,
      localOffset: v.getUint32(q + 42, true),
      // The unix mode when there is one, else the MS-DOS folder bit (as Info-ZIP unzip reads them).
      dirAttrs: usize === 0 && (unixMode !== 0 ? unixType === UNIX_DIR : (attrs & DOS_DIR) !== 0),
      symlink: unixType === UNIX_SYMLINK,
    });
    q = next;
  }

  // Check every name and entry first, and the declared sizes, before inflating anything.
  const kept: { path: string; record: CentralRecord }[] = [];
  let declared = 0;
  for (const record of records) {
    const { path, dir } = safeName(record.name);
    if (dir || record.dirAttrs || isJunk(path)) continue;
    const name = shown(record.name);
    if (record.flags & FLAG_ENCRYPTED) throw new Error(`zip: entry ${name} is encrypted, which is not supported`);
    if (record.method !== METHOD_STORED && record.method !== METHOD_DEFLATE) {
      const what = METHOD_NAMES[record.method] ? ` (${METHOD_NAMES[record.method]})` : '';
      throw new Error(
        `zip: entry ${name} uses compression method ${record.method}${what}; only stored (0) and deflate (8) are supported`,
      );
    }
    if (record.csize === MAX_32 || record.usize === MAX_32 || record.localOffset === MAX_32) {
      throw new Error(`zip: entry ${name} uses zip64, which is not supported`);
    }
    if (record.symlink) throw new Error(`zip: entry ${name} is a symbolic link, which is not supported`);
    declared += record.usize;
    if (declared > maxTotal) {
      throw new Error(`zip: the files take more than ${maxTotal} bytes uncompressed (maxTotal)`);
    }
    kept.push({ path, record });
  }
  checkPaths(
    kept.map((k) => k.path),
    false,
  );

  const out: ZipEntry[] = [];
  let total = 0;
  for (const { path, record } of kept) {
    const at = record.localOffset + base;
    if (at + LOCAL_SIZE > cdStart || v.getUint32(at, true) !== SIG_LOCAL) {
      throw new Error(`zip: entry ${shown(record.name)} has no local header at offset ${at}`);
    }
    const start = at + LOCAL_SIZE + v.getUint16(at + 26, true) + v.getUint16(at + 28, true);
    const stop = start + record.csize;
    if (stop > cdStart) throw new Error(`zip: entry ${shown(record.name)} runs past the end of the file data`);
    const raw = buf.subarray(start, stop);
    let data: Uint8Array;
    if (record.method === METHOD_STORED) {
      if (record.csize !== record.usize) {
        throw new Error(`zip: stored entry ${shown(record.name)} has different compressed and uncompressed sizes`);
      }
      data = new Uint8Array(raw);
    } else {
      data = inflate(raw, record.usize, record.name);
    }
    if (data.length !== record.usize) {
      throw new Error(`zip: entry ${shown(record.name)} is ${data.length} bytes, not the declared ${record.usize}`);
    }
    total += data.length;
    if (total > maxTotal) throw new Error(`zip: the files take more than ${maxTotal} bytes uncompressed (maxTotal)`);
    if (crc32(data) !== record.crc) throw new Error(`zip: CRC mismatch in entry ${shown(record.name)} (damaged archive)`);
    out.push({ name: path, data });
  }
  return out;
}

/**
 * The way to an entry's file under `root`: refuses (throws, naming the entry) a path resolving
 * outside `root`, a symbolic link or a non-folder among the folders on the way, and a link or a
 * non-file as the file itself. With `create`, makes the missing folders; without, only checks
 * (nothing exists below a missing folder). Returns the file's absolute path.
 */
function wayTo(root: string, path: string, name: string, create: boolean): string {
  const segments = path.split('/');
  const target = join(root, ...segments);
  const rel = relative(root, target);
  if (rel === '' || rel === '..' || rel.startsWith(`..${sep}`) || isAbsolute(rel)) {
    throw new Error(`zip: refusing to write ${shown(name)} outside ${root}`);
  }
  let at = root;
  for (const segment of segments.slice(0, -1)) {
    at = join(at, segment);
    const st = lstatSync(at, { throwIfNoEntry: false });
    if (st?.isSymbolicLink()) throw new Error(`zip: refusing to write ${shown(name)} through the symbolic link ${at}`);
    if (st && !st.isDirectory()) throw new Error(`zip: cannot write ${shown(name)}: ${at} is not a folder`);
    if (!st) {
      if (!create) return target;
      mkdirSync(at);
    }
  }
  const st = lstatSync(target, { throwIfNoEntry: false });
  if (st?.isSymbolicLink()) throw new Error(`zip: refusing to write ${shown(name)} through the symbolic link ${target}`);
  if (st && !st.isFile()) throw new Error(`zip: cannot write ${shown(name)}: ${target} is not a file`);
  return target;
}

/**
 * Writes the entries as files under `destDir` (created if missing, folders too) and returns the
 * absolute paths written, in order. Refuses (throws, naming the entry) an unsafe or duplicate name,
 * a folder name, a path that is both a file and a folder of another entry, any path resolving
 * outside `destDir`, and writing through a symbolic link: a link as one of the folders on the way,
 * or as the file itself. Every entry is checked, against the others and what is already on disk,
 * before anything is written.
 */
export function extractZip(entries: ZipEntry[], destDir: string): string[] {
  const root = resolve(destDir);
  const plan = entries.map((entry) => {
    const { path, dir } = safeName(entry.name);
    if (dir) throw new Error(`zip: entry ${shown(entry.name)} is a folder name, not a file`);
    return { path, name: entry.name, data: entry.data };
  });
  checkPaths(plan.map((p) => p.path));
  // destDir itself may be a link to a folder (the caller chose it); it must be a folder.
  const top = statSync(root, { throwIfNoEntry: false });
  if (top && !top.isDirectory()) throw new Error(`zip: cannot extract into ${root}: it is not a folder`);
  if (top) for (const { path, name } of plan) wayTo(root, path, name, false);
  mkdirSync(root, { recursive: true });
  const written: string[] = [];
  for (const { path, name, data } of plan) {
    const target = wayTo(root, path, name, true);
    // O_NOFOLLOW (where the system has it) also refuses a link that appeared since the check.
    const flags = constants.O_WRONLY | constants.O_CREAT | constants.O_TRUNC | (constants.O_NOFOLLOW ?? 0);
    const fd = openSync(target, flags, 0o644);
    try {
      writeFileSync(fd, data);
    } finally {
      closeSync(fd);
    }
    written.push(target);
  }
  return written;
}
