import type { Game } from '../../core/app/game';
import { PixelText } from '../../core/render/text/pixelText';
import { big, Overlay } from '../widgets/overlay';
import { C } from '../widgets/retro';

/** QUIT in a browser tab (a web page cannot close its own tab): a goodbye card, tap to go back. */
export class GoodbyeScene extends Overlay {
  private readonly heading = big('THANKS FOR PLAYING', C.yellow, 1);
  private readonly text = new PixelText('YOU CAN CLOSE THIS TAB NOW.\nTAP TO GO BACK TO THE TITLE.', { color: C.white, shadow: '#000000', align: 'center', lineGap: 4 }).setOrigin(0.5, 0);

  constructor(
    game: Game,
    private readonly onBack: () => void,
  ) {
    super(game, 0.85);
    this.root.addChild(this.heading, this.text);
  }

  protected layout(): void {
    const { w, h } = this;
    this.heading.position.set(Math.round(w / 2), Math.round(h * 0.42));
    this.text.position.set(Math.round(w / 2), Math.round(h * 0.42 + 18));
  }

  /** Android Back: closes the card. */
  back(): void {
    this.onBack();
  }

  override update(dt: number): void {
    super.update(dt);
    const input = this.game.input;
    if (this.time > 0.5 && (input.consumeTaps().length || input.consumeContinue() || input.consume('back'))) this.onBack();
  }
}
