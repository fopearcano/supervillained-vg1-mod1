import { Application, TextureSource } from 'pixi.js';
import { buildGlobalTextures, type BootArt } from '../assets/build';
import { chosenArtBank } from '../assets/environment';
import { loadTitleArt } from '../assets/titleArt';
import { titleFrames } from '../assets/titleAnim';
import { loadPixelFont } from '../render/text/pixelFont';
import { loadSettings } from '../state/settings';
import { TITLE } from '../../config';
import { Game } from './game';

/**
 * The boot both entries share (main.ts, the full game; mainGreenZone.ts, the Green Zone test
 * edition): the PIXI application on #game, the pixel font, the global textures (`boot`: what to
 * build, everything by default) and the environment art bank, the title's art, the Game. The loop
 * is not started: the entry starts it with its first scene.
 */
export async function bootGame(boot?: BootArt): Promise<Game> {
  // Pixel-perfect: every texture is sampled with nearest-neighbor.
  TextureSource.defaultOptions.scaleMode = 'nearest';
  const canvas = document.getElementById('game') as HTMLCanvasElement;
  const app = new Application();
  await app.init({
    canvas,
    width: 216,
    height: 400,
    preference: 'webgl',
    antialias: false,
    resolution: 1,
    autoDensity: false,
    background: 0x0c3a10,
    autoStart: false,
    sharedTicker: false,
    roundPixels: true,
    powerPreference: 'high-performance',
    eventFeatures: { move: false, globalMove: false, click: false, wheel: false },
  });
  app.ticker?.stop();
  await loadPixelFont();
  // The environment art bank: OPTIONS > ART (a temporary test option), or ?art=new|current
  // (OPTIONS > ART switches it later: WalkFlow.toggleArt).
  await buildGlobalTextures(chosenArtBank(loadSettings().newArt, location.search), boot);
  await loadTitleArt();
  const game = new Game(app, canvas);
  // Start decoding the title's animated portrait now (its frames play as they arrive).
  titleFrames(Math.round(game.width * TITLE.DOG_WIDTH));
  document.getElementById('boot')?.remove();
  return game;
}
