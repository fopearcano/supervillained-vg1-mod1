"""
The big Constantinople (the `city` stage, 96 x 72): rows, buildings, spots and the floor paint.
Development only, deterministic (DECISIONS.md, "The big Constantinople"; docs/CITY.md):
  python3 -I scripts/city/plan.py OUT_DIR  ->  OUT_DIR/city.json, rows.txt (a numbered view of the
  rows), paint.txt (the floor materials, for scripts/city/floor.mjs) and report.txt (the report it
  prints, also kept in city.json's "report").

Grid: i = column = gx, j = row = gy; sx = (i - j) * 16, sy = (i + j) * 8: row 0 / column 0 are the
top of the screen. Compass (as the old map and the plan): north = +j (the Golden Horn, bottom-left
of the screen), south = -j (the Marmara, top-right), east = -i (the Bosphorus, top-left), west = +i
(the land walls, bottom-right). A building shows its +i (west) and +j (north) faces.

Paint letters (floor materials): c cobble, f flagstone, m marble, s sand, e earth, b brick,
g meadow, q quay, p planks, r rug, o mosaic, v gravel, h hatch (the herringbone of the Mese and
the processional way).
"""
import json
import os
import random
import sys
from collections import deque

W, H = 96, 72
rng = random.Random(1204)

g = [['%'] * W for _ in range(H)]        # the map's legend characters
paint = [[None] * W for _ in range(H)]   # floor material per tile (walkable ground only)
taken = {}                               # (i, j) -> index of the building on it
buildings = []                           # {kind, i, j}
plain = set()                            # '%' tiles left as walls on purpose (no building)
spots = {}                               # named points for the scripts

FOOT = {
    'hagiaSophia': (6, 6), 'hagiaEirene': (4, 3), 'boukoleon': (7, 3), 'palaceHall': (4, 3), 'octagon': (3, 3),
    'pharos': (2, 2), 'chalke': (3, 2), 'justinianColumn': (2, 2), 'milion': (2, 2), 'senate': (4, 2),
    'porphyryColumn': (2, 2), 'carvedColumn': (2, 2), 'basilica': (5, 2), 'quadrigaGate': (3, 2),
    'standSeats': (2, 4), 'standArcade': (2, 4), 'standEnd': (4, 2), 'kathisma': (2, 3), 'obelisk': (1, 1),
    'walledObelisk': (1, 1), 'serpentColumn': (1, 1), 'hercules': (2, 2), 'pedestal': (2, 2), 'tower': (2, 2),
    'curtainI': (2, 1), 'curtainJ': (1, 2), 'mosque': (3, 2), 'niketasHouse': (3, 2), 'aqueduct': (3, 1),
    'church': (2, 2), 'church2': (2, 2), 'church3': (3, 3),
}
# The houses by footprint class (the catalogue, godot/data/buildings.json): the packer (fill_blocks) balances the
# kinds within each class. The low pieces (sheds, walls, a well, a woodpile, a dovecote, a bread oven,
# a vegetable plot, a vine pergola, the yards) are their own classes: they stand in the backs.
CLASSES = {
    'h11': ['h11a', 'h11b', 'h11c', 'h11d', 'h11e', 'h11f', 'h11g', 'h11h'],
    'h21': ['h21a', 'h21b', 'h21c', 'h21d', 'h21e', 'h21f', 'h21g'],
    'h12': ['h12a', 'h12b', 'h12c', 'h12d', 'h12e', 'h12f', 'h12g'],
    'h22': ['h22a', 'h22b', 'h22c', 'h22d', 'h22e', 'h22f'],
    'h31': ['h31a', 'h31b', 'h31c', 'h31d'],
    'h13': ['h13a', 'h13b', 'h13c', 'h13d'],
    'h32': ['h32a', 'h32b', 'h32c', 'h32d', 'h32e'],
    'h23': ['h23a', 'h23b', 'h23c', 'h23d', 'h23e'],
    'low11': ['low11a', 'low11b', 'low11c', 'low11d', 'low11e', 'low11f', 'low11g'],
    'low21': ['low21', 'low21b'],
    'low12': ['low12', 'low12b'],
    'yard22': ['yard22', 'yard22b'],
}
CLASS_OF = {k: c for c, ks in CLASSES.items() for k in ks}
SHAPE = {'h11': (1, 1), 'h21': (2, 1), 'h12': (1, 2), 'h22': (2, 2), 'h31': (3, 1), 'h13': (1, 3), 'h32': (3, 2), 'h23': (2, 3),
         'low11': (1, 1), 'low21': (2, 1), 'low12': (1, 2), 'yard22': (2, 2)}
HOUSES = {k: SHAPE[c] for k, c in CLASS_OF.items()}
HOUSES.update({'warehouse': (3, 2), 'warehouseJ': (2, 3)})
FOOT.update(HOUSES)
LOW = {k for c in ('low11', 'low21', 'low12', 'yard22') for k in CLASSES[c]}
# How tall each house stands above its footprint (px): the catalogue's height (CITY_KINDS in
# godot/data/buildings.json, the game's building catalogue since phase 16 of the Godot port), which the game
# draws its labelled block to and a delivered drawing is expected to match (its frame h - 8 (a + b)). Read
# from the catalogue, so the plan cannot drift from what the game draws; it also checks every kind's
# footprint there against FOOT.
# TALL: only on the main streets and squares; LOW_HOUSE: what may stand with a street behind it (its back
# to the street, it hides the street).
REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(REPO, 'scripts', 'shared'))   # python3 -I ignores PYTHONPATH
import godot_data  # noqa: E402
CATALOGUE = str(godot_data.path_of('buildings', REPO))


def catalogue():
    """CITY_KINDS in godot/data/buildings.json: kind -> (a, b, height, landmark)."""
    data = godot_data.read('buildings', REPO)
    if data is None:
        sys.exit(f'{CATALOGUE}: no such file')
    kinds = data[1].get('CITY_KINDS')
    if not isinstance(kinds, dict):
        sys.exit(f'{CATALOGUE}: no CITY_KINDS')
    out = {}
    for k, d in kinds.items():
        if not all(isinstance(d.get(f), int) and not isinstance(d.get(f), bool) for f in ('a', 'b', 'height')):
            sys.exit(f'{CATALOGUE}: cannot read the kind {k!r}: {d!r}')
        out[k] = (d['a'], d['b'], d['height'], d.get('landmark') is True)
    return out


CATALOGUED = catalogue()
for k, (a, b) in FOOT.items():
    if k not in CATALOGUED or CATALOGUED[k][:2] != (a, b):
        sys.exit(f'{k}: footprint {(a, b)} here, {CATALOGUED.get(k, ("none",))[:2]} in {CATALOGUE}')
    if CATALOGUED[k][3] != (k not in HOUSES):
        sys.exit(f'{k}: a landmark here and a house in {CATALOGUE}, or the other way round')
if set(CATALOGUED) != set(FOOT):
    sys.exit(f'kinds in {CATALOGUE} the plan does not know: {sorted(set(CATALOGUED) - set(FOOT))}')
HEIGHT = {k: CATALOGUED[k][2] for k in HOUSES}
TALL, LOW_HOUSE = 80, 50
# Shops: an awning over a stall (on the face named: +j lit, +i shade), the arcaded stoas and the
# houses with an arcade or goods on the ground floor. They go along the Mese, the Embolos and the bread
# market.
AWNING = {'h11d': '+j', 'h21c': '+j', 'h31b': '+j', 'h12c': '+i', 'h13b': '+i'}
STOA = {'h31d': '+j', 'h13d': '+i'}
ARCADED = {'h21f', 'h22c', 'h31a', 'h31c', 'h13a', 'h13c', 'h32a'}
# Each landmark's eaves (px): no house taller stands within 3 tiles of it where the packer can help it.
EAVES = {
    'hagiaSophia': 70, 'hagiaEirene': 70, 'boukoleon': 80, 'palaceHall': 40, 'octagon': 70, 'pharos': 90, 'chalke': 62,
    'justinianColumn': 60, 'milion': 60, 'senate': 59, 'porphyryColumn': 60, 'carvedColumn': 60, 'basilica': 62,
    'quadrigaGate': 70, 'standSeats': 70, 'standArcade': 70, 'standEnd': 70, 'kathisma': 70, 'obelisk': 60,
    'walledObelisk': 60, 'serpentColumn': 50, 'hercules': 60, 'pedestal': 34, 'tower': 99, 'curtainI': 99, 'curtainJ': 99,
    'mosque': 60, 'niketasHouse': 79, 'aqueduct': 95, 'church': 50, 'church2': 50, 'church3': 59,
}
WALK = set(':-.^,_*+0123456789SCFUMXYTVLAQ')


def inside(i, j):
    return 0 <= i < W and 0 <= j < H


def rect(i0, j0, i1, j1, ch, mat=None):
    for j in range(max(0, j0), min(H - 1, j1) + 1):
        for i in range(max(0, i0), min(W - 1, i1) + 1):
            g[j][i] = ch
            if mat is not None:
                paint[j][i] = mat


def mat(i0, j0, i1, j1, m):
    for j in range(max(0, j0), min(H - 1, j1) + 1):
        for i in range(max(0, i0), min(W - 1, i1) + 1):
            paint[j][i] = m


def put(i, j, ch):
    g[j][i] = ch


