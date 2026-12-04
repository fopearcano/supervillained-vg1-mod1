/**
 * Reads Tiled maps and tilesets, JSON (.tmj / .json, .tsj) and XML (.tmx, .tsx), as Tiled 1.8 to
 * 1.11 write them, into one model: the same map saved in either format reads the same. Finite maps
 * only. Every error names the file it comes from.
 */
import { kMaxLength } from 'node:buffer';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { gunzipSync, inflateSync } from 'node:zlib';
import { parseXml, xmlChild, xmlChildren } from './xml';
import type { XmlElement } from './xml';

/** Custom properties by name. A 'class' property becomes a JSON string; 'color' and 'file' are strings. */
export type Props = Record<string, string | number | boolean>;

export interface TiledTile {
  id: number;
  properties: Props;
  /** The tile's class (written `type` by Tiled 1.8 and 1.10+, `class` by 1.9). */
  type?: string;
  /** Image of a tile in an image-collection tileset, as written. */
  image?: string;
  /** `image` made absolute, relative to the file that names it. */
  imageResolved?: string;
  imagewidth?: number;
  imageheight?: number;
}

export interface TiledTileset {
  name: string;
  tilewidth: number;
  tileheight: number;
  tilecount: number;
  /** 0 for an image-collection tileset. */
  columns: number;
  spacing: number;
  margin: number;
  /** The tileset image, as written (none for an image-collection tileset). */
  image?: string;
  /** `image` made absolute, relative to the file that names it. */
  imageResolved?: string;
  imagewidth?: number;
  imageheight?: number;
  tileoffset: { x: number; y: number };
  properties: Props;
  /** The tiles the file lists (with properties, a class or an image), by local id. */
  tiles: Map<number, TiledTile>;
  /** Absolute path of the external tileset file; none for a tileset embedded in a map. */
  sourceFile?: string;
}

export interface TiledTileLayer {
  type: 'tilelayer';
  id: number;
  name: string;
  width: number;
  height: number;
  x: number;
  y: number;
  visible: boolean;
  opacity: number;
  properties: Props;
  /** Raw gids, flip bits included, row by row: length width * height. */
  data: Uint32Array;
  /** The layer's pixel offset, when it is not 0, 0. */
  offset?: { x: number; y: number };
}

export interface TiledObject {
  id: number;
  name: string;
  /** The object's class (written `type` by Tiled 1.8 and 1.10+, `class` by 1.9). */
  type: string;
  x: number;
  y: number;
  width: number;
  height: number;
  /** A tile object's gid, flip bits included. */
  gid?: number;
  point: boolean;
  properties: Props;
  /** A text object's text. */
  text?: string;
  /** Rotation in degrees, when it is not 0. */
  rotation?: number;
  /** An ellipse, polygon or polyline object (a rectangle, point, tile or text object has none). */
  shape?: 'ellipse' | 'polygon' | 'polyline';
  /** The template an instance comes from, as written (only what the map file itself holds is read). */
  template?: string;
}

export interface TiledObjectLayer {
  type: 'objectgroup';
  id: number;
  name: string;
  visible: boolean;
  opacity: number;
  properties: Props;
  objects: TiledObject[];
  offset?: { x: number; y: number };
}

export interface TiledImageLayer {
  type: 'imagelayer';
  id: number;
  name: string;
  visible: boolean;
  opacity: number;
  properties: Props;
  /** The image, as written. */
  image?: string;
  /** `image` made absolute, relative to the map file. */
  imageResolved?: string;
  offset?: { x: number; y: number };
}

export interface TiledGroupLayer {
  type: 'group';
  id: number;
  name: string;
  visible: boolean;
  opacity: number;
  properties: Props;
  layers: TiledLayer[];
  offset?: { x: number; y: number };
}

export type TiledLayer = TiledTileLayer | TiledObjectLayer | TiledImageLayer | TiledGroupLayer;

export interface TiledMap {
  /** Absolute path of the map file. */
  file: string;
  format: 'json' | 'xml';
  orientation: string;
  renderorder: string;
  /** Always false: infinite maps are refused. */
  infinite: boolean;
  width: number;
  height: number;
  tilewidth: number;
  tileheight: number;
  properties: Props;
  layers: TiledLayer[];
  /** In file order (ascending firstgid); `source` is the external tileset's path as written. */
  tilesets: { firstgid: number; source?: string; tileset: TiledTileset }[];
}

/** Clears the four flip / rotation flag bits of a gid. */
export const GID_MASK = 0x0fffffff;

const INFINITE_HELP = 'infinite maps are not supported: turn off Infinite in Map Properties and save the map again';
const ZSTD_HELP = 'zstd-compressed tile data is not supported: change Map Properties > Tile Layer Format to CSV and save the map again';

