import type { Game } from '../../../core/app/game';
import { BAND_SOUND } from '../../../core/audio/bandSounds';
import type { Input } from '../../../core/input/input';
import { PixelText } from '../../../core/render/text/pixelText';
import { BAND_IDS, INSTRUMENTS, RADIATOR, bandComplete, finaleUnlocked, levelOf, type Band } from '../../../systems/campaign/band';
import type { LoopPart } from '../../../systems/story/funkLoop';
import { BandPad, PAPER } from './bandPad';
import { nextFocus, type FocusDir } from './focus';
import { LoopPlayer } from './loopPlayer';
import { Container, Graphics } from 'pixi.js';

/** A button on the paper: a box, a word, hit-tested by the page. */
export class PaperButton extends Container {
  w = 40;
  h = 14;
  private readonly box = new Graphics();
  private readonly word: PixelText;
  focused = false;
  private drawn = '';

  constructor(text: string) {
    super();
    this.word = new PixelText(text, { color: PAPER.head }).setOrigin(0.5);
    this.addChild(this.box, this.word);
    this.fit();
  }

  setWord(text: string): void {
    this.word.setText(text);
    this.fit();
  }

  private fit(): void {
    this.w = Math.round(this.word.textWidth) + 10;
    this.h = 14;
    this.word.position.set(Math.round(this.w / 2), 7);
    this.drawn = '';
    this.draw();
  }

  contains(x: number, y: number): boolean {
    return this.visible && x >= this.x - 3 && x < this.x + this.w + 3 && y >= this.y - 4 && y < this.y + this.h + 4;
  }

  draw(): void {
    const key = `${this.w}|${this.focused}`;
    if (key === this.drawn) return;
    this.drawn = key;
    const g = this.box.clear();
    g.rect(0, 0, this.w, this.h).fill(PAPER.pad);
    const c = this.focused ? PAPER.focus : PAPER.edge;
    const k = this.focused ? 2 : 1;
    g.rect(0, 0, this.w, k).fill(c).rect(0, this.h - k, this.w, k).fill(c).rect(0, 0, k, this.h).fill(c).rect(this.w - k, 0, k, this.h).fill(c);
  }
}

/** What the page asks the Book to do. */
/** A sound as a sentence: a full stop after it, unless it ends with its own (BAH!). */
function sentence(sound: string): string {
  return /[.!?]$/.test(sound) ? sound : `${sound}.`;
}

export type BandPageAction = 'prev' | 'close' | null;

/**
 * The One-Dog Band's page in the Wonders Book: a pad for each instrument found (locked ones say
 * only which level they wait in) and the radiator, the band's drummer; once all six are found and
 * the radiator struck, PLAY / STOP the funk loop, and a tap on a pad drops that part out or brings
 * it back on the beat. A tap on a pad plays it once, and does nothing else: it never turns the page
 * or closes the Book. Arrows move between pads and buttons, Space / Enter press, < BACK and CLOSE
 * on the page (Escape and Android Back close the Book, as everywhere).
 */
export class BandPage extends Container {
  private readonly heading = new PixelText('THE ONE-DOG BAND', { color: PAPER.head }).setOrigin(0.5, 0);
  private readonly pads: BandPad[];
  private readonly drummer: BandPad;
  private readonly play = new PaperButton('PLAY');
  private readonly prevButton = new PaperButton('< BACK');
  private readonly closeButton = new PaperButton('CLOSE');
  private readonly status = new PixelText('', { color: PAPER.ink, lineGap: 2 });
  private readonly caption = new PixelText('', { color: PAPER.ink, lineGap: 2 });
  private readonly player: LoopPlayer;
  private readonly finale: boolean;
  private focus = 0;
  private captionWidth = 180;
  private statusWidth = 80;
  private shownCaption = '';
  private shownStatus = '';
  private wasPlaying = false;
  /** Laid out sideways (the open book): room for the longer status. */
  private wide = false;

  constructor(
    private readonly game: Game,
    private readonly band: Band,
  ) {
    super();
    this.pads = INSTRUMENTS.map((inst) => new BandPad(inst.id, band.found.includes(inst.id), inst.short, `LEVEL ${levelOf(inst.scene)}`));
    this.drummer = new BandPad('radiator', band.radiator, RADIATOR.short, 'DRUMMER?');
    this.finale = finaleUnlocked(band);
    this.play.visible = this.finale;
    this.player = new LoopPlayer(game.audio);
    this.addChild(this.heading, ...this.pads, this.drummer, this.play, this.status, this.caption, this.prevButton, this.closeButton);
    this.refreshCaption();
  }

