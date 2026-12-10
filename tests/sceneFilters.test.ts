import type { Container } from 'pixi.js';
import { describe, expect, it, vi } from 'vitest';
import type { Game } from '../src/core/app/game';
import { SceneManager } from '../src/core/scene/scene';
import { SupervillainedScene } from '../src/ui/screens/supervillainedScene';
import { TitleLogo } from '../src/ui/screens/title/titleLogo';

// PIXI destroys a container without its filters (DECISIONS.md, the open bugs fixed): the objects that make one destroy
// it when they go. Their drawing needs no WebGL here; the filters only say whether they were destroyed.
const h = vi.hoisted(() => {
  const filters: Array<{ gone: boolean }> = [];
  class StubFilter {
    gone = false;
    constructor() {
      filters.push(this);
    }
    destroy(): void {
      this.gone = true;
    }
  }
  /** PIXI's BlurFilter: its own filter and two passes, each a filter destroyed on its own. */
  class StubBlur extends StubFilter {
    readonly blurXFilter = new StubFilter();
    readonly blurYFilter = new StubFilter();
  }
  /** Any call a drawing makes (position.set, anchor.set, clear().rect().fill()...) is accepted. */
  class Stub {
    filters: unknown[] = [];
    constructor() {
      return new Proxy(this, { get: (t, k, r) => (k in t ? Reflect.get(t, k, r) : new Proxy(() => r, { get: () => () => r })) });
    }
    destroy(): void {}
  }
  return { filters, StubFilter, StubBlur, Stub };
});

vi.mock('pixi.js', () => ({ BlurFilter: h.StubBlur, Container: h.Stub, Graphics: h.Stub, Sprite: h.Stub }));
vi.mock('../src/core/render/filters/textGlitchFilter', () => ({ TextGlitchFilter: h.StubFilter }));
vi.mock('../src/core/render/text/pixelText', () => ({ PixelText: h.Stub }));
vi.mock('../src/ui/widgets/logo', () => ({ logoTexture: () => ({}), logoWidth: () => 100 }));
vi.mock('../src/core/assets', () => ({ textures: { get: () => ({}) } }));
vi.mock('../src/core/assets/manifest', () => ({ spriteName: () => '' }));
// The snap's picture never arrives: the scene waits, as it does while the PNG decodes.
vi.mock('../src/core/assets/titleArt', () => ({ loadTitleArt: () => new Promise(() => {}), titleTexture: () => ({}) }));

const stack = () => new SceneManager({ addChild: () => {}, removeChild: () => {} } as unknown as Container, { width: 216, height: 400 });

describe('per-scene filters are destroyed with what owns them (DECISIONS.md, the open bugs fixed)', () => {
  it('"You\'ve been supervillained": its halo\'s blur goes when the scene leaves the stack', () => {
    const scenes = stack();
    h.filters.length = 0;
    const sv = new SupervillainedScene({} as Game, () => {});
    // The blur and its horizontal and vertical passes.
    expect(h.filters.length).toBe(3);
    scenes.push(sv);
    expect(h.filters.map((f) => f.gone)).toEqual([false, false, false]);
    // As WalkFlow takes it off for Level End (the story's replaceAll disposes it the same way).
    scenes.remove(sv);
    expect(h.filters.map((f) => f.gone)).toEqual([true, true, true]);
  });

  it("the title's lettering: its glitch goes with it", () => {
    h.filters.length = 0;
    const logo = new TitleLogo();
    const [glitch] = h.filters;
    expect(glitch!.gone).toBe(false);
    logo.destroy({ children: true });
    expect(glitch!.gone).toBe(true);
  });
});
