import { cpSync, mkdtempSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, relative, resolve } from 'node:path';
import { deflateSync, gzipSync } from 'node:zlib';
import { afterAll, describe, expect, it } from 'vitest';
import { GID_MASK, readTiledMap, readTiledTileset, resolveGid, walkLayers } from '../scripts/tiled/tiledRead';
import type { TiledGroupLayer, TiledImageLayer, TiledMap, TiledObjectLayer, TiledTileLayer } from '../scripts/tiled/tiledRead';
import { parseXml } from '../scripts/tiled/xml';

/*
 * The fixtures in tests/fixtures/tiled/read were saved by Tiled 1.8.2 itself (`tiled --export-map`
 * and `--export-tileset`, the JSON ones with --minimize): one isometric 4 x 3 map, iso.tmj with the
 * grid tileset tilesets/grid.tsj and iso.tmx with tilesets/grid.tsx; the same ground layer as
 * base64 (zlib.*, gzip.*, b64.tmj); tiles.tmx is b64.tmx with its data rewritten in the old
 * <tile gid=".."/> form (tmxrasterizer draws both the same). The TSX tileset is kept as
 * grid.tsx.xml, since tsc compiles every .tsx file under tests/: the tests read a copy of the
 * folder where it has its real name back.
 */
const scratch = mkdtempSync(join(tmpdir(), 'tiled-read-'));
afterAll(() => rmSync(scratch, { recursive: true, force: true }));
const FIX = join(scratch, 'read');
cpSync(resolve('tests/fixtures/tiled/read'), FIX, { recursive: true });
renameSync(join(FIX, 'tilesets/grid.tsx.xml'), join(FIX, 'tilesets/grid.tsx'));
const fix = (name: string): string => join(FIX, name);

const H = 0x80000000;
const V = 0x40000000;
const D = 0x20000000;
const GROUND = [1, 2, 3, 4, 5, 6, 7, 8, (1 | H) >>> 0, 2 | V, 3 | D, 0];
const write = (name: string, text: string): string => {
  const file = join(scratch, name);
  writeFileSync(file, text);
  return file;
};

/** A map without what tells its two formats apart: the file, the format and the tilesets' file names. */
function comparable(map: TiledMap): unknown {
  return {
    ...map,
    file: '',
    format: '',
    tilesets: map.tilesets.map(({ firstgid, tileset }) => ({ firstgid, tileset: { ...tileset, sourceFile: undefined } })),
  };
}

const layer = <T>(map: TiledMap, ...path: number[]): T => {
  let list = map.layers;
  let found: unknown;
  for (const i of path) {
    found = list[i];
    if ((found as TiledGroupLayer).type === 'group') list = (found as TiledGroupLayer).layers;
  }
  return found as T;
};

