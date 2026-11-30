import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import * as config from '../src/config';
import { C } from '../src/ui/widgets/retro';

/**
 * The number lock (BLUEPRINT.md, Rule 2, lock 2): every exported config value is exactly what
 * tests/fixtures/config.json records. Moving or regrouping config must keep this test green without
 * touching the fixture; a deliberate tuning change records it again, in the same commit (it was
 * recorded at abc7662 for the restructure, then after the first gameplay pass).
 */
describe('config lock', () => {
  const before = JSON.parse(readFileSync('tests/fixtures/config.json', 'utf8')) as Record<string, unknown>;
  const now = JSON.parse(JSON.stringify({ ...config, C })) as Record<string, unknown>;
  it('exports the same config objects', () => {
    expect(Object.keys(now).sort()).toEqual(Object.keys(before).sort());
  });
  for (const key of Object.keys(before)) {
    it(`${key} keeps every value`, () => expect(now[key]).toEqual(before[key]));
  }
});
