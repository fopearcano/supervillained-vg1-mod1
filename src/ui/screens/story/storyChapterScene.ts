import type { ChapterDef, SubLevelDef } from '../../../content/campaign/types';
import type { Game } from '../../../core/app/game';
import { PixelText } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import type { CampaignState } from '../../../systems/campaign/model';
import { Menu, type MenuItem } from '../../widgets/menu';
import { C } from '../../widgets/retro';
import { Container, Graphics } from 'pixi.js';

/** One level's sub-levels: replay any finished scene, or go on with the next one. */
export class StoryChapterScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly bg = new Graphics();
  private readonly title: PixelText;
  private readonly note = new PixelText('REPLAYS DO NOT CHANGE THE CAMPAIGN', { color: '#9aa4c0', shadow: '#000000', align: 'center' }).setOrigin(0.5, 0);
  private readonly menu: Menu;
  private time = 0;

  constructor(
    private readonly game: Game,
    state: CampaignState,
    ch: ChapterDef,
    private readonly actions: { play: (sub: SubLevelDef) => void; back: () => void },
  ) {
    this.title = new PixelText(`LEVEL ${ch.number}\n${ch.title.toUpperCase()}`, { color: C.yellow, outline: '#120818', glow: 'self', glowAlpha: 0.3, align: 'center', lineGap: 4 }).setOrigin(0.5, 0);
    const firstOpen = ch.subLevels.findIndex((s) => !state.completed.includes(s.id));
    const items: MenuItem[] = ch.subLevels.map((sub, k) => {
      const done = state.completed.includes(sub.id);
      const open = done || k === firstOpen;
      // Fit the 200-px row: cut at a word boundary and mark the cut.
      let label = `${sub.id} ${sub.title.toUpperCase()}`;
      if (label.length > 24) {
        const cut = label.slice(0, 22);
        label = (label[22] === ' ' ? cut : cut.replace(/\s+\S*$/, '')).trimEnd() + '..';
      }
      return {
        label: open ? label : `${sub.id} ? ? ?`,
        action: () => (open ? actions.play(sub) : this.game.audio.play('empty')),
        color: !open ? '#5a5a6a' : done ? C.cyan : C.yellow,
      };
    });
    items.push({ label: 'BACK', action: actions.back, color: C.white });
    this.menu = new Menu(items, 200, 14, 3);
    this.root.addChild(this.bg, this.title, this.note, this.menu.root);
  }

  resize(w: number, h: number): void {
    this.bg.clear().rect(0, 0, w, h).fill(0x140a24);
    this.title.position.set(Math.round(w / 2), 12);
    this.note.setStyle({ maxWidth: w - 16 });
    this.note.position.set(Math.round(w / 2), 42);
    this.menu.layout(w / 2, 42 + this.note.textHeight + 10);
  }

  /** Android Back: back to the story menu, as Escape does. */
  back(): void {
    this.actions.back();
  }

  update(dt: number): void {
    this.time += dt;
    const input = this.game.input;
    if (input.consume('menu') || input.consume('back')) return this.actions.back();
    if (this.time > 0.3) this.menu.update(dt, input);
  }
}
