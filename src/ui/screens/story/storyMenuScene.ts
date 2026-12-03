import type { ChapterDef } from '../../../content/campaign/types';
import { isLandscape } from '../../../core/app/display';
import type { Game } from '../../../core/app/game';
import { pixelFont } from '../../../core/render/text/pixelFont';
import { PixelText, type Span } from '../../../core/render/text/pixelText';
import type { Scene } from '../../../core/scene/scene';
import type { CampaignState } from '../../../systems/campaign/model';
import { Menu, type MenuItem } from '../../widgets/menu';
import { C } from '../../widgets/retro';
import { Container, Graphics } from 'pixi.js';

/** The game's name under LEVELS, and on two lines in a narrow column (sideways on a 4:3 tablet). */
const SUB = 'SUPERVILLAINED: CRUSADER';
const SUB_TWO_LINES = 'SUPERVILLAINED\nCRUSADER';

/**
 * The meters in the left column held sideways, `maxChars` glyphs wide: one a line ("GRACE 75");
 * when one of them does not fit (SUPERVILLAINED 30 on a 4:3 tablet), each name over its value, the
 * values in yellow, so a value never sits alone under the wrong name. Pure (tested).
 */
export function sidewaysMeters(rows: ReadonlyArray<readonly [name: string, value: number]>, maxChars: number): string | Span[] {
  if (rows.every(([name, value]) => `${name} ${value}`.length <= maxChars)) return rows.map(([name, value]) => `${name} ${value}`).join('\n');
  return rows.flatMap(([name, value], k): Span[] => [{ text: `${k > 0 ? '\n' : ''}${name}\n` }, { text: String(value), color: C.yellow }]);
}

/** Level select: eight levels, progress, shards, the book. */
export class StoryMenuScene implements Scene {
  readonly root = new Container();
  readonly pausesBelow = true;
  private readonly bg = new Graphics();
  private readonly title = new PixelText('LEVELS', { color: C.yellow, outline: '#120818', glow: 'self', glowAlpha: 0.3 }).setOrigin(0.5, 0);
  private readonly sub = new PixelText(SUB, { color: '#9aa4c0', shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly menu: Menu;
  private readonly meters = new PixelText('', { color: C.white, shadow: '#000000', align: 'center', lineGap: 3 }).setOrigin(0.5, 0);
  private time = 0;
  private readonly onBack: () => void;
  /** The meters upright (three lines, the narrowest width) and sideways (sidewaysMeters, in the left column). */
  private readonly metersText: string;
  private readonly meterRows: ReadonlyArray<readonly [string, number]>;
  /** The texts are styled for a view held sideways. */
  private sideways = false;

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
    this.metersText = `SENTIMENT ${m.sentiment}  GRACE ${m.grace}\nSUPERVILLAINED ${m.supervillained}\nCOINS ${state.coins}`;
    this.meterRows = [
      ['SENTIMENT', m.sentiment],
      ['GRACE', m.grace],
      ['SUPERVILLAINED', m.supervillained],
      ['COINS', state.coins],
    ];
    this.meters.setText(this.metersText);
    this.root.addChild(this.bg, this.title, this.sub, this.meters, this.menu.root);
  }

  resize(w: number, h: number): void {
    this.bg.clear().rect(0, 0, w, h).fill(0x140a24);
    for (let k = 0; k < 40; k++) this.bg.rect((k * 53) % w, (k * 97) % h, 1, 1).fill({ color: 0xffffff, alpha: 0.5 });
    if (isLandscape(w, h)) return this.layoutSideways(w, h);
    if (this.sideways) {
      this.sideways = false;
      this.title.setStyle({ scale: 1 });
      this.sub.setText(SUB).setStyle({ maxWidth: 0, align: 'left' });
      this.meters.setStyle({ maxWidth: 0 }).setText(this.metersText);
    }
    this.title.position.set(Math.round(w / 2), 10);
    this.sub.position.set(Math.round(w / 2), 22);
    this.meters.position.set(Math.round(w / 2), 34);
    this.menu.layout(w / 2, 70);
  }

  /**
   * Sideways: the heading and the meters in a column on the left, the levels on the right (one
   * column of buttons; in columns if the view is too short even for that).
   */
  private layoutSideways(w: number, h: number): void {
    const margin = 8;
    const room = h - 12;
    const menuW = this.menu.widthWithin(room);
    const leftW = w - menuW - margin * 3;
    if (!this.sideways) {
      this.sideways = true;
      this.title.setStyle({ scale: 2 });
    }
    // A column too narrow for a line (a 4:3 tablet): the game's name on two lines, each meter's
    // name over its value.
    const chars = Math.floor(leftW / pixelFont().advance);
    this.sub.setText(SUB.length <= chars ? SUB : SUB_TWO_LINES).setStyle({ maxWidth: leftW, align: 'center' });
    this.meters.setText(sidewaysMeters(this.meterRows, chars)).setStyle({ maxWidth: leftW });
    const cx = Math.round(margin + leftW / 2);
    const headH = this.title.textHeight + 8 + this.sub.textHeight + 10 + this.meters.textHeight;
    const top = Math.max(margin, Math.round((h - headH) / 2));
    this.title.position.set(cx, top);
    this.sub.position.set(cx, top + this.title.textHeight + 8);
    this.meters.position.set(cx, top + this.title.textHeight + 8 + this.sub.textHeight + 10);
    this.menu.layout(w - margin - menuW / 2, Math.round((h - this.menu.heightWithin(room)) / 2), room);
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
