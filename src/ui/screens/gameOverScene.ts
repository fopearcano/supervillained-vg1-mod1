import { isLandscape } from '../../core/app/display';
import type { Game } from '../../core/app/game';
import { PixelText } from '../../core/render/text/pixelText';
import { formatScore, type LevelStats } from '../../systems/greenZone/scoring';
import { BAND_BOTTOM } from '../hud/greenZoneHudLayout';
import { Menu } from '../widgets/menu';
import { big, Overlay } from '../widgets/overlay';
import { C } from '../widgets/retro';

/** Game over: Retry / Quit. */
export class GameOverScene extends Overlay {
  private readonly title = big('GAME OVER', C.red, 2, { outline: '#ffffff' });
  private readonly msg: PixelText;
  private readonly score: PixelText;
  private readonly menu: Menu;

  constructor(game: Game, stats: LevelStats, actions: { retry: () => void; quit: () => void }) {
    super(game, 0.6);
    this.msg = new PixelText('ZAMPANO IS TOO HUNGRY\nTO GO ON...', { color: C.paleRose, align: 'center', lineGap: 4, shadow: '#000000' }).setOrigin(0.5, 0);
    this.score = big(`SCORE ${formatScore(stats.score)}`, C.cyan, 1);
    this.menu = new Menu(
      [
        { label: 'RETRY', action: actions.retry, color: C.yellow },
        { label: 'QUIT TO TITLE', action: actions.quit, color: C.pink },
      ],
      132,
      18,
      6,
    );
    this.root.addChild(this.title, this.msg, this.score, this.menu.root);
  }

  protected layout(): void {
    const { w, h } = this;
    if (isLandscape(w, h)) {
      // Sideways: under the HUD's top band (and the walk's tip line in it), the lines closed up
      // so the buttons stay on the short screen, above the Level box at the bottom of a tablet.
      const cx = Math.round(w / 2);
      const half = Math.ceil(this.title.textHeight / 2);
      const y = BAND_BOTTOM + 4 + half;
      this.title.position.set(cx, y);
      this.msg.position.set(cx, y + half + 8);
      const scoreY = Math.round(this.msg.y + this.msg.textHeight + 5 + this.score.textHeight / 2);
      this.score.position.set(cx, scoreY);
      const top = Math.round(scoreY + this.score.textHeight / 2 + 8);
      this.menu.layout(w / 2, top, h - top - 6);
      return;
    }
    this.title.position.set(Math.round(w / 2), Math.round(h * 0.3));
    this.msg.position.set(Math.round(w / 2), Math.round(h * 0.3 + 22));
    this.score.position.set(Math.round(w / 2), Math.round(h * 0.3 + 52));
    this.menu.layout(w / 2, Math.round(h * 0.3 + 72));
  }

  override update(dt: number): void {
    super.update(dt);
    const jitter = this.time < 1 && Math.random() < 0.3 ? Math.round((Math.random() * 2 - 1) * 3) : 0;
    this.title.x = Math.round(this.w / 2) + jitter;
    this.menu.root.visible = this.time > 0.8;
    if (this.menu.root.visible) this.menu.update(dt, this.game.input);
  }
}
