/**
 * The knight's kit (pure, tested): twelve pieces of a knight's harness, one hidden on each dream
 * errand's stage, found by going round the stage as a dog does, by the nose (story/walk/forage.ts).
 * The finds are optional: like the One-Dog Band's (band.ts) they never touch the story's choices,
 * meters, quotas, fights or the ending, only the kit's page in the Wonders Book. Nothing physical
 * comes back from the dream: the Book keeps what he found, as it keeps the marvels. The ids are
 * stable save keys, independent of the names shown.
 */
import type { SpriteKey } from '../../core/assets/manifest';
import type { CampaignState } from './model';

/** The twelve pieces, in the order the story meets them (and the Book shows them). */
export const KIT_IDS = ['pennon', 'spurs', 'surcoat', 'lance', 'saddle', 'coif', 'mittens', 'bridle', 'whetstone', 'seal', 'horseshoe', 'horn'] as const;

export type KitId = (typeof KIT_IDS)[number];

/** What the save keeps: the pieces found. */
export interface Kit {
  found: KitId[];
}

export interface KitPiece {
  id: KitId;
  /** Its name (the notice and the Book). */
  name: string;
  /** The Book's line about it. */
  line: string;
  /** The scene whose errand hides it (`ErrandDef.kit` there; tests/forage.test.ts checks it). */
  scene: string;
  /** How it is drawn, lying where it was left. */
  sprite: SpriteKey;
}

/** The pieces, in KIT_IDS order: one per dream errand, from the tourney field to the dream's last scraps. */
export const KIT_PIECES: readonly KitPiece[] = [
  { id: 'pennon', name: 'A PENNON', line: "A KNIGHT'S LITTLE FLAG, FOR THE TIP OF A LANCE. LEFT ON THE TOURNEY FIELD.", scene: '2.2', sprite: 'kitPennon' },
  { id: 'spurs', name: 'GILT SPURS', line: 'THE FIRST THING BUCKLED ON A NEW KNIGHT. HE HAS FOUR FEET AND TWO SPURS.', scene: '2.3', sprite: 'kitSpurs' },
  { id: 'surcoat', name: 'A SURCOAT', line: 'A CLOTH COAT OVER THE MAIL, AGAINST THE SUN AND THE RAIN. IT REACHES THE GROUND.', scene: '3.2', sprite: 'kitSurcoat' },
  { id: 'lance', name: 'A LANCE', line: 'TEN FEET OF ASH WITH AN IRON POINT. HE CAN LIFT ONE END.', scene: '3.4', sprite: 'kitLance' },
  { id: 'saddle', name: 'A WAR SADDLE', line: 'HIGH IN FRONT AND HIGH BEHIND, SO A KNIGHT STAYS ON. THE HORSE IS ANOTHER MATTER.', scene: '4.1', sprite: 'kitSaddle' },
  { id: 'coif', name: 'A MAIL COIF', line: 'A HOOD OF RINGS FOR UNDER THE HELMET. IT SMELLS OF SOMEBODY ELSE.', scene: '4.3', sprite: 'kitCoif' },
  { id: 'mittens', name: 'MAIL MITTENS', line: 'RINGS FOR THE HANDS. HE HAS PAWS. HE KEPT THEM.', scene: '5.2', sprite: 'kitMittens' },
  { id: 'bridle', name: 'A BRIDLE', line: 'FOR A HORSE HE DOES NOT HAVE. YET.', scene: '5.3', sprite: 'kitBridle' },
  { id: 'whetstone', name: 'A WHETSTONE', line: "FOR THE SWORD'S EDGE IN THE LONG WINTER. HE LICKED IT. SALT.", scene: '6.1', sprite: 'kitWhetstone' },
  { id: 'seal', name: "A KNIGHT'S SEAL", line: 'A KNIGHT ON HORSEBACK, IN WAX, ON A STRING. NOT HIM. NOT YET.', scene: '6.3', sprite: 'kitSeal' },
  { id: 'horseshoe', name: 'A HORSESHOE', line: 'IRON, STILL WARM FROM THE FIRE. NOBODY SWEARS AN OATH OVER A HORSESHOE.', scene: '7.9', sprite: 'kitHorseshoe' },
  { id: 'horn', name: 'A HORN', line: "THE DREAM'S LAST SCRAP: A HUNTING HORN, TO CALL THE OTHERS. HE BLEW IT. IT SAID WOOF.", scene: '8.1', sprite: 'kitHorn' },
];

export function isKitId(v: unknown): v is KitId {
  return typeof v === 'string' && (KIT_IDS as readonly string[]).includes(v);
}

export function kitPiece(id: KitId): KitPiece {
  return KIT_PIECES.find((p) => p.id === id)!;
}

export function newKit(): Kit {
  return { found: [] };
}

/**
 * A kit as a save holds it, made safe: only known ids, each once, in the Book's order. Anything
 * else (missing, damaged, a save from before the kit) is an empty kit.
 */
export function cleanKit(raw: unknown): Kit {
  const r = (raw && typeof raw === 'object' ? raw : {}) as { found?: unknown };
  const list = Array.isArray(r.found) ? r.found : [];
  return { found: KIT_IDS.filter((id) => list.includes(id)) };
}

/** He found a piece: true the first time, false (and nothing changes) after. */
export function findPiece(state: CampaignState, id: KitId): boolean {
  if (state.kit.found.includes(id)) return false;
  state.kit.found = KIT_IDS.filter((k) => k === id || state.kit.found.includes(k));
  return true;
}

export function hasPiece(state: CampaignState, id: KitId): boolean {
  return state.kit.found.includes(id);
}

/** Every piece found: a knight, from the spurs to the horn. */
export function kitComplete(kit: Kit): boolean {
  return KIT_IDS.every((id) => kit.found.includes(id));
}

/**
 * A finished replay keeps only what it newly found for the kit: the pieces are added to the saved
 * campaign; nothing else of the replay is (as the band's finds, band.ts `mergeBand`). Returns the
 * pieces added.
 */
export function mergeKit(into: CampaignState, from: Kit): KitId[] {
  const added = KIT_IDS.filter((id) => from.found.includes(id) && !into.kit.found.includes(id));
  if (added.length) into.kit.found = KIT_IDS.filter((id) => into.kit.found.includes(id) || added.includes(id));
  return added;
}
