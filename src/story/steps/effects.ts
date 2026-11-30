/** Script vocabulary: sounds, shakes and flashes. */
import type { Step } from '../engine/step';
import { call } from './control';

export function sound(name: string): Step {
  return call((ctx) => ctx.game.audio.play(name as 'glitch'));
}

export function shake(amount = 4): Step {
  return call((ctx) => ctx.shake(amount));
}

export function flash(color = 0xffffff): Step {
  return call((ctx) => ctx.flash(color));
}
