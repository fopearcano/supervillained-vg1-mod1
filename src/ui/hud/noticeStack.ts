import { Container, Graphics } from 'pixi.js';
import { STORY } from '../../config';
import { isLandscape } from '../../core/app/display';
import { PixelText } from '../../core/render/text/pixelText';
import { mergeNoticeText, NOTICE_LANDSCAPE, SIDEWAYS_HUD, sidewaysNoticeBands, type NoticeBand } from '../story/storyHudLayout';

/** The notices' sideways numbers live with the HUD's (ui/story/storyHudLayout.ts). */
export { NOTICE_LANDSCAPE };

/** Upright, the first notice's top: under the HUD (6 px under its lowest line), never higher than this. */
export const UPRIGHT_NOTICE_TOP = 84;

/**
 * One screen-space change notice (+5 SENTIMENT...): hidden while its delay lasts, then it rises
 * and fades for 2 s under the HUD. It stays at (0, 0); its text keeps the uiLayer coordinates.
 * Held sideways it sits on a dark plate (the stage runs up to the top edge there) and stays put
 * while it fades: the short view has no room for it to rise into. NoticeStack says which, at
 * every update, so turning the phone turns the notices on screen too.
 */
export class Notice extends Container {
  private readonly text: PixelText;
  /** The plate behind the text: shown only sideways (hidden upright). */
  private readonly plate = new Graphics();
  /** The text size the plate was drawn for. */
  private plateW = -1;
  private plateH = -1;
  /** Seconds left: the delay before it shows, then 2 on screen. */
  life: number;
  /** Sideways: past its delay but waiting for room (it does not show, and its life does not run). */
  held = false;
  /** Sideways: where it showed (it stays under the HUD once there, rather than jumping back up beside the meters). */
  band: 'beside' | 'under' | null = null;

  /** `maxWidth`: where its text wraps (w - 16 upright). */
  constructor(
    private message: string,
    readonly color: string,
    w: number,
    life: number,
    maxWidth = w - 16,
  ) {
    super();
    this.plate.visible = false;
    this.addChild(this.plate);
    const t = new PixelText(message, { color, outline: '#000000', align: 'center', maxWidth }).setOrigin(0.5, 0);
    t.position.set(Math.round(w / 2), UPRIGHT_NOTICE_TOP);
    t.visible = false;
    this.text = t;
    this.addChild(t);
    this.life = life;
  }

  /** What it says. */
  get words(): string {
    return this.message;
  }

  /** Says `text` instead (a notice pushed while this one waited joined it: mergeNoticeText). */
  reword(text: string): void {
    this.message = text;
    this.text.setText(text);
  }

  /** Centred on `cx`, wrapping at `maxWidth` (the text is redrawn only when that changes). */
  fit(cx: number, maxWidth: number): void {
    this.text.x = cx;
    if (this.text.style.maxWidth !== maxWidth) this.text.setStyle({ maxWidth });
  }

  /** Sideways: the lower edge of its plate with its text's top at `y`. */
  bottomAt(y: number): number {
    return Math.round(y) + this.text.textHeight + NOTICE_LANDSCAPE.PAD_Y;
  }

  /**
   * Shows it (once its delay is over, unless it is held) with its top near `y`; returns the next
   * notice's `y`. `plated`: sideways, on its plate at `y`; upright, rising, with no plate.
   */
  place(y: number, plated: boolean): number {
    this.text.visible = this.life < 2 && !this.held;
    this.plate.visible = plated && this.text.visible;
    if (plated) return this.placePlated(y);
    if (!this.text.visible) return y;
    this.text.y = Math.round(y - (2 - this.life) * 3);
    this.text.alpha = Math.min(1, this.life * 2);
    y += this.text.textHeight + 4;
    return y;
  }

  /** Whether its plate shows (sideways). */
  get plated(): boolean {
    return this.plate.visible;
  }

  /** The lower edge of its plate while it shows (0 hidden, or upright). */
  get lowerEdge(): number {
    if (!this.plate.visible) return 0;
    return this.text.y + this.text.textHeight + NOTICE_LANDSCAPE.PAD_Y;
  }

  /** Sideways: at `y`, on its plate; the next one's plate starts where this one's ends. */
  private placePlated(y: number): number {
    const plate = this.plate;
    const t = this.text;
    if (!t.visible) return y;
    const px = NOTICE_LANDSCAPE.PAD;
    const py = NOTICE_LANDSCAPE.PAD_Y;
    if (t.textWidth !== this.plateW || t.textHeight !== this.plateH) {
      this.plateW = t.textWidth;
      this.plateH = t.textHeight;
      plate.clear().rect(0, 0, t.textWidth + px * 2, t.textHeight + py * 2).fill({ color: SIDEWAYS_HUD.PLATE, alpha: SIDEWAYS_HUD.PLATE_ALPHA });
    }
    t.y = Math.round(y);
    t.alpha = plate.alpha = Math.min(1, this.life * 2);
    plate.position.set(t.x - Math.round(t.textWidth / 2) - px, t.y - py);
    return t.y + t.textHeight + py * 2;
  }
}

/** What the notices read on the HUD. */
export interface NoticeHud {
  /** Its lowest line on screen (notices go below, upright). */
  readonly bottom: number;
  /** Sideways: the lower edge of its text's plates (its right-hand column aside). */
  readonly textBandBottom: number;
}

/**
 * The story's notices, stacked under the HUD. A plain controller: each Notice is appended to the
 * layer when it is pushed (after whatever the layer holds then) and destroyed when it runs out.
 * Held sideways they go where ui/story/storyHudLayout.ts says, each on its plate: right under the
 * HUD's text beside its meters while they fit above a mini-game's board, the rest under the whole
 * HUD (over a board, they wait for room instead). Upright or sideways is decided at every update,
 * from the view's last layout.
 */
