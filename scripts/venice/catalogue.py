"""Level 3's building kinds: footprint a (along i) x b (along j), wall + roof = height (px of drawing
above the footprint's diamond, a kind's `height` in the game's catalogue, godot/data/buildings.json), the
frame w = 16 (a+b), h = 8 (a+b) + height, anchor (16 a, h). Every key is unique against the city's kinds
(`CITY_KINDS` in godot/data/buildings.json; check_names()). Each kind also carries its brief
for the art (what it depicts in 1202, what to avoid, how certain that is): docs/art-brief/level3/.

Scale (DECISIONS.md, "the cast is out of scale"): a storey is 18 px and a tiled roof 12 px, as the
city's houses (h11a 45, h22a 47 px). A man of the cast is 93 px and Zampano 30 px: the cast is drawn
about 10 times the buildings' scale (a man is five storeys tall on screen, half a storey in life).
Raising the walls to the cast's scale would need storeys of about 190 px: no landmark would fit the
upright view. Certainty (what the drawing shows, for 1202): KNOWN (sources), LIKELY (inferred from
sources and later evidence), CONJECTURE (our guess), ADAPTATION (invented for the story).
"""
from __future__ import annotations
import os
import sys
from vplan import CAT, kind

STOREY, ROOF = 18, 12
L, HSE, SHIP, BOAT, CAMP, INT = 'landmark', 'house', 'ship', 'boat', 'camp', 'interior'
HERE = os.path.dirname(os.path.abspath(__file__))

# ------------------------------------------------------------------------------------ San Marco
kind('sanMarco', 6, 6, 40, 48, L,
     "San Marco as the Contarini church dedicated in 1094: a severe BRICK Greek-cross church; five LOW brick domes on short drums (lead sheathing at most; no lanterns); the WEST front (+j face, lit) a brick narthex of round arches and deep niches, three portals, little marble, a mosaic lunette over the middle portal at most; the SOUTH flank (+i face, shaded) brick with blind arcading, the narthex's south end walled as an entry hall. KNOWN: the plan, the five domes, the narthex; LIKELY: the low brick domes before the 13th-century timber shells; CONJECTURE: the facade's detail.",
     "the 13th-century high timber domes with lanterns, the marble skin and two tiers of columns, the four bronze horses (after 1204), the Gothic crown of pinnacles and statues (15th c.), the Tetrarchs and the Pilastri Acritani (spoils of 1204 and 1258)", 'LIKELY')
kind('sanMarcoCampanile', 2, 2, 160, 40, L,
     "St Mark's campanile as Vitale II Michiel left it (1156-1172): a plain BRICK square shaft with shallow pilaster strips, a belfry of round arches, a PYRAMIDAL spire; the city's tallest thing and the ships' landmark. It stands at the corner where the Piazza meets the Piazzetta, a low house against its west (+j) face (the square's south side built up to it: LIKELY). Height compressed: the real tower is about 12 storeys of a house.",
     "the gilded angel (1513), the masonry spire of 1512-1514, the Loggetta at its foot (1540s), a free-standing tower in an open square", 'LIKELY')
kind('sanMarcoCanonica', 6, 3, 2 * STOREY, ROOF, L,
     "the canons' houses and the palace's north wing behind the church's apse (between the Rio di Palazzo and the Basilica's east end): plain brick, two storeys, tiled roof; its west (+j, lit) face toward the canons' yard with small round-arched windows and a door; its south (+i, shaded) face plain brick (the Doge's palace stands against it in the game, so mostly its roof and its west face are seen).",
     'anything Gothic or Renaissance', 'CONJECTURE')
kind('palazzoDucale', 6, 6, 52, 20, L,
     "Ziani's Doge's palace (rebuilt 1173-1177): Veneto-Byzantine ranges round a court. WEST front (+j, lit, on the Piazzetta): a ground-floor portico of round arches and an open loggia above. SOUTH front (+i, shaded, on the Molo and the lagoon): a range over a portico with a square corner TOWER at each end of this front (kept from the old castle). Brick and Istrian stone, tiled roofs; the court's arcades glimpsed over the roof line. KNOWN: Ziani's rebuilding; CONJECTURE: every detail of its form.",
     "the pink Gothic palace of 1340 onward, the Porta della Carta (1438), the Bridge of Sighs (1600), the Scala dei Giganti", 'CONJECTURE')