def bld(kind, i, j):
    a, b = FOOT[kind]
    for jj in range(j, j + b):
        for ii in range(i, i + a):
            assert inside(ii, jj), (kind, i, j)
            assert (ii, jj) not in taken, (kind, i, j, 'overlaps', buildings[taken[(ii, jj)]])
            g[jj][ii] = '%'
    n = len(buildings)
    for jj in range(j, j + b):
        for ii in range(i, i + a):
            taken[(ii, jj)] = n
    buildings.append({'kind': kind, 'i': i, 'j': j})


def walkable(i, j):
    return inside(i, j) and g[j][i] in WALK


# ================================================================ water and the walls
rect(0, 0, W - 1, 2, '~')                 # the Sea of Marmara (south, the top of the screen)
rect(0, 0, 0, H - 1, '~')                 # the Bosphorus (east)
rect(0, 65, W - 1, H - 1, '~')            # the Golden Horn (north)
rect(1, 3, W - 1, 3, '%')                 # the Marmara sea wall
rect(1, 3, 2, 64, '%')                    # the Acropolis sea wall
rect(W - 1, 3, W - 1, 64, '%')            # the stage's west edge (the city goes on)
rect(1, 59, W - 2, 60, '%')               # the Golden Horn sea wall, two deep
rect(1, 59, 11, 64, '%')                  # the Acropolis point, walled to the water

# ================================================================ the Golden Horn quay (outside the wall)
rect(12, 61, W - 2, 64, ':', 'q')
for i0, i1 in ((21, 23), (37, 39), (66, 68), (78, 80), (89, 91)):   # piers (the scalae)
    rect(i0, 65, i1, 68, '^', 'p')
for (i, j) in ((19, 66), (25, 67), (35, 66), (41, 67), (64, 67), (70, 66), (76, 66), (82, 67), (87, 67), (93, 66)):
    put(i, j, 'G')
# Gates through the Horn wall (3 wide), at the streets inside.
GATES = (15, 25, 33, 46, 56, 66, 81)
for i0 in GATES:
    rect(i0, 59, i0 + 2, 60, ':', 'f')
# The wall itself: towers beside every gate and between, curtain walls on the outer row.
def horn_wall():
    towers = set()
    for i0 in GATES:
        for t in (i0 - 2, i0 + 3):
            if 12 <= t <= W - 4:
                towers.add(t)
    for t in range(14, W - 3, 9):
        if all(abs(t - x) >= 3 for x in towers) and all(not (x - 2 <= t <= x + 2) for x in GATES):
            towers.add(t)
    for t in sorted(towers):
        if all((ii, jj) not in taken and g[jj][ii] == '%' for ii in (t, t + 1) for jj in (59, 60)):
            bld('tower', t, 59)
    i = 3
    while i < W - 2:
        if all((ii, 60) not in taken and g[60][ii] == '%' for ii in (i, i + 1)):
            bld('curtainI', i, 60)
            i += 2
        else:
            i += 1
horn_wall_later = horn_wall

# ================================================================ the Great Palace (south-east, up the screen)
rect(8, 7, 23, 11, ':', 'm')              # the forecourt of the Boukoleon (marble)
bld('boukoleon', 9, 4)                    # the palace of the Lion's Mouth on the sea wall
rect(16, 4, 20, 6, '%')
bld('h32c', 16, 4); bld('h21f', 19, 4)    # its wings (under its eaves)
rect(21, 3, 25, 6, '~')                   # the Boukoleon's harbour, open to the sea
rect(21, 7, 25, 8, '^', 'q')              # its quay
put(23, 4, 'G')                           # the Doge's galley (7.5)
bld('pharos', 4, 5)                       # the lighthouse on the point
bld('church2', 6, 7)                      # the Virgin of the Pharos
# 7.5's chests, apart: in the west garden, out in front of the Chalke, and the last by the harbour. (The garden's south
# end is behind the gate house and the ranges: a chest there could not be seen.)
spots['chests'] = [[10.5, 15.5], [10.5, 29.5], [19.5, 9.5]]
# The halls on their terraces, west of a garden (their arcades face the garden, +i).
bld('palaceHall', 3, 12)
bld('octagon', 4, 16)
bld('palaceHall', 3, 20)
rect(7, 12, 12, 24, '.', 'g')             # the palace garden
rect(13, 12, 17, 27, ':', 'm')            # the processional way, down to the sea
rect(18, 12, 23, 24, '.', 'g')            # cypress gardens between the way and the Hippodrome
rect(24, 7, 29, 27, '%')                  # the palace's west range, against the Hippodrome
bld('palaceHall', 24, 12)
bld('h32b', 24, 16); bld('h22a', 27, 16); bld('h23c', 24, 19); bld('h23d', 26, 19)
rect(3, 25, 12, 27, '%')

# ================================================================ the Augustaion and the Great Church
rect(11, 30, 27, 43, ':', 'm')            # the square before the Great Church (marble)
rect(18, 28, 27, 29, ':', 'm')            # ...and up to the palace gate
rect(14, 27, 16, 29, ':', 'm')            # the way into the palace, beside the Chalke
bld('chalke', 18, 25)                     # the bronze gate of the palace, onto the square
bld('senate', 3, 26)                      # the Senate (the Magnaura), behind the church
rect(3, 28, 10, 31, '%')
bld('hagiaSophia', 4, 32)                 # the Great Church: its west front (+i) on the square
bld('justinianColumn', 21, 33)            # the bronze horseman (Clari's "Heraclius")
bld('milion', 28, 39)                     # where the Mese begins
rect(3, 38, 10, 43, ':', 'f')             # the terrace along the church's north side

# ================================================================ the Acropolis garden, Hagia Eirene
rect(3, 44, 22, 58, '.', 'g')
bld('hagiaEirene', 4, 46)
rect(14, 56, 22, 58, ':', 'c')            # the gate lane out to the quay

# ================================================================ the Hippodrome (its axis along j)
rect(30, 4, 44, 32, '%')
rect(33, 7, 41, 30, '-', 's')             # the arena
rect(33, 31, 35, 32, '-', 's'); rect(39, 31, 41, 32, '-', 's')   # the two ways in, beside the horses
for i0 in (31, 35, 39):
    bld('standEnd', i0, 5)                # the curved end (sphendone), toward the sea
for j0 in (7, 11):
    bld('standSeats', 31, j0)
bld('kathisma', 31, 15)                   # the emperor's box, on the palace side
for j0 in (18, 22, 26):
    bld('standSeats', 31, j0)
rect(31, 30, 32, 32, '%')
for j0 in (7, 11, 15, 19, 23, 27):
    bld('standArcade', 42, j0)
rect(42, 31, 43, 32, '%')
bld('quadrigaGate', 36, 31)               # the four bronze horses over the carceres
rect(37, 11, 37, 24, '%')                 # the spina
bld('walledObelisk', 37, 11)
bld('serpentColumn', 37, 17)
bld('obelisk', 37, 22)
bld('hercules', 36, 26)                   # the bronze Hercules, seated, at the spina's end
for i in (31, 32, 42, 43):
    plain.add((i, 31)); plain.add((i, 32))
plain.update((37, j) for j in range(11, 25))

# ================================================================ the Mese and its fora
rect(30, 33, 44, 36, ':', 'f')            # before the carceres
rect(30, 37, W - 2, 43, ':', 'f')         # the Mese: roadway j38-42, porticoes j37 and j43
# The Forum of Constantine: an oval of marble, a ring of columns, the porphyry column.
OVAL = {(i, j) for j in range(H) for i in range(W)
        if ((i + 0.5 - 56.5) / 8.5) ** 2 + ((j + 0.5 - 40.5) / 7.2) ** 2 <= 1}
for (i, j) in OVAL:
    g[j][i] = ':'
    paint[j][i] = 'm'
bld('porphyryColumn', 55, 39)
bld('senate', 53, 30)                     # the forum's Senate (ADAPTATION: on its south rim)
# The Forum of Theodosius (the Tauri): the carved column, the basilica.
THEODOSIUS = (76, 33, 91, 45)
rect(*THEODOSIUS, ':', 'm')
bld('basilica', 80, 31)
bld('carvedColumn', 82, 37)

# ================================================================ south of the Mese: the Marmara quarter
rect(45, 4, 48, 36, ':', 'c')             # the street along the Hippodrome
rect(45, 4, W - 2, 6, ':', 'c')           # the Marmara quay street
rect(50, 3, 58, 4, '~'); rect(51, 0, 57, 2, '~')   # the harbour of Sophia
rect(49, 5, 59, 6, '^', 'q')
put(53, 4, 'G'); put(56, 3, 'G')
rect(66, 7, 69, 36, ':', 'c')             # a street from the Mese to the sea
rect(92, 7, 94, 36, ':', 'c')
rect(49, 19, W - 2, 22, ':', 'c')         # lane B (east-west)
rect(59, 7, 61, 18, ':', 'e')             # an alley to the harbour
rect(73, 23, 76, 32, ':', 'e')            # an alley from lane B to the Mese's fore
rect(62, 24, 65, 28, ':', 'f')            # a fountain court off the street
bld('church3', 70, 15)                    # the Myrelaion, on lane B
bld('church', 85, 16)
bld('church2', 50, 15)

