/**
 * The sprite strips the art brief has delivered (docs/art-brief/: a drawing per key, imported by
 * scripts/art/import_brief.py, which writes this list; never edit it by hand): sprite key -> its
 * strip in public/ (each variant w x h, side by side, as the manifest's `file`). A sprite listed
 * here loads its strip (core/assets/manifest.ts, `brief`); one not listed keeps its drawing in
 * code, and the game never asks for a file the delivery has not brought.
 */
export const BRIEF_STRIPS: Readonly<Record<string, string>> = {
  // import_brief.py: the delivered strips, one per line.
  kitLance: 'sprites/world-props/kitLance.png',
  kitSurcoat: 'sprites/world-props/kitSurcoat.png',
};
