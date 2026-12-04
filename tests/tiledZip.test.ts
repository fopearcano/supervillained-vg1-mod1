import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { isAbsolute, join } from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { crc32, extractZip, readZip, writeZip, type ZipEntry } from '../scripts/tiled/zip';

const text = (s: string): Uint8Array => new TextEncoder().encode(s);
const str = (b: Uint8Array): string => new TextDecoder().decode(b);
const fixture = (lines: string[]): Buffer => Buffer.from(lines.join(''), 'base64');

/** Info-ZIP 3.0 (`zip -r -z`, Linux): a folder entry, stored and deflated files, UT/ux extra fields,
 * a UTF-8 name without the UTF-8 flag, and an archive comment ("SV fixture"). */
const INFOZIP = fixture([
  'UEsDBAoAAAAAAJyWhF0AAAAAAAAAAAAAAAAFABwAbWFwcy9VVAkAAwgME2sIDBNrdXgLAAEEAAAAAAQAAAAAUEsDBAoAAAAA',
  'AJyWhF2Iqy8vBQAAAAUAAAAOABwAbWFwcy9jYWbDqS50eHRVVAkAAwgME2sIDBNrdXgLAAEEAAAAAAQAAAAAY2FmZQpQSwME',
  'CgAAAAAAnJaEXXp6b+0DAAAAAwAAAA0AHABtYXBzL3RpbnkudHh0VVQJAAMIDBNrCAwTa3V4CwABBAAAAAAEAAAAAGhpClBL',
  'AwQUAAAACACcloRd+M+ZyHYAAABvAQAADwAcAG1hcHMvbGV2ZWwxLnRteFVUCQADCAwTawgME2t1eAsAAQQAAAAABAAAAACz',
  'sa/IzVEoSy0qzszPs1Uy1DNQUkjNS85PycxLt1UKDXHTtVCyt+OyyU0sQFZloaSQX5SZmleSWAIWySzOz00tKcpMVlIoz0wp',
  'ybBVMlFSyEjNTM8oATGBBpRk5qQqpGemAHUr6aPwjdD4xmj84aFeHxiCdlwAUEsBAh4DCgAAAAAAnJaEXQAAAAAAAAAAAAAA',
  'AAUAGAAAAAAAAAAQAO1BAAAAAG1hcHMvVVQFAAMIDBNrdXgLAAEEAAAAAAQAAAAAUEsBAh4DCgAAAAAAnJaEXYirLy8FAAAA',
  'BQAAAA4AGAAAAAAAAQAAAKSBPwAAAG1hcHMvY2Fmw6kudHh0VVQFAAMIDBNrdXgLAAEEAAAAAAQAAAAAUEsBAh4DCgAAAAAA',
  'nJaEXXp6b+0DAAAAAwAAAA0AGAAAAAAAAQAAAKSBjAAAAG1hcHMvdGlueS50eHRVVAUAAwgME2t1eAsAAQQAAAAABAAAAABQ',
  'SwECHgMUAAAACACcloRd+M+ZyHYAAABvAQAADwAYAAAAAAABAAAApIHWAAAAbWFwcy9sZXZlbDEudG14VVQFAAMIDBNrdXgL',
  'AAEEAAAAAAQAAAAAUEsFBgAAAAAEAAQARwEAAJUBAAAKAFNWIGZpeHR1cmU=',
]);

/** Python zipfile writing to a non-seekable stream: every entry has a data descriptor (sizes 0 in
 * the local headers), one stored; a UTF-8 name with flag bit 11; a name with a backslash. */
