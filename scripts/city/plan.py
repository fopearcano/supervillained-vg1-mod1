"""
The big Constantinople (the `city` stage, 96 x 72): rows, buildings, spots and the floor paint.
Development only, deterministic (DECISIONS.md, "The big Constantinople"; docs/CITY.md):
  python3 -I scripts/city/plan.py OUT_DIR  ->  OUT_DIR/city.json, rows.txt (a numbered view of the
  rows) and paint.txt (the floor materials, for scripts/city/floor.mjs).

Grid: i = column = gx, j = row = gy; sx = (i - j) * 16, sy = (i + j) * 8: row 0 / column 0 are the
top of the screen. Compass (as the old map and the plan): north = +j (the Golden Horn, bottom-left
of the screen), south = -j (the Marmara, top-right), east = -i (the Bosphorus, top-left), west = +i
(the land walls, bottom-right). A building shows its +i (west) and +j (north) faces.

Paint letters (floor materials): c cobble, f flagstone, m marble, s sand, e earth, b brick,
g meadow, q quay, p planks, r rug, o mosaic, v gravel.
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
HOUSES = {
    'h11a': (1, 1), 'h11b': (1, 1), 'h11c': (1, 1), 'h11d': (1, 1), 'h11e': (1, 1), 'h11f': (1, 1), 'h11g': (1, 1), 'h11h': (1, 1),
    'h21a': (2, 1), 'h21b': (2, 1), 'h21c': (2, 1), 'h21d': (2, 1), 'h21e': (2, 1), 'h21f': (2, 1),
    'h12a': (1, 2), 'h12b': (1, 2), 'h12c': (1, 2), 'h12d': (1, 2), 'h12e': (1, 2), 'h12f': (1, 2),
    'h22a': (2, 2), 'h22b': (2, 2), 'h22c': (2, 2), 'h22d': (2, 2),
    'h31a': (3, 1), 'h31b': (3, 1), 'h31c': (3, 1), 'h13a': (1, 3), 'h13b': (1, 3), 'h13c': (1, 3),
    'h32a': (3, 2), 'h32b': (3, 2), 'h23a': (2, 3), 'h23b': (2, 3), 'warehouse': (3, 2), 'warehouseJ': (2, 3),
    'low11a': (1, 1), 'low11b': (1, 1), 'low11c': (1, 1), 'low21': (2, 1), 'low12': (1, 2), 'yard22': (2, 2),
}
FOOT.update(HOUSES)
LOW = {'low11a', 'low11b', 'low11c', 'low21', 'low12', 'yard22'}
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
for (i, j) in ((13, 63), (24, 63), (36, 62), (40, 63), (52, 62), (63, 62), (71, 63), (79, 62), (86, 63), (92, 62)):
    put(i, j, 'X')                        # crates on the quay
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
bld('h32a', 16, 4); bld('h21f', 19, 4)    # its wings
rect(21, 3, 25, 6, '~')                   # the Boukoleon's harbour, open to the sea
rect(21, 7, 25, 8, '^', 'q')              # its quay
put(23, 4, 'G')                           # the Doge's galley (7.5)
put(22, 9, 'U'); put(19, 7, 'U')          # the lion seizing a bull (the stone that named the place)
bld('pharos', 4, 5)                       # the lighthouse on the point
bld('church2', 6, 7)                      # the Virgin of the Pharos
spots['chests'] = [[12.5, 9.5], [15.5, 10.5], [19.5, 9.5]]
# The halls on their terraces, west of a garden (their arcades face the garden, +i).
bld('palaceHall', 3, 12)
bld('octagon', 4, 16)
bld('palaceHall', 3, 20)
rect(7, 12, 12, 24, '.', 'g')             # the palace garden
for (i, j) in ((8, 13), (11, 15), (8, 19), (11, 22), (8, 24)):
    put(i, j, 'T')
put(10, 18, 'F')
rect(13, 12, 17, 27, ':', 'm')            # the processional way, down to the sea
for j in range(13, 27, 3):
    put(13, j, 'C'); put(17, j, 'C')
rect(18, 12, 23, 24, '.', 'g')            # cypress gardens between the way and the Hippodrome
for (i, j) in ((19, 13), (22, 14), (20, 17), (22, 20), (19, 22), (21, 24)):
    put(i, j, 'T')
put(20, 15, 'Y')
rect(24, 7, 29, 27, '%')                  # the palace's west range, against the Hippodrome
bld('palaceHall', 24, 12)
bld('h32b', 24, 16); bld('h22c', 27, 16); bld('h23a', 24, 19); bld('h23b', 26, 19)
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
for (i, j) in ((14, 31), (14, 40), (25, 31)):
    put(i, j, 'U')
put(18, 37, 'F')
rect(3, 38, 10, 43, ':', 'f')             # the terrace along the church's north side

# ================================================================ the Acropolis garden, Hagia Eirene
rect(3, 44, 22, 58, '.', 'g')
bld('hagiaEirene', 4, 46)
for (i, j) in ((10, 45), (14, 47), (18, 45), (16, 51), (11, 53), (19, 55), (6, 56), (13, 57), (21, 49)):
    put(i, j, 'T')
put(9, 51, 'Y'); put(15, 54, 'F')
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
mat(30, 37, W - 2, 37, 'b'); mat(30, 43, W - 2, 43, 'b')
for i in range(31, W - 2, 3):
    for j in (37, 43):
        if g[j][i] == ':':
            put(i, j, 'C')
# The Forum of Constantine: an oval of marble, a ring of columns, the porphyry column.
for j in range(H):
    for i in range(W):
        e = ((i + 0.5 - 56.5) / 8.5) ** 2 + ((j + 0.5 - 40.5) / 7.2) ** 2
        if e <= 1:
            g[j][i] = ':'
            paint[j][i] = 'm'
for j in range(H):
    for i in range(W):
        e = ((i + 0.5 - 56.5) / 8.5) ** 2 + ((j + 0.5 - 40.5) / 7.2) ** 2
        if 0.74 < e <= 1 and (i + j) % 3 == 0 and not (37 <= j <= 43) and not (53 <= i <= 57):
            g[j][i] = 'C'
bld('porphyryColumn', 55, 39)
bld('senate', 53, 30)                     # the forum's Senate (ADAPTATION: on its south rim)
put(50, 36, 'U'); put(62, 36, 'U'); put(51, 45, 'U'); put(61, 45, 'F')
# The bread market (Artopoleia) in the porticoes west of the Embolos.
for i in range(70, 79, 2):
    for j in (37, 43):
        put(i, j, 'M')
# The Forum of Theodosius (the Tauri): the carved column, the basilica.
rect(76, 33, 91, 45, ':', 'm')
bld('basilica', 80, 31)
bld('carvedColumn', 82, 37)
put(78, 35, 'U'); put(89, 35, 'U'); put(79, 44, 'F'); put(89, 44, 'T')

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
rect(62, 24, 65, 28, ':', 'f'); put(63, 26, 'F')   # a fountain court off the street
bld('church3', 70, 15)                    # the Myrelaion, on lane B
bld('church', 85, 16)
bld('church2', 50, 15)

# ================================================================ north of the Mese: Sphorakion, Embolos, the Italians
rect(14, 56, W - 2, 58, ':', 'e')         # the wall street, inside the Horn wall
for i0, i1, m in ((24, 26, 'c'), (31, 34, 'c'), (45, 48, 'c'), (54, 57, 'c'), (81, 83, 'c')):
    rect(i0, 44, i1, 58, ':', m)
rect(65, 44, 69, 58, ':', 'b')            # the Makros Embolos: a colonnaded market street to Perama
for j in range(46, 57, 3):
    put(65, j, 'C'); put(69, j, 'C')
for j in (48, 54):
    put(66, j, 'M'); put(68, j, 'M')
rect(49, 49, 64, 51, ':', 'c')            # lane A: the Sphorakion to the Embolos
rect(70, 49, 94, 51, ':', 'c')            # the Venetian lane
rect(27, 49, 30, 51, ':', 'c')            # a lane in the Genoese quarter
rect(35, 52, 44, 55, '%')
# Niketas's friend's house: the courtyard and its gate on the Sphorakion street.
rect(40, 47, 43, 50, ':', 'f')            # the courtyard
bld('niketasHouse', 40, 45)               # the house, its door on the courtyard
bld('low12', 44, 47)                      # the low courtyard wall, the gate between
bld('low11a', 44, 50)
bld('low21', 40, 51); bld('low21', 42, 51); bld('low11b', 44, 51)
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

# ================================================================ fill the blocks with houses
def fill_blocks():
    # The perimeter walls stay walls: the Marmara wall, the Acropolis wall, the west edge, the
    # Horn wall's rows (towers and curtains are placed on them), the Acropolis point.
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
    free = [(i, j) for j in range(H) for i in range(W) if g[j][i] == '%' and (i, j) not in taken and (i, j) not in plain]
    todo = set(free)
    order = sorted(todo, key=lambda t: (t[0] + t[1], t[0]))
    kinds = list(HOUSES)
    placed_kind = {}
    for (i, j) in order:
        if (i, j) in taken or (i, j) not in todo:
            continue
        back = walkable(i - 1, j) or walkable(i, j - 1)
        cands = []
        for k in kinds:
            a, b = HOUSES[k]
            tiles = [(ii, jj) for jj in range(j, j + b) for ii in range(i, i + a)]
            if not all(t in todo and t not in taken for t in tiles):
                continue
            # A footprint fits a block: none of its tiles may have walkable ground inside the
            # building's span on its far side (no building across a street).
            score = rng.random() * 2
            low = k in LOW
            fronts = sum(1 for (ii, jj) in tiles if walkable(ii + 1, jj) or walkable(ii, jj + 1))
            backs = sum(1 for (ii, jj) in tiles if walkable(ii - 1, jj) or walkable(ii, jj - 1))
            if backs and not fronts:
                score += 3 if low else -1
            elif fronts:
                score += -4 if low else 1 + 0.6 * len(tiles)
            else:
                score += 1 if low else 0.3 * len(tiles)
            for (ii, jj) in ((i - 1, j), (i, j - 1), (i - 1, j - 1), (i + a, j - 1)):
                if placed_kind.get((ii, jj)) == k:
                    score -= 6
            if k.startswith('warehouse'):
                score -= 3
            cands.append((score, k))
        if not cands:
            continue
        cands.sort(reverse=True)
        k = cands[0][1]
        bld(k, i, j)
        a, b = HOUSES[k]
        for jj in range(j, j + b):
            for ii in range(i, i + a):
                placed_kind[(ii, jj)] = k


fill_blocks()

# ================================================================ spots for the scripts (grid points)
spots.update({
    'start71': [26.5, 63.5],      # 7.1: the landing by the Neorion, outside the walls
    'walls71': [17.5, 62.5],      # 7.1: THE GREAT WALLS, before the towers of the Eugenius gate
    'roofs71': [36.5, 63.5],      # 7.1: THE CITY OF ROOFS, from the quay
    'watson': [66.5, 62.5],       # 7.4: Watson beside him at the landing
    'courtyard': [42.5, 48.5],    # 7.4: NIKETAS'S COURTYARD (inside the gate)
    # 7.8: the oath at the Sphorakion crossroads outside the gate ('9'), where the street meets lane
    # A: everyone within 5 of the player's gx - gy (the narrowest view), the pilgrims by the houses.
    'oath': {
        'venetian': [46.4, 51.4], 'family': [46.9, 52.3],          # leaving down the street
        'jack': [46.6, 50.2], 'girl': [47.0, 50.6], 'jackTo': [50.5, 49.35],   # to a house front on the lane
        'girlBack': [47.4, 52.5],                                   # back to her family
        'p1': [48.5, 52.3], 'p2': [51.5, 51.4],                     # pilgrims by the houses
        'player': [50.8, 51.3], 'stand': [48.0, 50.6],
    },
    # 7.9: the morning after at the same crossroads, the lamp in the street outside the gate.
    'lamp': {'start': [49.5, 50.5], 'conf': [50.5, 51.4], 'lamp': [46.5, 49.5]},
})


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
report = {
    'walkable': len(walk),
    'reachable': len(walk) - len(unreach),
    'unreachable': unreach[:40],
    'buildings': len(buildings),
    'kinds': {k: sum(1 for b in buildings if b['kind'] == k) for k in sorted(set(b['kind'] for b in buildings))},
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
print(json.dumps(report, indent=1))