type JsonObj = Record<string, unknown>;

/** Where a reader is: the file (for errors) and its directory (for relative paths). */
interface Ctx {
  file: string;
  dir: string;
}

function fail(file: string, message: string): never {
  throw new Error(`${file}: ${message}`);
}

function ctxFor(file: string): Ctx {
  const abs = resolve(file);
  return { file: abs, dir: dirname(abs) };
}

function readText(ctx: Ctx, what: string): string {
  try {
    return readFileSync(ctx.file, 'utf8');
  } catch (err) {
    return fail(ctx.file, `cannot read the ${what}: ${(err as Error).message}`);
  }
}

/** JSON or XML, from the first character (the extension is not trusted). */
function sniff(ctx: Ctx, text: string): 'json' | 'xml' {
  const first = text.replace(/^﻿/, '').trimStart()[0];
  if (first === '{') return 'json';
  if (first === '<') return 'xml';
  return fail(ctx.file, 'not a Tiled file (neither JSON nor XML)');
}

function parseJsonFile(ctx: Ctx, text: string): JsonObj {
  let value: unknown;
  try {
    value = JSON.parse(text.replace(/^﻿/, ''));
  } catch (err) {
    return fail(ctx.file, `invalid JSON: ${(err as Error).message}`);
  }
  if (!isObj(value)) return fail(ctx.file, 'the JSON is not an object');
  return value;
}

function parseXmlFile(ctx: Ctx, text: string): XmlElement {
  try {
    return parseXml(text);
  } catch (err) {
    return fail(ctx.file, (err as Error).message);
  }
}

function isObj(v: unknown): v is JsonObj {
  return typeof v === 'object' && v !== null && !Array.isArray(v);
}

// ---------------------------------------------------------------- JSON fields

function jNum(ctx: Ctx, o: JsonObj, key: string, where: string, def?: number): number {
  const v = o[key];
  if (v === undefined || v === null) {
    if (def === undefined) fail(ctx.file, `${where} has no "${key}"`);
    return def;
  }
  if (typeof v !== 'number' || !Number.isFinite(v)) fail(ctx.file, `${where}: "${key}" is not a number`);
  return v;
}

function jStr(ctx: Ctx, o: JsonObj, key: string, where: string, def = ''): string {
  const v = o[key];
  if (v === undefined || v === null) return def;
  if (typeof v !== 'string') fail(ctx.file, `${where}: "${key}" is not a string`);
  return v;
}

function jBool(ctx: Ctx, o: JsonObj, key: string, where: string, def: boolean): boolean {
  const v = o[key];
  if (v === undefined || v === null) return def;
  if (typeof v !== 'boolean') fail(ctx.file, `${where}: "${key}" is not true or false`);
  return v;
}

function jArr(ctx: Ctx, o: JsonObj, key: string, where: string): unknown[] {
  const v = o[key];
  if (v === undefined || v === null) return [];
  if (!Array.isArray(v)) fail(ctx.file, `${where}: "${key}" is not a list`);
  return v;
}

/** `n`, the value of `key`, checked to be a whole number of at least `min`: a size, a firstgid or a tile id. */
function whole(ctx: Ctx, n: number, key: string, where: string, min = 0): number {
  if (!Number.isInteger(n) || n < min) fail(ctx.file, `${where}: ${key} is ${n}, expected a whole number of ${min} or more`);
  return n;
}

/** Sets an own, enumerable property, even one called "__proto__" (a plain assignment would set the prototype). */
function setOwn(obj: object, key: string, value: unknown): void {
  Object.defineProperty(obj, key, { value, enumerable: true, writable: true, configurable: true });
}

/** A gid or tile id: an integer from 0 to 0xffffffff. */
function uint(ctx: Ctx, v: unknown, where: string): number {
  if (typeof v !== 'number' || !Number.isInteger(v) || v < 0 || v > 0xffffffff) {
    fail(ctx.file, `${where}: ${JSON.stringify(v)} is not a valid gid`);
  }
  return v;
}

// ---------------------------------------------------------------- XML fields

function aNum(ctx: Ctx, el: XmlElement, key: string, where: string, def?: number): number {
  const v = el.attrs[key];
  if (v === undefined) {
    if (def === undefined) fail(ctx.file, `${where} has no ${key}`);
    return def;
  }
  const n = Number(v);
  if (v.trim() === '' || !Number.isFinite(n)) fail(ctx.file, `${where}: ${key}="${v}" is not a number`);
  return n;
}