describe('parseXml', () => {
  it('reads elements, attributes, direct text, CDATA and entities', () => {
    const root = parseXml(
      '﻿<?xml version="1.0" encoding="UTF-8"?>\r\n' +
        '<!DOCTYPE map [ <!ENTITY x "y"> <!ELEMENT map ANY> ]>\r\n' +
        '<!-- a comment <with> markup -->\n' +
        "<map a='single \"q\"' b=\"double 'q'\" c=\"&lt;&gt;&amp;&quot;&apos;&#65;&#x42;&#x1F600;\" e=\"a>b/>\">\n" +
        '  before<?pi data?><child x="1"/>middle<![CDATA[<raw> & ]]]>after<!-- c --> &amp; end\n' +
        '  <empty></empty>\n' +
        '  <multi d="a\tb\nc&#10;d"/>\n' +
        '</map>\n<!-- trailing -->\n',
    );
    expect(root.name).toBe('map');
    expect(root.attrs).toEqual({ a: 'single "q"', b: "double 'q'", c: '<>&"\'AB\u{1F600}', e: 'a>b/>' });
    expect(root.children.map((c) => c.name)).toEqual(['child', 'empty', 'multi']);
    expect(root.children[0]).toEqual({ name: 'child', attrs: { x: '1' }, children: [], text: '' });
    expect(root.text).toBe('\n  beforemiddle<raw> & ]after & end\n  \n  \n');
    expect(root.children[1].text).toBe('');
    // Literal tabs and newlines in a value read as spaces; a character reference keeps its newline.
    expect(root.children[2].attrs.d).toBe('a b c\nd');
  });

  it('accepts spaces around "=" and in closing tags, and names with dots, dashes and colons', () => {
    const root = parseXml('<a:b  x-y.z = "1"\n  w=\'2\' ><c/></a:b  >');
    expect(root).toEqual({ name: 'a:b', attrs: { 'x-y.z': '1', w: '2' }, text: '', children: [{ name: 'c', attrs: {}, children: [], text: '' }] });
  });

  it('throws with the line number', () => {
    expect(() => parseXml('<map>\n <layer>\n </map>\n')).toThrow(/line 3: mismatched closing tag <\/map>: <layer> \(line 2\)/);
    expect(() => parseXml('<map>\n <layer>\n')).toThrow(/line 2: <layer> is never closed/);
    expect(() => parseXml('<a>\n\n&nope;</a>')).toThrow(/line 3: unknown entity &nope;/);
    expect(() => parseXml('<a>fish & chips</a>')).toThrow(/line 1: a bare "&"/);
    expect(() => parseXml('<a x="&#0;"/>')).toThrow(/invalid character reference/);
    expect(() => parseXml('<a/>\n<b/>')).toThrow(/line 2: a second root element <b>/);
    expect(() => parseXml('<a/>\ntext')).toThrow(/line 2: text after the root element/);
    expect(() => parseXml('<a x="1" x="2"/>')).toThrow(/attribute x repeated/);
    expect(() => parseXml('<a x=1/>')).toThrow(/not quoted/);
    expect(() => parseXml('<a x="1"y="2"/>')).toThrow(/expected a space/);
    expect(() => parseXml('<a x="<"/>')).toThrow(/"<" in the value/);
    expect(() => parseXml('</a>')).toThrow(/without an open element/);
    expect(() => parseXml('<a><!-- open </a>')).toThrow(/unclosed comment/);
    expect(() => parseXml('<a><![CDATA[ open </a>')).toThrow(/unclosed CDATA/);
    expect(() => parseXml('<!-- only a comment -->')).toThrow(/no root element/);
    expect(() => parseXml('<a\n  x="1"')).toThrow(/line 1: unclosed tag <a>/);
  });

  it('knows only the five named entities, not the names Object.prototype has', () => {
    for (const name of ['constructor', 'toString', 'valueOf', 'hasOwnProperty']) {
      expect(() => parseXml(`<a>&${name};</a>`), name).toThrow(new RegExp(`unknown entity &${name};`));
      expect(() => parseXml(`<a b="&${name};"/>`), name).toThrow(new RegExp(`unknown entity &${name};`));
    }
  });

  it('skips comments and processing instructions inside the DOCTYPE internal subset', () => {
    const doc = (subset: string): string => `<!DOCTYPE map [\n ${subset}\n]>\n<map/>`;
    expect(parseXml(doc("<!-- it's a quote -->")).name).toBe('map');
    expect(parseXml(doc('<!-- ] and > inside -->')).name).toBe('map');
    expect(parseXml(doc("<?pi it's ] > ?>")).name).toBe('map');
    expect(parseXml(doc('<!ENTITY x "a ] > b"> <!-- " -->')).name).toBe('map');
    expect(() => parseXml(doc('<!-- never closed'))).toThrow(/unclosed DOCTYPE/);
  });

  it('keeps an attribute called __proto__ as an attribute', () => {
    const el = parseXml('<a __proto__="x" b="1"/>');
    expect(Object.keys(el.attrs)).toEqual(['__proto__', 'b']);
    expect(el.attrs.__proto__).toBe('x');
    expect(() => parseXml('<a __proto__="x" __proto__="y"/>')).toThrow(/attribute __proto__ repeated/);
  });
});

