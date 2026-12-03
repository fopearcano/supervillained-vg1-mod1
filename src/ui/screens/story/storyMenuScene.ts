import type { ChapterDef } from '../../../content/campaign/types';
import type { Game } from '../../../core/app/game';
import { PixelText } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import type { CampaignState } from '../../../systems/campaign/model';
import { Menu, type MenuItem } from '../../widgets/menu';
import { C } from '../../widgets/retro';
import { Container, Graphics } from 'pixi.js';

/** Level select: eight levels, progress, shards, the book. */
export class StoryMenuScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly bg = new Graphics();
  private readonly title = new PixelText('LEVELS', { color: C.yellow, outline: '#120818', glow: 'self', glowAlpha: 0.3 }).setOrigin(0.5, 0);
  private readonly sub = new PixelText('SUPERVILLAINED: CRUSADER', { color: '#9aa4c0', shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly menu: Menu;
  private readonly meters = new PixelText('', { color: C.white, shadow: '#000000', align: 'center', lineGap: 3 }).setOrigin(0.5, 0);
  private time = 0;
  private readonly onBack: () => void;

  constructor(
    private readonly game: Game,
    state: CampaignState,
    chapters: readonly ChapterDef[],
    actions: {
      play: (chapter: ChapterDef) => void;
      cont: () => void;
      book: () => void;
      back: () => void;
      unlocked: (chapter: ChapterDef) => boolean;
    },
  ) {
    this.onBack = actions.back;
    // CONTINUE once something is played; a new story starts from LEVEL 1 (the owner: no BEGIN row).
    const items: MenuItem[] = state.completed.length ? [{ label: 'CONTINUE', action: actions.cont, color: C.green }] : [];
    for (const ch of chapters) {
      const done = ch.subLevels.filter((s) => state.completed.includes(s.id)).length;
      const open = actions.unlocked(ch);
      items.push({
        label: open ? `${ch.number} ${(ch.menuTitle ?? ch.title).toUpperCase()} ${done}/${ch.subLevels.length}` : `${ch.number} ? ? ?`,
        action: () => (open ? actions.play(ch) : this.game.audio.play('empty')),
        color: !open ? '#5a5a6a' : done === ch.subLevels.length ? C.cyan : C.yellow,
      });
    }
    items.push({ label: 'WONDERS BOOK', action: actions.book, color: C.pink });
    items.push({ label: 'BACK', action: actions.back, color: C.white });
    this.menu = new Menu(items, 200, 14, 3);
    const m = state.meters;
    // Three lines: each fits the narrowest logical width (192 px, 24 glyphs).
    this.meters.setText(`SENTIMENT ${m.sentiment}  GRACE ${m.grace}\nSUPERVILLAINED ${m.supervillained}\nCOINS ${state.coins}`);
    this.root.addChild(this.bg, this.title, this.sub, this.meters, this.menu.root);
  }

  resize(w: number, h: number): void {
    this.bg.clear().rect(0, 0, w, h).fill(0x140a24);
    for (let k = 0; k < 40; k++) this.bg.rect((k * 53) % w, (k * 97) % h, 1, 1).fill({ color: 0xffffff, alpha: 0.5 });
    this.title.position.set(Math.round(w / 2), 10);
    this.sub.position.set(Math.round(w / 2), 22);
    this.meters.position.set(Math.round(w / 2), 34);
    this.menu.layout(w / 2, 70);
  }

  /** Android Back: BACK to the title, as Escape does. */
  back(): void {
    this.onBack();
  }

  update(dt: number): void {
    this.time += dt;
    if (this.game.input.consume('back')) return this.back();
    if (this.time > 0.3) this.menu.update(dt, this.game.input);
  }
}