function aBool(ctx: Ctx, el: XmlElement, key: string, where: string, def: boolean): boolean {
  const v = el.attrs[key];
  if (v === undefined) return def;
  if (v === '1' || v === 'true') return true;
  if (v === '0' || v === 'false') return false;
  return fail(ctx.file, `${where}: ${key}="${v}" is not 0 or 1`);
}

function aUint(ctx: Ctx, v: string, where: string): number {
  if (!/^\s*\d+\s*$/.test(v)) fail(ctx.file, `${where}: "${v}" is not a valid gid`);
  return uint(ctx, Number(v), where);
}

// ---------------------------------------------------------------- properties

function jsonProps(ctx: Ctx, o: JsonObj, where: string): Props {
  const out: Props = {};
  for (const p of jArr(ctx, o, 'properties', where)) {
    if (!isObj(p) || typeof p.name !== 'string') fail(ctx.file, `${where}: a property without a name`);
    setOwn(out, p.name, jsonPropValue(ctx, p, `${where}, property "${p.name}"`));
  }
  return out;
}

function jsonPropValue(ctx: Ctx, p: JsonObj, where: string): string | number | boolean {
  const type = typeof p.type === 'string' ? p.type : 'string';
  const v = p.value;
  switch (type) {
    case 'int':
    case 'float':
    case 'object':
      if (typeof v !== 'number' || !Number.isFinite(v)) fail(ctx.file, `${where}: ${JSON.stringify(v)} is not a number`);
      return v;
    case 'bool':
      if (typeof v !== 'boolean') fail(ctx.file, `${where}: ${JSON.stringify(v)} is not true or false`);
      return v;
    case 'class':
      return JSON.stringify(v ?? {});
    default:
      // string, color, file, and string-valued enums.
      if (v === undefined || v === null) return '';
      if (typeof v === 'string' || typeof v === 'number' || typeof v === 'boolean') return v;
      return fail(ctx.file, `${where}: unexpected value ${JSON.stringify(v)}`);
  }
}

function xmlProps(ctx: Ctx, el: XmlElement, where: string): Props {
  const out: Props = {};
  const list = xmlChild(el, 'properties');
  if (!list) return out;
  for (const p of xmlChildren(list, 'property')) {
    const name = p.attrs.name;
    if (name === undefined) fail(ctx.file, `${where}: a property without a name`);
    const value = xmlPropValue(ctx, p, `${where}, property "${name}"`);
    setOwn(out, name, typeof value === 'object' ? JSON.stringify(value) : value);
  }
  return out;
}

/** A property's value; a class property gives its members as an object (classes nest). */
function xmlPropValue(ctx: Ctx, p: XmlElement, where: string): string | number | boolean | JsonObj {
  const type = p.attrs.type ?? 'string';
  if (type === 'class') {
    const members: JsonObj = {};
    const list = xmlChild(p, 'properties');
    for (const m of list ? xmlChildren(list, 'property') : []) {
      const name = m.attrs.name;
      if (name === undefined) fail(ctx.file, `${where}: a class member without a name`);
      setOwn(members, name, xmlPropValue(ctx, m, `${where}.${name}`));
    }
    return members;
  }
  // A multi-line string is written as the element's text instead of a value attribute.
  const raw = p.attrs.value ?? p.text;
  switch (type) {
    case 'int':
    case 'float':
    case 'object': {
      const n = Number(raw);
      if (raw.trim() === '' || !Number.isFinite(n)) fail(ctx.file, `${where}: "${raw}" is not a number`);
      return n;
    }
    case 'bool':
      if (raw !== 'true' && raw !== 'false') fail(ctx.file, `${where}: "${raw}" is not true or false`);
      return raw === 'true';
    default:
      return raw;
  }
}

// ---------------------------------------------------------------- tile data

function decodeCsv(ctx: Ctx, text: string, count: number, where: string): Uint32Array {
  const parts = text.split(',').map((s) => s.trim());
  if (parts[parts.length - 1] === '') parts.pop();
  if (parts.length !== count) fail(ctx.file, `${where}: ${parts.length} tiles in the CSV data, expected ${count}`);
  const out = new Uint32Array(count);
  for (let i = 0; i < count; i++) out[i] = aUint(ctx, parts[i], where);
  return out;
}