# ================================================================ north of the Mese: Sphorakion, Embolos, the Italians
rect(14, 56, W - 2, 58, ':', 'e')         # the wall street, inside the Horn wall
for i0, i1, m in ((24, 26, 'c'), (31, 34, 'c'), (45, 48, 'c'), (54, 57, 'c'), (81, 83, 'c')):
    rect(i0, 44, i1, 58, ':', m)
rect(65, 44, 69, 58, ':', 'f')            # the Makros Embolos: a colonnaded market street to Perama
rect(49, 49, 64, 51, ':', 'c')            # lane A: the Sphorakion to the Embolos
rect(70, 49, 94, 51, ':', 'c')            # the Venetian lane
rect(27, 49, 30, 51, ':', 'c')            # a lane in the Genoese quarter
rect(35, 52, 44, 55, '%')
# Niketas's friend's house: the courtyard and its gate on the Sphorakion street.
rect(40, 47, 43, 50, ':', 'f')            # the courtyard
bld('niketasHouse', 40, 45)               # the house, its door on the courtyard
bld('low12', 44, 47)                      # the low courtyard wall, the gate between
bld('low11a', 44, 50)
bld('low21', 40, 51); bld('low21b', 42, 51); bld('low11b', 44, 51)
put(44, 49, '9')
bld('church', 49, 45)                     # St Theodore of the Sphorakion
# The Aqueduct of Valens over the Venetian quarter (west).
for i0 in range(71, 93, 3):
    if all(g[47][ii] == '%' and (ii, 47) not in taken for ii in range(i0, i0 + 3)):
        bld('aqueduct', i0, 47)
# Perama: the mosque outside the walls, on the shore (the August fire started there).
rect(58, 61, 62, 62, '%')
bld('mosque', 58, 61)
rect(61, 61, 62, 62, ':', 'q')
# Warehouses against the wall, outside (the scalae's stores).
for (i0, k) in ((29, 'warehouse'), (42, 'warehouse'), (73, 'warehouse'), (84, 'warehouse')):
    rect(i0, 61, i0 + 2, 62, '%')
    bld(k, i0, 61)
horn_wall()

# ================================================================ markers
MARK = {
    'S': (67, 63),   # the Perama landing, outside the gate (7.4, 7.8)
    '0': (12, 36),   # before the Great Church's west front (7.8)
    '1': (37, 29),   # before the Hercules, in the Hippodrome (7.4; 7.9 the empty pedestal)
    '2': (58, 43),   # in the Forum of Constantine, by the porphyry column (7.5 checkpoint)
    '3': (73, 40),   # the bread market on the Mese (7.5: the woman, in the smoke)
    '4': (12, 47),   # the Acropolis garden, under the domes (7.1)
    '5': (84, 40),   # before the carved column, the Forum of Theodosius (7.4, 7.9)
    '6': (67, 52),   # the Embolos, where the fire from Perama has got to (7.5)
    '7': (39, 19),   # in the Hippodrome's arena, by the spina (7.8)
    '8': (13, 8),    # the forecourt of the Lion's Mouth (7.4; 7.5 start)
}
for k, (i, j) in MARK.items():
    assert g[j][i] in ':-.', (k, i, j, g[j][i])
    put(i, j, k)

# ================================================================ forecourts before the landmarks' faces
# Before each landmark's door or show face (its +i face, right, or its +j face, left: the faces its
# drawing shows) open ground 2-3 tiles deep, joined to a street or a square, a tile wider than the face
# either side where the block allows, and no lane or pocket under 3 tiles wide (the report's `narrow`).
# The houses fill what is left (fill_blocks: none taller than the landmark's eaves within 3 tiles of it
# where it can help it); ground() paints them (`forecourts`).
FORECOURTS = [
    # (landmark, its back corner, the face, the tiles opened (i0, j0, i1, j1), their floor)
    ('hagiaSophia', (4, 32), '+i: the narthex, onto the Augustaion', [(10, 31, 10, 37)], 'f'),
    ('senate', (3, 26), '+j: the portico, its court out to the Augustaion and the palace way', [(3, 28, 10, 30), (11, 28, 13, 29)], 'm'),
    ('chalke', (18, 25), '+j: the bronze doors, onto the square', [(18, 27, 21, 27)], 'f'),
    ('milion', (28, 39), '+j: the arch, between the Augustaion and the Mese', [(28, 41, 29, 43)], 'm'),
    ('senate', (53, 30), '+j: the portico, onto the Forum of Constantine', [(53, 32, 57, 33)], 'm'),
    ('church2', (6, 7), "+j: the Virgin of the Pharos, onto the Boukoleon's forecourt", [(5, 9, 7, 11)], 'm'),
    ('church2', (50, 15), '+j: onto lane B and the street along the Hippodrome', [(49, 17, 52, 18)], 'f'),
    ('church3', (70, 15), '+j: the Myrelaion, onto lane B', [(70, 18, 73, 18)], 'f'),
    ('church', (85, 16), '+j: onto lane B', [(84, 18, 87, 18)], 'f'),
    # St Theodore at the 7.8 crossroads: its +j face is the house front Jack drags the girl to (the
    # tableau stays as staged), so its +i face opens onto the forum's north rim instead.
    ('church', (49, 45), '+i: onto the Forum of Constantine', [(51, 46, 51, 46)], 'f'),
    ('aqueduct', (71, 47), '+j: the arcade, onto the Venetian lane', [(70, 48, 80, 48), (84, 48, 94, 48)], 'f'),
    ('standArcade', (42, 7), "+i: the Hippodrome's outer arcade, onto its street", [(44, 6, 44, 32)], 'f'),
]
forecourt_tiles = {}                     # (i, j) -> floor
for (kind, (bi, bj), face, rects, m) in FORECOURTS:
    assert taken.get((bi, bj)) is not None and buildings[taken[(bi, bj)]]['kind'] == kind, (kind, bi, bj)
    for (i0, j0, i1, j1) in rects:
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                assert (i, j) not in taken and (g[j][i] == '%' or walkable(i, j)), (kind, face, i, j, g[j][i])
                if g[j][i] == '%':
                    g[j][i] = ':'
                forecourt_tiles[(i, j)] = m

# ================================================================ the houses kept where the scenes stand
# Round the places the scenes and the tests use, the houses keep the footprints they had when those were
# staged: the Doge's places by the Boukoleon harbour (the palace's west range) and on the Marmara quay
# street (tests/clearNear.test.ts: what is drawn in front of him), the 7.8 tableau at the Sphorakion
# crossroads, Niketas's courtyard and gate and the followers' trails to them (ch7.ts,
# tests/cityPlan.test.ts, tests/followTrail.test.ts, tests/wanderActor.test.ts). Their kinds are chosen
# by hand so that each class stays balanced with the packer's houses (the report's houseClasses), no two
# of a kind touch, and beside a landmark a kind under its eaves where the class has one (the palace
# halls' 40 px leave none; beside St Theodore, 50 px, the house Jack drags the girl to (49, 47) is the
# low 3 x 2, h32e). The houses a test measures keep the kind they were staged with: the house over the
# Marmara street's edge (63, 7), the lane's tall house (51, 52) and the yard (49, 52) by 7.9's street
# (the lane's house hides Aleaume's first place). 7.9's lamp lies at the mouth of Niketas's gate and
# Aleaume stands up the street from it, where no building in front of them reaches (the spots below);
# the house at (49, 54) stays a low one, h32e, as it was staged for the lamp's first place. Change one
# and run the clearNear test (the Doge's places by the harbour, Aleaume and the lamp stay in sight) and
# the cityPlan test: since phase 16 of the Godot port their Godot ports, on the data write.py writes
# (npm test -- clear_near, -- city_plan; tests/*.test.ts check the frozen TS game's stages).
KEPT = [
    # the palace's west range, by the Boukoleon harbour
    ('h23a', 26, 4), ('h32b', 28, 4), ('h32e', 28, 6), ('low21', 24, 7), ('h11g', 26, 7), ('low11a', 27, 7), ('low12', 24, 8),
    ('h32a', 25, 8), ('h23b', 28, 8), ('h12e', 30, 8), ('low11c', 24, 10), ('h32d', 25, 10), ('h12b', 30, 10), ('low11b', 24, 11),
    ('h23e', 28, 11), ('low12', 30, 12),
    # the Marmara quay street by the harbour of Sophia
    ('h23c', 57, 7), ('low12', 62, 7), ('h32b', 63, 7), ('low21', 62, 9), ('h21d', 64, 9), ('h32d', 55, 10), ('h12d', 58, 10),
    ('low11a', 62, 10), ('h32c', 63, 10), ('low11c', 62, 11),
    # the Sphorakion: Niketas's block, the crossroads of the oath, the street up from the wall
    ('h23e', 43, 44), ('h32c', 36, 45), ('low11b', 39, 45), ('low11c', 39, 46), ('h31c', 37, 47), ('h32e', 49, 47), ('h22e', 52, 47),
    ('h31a', 36, 48), ('h11g', 39, 48), ('h32b', 37, 49), ('h32d', 36, 51), ('low11a', 39, 51), ('h23b', 39, 52), ('h32a', 41, 52),
    ('h13a', 44, 52), ('yard22', 49, 52), ('h32b', 51, 52), ('h23a', 37, 53), ('low11c', 41, 54), ('h22b', 42, 54), ('h32e', 49, 54),
    ('h22b', 52, 54), ('h31b', 39, 55), ('h11d', 44, 55),
]
for (k, i, j) in KEPT:
    bld(k, i, j)