describe('readTiledMap: the isometric fixture (JSON)', () => {
  const map = readTiledMap(fix('iso.tmj'));

  it('reads the map', () => {
    expect(map.file).toBe(fix('iso.tmj'));
    expect(readTiledMap(relative(process.cwd(), fix('iso.tmj'))).file).toBe(fix('iso.tmj'));
    expect(map.format).toBe('json');
    expect([map.orientation, map.renderorder, map.infinite]).toEqual(['isometric', 'right-down', false]);
    expect([map.width, map.height, map.tilewidth, map.tileheight]).toEqual([4, 3, 32, 16]);
    expect(map.properties).toEqual({
      dark: false,
      level: 3,
      lit: true,
      music: '../music/a.ogg',
      notes: 'line one\nline two',
      scale: 1.5,
      target: 2,
      tint: '#ff336699',
      title: 'Test & <map> "one"',
    });
  });

  it('reads the external grid tileset relative to the map, its image relative to itself', () => {
    const [grid, props] = map.tilesets;
    expect(grid.firstgid).toBe(1);
    expect(grid.source).toBe('tilesets/grid.tsj');
    const ts = grid.tileset;
    expect(ts.sourceFile).toBe(fix('tilesets/grid.tsj'));
    expect(ts).toMatchObject({
      name: 'grid', tilewidth: 32, tileheight: 32, tilecount: 8, columns: 4, spacing: 2, margin: 1,
      image: '../img/grid.png', imageResolved: fix('img/grid.png'), imagewidth: 136, imageheight: 68,
      tileoffset: { x: 0, y: 8 }, properties: { bank: 'ink' },
    });
    expect([...ts.tiles.keys()]).toEqual([0, 5]);
    expect(ts.tiles.get(0)).toEqual({ id: 0, properties: { kind: 'grass', walk: true } });
    expect(ts.tiles.get(5)).toEqual({ id: 5, type: 'wall', properties: { cost: 0.25, height: 2, tint: '#ff804020' } });

    expect(props.firstgid).toBe(9);
    expect(props.source).toBeUndefined();
    expect(props.tileset.sourceFile).toBeUndefined();
    expect(props.tileset).toMatchObject({ name: 'props', tilewidth: 16, tileheight: 24, tilecount: 2, columns: 0, tileoffset: { x: 0, y: 0 } });
    expect(props.tileset.image).toBeUndefined();
    expect(props.tileset.tiles.get(0)).toEqual({
      id: 0, type: 'barrel', properties: {}, image: 'img/prop.png', imageResolved: fix('img/prop.png'), imagewidth: 16, imageheight: 24,
    });
    expect(props.tileset.tiles.get(3)?.properties).toEqual({ solid: true });
  });

  it('reads tile layers (flip bits kept), a group, objects and an image layer', () => {
    expect(map.layers.map((l) => [l.type, l.id, l.name])).toEqual([
      ['tilelayer', 1, 'ground'], ['group', 2, 'upper'], ['imagelayer', 5, 'sky'],
    ]);
    const ground = layer<TiledTileLayer>(map, 0);
    expect(ground).toMatchObject({ width: 4, height: 3, x: 0, y: 0, visible: true, opacity: 1, properties: { zone: 'park' } });
    expect(ground.offset).toBeUndefined();
    expect([...ground.data]).toEqual(GROUND);
    expect(ground.data).toBeInstanceOf(Uint32Array);

    const upper = layer<TiledGroupLayer>(map, 1);
    expect([upper.visible, upper.opacity]).toEqual([true, 0.5]);
    const deco = layer<TiledTileLayer>(map, 1, 0);
    expect([deco.name, deco.visible]).toEqual(['deco', false]);
    expect([...deco.data]).toEqual([0, 0, 6, 0, 0, (6 | H | V) >>> 0, 0, 0, 9, 0, 0, 12]);

    const things = layer<TiledObjectLayer>(map, 1, 1);
    expect(things.objects).toEqual([
      { id: 1, name: 'spawn', type: 'marker', x: 48, y: 16, width: 0, height: 0, point: true, properties: { facing: 'N' } },
      { id: 2, name: 'barrel', type: '', x: 32, y: 40, width: 16, height: 24, gid: (9 | H) >>> 0, point: false, properties: {} },
      { id: 3, name: 'sign', type: 'label', x: 8, y: 4, width: 40, height: 12, point: false, properties: {}, text: 'Hello <you> & me' },
    ]);

    const sky = layer<TiledImageLayer>(map, 2);
    expect(sky).toMatchObject({ opacity: 0.75, image: 'img/grid.png', imageResolved: fix('img/grid.png') });
  });

  it('resolves gids to a tileset, a local id and the flip flags', () => {
    const grid = map.tilesets[0].tileset;
    const props = map.tilesets[1].tileset;
    expect(GID_MASK).toBe(0x0fffffff);
    expect(resolveGid(map, 0)).toBeNull();
    expect(resolveGid(map, 1)).toEqual({ tileset: grid, localId: 0, flags: 0 });
    expect(resolveGid(map, 8)).toEqual({ tileset: grid, localId: 7, flags: 0 });
    expect(resolveGid(map, GROUND[8])).toEqual({ tileset: grid, localId: 0, flags: H });
    expect(resolveGid(map, (6 | H | V) >>> 0)).toEqual({ tileset: grid, localId: 5, flags: (H | V) >>> 0 });
    expect(resolveGid(map, 3 | D)).toEqual({ tileset: grid, localId: 2, flags: D });
    expect(resolveGid(map, 9)).toEqual({ tileset: props, localId: 0, flags: 0 });
    expect(resolveGid(map, 12)).toEqual({ tileset: props, localId: 3, flags: 0 });
    expect(resolveGid(map, (9 | H) >>> 0)?.flags).toBe(H);
    expect(resolveGid(map, H)).toBeNull();
    // 10 and 11 are holes in the image collection (its tiles are 0 and 3); 13 is past it.
    for (const gid of [10, 11, 13, (13 | V) >>> 0]) expect(() => resolveGid(map, gid)).toThrow(/iso\.tmj: gid \d+ \(tile 1[013]\) is in no tileset/);
  });

  it('walks the layers depth first with group paths and combined visibility', () => {
    const seen: string[] = [];
    walkLayers(map.layers, (l, path, visible) => seen.push(`${[...path, l.name].join('/')}:${l.type}:${visible}`));
    expect(seen).toEqual(['ground:tilelayer:true', 'upper:group:true', 'upper/deco:tilelayer:false', 'upper/things:objectgroup:true', 'sky:imagelayer:true']);

    const hidden: TiledGroupLayer = { ...layer<TiledGroupLayer>(map, 1), visible: false };
    const inHidden: [string, string[], boolean][] = [];
    walkLayers([hidden], (l, path, visible) => inHidden.push([l.name, path, visible]));
    expect(inHidden).toEqual([['upper', [], false], ['deco', ['upper'], false], ['things', ['upper'], false]]);
  });
});