function decodeBase64(ctx: Ctx, text: string, compression: string, count: number, where: string): Uint32Array {
  if (compression === 'zstd') fail(ctx.file, `${where}: ${ZSTD_HELP}`);
  if (compression !== '' && compression !== 'zlib' && compression !== 'gzip') {
    fail(ctx.file, `${where}: unknown tile data compression "${compression}"`);
  }
  const clean = text.replace(/\s+/g, '');
  if (!/^[A-Za-z0-9+/]*={0,2}$/.test(clean)) fail(ctx.file, `${where}: the base64 tile data is not valid base64`);
  const packed = Buffer.from(clean, 'base64');
  // One byte more than the layer needs is enough to tell the data is too long: a few KB of zlib
  // can hold gigabytes of zeros.
  const maxOutputLength = Math.min(count * 4 + 1, kMaxLength);
  let bytes: Buffer;
  try {
    bytes = compression === 'zlib' ? inflateSync(packed, { maxOutputLength }) : compression === 'gzip' ? gunzipSync(packed, { maxOutputLength }) : packed;
  } catch (err) {
    if ((err as NodeJS.ErrnoException).code === 'ERR_BUFFER_TOO_LARGE') {
      return fail(ctx.file, `${where}: more than ${count} tiles in the ${compression} data, expected ${count}`);
    }
    return fail(ctx.file, `${where}: the ${compression} tile data cannot be decompressed: ${(err as Error).message}`);
  }
  if (bytes.length % 4) fail(ctx.file, `${where}: ${bytes.length} bytes of tile data, not whole 4-byte gids (expected ${count} tiles)`);
  if (bytes.length !== count * 4) fail(ctx.file, `${where}: ${bytes.length / 4} tiles in the base64 data, expected ${count}`);
  const out = new Uint32Array(count);
  for (let i = 0; i < count; i++) out[i] = bytes.readUInt32LE(i * 4);
  return out;
}

// ---------------------------------------------------------------- tilesets

function jsonTileset(ctx: Ctx, o: JsonObj, where: string, sourceFile?: string): TiledTileset {
  const ts: TiledTileset = {
    name: jStr(ctx, o, 'name', where),
    tilewidth: jNum(ctx, o, 'tilewidth', where),
    tileheight: jNum(ctx, o, 'tileheight', where),
    tilecount: 0,
    columns: 0,
    spacing: jNum(ctx, o, 'spacing', where, 0),
    margin: jNum(ctx, o, 'margin', where, 0),
    tileoffset: { x: 0, y: 0 },
    properties: jsonProps(ctx, o, where),
    tiles: new Map(),
  };
  const image = jStr(ctx, o, 'image', where);
  if (image) {
    ts.image = image;
    ts.imageResolved = resolve(ctx.dir, image);
    ts.imagewidth = jNum(ctx, o, 'imagewidth', where, 0);
    ts.imageheight = jNum(ctx, o, 'imageheight', where, 0);
  }
  const offset = o.tileoffset;
  if (isObj(offset)) {
    ts.tileoffset = { x: jNum(ctx, offset, 'x', `${where} tileoffset`, 0), y: jNum(ctx, offset, 'y', `${where} tileoffset`, 0) };
  }
  for (const t of jArr(ctx, o, 'tiles', where)) {
    if (!isObj(t)) fail(ctx.file, `${where}: a tile entry is not an object`);
    const id = whole(ctx, jNum(ctx, t, 'id', `${where} tile`), 'id', `${where} tile`);
    const tw = `${where} tile ${id}`;
    const tile: TiledTile = { id, properties: jsonProps(ctx, t, tw) };
    const type = jStr(ctx, t, 'type', tw) || jStr(ctx, t, 'class', tw);
    if (type) tile.type = type;
    const timage = jStr(ctx, t, 'image', tw);
    if (timage) {
      tile.image = timage;
      tile.imageResolved = resolve(ctx.dir, timage);
      tile.imagewidth = jNum(ctx, t, 'imagewidth', tw, 0);
      tile.imageheight = jNum(ctx, t, 'imageheight', tw, 0);
    }
    ts.tiles.set(id, tile);
  }
  finishCounts(ts, jNum(ctx, o, 'columns', where, -1), jNum(ctx, o, 'tilecount', where, -1));
  if (sourceFile) ts.sourceFile = sourceFile;
  return ts;
}

