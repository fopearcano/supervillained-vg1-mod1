import { STORY } from '../config';
import { BAND_SOUND } from '../core/audio/bandSounds';
import { dirFromGridVector } from '../core/math/projection';
import type { Point } from '../entities/actor';
import { BAND_IDS, findInstrument, finaleUnlocked, hasInstrument, INSTRUMENTS, RADIATOR, radiatorKnock, strikeRadiator, type BandId } from '../systems/campaign/band';
import { closeUpArt } from '../ui/story/band/bandArt';
import type { WorldThing } from '../ui/story/band/bandWorldArt';
import type { ActionMode } from '../ui/touch/touchControls';
import { C } from '../ui/widgets/retro';
import { BandThing } from './bandThing';
import type { StoryScene } from './engine/storyScene';
import type { Step } from './engine/step';
import { walk, type WalkDef, type WalkState } from './walk/walkStep';

/**
 * The One-Dog Band in the story scenes (systems/campaign/band.ts): the instruments' sounds, and
 * finding one. A find belongs to the scene's attempt, saved with the scene like everything else
 * (a replay's finds are merged into the save by StoryFlow); it never counts for the story: never
 * a pickup, never a meter, a marvel or a flag. Each is played by the action button (or B) near
 * it, in a calm walk the player can leave by its goal without playing it (`bandSpot`, `bandWalk`).
 */

/** An instrument, or the Professor's radiator (the drummer). */
export type BandPart = BandId | 'radiator';

/** The instrument's (or the radiator's) sound, every time it is struck (`delay` s from now). */
export function playInstrument(ctx: StoryScene, id: BandPart, rate = 1, delay = 0): void {
  ctx.game.audio.play(BAND_SOUND[id], { always: true, rate, delay });
}

/** The radiator's knock, a little uneven (STORY.BAND.KNOCK_RATES, KNOCK_GAPS), and the thing shaking. */
export function knockRadiator(ctx: StoryScene, thing: BandThing | null): void {
  for (const k of radiatorKnock(STORY.BAND.KNOCK_RATES, STORY.BAND.KNOCK_GAPS)) playInstrument(ctx, 'radiator', k.rate, k.at);
  thing?.strike();
}

/** Played in this attempt (or in the saved campaign, on a replay). */
export function bandPlayed(ctx: StoryScene, id: BandPart): boolean {
  return id === 'radiator' ? ctx.state.band.radiator : hasInstrument(ctx.state, id);
}

/**
 * He found an instrument: told once, kept in the Wonders Book. Finding it again does nothing.
 * `after`: seconds to wait before telling (a close-up showing first, in the same place).
 */
export function discoverInstrument(ctx: StoryScene, id: BandId, after = 0): boolean {
  if (!findInstrument(ctx.state, id)) return false;
  const name = INSTRUMENTS.find((i) => i.id === id)!.name;
  ctx.notice(`ONE-DOG BAND: ${name}`, C.pink, after);
  // Where to play it: told with the first one found, and with the band complete.
  if (ctx.state.band.found.length === 1) ctx.notice('PLAY IT IN THE WONDERS BOOK (PAUSE)', C.pink, after + 0.5);
  else if (finaleUnlocked(ctx.state.band)) ctx.notice('THE WHOLE BAND PLAYS IN THE WONDERS BOOK', C.pink, after + 0.5);
  return true;
}

/**
 * He struck the radiator: the band's drummer, told once (`after` as for an instrument), with how
 * many instruments the band still lacks, and where the band is if he has found none yet.
 */
export function discoverRadiator(ctx: StoryScene, after = 0): boolean {
  if (!strikeRadiator(ctx.state)) return false;
  const band = ctx.state.band;
  const missing = BAND_IDS.length - band.found.length;
  ctx.notice('ONE-DOG BAND: A DRUMMER', C.pink, after);
  if (finaleUnlocked(band)) ctx.notice('THE WHOLE BAND PLAYS IN THE WONDERS BOOK', C.pink, after + 0.5);
  else ctx.notice(missing === 1 ? 'ONE MORE INSTRUMENT AND THE BAND PLAYS' : `${missing} MORE INSTRUMENTS AND THE BAND PLAYS`, C.pink, after + 0.5);
  if (band.found.length === 0) ctx.notice('THE BAND IS IN THE WONDERS BOOK (PAUSE)', C.pink, after + 1);
  return true;
}

/**
 * Played on the stage: found at once (the first time), its close-up after the playing's own words
 * (STORY.BAND.SHOW_DELAY), told after the close-up (its own time), all in the same place on the
 * screen and all on the scene's clock, so a walk that ends meanwhile loses nothing. `shown`: the
 * close-up shows only if no later playing asked for it again (it would start over).
 */
function found(ctx: StoryScene, id: BandPart, shown: () => boolean): void {
  const after = STORY.BAND.SHOW_DELAY + STORY.SHOWCASE.SECONDS;
  if (id === 'radiator') discoverRadiator(ctx, after);
  else discoverInstrument(ctx, id, after);
  ctx.later(STORY.BAND.SHOW_DELAY, () => {
    if (shown()) showInstrument(ctx, id);
  });
}

