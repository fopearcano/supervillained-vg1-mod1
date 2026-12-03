/**
 * Where the walks' touch controls go (pure; tests/landscapeWalkHud.test.ts): the round buttons
 * for the right hand (TouchControls mirrors them for the left), the top of the thumb zones, the
 * joystick and gesture zones and the resting joystick. Held upright (portrait) every value is the
 * one the scenes always used; held sideways (a view wider than tall, OPTIONS > LANDSCAPE) the
 * buttons sit in an arc round the right thumb's resting place, in from the screen's edges, and the
 * thumb zones are the outer parts of the screen, the middle (where Zampanò is) left to taps.
 */
import { INPUT } from '../../config';
import { isLandscape } from '../../core/app/display';
import type { Zone } from '../../core/input/types';
import type { ButtonLayout } from './touchControls';

/** The view the controls are laid out on: `top` is where the thumb zones start (below the HUD). */
export interface TouchView {
  w: number;
  h: number;
  top: number;
}

/**
 * Sideways: the joystick takes the outer JOY of the width on its side, the gestures the outer
 * GESTURE on the buttons' side; the strip between them (the character's) only takes taps.
 */
export const LANDSCAPE_ZONES = { JOY: 0.42, GESTURE: 0.42 } as const;
/** Sideways: the resting joystick, INSET_X from the outer edge and INSET_Y above the bottom (the left thumb's place). */
export const LANDSCAPE_GHOST = { INSET_X: 64, INSET_Y: 68 } as const;

/** The Green Zone walk's buttons (PEE, BARK, RUN) for the right hand, and the top of the thumb zones. */
export function greenZoneTouchLayout(w: number, h: number): { buttons: ButtonLayout; view: TouchView } {
  if (!isLandscape(w, h)) {
    return { buttons: { peeX: w - 60, peeY: h - 50, peeR: 15, barkX: w - 23, barkY: h - 60, barkR: 17, runX: w - 42, runY: h - 98, runR: 15 }, view: { w, h, top: 60 } };
  }
  // BARK where the thumb rests, PEE below it toward the middle (its droplets above-left of it), RUN above.
  return { buttons: { peeX: w - 88, peeY: h - 34, peeR: 15, barkX: w - 44, barkY: h - 56, barkR: 17, runX: w - 56, runY: h - 104, runR: 15 }, view: { w, h, top: 60 } };
}

/** A story walk's buttons (the action button, RUN, the switcher; PEE is hidden there) for the right hand. */
export function storyTouchLayout(w: number, h: number): { buttons: ButtonLayout; view: TouchView } {
  if (!isLandscape(w, h)) {
    return {
      buttons: { peeX: w - 60, peeY: h - 50, peeR: 15, barkX: w - 26, barkY: h - 40, barkR: 19, runX: w - 45, runY: h - 80, runR: 15, switchX: w - 66, switchY: h - 30, switchR: 10 },
      view: { w, h, top: 70 },
    };
  }
  return {
    buttons: { peeX: w - 88, peeY: h - 34, peeR: 15, barkX: w - 44, barkY: h - 56, barkR: 19, runX: w - 56, runY: h - 106, runR: 15, switchX: w - 90, switchY: h - 34, switchR: 10 },
    view: { w, h, top: 70 },
  };
}

/**
 * The joystick zone (the thumb's side) and the gesture zone (the buttons' side), below `top`;
 * `mirrored` for the left hand. Upright: the joystick takes INPUT.JOYSTICK_ZONE of the width from
 * its side and the gestures the rest, as always.
 */
export function thumbZones(view: TouchView, mirrored: boolean): { joystick: Zone; gesture: Zone } {
  const { w, h, top } = view;
  if (!isLandscape(w, h)) {
    const thumbW = Math.round(w * INPUT.JOYSTICK_ZONE);
    return mirrored
      ? { joystick: { x: w - thumbW, y: top, w: thumbW, h: h - top }, gesture: { x: 0, y: top, w: w - thumbW, h: h - top } }
      : { joystick: { x: 0, y: top, w: thumbW, h: h - top }, gesture: { x: thumbW, y: top, w: w - thumbW, h: h - top } };
  }
  const joyW = Math.round(w * LANDSCAPE_ZONES.JOY);
  const gestureW = Math.round(w * LANDSCAPE_ZONES.GESTURE);
  return mirrored
    ? { joystick: { x: w - joyW, y: top, w: joyW, h: h - top }, gesture: { x: 0, y: top, w: gestureW, h: h - top } }
    : { joystick: { x: 0, y: top, w: joyW, h: h - top }, gesture: { x: w - gestureW, y: top, w: gestureW, h: h - top } };
}

/** Where the resting joystick shows (its centre), on the joystick's side. */
export function ghostJoystickAt(w: number, h: number, mirrored: boolean): { x: number; y: number } {
  const g = isLandscape(w, h) ? LANDSCAPE_GHOST : INPUT.GHOST_JOYSTICK;
  return { x: mirrored ? w - g.INSET_X : g.INSET_X, y: h - g.INSET_Y };
}

/**
 * The top-left of the gesture hints' first row (rows go down 11 px apart, each [mark, word] about
 * HINT_W px wide). Upright: 40 px above the higher of RUN and the action button, at the gesture
 * zone's left, as always. Sideways there is no room above the buttons: the rows go at the top of
 * the gesture zone, on its inner side (toward the middle of the screen), clear of the buttons.
 */
export function gestureHintsAt(l: ButtonLayout, zone: Zone, view: TouchView, mirrored: boolean): { x: number; y: number } {
  if (!isLandscape(view.w, view.h)) {
    return { x: Math.round(zone.x + 6), y: Math.round(Math.min(l.runY - l.runR, l.barkY - l.barkR) - 40) };
  }
  return { x: Math.round(mirrored ? zone.x + zone.w - 6 - HINT_W : zone.x + 6), y: Math.round(zone.y + 14) };
}

/** A gesture hint row's width (the mark, its gap and the longest word, SHIELD / SWITCH / ACTION). */
export const HINT_W = 58;
