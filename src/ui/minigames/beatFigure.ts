import { Container, Graphics, Sprite } from 'pixi.js';
import { STORY } from '../../config';
import { textures } from '../../core/assets';
import { ensureCharacters } from '../../core/assets/build';
import { animationFrame } from '../../core/assets/animationTiming';
import { CHARACTERS, textureName, type AnimDef, type CharacterKey } from '../../core/assets/manifest';

/**
 * Zampanò on a beat game's board (4.1, 4.3: ui/minigames/rhythmView.ts), in the costume the scene
 * gives him (`?as=`: the dog played): in the parade he marches a step for each beat struck; in the
 * rowing he sits facing the track and pulls an oar, drawn in code, for each beat struck. Drawing
 * only, from the game's clock and its beats struck. He stands inside RHYTHM_FIGURE around his foot
 * (ui/minigames/sideways.ts), where the layouts keep room for him.
 */
export type BeatPose = 'march' | 'row';

/** Seconds an oar stroke lasts on the board (as the boat's: drawing only). */
export const OAR_STROKE = 0.34;

/**
 * Where the oar's shaft starts, from his foot: his paws, sitting facing E (the delivered `sit`
 * frames). A `row` pose delivered later replaces it with its own point on each frame.
 */
const OAR_FROM = { x: 10, y: -9 } as const;

/**
 * The clock the standing poses (the parade's idle, the rowing's sit) loop on: seconds since the
 * game started. The beat clock `time` is negative through the count-in (from -START_DELAY), where
 * a looped animation would hold its first frame.
 */
export function poseClock(time: number): number {
  return Math.max(0, time + STORY.RHYTHM.START_DELAY);
}

/**
 * The frame of his walk for a step started `sinceHit` s ago (the beats struck so far: `hits`),
 * or null when there is none (no beat struck yet, or the step is over: he stands). Each beat
 * struck plays half of the walk cycle once, a left step then a right step, at its own holds. Pure.
 */
export function marchFrame(walk: AnimDef, sinceHit: number, hits: number): number | null {
  const half = Math.floor(walk.frames / 2);
  if (hits < 1 || sinceHit < 0 || half < 1) return null;
  const first = half * ((hits - 1) % 2);
  const holds = walk.frameDurationsMs?.slice(first, first + half) ?? Array.from({ length: half }, () => 1000 / walk.fps);
  let t = sinceHit * 1000;
  for (let i = 0; i < half; i++) {
    if (t < holds[i]!) return first + i;
    t -= holds[i]!;
  }
  return null;
}

/** The oar's swing for a stroke `sinceHit` s ago: 0 held ready, up to 1 at the middle of the stroke. Pure. */
export function oarStroke(sinceHit: number): number {
  if (sinceHit < 0 || sinceHit >= OAR_STROKE) return 0;
  return Math.sin((Math.PI * sinceHit) / OAR_STROKE);
}

export class BeatFigure extends Container {
  private readonly body: Sprite;
  /** The rowing's oar, its plank and the sea under it (empty in the parade). */
  private readonly oar = new Graphics();

  constructor(
    private readonly skin: CharacterKey,
    private readonly pose: BeatPose,
  ) {
    super();
    void ensureCharacters([skin]);
    this.body = new Sprite(textures.get(textureName(skin, pose === 'row' ? 'sit' : 'idle', 'E', 0)));
    this.body.anchor.set(0.5, 0.9);
    // The oar in front of him.
    this.addChild(this.body, this.oar);
  }

  /** Drawn at the game's clock `time` (s), the last beat struck at `lastHitAt` (-Infinity: none yet), `hits` struck. */
  draw(time: number, lastHitAt: number, hits: number): void {
    const since = time - lastHitAt;
    const pose = poseClock(time);
    const A = CHARACTERS[this.skin].anims;
    if (this.pose === 'march') {
      const f = marchFrame(A.walk!, since, hits);
      this.body.texture = textures.get(textureName(this.skin, f === null ? 'idle' : 'walk', 'E', f ?? animationFrame(A.idle!, pose)));
      this.oar.clear();
      return;
    }
    this.body.texture = textures.get(textureName(this.skin, 'sit', 'E', animationFrame(A.sit!, pose)));
    const s = oarStroke(since);
    // The blade swings out and up a little through the stroke, then waits ready in the water.
    const tx = Math.round(20 + 10 * s);
    const ty = Math.round(4 - 2 * s);
    const g = this.oar;
    g.clear();
    g.rect(-16, 3, 49, 2).fill(0x163a5a);
    g.rect(-16, 0, 45, 2).fill(0x7a5236);
    g.rect(-16, 0, 45, 1).fill(0xc49356);
    g.moveTo(OAR_FROM.x, OAR_FROM.y).lineTo(tx, ty).stroke({ width: 2, color: 0x442d37 });
    g.rect(tx - 2, ty - 1, 4, 2).fill(0xd5a96c);
    if (s > 0.2) {
      g.rect(tx - 3, 2, 1, 1).fill(0x578e96);
      g.rect(tx + 2, 2, 1, 1).fill(0x578e96);
    }
  }
}