# The Venetians' stores, their doors on the wall street (the only 2 x 3 warehouses: the quay's are 3 x 2).
bld('warehouseJ', 77, 53)
bld('warehouseJ', 90, 53)
FIXED = len(buildings)                   # everything before this is placed by hand

# ================================================================ fill the blocks with houses
# What a facade looks onto. The main streets and squares take the tall houses and the big ones; the
# market streets (the Mese with the bread market, the Embolos) the shops; a street behind a house (on
# its -i or -j side, where the drawing shows no face) wants it low, or it hides the street.
MAIN_RECTS = [
    (30, 37, W - 2, 43),                                    # the Mese
    (11, 28, 27, 43), (3, 28, 13, 30), (10, 31, 10, 37), (28, 41, 29, 43),   # the Augustaion, the Senate's court, the narthex, the Milion
    (30, 33, 44, 36),                                       # before the carceres
    (8, 7, 23, 11), (13, 12, 17, 27),                       # the Boukoleon's forecourt, the processional way
    (65, 44, 69, 58),                                       # the Makros Embolos
    (44, 4, 48, 36),                                        # the street along the Hippodrome
    THEODOSIUS,
    (49, 19, W - 2, 22), (70, 48, W - 2, 51),               # lane B, the Venetian lane under the aqueduct
    (45, 56, W - 2, 58),                                    # the wall street through the Italians' quarters
]
SHOP_RECTS = [(30, 37, W - 2, 43), (65, 44, 69, 58), THEODOSIUS]   # the Mese (the bread market on it), the Embolos, the Tauros
BREAD = (66, 30, 78, 46)                                    # round the bread market (its oven)
WALL_STREET = (14, 52, W - 2, 58)                           # the wall street and the gates (a cart shed)
CHURCHES = {'hagiaSophia', 'hagiaEirene', 'church', 'church2', 'church3'}


def in_rect(p, r):
    return r[0] <= p[0] <= r[2] and r[1] <= p[1] <= r[3]


def is_main(p):
    return walkable(*p) and (p in OVAL or any(in_rect(p, r) for r in MAIN_RECTS))


def is_shop(p):
    return walkable(*p) and any(in_rect(p, r) for r in SHOP_RECTS)


def landmarks_near(i0, j0, a, b, reach):
    """The landmarks with a tile within `reach` (Chebyshev) of the footprint."""
    out = set()
    for jj in range(j0 - reach, j0 + b + reach):
        for ii in range(i0 - reach, i0 + a + reach):
            n = taken.get((ii, jj))
            if n is not None and buildings[n]['kind'] not in HOUSES:
                out.add(buildings[n]['kind'])
    return out


def describe(i0, j0, a, b):
    """A footprint's place: the streets before its two faces and behind it, what they are, the landmarks near it."""
    lit = [(ii, j0 + b) for ii in range(i0, i0 + a) if walkable(ii, j0 + b)]
    shade = [(i0 + a, jj) for jj in range(j0, j0 + b) if walkable(i0 + a, jj)]
    back = [(ii, j0 - 1) for ii in range(i0, i0 + a) if walkable(ii, j0 - 1)] + \
           [(i0 - 1, jj) for jj in range(j0, j0 + b) if walkable(i0 - 1, jj)]
    near = landmarks_near(i0, j0, a, b, 3)
    behind = any(walkable(ii, jj) for jj in range(j0 - 2, j0 + b) for ii in range(i0 - 2, i0 + a) if ii < i0 or jj < j0)
    return {
        'lit': len(lit), 'shade': len(shade), 'back': len(back), 'behind': behind,
        'main': any(is_main(p) for p in lit + shade),
        'shop': {f for f, ps in (('+j', lit), ('+i', shade)) if any(is_shop(p) for p in ps)},
        'eaves': min((EAVES[k] for k in near), default=None),
        'church': bool(landmarks_near(i0, j0, a, b, 3) & CHURCHES),
        'bread': in_rect((i0, j0), BREAD),
        'wall': in_rect((i0, j0 + b - 1), WALL_STREET),
    }


# The footprints a place takes, by class (relative weights): small and middling on every street front,
# the big ones only on the main streets and squares, the low pieces where a street is behind them,
# houses and yards inside the blocks. TARGET: about how many of each class the packer places (the
# kept houses aside): a class short of it is drawn more often, one past it seldom.
W_MAIN = {'h11': .4, 'h21': .9, 'h12': .9, 'h22': 1.1, 'h31': .6, 'h13': .6, 'h32': 2.2, 'h23': 3.2}
W_FRONT = {'h11': .7, 'h21': 1.15, 'h12': 1.15, 'h22': 1.1, 'h31': .35, 'h13': .35, 'low21': .05, 'low12': .05, 'yard22': .08}
W_BACK = {'h11': .5, 'h21': .6, 'h12': .6, 'h22': .3, 'low11': .9, 'low21': .9, 'low12': .9, 'yard22': .7}
W_INNER = {'h11': .25, 'h21': .7, 'h12': .7, 'h22': 1.6, 'h31': .12, 'h13': .12, 'low11': .25, 'low21': .3, 'low12': .3, 'yard22': .9}
TARGET = {'h11': 45, 'h21': 70, 'h12': 65, 'h22': 105, 'h31': 14, 'h13': 12, 'h32': 10, 'h23': 8,
          'low11': 30, 'low21': 25, 'low12': 22, 'yard22': 40}


def kinds_for(c, d):
    """The kinds of a class a footprint may take: within 3 tiles of a landmark, only those under its
    eaves (the low pieces always)."""
    if d['eaves'] is None or CLASSES[c][0] in LOW:
        return CLASSES[c]
    return [k for k in CLASSES[c] if HEIGHT[k] <= d['eaves']]


def shape_weight(c, d, a, b):
    # Beside a landmark, a class as likely as it has kinds under the landmark's eaves (none: never).
    under = len(kinds_for(c, d)) / len(CLASSES[c])
    if not under:
        return 0
    return under * place_weight(c, d, a, b)


def place_weight(c, d, a, b):
    if d['lit'] or d['shade']:
        w = (W_MAIN if d['main'] else W_FRONT).get(c, 0)
        # A facade along its street: a footprint long across the street shows only its end.
        if d['lit'] and not d['shade'] and b > a:
            w *= .35
        elif d['shade'] and not d['lit'] and a > b:
            w *= .35
        cover = d['lit'] / a if d['lit'] and not d['shade'] else d['shade'] / b if d['shade'] and not d['lit'] else 1
        w *= .4 + .6 * cover
        # A row of shops along the market streets, its long side on the street.
        if c in ('h31', 'h13') and d['shop'] and ((c == 'h31') == ('+j' in d['shop'])):
            w *= 3.5
        elif c in ('h32', 'h23', 'h22') and d['shop']:
            w *= .5                             # the market's fronts in stalls, not in tall houses
        return w
    return (W_BACK if d['back'] else W_INNER).get(c, 0)


def adjacent(n, m):
    """Two footprints touch, side or corner."""
    p, q = buildings[n], buildings[m]
    (a, b), (c, d) = FOOT[p['kind']], FOOT[q['kind']]
    return p['i'] - 1 <= q['i'] + c - 1 and q['i'] <= p['i'] + a and p['j'] - 1 <= q['j'] + d - 1 and q['j'] <= p['j'] + b


def gap(n, m):
    """The Chebyshev distance between two footprints' tiles (1: they touch)."""
    p, q = buildings[n], buildings[m]
    (a, b), (c, d) = FOOT[p['kind']], FOOT[q['kind']]
    di = max(p['i'] - (q['i'] + c - 1), q['i'] - (p['i'] + a - 1), 0)
    dj = max(p['j'] - (q['j'] + d - 1), q['j'] - (p['j'] + b - 1), 0)
    return max(di, dj)


