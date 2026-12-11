import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { findSubLevel } from '../src/content/campaign/chapters';
import { STORY_MAPS } from '../src/content/maps/storyMaps';
import type { ExitLandmarkStyle, WalkDef } from '../src/story/walk/walkStep';
import { parseAsciiMap } from '../src/systems/world/level';

type StepWithDef = { def?: WalkDef };

function directLandmarks(id: string): ExitLandmarkStyle[] {
  const found = findSubLevel(id);
  if (!found) throw new Error(`missing scene ${id}`);
  return found.chapter.subLevels[found.index]!.script()
    .map((step) => (step as StepWithDef).def?.goal?.landmark?.style)
    .filter((style): style is ExitLandmarkStyle => style !== undefined);
}

describe('story exit landmark content', () => {
  it('annotates only direct walks whose destination is a physical threshold', () => {
    expect(directLandmarks('1.1')).toEqual(['ivy']);
    expect(directLandmarks('3.4')).toEqual(['gangplank']);
    expect(directLandmarks('5.5')).toEqual(['storehouse', 'camp']);
    expect(directLandmarks('7.2')).toEqual(['camp']);
    expect(directLandmarks('7.5')).toEqual(['courtyard']);
    // 7.6: one door at the foot of the carpet, placed with the stage, reached by the walk out.
    expect(directLandmarks('7.6')).toEqual(['palace']);
    expect(directLandmarks('7.7')).toEqual(['brokenGate']);
    expect(directLandmarks('8.1')).toEqual(['shattered']);

    for (const id of ['1.2', '1.3', '1.4', '1.5', '2.1', '3.1', '3.2', '3.3', '7.3', '7.4', '7.8', '7.9', '8.2', '8.3', '8.4']) {
      expect(directLandmarks(id), id).toEqual([]);
    }
  });

  it('marks both possible 7.7 breach walks and removes the old manual ivy placement', () => {
    const ch7 = readFileSync('src/content/campaign/chapters/ch7.ts', 'utf8');
    expect(ch7.match(/landmark: \{ style: 'breach'/g)).toHaveLength(2);

    const ch1 = readFileSync('src/content/campaign/chapters/ch1.ts', 'utf8');
    expect(ch1).not.toContain('function ivyGate');
    expect(ch1).not.toContain('call(ivyGate)');
  });

  it('reuses the existing neighborhood wicket and Jerusalem city gate without duplicates', () => {
    const neighborhood = parseAsciiMap(STORY_MAPS.neighborhood.rows, { base: STORY_MAPS.neighborhood.base, requireExit: false });
    const santina = neighborhood.markers['8']!;
    const wickets = neighborhood.props.filter((prop) => prop.kind === 'wicket');
    const wicketDistance = Math.min(...wickets.map((prop) => Math.hypot(prop.i - santina.i, prop.j - santina.j)));
    expect(santina).toBeDefined();
    expect(wickets.length).toBeGreaterThan(0);
    expect(wicketDistance).toBeLessThanOrEqual(5);

    const jerusalem = parseAsciiMap(STORY_MAPS.jerusalem.rows, { base: STORY_MAPS.jerusalem.base, requireExit: false });
    const approach = jerusalem.markers['1']!;
    const gate = jerusalem.props.find((prop) => prop.kind === 'gate')!;
    expect(approach).toBeDefined();
    expect(gate).toBeDefined();
    expect(Math.hypot(gate.i - approach.i, gate.j - approach.j)).toBeLessThanOrEqual(5);
  });
});