describe('readTiledMap: the same map in both formats', () => {
  it('reads iso.tmx (with tilesets/grid.tsx) as the same model as iso.tmj', () => {
    const json = readTiledMap(fix('iso.tmj'));
    const xml = readTiledMap(fix('iso.tmx'));
    expect(xml.format).toBe('xml');
    expect(xml.tilesets[0].source).toBe('tilesets/grid.tsx');
    expect(xml.tilesets[0].tileset.sourceFile).toBe(fix('tilesets/grid.tsx'));
    expect(comparable(xml)).toEqual(comparable(json));
    expect(xml.tilesets[0].tileset.tiles).toEqual(json.tilesets[0].tileset.tiles);
  });

  it('reads the base64 variants (none, zlib, gzip) and the old <tile> form alike', () => {
    const base = comparable(readTiledMap(fix('b64.tmj')));
    for (const name of ['zlib.tmj', 'zlib.tmx', 'gzip.tmj', 'gzip.tmx', 'tiles.tmx']) {
      const map = readTiledMap(fix(name));
      expect([...layer<TiledTileLayer>(map, 0).data], name).toEqual(GROUND);
      expect(comparable(map), name).toEqual(base);
    }
  });

  it('reads a tileset file in either format the same', () => {
    const json = readTiledTileset(fix('tilesets/grid.tsj'));
    const xml = readTiledTileset(fix('tilesets/grid.tsx'));
    expect(json.sourceFile).toBe(fix('tilesets/grid.tsj'));
    expect({ ...xml, sourceFile: '' }).toEqual({ ...json, sourceFile: '' });
    expect(json.imageResolved).toBe(fix('img/grid.png'));
  });
});

describe('readTiledMap: Tiled 1.9 to 1.11 forms', () => {
  // `class` for objects and tiles (Tiled 1.9), class properties (nested), offsets, an ellipse, a template instance.
  const tmx = `<?xml version="1.0" encoding="UTF-8"?>
<map version="1.9" tiledversion="1.9.2" class="" orientation="orthogonal" renderorder="right-down" width="2" height="1" tilewidth="16" tileheight="16" infinite="0" nextlayerid="3" nextobjectid="3">
 <properties>
  <property name="spawn" type="class" propertytype="Spawn">
   <properties>
    <property name="count" type="int" value="2"/>
    <property name="where" type="class" propertytype="Point">
     <properties>
      <property name="x" type="float" value="1.5"/>
      <property name="lit" type="bool" value="true"/>
     </properties>
    </property>
    <property name="label" value="a &amp; b"/>
   </properties>
  </property>
  <property name="empty" type="class" propertytype="Spawn"/>
  <property name="mood" type="string" propertytype="Mood" value="calm"/>
 </properties>
 <tileset firstgid="1" name="bits" class="Bits" tilewidth="16" tileheight="16" tilecount="2" columns="2">
  <image source="art/bits.png" width="32" height="16"/>
  <tile id="1" class="door"/>
 </tileset>
 <layer id="1" name="floor" class="Floor" width="2" height="1" offsetx="4" offsety="-2">
  <data encoding="csv">1,2</data>
 </layer>
 <objectgroup id="2" name="marks">
  <object id="1" class="exit" x="3" y="4" width="5" height="6" rotation="45"><ellipse/></object>
  <object id="2" template="door.tx" x="7" y="8"/>
 </objectgroup>
</map>
`;
  const tmj = {
    type: 'map', version: '1.9', tiledversion: '1.9.2', class: '', orientation: 'orthogonal', renderorder: 'right-down',
    width: 2, height: 1, tilewidth: 16, tileheight: 16, infinite: false,
    properties: [
      { name: 'spawn', type: 'class', propertytype: 'Spawn', value: { count: 2, where: { x: 1.5, lit: true }, label: 'a & b' } },
      { name: 'empty', type: 'class', propertytype: 'Spawn', value: {} },
      { name: 'mood', type: 'string', propertytype: 'Mood', value: 'calm' },
    ],
    tilesets: [{
      firstgid: 1, name: 'bits', class: 'Bits', tilewidth: 16, tileheight: 16, tilecount: 2, columns: 2,
      image: 'art/bits.png', imagewidth: 32, imageheight: 16, tiles: [{ id: 1, class: 'door' }],
    }],
    layers: [
      { type: 'tilelayer', id: 1, name: 'floor', class: 'Floor', width: 2, height: 1, x: 0, y: 0, offsetx: 4, offsety: -2, visible: true, opacity: 1, data: [1, 2] },
      { type: 'objectgroup', id: 2, name: 'marks', objects: [
        { id: 1, class: 'exit', x: 3, y: 4, width: 5, height: 6, rotation: 45, ellipse: true },
        { id: 2, template: 'door.tx', x: 7, y: 8 },
      ] },
    ],
  };

  it('reads class names, class properties as JSON, offsets and template instances, the same in both formats', () => {
    const xml = readTiledMap(write('v19.tmx', tmx));
    const json = readTiledMap(write('v19.tmj', JSON.stringify(tmj)));
    expect(comparable(xml)).toEqual(comparable(json));
    expect(json.properties).toEqual({ spawn: '{"count":2,"where":{"x":1.5,"lit":true},"label":"a & b"}', empty: '{}', mood: 'calm' });
    const bits = json.tilesets[0].tileset;
    expect(bits.tiles.get(1)?.type).toBe('door');
    expect(bits.imageResolved).toBe(join(scratch, 'art/bits.png'));
    expect(layer<TiledTileLayer>(json, 0).offset).toEqual({ x: 4, y: -2 });
    expect(layer<TiledObjectLayer>(json, 1).objects).toEqual([
      { id: 1, name: '', type: 'exit', x: 3, y: 4, width: 5, height: 6, point: false, properties: {}, rotation: 45, shape: 'ellipse' },
      { id: 2, name: '', type: '', x: 7, y: 8, width: 0, height: 0, point: false, properties: {}, template: 'door.tx' },
    ]);
  });

  it('reads `type` (Tiled 1.10 and later) like `class`', () => {
    const v110 = JSON.parse(JSON.stringify(tmj)) as typeof tmj & { layers: { objects?: Record<string, unknown>[] }[] };
    const exit = v110.layers[1].objects?.[0];
    if (exit) {
      delete exit.class;
      exit.type = 'exit';
    }
    const map = readTiledMap(write('v110.tmj', JSON.stringify(v110)));
    expect(layer<TiledObjectLayer>(map, 1).objects[0].type).toBe('exit');
    const xml = readTiledMap(write('v110.tmx', tmx.replace('class="exit"', 'type="exit"').replace('class="door"', 'type="door"')));
    expect(layer<TiledObjectLayer>(xml, 1).objects[0].type).toBe('exit');
    expect(xml.tilesets[0].tileset.tiles.get(1)?.type).toBe('door');
  });
});