def fill_blocks():
    """The houses, in two passes. First the footprints: the street fronts before the backs and the
    insides of the blocks (the main streets first), each tile given a footprint of a class weighted by
    where it stands (`shape_weight`); a class never touches more of its own than it has kinds to choose
    from (beside a landmark, those under its eaves: `kinds_for`), so its kinds can always differ from
    their neighbours'. Then the kinds: each class's kinds balanced (none more than 1.5 times the
    class's mean), never the same kind on two footprints that touch (side or corner), seldom within
    three tiles, the tall ones on the main streets and squares, low ones where a street is behind them,
    never a house taller than a landmark's eaves within 3 tiles of it (a rule, `kinds_for`), the shops
    and the stoas along the Mese, the Embolos and the bread market."""
    # The perimeter walls stay walls: the Marmara wall, the Acropolis wall, the west edge, the Horn
    # wall's rows (towers and curtains are placed on them), the Acropolis point.
    for i in range(W):
        plain.add((i, 3))
        plain.add((i, 59))
        plain.add((i, 60))
    for j in range(H):
        for i in (1, 2, W - 1):
            plain.add((i, j))
    for j in range(59, 65):
        for i in range(1, 12):
            plain.add((i, j))
    todo = {(i, j) for j in range(H) for i in range(W) if g[j][i] == '%' and (i, j) not in taken and (i, j) not in plain}

    def rank(t):
        i, j = t
        faces = [p for p in ((i + 1, j), (i, j + 1)) if walkable(*p)]
        if any(is_main(p) for p in faces):
            r = 0
        elif faces:
            r = 1
        elif walkable(i - 1, j) or walkable(i, j - 1):
            r = 2
        else:
            r = 3
        return (r, i + j, i)

    cls = {n: CLASS_OF[b['kind']] for n, b in enumerate(buildings) if b['kind'] in CLASS_OF}
    nbrs = {n: set() for n in range(len(buildings))}
    for n in range(len(buildings)):
        for m in range(n):
            if adjacent(n, m):
                nbrs[n].add(m)
                nbrs[m].add(n)
    info = {}
    placed = {c: 0 for c in CLASSES}

    def choices(m):
        return len(kinds_for(cls[m], info[m])) if m in info else len(CLASSES[cls[m]])
    for t in sorted(todo, key=rank):
        if t not in todo:
            continue
        cands = []
        for c, (a, b) in SHAPE.items():
            for di in range(a):
                for dj in range(b):
                    i0, j0 = t[0] - di, t[1] - dj
                    tiles = [(i0 + x, j0 + y) for y in range(b) for x in range(a)]
                    if not all(p in todo for p in tiles):
                        continue
                    d = describe(i0, j0, a, b)
                    w = shape_weight(c, d, a, b) * (.15 + 2 * max(0, 1 - placed[c] / TARGET[c]))
                    if w <= 0:
                        continue
                    # The footprints it would touch: no more of its class than it has kinds to choose
                    # from - 1 (all the class's, or beside a landmark those under its eaves), for it and for
                    # each of them, so every one can take a kind its neighbours do not have.
                    touch = {taken[(ii, jj)] for jj in range(j0 - 1, j0 + b + 1) for ii in range(i0 - 1, i0 + a + 1)
                             if (ii, jj) in taken and buildings[taken[(ii, jj)]]['kind'] in CLASS_OF}
                    same = [m for m in touch if cls[m] == c]
                    if len(same) > len(kinds_for(c, d)) - 1 or any(
                            sum(1 for x in nbrs[m] if cls.get(x) == c) + 1 > choices(m) - 1 for m in same):
                        continue
                    cands.append((w, c, i0, j0, d, touch))
        if not cands:
            continue
        r = rng.random() * sum(x[0] for x in cands)
        for (w, c, i0, j0, d, touch) in cands:
            r -= w
            if r <= 0:
                break
        n = len(buildings)
        bld(CLASSES[c][0], i0, j0)              # its kind is chosen below
        a, b = SHAPE[c]
        for jj in range(j0, j0 + b):
            for ii in range(i0, i0 + a):
                todo.discard((ii, jj))
        cls[n] = c
        info[n] = d
        placed[c] += 1
        nbrs[n] = set(touch)
        for m in touch:
            nbrs[m].add(n)
    assign_kinds(cls, info, nbrs)


def kind_cost(k, d):
    """What a kind costs on a footprint (lower is better): heights against its place, the shops'."""
    h = HEIGHT[k]
    c = 0.0
    front = d['lit'] or d['shade']
    if d['back'] and h > LOW_HOUSE:
        c += (h - LOW_HOUSE) / 8              # its back on a street: it hides the street
    elif d['behind'] and h > 65:
        c += (h - 65) / 10                     # a street just behind it
    if h >= TALL and front and not d['main']:
        c += 4 + (h - TALL) / 4                # the tall ones on the main streets and squares
    if d['main'] and h >= 70:
        c -= .8
    face = AWNING.get(k) or STOA.get(k)
    if d['shop']:
        if face in d['shop']:
            c -= 2.5
        elif k in ARCADED:
            c -= 1
    elif k in STOA:
        c += 0 if d['main'] else 3             # the stoas along the avenues and squares
    elif k in AWNING:
        c += .5
    if k == 'low11g' and d['bread']:
        c -= 2                                  # the bread oven behind the bread market
    if k == 'low11d' and d['wall']:
        c -= 1                                  # the cart sheds by the wall street and its gates
    if k == 'yard22b' and d['church']:
        c -= 1.5                                # a cloister beside a church
    return c


def assign_kinds(cls, info, nbrs):
    arng = random.Random(1453)
    free = sorted(info)
    count = {k: 0 for k in CLASS_OF}
    size = {c: sum(1 for n in cls if cls[n] == c) for c in CLASSES}
    mean = {c: size[c] / len(CLASSES[c]) for c in CLASSES}
    cap = {c: max(1, int(1.5 * mean[c])) for c in CLASSES}
    kind = {n: buildings[n]['kind'] for n in cls if n < FIXED}
    for n in kind:
        count[kind[n]] += 1
    # Within three tiles (not touching): seldom the same kind.
    close = {n: [m for m in cls if m != n and m not in nbrs[n] and cls[m] == cls[n] and gap(n, m) <= 3] for n in free}
    LAMBDA, REPEAT = .6, 1.5

    def local(n, k):
        c = kind_cost(k, info[n])
        c += REPEAT * sum(1 for m in close[n] if kind.get(m) == k)
        return c

    # Beside a landmark only the kinds under its eaves (kinds_for; fill_blocks left each house enough).
    allowed = {n: set(kinds_for(cls[n], info[n])) for n in free}

    def ok(n, k, skip=None):
        return k in allowed[n] and all(kind.get(m) != k for m in nbrs[n] if m != skip)

    # A first choice in order, the cheapest kind no neighbour has and the class has room for.
    for n in sorted(free, key=lambda n: (-len(nbrs[n]), buildings[n]['i'] + buildings[n]['j'], buildings[n]['i'])):
        c = cls[n]
        opts = [k for k in CLASSES[c] if ok(n, k)]
        roomy = [k for k in opts if count[k] < cap[c]] or opts
        assert roomy, ('no kind fits', buildings[n])
        k = min(roomy, key=lambda k: (local(n, k) + LAMBDA * (2 * (count[k] - mean[c]) + 1), arng.random()))
        kind[n] = k
        count[k] += 1
    # Then better: a kind changed, or two of a class swapped, kept when the whole costs less (annealed).
    steps = 120000
    for s in range(steps):
        temp = 1.5 * (1 - s / steps) + .02
        n = free[arng.randrange(len(free))]
        c = cls[n]
        k0 = kind[n]
        if arng.random() < .5:
            k1 = CLASSES[c][arng.randrange(len(CLASSES[c]))]
            if k1 == k0 or count[k1] >= cap[c] or not ok(n, k1):
                continue
            delta = local(n, k1) - local(n, k0) + LAMBDA * (2 * (count[k1] - count[k0]) + 2)
            # the neighbours within three tiles see one more k1 and one fewer k0
            delta += REPEAT * sum((kind.get(m) == k1) - (kind.get(m) == k0) for m in close[n] if m in info)
            if delta < 0 or arng.random() < pow(2.718281828, -delta / temp):
                kind[n] = k1
                count[k0] -= 1
                count[k1] += 1
        else:
            m = free[arng.randrange(len(free))]
            k1 = kind[m]
            if m == n or cls[m] != c or k1 == k0 or not ok(n, k1, m) or not ok(m, k0, n):
                continue
            before = local(n, k0) + local(m, k1)
            kind[n], kind[m] = k1, k0
            after = local(n, k1) + local(m, k0)
            delta = after - before
            if not (delta < 0 or arng.random() < pow(2.718281828, -delta / temp)):
                kind[n], kind[m] = k0, k1
    for n in free:
        buildings[n]['kind'] = kind[n]


fill_blocks()

# ================================================================ spots for the scripts (grid points)
spots.update({
    'start71': [90.5, 63.5],      # 7.1: the west end of the Horn's quay, outside the walls (he walks the whole of it)
    'walls71': [55.5, 62.5],      # 7.1: THE GREAT WALLS, before the towers past the mosque
    'roofs71': [36.5, 63.5],      # 7.1: THE CITY OF ROOFS, from the quay, between two low warehouses
    'watson': [66.5, 62.5],       # 7.4: Watson beside him at the landing
    'courtyard': [42.5, 48.5],    # 7.4: NIKETAS'S COURTYARD (inside the gate)
    # 7.8: the oath in the street outside the gate ('9'): everyone within 5 of the player's gx - gy (the
    # narrowest view) and on the street's own ground, x 45 to 47, where no building in front reaches (the
    # lane, x 47 to 52, is behind the blocks). What the scene must show is Jack, the girl and Zampano: Jack
    # drags her down the street, away from her people, towards Zampano, so that he is in front of her and
    # nobody is in front of him (tests/unit/test_oath.gd measures it).
    'oath': {
        'venetian': [45.7, 55.7], 'family': [45.8, 46.7],          # their friend down the street, her people up it
        'jack': [46.3, 47.2], 'girl': [46.0, 46.7], 'jackTo': [45.9, 49.2],   # down the street, past the gate
        'girlBack': [45.6, 47.7],                                   # back to her family
        'p1': [45.5, 54.1], 'p2': [42.5, 50.2],                     # pilgrims: in the street, and in the courtyard
        'player': [46.4, 52.0], 'stand': [45.9, 51.6],
    },
    # 7.9: the morning after at the same crossroads, the lamp in the street at the mouth of the gate.
    # Aleaume up the street beside the lamp, in the open (behind the lane's houses he would be hidden).
    # Both stand where no building in front of them reaches: the blocks that stand in for the drawings
    # until they are delivered (a flat roof at the drawing's full height) hid the lamp's old place
    # (46.5, 49.5) behind the yard (49, 52) and Aleaume's (47.3, 48.4) to the waist
    # (tests/clearNear.test.ts measures both on the blocks' pixels).
    'lamp': {'start': [49.5, 50.5], 'conf': [45.8, 47.6], 'lamp': [45.1, 49.5]},
})