function xmlTileset(ctx: Ctx, el: XmlElement, where: string, sourceFile?: string): TiledTileset {
  const ts: TiledTileset = {
    name: el.attrs.name ?? '',
    tilewidth: aNum(ctx, el, 'tilewidth', where),
    tileheight: aNum(ctx, el, 'tileheight', where),
    tilecount: 0,
    columns: 0,
    spacing: aNum(ctx, el, 'spacing', where, 0),
    margin: aNum(ctx, el, 'margin', where, 0),
    tileoffset: { x: 0, y: 0 },
    properties: xmlProps(ctx, el, where),
    tiles: new Map(),
  };
  const image = xmlChild(el, 'image');
  if (image?.attrs.source) {
    ts.image = image.attrs.source;
    ts.imageResolved = resolve(ctx.dir, image.attrs.source);
    ts.imagewidth = aNum(ctx, image, 'width', `${where} image`, 0);
    ts.imageheight = aNum(ctx, image, 'height', `${where} image`, 0);
  }
  const offset = xmlChild(el, 'tileoffset');
  if (offset) {
    ts.tileoffset = { x: aNum(ctx, offset, 'x', `${where} tileoffset`, 0), y: aNum(ctx, offset, 'y', `${where} tileoffset`, 0) };
  }
  for (const t of xmlChildren(el, 'tile')) {
    const id = whole(ctx, aNum(ctx, t, 'id', `${where} tile`), 'id', `${where} tile`);
    const tw = `${where} tile ${id}`;
    const tile: TiledTile = { id, properties: xmlProps(ctx, t, tw) };
    const type = t.attrs.type || t.attrs.class;
    if (type) tile.type = type;
    const timage = xmlChild(t, 'image');
    if (timage?.attrs.source) {
      tile.image = timage.attrs.source;
      tile.imageResolved = resolve(ctx.dir, timage.attrs.source);
      tile.imagewidth = aNum(ctx, timage, 'width', `${tw} image`, 0);
      tile.imageheight = aNum(ctx, timage, 'height', `${tw} image`, 0);
    }
    ts.tiles.set(id, tile);
  }
  finishCounts(ts, aNum(ctx, el, 'columns', where, -1), aNum(ctx, el, 'tilecount', where, -1));
  if (sourceFile) ts.sourceFile = sourceFile;
  return ts;
}

/**
 * Columns and tile count as written, or worked out from the image (files older than Tiled 0.13) as
 * Tiled does: it takes the margin off once (top left), not on both sides.
 */
function finishCounts(ts: TiledTileset, columns: number, tilecount: number): void {
  if (ts.image && ts.imagewidth && ts.imageheight) {
    const across = Math.floor((ts.imagewidth - ts.margin + ts.spacing) / (ts.tilewidth + ts.spacing));
    const down = Math.floor((ts.imageheight - ts.margin + ts.spacing) / (ts.tileheight + ts.spacing));
    ts.columns = columns >= 0 ? columns : Math.max(0, across);
    ts.tilecount = tilecount >= 0 ? tilecount : Math.max(0, across) * Math.max(0, down);
  } else {
    ts.columns = Math.max(0, columns);
    ts.tilecount = tilecount >= 0 ? tilecount : ts.tiles.size;
  }
}

/** Reads a tileset file (.tsj / .json or .tsx). */
export function readTiledTileset(file: string): TiledTileset {
  const ctx = ctxFor(file);
  const text = readText(ctx, 'tileset');
  if (sniff(ctx, text) === 'json') {
    const o = parseJsonFile(ctx, text);
    if (o.type !== undefined && o.type !== 'tileset') fail(ctx.file, `not a tileset (its type is "${String(o.type)}")`);
    return jsonTileset(ctx, o, 'the tileset', ctx.file);
  }
  const root = parseXmlFile(ctx, text);
  if (root.name !== 'tileset') fail(ctx.file, `not a tileset (its root element is <${root.name}>)`);
  return xmlTileset(ctx, root, 'the tileset', ctx.file);
}

function externalTileset(ctx: Ctx, source: string): TiledTileset {
  try {
    return readTiledTileset(resolve(ctx.dir, source));
  } catch (err) {
    return fail(ctx.file, `tileset "${source}": ${(err as Error).message}`);
  }
}

// ---------------------------------------------------------------- layers (JSON)

function jsonOffset(ctx: Ctx, o: JsonObj, where: string): { x: number; y: number } | undefined {
  const x = jNum(ctx, o, 'offsetx', where, 0);
  const y = jNum(ctx, o, 'offsety', where, 0);
  return x || y ? { x, y } : undefined;
}

/** `groups`: the names of the groups the list is in, for error messages. */
function jsonLayers(ctx: Ctx, list: unknown[], groups: string[]): TiledLayer[] {
  return list.map((l) => {
    if (!isObj(l)) return fail(ctx.file, `${groups.length ? `group "${groups.join('/')}"` : 'the map'}: a layer is not an object`);
    return jsonLayer(ctx, l, groups);
  });
}

