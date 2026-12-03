import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import type { Input } from '../../core/input';
import { PixelText } from '../../core/render/text/pixelText';
import { hex } from '../../core/util/color';
import type { CampaignState } from '../../systems/campaign/model';
import { C, frameRect } from '../widgets/retro';
import { Container, Graphics, Sprite } from 'pixi.js';

/**
 * Story HUD: sub-level id + title, current objective, the three meters
 * (Sentiment, Supervillained, Grace), an optional mode meter (nerve, thirst, listen) and MENU.
 */
export class StoryHud extends Container {
  /** It is its own root (callers read `.root`). */
  get root(): this {
    return this;
  }
  private readonly title = new PixelText('', { color: C.yellow, shadow: '#000000' });
  private readonly objective = new PixelText('', { color: C.white, shadow: '#000000', lineGap: 2 });
  private readonly meters = new Graphics();
  private readonly icons: Sprite[] = [];
  private readonly menu = new Graphics();
  private readonly menuLabel = new PixelText('MENU', { color: C.yellow, shadow: '#000000' }).setOrigin(1, 0);
  private readonly modeLabel = new PixelText('', { color: C.white, shadow: '#000000' }).setOrigin(0.5, 0);
  private readonly modeBar = new Graphics();
  private w = 216;
  private mode: { label: string; value: number; color: number } | null = null;
  private clock = 0;

  constructor(private readonly input: Input) {
    super();
    for (const key of ['tear', 'mask', 'halo'] as const) {
      const s = new Sprite(textures.get(spriteName(key)));
      this.icons.push(s);
    }
    this.root.addChild(this.title, this.objective, this.meters, ...this.icons, this.menu, this.menuLabel, this.modeBar, this.modeLabel);
  }

  layout(w: number, _h: number): void {
    this.w = w;
    this.title.position.set(4, 4);
    this.title.setStyle({ maxWidth: w - 70, lineGap: 2 });
    this.objective.position.set(4, 6 + this.title.textHeight + 4);
    this.objective.setStyle({ maxWidth: w - 78 });
    this.icons.forEach((s, k) => s.position.set(w - 62, 26 + k * 9));
    this.menu.clear();
    for (let k = 0; k < 3; k++) this.menu.rect(w - 17, 4 + k * 3, 13, 1).fill(hex(C.yellow));
    this.menuLabel.position.set(w - 3, 13);
    // Keeps its state: a resize must not turn it on under the pause menu.
    this.input.setButton({ id: 'menu', action: 'menu', x: w - 14, y: 12, r: 14, enabled: this.menuEnabled });
    this.modeLabel.position.set(Math.round(w / 2), 56);
  }

  setTitle(id: string, title: string): void {
    this.title.setText(`${id} ${title.toUpperCase()}`);
    this.objective.y = 6 + this.title.textHeight + 4;
  }

  setObjective(text: string): void {
    this.objective.setText(text);
    this.objectiveShown = text.length > 0;
  }

  private objectiveShown = false;

  /** The lowest HUD line on screen (the objective, or the mode bar under it): notices go below. */
  get bottom(): number {
    const obj = this.objectiveShown ? this.objective.y + this.objective.textHeight : 0;
    if (!this.mode) return obj;
    return Math.max(56, Math.round(obj + 3)) + 16;
  }

  setMode(m: { label: string; value: number; color: number } | null): void {
    this.mode = m;
  }

  /** The MENU button (one per game: Input's `menu` button is shared by every HUD). */
  private menuEnabled = true;

  setMenuEnabled(on: boolean): void {
    this.menuEnabled = on;
    const b = this.input.buttons.get('menu');
    if (b) b.enabled = on;
    this.menu.visible = this.menuLabel.visible = on;
  }

  update(dt: number, state: CampaignState): void {
    this.clock += dt;
    const g = this.meters;
    g.clear();
    const vals = [state.meters.sentiment, state.meters.supervillained, state.meters.grace];
    const cols = [0x5ac8ff, 0xe02030, 0xffd040];
    vals.forEach((v, k) => {
      const x = this.w - 51;
      const y = 28 + k * 9;
      g.rect(x, y, 46, 4).fill({ color: 0x000000, alpha: 0.55 });
      g.rect(x + 1, y + 1, Math.round((44 * v) / 100), 2).fill(cols[k]!);
      if (v >= 100 && k === 1 && Math.floor(this.clock * 4) % 2) g.rect(x, y, 46, 4).stroke({ width: 1, color: 0xffffff });
    });
    const m = this.mode;
    this.modeBar.clear();
    this.modeLabel.visible = !!m;
    if (m) {
      const bw = Math.min(120, this.w - 80);
      const x = Math.round(this.w / 2 - bw / 2);
      // Below the objective, however many lines it took.
      const top = Math.max(56, Math.round(this.objective.y + this.objective.textHeight + 3));
      const by = top + 10;
      this.modeLabel.setText(m.label);
      this.modeLabel.y = top;
      this.modeBar.rect(x, by, bw, 6).fill({ color: 0x000000, alpha: 0.6 });
      this.modeBar.rect(x + 1, by + 1, Math.max(0, Math.round((bw - 2) * Math.max(0, Math.min(1, m.value)))), 4).fill(m.color);
      frameRect(this.modeBar, x, by, bw, 6, hex(C.red));
    }
  }
}