export class NoticeStack {
  private readonly notices: Notice[] = [];
  /** The view is wider than tall (StoryScene.resize): sidewaysNoticeBands. */
  private sideways = false;
  private w = 216;
  private h = 400;
  /** Sideways: speech keeps under this line (the notices' lower edge, coming back up gently). */
  private clear = 0;
  /** Upright: below the notices showing (where the next would go), 0 with none. */
  private shownBottom = 0;
  /**
   * A mini-game's board is up under the HUD (StoryScene, every step): sideways nothing goes under
   * the HUD over it; what does not fit beside the meters waits for room.
   */
  board = false;

  constructor(
    private readonly layer: Container,
    /** The HUD: where its lines end on screen (notices go below). */
    private readonly hud: NoticeHud,
  ) {}

  /** The view's size (the scene's resize): held sideways, the notices go higher, on plates. */
  layout(w: number, h: number): void {
    this.sideways = isLandscape(w, h);
    this.w = w;
    this.h = h;
  }

  /**
   * `w`: the view's width; `delay`: seconds before it shows. Sideways, a notice like one still
   * waiting for room (the same colour and words, or a count of the same meter) joins it instead.
   */
  push(text: string, color: string, w: number, delay: number): void {
    if (this.sideways) {
      for (const n of this.notices) {
        if (!n.held || n.color !== color) continue;
        const merged = mergeNoticeText(n.words, text);
        if (merged === null) continue;
        n.reword(merged);
        return;
      }
    }
    const bands = this.sideways ? sidewaysNoticeBands(w, this.h, this.hud.textBandBottom) : null;
    const n = bands ? new Notice(text, color, w, 2 + delay, (bands.beside ?? bands.under).maxWidth) : new Notice(text, color, w, 2 + delay);
    this.layer.addChild(n);
    this.notices.push(n);
  }

  /** The notices, oldest first (read by tests). */
  get items(): readonly Notice[] {
    return this.notices;
  }

  /**
   * Sideways: the line speech (StoryScene's popups) keeps under so the two do not print over each
   * other: the notices' lower edge (0 without notices), back up at STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN.
   */
  get clearBelow(): number {
    return Math.round(this.clear);
  }

  /**
   * Upright: below the notices showing (where the next would go), 0 with none or sideways. A
   * close-up shown now hangs below them (ui/story/showcase.ts).
   */
  get uprightBottom(): number {
    return this.shownBottom;
  }

  update(dt: number): void {
    for (let k = this.notices.length - 1; k >= 0; k--) {
      const n = this.notices[k]!;
      if (!n.held) n.life -= dt;
      if (n.life <= 0) {
        n.destroy({ children: true });
        this.notices.splice(k, 1);
      }
    }
    if (!this.sideways) {
      // As always: rising under the HUD, as wide as the view allows (also after a turn upright).
      let y = Math.max(UPRIGHT_NOTICE_TOP, Math.round(this.hud.bottom + 6));
      let shown = 0;
      for (const n of this.notices) {
        n.held = false;
        n.band = null;
        n.fit(Math.round(this.w / 2), this.w - 16);
        const next = n.place(y, false);
        if (next !== y) shown++;
        y = next;
      }
      this.shownBottom = shown ? y : 0;
      this.clear = 0;
      return;
    }
    this.shownBottom = 0;
    this.placeSideways(dt);
  }

  /**
   * Sideways, in order: beside the meters while each fits above the board's line (a notice that
   * went under stays there), then under the whole HUD down to its floor (not over a board). The
   * first to show always shows, unless it would cross a board's line; one with no room waits, and
   * so do the ones after it.
   */
  private placeSideways(dt: number): void {
    const { beside, under } = sidewaysNoticeBands(this.w, this.h, this.hud.textBandBottom);
    const below = this.board ? null : under;
    let band: NoticeBand = beside ?? under;
    let y = band.top;
    let shown = 0;
    let waiting = false;
    let lowest = 0;
    for (const n of this.notices) {
      n.held = false;
      if (n.life > 2) {
        // Still in its delay: hidden, it takes no room.
        n.place(y, true);
        continue;
      }
      if (!waiting && band === beside && below && (n.band === 'under' || !this.fitsAt(n, band, y))) {
        band = below;
        y = below.top;
      }
      n.fit(band.cx, band.maxWidth);
      const tooLow = n.bottomAt(y) > band.bottom;
      // Over a board nothing beside the meters goes past the board's line, the first included (it
      // waits, its life frozen, until the board is gone). (With no room beside the meters at all,
      // only the first shows, under the HUD.)
      if (waiting || (!below && band === beside && tooLow) || (shown > 0 && (tooLow || (band !== beside && !below)))) {
        waiting = true;
        n.held = true;
        n.place(y, true);
        continue;
      }
      n.band = band === beside ? 'beside' : 'under';
      y = n.place(y, true);
      shown++;
      lowest = Math.max(lowest, n.lowerEdge);
    }
    this.clear = lowest >= this.clear ? lowest : Math.max(lowest, this.clear - STORY.SAY_INSET.LANDSCAPE_CLEAR_RETURN * dt);
  }

  /** Whether `n`, wrapped for `band`, ends above its line with its text's top at `y`. */
  private fitsAt(n: Notice, band: NoticeBand, y: number): boolean {
    n.fit(band.cx, band.maxWidth);
    return n.bottomAt(y) <= band.bottom;
  }
}
