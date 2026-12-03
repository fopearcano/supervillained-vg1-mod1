import { Container, Graphics, Sprite } from 'pixi.js';
import { textures } from '../../core/assets';
import type { JoystickState } from '../../core/input';
import { BLADDER, INPUT } from '../../config';
import { spriteName } from '../../core/assets/manifest';
import { runIconTexture } from '../../core/assets/build';
import { PixelText } from '../../core/render/text/pixelText';
import type { ActionMode } from './touchControls';

/**
 * The PEE button's droplets: their centres on an arc DROP_GAP px outside the button's radius (so
 * they clear its regen arc), from level with its centre on the joystick's side round to DROP_ARC
 * half-turns past it, just over its top. That quarter turn holds 5 droplets a few pixels apart
 * and keeps clear of RUN above and BARK beside the button (tests/touchControls.test.ts).
 */
const DROP_GAP = 8;
const DROP_ARC = 0.52;

/**
 * What the joystick shows when a full push runs (CONTROLS > RUN: PUSH STICK, where running is
 * allowed): the energy left (0..1), whether he can run now (false while tired), and whether the
 * push runs him now.
 */
export interface StickRunCue {
  energy: number;
  canRun: boolean;
  running: boolean;
}

/**
 * The floating virtual joystick: its base and its knob, cleared and redrawn every frame (drawn
 * only while a thumb holds it). With PUSH STICK, the RUN button's energy ring goes around the
 * base and the knob turns green while the push runs. One Graphics; it stays at 0, 0.
 */
export class Joystick extends Container {
  private readonly joy = new Graphics();

  constructor() {
    super();
    this.addChild(this.joy);
  }

  /**
   * `ghost`: where the resting joystick shows while no thumb is down (null: not shown). It is only
   * drawn, never hit: the pointer routing knows nothing of it.
   */
  draw(j: JoystickState, run: StickRunCue | null = null, ghost: { x: number; y: number } | null = null): void {
    this.joy.clear();
    if (!j.active && ghost) {
      const R = INPUT.JOYSTICK_RADIUS;
      const a = INPUT.GHOST_JOYSTICK.ALPHA;
      const gx = Math.round(ghost.x);
      const gy = Math.round(ghost.y);
      this.joy.circle(gx, gy, R).fill({ color: 0x000000, alpha: 0.18 * a }).stroke({ width: 1, color: 0xffe23a, alpha: 0.8 * a });
      this.joy.circle(gx, gy, 8).fill({ color: 0x3ff0ff, alpha: 0.55 * a }).stroke({ width: 1, color: 0xffffff, alpha: 0.9 * a });
    }
    if (j.active) {
      const R = INPUT.JOYSTICK_RADIUS;
      const bx = Math.round(j.baseX);
      const by = Math.round(j.baseY);
      this.joy.circle(bx, by, R).fill({ color: 0x000000, alpha: 0.18 }).stroke({ width: 1, color: 0xffe23a, alpha: 0.8 });
      this.joy.circle(bx, by, R - 3).stroke({ width: 1, color: 0xff3b3b, alpha: 0.5 });
      // Energy, as around RUN: full circle = full energy; orange while tired (recovering).
      if (run && run.energy > 0.005) {
        // From the ring's top: without a move there, the arc would join it with a line from the
        // pen's last point (a stray stroke across the screen).
        this.joy.moveTo(bx, by - (R + 2));
        this.joy.arc(bx, by, R + 2, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(1, run.energy)).stroke({ width: 2, color: run.canRun ? 0x4dff5a : 0xff9a1f, alpha: 0.9 });
      }
      const dx = j.knobX - j.baseX;
      const dy = j.knobY - j.baseY;
      const len = Math.hypot(dx, dy);
      const k = len > R ? R / len : 1;
      this.joy
        .circle(Math.round(j.baseX + dx * k), Math.round(j.baseY + dy * k), 8)
        .fill({ color: run?.running ? 0x4dff5a : 0x3ff0ff, alpha: 0.55 })
        .stroke({ width: 1, color: 0xffffff, alpha: 0.9 });
    }
  }
}

/** Which round button: PEE, the action button (BARK, the scene's action, SWORD, SHIELD), RUN or the mode switcher. */
export type TouchButtonKind = 'pee' | 'action' | 'run' | 'switch';