  /** Everything the arrows move between, in reading order. */
  private get focusables(): Array<BandPad | PaperButton> {
    return [...this.pads, this.drummer, ...(this.finale ? [this.play] : []), this.prevButton, this.closeButton];
  }

  /**
   * Lays the page out in (x0, top) .. (x0 + w, bottom): upright, the pads two by three over the
   * drummer's row; sideways (`wide`, the open book), the six pads on the left page and the drummer,
   * PLAY and the caption on the right one.
   */
  layout(w: number, h: number, wide: boolean): void {
    const gap = 4;
    this.wide = wide;
    if (wide) {
      const page = Math.round(w / 2);
      const top = 30;
      this.heading.position.set(Math.round(page / 2), top);
      const gridTop = top + 12;
      const padW = Math.floor((page - 20 - gap * 2) / 3);
      const padH = Math.min(84, Math.floor((h - 26 - gridTop - gap) / 2));
      this.pads.forEach((p, i) => {
        p.position.set(12 + (i % 3) * (padW + gap), gridTop + Math.floor(i / 3) * (padH + gap));
        p.layout(padW, padH);
      });
      const rx = page + 12;
      const rw = page - 24;
      this.drummer.position.set(rx, gridTop);
      this.drummer.layout(padW, padH);
      const sideX = rx + padW + 8;
      this.statusWidth = Math.max(40, rx + rw - sideX);
      this.play.position.set(sideX, gridTop + 2);
      this.status.position.set(sideX, gridTop + (this.finale ? 22 : 2));
      this.captionWidth = rw;
      this.caption.position.set(rx, gridTop + padH + 8);
      this.prevButton.position.set(rx, h - 24);
      this.closeButton.position.set(rx + rw - this.closeButton.w, h - 24);
    } else {
      const top = 30;
      this.heading.position.set(Math.round(w / 2), top);
      const gridTop = top + 12;
      const padW = Math.floor((w - 16 - gap) / 2);
      // Below the pads: the drummer's row, the caption (four lines: the longest wrap to four at
      // the narrowest phones) and the buttons.
      const below = gap + 54 + gap + 40 + gap + 22;
      const padH = Math.max(48, Math.min(84, Math.floor((h - gridTop - below - gap * 2) / 3)));
      this.pads.forEach((p, i) => {
        p.position.set(8 + (i % 2) * (padW + gap), gridTop + Math.floor(i / 2) * (padH + gap));
        p.layout(padW, padH);
      });
      const rowY = gridTop + 3 * (padH + gap);
      this.drummer.position.set(8, rowY);
      this.drummer.layout(padW, 54);
      const sideX = 8 + padW + gap + 4;
      this.statusWidth = Math.max(40, w - 8 - sideX);
      this.play.position.set(sideX, rowY + 2);
      this.status.position.set(sideX, rowY + (this.finale ? 22 : 2));
      this.captionWidth = w - 20;
      this.caption.position.set(10, rowY + 54 + gap + 2);
      this.prevButton.position.set(8, h - 22);
      this.closeButton.position.set(w - 8 - this.closeButton.w, h - 22);
    }
    this.status.setStyle({ maxWidth: this.statusWidth });
    this.caption.setStyle({ maxWidth: this.captionWidth });
    this.shownCaption = '';
    this.shownStatus = '';
    this.refreshCaption();
    this.refreshStatus();
    this.showFocus();
  }

  private padText(p: BandPad): string {
    if (p.kind === 'radiator') return p.unlocked ? `${RADIATOR.name}: ${sentence(RADIATOR.sound)} ${RADIATOR.line}` : 'THE BAND HAS NO DRUMMER YET.';
    const inst = INSTRUMENTS.find((i) => i.id === p.kind)!;
    return p.unlocked ? `${inst.name}: ${sentence(inst.sound)} ${inst.line}` : `NOT FOUND YET. SOMETHING IN LEVEL ${levelOf(inst.scene)} MAKES A NOISE.`;
  }