# ================================================================ the ground: a structure you can see
# In the VIBRANT bank cobble, flagstone, marble and sand are one pale beige; what reads is the dark
# herringbone 'hatch', the purple mosaic, the quay's big slabs, earth, meadow and gravel. So: the
# avenues (the processional way, the Mese) are hatch between flagstone porticoes; the squares marble,
# ruled into panels by bands of quay slabs, with a medallion (a mosaic cross in a ring of hatch) before
# the Great Church, mosaic round the Milion and the porphyry column, a hatch ring round the carved
# column and the columns on plinths of quay; the streets cobble, the alleys earth, the arena sand, the
# gardens meadow with a gravel walk. (A material whose frames lack an edge is drawn without that edge
# line, scripts/city/floor.mjs: hatch, quay and meadow have only the plain frame, so their bands are
# drawn by their neighbours' edges; marble pieces are kept 2 tiles wide or more where it can be.)
def paint_at(i, j, m):
    if walkable(i, j):
        paint[j][i] = m


def cheb(i, j, i0, j0, i1, j1):
    """Chebyshev distance from tile (i, j) to the block [i0..i1] x [j0..j1] (0 inside it)."""
    return max(i0 - i, i - i1, j0 - j, j - j1, 0)


def medallion(i0, j0, i1, j1, r, inner='m'):
    """Round a centre (one tile, or a monument's footprint): `inner` out to r - 1, a ring of hatch at r;
    mosaic on a centre tile and its four neighbours (a cross), or along a monument's four sides."""
    for j in range(j0 - r, j1 + r + 1):
        for i in range(i0 - r, i1 + r + 1):
            d = cheb(i, j, i0, j0, i1, j1)
            if 0 < d < r or (d == 0 and walkable(i, j)):
                paint_at(i, j, inner)
            elif d == r:
                paint_at(i, j, 'h')
    if (i0, j0) == (i1, j1):
        for (di, dj) in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            paint_at(i0 + di, j0 + dj, 'o')
    else:
        for i in range(i0, i1 + 1):
            paint_at(i, j0 - 1, 'o'); paint_at(i, j1 + 1, 'o')
        for j in range(j0, j1 + 1):
            paint_at(i0 - 1, j, 'o'); paint_at(i1 + 1, j, 'o')


def plinth(i0, j0, i1, j1):
    """A column's plinth: a ring of quay slabs round its footprint."""
    for j in range(j0 - 1, j1 + 2):
        for i in range(i0 - 1, i1 + 2):
            if cheb(i, j, i0, j0, i1, j1) == 1:
                paint_at(i, j, 'q')


def in_fora(i, j):
    return (i, j) in OVAL or (THEODOSIUS[0] <= i <= THEODOSIUS[2] and THEODOSIUS[1] <= j <= THEODOSIUS[3])


def forecourts():
    """The forecourts before the landmarks' faces (FORECOURTS): a step of quay slabs along the face (the
    mosaic of the Milion's other two faces before its arch), marble or flagstone before it (ruled by the
    Augustaion's bands of quay inside the square); a forecourt only a step deep gets its flagstone on the
    street before it, where the street is plain."""
    for (kind, (bi, bj), face, rects, m) in FORECOURTS:
        across = 0 if face.startswith('+i') else 1          # the step runs along j (a +i face) or along i
        for (i0, j0, i1, j1) in rects:
            tiles = [(i, j) for j in range(j0, j1 + 1) for i in range(i0, i1 + 1)]

            def before_landmark(t):
                n = taken.get((t[0] - 1, t[1]) if across == 0 else (t[0], t[1] - 1))
                return n is not None and buildings[n]['kind'] not in HOUSES
            lines = {t[across] for t in tiles if before_landmark(t)}
            step = [t for t in tiles if t[across] in lines]
            rest = [t for t in tiles if t[across] not in lines]
            for t in step:
                paint_at(*t, 'o' if kind == 'milion' else 'q')
            for (i, j) in rest:
                band = m == 'm' and i <= 27 and 28 <= j <= 43 and ((i - 15) % 4 == 0 or (j - 36) % 4 == 0)
                paint_at(i, j, 'q' if band else m)
            if not rest:
                for (i, j) in step:
                    p = (i + 1, j) if across == 0 else (i, j + 1)
                    if walkable(*p) and paint[p[1]][p[0]] in (None, 'c', 'e'):
                        paint_at(*p, m)


def ground():
    # The Boukoleon's forecourt (marble): the processional way runs up it to the palace door, where a
    # mosaic cross is set in the hatch.
    for j in range(7, 32):                       # the processional way, hatch from the door to the square
        for i in (14, 15, 16):
            if g[j][i] != '^':
                paint_at(i, j, 'h')
    for j in range(12, 28):                      # its porticoes, flagstone (the columns stand on them)
        paint_at(13, j, 'f'); paint_at(17, j, 'f')
    for (di, dj) in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        paint_at(15 + di, 8 + dj, 'o')
    # The palace gardens: a gravel walk down the middle of each (the fountains stand on them).
    for j in range(12, 25):
        for i in (10, 20):
            g[j][i] = ':'
            paint[j][i] = 'v'
    # The Augustaion: marble panels between bands of quay every 4 tiles; the medallion before the Great
    # Church on the bands (its ring of hatch, '0' inside it); Justinian's horseman on a plinth of quay in
    # its panel; mosaic before the Milion's two faces, on the square and on the Mese.
    for j in range(28, 44):
        for i in range(11, 28):
            if walkable(i, j) and paint[j][i] == 'm':
                paint_at(i, j, 'q' if (i - 15) % 4 == 0 or (j - 36) % 4 == 0 else 'm')
    for j in range(28, 32):                      # the way comes in over the bands
        for i in (14, 15, 16):
            paint_at(i, j, 'h')
    medallion(15, 36, 15, 36, 4)
    plinth(21, 33, 22, 34)
    for j in (39, 40):
        paint_at(27, j, 'o'); paint_at(30, j, 'o')
    # The Mese: a band of hatch three tiles wide down its middle, flagstone either side of it and under
    # the porticoes, from the Milion to the west edge, broken by the fora (five tiles of hatch read as
    # a field, not a road).
    for j in range(37, 44):
        for i in range(30, W - 1):
            if walkable(i, j) and not in_fora(i, j) and paint[j][i] != 'o':
                paint_at(i, j, 'h' if 39 <= j <= 41 else 'f')
    # The Forum of Constantine: a marble oval rimmed with quay, quay bands out from the column along
    # its two axes, the porphyry column in a ring of hatch with mosaic along its sides.
    for (i, j) in OVAL:
        if walkable(i, j):
            rim = any((a, b) not in OVAL for (a, b) in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)))
            axis = (i in (55, 56) and not 36 <= j <= 43) or (j in (39, 40) and not 52 <= i <= 59)
            paint_at(i, j, 'q' if rim or axis else 'm')
    medallion(55, 39, 56, 40, 3)
    # The Forum of Theodosius: marble panels between quay bands every 5 tiles (the basilica's steps
    # quay too), the carved column on a quay plinth in a ring of hatch ('5' on the ring).
    i0, j0, i1, j1 = THEODOSIUS
    for j in range(j0, j1 + 1):
        for i in range(i0, i1 + 1):
            band = i in (i0, i1) or i % 5 == 0 or j in (j0, j0 + 1, j1) or j % 5 == 0
            paint_at(i, j, 'q' if band else 'm')
    for j in range(35, 41):
        for i in range(80, 86):
            if cheb(i, j, 82, 37, 83, 38) == 2:
                paint_at(i, j, 'h')
    plinth(82, 37, 83, 38)
    # The Makros Embolos: flagstone between brick porticoes (one tile wide along j: the brick frames).
    for j in range(44, 59):
        paint_at(65, j, 'b'); paint_at(69, j, 'b')
    # The Acropolis garden: a gravel walk from the square to the wall street, '4' on it under the domes.
    for j in range(44, 59):
        if g[j][12] == '.':
            g[j][12] = ':'
        paint[j][12] = 'v'
    # Where the north street leaves the Forum of Constantine, the rim's last slab (a cobble tile there
    # would want an edge frame the art does not have).
    paint_at(54, 47, 'q')
    forecourts()
    # Marble has no frame for a strip one tile wide: flagstone there (it has them all).
    def floor_at(i, j):
        return paint[j][i] if walkable(i, j) else None
    slim = True
    while slim:
        slim = [(i, j) for j in range(H) for i in range(W) if floor_at(i, j) == 'm' and (
            (floor_at(i, j - 1) != 'm' and floor_at(i, j + 1) != 'm') or (floor_at(i - 1, j) != 'm' and floor_at(i + 1, j) != 'm'))]
        for (i, j) in slim:
            paint[j][i] = 'f'


ground()

