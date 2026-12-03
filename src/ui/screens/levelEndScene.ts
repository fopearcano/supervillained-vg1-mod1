import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import { textures } from '../../core/assets';
import { spriteName } from '../../core/assets/manifest';
import { PixelText } from '../../core/render/text/pixelText';
import { formatScore, formatTime, type LevelStats } from '../../systems/greenZone/scoring';
import type { LevelDef } from '../../systems/world/level';
import { Menu, type MenuItem } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C, retroBox } from '../widgets/retro';
import { COVER_INSET } from '../hud/greenZoneHudLayout';
import { Graphics, Sprite } from 'pixi.js';
import { LEVEL_END_FIGURES_W, levelEndSideways } from './levelEndLayout';


export interface LevelResult {
  stats: LevelStats;
  health: number;
  stars: number;
  timeBonus: number;
  starBonus: number;
  total: number;
  newBest: boolean;
  /** The coins kept with this run's (the story's), shown in brackets; null: nothing keeps them (no total). */
  coinsTotal: number | null;
  hasNext: boolean;
  /** Label of the NEXT button (CONTINUE when the story goes on). */
  nextLabel?: string;
}

/** End of level: stats, stars popping one by one, bonuses, NEXT / RETRY. */
export class LevelEndScene extends Overlay {
  private readonly box = new Graphics();
  private readonly title = big('GOOD BOY!', C.yellow, 2);
  /** GOOD BOY!'s own alignment and line gap: what splitTitle(false) puts back. */
  private readonly titleStyle = { align: this.title.style.align, lineGap: this.title.style.lineGap };
  private readonly subtitle: PixelText;
  private readonly lines: PixelText[] = [];
  private readonly stars: Sprite[] = [];
  private readonly bonus: PixelText;
  private readonly total: PixelText;
  private readonly best = big('NEW BEST!', C.green, 1);
  private readonly menu: Menu;
  private starsShown = 0;
  private skip = false;
  /** GOOD BOY! on two lines (sideways, a left column too narrow for one). */
  private titleSplit = false;
  /** LEVEL N COMPLETE, and its own alignment and line gap (what splitSubtitle(false) puts back). */
  private readonly subtitleText: string;
  private readonly subtitleStyle: { align: PixelText['style']['align']; lineGap: number };
  /** LEVEL N COMPLETE on two lines (sideways, a small tablet). */
  private subtitleSplit = false;
  /** Callback fired when a star pops (sound hook). */
  onStar: ((k: number) => void) | null = null;