kind('procuratia', 4, 4, 2 * STOREY, ROOF, L,
     "a segment of Ziani's long building on the north side of the Piazza (the later Procuratie Vecchie's ancestor): two storeys, a continuous ground-floor arcade of Veneto-Byzantine stilted round arches with shops, dwellings above with paired arched windows, tiled roof. The arcade is on the SOUTH face (+i, shaded) toward the square; the +j face is a plain party wall (the next segment stands against it).",
     'the Procuratie Vecchie of 1512 (three storeys, 50 arches), the clock tower (1496-99), cafe arcades', 'LIKELY')
kind('procuratiaEnd', 4, 4, 2 * STOREY, ROOF, L,
     'the west end of the same range: as procuratia, its +j (west) face a finished gable with a corner pier and one arched door.', 'as procuratia', 'LIKELY')
kind('ospizioOrseolo', 5, 3, 14, 10, L,
     "the Orseolo pilgrims' hospice and its row on the Piazza's south side: LOW (the square lies behind it on screen): one storey and a loft, brick, a timber gallery and shop shutters on the SOUTH face (+i) toward the Molo, tiled roof. KNOWN: the hospice stood on the square's south side by the campanile; LIKELY: the line of its front (the square's 1202 south edge); CONJECTURE: its form.",
     'the Procuratie Nuove (from 1581), the Library (1537)', 'LIKELY')
kind('sanGeminiano', 4, 3, 28, ROOF, L,
     ("San Geminiano, the small church Ziani rebuilt at the Piazza's west end, drawn BROAD to fit its footprint "
      "(ADAPTATION: its true plan is not known): brick, one straight tiled roof whose ridge runs east from the middle "
      "of its WEST end (+j, lit, the long face here: a broad gable end), a semicircular brick apse standing out from "
      "the middle of that west wall under its own half-cone tiled roof; its SOUTH flank (+i, shaded, the short face) "
      "with one arched side portal and two small round-arched windows; a low bell-gable on the ridge's east end; its "
      "east front faces the square and is not seen from this side."),
     "Sansovino's church of 1557, the Ala Napoleonica (1807)", 'LIKELY')
# ------------------------------------------------------------------------------------- Castello
kind('sanZaccaria', 3, 4, 44, 20, L,
     "San Zaccaria, the church of the Benedictine nuns who gave land for the Piazza: Romanesque brick, a tall nave, the FRONT on the WEST (+j, lit) onto its campo with a gable, a round window and one portal, small round-arched windows on the SOUTH flank (+i), a low campanile at its back SOUTH-EAST corner, where the shaded flank shows it (CONJECTURE: which corner).",
     'the Renaissance white facade (15th c.)', 'LIKELY')
kind('bragora', 3, 3, 30, 18, L,
     'San Giovanni in Bragora, a small brick parish church: the FRONT on the WEST (+j) onto its campo with a gable and a round window, a bell-cote; the campo also runs along its north side.',
     'the Gothic rebuilding (1475)', 'LIKELY')
kind('arsenaleGate', 4, 4, 48, 16, L,
     "the Arsenale's water gate at the head of its rio: a plain BRICK wall across the head of the rio with ONE round-arched water gate and a timber grille, a crenellated wall-walk along its top, the tiled roofs of the slips showing behind it; NO towers (D8: no source for any); the gate faces SOUTH (+i) down the rio. LIKELY: a walled state yard existed by the early 13th century; CONJECTURE: the wall's and the gate's form.",
     'towers of any kind (D8), the Porta Magna (c. 1460) and its lions, the great towers of 1574, the Arsenale Nuovo', 'CONJECTURE')
kind('arsenaleShed', 4, 4, 20, 16, L,
     "the roofs of the Arsenale's covered slips seen over its wall (up-left of the gate): long low tiled gables on timber posts, a hull's stern under one.",
     'the vast 16th-century tese', 'CONJECTURE')
kind('vHullOnStocks', 4, 2, 20, 16, L,
     "a ship's hull on the stocks in a squero (boatyard) on the Rio dell'Arsenale: keel on blocks, ribs half planked, a timber scaffold and props, a ladder; long axis along i (beside the rio).",
     'a modern squero shed, a gondola', 'LIKELY')

