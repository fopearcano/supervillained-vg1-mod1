import { Sprite } from 'pixi.js';
import { STORY } from '../config';
import { Entity } from '../entities/entity';
import { WORLD_ANCHOR, worldArt, type WorldThing } from '../ui/story/band/bandWorldArt';

/** How far the note bobs over a thing not yet played, and how fast (px, Hz). */
const NOTE_BOB = 2;
const NOTE_RATE = 1.3;

/**
 * One of the One-Dog Band's instruments standing on the stage (the pulley's hoist, a trumpet in a
 * trumpeter's hands, the chalk stub, the cook's pot, the radiator): not solid, depth-sorted like a
 * prop, with a pink note bobbing over it while it has not been played in this attempt (`cue`).
 * `strike()` moves it for STORY.BAND.THING_ANIM: the pulley turns, the stub scrapes, the pestle
 * comes down on the dent, the radiator shakes; the trumpet is raised or `lowered`.
 */
export class BandThing extends Entity {
  private readonly body: Sprite;
  private readonly note: Sprite;
  private time = 0;
  private struck = 0;
  /** The note shows over it (the scene clears it once the thing is played). */
  cue = true;
  /** The trumpet's bell lowered, at whoever is near. */
  lowered = false;
  /** Drawn the other way round (a trumpet held to the left). */
  mirrored = false;

  constructor(
    readonly kind: WorldThing,
    gx: number,
    gy: number,
    z = 0,
  ) {
    super();
    const tex = worldArt(kind, 0);
    const a = WORLD_ANCHOR[kind];
    this.body = new Sprite(tex);
    this.body.anchor.set(a.x, a.y);
    this.body.roundPixels = true;
    this.note = new Sprite(worldArt('note', 0));
    this.note.anchor.set(0.5, 1);
    this.note.roundPixels = true;
    this.addChild(this.body, this.note);
    this.setPosition(gx, gy);
    this.z = z;
    const top = Math.round(tex.height * a.y) + 14;
    this.cullBox = { x: -Math.round(tex.width * a.x) - 2, y: -top, w: tex.width + 4, h: top + Math.round(tex.height * (1 - a.y)) };
    this.place();
    this.sync(1);
  }

  /** Played: it moves for a moment (sound and words are the scene's). */
  strike(): void {
    this.struck = STORY.BAND.THING_ANIM;
  }

  override update(dt: number): void {
    this.time += dt;
    this.struck = Math.max(0, this.struck - dt);
    this.place();
  }

  /** The frame, the shake and the note, from the time and the strike. */
  private place(): void {
    const k = this.struck / STORY.BAND.THING_ANIM;
    const tick = Math.floor(this.time * 20);
    let frame = 0;
    let dx = 0;
    switch (this.kind) {
      case 'pulley':
        frame = k > 0 ? Math.floor(this.time * 14) : 0;
        break;
      case 'trumpet':
        frame = this.lowered ? 1 : 0;
        dx = k > 0.6 ? -1 : 0;
        break;
      case 'stub':
        frame = k > 0 ? (tick % 2 === 0 ? 1 : 0) : 0;
        break;
      case 'pot':
        frame = k > 0.55 ? 1 : 0;
        dx = k > 0 && k <= 0.55 ? (tick % 2 === 0 ? 1 : -1) : 0;
        break;
      case 'radiator':
        dx = k > 0 ? (tick % 2 === 0 ? 1 : -1) : 0;
        break;
      case 'board':
        break;
    }
    this.body.texture = worldArt(this.kind, frame);
    this.body.scale.x = this.mirrored ? -1 : 1;
    this.body.x = dx;
    const a = WORLD_ANCHOR[this.kind];
    const top = Math.round(this.body.texture.height * a.y);
    this.note.visible = this.cue;
    this.note.texture = worldArt('note', Math.floor(this.time * NOTE_RATE * 2) % 2);
    this.note.position.set(0, -top - 3 - Math.round((Math.sin(this.time * NOTE_RATE * Math.PI * 2) + 1) * NOTE_BOB * 0.5));
  }
}