  constructor(
    game: Game,
    level: LevelDef,
    private readonly r: LevelResult,
    actions: { next: () => void; retry: () => void; quit: () => void },
  ) {
    super(game, 0.55);
    this.subtitleText = `LEVEL ${level.number} COMPLETE`;
    this.subtitle = big(this.subtitleText, C.cyan, 1);
    this.subtitleStyle = { align: this.subtitle.style.align, lineGap: this.subtitle.style.lineGap };
    const s = r.stats;
    const rows: Array<[string, string, string]> = [
      ['TIME', formatTime(s.time), C.green],
      ['TREATS', String(s.treats), C.pink],
      ['PEES / POOPS', `${s.pees} / ${s.poops}`, C.yellow],
      ['COINS', r.coinsTotal === null ? String(s.coins) : `${s.coins}  (${r.coinsTotal})`, C.orange],
      ['ZONE HEALTH', `${Math.round(r.health * 100)}%`, C.green],
    ];
    for (const [k, v, color] of rows) {
      const t = new PixelText([
        { text: k.padEnd(14, ' '), color },
        { text: v.padStart(9, ' '), color: C.white },
      ], { shadow: '#000000' });
      this.lines.push(t);
    }
    for (let k = 0; k < 5; k++) {
      const st = new Sprite(textures.get(spriteName('star', 2)));
      st.anchor.set(0.5);
      st.scale.set(2);
      this.stars.push(st);
    }
    this.bonus = new PixelText(
      [
        { text: 'TIME BONUS'.padEnd(14, ' '), color: C.cyan },
        { text: `+${r.timeBonus}`.padStart(9, ' '), color: C.white },
        { text: '\n' },
        { text: 'STAR BONUS'.padEnd(14, ' '), color: C.cyan },
        { text: `+${r.starBonus}`.padStart(9, ' '), color: C.white },
      ],
      { shadow: '#000000', lineGap: 4 },
    );
    this.total = new PixelText([
      { text: 'SCORE'.padEnd(14, ' '), color: C.yellow },
      { text: formatScore(r.total).padStart(9, ' '), color: C.yellow },
    ], { shadow: '#000000', glow: 'self', glowAlpha: 0.3 });
    const items: MenuItem[] = [];
    if (r.hasNext) items.push({ label: r.nextLabel ?? 'NEXT', action: actions.next, color: C.green });
    items.push({ label: 'RETRY', action: actions.retry, color: C.yellow });
    if (!r.hasNext) items.push({ label: 'TITLE', action: actions.quit, color: C.pink });
    this.menu = new Menu(items, 120, 16, 5);
    this.root.addChild(this.box, this.title, this.subtitle, ...this.lines, ...this.stars, this.bonus, this.total, this.best, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    if (isLandscape(w, h)) {
      this.layoutSideways(w, h);
      return;
    }
    // Back from sideways: GOOD BOY! at its own size, on one line.
    if (this.title.style.scale !== 2) this.title.setStyle({ scale: 2 });
    this.splitTitle(false);
    this.splitSubtitle(false);
    const bw = Math.min(w - 8, 196);
    const bh = 222 + this.menu.contentHeight + 9;
    const top = Math.max(4, Math.round(h / 2 - bh / 2));
    const left = Math.round(w / 2 - bw / 2);
    this.box.clear();
    retroBox(this.box, left, top, bw, bh, C.yellow, C.red, 0.65);
    this.title.position.set(Math.round(w / 2), top + 16);
    this.subtitle.position.set(Math.round(w / 2), top + 34);
    const tx = Math.round(w / 2 - (23 * 8) / 2);
    this.lines.forEach((l, k) => l.position.set(tx, top + 48 + k * 13));
    this.stars.forEach((s, k) => s.position.set(Math.round(w / 2 + (k - 2) * 26), top + 130));
    this.bonus.position.set(tx, top + 156);
    this.total.position.set(tx, top + 186);
    this.best.position.set(Math.round(w / 2), top + 206);
    this.menu.layout(w / 2, top + 222);
  }

  /** GOOD BOY! on one line in its own style, or on two (centred, at the same size). */
  private splitTitle(split: boolean): void {
    if (split === this.titleSplit) return;
    this.titleSplit = split;
    this.title.setStyle(split ? { align: 'center', lineGap: 2 } : this.titleStyle);
    this.title.setText(split ? 'GOOD\nBOY!' : 'GOOD BOY!');
  }

  /**
   * Sideways (a phone held sideways): one wide box, the title, the stars and NEW BEST on the
   * left; the walk's figures, the bonuses, the score and the buttons in a column on the right.
   * The box covers the whole view, the HUD's band included (a smaller one's edge would cut the
   * HUD's texts in half); its contents keep to the middle, at most 420 x 190, and
   * a margin in from the panel's edge (a 4:3 tablet: the columns spread out; ./levelEndLayout.ts).
   */
  private layoutSideways(w: number, h: number): void {
    // The left column's lines at their full width: LEVEL N COMPLETE on one line, GOOD BOY! at its size.
    this.splitSubtitle(false);
    if (this.title.style.scale !== 2) this.title.setStyle({ scale: 2 });
    this.splitTitle(false);
    const sub = this.subtitleText;
    // The pixel font is monospaced: the subtitle on two lines is as wide as its longer half.
    const splitW = (this.subtitle.textWidth * Math.max(sub.indexOf(' COMPLETE'), 'COMPLETE'.length)) / sub.length;
    const L = levelEndSideways(w, h, this.subtitle.textWidth, Math.ceil(splitW), this.stars[0]!.texture.width * 2);
    const { top, left, bh, lx, tx } = L;
    this.box.clear();
    retroBox(this.box, COVER_INSET, COVER_INSET, w - COVER_INSET * 2, h - COVER_INSET * 2, C.yellow, C.red, 0.65);
    this.splitSubtitle(L.splitSubtitle);
    const rx = Math.round(tx + LEVEL_END_FIGURES_W / 2);
    // GOOD BOY! on two lines where the left column is too narrow for one (a tablet held sideways):
    // at its size, still the biggest line.
    if (this.title.textWidth > tx - left - 12) this.splitTitle(true);
    this.title.position.set(lx, top + (this.titleSplit ? 36 : 44));
    this.subtitle.position.set(lx, top + 66);
    this.stars.forEach((s, k) => s.position.set(Math.round(lx + (k - 2) * L.starStep), top + 100));
    this.best.position.set(lx, top + 132);
    this.lines.forEach((l, k) => l.position.set(tx, top + 10 + k * 12));
    this.bonus.position.set(tx, top + 76);
    this.total.position.set(tx, top + 104);
    const menuTop = top + 122;
    this.menu.layout(rx, menuTop, top + bh - 6 - menuTop);
  }

  /** LEVEL N COMPLETE on one line, or on two (a narrow left column held sideways). */
  private splitSubtitle(split: boolean): void {
    if (split === this.subtitleSplit) return;
    this.subtitleSplit = split;
    this.subtitle.setStyle(split ? { align: 'center', lineGap: 2 } : this.subtitleStyle);
    this.subtitle.setText(split ? this.subtitleText.replace(' COMPLETE', '\nCOMPLETE') : this.subtitleText);
  }

  override update(dt: number): void {
    super.update(dt);
    const input = this.game.input;
    const t = this.skip ? 99 : this.time;
    this.lines.forEach((l, k) => (l.visible = t > 0.3 + k * 0.15));
    // Stars pop one by one (half star included).
    const starStart = 1.2;
    const want = Math.min(5, Math.max(0, Math.floor((t - starStart) / 0.35) + 1));
    while (this.starsShown < want) {
      const k = this.starsShown++;
      const v = this.r.stars >= k + 1 ? 0 : this.r.stars >= k + 0.5 ? 1 : 2;
      this.stars[k]!.texture = textures.get(spriteName('star', v));
      this.stars[k]!.scale.set(v === 2 ? 2 : 3);
      if (v !== 2) this.onStar?.(k);
    }
    for (const s of this.stars) if (s.scale.x > 2) s.scale.set(Math.max(2, s.scale.x - dt * 8));
    const after = starStart + 5 * 0.35;
    this.bonus.visible = t > after;
    this.total.visible = t > after + 0.3;
    this.best.visible = this.r.newBest && t > after + 0.5 && Math.floor(this.time * 3) % 2 === 0;
    this.menu.root.visible = t > after + 0.6;
    if (!this.menu.root.visible) {
      if (input.consumeTaps().length || input.consumeContinue()) this.skip = true;
      return;
    }
    this.menu.update(dt, input);
  }
}
