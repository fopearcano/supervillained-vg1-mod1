/**
 * The config lock's values (tests/fixtures/config.json, every exported config value as recorded for
 * tests/configLock.test.ts) with their doubles as bits: godot/tests/unit/test_config_lock.gd checks that Config
 * (godot/src/config/config.gd, generated) holds every leaf bit for bit and no key the fixture lacks, and
 * godot/tools/config_readback.gd compares against it to find the leaves Godot's parser misreads.
 */
import configJson from '../../../tests/fixtures/config.json?raw';
import { enc, fixture, type Fixture } from './_lib';

export function dump(): Fixture[] {
  // JSON.parse is correctly rounded: every number comes back as the double the TS config holds.
  return [fixture('config', 'config', 'tests/fixtures/config.json', enc(JSON.parse(configJson)))];
}
