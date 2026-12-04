/**
 * Writes Tiled JSON maps (.tmj) and tilesets (.tsj) as Tiled 1.8 and later read them: isometric
 * 32 x 16 maps of finite tile layers, grid tilesets with per-tile properties.
 */
import type { Props } from './art';

export const TILED_VERSION = '1.8.2';
export const FORMAT_VERSION = '1.8';

export interface PropertyJson {
  name: string;
  type: 'string' | 'int' | 'float' | 'bool';
  value: string | number | boolean;
}

export function propertyList(props: Props): PropertyJson[] {
  return Object.entries(props).map(([name, value]) => ({
    name,
    type: typeof value === 'boolean' ? 'bool' : typeof value === 'number' ? (Number.isInteger(value) ? 'int' : 'float') : 'string',
    value,
  }));
}

export interface TilesetJsonIn {
  name: string;
  image: string;
  imagewidth: number;
  imageheight: number;
  tilewidth: number;
  tileheight: number;
  columns: number;
  tilecount: number;
  spacing: number;
  offset: { x: number; y: number };
  properties?: Props;
  tiles: { id: number; properties: Props }[];
}

export function tilesetJson(t: TilesetJsonIn): string {
  const out: Record<string, unknown> = {
    columns: t.columns,
    image: t.image,
    imageheight: t.imageheight,
    imagewidth: t.imagewidth,
    margin: 0,
    name: t.name,
    ...(t.properties && Object.keys(t.properties).length ? { properties: propertyList(t.properties) } : {}),
    spacing: t.spacing,
    tilecount: t.tilecount,
    tiledversion: TILED_VERSION,
    tileheight: t.tileheight,
    ...(t.offset.x || t.offset.y ? { tileoffset: { x: t.offset.x, y: t.offset.y } } : {}),
    tiles: t.tiles.map((tile) => ({ id: tile.id, properties: propertyList(tile.properties) })),
    tilewidth: t.tilewidth,
    type: 'tileset',
    version: FORMAT_VERSION,
  };
  return `${JSON.stringify(out, null, 1)}\n`;
}

export interface TileLayerIn {
  name: string;
  data: ArrayLike<number>;
  visible?: boolean;
  opacity?: number;
  properties?: Props;
}

export interface MapJsonIn {
  width: number;
  height: number;
  properties: Props;
  layers: TileLayerIn[];
  tilesets: { firstgid: number; source: string }[];
}

/** A map file; the layers' data arrays stay on one line each, the rest is indented. */
export function mapJson(m: MapJsonIn): string {
  const layers = m.layers.map((l, k) => ({
    data: '@@DATA' + k + '@@',
    height: m.height,
    id: k + 1,
    name: l.name,
    opacity: l.opacity ?? 1,
    ...(l.properties && Object.keys(l.properties).length ? { properties: propertyList(l.properties) } : {}),
    type: 'tilelayer',
    visible: l.visible ?? true,
    width: m.width,
    x: 0,
    y: 0,
  }));
  const out = {
    // The renderer's clear colour (src/core/app/boot.ts): what shows where the map is void.
    backgroundcolor: '#0c3a10',
    compressionlevel: -1,
    height: m.height,
    infinite: false,
    layers,
    nextlayerid: layers.length + 1,
    nextobjectid: 1,
    orientation: 'isometric',
    properties: propertyList(m.properties),
    renderorder: 'right-down',
    tiledversion: TILED_VERSION,
    tileheight: 16,
    tilesets: m.tilesets,
    tilewidth: 32,
    type: 'map',
    version: FORMAT_VERSION,
    width: m.width,
  };
  let text = JSON.stringify(out, null, 1);
  m.layers.forEach((l, k) => {
    text = text.replace(`"@@DATA${k}@@"`, `[${Array.from(l.data).join(',')}]`);
  });
  return `${text}\n`;
}