/**
 * One round touch button, placed at its button's centre by TouchControls. Its ring comes first,
 * then what its kind shows:
 * - PEE: [ring, icon, caption, regen arc, a charge droplet for each of BLADDER.MAX_CHARGES];
 * - the action button: [ring, icon, mode icon (sword or shield), caption];
 * - RUN: [ring, icon (the new art's, or drawn chevrons), caption, energy ring];
 * - the switcher: [ring] (its arrows and dots are painted on the ring).
 */
export class TouchButton extends Container {
  /** The round button (drawButton); the switcher's arrows and dots are painted on it too. */
  private readonly ring = new Graphics();
  private readonly icon: Container | null = null;
  /** The action button: the SWORD or SHIELD mode's icon. */
  private readonly modeIcon: Graphics | null = null;
  /** The button's word: PEE, the action (BARK, LOOK, SWORD...), RUN. */
  private readonly caption: PixelText | null = null;
  /** PEE: the arc of the charge that regenerates. */
  private readonly regen: Graphics | null = null;
  /** RUN: full circle = full energy. */
  private readonly energyRing: Graphics | null = null;
  /** PEE: the charge droplets, on an arc above the button. */
  private readonly drops: Sprite[] = [];

  constructor(kind: TouchButtonKind) {
    super();
    if (kind === 'pee') {
      const peeIcon = (this.icon = new Sprite(textures.get(spriteName('peeIcon'))));
      const peeLabel = (this.caption = new PixelText('PEE', { color: '#ffe23a', shadow: '#000000' }).setOrigin(0.5, 0));
      peeLabel.y = 6;
      peeIcon.y = -3;
      this.regen = new Graphics();
      this.addChild(this.ring, peeIcon, peeLabel, this.regen);
      for (let k = 0; k < BLADDER.MAX_CHARGES; k++) {
        const d = new Sprite(textures.get(spriteName('drop', 0)));
        this.drops.push(d);
        this.addChild(d);
      }
    } else if (kind === 'action') {
      const barkIcon = (this.icon = new Sprite(textures.get(spriteName('barkIcon'))));
      const barkLabel = (this.caption = new PixelText('BARK', { color: '#3ff0ff', shadow: '#000000' }).setOrigin(0.5, 0));
      barkLabel.y = 7;
      barkIcon.y = -4;
      this.modeIcon = new Graphics();
      this.addChild(this.ring, barkIcon, this.modeIcon, barkLabel);
    } else if (kind === 'run') {
      // The new art's icon (sprite update 1); the old version is the chevrons drawn here.
      const iconTex = runIconTexture();
      let runIcon: Container;
      if (iconTex) {
        runIcon = new Sprite(iconTex);
        runIcon.position.set(-Math.floor(iconTex.width / 2), -12);
      } else {
        const g = new Graphics();
        drawChevrons(g, -4, -8, 0xffffff);
        runIcon = g;
      }
      this.icon = runIcon;
      const runLabel = (this.caption = new PixelText('RUN', { color: '#4dff5a', outline: '#0a1a0a' }).setOrigin(0.5, 0));
      runLabel.y = 5;
      this.energyRing = new Graphics();
      this.addChild(this.ring, runIcon, runLabel, this.energyRing);
    } else {
      this.addChild(this.ring);
    }
  }

  /** Paints the round button (radius r): filled while pressed, its rings at `alpha`. */
  drawRing(r: number, ring: number, ring2: number, pressed: boolean, alpha: number): void {
    drawButton(this.ring, r, ring, ring2, pressed, alpha);
  }

  /** The action button: its word. */
  setCaption(text: string): void {
    this.caption!.setText(text);
  }

  setCaptionColor(color: string): void {
    this.caption!.setStyle({ color });
  }

  /** The action button: its bark icon shows (the scene's own action and BARK). */
  showIcon(on: boolean): void {
    this.icon!.visible = on;
  }

  /** The action button: the sword or the shield over it (nothing in the other modes). */
  drawModeIcon(mode: ActionMode): void {
    this.modeIcon!.clear();
    if (mode === 'sword') drawSword(this.modeIcon!, 0, -5);
    else if (mode === 'shield') drawShield(this.modeIcon!, 0, -5);
  }

  /**
   * PEE: the charge droplets evenly spaced on an arc above-left of the button (above-right when
   * mirrored), the first one level with its centre; r is the button's radius.
   */
  placeDrops(r: number, mirrored: boolean): void {
    const steps = Math.max(1, this.drops.length - 1);
    this.drops.forEach((d, k) => {
      const a = Math.PI * (1 + (DROP_ARC * k) / steps);
      const x = Math.round(Math.cos(a) * (r + DROP_GAP));
      d.position.set(mirrored ? -x : x, Math.round(Math.sin(a) * (r + DROP_GAP)));
    });
  }