# ---------------------------------------------------------------------------------- the houses
# Two or three variants of every common footprint (separate kinds, as the city's h22a-f: the engine
# has no per-placement variants); the packer picks one by a hash of the place.
TALL = {(3, 3): 'ab', (4, 2): 'abc', (2, 4): 'abc', (3, 2): 'ab', (2, 3): 'ab', (2, 2): 'abc'}
TALL_TEXT = {
    'a': 'two storeys of brick with stone sills, a shop on the ground floor with timber shutters, an arched door, a roof of curved tiles (coppi)',
    'b': 'two storeys, the upper one with a timber gallery (a liago) on one face, an outside stair, a roof of curved tiles',
    'c': 'two storeys, a water door and a narrow arched loggia over it, a chimney pot of the plain early kind, a roof of curved tiles',
}
for (a_, b_), vs in TALL.items():
    for v in vs:
        if (a_, b_) == (3, 3):
            txt = ('a casa-fondaco (merchant house and store): a ground-floor portico of narrow stilted round arches, a loggia above, two storeys, a roof of curved tiles' if v == 'a'
                   else 'a courtyard house: two storeys round a small court with a wellhead, the court glimpsed over the front range, a roof of curved tiles')
        else:
            txt = TALL_TEXT[v]
        kind(f'vh{a_}x{b_}{v}', a_, b_, 2 * STOREY + (4 if (a_, b_) == (3, 3) else 0), ROOF + (4 if (a_, b_) == (3, 3) else 0), HSE,
             f'a Venetian house of about 1200, {a_} x {b_} tiles: {txt}.',
             'Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours',
             'LIKELY', family=f'vh{a_}x{b_}')
LOW = {(3, 3): ('a', ), (3, 2): ('a', 'b'), (2, 3): ('a', 'b'), (2, 2): ('a', 'b'), (2, 1): ('a', 'b'), (1, 2): ('a', 'b'), (1, 1): ('a', 'b')}
LOW_TEXT = {  # (wall, roof, text): the very low kinds are yard walls, sheds and boat-houses, never houses
    (3, 3, 'a'): (14, 8, 'a walled yard: a brick wall with a tiled coping round a yard, a lean-to shed in one corner, a woodpile'),
    (3, 2, 'a'): (14, 8, 'a timber shed with a tiled lean-to roof, a door and a stack of barrels'),
    (3, 2, 'b'): (12, 10, 'a boat-house: a low tiled roof on brick piers over a slip, a sandolo inside'),
    (2, 3, 'a'): (14, 8, 'a timber shed along a yard wall, a tiled lean-to roof'),
    (2, 3, 'b'): (12, 10, 'a boat-house open on its long side, a tiled roof on brick piers'),
    (2, 2, 'a'): (14, 8, 'a brick store with one door and a tiled roof'),
    (2, 2, 'b'): (14, 0, 'a yard wall round a cistern: brick wall with a coping, the wellhead seen over it'),
    (2, 1, 'a'): (14, 0, 'a yard wall with an arched gate, a brick coping, a vine over it'),
    (2, 1, 'b'): (14, 8, 'a lean-to shed against a wall: timber posts, a tiled roof'),
    (1, 2, 'a'): (14, 0, 'a yard wall with a small door, a brick coping'),
    (1, 2, 'b'): (14, 8, 'a lean-to shed: timber posts, a tiled roof, sacks'),
    (1, 1, 'a'): (14, 0, 'a brick pier of a yard wall with a coping and a mooring ring'),
    (1, 1, 'b'): (14, 8, 'a privy or a wood store: a tiny timber hut with a tiled roof'),
}
for (a_, b_), vs in LOW.items():
    for v in vs:
        wall, roof, txt = LOW_TEXT[(a_, b_, v)]
        kind(f'vl{a_}x{b_}{v}', a_, b_, wall, roof, HSE,
             f'LOW ({wall + roof} px above the ground: it stands in front of a street or a square on screen), {a_} x {b_} tiles: {txt}.',
             'anything taller than the frame; a house front; funnel chimneys', 'LIKELY', family=f'vl{a_}x{b_}')