describe('readTiledMap: errors name the file', () => {
  const smallJson = (layer: Record<string, unknown>, extra: Record<string, unknown> = {}): string =>
    JSON.stringify({
      type: 'map', orientation: 'isometric', width: 2, height: 1, tilewidth: 32, tileheight: 16, infinite: false,
      tilesets: [], layers: [{ type: 'tilelayer', id: 1, name: 'ground', width: 2, height: 1, ...layer }], ...extra,
    });
  const smallXml = (data: string, mapAttrs = ''): string =>
    `<map orientation="isometric" width="2" height="1" tilewidth="32" tileheight="16"${mapAttrs}>` +
    `<layer id="1" name="ground" width="2" height="1">${data}</layer></map>`;

  it('refuses zstd tile data, saying how to change it', () => {
    const json = write('zstd.tmj', smallJson({ encoding: 'base64', compression: 'zstd', data: 'KLUv/SAIQQAAAQAAAAIAAAA=' }));
    expect(() => readTiledMap(json)).toThrow(/zstd\.tmj: layer "ground": .*Map Properties > Tile Layer Format to CSV/);
    const xml = write('zstd.tmx', smallXml('<data encoding="base64" compression="zstd">\n   KLUv/SAIQQAAAQAAAAIAAAA=\n  </data>'));
    expect(() => readTiledMap(xml)).toThrow(/zstd\.tmx: layer "ground": .*Map Properties > Tile Layer Format to CSV/);
  });

  it('refuses infinite maps, saying to turn Infinite off', () => {
    const json = write('inf.tmj', smallJson({ chunks: [] }, { infinite: true }));
    expect(() => readTiledMap(json)).toThrow(/inf\.tmj: .*turn off Infinite in Map Properties/);
    const xml = write('inf.tmx', smallXml('<data encoding="csv"><chunk x="0" y="0" width="2" height="1">1,2</chunk></data>', ' infinite="1"'));
    expect(() => readTiledMap(xml)).toThrow(/inf\.tmx: .*turn off Infinite in Map Properties/);
    const chunked = write('chunk.tmx', smallXml('<data encoding="csv"><chunk x="0" y="0" width="2" height="1">1,2</chunk></data>'));
    expect(() => readTiledMap(chunked)).toThrow(/chunk\.tmx: layer "ground": .*turn off Infinite/);
    const chunkedJson = write('chunk.tmj', smallJson({ chunks: [{ x: 0, y: 0, width: 2, height: 1, data: [1, 2] }] }));
    expect(() => readTiledMap(chunkedJson)).toThrow(/chunk\.tmj: layer "ground": .*turn off Infinite/);
  });

  it('checks the tile data', () => {
    expect(() => readTiledMap(write('short.tmj', smallJson({ data: [1] })))).toThrow(/short\.tmj: layer "ground": 1 tiles in "data", expected 2/);
    expect(() => readTiledMap(write('neg.tmj', smallJson({ data: [1, -1] })))).toThrow(/neg\.tmj: layer "ground": -1 is not a valid gid/);
    expect(() => readTiledMap(write('csv.tmx', smallXml('<data encoding="csv">1,2,3</data>')))).toThrow(/csv\.tmx: layer "ground": 3 tiles in the CSV data, expected 2/);
    expect(() => readTiledMap(write('bad.tmx', smallXml('<data encoding="csv">1,x</data>')))).toThrow(/bad\.tmx: layer "ground": "x" is not a valid gid/);
    expect(() => readTiledMap(write('z.tmx', smallXml('<data encoding="base64" compression="zlib">AAAA</data>')))).toThrow(/z\.tmx: layer "ground": the zlib tile data cannot be decompressed/);
    expect(() => readTiledMap(write('b.tmx', smallXml('<data encoding="base64">AQAAAA==</data>')))).toThrow(/b\.tmx: layer "ground": 1 tiles in the base64 data, expected 2/);
    expect(() => readTiledMap(write('enc.tmx', smallXml('<data encoding="hex">0102</data>')))).toThrow(/enc\.tmx: .*unknown tile data encoding "hex"/);
    expect(() => readTiledMap(write('b64.tmx', smallXml('<data encoding="base64">AQ*A</data>')))).toThrow(/b64\.tmx: .*not valid base64/);
    expect(() => readTiledMap(write('lz.tmx', smallXml('<data encoding="base64" compression="lz4">AAAA</data>')))).toThrow(/lz\.tmx: .*unknown tile data compression "lz4"/);
    // A layer inside groups is named by its path.
    const nested = smallXml('<data encoding="csv">1</data>').replace('<layer', '<group name="a"><group name="b"><layer').replace('</layer>', '</layer></group></group>');
    expect(() => readTiledMap(write('nested.tmx', nested))).toThrow(/nested\.tmx: layer "a\/b\/ground": 1 tiles in the CSV data, expected 2/);
    const nestedJson = JSON.stringify({ type: 'map', width: 2, height: 1, tilewidth: 32, tileheight: 16, layers: [
      { type: 'group', name: 'a', layers: [{ type: 'tilelayer', name: 'ground', width: 2, height: 1, data: [1] }] },
    ] });
    expect(() => readTiledMap(write('nested.tmj', nestedJson))).toThrow(/nested\.tmj: layer "a\/ground": 1 tiles in "data", expected 2/);
  });

  it('names the map and the tileset when a tileset cannot be read', () => {
    const map = write('lost.tmj', smallJson({ data: [0, 0] }, { tilesets: [{ firstgid: 1, source: 'nowhere/lost.tsj' }] }));
    expect(() => readTiledMap(map)).toThrow(/lost\.tmj: tileset "nowhere\/lost\.tsj": .*nowhere[\\/]lost\.tsj: cannot read the tileset/);
    write('broken.tsx', '<tileset name="b" tilewidth="32" tileheight="32">\n<image source="b.png">\n</tileset>');
    const xml = write('broken.tmx', smallXml('<data encoding="csv">0,0</data>').replace('<layer', '<tileset firstgid="1" source="broken.tsx"/><layer'));
    expect(() => readTiledMap(xml)).toThrow(/broken\.tmx: tileset "broken\.tsx": .*broken\.tsx: XML line 3: mismatched closing tag/);
  });

  it('refuses what is not a map or a tileset', () => {
    expect(() => readTiledMap(fix('tilesets/grid.tsj'))).toThrow(/grid\.tsj: not a map/);
    expect(() => readTiledMap(fix('tilesets/grid.tsx'))).toThrow(/grid\.tsx: not a map/);
    expect(() => readTiledTileset(fix('iso.tmx'))).toThrow(/iso\.tmx: not a tileset/);
    expect(() => readTiledMap(write('junk.tmj', 'junk'))).toThrow(/junk\.tmj: not a Tiled file/);
    expect(() => readTiledMap(write('cut.tmj', '{"type": "map",'))).toThrow(/cut\.tmj: invalid JSON/);
    expect(() => readTiledMap(join(scratch, 'missing.tmx'))).toThrow(/missing\.tmx: cannot read the map/);
    expect(() => readTiledTileset(fix('iso.tmj'))).toThrow(/iso\.tmj: not a tileset \(its type is "map"\)/);
  });

  it('checks layers, their data and properties', () => {
    const bad = (name: string, text: string, message: RegExp): void => {
      expect(() => readTiledMap(write(name, text)), name).toThrow(message);
    };
    bad('enc.tmj', smallJson({ encoding: 'hex', data: '0102' }), /enc\.tmj: layer "ground": unknown tile data encoding "hex"/);
    bad('b64list.tmj', smallJson({ encoding: 'base64', data: [1, 2] }), /b64list\.tmj: layer "ground": base64 "data" is not a string/);
    bad('csvtext.tmj', smallJson({ data: '1,2' }), /csvtext\.tmj: layer "ground": "data" is not a list of gids/);
    bad('kind.tmj', smallJson({ type: 'hexlayer' }), /kind\.tmj: layer "ground": unknown layer type "hexlayer"/);
    bad('nodata.tmx', '<map width="2" height="1" tilewidth="32" tileheight="16"><layer name="ground" width="2" height="1"/></map>', /nodata\.tmx: layer "ground" has no <data>/);
    bad('oldtiles.tmx', smallXml('<data><tile gid="1"/></data>'), /oldtiles\.tmx: layer "ground": 1 <tile> elements, expected 2/);
    bad('int.tmj', smallJson({ data: [0, 0], properties: [{ name: 'n', type: 'int', value: '3' }] }), /int\.tmj: layer "ground", property "n": "3" is not a number/);
    bad('bool.tmx', smallXml('<properties><property name="b" type="bool" value="1"/></properties><data encoding="csv">0,0</data>'), /bool\.tmx: layer "ground", property "b": "1" is not true or false/);
    bad('float.tmx', smallXml('<properties><property name="f" type="float" value="much"/></properties><data encoding="csv">0,0</data>'), /float\.tmx: layer "ground", property "f": "much" is not a number/);
    bad('noname.tmx', smallXml('<properties><property value="x"/></properties><data encoding="csv">0,0</data>'), /noname\.tmx: layer "ground": a property without a name/);
    bad('visible.tmx', smallXml('<data encoding="csv">0,0</data>').replace('<layer', '<layer visible="yes"'), /visible\.tmx: layer "ground": visible="yes" is not 0 or 1/);
    // A trailing comma after the last gid (as on Tiled's other CSV rows) is fine.
    const trailing = readTiledMap(write('trailing.tmx', smallXml('<data encoding="csv">\n1,2,\n</data>')));
    expect([...layer<TiledTileLayer>(trailing, 0).data]).toEqual([1, 2]);
  });

  it('refuses sizes, firstgids and tile ids that are not whole numbers', () => {
    const bad = (name: string, text: string, message: RegExp): void => {
      expect(() => readTiledMap(write(name, text)), name).toThrow(message);
    };
    bad('negw.tmj', smallJson({ width: -1, height: -2, data: [5, 6] }), /negw\.tmj: layer "ground": width is -1, expected a whole number of 0 or more/);
    bad('fracw.tmj', smallJson({ width: 1.5, height: 2, data: [1, 2, 3] }), /fracw\.tmj: layer "ground": width is 1\.5/);
    bad('negw.tmx', smallXml('<data encoding="csv">5</data>').replace('width="2" height="1">', 'width="-1" height="-1">'), /negw\.tmx: layer "ground": width is -1/);
    bad('mapw.tmx', smallXml('<data encoding="csv">0,0</data>').replace('<map orientation="isometric" width="2"', '<map orientation="isometric" width="2.5"'), /mapw\.tmx: the map: width is 2\.5/);
    bad('maph.tmj', smallJson({ data: [0, 0] }, { height: -1 }), /maph\.tmj: the map: height is -1/);
    bad('gid0.tmj', smallJson({ data: [0, 0] }, { tilesets: [{ firstgid: 0, name: 't', tilewidth: 32, tileheight: 32, tilecount: 0, columns: 0 }] }), /gid0\.tmj: a tileset entry: firstgid is 0, expected a whole number of 1 or more/);
    bad('gid0.tmx', smallXml('<data encoding="csv">0,0</data>').replace('<layer', '<tileset firstgid="0" name="t" tilewidth="32" tileheight="32"/><layer'), /gid0\.tmx: a tileset entry: firstgid is 0/);
    expect(() => readTiledTileset(write('fracid.tsx', '<tileset name="t" tilewidth="16" tileheight="16" tilecount="1" columns="0"><tile id="0.5"/></tileset>')))
      .toThrow(/fracid\.tsx: the tileset tile: id is 0\.5/);
    expect(() => readTiledTileset(write('negid.tsj', JSON.stringify({ type: 'tileset', name: 't', tilewidth: 16, tileheight: 16, tiles: [{ id: -1 }] }))))
      .toThrow(/negid\.tsj: the tileset tile: id is -1/);
  });

  it('stops decompressing tile data past the size the layer needs', () => {
    // 4 MB of zeros packs into a few KB: a two-tile layer must not inflate all of it.
    const zeros = Buffer.alloc(4 << 20);
    const zlib = write('bomb.tmj', smallJson({ encoding: 'base64', compression: 'zlib', data: deflateSync(zeros).toString('base64') }));
    expect(() => readTiledMap(zlib)).toThrow(/bomb\.tmj: layer "ground": more than 2 tiles in the zlib data, expected 2/);
    const gzip = write('bomb.tmx', smallXml(`<data encoding="base64" compression="gzip">${gzipSync(zeros).toString('base64')}</data>`));
    expect(() => readTiledMap(gzip)).toThrow(/bomb\.tmx: layer "ground": more than 2 tiles in the gzip data, expected 2/);
    // Exactly one byte over is still told as a count of bytes, not a fraction of a tile.
    const over = write('nine.tmx', smallXml(`<data encoding="base64" compression="zlib">${deflateSync(Buffer.alloc(9)).toString('base64')}</data>`));
    expect(() => readTiledMap(over)).toThrow(/nine\.tmx: layer "ground": 9 bytes of tile data, not whole 4-byte gids \(expected 2 tiles\)/);
    const five = write('five.tmj', smallJson({ encoding: 'base64', data: Buffer.alloc(5).toString('base64') }));
    expect(() => readTiledMap(five)).toThrow(/five\.tmj: layer "ground": 5 bytes of tile data, not whole 4-byte gids \(expected 2 tiles\)/);
  });
});