# ================================================================ dressing the open places
# Each place its props, arranged (symmetric about its landmark, lining its way, framing it), not
# scattered: checked below against the scenes' places and lines and for room (`dress_problems`).
SOLID = set('CFUMXYTLAQ')                     # props that block a body (systems/world/tiles.ts PROP_INFO)
RADIUS = {'C': 0.25, 'F': 0.36, 'U': 0.3, 'M': 0.45, 'X': 0.35, 'Y': 0.25, 'T': 0.32, 'L': 0.42, 'A': 0.4, 'Q': 0.5}
dressed = []                                  # (ch, i, j, place)


def prop(ch, i, j, place):
    assert walkable(i, j) and g[j][i] in ':.^-', (ch, i, j, g[j][i])
    assert ch != 'T' or g[j][i] == '.', ('a tree stands on grass', i, j)
    g[j][i] = ch
    dressed.append((ch, i, j, place))


def dress():
    # The Boukoleon: the lion seizing a bull, the stone that named the place, on the harbour quay.
    prop('U', 23, 7, 'boukoleon')
    # Its forecourt: a statue at the corner on the garden side by the harbour (the middle is
    # open: 7.5 begins there; the other corner opens onto the Virgin of the Pharos's forecourt).
    prop('U', 23, 11, 'boukoleon')
    # The processional way: a column on either portico every 4 tiles, and its last pair at its mouth,
    # behind the statues (the Chalke's forecourt opens beside it).
    for j in (13, 17, 21, 26):
        prop('C', 13, j, 'processional way'); prop('C', 17, j, 'processional way')
    # The palace gardens, mirrored about the way: a fountain on each walk, cypresses against the walls.
    for (i, j) in ((10, 18), (20, 18)):
        prop('F', i, j, 'palace gardens')
    for j in (12, 16, 20, 24):
        prop('T', 7, j, 'palace gardens'); prop('T', 23, j, 'palace gardens')
    # The Hippodrome: the turning posts at the spina's two ends.
    prop('C', 37, 10, 'hippodrome'); prop('C', 37, 25, 'hippodrome')
    # The Augustaion: two statues where the way from the palace narrows into the square; the phiale
    # on the medallion's cross before the Great Church; a statue on the square's side of the Milion
    # (its arch opens onto the forecourt between the square and the Mese); palms along the square's
    # edge on the garden.
    prop('U', 13, 27, 'augustaion'); prop('U', 17, 27, 'augustaion')
    prop('F', 15, 36, 'augustaion')
    prop('U', 27, 36, 'augustaion')
    for i in (15, 19, 23):
        prop('Y', i, 43, 'augustaion')
    prop('Y', 19, 37, 'augustaion'); prop('Y', 24, 37, 'augustaion')   # framing Justinian's horseman
    # The palace gardens again: a tree on the garden side of the last columns, and at the gardens' foot.
    for (i, j) in ((12, 24), (18, 24)):
        prop('T', i, j, 'palace gardens')
    # The Acropolis garden: the walk to the domes lined with trees from the wall street up to '4', an
    # orchard between it and the street to the square.
    for j in (50, 54):
        prop('T', 10, j, 'acropolis garden'); prop('T', 14, j, 'acropolis garden')
    for j in (47, 51, 55):
        prop('T', 18, j, 'acropolis garden')
    for j in (45, 49, 53):
        prop('T', 22, j, 'acropolis garden')
    for (i, j) in ((6, 52), (6, 58), (10, 58), (3, 47)):
        prop('T', i, j, 'acropolis garden')
    # The Mese: a column every 4 tiles on both porticoes where it has room (not across a street's mouth).
    for j in (37, 43):
        for i in (35, 39, 43):
            prop('C', i, j, 'mese')
    # The Forum of Constantine: statues and columns on the south rim, either side of the column's axis;
    # the rim market's stalls by the Embolos.
    prop('U', 50, 35, 'forum of constantine'); prop('U', 62, 35, 'forum of constantine')
    prop('C', 52, 34, 'forum of constantine'); prop('C', 60, 34, 'forum of constantine')
    prop('C', 49, 36, 'forum of constantine'); prop('C', 63, 36, 'forum of constantine')
    for (i, j) in ((60, 46), (61, 45), (62, 45)):
        prop('M', i, j, 'forum of constantine')
    # The bread market (Artopoleia): stalls and crates filling both porticoes west of the Embolos.
    for i, ch in zip(range(70, 76), 'MMXMMX'):
        prop(ch, i, 37, 'bread market')
    for i, ch in zip(range(72, 76), 'MMXM'):
        prop(ch, i, 43, 'bread market')
    # The Forum of Theodosius: palms flanking the basilica's steps, statues either side of the carved
    # column, palms on the north edge, mirrored about the column.
    prop('Y', 79, 33, 'forum of theodosius'); prop('Y', 85, 33, 'forum of theodosius')
    prop('U', 78, 38, 'forum of theodosius'); prop('U', 87, 38, 'forum of theodosius')
    prop('Y', 79, 45, 'forum of theodosius'); prop('Y', 86, 45, 'forum of theodosius')
    # The Makros Embolos: on both porticoes a column, three stalls and a column, then a column and a
    # stall down towards Perama (the fire's start, '6', kept clear).
    for i in (65, 69):
        for j, ch in zip(range(44, 49), 'CMMMC'):
            prop(ch, i, j, 'embolos')
        prop('C', i, 54, 'embolos'); prop('M', i, 55, 'embolos')
    # The fountain court off the street: a fountain in each back corner, the court's floor flagstone.
    prop('F', 62, 24, 'fountain court'); prop('F', 62, 28, 'fountain court')
    # The Golden Horn quay (7.1 walks the whole of it, 7.4 lands on it at Perama): crates stacked against
    # the stores, a fish market of stalls along the water, clear of the ways walked.
    for (i, j) in ((45, 61), (76, 61), (77, 61), (87, 61), (88, 61), (72, 61), (61, 61)):
        prop('X', i, j, 'quay')
    for i in range(50, 54):
        prop('M', i, 64, 'quay')


dress()


def solid(i, j):
    return not inside(i, j) or g[j][i] not in WALK or g[j][i] in SOLID


# What the dressing keeps clear. Points: the markers and CITY_SPOTS (no prop within 2 tiles). Discs:
# the open garden of tests/wanderActor.test.ts and tests/clearNear.test.ts. Lines: every straight line
# a scene makes someone walk (ch7.ts: 7.8's Jack and the girl) or the tests walk (tests/cityPlan.test.ts,
# tests/followTrail.test.ts), and the ways the scenes' walks take (7.1 on the quay and through the gate
# to the garden, 7.4 up the Embolos with Watson, 7.5 the woman along the Mese and up to the gate): no
# prop within 1.5 tiles. Zones: the 7.8 tableau round the crossroads, Niketas's courtyard and gate,
# the quay of 7.1 at its east end (the rest of it: its lines).
def keep_points():
    pts = [(f'marker {k}', i + 0.5, j + 0.5) for k, (i, j) in MARK.items()]
    for k, v in spots.items():
        if isinstance(v, dict):
            pts += [(f'{k}.{kk}', x, y) for kk, (x, y) in v.items()]
        elif isinstance(v[0], list):
            pts += [(f'{k}.{n}', x, y) for n, (x, y) in enumerate(v)]
        else:
            pts.append((k, v[0], v[1]))
    return pts


o = spots['oath']
KEEP_LINES = [
    ('7.8 jack to the house', o['jack'], o['jackTo']), ('7.8 the girl behind him', o['girl'], o['jackTo']),
    ('7.8 the girl back', o['jackTo'], o['girlBack']), ('7.8 the girl back, from where she was', o['girl'], o['girlBack']),
    ('trail: up the Sphorakion street', [47.2, 57.5], [46.5, 56.5]), ('trail: the street', [46.5, 56.5], [46.5, 49.5]),
    ('trail: to the gate', [46.5, 49.5], [42.5, 49.5]), ('trail: into the courtyard', [42.5, 49.5], [40.6, 47.6]),
    ('trail: the Mese', [60.5, 40.5], [75.5, 40.5]), ('trail: beside the portico', [46.5, 56.5], [47.5, 55.5]),
    ('trail: up to the Mese', [47.5, 55.5], [47.5, 41.5]), ('trail: west along the Mese', [47.5, 41.5], [90.5, 41.5]),
    ('7.1 the quay', [12.5, 62.5], [42.5, 62.5]), ('7.1 the quay, by the water', [12.5, 63.5], [42.5, 63.5]),
    ('7.1 the quay from the roofs', [42.5, 63.5], [47.5, 63.5]), ('7.1 the quay by the walls', [48.5, 62.5], [56.5, 62.5]),
    ('7.1 the quay from the west end', [57.5, 63.5], [92.5, 63.5]),
    ('7.1 through the gate', [16.5, 61.5], [16.5, 56.5]), ('7.1 to the garden walk', [16.5, 56.5], [12.5, 56.5]),
    ('7.1 up the walk to the domes', [12.5, 56.5], [12.5, 44.5]),
    ('7.4 up the Embolos', [67.5, 63.5], [67.5, 44.5]),
    ('7.5 the woman: the Mese to the forum', [73.5, 41.3], [58.5, 43.5]),
    ('7.5 the woman: across the forum', [58.5, 43.5], [47.5, 44.5]),
    ('7.5 the woman: up the north street', [58.5, 43.5], [55.5, 47.5]), ('7.5 the woman: the north street', [55.5, 47.5], [55.5, 50.5]),
    ('7.5 the woman: lane A', [55.5, 50.5], [47.5, 50.5]),
]
KEEP_DISCS = [('tests: the open garden', 11.5, 13.5, 1.6), ('tests: the Doge clear of the Pharos church', 7.6, 8.4, 1.5)]
KEEP_ZONES = [('7.8 tableau and the courtyard', 38, 44, 58, 58), ('7.1 quay, the east end', 12, 61, 42, 64), ('7.4 landing', 63, 59, 71, 64)]