function jsonLayer(ctx: Ctx, o: JsonObj, groups: string[]): TiledLayer {
  const type = jStr(ctx, o, 'type', 'a layer');
  const name = jStr(ctx, o, 'name', 'a layer');
  const where = `layer "${[...groups, name].join('/')}"`;
  const base = {
    id: jNum(ctx, o, 'id', where, 0),
    name,
    visible: jBool(ctx, o, 'visible', where, true),
    opacity: jNum(ctx, o, 'opacity', where, 1),
    properties: jsonProps(ctx, o, where),
  };
  const offset = jsonOffset(ctx, o, where);
  const withOffset = <T extends TiledLayer>(layer: T): T => (offset ? { ...layer, offset } : layer);
  switch (type) {
    case 'tilelayer': {
      if (o.chunks !== undefined) fail(ctx.file, `${where}: ${INFINITE_HELP}`);
      const width = whole(ctx, jNum(ctx, o, 'width', where), 'width', where);
      const height = whole(ctx, jNum(ctx, o, 'height', where), 'height', where);
      const count = width * height;
      const encoding = jStr(ctx, o, 'encoding', where, 'csv');
      let data: Uint32Array;
      if (encoding === 'csv') {
        const list = o.data;
        if (!Array.isArray(list)) return fail(ctx.file, `${where}: "data" is not a list of gids`);
        if (list.length !== count) fail(ctx.file, `${where}: ${list.length} tiles in "data", expected ${count}`);
        data = new Uint32Array(count);
        for (let i = 0; i < count; i++) data[i] = uint(ctx, list[i], where);
      } else if (encoding === 'base64') {
        if (typeof o.data !== 'string') return fail(ctx.file, `${where}: base64 "data" is not a string`);
        data = decodeBase64(ctx, o.data, jStr(ctx, o, 'compression', where), count, where);
      } else {
        return fail(ctx.file, `${where}: unknown tile data encoding "${encoding}"`);
      }
      return withOffset({
        type: 'tilelayer', ...base, width, height, x: jNum(ctx, o, 'x', where, 0), y: jNum(ctx, o, 'y', where, 0), data,
      });
    }
    case 'objectgroup':
      return withOffset({
        type: 'objectgroup', ...base,
        objects: jArr(ctx, o, 'objects', where).map((ob) => jsonObject(ctx, ob, where)),
      });
    case 'imagelayer': {
      const layer: TiledImageLayer = { type: 'imagelayer', ...base };
      const image = jStr(ctx, o, 'image', where);
      if (image) {
        layer.image = image;
        layer.imageResolved = resolve(ctx.dir, image);
      }
      return withOffset(layer);
    }
    case 'group':
      return withOffset({ type: 'group', ...base, layers: jsonLayers(ctx, jArr(ctx, o, 'layers', where), [...groups, name]) });
    default:
      return fail(ctx.file, `${where}: unknown layer type "${type}"`);
  }
}

function jsonObject(ctx: Ctx, v: unknown, layerWhere: string): TiledObject {
  if (!isObj(v)) return fail(ctx.file, `${layerWhere}: an object entry is not an object`);
  const id = jNum(ctx, v, 'id', `${layerWhere} object`, 0);
  const where = `${layerWhere} object ${id}`;
  const ob: TiledObject = {
    id,
    name: jStr(ctx, v, 'name', where),
    type: jStr(ctx, v, 'type', where) || jStr(ctx, v, 'class', where),
    x: jNum(ctx, v, 'x', where, 0),
    y: jNum(ctx, v, 'y', where, 0),
    width: jNum(ctx, v, 'width', where, 0),
    height: jNum(ctx, v, 'height', where, 0),
    point: v.point === true,
    properties: jsonProps(ctx, v, where),
  };
  if (v.gid !== undefined && v.gid !== null) ob.gid = uint(ctx, v.gid, `${where} gid`);
  if (isObj(v.text)) ob.text = jStr(ctx, v.text, 'text', `${where} text`);
  const rotation = jNum(ctx, v, 'rotation', where, 0);
  if (rotation) ob.rotation = rotation;
  if (v.ellipse === true) ob.shape = 'ellipse';
  else if (Array.isArray(v.polygon)) ob.shape = 'polygon';
  else if (Array.isArray(v.polyline)) ob.shape = 'polyline';
  const template = jStr(ctx, v, 'template', where);
  if (template) ob.template = template;
  return ob;
}

// ---------------------------------------------------------------- layers (XML)

const XML_LAYERS = new Set(['layer', 'objectgroup', 'imagelayer', 'group']);

/** `groups`: the names of the groups `parent` is (or is in), for error messages. */
function xmlLayers(ctx: Ctx, parent: XmlElement, groups: string[]): TiledLayer[] {
  return parent.children.filter((c) => XML_LAYERS.has(c.name)).map((c) => xmlLayer(ctx, c, groups));
}