describe('readTiledMap: what the review hardened', () => {
  it('keeps a property called __proto__, alike in both formats', () => {
    const json = readTiledMap(write('proto.tmj', JSON.stringify({
      type: 'map', width: 1, height: 1, tilewidth: 16, tileheight: 16,
      properties: [
        { name: '__proto__', type: 'string', value: 'x' },
        { name: 'c', type: 'class', propertytype: 'C', value: JSON.parse('{"__proto__":1,"b":true}') as unknown },
      ],
    })));
    const xml = readTiledMap(write('proto.tmx',
      '<map width="1" height="1" tilewidth="16" tileheight="16"><properties><property name="__proto__" value="x"/>' +
      '<property name="c" type="class" propertytype="C"><properties><property name="__proto__" type="int" value="1"/>' +
      '<property name="b" type="bool" value="true"/></properties></property></properties></map>'));
    expect(Object.keys(json.properties)).toEqual(['__proto__', 'c']);
    expect(json.properties.__proto__).toBe('x');
    expect(json.properties.c).toBe('{"__proto__":1,"b":true}');
    expect(comparable(xml)).toEqual(comparable(json));
    expect(xml.properties.c).toBe(json.properties.c);
  });

  it('works out columns and tile count like Tiled when a tileset leaves them out', () => {
    // Tiled 1.8.2 (--export-tileset) gives columns 1, tile count 2 for a 35 x 71 image of 34 px
    // tiles, margin 1, spacing 1, and columns 2, tile count 2 for a 70 x 35 one: Tiled takes the
    // margin off once (top left), not on both sides.
    const tall = readTiledTileset(write('tall.tsx',
      '<tileset name="a" tilewidth="34" tileheight="34" spacing="1" margin="1"><image source="a.png" width="35" height="71"/></tileset>'));
    expect([tall.columns, tall.tilecount]).toEqual([1, 2]);
    const wide = readTiledTileset(write('wide.tsj', JSON.stringify({
      type: 'tileset', name: 'b', tilewidth: 34, tileheight: 34, spacing: 1, margin: 1, image: 'b.png', imagewidth: 70, imageheight: 35,
    })));
    expect([wide.columns, wide.tilecount]).toEqual([2, 2]);
  });

  it('reads polygons, polylines and files with a byte order mark alike in both formats', () => {
    const tmx = '﻿<?xml version="1.0" encoding="UTF-8"?>\n<map orientation="orthogonal" width="1" height="1" tilewidth="16" tileheight="16">' +
      '<objectgroup id="1" name="shapes"><object id="1" x="1" y="2"><polygon points="0,0 4,0 4,4"/></object>' +
      '<object id="2" type="road" x="3" y="4"><polyline points="0,0 8,8"/></object></objectgroup></map>';
    const tmj = '﻿' + JSON.stringify({
      type: 'map', orientation: 'orthogonal', width: 1, height: 1, tilewidth: 16, tileheight: 16,
      layers: [{ type: 'objectgroup', id: 1, name: 'shapes', objects: [
        { id: 1, name: '', type: '', x: 1, y: 2, width: 0, height: 0, rotation: 0, polygon: [{ x: 0, y: 0 }, { x: 4, y: 0 }, { x: 4, y: 4 }] },
        { id: 2, name: '', type: 'road', x: 3, y: 4, width: 0, height: 0, rotation: 0, polyline: [{ x: 0, y: 0 }, { x: 8, y: 8 }] },
      ] }],
    });
    const xml = readTiledMap(write('shapes.tmx', tmx));
    const json = readTiledMap(write('shapes.tmj', tmj));
    expect(comparable(xml)).toEqual(comparable(json));
    expect(layer<TiledObjectLayer>(json, 0).objects.map((o) => o.shape)).toEqual(['polygon', 'polyline']);
  });
});
