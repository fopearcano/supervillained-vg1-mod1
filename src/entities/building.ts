import { Sprite } from 'pixi.js';
import { subTexture, textures } from '../core/assets';
import { gridToScreen } from '../core/math/projection';
import { BUILDINGS, buildingPieces, buildingTexture, type BuildingKind, type BuildingPlacement } from '../systems/world/buildings';
import { Entity } from './entity';

/**
 * A building of the map bigger than a tile (systems/world/buildings.ts) as a group of columns: its
 * pieces fade together, so the dog behind it never shows through a stripe of it.
 */
export class BuildingGroup {
  /** Any of its pieces hides the player this frame (World.render). */
  hides = false;
  readonly pieces: BuildingColumn[] = [];
  /**
   * The middle of its footprint on the ground (world px): where the curved world reads the one drop
   * all its columns take, so it moves down whole, never in steps (World.render).
   */
  readonly centre: { x: number; y: number };

  constructor(readonly placement: BuildingPlacement) {
    const d = BUILDINGS[placement.kind];
    this.centre = gridToScreen(placement.i + d.a / 2, placement.j + d.b / 2);
  }

  get kind(): BuildingKind {
    return this.placement.kind;
  }
}

/** One 16 px column of a building's drawing, sorted at its own front edge. */
export class BuildingColumn extends Entity {
  readonly sprite: Sprite;

  constructor(
    readonly group: BuildingGroup,
    readonly column: number,
  ) {
    super();
    const p = group.placement;
    const whole = textures.get(buildingTexture(p.kind));
    const w = whole.frame.width;
    const h = whole.frame.height;
    const piece = buildingPieces(p.i, p.j, BUILDINGS[p.kind], w, h)[column]!;
    this.sprite = new Sprite(subTexture(whole, piece.x0, 0, piece.x1 - piece.x0, h, piece.anchorX, piece.anchorY));
    this.sprite.roundPixels = true;
    this.addChild(this.sprite);
    this.setPosition(piece.gx, piece.gy);
    this.fadeable = true;
    this.cullBox = { x: -piece.anchorX, y: -piece.anchorY, w: piece.x1 - piece.x0, h };
    group.pieces.push(this);
    this.sync(1);
  }

  /** Its own frame of the building page goes with it (the page itself stays, shared). */
  override destroy(): void {
    const own = this.sprite.texture;
    super.destroy();
    own.destroy(false);
  }
}

/** The columns of one placed building (as many as its footprint is wide: a + b). */
export function buildingColumns(placement: BuildingPlacement): BuildingColumn[] {
  const group = new BuildingGroup(placement);
  const d = BUILDINGS[placement.kind];
  for (let k = 0; k < d.a + d.b; k++) new BuildingColumn(group, k);
  return group.pieces;
}
