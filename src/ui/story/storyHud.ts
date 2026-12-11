import { isLandscape } from '../../core/app/display';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import type { Input } from '../../core/input';
import { PixelText } from '../../core/render/text/pixelText';
import { hex } from '../../core/util/color';
import type { CampaignState } from '../../systems/campaign/model';
import { C, frameRect } from '../widgets/retro';
import { HUD_COLUMN, SIDEWAYS_HUD, sidewaysColumnPlates, textPlate, type Rect } from './storyHudLayout';
import { Container, Graphics, Sprite } from 'pixi.js';

/** The meters' column's lower edge sideways (storyHudLayout.ts). */
const METERS_BOTTOM = SIDEWAYS_HUD.METERS_BOTTOM;
/** The right-hand column: MENU and the meters (storyHudLayout.ts, where its sideways plates are cut). */
const COL = HUD_COLUMN;

/**
 * Story HUD: sub-level id + title, current objective, the three meters
 * (Sentiment, Supervillained, Grace), an optional mode meter (nerve, thirst, listen) and MENU.
 * Sideways (a view wider than tall) the mode meter comes up right under the objective (centred,
 * clear of the meters on the right), so the HUD keeps to the top of the short view, and every
 * block sits on a dark translucent plate (storyHudLayout.ts): the stage runs up to the top edge
 * there, and yellow text on 7.1's sand, or the meters over a wall, would not read.
 */