# -------------------------------------------------------------------- ships and boats (on water)
# Drawn PLAIN for 3.x (summer 1202, the army on the Lido, nothing loaded): no horses aboard, no
# shields on the rails, no pennants. 4.1 (the departure, October 1202) gets the DRESSED variants.
PLAIN = 'PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.'
DRESSED = 'DRESSED for the departure (4.1, October 1202): shields hung along the rails, red-cross pennants at the mastheads, the door closed and caulked (horse transports), as Villehardouin and Clari describe the fleet leaving.'
SHIPS = {
    'vTransport': (4, 2, 24, 56, "a Venetian horse transport (uissier) of 1202: broad round hull, TWO decks, a DOOR low in the hull's broadside (its ramp raised against the hull), two masts with lateen yards lowered", 'three-masted carracks, square sails, cannon ports, any later ship', 'LIKELY'),
    'vGalley': (6, 1, 12, 44, 'a war galley of 1202: long, low, many oars raised in a row, one mast with a lateen yard lowered, a spur at the bow, a raised fighting castle aft', 'Renaissance galleasses, the Bucintoro, cannon', 'LIKELY'),
    'vRoundShip': (5, 2, 28, 64, "a great ship (nave), the bishops' kind: round hull, castles fore and aft, TWO masts with lateen yards lowered, two quarter rudders at the stern", 'square-rigged cogs, carracks, gun decks', 'LIKELY'),
}
for base, (a_, b_, wall, roof, txt, avoid, cert) in SHIPS.items():
    for axis, (aa, bb) in (('I', (a_, b_)), ('J', (b_, a_))):
        along = 'long axis along i (moored stern-to a pier)' if axis == 'I' else 'long axis along j (moored along a jetty)'
        kind(f'{base}{axis}', aa, bb, wall, roof, SHIP, f'{txt}; {along}. {PLAIN}', avoid, cert, water=True, family=base)
        kind(f'{base}{axis}Dressed', aa, bb, wall, roof, SHIP, f'{txt}; {along}. {DRESSED} (not placed in level 3: for 4.1)', avoid, cert, water=True, family=base)
kind('vDogeGalleyJ', 1, 6, 12, 48, SHIP,
     "the Doge's galley (Clari 13: all vermilion, a pavilion of vermilion samite spread over him): VERMILION hull and oars (raised), a vermilion pavilion at the stern, one mast with its yard lowered; long axis along j, moored along the jetty. The cross is on nothing yet (he takes it in 3.4).",
     'the Bucintoro (13th-14th c.), gold leaf everywhere', 'KNOWN', water=True)
kind('vBargeI', 3, 1, 8, 6, BOAT, 'a flat lagoon barge loaded with sacks of biscuit, casks of water and bread baskets, a pole and an oar; long axis along i.', 'a gondola, motor boats', 'LIKELY', water=True, family='vBarge')
kind('vBargeJ', 1, 3, 8, 6, BOAT, 'the barge of vBargeI with its long axis along j.', 'as vBargeI', 'LIKELY', water=True, family='vBarge')

# -------------------------------------------------------------------------------------- the Lido
kind('sanNicolo', 3, 5, 40, 20, L,
     "San Nicolo al Lido, the monastery church that held the relics of St Nicholas (since 1100), protector of the fleet: Romanesque BRICK, long axis along j, the FRONT on the WNW (+j, lit) toward the lagoon with a gabled portal and a round window, the long SSW flank (+i, shaded) with small round-arched windows and buttress strips, the apse to the sea side (not seen).",
     'the 16th-century church and cloister, the Baroque campanile (1626-29)', 'LIKELY')
kind('sanNicoloCampanile', 2, 2, 96, 24, L, 'the monastery campanile: a plain brick shaft, a round-arched belfry, a low pyramid roof.', 'the Baroque campanile', 'CONJECTURE')
kind('sanNicoloMonastery', 4, 4, 26, ROOF, L, 'the Benedictine monastery round a cloister: brick ranges with small windows and tiled roofs, seen from outside; a gate on the SSW (+i) face.', 'the 16th-century cloister', 'LIKELY')
kind('vPavilionA', 2, 2, 16, 28, CAMP, "a great lord's pavilion: a round tent with a striped canvas wall, a conical roof and a pennant (plain colours and a red cross; no invented heraldry).", 'modern marquees', 'CONJECTURE')
kind('vPavilionB', 2, 2, 16, 24, CAMP, "a second lord's pavilion: square, ridge-roofed, a scalloped valance, a pennant.", 'as vPavilionA', 'CONJECTURE')
kind('vCouncilAwning', 3, 2, 18, 8, CAMP, 'the council awning: a sailcloth awning on four poles over a trestle table, two benches, a chest; open on the SSW (+i) and WNW (+j) sides.', 'a tent closed on all sides', 'ADAPTATION')
kind('vMarketBooth', 3, 2, 18, 8, CAMP, 'the Venetian bread market by the boats\' jetty: a timber booth with an awning, sacks of grain, bread on boards, casks, a balance.', 'modern stalls', 'ADAPTATION')
kind('vLandingShed', 3, 2, 18, 8, CAMP, "a timber shed at the landing where the boats' biscuit is stacked: plank walls, a tiled roof, sacks at the door.", 'stone warehouses', 'CONJECTURE')
for c_ in ('Red', 'Blue', 'Green'):
    kind('vBanner' + c_, 1, 1, 56, 8, CAMP, f"a tall pole with a {c_.lower()} pennant bearing a cross, a battalion's mark in the camp (no invented coats of arms).", 'heraldry we cannot source', 'CONJECTURE', family='vBanner')

