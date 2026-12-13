import type { Palette } from '../../../systems/world/level';
import type { BuildingDef } from '../../../systems/world/buildings';
import { mixHex, rgba } from '../../util/color';
import { PixelBuffer } from '../pixelBuffer';
import { swatch } from './storyArt';

/**
 * A building's stand-in when the art bank has no drawing of it (systems/world/buildings.ts): a
 * block on its whole footprint, its height, the lit +j face on the left, the +i face in shade, the
 * roof the zone's; a landmark gets an ink outline. Drawn to the buildings' contract: (a + b) * 16
 * px wide, the footprint's front vertex at the bottom middle of its two front faces.
 */
export function drawBuildingPlaceholder(pal: Palette, def: BuildingDef): PixelBuffer {
  const { a, b } = def;
  const w = (a + b) * 16;
  const wallH = Math.max(8, Math.round(def.height * 0.6));
  const h = wallH + (a + b) * 8;
  const pb = new PixelBuffer(w, h);
  const [wl, wb, wd] = swatch(pal, 'wall');
  const [rl, rb] = swatch(pal, 'roof');
  const lit = rgba(wl);
  const shade = rgba(wd);
  const roof = rgba(rb);
  const roofLit = rgba(rl);
  const course = rgba(mixHex(wb, '#000000', 0.2));
  for (let x = 0; x < w; x++) {
    const c = x + 0.5;
    // The footprint's front edge (bottom of the walls) and back edge, in image y.
    const front = c <= 16 * a ? h - 8 * a + c / 2 : h - (c - 16 * a) / 2;
    const back = c <= 16 * b ? h - 8 * a - c / 2 : h - 8 * (a + b) + (c - 16 * b) / 2;
    for (let y = Math.round(back - wallH); y < Math.round(front - wallH); y++) pb.set(x, y, c < 16 * b ? roofLit : roof);
    for (let y = Math.round(front - wallH); y < Math.round(front); y++) {
      const banded = (Math.round(front) - y) % 12 === 0;
      pb.set(x, y, banded ? course : c <= 16 * a ? lit : shade);
    }
  }
  if (def.landmark) pb.outline(rgba('#211b2b'));
  return pb;
}
