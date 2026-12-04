import { describe, expect, it, vi } from 'vitest';
import { Actor } from '../src/entities/actor';
import type { Entity } from '../src/entities/entity';
import type { GameMap } from '../src/systems/world/map';
import { CHARACTERS } from '../src/core/assets/manifest';

vi.mock('pixi.js', () => {
  class Container {
    addChild(_child: unknown): void {}
    destroy(_options: unknown): void {}
  }
  class Sprite {
    roundPixels = false;
    constructor(public texture: unknown) {}
  }
  return { Container, Sprite };
});
vi.mock('../src/core/assets', () => ({ textures: { get: (name: string) => name } }));

describe('the Professor on stage (a figure bigger than the cast: CharacterDef.body)', () => {
  it('takes his own box and step, and fades like a tall prop when Zampanò is behind him', () => {
    const prof = new Actor('prof', 'professor', 0, 0);
    expect(prof.cullBox).toEqual(CHARACTERS.professor.body!.box);
    expect(prof.fadeable).toBe(true);
  });

  it('leaves the cast as it was: their 30 x 35 box, no fade', () => {
    const jack = new Actor('jack', 'jack', 0, 0);
    expect(jack.cullBox).toEqual({ x: -15, y: -32, w: 30, h: 35 });
    expect(jack.fadeable).toBe(false);
  });

  it('plays his talk (the bark slot) and goes back to idle, facing Zampanò', () => {
    const prof = new Actor('prof', 'professor', 0, 0);
    const map = { moveCircle: vi.fn((x: number, y: number, dx: number, dy: number) => ({ x: x + dx, y: y + dy, blocked: false })) };
    const player = { gx: -3, gy: 0 } as Entity;
    prof.setBehavior({ kind: 'idle', face: 'player' });
    prof.playAction('bark');
    prof.step(0.1, map as unknown as GameMap, player);
    expect(prof.animator!.anim).toBe('bark');
    for (let k = 0; k < 10; k++) prof.step(0.1, map as unknown as GameMap, player);
    expect(prof.animator!.anim).toBe('idle');
    // Zampanò straight up the screen's left: he turns that way (grid -x).
    expect(prof.facing.x).toBeLessThan(0);
  });
});

describe('the delivered 120 px men (core/assets/nativeCast.ts)', () => {
  it.each(['bishop', 'cook', 'greek', 'householdWoman', 'envoy', 'venetian', 'sailmaker', 'knight', 'prince', 'pilgrim', 'clerk', 'fulk'])(
    '%s stands as a man: his measured box, a man\'s step, fading when Zampanò is behind him',
    (key) => {
      const man = new Actor(key, key as 'knight', 0, 0);
      expect(man.cullBox).toEqual(CHARACTERS[key as 'knight'].body!.box);
      expect(man.cullBox.h).toBeGreaterThan(97);
      expect(CHARACTERS[key as 'knight'].body!.radius).toBe(0.45);
      expect(man.fadeable).toBe(true);
    },
  );

  it('the blind Doge stays a hound at the dogs\' scale', () => {
    const doge = new Actor('doge', 'doge', 0, 0);
    expect(CHARACTERS.doge.body).toBeUndefined();
    expect([CHARACTERS.doge.frameW, CHARACTERS.doge.anchorY]).toEqual([40, 36]);
    expect(doge.fadeable).toBe(false);
  });
});
