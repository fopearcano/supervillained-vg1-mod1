import { readFileSync } from 'node:fs';
import { registerHooks } from 'node:module';

const hook = registerHooks({
  resolve(specifier, context, resolve) {
    if (specifier.startsWith('.') && context.parentURL?.endsWith('.ts')) {
      return resolve(`${specifier}.ts`, context);
    }
    return resolve(specifier, context);
  },
});

const {
  drawCityGate, drawExitLandmark, drawGardenWicket, exitLandmarkVariant, EXIT_LANDMARK_FRAME,
} = await import('../src/core/assets/environmentLandmarks.ts');
hook.deregister();

const staticGates = { gate_0: drawCityGate, wicket_0: drawGardenWicket };
const landmarkZones = {
  park: 'ch01_greenzone',
  ivy: 'ch01_greenzone',
  gangplank: 'ch03_venice',
  camp: 'ch07_constantinople',
  courtyard: 'ch07_constantinople',
  palace: 'ch07_palace',
  breach: 'ch07_constantinople',
  shattered: 'ch08_shattered',
  storehouse: 'ch05_zara',
  brokenGate: 'ch07_constantinople',
};

const encode = (buffer) => Buffer.from(buffer.data.buffer).toString('base64');
const banks = ['environment-ink', 'environment-ink-vibrant'];
const output = [];

for (const bank of banks) {
  const manifestUrl = new URL(`../public/${bank}/manifest.json`, import.meta.url);
  const { zones } = JSON.parse(readFileSync(manifestUrl, 'utf8'));
  for (const [zoneId, zone] of Object.entries(zones)) {
    for (const [name, draw] of Object.entries(staticGates)) {
      const frame = zone.frames[name];
      const image = draw(zone.palette);
      if (frame.w !== image.w || frame.h !== image.h) throw new Error(`${bank}/${zoneId}/${name} dimensions do not match`);
      output.push({ bank, zone: zoneId, name, atlas: zone.image, ...frame, rgba: encode(image) });
    }
  }
  const landmarkContexts = [...Object.entries(landmarkZones), ['camp', 'ch05_zara']];
  for (const [style, zoneId] of landmarkContexts) {
    for (const orientation of ['NE', 'NW']) {
      for (const part of ['back', 'front']) {
        const variant = exitLandmarkVariant(style, orientation, part);
        const image = drawExitLandmark(zones[zoneId].palette, variant);
        output.push({ bank, zone: zoneId, style, orientation, part, variant, ...EXIT_LANDMARK_FRAME, rgba: encode(image) });
      }
    }
  }
}

process.stdout.write(JSON.stringify(output));
