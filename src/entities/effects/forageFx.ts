import { C, FX } from '../../config';
import { gridToScreen } from '../../core/math/projection';
import type { PoopSurface } from '../../systems/world/tiles';
import type { Particles } from './particles';
import type { Popups } from './popups';

/** The sparks of an eaten treat: the Green Zone's geometric confetti. */
const TREAT_SPARKS = [0xff9a1f, 0xb040ff, 0x6ad8ff, 0xff4fa8, 0xffe23a];

/** A grid point lifted `lift` px over its tile, with the tile's own screen y (the curved world's drop). */
function at(x: number, y: number, lift = 0): { x: number; y: number; gy: number } {
  const s = gridToScreen(x, y);
  return { x: s.x, y: s.y - lift, gy: s.y };
}

/**
 * A treat eaten at (x, y) (grid): the big bone over the dog, one at a time (a run of treats does
 * not stack them over him and his bubble), and the confetti. The Green Zone's (core/flow/greenZone/
 * greenZoneFx.ts) and the story's walks' (story/walk/forage.ts).
 */
export function treatFx(popups: Popups, particles: Particles, x: number, y: number): void {
  const p = at(x, y, 26);
  popups.icon('treat', p.x, p.y - 8, 3, FX.POPUP_TIME, -10, 'treat', p.gy);
  particles.burst(p.x, p.y, {
    count: 14,
    textures: ['tri', 'cross', 'ring', 'pixel'],
    colors: TREAT_SPARKS,
    speed: [40, 90],
    life: [0.5, 0.9],
    drag: 3,
    spread: 6,
  });
}

/**
 * A poop dropped at (x, y) (grid) on `surface`: the icon, the dirt flying, and HIDDEN! in a bush
 * or tall grass, ON THE PATH! on a path. The camera's shake is the caller's (FX.SHAKE_POOP).
 */
export function poopFx(popups: Popups, particles: Particles, x: number, y: number, surface: PoopSurface): void {
  const p = at(x, y, 30);
  popups.icon('poop', p.x, p.y, 3, FX.POPUP_TIME, -8, undefined, p.gy);
  const g = at(x, y);
  particles.burst(g.x, g.y, {
    count: 10,
    textures: ['pixel'],
    colors: [0x6e4a1c, 0x8f6a30, 0x4a2e0e],
    speed: [20, 50],
    life: [0.4, 0.7],
    gravity: 120,
    angle: [-Math.PI * 0.95, -Math.PI * 0.05],
  });
  const label = surface === 'low' ? 'HIDDEN!' : surface === 'heavy' ? 'ON THE PATH!' : null;
  if (label) popups.text(label, p.x, p.y - 30, { color: surface === 'low' ? C.green : C.orange, glow: 'self' }, 1.2, -10, false, p.gy);
}
