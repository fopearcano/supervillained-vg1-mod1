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
  const joyW = Math.round(w * INPUT.LANDSCAPE_ZONES.JOY);
  const gestureW = Math.round(w * INPUT.LANDSCAPE_ZONES.GESTURE);
  return mirrored
    ? { joystick: { x: w - joyW, y: top, w: joyW, h: h - top }, gesture: { x: 0, y: top, w: gestureW, h: h - top } }
    : { joystick: { x: 0, y: top, w: joyW, h: h - top }, gesture: { x: w - gestureW, y: top, w: gestureW, h: h - top } };
}

/** Where the resting joystick shows (its centre), on the joystick's side. */
export function ghostJoystickAt(w: number, h: number, mirrored: boolean): { x: number; y: number } {
  const g = isLandscape(w, h) ? INPUT.LANDSCAPE_GHOST : INPUT.GHOST_JOYSTICK;
  return { x: mirrored ? w - g.INSET_X : g.INSET_X, y: h - g.INSET_Y };
}

/**
 * The left of the gesture hints' rows and the middle of the first (rows go down 11 px apart, each
 * [mark, word] about HINT_W px wide, HINTS_H for three). Upright: 40 px above the higher of RUN and
 * the action button, at the gesture zone's left, as always. Sideways there is no room above the
 * buttons (the story's notices come down under the short HUD there), and his height is the
 * fight's: the rows go along the bottom, ending HINTS_SIDEWAYS_BOTTOM above it, at the gesture
 * zone's inner side (toward the middle of the screen), moved further in where a button would be
 * nearer than HINT_CLEAR (PEE or the switcher on a tablet held sideways: the rows then start in
 * the strip between the thumbs' zones, under his feet). The notices keep above the bottom band
 * (NOTICE_LANDSCAPE.FLOOR_UP, ui/story/storyHudLayout.ts). `l`: the buttons as placed on the
 * screen (TouchControls' layout: mirrored for the left hand); `zone`: the gesture zone, the same.
 */
export function gestureHintsAt(l: ButtonLayout, zone: Zone, view: TouchView, mirrored: boolean): { x: number; y: number } {
  if (!isLandscape(view.w, view.h)) {
    return { x: Math.round(zone.x + 6), y: Math.round(Math.min(l.runY - l.runR, l.barkY - l.barkR) - 40) };
  }
  const top = view.h - HINTS_SIDEWAYS_BOTTOM - HINTS_H;
  // In the right hand's terms (the left hand mirrors it): the rows' left edge, in from the zone's.
  const rh = (x: number) => (mirrored ? view.w - x : x);
  let x = (mirrored ? view.w - (zone.x + zone.w) : zone.x) + 6;
  const buttons: Array<[number, number, number]> = [
    [rh(l.peeX), l.peeY, l.peeR],
    [rh(l.barkX), l.barkY, l.barkR],
    [rh(l.runX), l.runY, l.runR],
  ];
  if (l.switchX !== undefined && l.switchY !== undefined && l.switchR !== undefined) buttons.push([rh(l.switchX), l.switchY, l.switchR]);
  for (const [bx, by, r] of buttons) {
    // The rows' nearest point to the button.
    const nx = Math.max(x, Math.min(bx, x + HINT_W));
    const ny = Math.max(top, Math.min(by, top + HINTS_H));
    if (Math.hypot(bx - nx, by - ny) < r + HINT_CLEAR) x = Math.min(x, bx - r - HINT_CLEAR - HINT_W);
  }
  return { x: Math.round(mirrored ? view.w - x - HINT_W : x), y: Math.round(top + HINT_HALF) };
}

/** A gesture hint row's width (the mark, its gap and the longest word, SHIELD / SWITCH / ACTION). */
export const HINT_W = 58;
/** Half a hint row's height (rows are placed by their middle). */
const HINT_HALF = 5;
/** The three hint rows' height: from the first row's top to the third's bottom (rows 11 px apart). */
export const HINTS_H = 2 * 11 + HINT_HALF * 2;
/** Sideways: the hint rows end this far above the view's bottom (along it, beside the buttons' arc). */
export const HINTS_SIDEWAYS_BOTTOM = 8;
/** Sideways: the hint rows keep at least this far from a button's edge (px). */
const HINT_CLEAR = 7;