function xmlLayer(ctx: Ctx, el: XmlElement, groups: string[]): TiledLayer {
  const name = el.attrs.name ?? '';
  const where = `layer "${[...groups, name].join('/')}"`;
  const base = {
    id: aNum(ctx, el, 'id', where, 0),
    name,
    visible: aBool(ctx, el, 'visible', where, true),
    opacity: aNum(ctx, el, 'opacity', where, 1),
    properties: xmlProps(ctx, el, where),
  };
  const ox = aNum(ctx, el, 'offsetx', where, 0);
  const oy = aNum(ctx, el, 'offsety', where, 0);
  const withOffset = <T extends TiledLayer>(layer: T): T => (ox || oy ? { ...layer, offset: { x: ox, y: oy } } : layer);
  switch (el.name) {
    case 'layer': {
      const width = whole(ctx, aNum(ctx, el, 'width', where), 'width', where);
      const height = whole(ctx, aNum(ctx, el, 'height', where), 'height', where);
      const count = width * height;
      const dataEl = xmlChild(el, 'data');
      if (!dataEl) return fail(ctx.file, `${where} has no <data>`);
      if (xmlChild(dataEl, 'chunk')) fail(ctx.file, `${where}: ${INFINITE_HELP}`);
      const encoding = dataEl.attrs.encoding ?? '';
      let data: Uint32Array;
      if (encoding === 'csv') {
        data = decodeCsv(ctx, dataEl.text, count, where);
      } else if (encoding === 'base64') {
        data = decodeBase64(ctx, dataEl.text, dataEl.attrs.compression ?? '', count, where);
      } else if (encoding === '') {
        // The old XML layer format: one <tile gid=".."/> per cell, gid 0 when it is left out.
        const tiles = xmlChildren(dataEl, 'tile');
        if (tiles.length !== count) fail(ctx.file, `${where}: ${tiles.length} <tile> elements, expected ${count}`);
        data = new Uint32Array(count);
        tiles.forEach((t, i) => {
          data[i] = t.attrs.gid === undefined ? 0 : aUint(ctx, t.attrs.gid, where);
        });
      } else {
        return fail(ctx.file, `${where}: unknown tile data encoding "${encoding}"`);
      }
      return withOffset({
        type: 'tilelayer', ...base, width, height, x: aNum(ctx, el, 'x', where, 0), y: aNum(ctx, el, 'y', where, 0), data,
      });
    }
    case 'objectgroup':
      return withOffset({ type: 'objectgroup', ...base, objects: xmlChildren(el, 'object').map((o) => xmlObject(ctx, o, where)) });
    case 'imagelayer': {
      const layer: TiledImageLayer = { type: 'imagelayer', ...base };
      const image = xmlChild(el, 'image')?.attrs.source;
      if (image) {
        layer.image = image;
        layer.imageResolved = resolve(ctx.dir, image);
      }
      return withOffset(layer);
    }
    default:
      return withOffset({ type: 'group', ...base, layers: xmlLayers(ctx, el, [...groups, name]) });
  }
}

function xmlObject(ctx: Ctx, el: XmlElement, layerWhere: string): TiledObject {
  const id = aNum(ctx, el, 'id', `${layerWhere} object`, 0);
  const where = `${layerWhere} object ${id}`;
  const ob: TiledObject = {
    id,
    name: el.attrs.name ?? '',
    type: el.attrs.type || el.attrs.class || '',
    x: aNum(ctx, el, 'x', where, 0),
    y: aNum(ctx, el, 'y', where, 0),
    width: aNum(ctx, el, 'width', where, 0),
    height: aNum(ctx, el, 'height', where, 0),
    point: xmlChild(el, 'point') !== undefined,
    properties: xmlProps(ctx, el, where),
  };
  if (el.attrs.gid !== undefined) ob.gid = aUint(ctx, el.attrs.gid, `${where} gid`);
  const text = xmlChild(el, 'text');
  if (text) ob.text = text.text;
  const rotation = aNum(ctx, el, 'rotation', where, 0);
  if (rotation) ob.rotation = rotation;
  if (xmlChild(el, 'ellipse')) ob.shape = 'ellipse';
  else if (xmlChild(el, 'polygon')) ob.shape = 'polygon';
  else if (xmlChild(el, 'polyline')) ob.shape = 'polyline';
  if (el.attrs.template) ob.template = el.attrs.template;
  return ob;
}

// ---------------------------------------------------------------- maps

