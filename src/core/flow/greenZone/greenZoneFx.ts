import { Container } from 'pixi.js';
import type { Emitter } from '../../util/emitter';
import type { GameEvents } from '../../../systems/greenZone/events';
import { AMBUSH, FX } from '../../../config';
import type { Zampano } from '../../../entities/zampano';
import type { Camera } from '../../stage/camera';
import { BARK } from '../../../config';
import { dirToGridVector, dirToScreenVector, gridToScreen, type Dir8 } from '../../math/projection';
import type { CurvedGround } from '../../math/curve';
import { BarkWaves } from '../../../entities/effects/barkWaves';
import { DigestionBubble } from '../../../entities/effects/digestionBubble';
import { HideMarker } from '../../../entities/effects/hideMarker';
import { RingLayer } from '../../../entities/effects/ringLayer';
import { C } from '../../../ui/widgets/retro';
import { Particles } from '../../../entities/effects/particles';
import { Popups } from '../../../entities/effects/popups';

const GEO_COLORS = [0xff9a1f, 0xb040ff, 0x6ad8ff, 0xff4fa8, 0xffe23a];

/** Bagnaskiz's band, in the colours their lines have in the story (ui/story/dialogueBox.ts speakers). */
const BAND_COLOR: Record<string, string> = { bagnaskiz: C.orange, jack: '#ff8ab8', watson: '#d8d4c8' };
const DIRT = [0x6e4a1c, 0x8f6a30, 0x4a2e0e];

/**
 * Visual reactions to gameplay events: popups, particles, pee rings, the digestion bubble,
 * screen shake. Everything here is cosmetic.
 */
export class GameFx {
  readonly below = new Container();
  readonly above = new Container();
  readonly particles = new Particles();
  readonly popups = new Popups();
  /** The band's lines (the ambush): their own layer, cleared when Bagnaskiz shouts. */
  readonly voices = new Popups();
  private readonly rings = new RingLayer();
  private readonly waves = new BarkWaves();
  private readonly bubble: DigestionBubble;
  /** The rings on hideSpot during the warning (over the props and characters). */
  private readonly hideMarker = new HideMarker();
  private time = 0;
  private streamTimer = 0;
  private stepTimer = 0;
  /** Returns the terrain under Zampanò for footstep particles. */
  terrainAt: (x: number, y: number) => 'water' | 'bush' | 'tall' | 'ground' = () => 'ground';
  /** Where to hide the coming poop (grid: a bush or tall grass), pulsing while the warning lasts. */
  hideSpot: { x: number; y: number } | null = null;

  /**
   * The curved world (World.curve): the popups, particles, waves, bubble and hide rings in the
   * fx layer are shown where it shows their point. Flat until the scene sets it.
   */
  set ground(g: CurvedGround) {
    this.particles.ground = g;
    this.popups.ground = g;
    this.voices.ground = g;
    this.waves.ground = g;
    this.bubble.ground = g;
    this.hideMarker.ground = g;
  }