const PYTHON_DD = fixture([
  'UEsDBBQACAAIAABgwVoAAAAAAAAAAAAAAAASAAAAdGlsZXNldC9ncm91bmQudHN4s7GvyM1RKEstKs7Mz7NVMtQzUFJIzUvO',
  'T8nMS7dVCg1x07VQsrfjsinJzEktTi1RyEvMTbVVSi/KL81LUVIAiZZnppRk2CoZG0G4GamZ6RklQJPMlKDaFDJTbJUMlPSR',
  'uYaoXCNUrjEq1wSVawrm6kNdZMcFAFBLBwgvFOpTdgAAAMMAAABQSwMEFAAICAgAAGDBWgAAAAAAAAAAAAAAAA8AAABub3Rl',
  'cy/DvGJlci50eHQrTUot4gIAUEsHCItc/9UHAAAABQAAAFBLAwQUAAgACAAAYMFaAAAAAAAAAAAAAAAADAAAAG1hcHNcd2lu',
  'LnRteLPJTSzQt+MCAFBLBwgDAakbCQAAAAcAAABQSwMEFAAIAAAAAGDBWgAAAAAAAAAAAAAAAAcAAAByYXcuYmluAAECAwQF',
  'BlBLBwj5CVitBwAAAAcAAABQSwECFAMUAAgACAAAYMFaLxTqU3YAAADDAAAAEgAAAAAAAAAAAAAApIEAAAAAdGlsZXNldC9n',
  'cm91bmQudHN4UEsBAhQDFAAICAgAAGDBWotc/9UHAAAABQAAAA8AAAAAAAAAAAAAAKSBtgAAAG5vdGVzL8O8YmVyLnR4dFBL',
  'AQIUAxQACAAIAABgwVoDAakbCQAAAAcAAAAMAAAAAAAAAAAAAACkgfoAAABtYXBzXHdpbi50bXhQSwECFAMUAAgAAAAAYMFa',
  '+QlYrQcAAAAHAAAABwAAAAAAAAAAAAAApIE9AQAAcmF3LmJpblBLBQYAAAAABAAEAOwAAAB5AQAAAAA=',
]);

/** macOS-like (Archive Utility): data descriptors, folder entries, __MACOSX/ resource forks and
 * .DS_Store files around one real file. */
const MACOS = fixture([
  'UEsDBBQACAAAAABgwVoAAAAAAAAAAAAAAAAFAAAAbWFwcy9QSwcIAAAAAAAAAAAAAAAAUEsDBBQACAAIAABgwVoAAAAAAAAA',
  'AAAAAAAKAAAAbWFwcy9hLnRteLPJTSxQKEstKs7Mz7NVMtSzUNK347IhWhAAUEsHCMeq4lIaAAAAPwAAAFBLAwQUAAgACAAA',
  'YMFaAAAAAAAAAAAAAAAADgAAAG1hcHMvLkRTX1N0b3JlY2BgYHQqTTFkwAEAUEsHCO2vw3cMAAAAIAAAAFBLAwQUAAgAAAAA',
  'YMFaAAAAAAAAAAAAAAAACQAAAF9fTUFDT1NYL1BLBwgAAAAAAAAAAAAAAABQSwMEFAAIAAAAAGDBWgAAAAAAAAAAAAAAAA4A',
  'AABfX01BQ09TWC9tYXBzL1BLBwgAAAAAAAAAAAAAAABQSwMEFAAIAAgAAGDBWgAAAAAAAAAAAAAAABUAAABfX01BQ09TWC9t',
  'YXBzLy5fYS50bXhjYBVjZ2BiYPBNTFbwD1aIUIACBjQAAFBLBwiJQaCkFwAAACgAAABQSwMEFAAIAAgAAGDBWgAAAAAAAAAA',
  'AAAAAAkAAAAuRFNfU3RvcmVjYGBgdCpNMWTAAQBQSwcI7a/DdwwAAAAgAAAAUEsBAhQDFAAIAAAAAGDBWgAAAAAAAAAAAAAA',
  'AAUAAAAAAAAAAAAQAO1BAAAAAG1hcHMvUEsBAhQDFAAIAAgAAGDBWseq4lIaAAAAPwAAAAoAAAAAAAAAAAAAAKSBMwAAAG1h',
  'cHMvYS50bXhQSwECFAMUAAgACAAAYMFa7a/DdwwAAAAgAAAADgAAAAAAAAAAAAAApIGFAAAAbWFwcy8uRFNfU3RvcmVQSwEC',
  'FAMUAAgAAAAAYMFaAAAAAAAAAAAAAAAACQAAAAAAAAAAABAA7UHNAAAAX19NQUNPU1gvUEsBAhQDFAAIAAAAAGDBWgAAAAAA',
  'AAAAAAAAAA4AAAAAAAAAAAAQAO1BBAEAAF9fTUFDT1NYL21hcHMvUEsBAhQDFAAIAAgAAGDBWolBoKQXAAAAKAAAABUAAAAA',
  'AAAAAAAAAKSBQAEAAF9fTUFDT1NYL21hcHMvLl9hLnRteFBLAQIUAxQACAAIAABgwVrtr8N3DAAAACAAAAAJAAAAAAAAAAAA',
  'AACkgZoBAAAuRFNfU3RvcmVQSwUGAAAAAAcABwCUAQAA3QEAAAAA',
]);