  private refreshCaption(): void {
    const f = this.focusables[this.focus];
    let text: string;
    if (f instanceof BandPad) text = this.padText(f);
    else if (f === this.play) text = this.player.playing ? 'STOP THE BAND.' : 'THE WHOLE BAND, THE RADIATOR KEEPING TIME.';
    else if (f === this.prevButton) text = 'THE PAGE BEFORE.';
    else text = 'CLOSE THE BOOK.';
    if (text === this.shownCaption) return;
    this.shownCaption = text;
    this.caption.setText(text);
  }

  private refreshStatus(): void {
    const n = this.band.found.length;
    let text: string;
    // Upright the status has the drummer's height beside it: two short lines while it plays.
    if (this.finale) text = this.player.playing ? (this.wide ? 'TAP A PART: OUT OR BACK IN, ON THE BEAT' : 'TAP PARTS IN OR OUT') : 'THE FUNK LOOP';
    else if (bandComplete(this.band)) text = 'ALL SIX FOUND. NO DRUMMER YET.';
    else text = `FOUND ${n} OF ${BAND_IDS.length}`;
    if (text === this.shownStatus) return;
    this.shownStatus = text;
    this.status.setText(text);
  }

  private showFocus(): void {
    this.focusables.forEach((f, i) => {
      f.focused = i === this.focus;
      if (f instanceof PaperButton) f.draw();
    });
  }

  private setFocus(i: number): void {
    if (i === this.focus) return;
    this.focus = i;
    this.showFocus();
    this.refreshCaption();
  }

  /** A pad pressed: played once (free), or its part in or out of the loop on the next beat. */
  private press(f: BandPad | PaperButton): BandPageAction {
    if (f === this.prevButton) return 'prev';
    if (f === this.closeButton) return 'close';
    if (f === this.play) {
      if (this.player.playing) this.player.stop();
      else this.player.start();
      this.play.setWord(this.player.playing ? 'STOP' : 'PLAY');
      this.refreshCaption();
      return null;
    }
    const pad = f as BandPad;
    if (!pad.unlocked) return null;
    if (this.player.playing) {
      this.player.toggle(pad.kind);
      return null;
    }
    this.strike(pad.kind);
    return null;
  }

  /** One hit: the sound once (unless muted) and the drawing moves (always). */
  private strike(kind: LoopPart): void {
    this.game.audio.play(BAND_SOUND[kind], { always: true });
    this.padOf(kind).hit();
  }

  private padOf(kind: LoopPart): BandPad {
    return kind === 'radiator' ? this.drummer : this.pads.find((p) => p.kind === kind)!;
  }

  /** The Book left (or the app backgrounded and the Book closed): the loop stops, notes and all. */
  stop(): void {
    this.player.stop();
  }

  update(dt: number, input: Input): BandPageAction {
    let action: BandPageAction = null;
    const items = this.focusables;
    // Taps: on a pad or a button, or nowhere (nothing happens: no page turned).
    for (const t of input.consumeTaps()) {
      const i = items.findIndex((f) => f.contains(t.x, t.y));
      if (i < 0) continue;
      this.setFocus(i);
      action = this.press(items[i]!) ?? action;
    }
    for (const dir of ['up', 'down', 'left', 'right'] as FocusDir[]) {
      if (input.consume(dir)) this.setFocus(nextFocus(items, this.focus, dir));
    }
    if (input.consumeContinue()) action = this.press(items[this.focus]!) ?? action;
    // The loop: schedule ahead, strike the pads as their notes come, show what plays.
    for (const n of this.player.update(dt)) this.padOf(n.part).hit();
    const playing = this.player.playing;
    if (playing !== this.wasPlaying) {
      // Stopped from outside (the app went to the background): PLAY again.
      this.wasPlaying = playing;
      this.play.setWord(playing ? 'STOP' : 'PLAY');
      this.refreshCaption();
    }
    const beat = this.player.beat;
    for (const p of [...this.pads, this.drummer]) {
      p.loop = playing && p.unlocked ? { on: this.player.isOn(p.kind), asked: this.player.isAsked(p.kind) } : null;
      if (p === this.drummer) p.pulse = playing && beat.n >= 0 ? Math.max(0, 1 - beat.phase * 3) : 0;
      p.update(dt);
    }
    this.refreshStatus();
    return action;
  }
}
