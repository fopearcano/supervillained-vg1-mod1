// The city's floor design (floorDesigns["7:city"]) made from the plan's paint (scripts/city/plan.py),
// the same in both art manifests (each file keeps its line ends). Development only (docs/CITY.md).
// From the repository root: node scripts/city/floor.mjs OUT_DIR/paint.txt [--write] [--verbose]
// Paint letters: s sand, e earth, f flagstone, m marble, o mosaic, b brick, c cobble, r rug,
// p planks, g meadow, q quay, v gravel, h hatch. The plan paints stone and sand (and quay on the piers);
// carpet and grass keep their ground's material. Edges and frames follow scripts/floors/carry.ts.
import { readFileSync, writeFileSync } from 'node:fs';
import { runnerImport } from 'vite';
const opts = { root: process.cwd(), configFile: false, logLevel: 'error' };
const { module: carry } = await runnerImport('/scripts/floors/carry.ts', opts);
const { module: story } = await runnerImport('/src/content/maps/storyMaps.ts', opts);
const { module: level } = await runnerImport('/src/systems/world/level.ts', opts);
const def = story.STORY_MAPS.city;
const grid = level.parseAsciiMap(def.rows, { base: def.base, requireExit: false });
const W = grid.width, H = grid.height;
const LEG = { s: 'sand', e: 'earth', f: 'flagstone', m: 'marble', o: 'mosaic', b: 'brick', c: 'cobble', r: 'rug', p: 'planks', g: 'meadow', q: 'quay', v: 'gravel', h: 'hatch' };
const paint = readFileSync(process.argv[2], 'utf8').split('\n');
const write = process.argv.includes('--write');
for (const file of ['public/environment-ink/manifest.json', 'public/environment-ink-vibrant/manifest.json']) {
  const text = readFileSync(file, 'utf8');
  const crlf = text.includes('\r\n');
  const manifest = JSON.parse(text);
  const old = manifest.floorDesigns['7:city'];
  const frames = new Set(Object.keys(manifest.zones[old.environment].frames));
  const mat = new Array(W * H).fill(undefined);
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const g = grid.ground[j * W + i];
    if (!carry.ART_GROUNDS.has(g)) continue;
    const p = paint[j]?.[i] ?? ' ';
    // the plan paints stone and sand; carpet, dock and grass keep their ground's material
    let m = carry.DEFAULT_MATERIAL[g];
    if (p !== ' ' && (m === 'cobble' || m === 'sand' || (m === 'planks' && p === 'q'))) m = LEG[p];
    if (!frames.has(`floorArt_${m}_0_0`)) throw new Error(`${file}: no ${m}`);
    mat[j * W + i] = m;
  }
  const at = (i, j) => (i < 0 || j < 0 || i >= W || j >= H ? undefined : mat[j * W + i]);
  const tiles = {};
  let approx = 0;
  const count = {};
  for (let k = 0; k < W * H; k++) {
    const m = mat[k];
    if (!m) continue;
    const i = k % W, j = (k - i) / W;
    const e = (at(i, j - 1) !== m ? 1 : 0) | (at(i + 1, j) !== m ? 2 : 0) | (at(i, j + 1) !== m ? 4 : 0) | (at(i - 1, j) !== m ? 8 : 0);
    const f = carry.floorFrame(m, (i % 2) + 2 * (j % 2), e, frames);
    if (!f) throw new Error(`no frame ${m} ${e}`);
    if (!f.exact) {
      approx++;
      if (process.argv.includes('--verbose')) console.log(`  approx ${m} at (${i},${j}) edges ${e} -> ${f.name}`);
    }
    tiles[String(k)] = f.name;
    count[m] = (count[m] ?? 0) + 1;
  }
  console.log(file, W, 'x', H, Object.keys(tiles).length, 'tiles, approximated', approx, JSON.stringify(count));
  manifest.floorDesigns['7:city'] = { width: W, height: H, environment: old.environment, tiles };
  if (write) {
    let out = JSON.stringify(manifest, null, 2) + '\n';
    if (crlf) out = out.replace(/\n/g, '\r\n');
    writeFileSync(file, out);
  }
}