/** The Book's drawing of it, close up over the walk, with its line. */
export function showInstrument(ctx: StoryScene, id: BandPart): void {
  const line = id === 'radiator' ? RADIATOR.line : INSTRUMENTS.find((i) => i.id === id)!.line;
  ctx.showcase.showTexture(closeUpArt(id), line);
}

/** A place in a walk where an instrument is played. */
export interface BandSpotDef {
  id: BandPart;
  /** Where it is: a thing's place, or a person's. */
  at: (ctx: StoryScene) => Point;
  /** How near he must be (tiles): STORY.BAND.INSPECT_RADIUS by default. */
  radius?: number;
  /** How near he must be for the hint (tiles): STORY.BAND.HINT_RADIUS by default. */
  hintRadius?: number;
  /** Said once over it when he first comes near (while it has not been played): a few words. */
  hint: string;
  /** The thing on the stage, if there is one: its note shows until it is played. */
  thing?: (ctx: StoryScene) => BandThing | null;
  /** The playing: the animation, the sound, the words (the find is recorded after it). */
  play: (ctx: StoryScene) => void;
  /** An answer `after` seconds (the trumpet answering a bark). */
  answer?: { after: number; play: (ctx: StoryScene) => void };
}

/** The walk hooks that make a spot playable: give both to the walk (and chain your own onUpdate). */
export interface BandSpot {
  onPerform: (ctx: StoryScene, w: WalkState, mode: ActionMode) => boolean;
  onUpdate: (ctx: StoryScene, w: WalkState, dt: number) => void;
}

/**
 * A spot (made inside the sub-level's `script()`, so a restart starts it afresh): the action
 * button or B within reach plays it, every time; the first time finds it for the attempt. Only
 * a deliberate press does: walking past, a sword or a shield does nothing, and the autopilot never
 * presses there.
 */
export function bandSpot(def: BandSpotDef): BandSpot {
  let hinted = false;
  /** An answer is on its way (a second bark meanwhile gets no second one). */
  let answering = false;
  /** Playings so far: only the last one's close-up shows. */
  let plays = 0;
  const reveal = (ctx: StoryScene): void => {
    const n = ++plays;
    found(ctx, def.id, () => n === plays);
  };
  return {
    onPerform: (ctx, _w, mode) => {
      if (mode !== 'scene' && mode !== 'bark') return false;
      const p = def.at(ctx);
      const dx = p.x - ctx.player.gx;
      const dy = p.y - ctx.player.gy;
      if (Math.hypot(dx, dy) > (def.radius ?? STORY.BAND.INSPECT_RADIUS)) return false;
      ctx.player.face(dirFromGridVector(dx, dy, ctx.player.facing));
      if (!bandPlayed(ctx, def.id)) ctx.hushMusic();
      def.play(ctx);
      const answer = def.answer;
      if (!answer) reveal(ctx);
      else if (!answering) {
        answering = true;
        ctx.later(answer.after, () => {
          answering = false;
          answer.play(ctx);
          reveal(ctx);
        });
      }
      return true;
    },
    onUpdate: (ctx) => {
      const played = bandPlayed(ctx, def.id);
      const t = def.thing?.(ctx);
      if (t) t.cue = !played;
      if (hinted || played) return;
      const p = def.at(ctx);
      if (Math.hypot(p.x - ctx.player.gx, p.y - ctx.player.gy) <= (def.hintRadius ?? STORY.BAND.HINT_RADIUS)) {
        // Said over the thing itself, clear of the close-up and the notices at the top.
        hinted = true;
        ctx.say(def.hint, p, C.pink);
      }
    },
  };
}

/**
 * A calm walk of its own around an instrument: play it (the action, `action`, near it), or walk on
 * to the goal: the goal ends the walk whether it was played or not. Elsewhere the action says
 * "..." (a LOOK at nothing); with `action: 'BARK'` it is his plain bark.
 */
export function bandWalk(
  spot: BandSpot,
  def: Pick<WalkDef, 'objective' | 'goal' | 'noRun' | 'speed' | 'forage'> & { action?: string; onUpdate?: WalkDef['onUpdate'] },
): Step {
  const action = def.action ?? 'LOOK';
  return walk({
    objective: def.objective,
    goal: def.goal,
    noRun: def.noRun,
    speed: def.speed,
    forage: def.forage,
    action,
    onAction: action === 'BARK' ? undefined : (ctx) => ctx.say('...', { x: ctx.player.gx, y: ctx.player.gy }),
    onPerform: spot.onPerform,
    onUpdate: (ctx, w, dt) => {
      spot.onUpdate(ctx, w, dt);
      def.onUpdate?.(ctx, w, dt);
    },
  });
}

/** An instrument stood on the stage (gone with the stage), returned so the scene can play it. */
export function placeThing(ctx: StoryScene, kind: WorldThing, at: Point, z = 0): BandThing {
  const e = new BandThing(kind, at.x, at.y, z);
  ctx.world!.addEntity(e);
  return e;
}
