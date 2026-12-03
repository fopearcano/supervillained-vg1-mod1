import { bootGame } from './core/app/boot';
import { environmentDiagnostics } from './core/assets/environment';
import { GreenZoneFlow } from './core/flow/greenZoneFlow';
import { EDITION_BOOT } from './greenZoneEdition';

/**
 * The Green Zone test edition's entry: index.html loads it instead of main.ts in Vite's mode
 * `greenzone` (`npm run build:greenzone`, `dev:greenzone`, `android:apk:greenzone`). It boots like
 * main.ts (core/app/boot.ts) with the walk's art only, then plays the Green Zone walk alone
 * (GreenZoneFlow): no story, and none of the full game's debug URL parameters (?story, ?auto, ?as,
 * ?debug, ?skip, ?level); `?art=new|current` still picks the art bank this visit starts with.
 */
async function boot(): Promise<void> {
  const game = await bootGame(EDITION_BOOT);
  const flow = new GreenZoneFlow(game);
  // Android hardware back button (dispatched by MainActivity.java).
  window.addEventListener('svback', () => flow.back());
  game.loop.start();
  flow.toTitle();

  // Automation hook: checks drive the edition through it, as they drive the full game.
  (window as unknown as { __sv: unknown }).__sv = {
    game,
    flow,
    scene: () => flow.current ?? game.scenes.top,
    top: () => game.scenes.top,
    step: (n: number) => game.loop.stepNow(n),
    // The environment art in use (OPTIONS > ART / ?art=): bank, decoded zones, warnings.
    art: () => environmentDiagnostics(),
    // OPTIONS > WORLD / ?world=: the look in use and whether the walk on screen is curved.
    world: () => ({ look: game.worldLook, curved: flow.current?.world.curve.on ?? false }),
  };
}

boot().catch((err) => {
  console.error(err);
  const el = document.getElementById('boot');
  if (el) el.textContent = `ERROR: ${err instanceof Error ? err.message : String(err)}`;
});