/** Legacy names (Python zipfile, bytes patched): 'maps/??.txt' with an Info-ZIP Unicode Path extra
 * field naming it 'maps/地図.txt', and 'maps/caf\x82.txt' in code page 437, neither flagged UTF-8. */
const LEGACY_NAMES = fixture([
  'UEsDBBQAAAAAAABgwVo9wfduBAAAAAQAAAALABgAbWFwcy8/Py50eHR1cBQAATvdrVBtYXBzL+WcsOWbsy50eHRtYXAKUEsD',
  'BBQAAAAAAABgwVqIqy8vBQAAAAUAAAANAAAAbWFwcy9jYWaCLnR4dGNhZmUKUEsBAhQDFAAAAAAAAGDBWj3B924EAAAABAAA',
  'AAsAGAAAAAAAAAAAAKSBAAAAAG1hcHMvPz8udHh0dXAUAAE73a1QbWFwcy/lnLDlm7MudHh0UEsBAhQDFAAAAAAAAGDBWoir',
  'Ly8FAAAABQAAAA0AAAAAAAAAAAAAAKSBRQAAAG1hcHMvY2Fmgi50eHRQSwUGAAAAAAIAAgCMAAAAdQAAAAAA',
]);

/** Info-ZIP `zip -fz`: a zip64 archive (zip64 end record and locator). */
const ZIP64 = fixture([
  'UEsDBC0AAAAAAKiWhF3q40/t//////////8FABQAYS50eHQBABAADAAAAAAAAAAMAAAAAAAAAGhlbGxvIHppcDY0ClBLAQIe',
  'Ay0AAAAAAKiWhF3q40/tDAAAAP////8FAAwAAAAAAAEAAACkgQAAAABhLnR4dAEACAAMAAAAAAAAAFBLBgYsAAAAAAAAAB4D',
  'LQAAAAAAAAAAAAEAAAAAAAAAAQAAAAAAAAA/AAAAAAAAAEMAAAAAAAAAUEsGBwAAAACCAAAAAAAAAAEAAABQSwUGAAAAAAEA',
  'AQA/AAAA/////wAA',
]);

/** The central directory records of an archive written by writeZip (no comment). */
function records(buf: Buffer) {
  const end = buf.length - 22;
  expect(buf.readUInt32LE(end)).toBe(0x06054b50);
  const out = [];
  let at = buf.readUInt32LE(end + 16);
  for (let i = 0; i < buf.readUInt16LE(end + 10); i++) {
    expect(buf.readUInt32LE(at)).toBe(0x02014b50);
    const nameLen = buf.readUInt16LE(at + 28);
    out.push({
      at,
      name: buf.toString('utf8', at + 46, at + 46 + nameLen),
      madeBy: buf.readUInt16LE(at + 4),
      flags: buf.readUInt16LE(at + 8),
      method: buf.readUInt16LE(at + 10),
      time: buf.readUInt16LE(at + 12),
      date: buf.readUInt16LE(at + 14),
      attrs: buf.readUInt32LE(at + 38),
      local: buf.readUInt32LE(at + 42),
    });
    at += 46 + nameLen + buf.readUInt16LE(at + 30) + buf.readUInt16LE(at + 32);
  }
  return out;
}