function jsonMap(ctx: Ctx, o: JsonObj): TiledMap {
  if (o.type !== undefined && o.type !== 'map') fail(ctx.file, `not a map (its type is "${String(o.type)}")`);
  if (jBool(ctx, o, 'infinite', 'the map', false)) fail(ctx.file, INFINITE_HELP);
  const tilesets = jArr(ctx, o, 'tilesets', 'the map').map((t) => {
    if (!isObj(t)) return fail(ctx.file, 'a tileset entry is not an object');
    const firstgid = whole(ctx, jNum(ctx, t, 'firstgid', 'a tileset entry'), 'firstgid', 'a tileset entry', 1);
    const source = jStr(ctx, t, 'source', 'a tileset entry');
    if (source) return { firstgid, source, tileset: externalTileset(ctx, source) };
    return { firstgid, tileset: jsonTileset(ctx, t, `tileset "${jStr(ctx, t, 'name', 'a tileset')}"`) };
  });
  return {
    file: ctx.file,
    format: 'json',
    orientation: jStr(ctx, o, 'orientation', 'the map', 'orthogonal'),
    renderorder: jStr(ctx, o, 'renderorder', 'the map', 'right-down'),
    infinite: false,
    width: whole(ctx, jNum(ctx, o, 'width', 'the map'), 'width', 'the map'),
    height: whole(ctx, jNum(ctx, o, 'height', 'the map'), 'height', 'the map'),
    tilewidth: jNum(ctx, o, 'tilewidth', 'the map'),
    tileheight: jNum(ctx, o, 'tileheight', 'the map'),
    properties: jsonProps(ctx, o, 'the map'),
    layers: jsonLayers(ctx, jArr(ctx, o, 'layers', 'the map'), []),
    tilesets,
  };
}

function xmlMap(ctx: Ctx, el: XmlElement): TiledMap {
  if (el.name !== 'map') fail(ctx.file, `not a map (its root element is <${el.name}>)`);
  if (aBool(ctx, el, 'infinite', 'the map', false)) fail(ctx.file, INFINITE_HELP);
  const tilesets = xmlChildren(el, 'tileset').map((t) => {
    const firstgid = whole(ctx, aNum(ctx, t, 'firstgid', 'a tileset entry'), 'firstgid', 'a tileset entry', 1);
    const source = t.attrs.source;
    if (source) return { firstgid, source, tileset: externalTileset(ctx, source) };
    return { firstgid, tileset: xmlTileset(ctx, t, `tileset "${t.attrs.name ?? ''}"`) };
  });
  return {
    file: ctx.file,
    format: 'xml',
    orientation: el.attrs.orientation ?? 'orthogonal',
    renderorder: el.attrs.renderorder ?? 'right-down',
    infinite: false,
    width: whole(ctx, aNum(ctx, el, 'width', 'the map'), 'width', 'the map'),
    height: whole(ctx, aNum(ctx, el, 'height', 'the map'), 'height', 'the map'),
    tilewidth: aNum(ctx, el, 'tilewidth', 'the map'),
    tileheight: aNum(ctx, el, 'tileheight', 'the map'),
    properties: xmlProps(ctx, el, 'the map'),
    layers: xmlLayers(ctx, el, []),
    tilesets,
  };
}

/** Reads a map file (.tmj / .json or .tmx) with its tilesets: external ones are loaded relative to the map. */
export function readTiledMap(file: string): TiledMap {
  const ctx = ctxFor(file);
  const text = readText(ctx, 'map');
  return sniff(ctx, text) === 'json' ? jsonMap(ctx, parseJsonFile(ctx, text)) : xmlMap(ctx, parseXmlFile(ctx, text));
}

/**
 * The tileset a gid belongs to, its local tile id and its flip flags (the top four bits, as
 * written). Null for 0, the empty cell; throws for a gid no tileset of the map covers.
 */
export function resolveGid(map: TiledMap, gid: number): { tileset: TiledTileset; localId: number; flags: number } | null {
  const raw = gid >>> 0;
  const flags = (raw & ~GID_MASK) >>> 0;
  const id = raw & GID_MASK;
  if (id === 0) return null;
  let entry: TiledMap['tilesets'][number] | undefined;
  for (const t of map.tilesets) if (t.firstgid <= id && (!entry || t.firstgid > entry.firstgid)) entry = t;
  if (entry) {
    const localId = id - entry.firstgid;
    const ts = entry.tileset;
    const covered = ts.image ? localId < ts.tilecount : ts.tiles.has(localId);
    if (covered) return { tileset: ts, localId, flags };
  }
  throw new Error(`${map.file}: gid ${raw} (tile ${id}) is in no tileset of the map`);
}

/**
 * Visits every layer depth first, a group before its children. `path` is the names of the groups
 * the layer is in; `visible` is false when the layer or any group it is in is hidden.
 */
export function walkLayers(layers: TiledLayer[], visit: (layer: TiledLayer, path: string[], visible: boolean) => void): void {
  const walk = (list: TiledLayer[], path: string[], parentVisible: boolean): void => {
    for (const layer of list) {
      const visible = parentVisible && layer.visible;
      visit(layer, path, visible);
      if (layer.type === 'group') walk(layer.layers, [...path, layer.name], visible);
    }
  };
  walk(layers, [], true);
}
