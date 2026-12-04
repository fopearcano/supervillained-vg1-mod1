import { describe, expect, it } from 'vitest';
import { CHARACTERS, PLAYABLE_CHARACTER_KEYS, SPRITES, type CharacterKey } from '../src/core/assets/manifest';
import { HUMAN_CAST_KEYS } from '../src/core/assets/nativeCast';
import { CAST_SPECS } from '../src/core/assets/placeholders/cast';
import { SPEAKERS } from '../src/ui/story/speakers';

describe('dedicated campaign cast', () => {
  it('keeps the three church roles and Niketas distinct from reused crowd identities', () => {
    const roles = ['abbot', 'envoy', 'bishop', 'niketas', 'clerk', 'cook', 'sailmaker', 'fulk', 'householdWoman'] as const;
    const portraits = roles.map((role) => SPEAKERS[role]!.portrait);
    expect(new Set(portraits).size).toBe(roles.length);
    for (const key of portraits as CharacterKey[]) {
      // The delivered 120 px men are packed atlases (sprites/cast); the abbot and Niketas are still pixel-cast.
      if (HUMAN_CAST_KEYS.includes(key)) expect(CHARACTERS[key].atlas).toBe(`sprites/cast/${key}.json`);
      else expect(CHARACTERS[key].sheet).toBe(`sprites/pixel-cast/${key}.png`);
    }
    expect(SPEAKERS.niketas!.portrait).not.toBe(SPEAKERS.greek!.portrait);
    expect(SPEAKERS.householdWoman!.portrait).not.toBe(SPEAKERS.lady!.portrait);
  });

  it('has an emergency procedural fallback for every declared character', () => {
    for (const key of Object.keys(CHARACTERS)) {
      expect(CAST_SPECS[key], `missing fallback: ${key}`).toBeDefined();
    }
  });

  it('the Professor (Alex Bearder) is his eight-direction delivery, three times the dog, with his own face', () => {
    const prof = CHARACTERS.professor;
    expect([prof.frameW, prof.frameH, prof.anchorX, prof.anchorY]).toEqual([120, 120, 60, 108]);
    expect(prof.sheet).toBe('sprites/professor/professor_idle.png');
    expect(prof.animSheets).toEqual({
      walk: 'sprites/professor/professor_walk.png',
      run: 'sprites/professor/professor_run.png',
      bark: 'sprites/professor/professor_talk.png',
      hurt: 'sprites/professor/professor_hurt.png',
    });
    expect(prof.anims.idle!.frameDurationsMs).toEqual([1600, 120]);
    // A man's box and step (the cast's are 30 x 35 and 0.25 tiles).
    expect(prof.body!.box.h).toBeGreaterThan(97);
    expect(prof.body!.radius).toBe(0.45);
    expect(SPRITES.professorFace.file).toBe('sprites/professor/professorFace.png');
    expect([SPRITES.professorFace.w, SPRITES.professorFace.h]).toEqual([40, 40]);
    expect('legs' in SPRITES).toBe(false);
    expect(SPEAKERS.professor!.name).toBe('PROFESSOR BEARDER');
  });

  it("his purple dog bed is the owner's art", () => {
    expect(SPRITES.dogBed.file).toBe('sprites/dogBed.png');
    expect([SPRITES.dogBed.w, SPRITES.dogBed.h, SPRITES.dogBed.variants]).toEqual([40, 24, 1]);
  });
});

describe('additional player-ready dogs', () => {
  it('permits dog player skins without marking human NPCs as playable', () => {
    expect(PLAYABLE_CHARACTER_KEYS).toEqual([
      'zampano', 'zampanoCross', 'zampanoKnight', 'sbrimbrulon', 'sbrimbrulonKnight',
      'bagnaskiz', 'bagnaskizEmperor',
    ]);
  });

  it.each(['bagnaskiz', 'bagnaskizEmperor'] as const)('%s supplies every controller action with a native ground anchor', (key) => {
    const def = CHARACTERS[key];
    expect(Object.keys(def.anims)).toEqual([
      'idle', 'walk', 'run', 'sniff', 'pee', 'poop', 'eat', 'bark', 'fetch', 'hurt', 'sit', 'tired',
    ]);
    expect([def.frameW, def.frameH, def.anchorX, def.anchorY]).toEqual([40, 40, 20, 36]);
    // The full-colour 8-directions delivery (see bagnaskizAnimations.test.ts).
    expect(def.animSheets?.tired).toBe(key === 'bagnaskiz' ? 'sprites/bagnaskiz-tired.png' : 'sprites/bagnaskizArmoured-tired.png');
    for (const anim of ['pee', 'poop', 'bark', 'fetch'] as const) {
      expect(def.anims[anim]!.loop).toBe(false);
    }
    expect(def.anims.hurt!.loop).toBe(key === 'bagnaskiz');
  });
});

describe('playing as another dog (?as=)', () => {
  it("maps Zampanò's costumes to the dog's own, armour for armour", async () => {
    const { costumeFor, ARMOURED_SKINS } = await import('../src/core/assets/manifest');
    expect(costumeFor('zampano', 'zampanoKnight')).toBe('zampanoKnight');
    expect(costumeFor('sbrimbrulon', 'zampano')).toBe('sbrimbrulon');
    expect(costumeFor('sbrimbrulon', 'zampanoCross')).toBe('sbrimbrulon');
    expect(costumeFor('sbrimbrulon', 'zampanoKnight')).toBe('sbrimbrulonKnight');
    expect(costumeFor('bagnaskiz', 'zampano')).toBe('bagnaskiz');
    expect(costumeFor('bagnaskiz', 'zampanoKnight')).toBe('bagnaskizEmperor');
    // An explicit other dog stays as asked.
    expect(costumeFor('bagnaskiz', 'sbrimbrulonKnight')).toBe('sbrimbrulonKnight');
    for (const k of ['zampanoKnight', 'sbrimbrulonKnight', 'bagnaskizEmperor'] as const) expect(ARMOURED_SKINS.has(k)).toBe(true);
    expect(ARMOURED_SKINS.has('bagnaskizMarshal')).toBe(false);
  });
});