/** Replaces every occurrence of `from` by `to` (same byte length) in the archive's bytes. */
function patchBytes(buf: Buffer, from: string, to: string): Buffer {
  const a = Buffer.from(from, 'utf8');
  const b = Buffer.from(to, 'utf8');
  expect(b.length).toBe(a.length);
  const out = Buffer.from(buf);
  let n = 0;
  for (let p = out.indexOf(a); p !== -1; p = out.indexOf(a, p + a.length)) {
    b.copy(out, p);
    n++;
  }
  expect(n).toBe(2); // the local header and the central directory
  return out;
}

/** An archive holding one file under the given (possibly unsafe) name. */
function archiveNamed(name: string): Buffer {
  const placeholder = 'q'.repeat(Buffer.byteLength(name));
  return patchBytes(writeZip([{ name: placeholder, data: text('x') }]), placeholder, name);
}

/** Deterministic incompressible bytes. */
function noise(size: number): Uint8Array {
  const out = Buffer.alloc(size);
  for (let i = 0; i * 32 < size; i++) createHash('sha256').update(`noise ${i}`).digest().copy(out, i * 32);
  return out;
}

const level1Xml =
  '<?xml version="1.0" encoding="UTF-8"?>\n<map version="1.8" orientation="isometric" width="4" height="4">\n' +
  Array.from({ length: 16 }, (_, i) => `<tile gid="${(i % 3) + 1}"/>\n`).join('') +
  '</map>\n';
const groundTsx =
  '<?xml version="1.0" encoding="UTF-8"?>\n<tileset name="ground" tilewidth="32" tileheight="16">\n' +
  Array.from({ length: 6 }, (_, i) => `<tile id="${i}"/>\n`).join('') +
  '</tileset>\n';

const sample: ZipEntry[] = [
  { name: 'maps/level1.tmx', data: text(level1Xml.repeat(4)) },
  { name: 'maps/tiny.txt', data: text('hi\n') },
  { name: 'empty.txt', data: new Uint8Array(0) },
  { name: 'art/noise.bin', data: noise(4096) },
  { name: 'tilesets/château/étage.tsx', data: text(groundTsx) },
];

const temps: string[] = [];
function tempDir(): string {
  const dir = mkdtempSync(join(tmpdir(), 'sv-tiled-zip-'));
  temps.push(dir);
  return dir;
}
afterEach(() => {
  for (const dir of temps.splice(0)) rmSync(dir, { recursive: true, force: true });
});

const asText = (entries: ZipEntry[]) => entries.map((e) => [e.name, Buffer.from(e.data).toString('hex')]);

describe('crc32', () => {
  it('matches the standard check values', () => {
    expect(crc32(new Uint8Array(0))).toBe(0);
    expect(crc32(text('123456789'))).toBe(0xcbf43926);
    expect(crc32(text('The quick brown fox jumps over the lazy dog'))).toBe(0x414fa339);
  });
});