  /** PEE: the first `max` droplets show, the first `charges` of them full. */
  setDrops(charges: number, max: number): void {
    this.drops.forEach((d, k) => {
      d.visible = k < max;
      d.texture = textures.get(spriteName('drop', k < charges ? 0 : 1));
    });
  }

  /** RUN: the energy ring around the button (radius r): full circle = full energy; orange while tired (recovering). */
  drawEnergy(r: number, energy: number, canRun: boolean): void {
    this.energyRing!.clear();
    if (energy > 0.005) {
      this.energyRing!
        .arc(0, 0, r + 2, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(1, energy))
        .stroke({ width: 2, color: canRun ? 0x4dff5a : 0xff9a1f, alpha: 0.9 });
    }
  }

  /** PEE: the arc of the charge that regenerates, around the button (radius r). */
  drawRegen(r: number, charges: number, maxCharges: number, regenFrac: number): void {
    this.regen!.clear();
    if (charges < maxCharges && regenFrac > 0) {
      this.regen!.arc(0, 0, r + 2, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * regenFrac).stroke({ width: 1, color: 0xffe23a, alpha: 0.9 });
    }
  }

  /** The switcher: two arrows, and one dot per mode (the current one lit), over its ring. */
  drawSwitcher(ring: number, modeCount: number, modeIndex: number): void {
    const g = this.ring;
    drawSwap(g, 0, -2);
    const n = modeCount;
    for (let k = 0; k < n; k++) {
      const x = Math.round((k - (n - 1) / 2) * 4);
      g.rect(x - 1, 6, 2, 2).fill({ color: k === modeIndex ? ring : 0x6a6a7a });
    }
  }
}

/** ">>" made of pixel squares (crisp at any scale), top-left at (x, y). */
function drawChevrons(g: Graphics, x: number, y: number, color: number): void {
  for (const ox of [0, 4]) {
    for (const [dx, dy] of [[0, 0], [1, 1], [2, 2], [1, 3], [0, 4]] as const) g.rect(x + ox + dx, y + dy, 1, 1).fill({ color });
  }
}

/** Two arrows, one to the right above one to the left, centred at (x, y). */
function drawSwap(g: Graphics, x: number, y: number): void {
  const c = 0xffffff;
  // →
  g.rect(x - 4, y - 2, 6, 1).fill({ color: c });
  g.rect(x + 1, y - 4, 1, 5).fill({ color: c });
  g.rect(x + 2, y - 3, 1, 3).fill({ color: c });
  g.rect(x + 3, y - 2, 1, 1).fill({ color: c });
  // ←
  g.rect(x - 1, y + 2, 6, 1).fill({ color: c });
  g.rect(x - 2, y, 1, 5).fill({ color: c });
  g.rect(x - 3, y + 1, 1, 3).fill({ color: c });
  g.rect(x - 4, y + 2, 1, 1).fill({ color: c });
}

/** A small upright sword, centred at (x, y). */
function drawSword(g: Graphics, x: number, y: number): void {
  g.rect(x, y - 6, 1, 9).fill({ color: 0xe8f0ff });
  g.rect(x - 2, y + 3, 5, 1).fill({ color: 0xffc23a });
  g.rect(x, y + 4, 1, 2).fill({ color: 0x8a5a2a });
}

/** A small kite shield with a cross, centred at (x, y). */
function drawShield(g: Graphics, x: number, y: number): void {
  g.poly([x - 4, y - 5, x + 5, y - 5, x + 5, y + 1, x + 0.5, y + 5, x - 4, y + 1]).fill({ color: 0x3050c0 }).stroke({ width: 1, color: 0xffc23a });
  g.rect(x, y - 4, 1, 7).fill({ color: 0xffffff });
  g.rect(x - 2, y - 2, 5, 1).fill({ color: 0xffffff });
}

function drawButton(g: Graphics, r: number, ring: number, ring2: number, pressed: boolean, alpha: number): void {
  g.clear();
  g.circle(0, 0, r).fill({ color: pressed ? ring : 0x000000, alpha: pressed ? 0.45 : 0.28 });
  g.circle(0, 0, r).stroke({ width: 1, color: ring, alpha });
  g.circle(1, 1, r - 2).stroke({ width: 1, color: ring2, alpha: alpha * 0.8 });
}