  constructor(
    events: Emitter<GameEvents>,
    private readonly player: Zampano,
    private readonly camera: Camera,
    private readonly bubbleState: () => number,
  ) {
    this.below.addChild(this.rings);
    this.above.addChild(this.hideMarker, this.particles.root, this.popups.root, this.voices.root);
    // Held sideways a POLLUTION SURGE! or the fetch keeps clear of the band's voices.
    this.popups.keepClearOf = this.voices;
    this.bubble = new DigestionBubble();
    this.above.addChild(this.bubble);
    // The waves were appended to `above` after the bubble: they keep that place, in their layer.
    this.above.addChild(this.waves);

    // `gy`: the tile's own screen y, where the curved world takes the drop of what floats over it.
    const at = (x: number, y: number, lift = 0) => {
      const s = gridToScreen(x, y);
      return { x: s.x, y: s.y - lift, gy: s.y };
    };

    events.on('treat', (e) => {
      const p = at(e.x, e.y, 26);
      // One bone at a time: a run of treats does not stack them over the dog and his bubble.
      this.popups.icon('treat', p.x, p.y - 8, 3, FX.POPUP_TIME, -10, 'treat', p.gy);
      this.particles.burst(p.x, p.y, {
        count: 14,
        textures: ['tri', 'cross', 'ring', 'pixel'],
        colors: GEO_COLORS,
        speed: [40, 90],
        life: [0.5, 0.9],
        drag: 3,
        spread: 6,
      });
    });
    events.on('score', (e) => {
      // Above the big popup icons (bone, rainbow, poop).
      const p = at(e.x, e.y, 62);
      const label = e.label ? `${e.label} +${e.amount}` : `+${e.amount}`;
      this.popups.text(label, p.x, p.y, { color: e.label ? C.yellow : C.cyan, glow: 'self', glowAlpha: 0.3 }, FX.SCORE_POPUP_TIME, -22, false, p.gy);
    });
    events.on('poop', (e) => {
      const p = at(e.x, e.y, 30);
      this.popups.icon('poop', p.x, p.y, 3, FX.POPUP_TIME, -8, undefined, p.gy);
      const g = at(e.x, e.y);
      this.particles.burst(g.x, g.y, {
        count: 10,
        textures: ['pixel'],
        colors: [0x6e4a1c, 0x8f6a30, 0x4a2e0e],
        speed: [20, 50],
        life: [0.4, 0.7],
        gravity: 120,
        angle: [-Math.PI * 0.95, -Math.PI * 0.05],
      });
      this.camera.shake(FX.SHAKE_POOP);
      const label = e.surface === 'low' ? 'HIDDEN!' : e.surface === 'heavy' ? 'ON THE PATH!' : null;
      if (label) this.popups.text(label, p.x, p.y - 30, { color: e.surface === 'low' ? C.green : C.orange, glow: 'self' }, 1.2, -10, false, p.gy);
    });
    events.on('pee', (e) => {
      const p = at(e.x, e.y, 30);
      this.popups.icon('rainbow', p.x, p.y, 2, FX.POPUP_TIME, -10, undefined, p.gy);
      const g = at(e.x, e.y);
      this.rings.add({ x: g.x, y: g.y, radius: e.radius, t: 0, dur: e.marking ? 0.9 : 0.7, color: 0xfff36a });
      if (e.marking) this.rings.add({ x: g.x, y: g.y, radius: e.radius * 0.6, t: -0.15, dur: 0.8, color: 0x7aff4a });
      this.streamTimer = e.marking ? 0.85 : 0.65;
    });
    events.on('peeEmpty', (e) => {
      const p = at(e.x, e.y, 36);
      this.popups.text('EMPTY!', p.x, p.y, { color: C.orange, glow: 'self' }, 0.8, -14, false, p.gy);
    });
    events.on('tired', (e) => {
      const p = at(e.x, e.y, 36);
      this.popups.text('TIRED!', p.x, p.y, { color: C.cyan, glow: 'self' }, 0.8, -14, false, p.gy);
    });
    events.on('poopCleaned', (e) => {
      const g = at(e.x, e.y, 4);
      this.particles.burst(g.x, g.y, {
        count: 8,
        textures: ['sparkle'],
        colors: [0xffffff, 0xfff36a, 0x9dff7a],
        speed: [20, 50],
        life: [0.4, 0.8],
        drag: 3,
      });
    });
    events.on('drink', (e) => {
      const g = at(e.x, e.y, 6);
      this.particles.burst(g.x, g.y, {
        count: 10,
        textures: ['pixel'],
        colors: [0x8fd0ff, 0x3b8cff, 0xffffff],
        speed: [20, 55],
        life: [0.35, 0.6],
        gravity: 140,
        angle: [-Math.PI * 0.9, -Math.PI * 0.1],
      });
      const p = at(e.x, e.y, 36);
      this.popups.text('PEE REFILL!', p.x, p.y, { color: C.yellow, glow: 'self' }, 1, -14, false, p.gy);
    });
    events.on('bark', (e) => {
      const dir = e.dir as Dir8;
      const g = dirToGridVector(dir);
      const start = at(e.x + g.x * 0.5, e.y + g.y * 0.5, 12);
      const end = at(e.x + g.x * BARK.RANGE, e.y + g.y * BARK.RANGE, 12);
      this.waves.spawn(dir, start, end);
      const p = at(e.x, e.y, 40);
      this.popups.text('WOOF!', p.x, p.y, { color: C.white, glow: C.cyan, glowAlpha: 0.5 }, 0.5, -30, false, p.gy);
      this.camera.shake(FX.SHAKE_BARK);
    });
    events.on('barkHit', (e) => {
      const g = at(e.x, e.y, 18);
      this.particles.burst(g.x, g.y, {
        count: 10,
        textures: ['sparkle', 'cross'],
        colors: [0xffffff, 0x3ff0ff, 0xffe23a],
        speed: [40, 80],
        life: [0.3, 0.6],
        drag: 4,
      });
      this.popups.text(`HIT ${e.hits}/3`, g.x, g.y - 18, { color: C.cyan, glow: 'self' }, 0.8, -16, false, g.gy);
      this.camera.shake(FX.SHAKE_HIT);
    });
    events.on('cat', (e) => {
      const g = at(e.x, e.y, 12);
      this.particles.burst(g.x, g.y, {
        count: 8,
        textures: ['coin'],
        colors: [0xffffff],
        speed: [40, 80],
        life: [0.5, 0.8],
        gravity: 160,
        angle: [-Math.PI * 0.9, -Math.PI * 0.1],
        fade: true,
      });
      this.popups.text(`+${e.coins} COINS`, g.x, g.y - 28, { color: C.yellow, glow: 'self' }, 1.1, -12, false, g.gy);
    });
    events.on('fetch', (e) => {
      const p = at(e.x, e.y, 30);
      // Held sideways (keepClear set) kept in view and off the thumbs' corners: the ball draws him
      // anywhere, often beside the buttons. Upright as always.
      const keep = this.popups.keepClear !== null;
      this.popups.icon('ball', p.x, p.y, 3, 1.1, -10, undefined, p.gy, keep);
      this.popups.text(`DISTRACTED! +${e.penalty}s`, p.x, p.y - 22, { color: C.orange, glow: 'self' }, 1.4, -10, keep, p.gy);
    });
    events.on('ballSpawn', (e) => {
      const g = at(e.x, e.y, 6);
      this.particles.burst(g.x, g.y, { count: 6, textures: ['sparkle'], colors: [0xdcf23a, 0xffffff], speed: [20, 40], life: [0.3, 0.6], drag: 3 });
    });
    events.on('bump', (e) => {
      const p = at(e.x, e.y, 36);
      this.popups.text('OUCH!', p.x, p.y, { color: C.red, glow: 'self' }, 0.8, -16, false, p.gy);
      this.camera.shake(FX.SHAKE_HURT);
    });
    events.on('pollutionSurge', (e) => {
      const g = at(e.x, e.y);
      const p = at(e.x, e.y, 32);
      this.rings.add({ x: g.x, y: g.y, radius: e.radius, t: 0, dur: 0.9, color: 0x8f6a30 });
      this.particles.burst(g.x, g.y, {
        count: Math.min(18, 6 + e.tiles),
        textures: ['pixel', 'ring'],
        colors: [0x6e4a1c, 0x8f6a30, 0x4a2e0e],
        speed: [18, 48],
        life: [0.45, 0.8],
        gravity: 80,
        angle: [-Math.PI * 0.9, -Math.PI * 0.1],
      });
      // Kept in the view (keepIn): the surge often starts at its edge.
      this.popups.text('POLLUTION SURGE!', p.x, p.y, { color: C.orange, glow: 'self' }, 1.2, -10, true, p.gy);
      this.camera.shake(FX.SHAKE_POOP);
    });
    events.on('attackStart', () => {
      this.camera.shake(FX.SHAKE_HURT);
    });
    // The band's ambush (systems/greenZone/ambush.ts). Voices come from off-screen, from the side each one
    // will rush in from, kept in view at its edge (keepIn), brighter as he gets closer.
    events.on('ambushVoice', (e) => {
      const p = at(e.x, e.y, 44);
      // Four steps of glow (each its own pooled text: a reused text keeps its first glow).
      const glowAlpha = 0.2 + 0.4 * (Math.round(e.loud * 3) / 3);
      const style = { color: BAND_COLOR[e.who] ?? C.white, glow: 'self' as const, glowAlpha, align: 'center' as const, maxWidth: 150 };
      this.voices.text(e.text, p.x, p.y, style, 1.1 + 0.5 * e.loud, -12, true, p.gy);
    });
    events.on('ambushNow', () => {
      // The shout alone: the voices still floating are cut off by it. The word itself is the
      // scene's big NOW! (ui/effects/shout.ts), in screen space.
      this.voices.clear();
      this.camera.shake(AMBUSH.SHAKE * 1.4);
    });
    events.on('ambushJump', () => this.camera.shake(AMBUSH.SHAKE));
    events.on('ambushScare', (e) => {
      const p = at(e.x, e.y, 40);
      this.popups.text('!!', p.x, p.y, { color: C.white, glow: 'self', scale: 2 }, 1.3, -18, false, p.gy);
      const g = at(e.x, e.y, 26);
      this.particles.burst(g.x, g.y, { count: 8, textures: ['pixel'], colors: [0xaee0ff, 0xffffff], speed: [30, 60], life: [0.4, 0.7], gravity: 160, angle: [-Math.PI * 0.9, -Math.PI * 0.1] });
      this.camera.shake(AMBUSH.SHAKE);
    });
    events.on('bandPoop', (e) => {
      const p = at(e.x, e.y, 26);
      this.popups.icon('poop', p.x, p.y, 2, FX.POPUP_TIME, -8, undefined, p.gy);
      const g = at(e.x, e.y);
      this.particles.burst(g.x, g.y, { count: 6, textures: ['pixel'], colors: DIRT, speed: [18, 40], life: [0.35, 0.6], gravity: 120, angle: [-Math.PI * 0.95, -Math.PI * 0.05] });
    });
    events.on('lifeLost', (e) => {
      const p = at(e.x, e.y, 38);
      this.popups.text(e.lives > 0 ? 'STARVING! -1' : 'STARVED!', p.x, p.y, { color: C.red, glow: 'self', scale: 1 }, 1.4, -10, false, p.gy);
      this.camera.shake(FX.SHAKE_HURT);
    });
  }

