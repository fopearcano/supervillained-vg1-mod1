/** Script vocabulary: the stage, its actors and how they move. */
import type { MapKey } from '../../content/maps/storyMaps';
import { ensureCharacters } from '../../core/assets/build';
import type { PlayableCharacterKey } from '../../core/assets/manifest';
import type { Dir8 } from '../../core/math/projection';
import type { Actor, Behavior, Point, Who } from '../../entities/actor';
import type { Step } from '../engine/step';
import type { StageOptions } from '../engine/storyScene';
import { call } from './control';

/** Builds the stage (map) and places actors. */
export function stage(
  map: MapKey,
  actors: Array<{ name: string; who: Who; at: string | Point; face?: Dir8; behavior?: Behavior }> = [],
  opts: StageOptions = {},
): Step {
  return call((ctx) => {
    ctx.setStage(map, opts);
    for (const a of actors) ctx.addActor(a.name, a.who, a.at, a.behavior, a.face);
  });
}

export function actor(name: string, who: Who, at: string | Point, behavior?: Behavior, face?: Dir8): Step {
  return call((ctx) => void ctx.addActor(name, who, at, behavior, face));
}

export function behave(name: string, behavior: Behavior): Step {
  return call((ctx) => ctx.actor(name).setBehavior(behavior));
}

export function remove(name: string): Step {
  return call((ctx) => ctx.removeActor(name));
}

/** Moves an actor (or Zampanò with name 'zampano') to a marker and waits until it arrives. */
export function move(name: string, to: string | Point, speed = 2.4, run = false): Step {
  let target: Point = { x: 0, y: 0 };
  let a: Actor | null = null;
  let t = 0;
  return {
    start(ctx) {
      t = 0;
      target = ctx.marker(to);
      ctx.checkSpot(target, `${name}'s move`);
      if (name === 'zampano') return;
      a = ctx.actor(name);
      a.setBehavior({ kind: 'goto', to: target, speed, run });
    },
    update(dt, ctx) {
      t += dt;
      if (name === 'zampano') {
        const p = ctx.player;
        const dx = target.x - p.gx;
        const dy = target.y - p.gy;
        const d = Math.hypot(dx, dy);
        if (d < 0.2 || t > 8) {
          p.setIntent(0, 0);
          return 'done';
        }
        // Scripted walk: feed a screen-space intent toward the target.
        const sx = dx - dy;
        const sy = (dx + dy) / 2;
        const l = Math.hypot(sx, sy) || 1;
        p.setIntent((sx / l) * (run ? 1 : 0.7), (sy / l) * (run ? 1 : 0.7), run ? 'scripted' : false);
        return 'running';
      }
      return a!.arrived || t > 8 ? 'done' : 'running';
    },
  };
}

/** Moves without waiting (fire and forget). */
export function moveAsync(name: string, to: string | Point, speed = 2.4, run = false): Step {
  return call((ctx) => {
    const target = ctx.marker(to);
    ctx.checkSpot(target, `${name}'s move`);
    ctx.actor(name).setBehavior({ kind: 'goto', to: target, speed, run });
  });
}

export function face(name: string, dir: Dir8): Step {
  return call((ctx) => {
    if (name === 'zampano') ctx.player.face(dir);
    else ctx.actor(name).face(dir);
  });
}

/** Changes the controller's dog skin. This does not author a new playable campaign section. */
export function skin(key: PlayableCharacterKey): Step {
  return call((ctx) => {
    const skin = ctx.costume(key);
    void ensureCharacters([skin]);
    ctx.player.setSkin(skin);
  });
}

export function emote(name: string, anim: 'bark' | 'hurt' = 'bark'): Step {
  return call((ctx) => {
    if (name === 'zampano') ctx.player.startAction(anim === 'bark' ? 'bark' : 'hurt', 0.5);
    else ctx.actor(name).emote(anim);
  });
}