def seg_dist(px, py, a, b):
    (ax, ay), (bx, by) = a, b
    dx, dy = bx - ax, by - ay
    t = 0 if dx == dy == 0 else max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return ((px - ax - t * dx) ** 2 + (py - ay - t * dy) ** 2) ** 0.5


def dress_problems(start):
    probs = []
    pts = keep_points()
    for (ch, i, j, place) in dressed:
        r = RADIUS.get(ch, 0)
        x, y = i + 0.5, j + 0.5
        at = f'{ch} ({i},{j}) {place}'
        for (k, px, py) in pts:
            if ((x - px) ** 2 + (y - py) ** 2) ** 0.5 < 2 + r:
                probs.append(f'{at}: within 2 of {k}')
        for (k, a, b) in KEEP_LINES:
            if seg_dist(x, y, a, b) < 1.5 + r:
                probs.append(f'{at}: within 1.5 of the line {k}')
        for (k, px, py, rr) in KEEP_DISCS:
            if ((x - px) ** 2 + (y - py) ** 2) ** 0.5 < rr + r + 0.05:
                probs.append(f'{at}: in {k}')
        for (k, a0, b0, a1, b1) in KEEP_ZONES:
            if a0 <= i <= a1 and b0 <= j <= b1:
                probs.append(f'{at}: in {k}')
        if ch not in SOLID:
            continue
        # Room: along a row or a column, 0 open tiles to the next solid or 3 and more; along a
        # diagonal 0 (with a solid beside it too: no pinch) or 2 and more.
        for (di, dj) in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            n = 0
            while n < 4 and not solid(i + di * (n + 1), j + dj * (n + 1)):
                n += 1
            if di and dj:
                if n == 0 and not solid(i + di, j) and not solid(i, j + dj):
                    probs.append(f'{at}: a pinch at its corner ({di},{dj})')
                elif n == 1:
                    probs.append(f'{at}: one tile to a solid at ({di},{dj})')
            elif 1 <= n <= 2:
                probs.append(f'{at}: {n} tiles to a solid at ({di},{dj})')
        # Room off the axes: a solid that is not part of the same cluster (joined to it through solid
        # tiles within 4 steps) leaves at least 2.5 tiles clear.
        near = {}
        q = deque([(i, j)])
        near[(i, j)] = 0
        while q:
            a, b = q.popleft()
            if near[(a, b)] == 4:
                continue
            for da in (-1, 0, 1):
                for db in (-1, 0, 1):
                    t = (a + da, b + db)
                    if t not in near and solid(*t):
                        near[t] = near[(a, b)] + 1
                        q.append(t)
        for b in range(j - 4, j + 5):
            for a in range(i - 4, i + 5):
                if (a, b) == (i, j) or not solid(a, b) or (a, b) in near:
                    continue
                if inside(a, b) and g[b][a] in SOLID:
                    gap = ((a - i) ** 2 + (b - j) ** 2) ** 0.5 - r - RADIUS.get(g[b][a], 0.5)
                else:
                    nx, ny = min(max(x, a), a + 1), min(max(y, b), b + 1)
                    gap = ((x - nx) ** 2 + (y - ny) ** 2) ** 0.5 - r
                if gap < 2.5:
                    probs.append(f'{at}: {gap:.2f} tiles from the solid at ({a},{b})')
    # Every open tile still reachable from the start with the props in the way.
    d = [[-1] * W for _ in range(H)]
    d[start[1]][start[0]] = 0
    q = deque([start])
    while q:
        i, j = q.popleft()
        for (a, b) in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if not solid(a, b) and d[b][a] < 0:
                d[b][a] = 0
                q.append((a, b))
    cut = [(i, j) for j in range(H) for i in range(W) if not solid(i, j) and d[j][i] < 0]
    if cut:
        probs.append(f'open tiles cut off by props: {cut[:20]}')
    return probs


def bfs(si, sj):
    d = [[-1] * W for _ in range(H)]
    d[sj][si] = 0
    q = deque([(si, sj)])
    while q:
        i, j = q.popleft()
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if walkable(a, b) and d[b][a] < 0:
                d[b][a] = d[j][i] + 1
                q.append((a, b))
    return d


rows = [''.join(r) for r in g]
for (i, j), n in taken.items():
    assert rows[j][i] == '%', (i, j, buildings[n])
# Walkable tiles with no paint get the district's stone.
for j in range(H):
    for i in range(W):
        if walkable(i, j) and paint[j][i] is None:
            paint[j][i] = 's' if g[j][i] == '-' else 'g' if g[j][i] in '.T' else 'q' if g[j][i] == '^' else 'c'
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
start = MARK['S']
d = bfs(*start)
walk = [(i, j) for j in range(H) for i in range(W) if walkable(i, j)]
unreach = [(i, j) for (i, j) in walk if d[j][i] < 0]
problems = dress_problems(start)
places = {}
for (ch, i, j, place) in dressed:
    places.setdefault(place, {})
    places[place][ch] = places[place].get(ch, 0) + 1
# The houses class by class: how many of each kind, and the most used against the class's mean.
house_classes = {}
for c, ks in CLASSES.items():
    cnt = {k: sum(1 for b in buildings if b['kind'] == k) for k in ks}
    total = sum(cnt.values())
    house_classes[c] = {'houses': total, 'maxOverMean': round(max(cnt.values()) * len(ks) / total, 2) if total else 0, 'kinds': cnt}
# Two houses of one kind side by side (or corner to corner), and houses above a landmark's eaves within
# 3 tiles of it (the low pieces aside): both should be none, or only among the houses kept as staged.
houses = [n for n, b in enumerate(buildings) if b['kind'] in CLASS_OF]
twins = [(buildings[n]['kind'], buildings[n]['i'], buildings[n]['j'], buildings[m]['i'], buildings[m]['j'])
         for x, n in enumerate(houses) for m in houses[:x] if buildings[n]['kind'] == buildings[m]['kind'] and adjacent(n, m)]
above = []
for n in houses:
    b = buildings[n]
    if b['kind'] in LOW:
        continue
    a, c = FOOT[b['kind']]
    for k in sorted(landmarks_near(b['i'], b['j'], a, c, 3)):
        if k in EAVES and HEIGHT[b['kind']] > EAVES[k]:
            above.append((b['kind'], b['i'], b['j'], k, n < FIXED))


def run(i, j, di, dj):
    n = 1
    for s in (1, -1):
        a, b = i + s * di, j + s * dj
        while walkable(a, b):
            n += 1
            a, b = a + s * di, b + s * dj
    return n


narrow = [(i, j) for (i, j) in walk if run(i, j, 1, 0) < 3 or run(i, j, 0, 1) < 3]
report = {
    'walkable': len(walk),
    'reachable': len(walk) - len(unreach),
    'unreachable': unreach[:40],
    'open': sum(1 for (i, j) in walk if not solid(i, j)),
    'props': len(dressed),
    'dressing': places,
    'dressProblems': problems,
    'paint': {m: sum(1 for (i, j) in walk if paint[j][i] == m) for m in sorted(set(paint[j][i] for (i, j) in walk))},
    'buildings': len(buildings),
    'kinds': {k: sum(1 for b in buildings if b['kind'] == k) for k in sorted(set(b['kind'] for b in buildings))},
    'houses': len(houses),
    'houseKinds': sum(1 for k in CLASS_OF if any(b['kind'] == k for b in buildings)),
    'kept': FIXED,
    'houseClasses': house_classes,
    'sameKindTouching': twins,
    'aboveEaves': above,
    'forecourts': [{'landmark': k, 'at': list(at), 'face': face, 'tiles': [list(r) for r in rects], 'floor': m}
                   for (k, at, face, rects, m) in FORECOURTS],
    'narrow': len(narrow),
    'narrowTiles': narrow[:80],
    'markers': {k: d[j][i] for k, (i, j) in MARK.items()},
}
json.dump({'rows': rows, 'buildings': buildings, 'spots': spots, 'paint': [''.join(c or ' ' for c in r) for r in paint], 'markers': MARK, 'report': report},
          open(out + '/city.json', 'w'), indent=1)
with open(out + '/paint.txt', 'w') as f:
    f.write('\n'.join(''.join(c or ' ' for c in r) for r in paint) + '\n')
with open(out + '/rows.txt', 'w') as f:
    f.write('    ' + ''.join(str(x // 10) for x in range(W)) + '\n')
    f.write('    ' + ''.join(str(x % 10) for x in range(W)) + '\n')
    for j, r in enumerate(rows):
        f.write(f'{j:3d} {r}\n')
text = json.dumps(report, indent=1)
with open(out + '/report.txt', 'w') as f:
    f.write(text + '\n')
print(text)
if unreach or problems:
    sys.exit('the plan has unreachable tiles or misplaced props (the report above)')