describe('writeZip', () => {
  it('round-trips through readZip, in order', () => {
    const back = readZip(writeZip(sample));
    expect(back.map((e) => e.name)).toEqual(sample.map((e) => e.name));
    expect(asText(back)).toEqual(asText(sample));
    for (const e of back) expect(Object.getPrototypeOf(e.data)).toBe(Uint8Array.prototype);
    expect(readZip(writeZip([]))).toEqual([]);
    // A view into a larger buffer (a byte offset) reads the same.
    const zip = writeZip(sample);
    const host = new Uint8Array(zip.length + 6);
    host.set(zip, 3);
    expect(asText(readZip(host.subarray(3, 3 + zip.length)))).toEqual(asText(sample));
  });

  it('deflates what shrinks, stores the rest, with UTF-8 names, unix 0644 and the fixed date', () => {
    const zip = writeZip(sample);
    const cd = records(zip);
    expect(cd.map((r) => r.name)).toEqual(sample.map((e) => e.name));
    expect(cd.map((r) => r.method)).toEqual([8, 0, 0, 0, 8]);
    const dosDate = ((2026 - 1980) << 9) | (1 << 5) | 1;
    for (const r of cd) {
      expect(r.flags).toBe(0x0800);
      expect(r.madeBy >> 8).toBe(3);
      expect(r.attrs >>> 16).toBe(0o100644);
      expect([r.date, r.time]).toEqual([dosDate, 0]);
      expect(zip.readUInt32LE(r.local)).toBe(0x04034b50);
      expect(zip.readUInt16LE(r.local + 6)).toBe(0x0800);
      expect([zip.readUInt16LE(r.local + 12), zip.readUInt16LE(r.local + 10)]).toEqual([dosDate, 0]);
    }
  });

  it('gives the same bytes for the same entries', () => {
    const a = writeZip(sample);
    expect(writeZip(sample).equals(a)).toBe(true);
    expect(writeZip(sample.map((e) => ({ name: e.name, data: new Uint8Array(e.data) }))).equals(a)).toBe(true);
    expect(writeZip(sample, { date: new Date(2026, 0, 1, 0, 0, 0) }).equals(a)).toBe(true);
    const other = writeZip(sample, { date: new Date(2027, 2, 4, 5, 6, 8) });
    expect(other.equals(a)).toBe(false);
    expect(records(other)[0].date).toBe(((2027 - 1980) << 9) | (3 << 5) | 4);
    expect(records(other)[0].time).toBe((5 << 11) | (6 << 5) | 4);
  });

  it('normalises backslashes and refuses unsafe, duplicate and folder names', () => {
    expect(readZip(writeZip([{ name: 'maps\\a.tmx', data: text('a') }]))[0].name).toBe('maps/a.tmx');
    for (const name of ['', '/etc/passwd', 'C:/x.txt', '../x.txt', 'a/../../x.txt', '.']) {
      expect(() => writeZip([{ name, data: text('x') }])).toThrow(`unsafe entry name ${JSON.stringify(name)}`);
    }
    expect(() =>
      writeZip([
        { name: 'a.txt', data: text('1') },
        { name: './a.txt', data: text('2') },
      ]),
    ).toThrow('duplicate entry "a.txt"');
    expect(() => writeZip([{ name: 'maps/', data: new Uint8Array(0) }])).toThrow('folder name');
  });

  it.skipIf(!existsSync('/usr/bin/unzip'))('writes archives Info-ZIP unzip accepts', () => {
    const file = join(tempDir(), 'sample.zip');
    writeFileSync(file, writeZip(sample));
    expect(() => execFileSync('/usr/bin/unzip', ['-tq', file], { stdio: 'pipe' })).not.toThrow();
  });
});

describe('readZip on archives made by other tools', () => {
  it('reads Info-ZIP zip: skips the folder, finds the end record past the comment', () => {
    const entries = readZip(INFOZIP);
    expect(entries.map((e) => e.name)).toEqual(['maps/café.txt', 'maps/tiny.txt', 'maps/level1.tmx']);
    expect(entries.map((e) => str(e.data))).toEqual(['cafe\n', 'hi\n', level1Xml]);
  });

  it("reads Python zipfile's data descriptors, UTF-8 flag and backslashes", () => {
    const entries = readZip(PYTHON_DD);
    expect(entries.map((e) => e.name)).toEqual(['tileset/ground.tsx', 'notes/über.txt', 'maps/win.tmx', 'raw.bin']);
    expect(str(entries[0].data)).toBe(groundTsx);
    expect(str(entries[1].data)).toBe('uber\n');
    expect(str(entries[2].data)).toBe('<map/>\n');
    expect(Array.from(entries[3].data)).toEqual([0, 1, 2, 3, 4, 5, 6]);
  });

  it('skips __MACOSX/, .DS_Store and folder entries of a macOS-like archive', () => {
    const entries = readZip(MACOS);
    expect(entries.map((e) => e.name)).toEqual(['maps/a.tmx']);
    expect(str(entries[0].data)).toBe('<map version="1.8"/>\n'.repeat(3));
  });

  it('decodes legacy names: the Unicode Path extra field, then code page 437', () => {
    const entries = readZip(LEGACY_NAMES);
    expect(entries.map((e) => e.name)).toEqual(['maps/地図.txt', 'maps/café.txt']);
    expect(entries.map((e) => str(e.data))).toEqual(['map\n', 'cafe\n']);
  });

  it('refuses zip64', () => {
    expect(() => readZip(ZIP64)).toThrow(/zip64/);
  });

  it('reads an archive behind a stub (a self-extractor) and extracts what it read', () => {
    const entries = readZip(Buffer.concat([Buffer.from('#!/bin/sh\nexit 0\n'), writeZip(sample)]));
    expect(asText(entries)).toEqual(asText(sample));
    const dest = join(tempDir(), 'fixture');
    const written = extractZip(readZip(PYTHON_DD), dest);
    expect(written).toEqual(['tileset/ground.tsx', 'notes/über.txt', 'maps/win.tmx', 'raw.bin'].map((n) => join(dest, n)));
    expect(readFileSync(join(dest, 'maps', 'win.tmx'), 'utf8')).toBe('<map/>\n');
  });
});

