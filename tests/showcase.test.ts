import { describe, expect, it, vi } from 'vitest';
import { STORY } from '../src/config';
import { NoticeStack } from '../src/ui/hud/noticeStack';
import { Showcase, type ShowcaseView } from '../src/ui/story/showcase';

// No canvas: the close-up's picture, frame and caption are stand-ins that keep their place and
// size (a caption 8 px a glyph, wrapped at its width).
vi.mock('pixi.js', () => {
  class Point {
    x = 0;
    y = 0;
    set(x: number, y = x): void {
      this.x = x;
      this.y = y;
    }
  }
  class Container {
    visible = true;
    alpha = 1;
    readonly position = new Point();
    addChild(..._children: unknown[]): void {}
    destroy(): void {}
  }
  class Graphics extends Container {
    clear(): this {
      return this;
    }
    rect(): this {
      return this;
    }
    fill(): this {
      return this;
    }
    stroke(): this {
      return this;
    }
  }
  class Sprite extends Container {
    texture: unknown = { width: 1, height: 1 };
    roundPixels = false;
    readonly anchor = new Point();
    readonly scale = new Point();
  }
  return { Container, Graphics, Sprite };
});
vi.mock('../src/core/render/text/pixelText', () => ({
  PixelText: class {
    visible = true;
    alpha = 1;
    x = 0;
    y = 0;
    textWidth = 0;
    textHeight = 8;
    readonly position = {
      set: (x: number, y: number): void => {
        this.x = x;
        this.y = y;
      },
    };
    constructor(
      private text: string,
      readonly style: { maxWidth?: number },
    ) {
      this.measure();
    }
    setText(text: string): this {
      this.text = text;
      this.measure();
      return this;
    }
    private measure(): void {
      const perLine = Math.max(1, Math.floor((this.style.maxWidth ?? 1000) / 8));
      const lines = Math.max(1, Math.ceil(this.text.length / perLine));
      this.textWidth = Math.min(this.text.length, perLine) * 8;
      this.textHeight = lines * 8 + (lines - 1) * 2;
    }
    setStyle(s: { maxWidth: number }): this {
      Object.assign(this.style, s);
      this.measure();
      return this;
    }
    setOrigin(): this {
      return this;
    }
  },
}));

const S = STORY.SHOWCASE;
const tex = (side: number) => ({ width: side, height: side }) as never;

/** The close-up and what it reads, upright at 216 x h. */
function showcase(h: number, view: Partial<ShowcaseView> = {}) {
  const s = new Showcase({ leftHanded: () => false, playerX: () => 108, dialogueTop: () => null, hudBottom: () => 0, noticesBottom: () => 0, ...view });
  s.layout(216, h);
  const parts = s as unknown as { picture: { position: { y: number }; texture: unknown; scale: { x: number } }; caption: { textHeight: number } };
  return { s, parts, top: () => parts.picture.position.y - S.PAD };
}

describe('the close-up over a walk', () => {
  it('upright hangs under the HUD and the notices showing when it comes, never over his head', () => {
    // A kit piece (14 px, drawn 3 times as big) under an errand's tall HUD.
    const kit = showcase(468, { hudBottom: () => 95 });
    kit.s.showTexture(tex(14), "THE KNIGHT'S KIT: A SURCOAT (1/12)");
    expect(kit.parts.picture.scale.x).toBe(3);
    expect(kit.top()).toBe(95 + S.PAD);
    // A notice was showing (it ends at 120): it hangs below it.
    const under = showcase(468, { hudBottom: () => 95, noticesBottom: () => 120 });
    under.s.showTexture(tex(14), "THE KNIGHT'S KIT: A SURCOAT (1/12)");
    expect(under.top()).toBe(120 + S.PAD);
    // A shorter phone: no lower than HEAD px above the middle (its frame's foot).
    const short = showcase(384, { hudBottom: () => 95, noticesBottom: () => 120 });
    short.s.showTexture(tex(14), "THE KNIGHT'S KIT: A SURCOAT (1/12)");
    const boxH = 14 * 3 + S.PAD * 3 + short.parts.caption.textHeight;
    expect(short.top()).toBe(192 - S.HEAD - boxH);
    // The plunder's 96 px drawings: as low as his head allows on a tall phone; on a shorter one
    // they stay at TOP, as before, the HUD reading over them.
    const plunder = showcase(468, { hudBottom: () => 95 });
    plunder.s.showTexture(tex(96), 'A SILVER PATEN');
    expect(plunder.parts.picture.scale.x).toBe(1);
    const plunderH = 96 + S.PAD * 3 + plunder.parts.caption.textHeight;
    expect(plunder.top()).toBe(234 - S.HEAD - plunderH);
    expect(plunder.top()).toBeGreaterThan(S.TOP);
    const plunderShort = showcase(384, { hudBottom: () => 95 });
    plunderShort.s.showTexture(tex(96), 'A SILVER PATEN');
    expect(plunderShort.top()).toBe(S.TOP);
    // Without an errand's objective it hangs at TOP.
    const plain = showcase(468, { hudBottom: () => 40 });
    plain.s.showTexture(tex(14), 'A SURCOAT');
    expect(plain.top()).toBe(S.TOP);
  });

  it("is not cut short by the next pickup's: that one waits; a held one shows at once", () => {
    const { s, parts } = showcase(468);
    const kit = tex(14);
    const paten = tex(96);
    const enamel = tex(96);
    s.showTexture(kit, 'THE KIT');
    s.update(1);
    s.showTexture(paten, 'A PATEN');
    s.showTexture(enamel, 'AN ENAMEL');
    expect(parts.picture.texture).toBe(kit);
    s.update(S.SECONDS - 1 + 0.01);
    // The latest one waiting comes next, at once.
    expect(s.visible).toBe(true);
    expect(parts.picture.texture).toBe(enamel);
    s.update(S.SECONDS + 0.01);
    expect(s.visible).toBe(false);
    // A held one (the script's, over a line) replaces it, and drops what waited.
    s.showTexture(kit, 'THE KIT');
    s.showTexture(paten, 'A PATEN');
    const horses = tex(96);
    s.showTexture(horses, 'THE HORSES', { hold: true });
    expect(parts.picture.texture).toBe(horses);
    s.hide();
    s.update(S.SECONDS + 0.01);
    expect(s.visible).toBe(false);
  });
});

describe('the story notices upright', () => {
  it('say where the ones showing end (0 with none, or sideways)', () => {
    const layer = { addChild(): void {} } as never;
    const stack = new NoticeStack(layer, { bottom: 95, textBandBottom: 95 });
    stack.layout(216, 468);
    stack.update(0.01);
    expect(stack.uprightBottom).toBe(0);
    stack.push('A SCENT... SOMETHING OF A KNIGHT', '#ff0', 216, 0);
    stack.push('LATER', '#fff', 216, 1);
    stack.update(0.01);
    // One showing (two lines at 200 px), the delayed one not yet: under the first, with its gap.
    expect(stack.uprightBottom).toBe(95 + 6 + 18 + 4);
    stack.layout(468, 216);
    stack.update(0.01);
    expect(stack.uprightBottom).toBe(0);
  });
});