  update(dt: number): void {
    this.time += dt;
    this.particles.update(dt);
    // The voices first: held sideways the popups kept in view keep clear of where they are (keepClearOf).
    this.voices.update(dt);
    this.popups.update(dt);
    // Footsteps: dust when running, leaves in bushes, splashes in puddles.
    const p = this.player;
    if (p.moving) {
      this.stepTimer -= dt;
      if (this.stepTimer <= 0) {
        const terrain = this.terrainAt(p.gx, p.gy);
        this.stepTimer = p.running ? 0.11 : 0.22;
        const s = gridToScreen(p.gx, p.gy);
        if (terrain === 'water') {
          this.particles.burst(s.x, s.y - 1, { count: 3, textures: ['pixel'], colors: [0x8fd0ff, 0xffffff], speed: [15, 35], life: [0.2, 0.35], gravity: 160, angle: [-Math.PI * 0.85, -Math.PI * 0.15] });
        } else if (terrain === 'bush' || terrain === 'tall') {
          this.particles.burst(s.x, s.y - 6, { count: 2, textures: ['pixel'], colors: [0x2cb02a, 0x82f24a, 0x14701a], speed: [10, 30], life: [0.3, 0.5], gravity: 90, angle: [-Math.PI * 0.9, -Math.PI * 0.1] });
        } else if (p.running) {
          this.particles.burst(s.x, s.y - 1, { count: 1, textures: ['pixel'], colors: [0xe8dcc0, 0xc8b894], speed: [5, 15], life: [0.25, 0.4], gravity: -20, drag: 4 });
        }
      }
    }
    // Pee stream: little yellow drops falling from Zampanò.
    if (this.streamTimer > 0) {
      this.streamTimer -= dt;
      const s = gridToScreen(this.player.gx, this.player.gy);
      const back = dirToScreenVector(this.player.facing);
      this.particles.burst(s.x - back.x * 6, s.y - 8, {
        count: 1,
        textures: ['pixel'],
        colors: [0xffe23a, 0xfff36a],
        speed: [10, 25],
        life: [0.18, 0.3],
        gravity: 260,
        angle: [Math.PI * 0.3, Math.PI * 0.7],
      });
    }
    // Bark sound waves `)))` travelling in the facing direction.
    this.waves.update(dt);
    // While the poop warning lasts: rings on the nearest hiding place (a bush or tall grass).
    this.hideMarker.update(dt, this.hideSpot, this.bubbleState() > 0);
    // Rings: iso ellipses expanding to the cleaned radius (grid circle → screen ellipse).
    this.rings.update(dt);
    // Digestion warning bubble above Zampanò's head.
    this.bubble.update(this.bubbleState(), this.player, this.time);
  }
}