describe('readZip refuses damaged or unsafe archives', () => {
  it('throws on what is not a zip', () => {
    expect(() => readZip(new Uint8Array(0))).toThrow('not a zip archive');
    expect(() => readZip(text('PK but not really a zip archive at all'))).toThrow('not a zip archive');
    const zip = writeZip(sample);
    expect(() => readZip(zip.subarray(0, zip.length - 10))).toThrow();
  });

  it('throws on a CRC mismatch', () => {
    const zip = writeZip([{ name: 'a.txt', data: text('abc') }]); // stored: deflate is no smaller
    const damaged = Buffer.from(zip);
    damaged[30 + 'a.txt'.length] ^= 0x01;
    expect(() => readZip(damaged)).toThrow('CRC mismatch in entry "a.txt"');
    const deflated = writeZip(sample);
    const r = records(deflated)[0];
    deflated.writeUInt32LE((deflated.readUInt32LE(r.at + 16) ^ 1) >>> 0, r.at + 16);
    expect(() => readZip(deflated)).toThrow('CRC mismatch in entry "maps/level1.tmx"');
  });

  it('throws on encrypted entries, other methods, zip64 sizes, symbolic links and duplicates', () => {
    const patched = (offset: number, write: (buf: Buffer, at: number) => void): Buffer => {
      const zip = writeZip(sample);
      write(zip, records(zip)[0].at + offset);
      return zip;
    };
    expect(() => readZip(patched(8, (b, at) => b.writeUInt16LE(b.readUInt16LE(at) | 1, at)))).toThrow(
      'entry "maps/level1.tmx" is encrypted',
    );
    expect(() => readZip(patched(10, (b, at) => b.writeUInt16LE(12, at)))).toThrow('compression method 12 (bzip2)');
    expect(() => readZip(patched(20, (b, at) => b.writeUInt32LE(0xffffffff, at)))).toThrow(
      'entry "maps/level1.tmx" uses zip64',
    );
    expect(() => readZip(patched(38, (b, at) => b.writeUInt32LE((0o120777 << 16) >>> 0, at)))).toThrow(
      'symbolic link',
    );
    const twins = writeZip([
      { name: 'a.txt', data: text('1') },
      { name: 'b.txt', data: text('2') },
    ]);
    expect(() => readZip(patchBytes(twins, 'b.txt', 'a.txt'))).toThrow('duplicate entry "a.txt"');
  });

  it('throws on unsafe names, naming the entry', () => {
    const unsafe = [
      '/etc/passwd',
      '\\evil.txt',
      'C:/evil.txt',
      'C:evil.txt',
      'c:\\evil.txt',
      '../evil.txt',
      'maps/../../evil.txt',
      'maps\\..\\..\\evil.txt',
      'a/./..',
      'a\0b',
      '.',
    ];
    for (const name of unsafe) {
      expect(() => readZip(archiveNamed(name))).toThrow(`unsafe entry name ${JSON.stringify(name)}`);
    }
    // A zero-length name: the name byte becomes the local extra field and the central comment.
    const zip = writeZip([{ name: 'q', data: text('x') }]);
    const r = records(zip)[0];
    zip.writeUInt16LE(0, 26);
    zip.writeUInt16LE(1, 28);
    zip.writeUInt16LE(0, r.at + 28);
    zip.writeUInt16LE(1, r.at + 32);
    expect(() => readZip(zip)).toThrow('unsafe entry name "": the name is empty');
  });

  it('caps the entries and the uncompressed bytes, before and after inflating', () => {
    expect(() => readZip(writeZip(sample), { maxEntries: 4 })).toThrow('more than the limit of 4');
    expect(readZip(writeZip(sample), { maxEntries: 5 })).toHaveLength(5);
    const total = sample.reduce((n, e) => n + e.data.length, 0);
    expect(() => readZip(writeZip(sample), { maxTotal: total - 1 })).toThrow('maxTotal');
    expect(readZip(writeZip(sample), { maxTotal: total })).toHaveLength(5);

    // The declared sizes are checked before inflating: damaged deflate data is never reached.
    const zip = writeZip([{ name: 'big.txt', data: new Uint8Array(100_000) }]);
    const broken = Buffer.from(zip);
    broken.fill(0xff, 30 + 'big.txt'.length, 30 + 'big.txt'.length + 8);
    expect(() => readZip(broken, { maxTotal: 50_000 })).toThrow('maxTotal');
    expect(() => readZip(broken)).toThrow('corrupt deflate data');

    // A central directory that understates the size (a zip bomb) stops at the declared size.
    const lying = Buffer.from(zip);
    lying.writeUInt32LE(1000, records(lying)[0].at + 24);
    expect(() => readZip(lying, { maxTotal: 2000 })).toThrow('inflates to more than its declared 1000 bytes');
  });
});

