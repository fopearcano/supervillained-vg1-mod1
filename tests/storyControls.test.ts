import { describe, expect, it } from 'vitest';
import { StoryControls } from '../src/story/engine/controls';
import type { StoryScene } from '../src/story/engine/storyScene';

/** A StoryControls over a stand-in scene: what it asks of the touch controls is recorded. */
function controlsFor(knighted: boolean) {
  const configured: Array<{ knight?: boolean; action: string }> = [];
  const shown: Array<{ mode: string; label: string; count: number }> = [];
  const scene = {
    knighted,
    controls: {
      configure: (o: { knight?: boolean; action: string }) => configured.push(o),
      setActionMode: (mode: string, label: string, _index: number, count: number) => shown.push({ mode, label, count }),
      setEnabled: () => {},
    },
    game: { input: { joystick: { active: false }, usingTouch: true }, audio: { play: () => {} } },
    world: null,
    notice: () => {},
  };
  return { sc: new StoryControls(scene as unknown as StoryScene), configured, shown };
}

describe("the action button's modes in a story walk (StoryControls.setControls)", () => {
  it("a scene whose own action is a BARK (1.1's bucket, 2.1's helm) has that one mode: no BARK-for-BARK switcher", () => {
    const { sc, shown } = controlsFor(false);
    sc.setControls(true, 'BARK', false, { own: true });
    expect(sc.actionModes).toEqual(['scene']);
    expect(sc.actionMode).toBe('scene');
    expect(shown.at(-1)).toEqual({ mode: 'scene', label: 'BARK', count: 1 });
  });

  it('an own action with another name keeps BARK as a second mode', () => {
    const { sc } = controlsFor(false);
    sc.setControls(true, 'DRINK', true, { own: true });
    expect(sc.actionModes).toEqual(['scene', 'bark']);
    expect(sc.actionMode).toBe('scene');
  });

  it('no own action: BARK; a knight adds the SWORD and the SHIELD', () => {
    expect(controlsFor(false).sc.actionModes).toEqual(['bark']);
    const plain = controlsFor(false);
    plain.sc.setControls(true, 'BARK', true, {});
    expect(plain.sc.actionModes).toEqual(['bark']);
    const knight = controlsFor(true);
    knight.sc.setControls(true, 'BARK', true, {});
    expect(knight.sc.actionModes).toEqual(['bark', 'sword', 'shield']);
    knight.sc.setControls(true, 'LOOK', true, { own: true });
    expect(knight.sc.actionModes).toEqual(['scene', 'bark', 'sword', 'shield']);
    knight.sc.setControls(true, 'BARK', true, { own: true });
    expect(knight.sc.actionModes).toEqual(['scene', 'sword', 'shield']);
  });

  it('a fight starts on the SWORD (knights), else on BARK, or on the own bark if that is the only one', () => {
    const knight = controlsFor(true);
    knight.sc.setControls(true, 'BARK', true, { fight: true });
    expect(knight.sc.actionMode).toBe('sword');
    const plain = controlsFor(false);
    plain.sc.setControls(true, 'BARK', true, { fight: true });
    expect(plain.sc.actionMode).toBe('bark');
    plain.sc.setControls(true, 'BARK', true, { fight: true, own: true });
    expect(plain.sc.actionMode).toBe('scene');
  });

  it('tells the touch controls whether he is a knight (the SWORD and SHIELD gestures)', () => {
    const plain = controlsFor(false);
    plain.sc.setControls(true, 'BARK', true, {});
    expect(plain.configured.at(-1)?.knight).toBe(false);
    const knight = controlsFor(true);
    knight.sc.setControls(true, 'BARK', true, {});
    expect(knight.configured.at(-1)?.knight).toBe(true);
  });

  it('the switcher does nothing with one mode', () => {
    const { sc, shown } = controlsFor(false);
    sc.setControls(true, 'BARK', false, { own: true });
    const before = shown.length;
    sc.cycleActionMode();
    expect(sc.actionMode).toBe('scene');
    expect(shown.length).toBe(before);
  });
});