export class StoryHud extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  /** Sideways: the plates behind the title, the objective, MENU and the meters (empty upright). */
  private readonly plates = new Graphics();
  /** What the plates were drawn for (redrawn only when it changes: the objective is set every frame in some walks). */
  private platesKey = '';
  private readonly title = new PixelText('', { color: C.yellow, shadow: '#000000' });
  private readonly objective = new PixelText('', { color: C.white, shadow: '#000000', lineGap: 2 });
  private readonly meters = new Graphics();
  private readonly icons: Sprite[] = [];
  private readonly menu = new Graphics();
  private readonly menuLabel = new PixelText('MENU', { color: C.yellow, shadow: '#000000' }).setOrigin(1, 0);
  private readonly modeLabel = new PixelText('', { color: C.white, shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly modeBar = new Graphics();
  private w = 216;
  /** The view is wider than tall (laid out sideways). */
  private sideways = false;
  private mode: { label: string; value: number; color: number } | null = null;
  private clock = 0;

  constructor(private readonly input: Input) {
    super();
    for (const key of ['hudTear', 'hudMask', 'hudHalo'] as const) {
      const s = new Sprite(textures.get(spriteName(key)));
      this.icons.push(s);
    }
    this.root.addChild(this.plates, this.title, this.objective, this.meters, ...this.icons, this.menu, this.menuLabel, this.modeBar, this.modeLabel);
  }

  layout(w: number, h: number): void {
    this.w = w;
    this.sideways = isLandscape(w, h);
    this.title.position.set(4, 4);
    this.title.setStyle({ maxWidth: w - 70, lineGap: 2 });
    this.objective.position.set(4, 6 + this.title.textHeight + 4);
    this.objective.setStyle({ maxWidth: w - 78 });
    this.icons.forEach((s, k) => s.position.set(w - COL.ICON_X, COL.ICON_Y + k * COL.ROW));
    this.menu.clear();
    for (let k = 0; k < 3; k++) this.menu.rect(w - COL.MENU_ICON_X, COL.MENU_ICON_Y + k * 3, COL.MENU_ICON_W, 1).fill(hex(C.yellow));
    this.menuLabel.position.set(w - COL.LABEL_RIGHT, COL.LABEL_Y);
    // Keeps its state: a resize must not turn it on under the pause menu.
    this.input.setButton({ id: 'menu', action: 'menu', x: w - 14, y: 12, r: 14, enabled: this.menuEnabled });
    this.modeLabel.position.set(Math.round(w / 2), 56);
    this.drawPlates();
  }

  setTitle(id: string, title: string): void {
    this.title.setText(`${id} ${title.toUpperCase()}`);
    this.objective.y = 6 + this.title.textHeight + 4;
    this.drawPlates();
  }

  setObjective(text: string): void {
    this.objective.setText(text);
    this.objectiveShown = text.length > 0;
    this.drawPlates();
  }

  /**
   * Sideways: a plate behind the title, the objective (each as wide as its text, one under the
   * other), MENU and the meters. Upright: none (the HUD sits on the dark margin round the map).
   */
  private drawPlates(): void {
    const t = this.title;
    const o = this.objective;
    const key = this.sideways ? `${this.w}|${t.textWidth}x${t.textHeight}|${this.objectiveShown ? `${o.y}|${o.textWidth}x${o.textHeight}` : '-'}|${this.menuEnabled}` : '';
    if (key === this.platesKey) return;
    this.platesKey = key;
    const g = this.plates;
    g.clear();
    if (!this.sideways) return;
    const rects: Rect[] = [];
    const title = textPlate(t.x, t.y, t.textWidth, t.textHeight);
    if (this.objectiveShown) {
      const obj = textPlate(o.x, o.y, o.textWidth, o.textHeight);
      // The title's plate reaches down to the objective's: one block, stepped to each line's width.
      title.h = obj.y - title.y;
      rects.push(title, obj);
    } else rects.push(title);
    rects.push(...sidewaysColumnPlates(this.w, this.menuEnabled));
    for (const r of rects) g.rect(r.x, r.y, r.w, r.h).fill({ color: SIDEWAYS_HUD.PLATE, alpha: SIDEWAYS_HUD.PLATE_ALPHA });
  }

  private objectiveShown = false;

  /**
   * The lowest HUD line on screen (the objective, or the mode bar under it): notices go below.
   * Sideways the meters' column on the right counts too (the text is short there).
   */
  get bottom(): number {
    if (this.sideways) return Math.max(METERS_BOTTOM, this.mode ? this.sidewaysModeTop() + 16 : Math.round(this.textBottom()));
    const obj = this.objectiveShown ? this.objective.y + this.objective.textHeight : 0;
    if (!this.mode) return obj;
    return Math.max(56, Math.round(obj + 3)) + 16;
  }

  /**
   * Sideways: the lower edge of the plates behind the title, the objective and the mode meter
   * (MENU and the meters' column on the right aside): the notices may start right under it, beside
   * the column (ui/hud/noticeStack.ts). Upright: `bottom`.
   */
  get textBandBottom(): number {
    if (!this.sideways) return this.bottom;
    const p = SIDEWAYS_HUD.PAD;
    return this.mode ? this.sidewaysModeTop() + 16 + p : Math.round(this.textBottom()) + 1 + p;
  }

  setMode(m: { label: string; value: number; color: number } | null): void {
    this.mode = m;
  }

  /** The text's lower edge: the objective's, or the title's while there is none. */
  private textBottom(): number {
    return this.objectiveShown ? this.objective.y + this.objective.textHeight : this.title.y + this.title.textHeight;
  }

  /**
   * Sideways: the mode meter's label right under the text (its bar 10 px lower), its plate just
   * under the text's.
   */
  private sidewaysModeTop(): number {
    return Math.round(this.textBottom() + 1 + SIDEWAYS_HUD.PAD * 2);
  }

  /** The MENU button (one per game: Input's `menu` button is shared by every HUD). */
  private menuEnabled = true;

  setMenuEnabled(on: boolean): void {
    this.menuEnabled = on;
    const b = this.input.buttons.get('menu');
    if (b) b.enabled = on;
    this.menu.visible = this.menuLabel.visible = on;
    this.drawPlates();
  }

  update(dt: number, state: CampaignState): void {
    this.clock += dt;
    const g = this.meters;
    g.clear();
    const vals = [state.meters.sentiment, state.meters.supervillained, state.meters.grace];
    const cols = [0x5ac8ff, 0xe02030, 0xffd040];
    vals.forEach((v, k) => {
      const x = this.w - COL.BAR_X;
      const y = COL.BAR_Y + k * COL.ROW;
      g.rect(x, y, COL.BAR_W, COL.BAR_H).fill({ color: 0x000000, alpha: 0.55 });
      g.rect(x + 1, y + 1, Math.round(((COL.BAR_W - 2) * v) / 100), COL.BAR_H - 2).fill(cols[k]!);
      if (v >= 100 && k === 1 && Math.floor(this.clock * 4) % 2) g.rect(x, y, COL.BAR_W, COL.BAR_H).stroke({ width: 1, color: 0xffffff });
    });
    const m = this.mode;
    this.modeBar.clear();
    this.modeLabel.visible = !!m;
    if (m) {
      const bw = Math.min(120, this.w - 80);
      const x = Math.round(this.w / 2 - bw / 2);
      // Below the objective, however many lines it took (upright, below the meters too).
      const top = this.sideways ? this.sidewaysModeTop() : Math.max(56, Math.round(this.objective.y + this.objective.textHeight + 3));
      const by = top + 10;
      this.modeLabel.setText(m.label);
      this.modeLabel.y = top;
      if (this.sideways) {
        // Its plate round the label and the bar, from the text's plate down.
        const p = SIDEWAYS_HUD.PAD;
        const lw = this.modeLabel.textWidth;
        const lx = Math.round(this.w / 2) - Math.round(lw / 2);
        const x0 = Math.min(lx, x) - p;
        const x1 = Math.max(lx + lw + 1, x + bw) + p;
        this.modeBar.rect(x0, top - p, x1 - x0, by + 6 + p - (top - p)).fill({ color: SIDEWAYS_HUD.PLATE, alpha: SIDEWAYS_HUD.PLATE_ALPHA });
      }
      this.modeBar.rect(x, by, bw, 6).fill({ color: 0x000000, alpha: 0.6 });
      this.modeBar.rect(x + 1, by + 1, Math.max(0, Math.round((bw - 2) * Math.max(0, Math.min(1, m.value)))), 4).fill(m.color);
      frameRect(this.modeBar, x, by, bw, 6, hex(C.red));
    }
  }
}