describe('extractZip', () => {
  it('writes the files under the folder, creating folders, and returns their absolute paths', () => {
    const dest = join(tempDir(), 'out', 'maps');
    const written = extractZip(readZip(writeZip(sample)), dest);
    expect(written).toEqual(sample.map((e) => join(dest, ...e.name.split('/'))));
    for (const [i, path] of written.entries()) {
      expect(isAbsolute(path)).toBe(true);
      expect(readFileSync(path).equals(Buffer.from(sample[i].data))).toBe(true);
    }
    // Again over the same files: they are replaced.
    extractZip([{ name: 'maps/tiny.txt', data: text('bye\n') }], dest);
    expect(readFileSync(join(dest, 'maps', 'tiny.txt'), 'utf8')).toBe('bye\n');
  });

  it('refuses unsafe names before writing anything', () => {
    const tmp = tempDir();
    const dest = join(tmp, 'dest');
    const entries = [
      { name: 'ok.txt', data: text('ok') },
      { name: '../evil.txt', data: text('evil') },
    ];
    expect(() => extractZip(entries, dest)).toThrow('unsafe entry name "../evil.txt"');
    expect(existsSync(join(tmp, 'evil.txt'))).toBe(false);
    expect(existsSync(join(dest, 'ok.txt'))).toBe(false);
    expect(() => extractZip([{ name: '/tmp/evil.txt', data: text('evil') }], dest)).toThrow('absolute path');
  });

  it('refuses to write through symbolic links', () => {
    const tmp = tempDir();
    const dest = join(tmp, 'dest');
    const outside = join(tmp, 'outside');
    mkdirSync(dest);
    mkdirSync(outside);
    symlinkSync(outside, join(dest, 'link'));
    expect(() => extractZip([{ name: 'link/x.txt', data: text('x') }], dest)).toThrow('symbolic link');
    expect(existsSync(join(outside, 'x.txt'))).toBe(false);
    symlinkSync(join(outside, 'target.txt'), join(dest, 'file.txt'));
    expect(() => extractZip([{ name: 'file.txt', data: text('x') }], dest)).toThrow('symbolic link');
    expect(existsSync(join(outside, 'target.txt'))).toBe(false);
  });

  it('refuses a file where a folder must go', () => {
    const dest = tempDir();
    writeFileSync(join(dest, 'maps'), 'a file');
    expect(() => extractZip([{ name: 'maps/a.tmx', data: text('x') }], dest)).toThrow('is not a folder');
  });
});
