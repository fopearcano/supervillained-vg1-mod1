import type { Game } from '../app/game';
import type { Scene } from '../scene/scene';
import { ConfirmScene } from '../../ui/screens/confirmScene';

/** What a pause menu asks before one of its actions: the heading and one line on what happens. */
export interface Question {
  title: string;
  text: string;
}

/**
 * Asks before a menu's RESTART, RESTART SCENE, SKIP SCENE, QUIT TO TITLE or RETRY (the pause
 * menus, Level End, Game Over) with the title's yes / no question (ConfirmScene: NO, the safe
 * answer, is selected first). The menu is hidden while the
 * question is open; NO, Back and Escape close it and show the menu again. YES runs `yes`, which
 * changes the scene inside a glitch transition: presses during its first half are dropped
 * (Game.step), so a double tap or a second Enter cannot run it twice.
 */
export function confirmOver(game: Game, menu: Scene, question: Question, yes: () => void): void {
  game.audio.play('click');
  menu.root.visible = false;
  const ask: ConfirmScene = new ConfirmScene(game, question.title, question.text, {
    yes,
    no: () => {
      game.scenes.remove(ask);
      menu.root.visible = true;
    },
  });
  game.scenes.push(ask);
}
