import { Container, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import { BARK } from '../../config';
import { DIRS8, type Dir8 } from '../../core/math/projection';
import { FLAT_GROUND, type CurvedGround } from '../../core/math/curve';

interface Wave {
  sprite: Sprite;
  ox: number;
  oy: number;
  dx: number;
  dy: number;
  t: number;
  life: number;
}

/**
 * Bark sound waves `)))`: three new sprites per bark travelling in the facing direction,
 * destroyed at the end of their life. In GameFx.above, after the digestion bubble.
 */
export class BarkWaves extends Container {
  private readonly waves: Wave[] = [];
  /** The curved world (World.curve): each wave is shown lower by its drop. */
  ground: CurvedGround = FLAT_GROUND;

  /** Three waves from `start` to `end` (screen px), 0.07 s apart, shown from their first update. */
  spawn(dir: Dir8, start: { x: number; y: number }, end: { x: number; y: number }): void {
    const tex = textures.get(spriteName('wave', DIRS8.indexOf(dir)));
    for (let k = 0; k < 3; k++) {
      const sprite = new Sprite(tex);
      sprite.tint = k === 1 ? 0x3ff0ff : 0xffffff;
      sprite.visible = false;
      this.addChild(sprite);
      this.waves.push({ sprite, ox: start.x, oy: start.y, dx: end.x - start.x, dy: end.y - start.y, t: -k * 0.07, life: BARK.RANGE / BARK.WAVE_SPEED + 0.12 });
    }
  }

  update(dt: number): void {
    // Bark sound waves `)))` travelling in the facing direction.
    for (let k = this.waves.length - 1; k >= 0; k--) {
      const w = this.waves[k]!;
      w.t += dt;
      if (w.t >= w.life) {
        w.sprite.destroy();
        this.waves.splice(k, 1);
        continue;
      }
      if (w.t < 0) continue;
      const u = w.t / w.life;
      w.sprite.visible = true;
      const x = w.ox + w.dx * u;
      const y = w.oy + w.dy * u;
      w.sprite.position.set(Math.round(x), Math.round(y + this.ground.dropAt(x, y)));
      w.sprite.scale.set(u < 0.5 ? 1 : 2);
      w.sprite.alpha = u < 0.75 ? 1 : 0.5;
    }
  }
}