# ------------------------------------------------------------------ inside San Marco (3.3, 3.4)
# Seen as a doll's house: the north and east walls (up-screen) drawn whole from inside, the south and
# west walls (down-screen) cut to a stub so nothing hides the nave.
kind('smWallN', 2, 4, 100, ROOF, INT, "the north wall inside the Basilica, seen from the nave (its +i face): marble revetment to head height, above it a GOLD-ground mosaic band of standing saints, round arches toward the north aisle. Its +j face is the end of the wall piece (marble, plain).", 'Gothic tracery, Renaissance altars', 'LIKELY', family='smWall')
kind('smWallE', 4, 2, 100, ROOF, INT, 'the east wall beside the apse, seen from the nave (its +j face): marble revetment, gold mosaic above. Its +i face is the end of the wall piece.', 'as smWallN', 'LIKELY', family='smWall')
kind('smApse', 6, 3, 88, 16, INT, "the apse (its +j face toward the nave): a GOLD half-dome with Christ enthroned in mosaic over a marble wall; the altar under it is drawn by smCiborium, so the apse shows no Pala d'Oro.", 'the 1506 remake as it is now, later altars', 'LIKELY')
kind('smCutS', 2, 4, 14, 2, INT, "the south wall cut away (a doll's-house cut, ADAPTATION): a marble base course and the bases of the wall arcading, 16 px high, inside the footprint. The +i face (outside, shaded) plain brick and stone footing; the -i face cannot be seen; the top is the cut, drawn as the wall's section (brick core, marble skin both sides).", 'a full wall', 'ADAPTATION', family='smCut')
kind('smCutW', 4, 2, 14, 2, INT, "the west (narthex) wall cut away, as smCutS: the +j face (outside, lit) brick footing; the top drawn as the wall's section.", 'a full wall', 'ADAPTATION', family='smCut')
kind('smCutW3', 3, 2, 14, 2, INT, 'as smCutW, 3 tiles long (beside the west door).', 'a full wall', 'ADAPTATION', family='smCut')
kind('smPier', 1, 1, 64, 8, INT, 'one of the four great piers of the central dome, drawn slim (a clustered marble pier with an arch springing from it and a hanging lamp) so it hides little of the crowd.', 'a single round column', 'LIKELY')
kind('smPierCut', 1, 1, 14, 2, INT, "one of the two SOUTH piers of the crossing, cut away at the base like the south wall (a doll's-house cut, ADAPTATION): the clustered pier's base, inside the footprint, the top drawn as its section, so it hides nobody in the nave.", 'a whole pier', 'ADAPTATION', family='smCut')
kind('smAmbo', 2, 2, 32, 8, INT, 'the raised ambo (a pulpit on small columns with a short stair) on the south side before the chancel, from which the Doge spoke to the people (Villehardouin p. 17 names no place; the form and the side are CONJECTURE).', 'the 14th-century double pulpits as they are now', 'CONJECTURE')
kind('smScreen', 4, 1, 16, 0, INT, 'a low marble chancel screen: carved slabs between small columns.', 'the 1394 iconostasis with its statues', 'LIKELY')
kind('smCiborium', 2, 2, 48, 16, INT, "the ciborium over the high altar: a canopy on four columns; on the altar under it the PALA D'ORO (the 1105 enamel altarpiece, the only place it is drawn), a low golden panel.", 'the Baroque altars, the Pala as enlarged in 1209 and 1345', 'LIKELY')


def check_names():
    """No key of ours is a key of the city's kinds (CITY_KINDS in godot/data/buildings.json), case aside."""
    shared = os.path.join(HERE, '..', 'shared')
    if shared not in sys.path:
        sys.path.insert(0, shared)   # python3 -I ignores PYTHONPATH
    import godot_data
    data = godot_data.read('buildings')
    if data is None or not isinstance(data[1].get('CITY_KINDS'), dict):
        raise SystemExit(f"{godot_data.path_of('buildings')}: no CITY_KINDS")
    theirs = {k.lower() for k in data[1]['CITY_KINDS']}
    return [k for k in CAT if k.lower() in theirs]
