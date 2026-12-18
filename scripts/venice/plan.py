"""Level 3's three stages, laid out on real Venice and the Lido of 1202 (docs/VENICE.md).

    python3 -I scripts/venice/plan.py OUT [--render] [--root DIR]

writes into the folder OUT (made if missing; never into the repository unless you name it):
<key>.txt (rows with rulers), <key>.json (rows, buildings, markers, places, and the spots, lines and
lines spoken that the Venice plan's tests check: test_venice_plan.gd, on the data), floor_<key>.json
(the floor designs), report.json (every check), and with --render <key>_plan.png and <key>_iso.png
(needs PIL). The building kinds are in catalogue.py; the stage model and the checks in vplan.py. It
reads the repository only: the ch03_venice frames of godot/art/environment-ink-vibrant/manifest.json
(the floor designs name only frames that exist; `--root DIR` reads DIR/godot/art instead, a copy the art
importer writes) and godot/data/tools.json (vplan.py checks its copy of the legend against it). The
Lido's pitches are drawn as sand until every edge mask their design needs has a pitch frame
(`pitch_ready`: the brief's essential floorArt_pitch_* frames delivered), then as pitch.
scripts/venice/write.py writes the result into the game's data (godot/data/maps/, plans/venice.json)
and the floor designs into both banks' manifests (docs/VENICE.md).

Compass (San Marco and the church): north = -i, east = -j (a real map turned 45 degrees
anticlockwise on screen: north up-left, east up-right, south down-right, west down-left), so the
faces the iso view shows are the SOUTH (+i, shaded) and WEST (+j, lit) faces. Lido: the same
handedness turned 28 degrees clockwise: -i = NNE (the island's axis, San Nicolo and the port at the
up-left end), -j = ESE (the Adriatic, up-right), +j = WNW (the lagoon and the landing, down-left,
lit), +i = SSW (shaded).

Map data (the real anchors, listed in docs/VENICE.md) (c) OpenStreetMap contributors (ODbL).
"""
from __future__ import annotations
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vplan import (CAT, Kind, Line, Say, Spot, Stage, check, floor_design, pieces, render_iso, render_plan,
                   route_fades, ruler_rows)
import catalogue  # noqa: F401  (fills CAT)

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
OUT = ''

# ================================================================================= house packer
TALL_FOOT = [(3, 3), (4, 2), (2, 4), (3, 2), (2, 3), (2, 2)]
LOW_FOOT = [(3, 3), (3, 2), (2, 3), (2, 2), (2, 1), (1, 2), (1, 1)]


def variants(prefix, a, b):
    return sorted(k for k, v in CAT.items() if v.family == f'{prefix}{a}x{b}')


def hides_walk(st: Stage, k: Kind, i0, j0):
    """Would this drawing cover walkable ground up-screen of it (its column rectangles over a tile
    centre's player box, drawn after it)? Then the house must be low."""
    for gx_, gy_, x0, x1, ax, ay in pieces(i0, j0, k):
        sx, sy = (gx_ - gy_) * 16, (gx_ + gy_) * 8
        fx, fy, fw, fh = sx - ax, sy - ay, x1 - x0, k.h
        for j in range(j0 - 12, j0 + k.b + 1):
            for i in range(i0 - 12, i0 + k.a + 1):
                if not st.walkable(i, j):
                    continue
                x, y = i + 0.5, j + 0.5
                if x + y >= gx_ + gy_:
                    continue
                px, py = (x - y) * 16, (x + y) * 8
                w = min(fx + fw, px + 10) - max(fx, px - 10)
                h = min(fy + fh, py + 2) - max(fy, py - 28)
                if w >= 8 and h > 6:
                    return True
    return False


def pack_houses(st: Stage, seed=1, skip=(), reach=99):
    """Covers the '%' tiles near walkable ground (not under a building) with house kinds: tall where
    nothing walkable lies behind them on screen, low (yard walls, sheds, boat-houses) where something
    does. Big footprints first, the order and the variant shuffled by place (no endless repeats)."""
    taken = set(st._under)
    n = 0
    for j in range(st.H):
        for i in range(st.W):
            if st.grid[j][i] != '%' or (i, j) in taken or (i, j) in skip or not st.near_walkable(i, j, reach):
                continue
            r_ = ((i * 73856093) ^ (j * 19349663) ^ (seed * 83492791)) % 997
            done = False
            for pool, prefix in ((TALL_FOOT, 'vh'), (LOW_FOOT, 'vl')):
                if prefix == 'vh':
                    big, small = pool[:3], pool[3:]
                    pool = big[r_ % 3:] + big[:r_ % 3] + small[r_ % 3:] + small[:r_ % 3]
                for (a, b) in pool:
                    tiles = [(ii, jj) for jj in range(j, j + b) for ii in range(i, i + a)]
                    if any(not (0 <= ii < st.W and 0 <= jj < st.H) or st.grid[jj][ii] != '%' or (ii, jj) in taken or (ii, jj) in skip for ii, jj in tiles):
                        continue
                    vs = variants(prefix, a, b)
                    key = vs[(r_ // 7) % len(vs)]
                    if prefix == 'vh' and hides_walk(st, CAT[key], i, j):
                        continue
                    if prefix == 'vl' and hides_walk(st, CAT[key], i, j):
                        # even the low kind covers a walk: take the lowest variant of the footprint
                        key = min(vs, key=lambda k: CAT[k].height)
                    st.bld(key, i, j, 'packed')
                    taken.update(tiles)
                    done = True
                    n += 1
                    break
                if done:
                    break
    return n


def _narrow_near(st: Stage, i0, j0, r=5):
    """The tiles in a window that sit in a run of 1 or 2 open tiles between two solids (check()'s rule)."""
    out = set()
    for j in range(j0 - r, j0 + r + 1):
        for i in range(i0 - r, i0 + r + 1):
            if not st.walkable(i, j):
                continue
            for di, dj in ((1, 0), (0, 1)):
                n, ends = 1, []
                for s_ in (1, -1):
                    x, y = i + s_ * di, j + s_ * dj
                    while st.walkable(x, y):
                        n += 1; x += s_ * di; y += s_ * dj
                    ends.append(0 <= x < st.W and 0 <= y < st.H)
                if n < 3 and all(ends):
                    out.add((i, j))
    return out


def try_prop(st: Stage, i, j, ch):
    """Places a prop only if it makes no new narrow run (the room rule)."""
    before = _narrow_near(st, i, j)
    old = st.grid[j][i]
    st.set(i, j, ch)
    if _narrow_near(st, i, j) - before:
        st.grid[j][i] = old
        return False
    return True


# ============================================================================ stage 1: venice
RII = (("RIO DELL'ARSENALE", 5, 8), ('RIO DE LA PIETA', 15, 0), ('RIO DEI GRECI', 21, 0),
       ('RIO DEL VIN', 35, 0), ('RIO DI PALAZZO', 42, 0))
PIERS = {'E0': 1, 'E1': 10, 'E2': 28, 'M1': 47, 'M2': 56, 'M3': 64, 'M4': 70}


def venice() -> Stage:
    """San Marco and the Castello shore, 40 x 78 (i = south, j = west). Scale: about 13 m a tile on
    San Marco (the Basilica and the palace 6 tiles for 92 m), 8-9 m on the Piazza (18 tiles for its
    1202 length of about 160 m), about 18 m along the Castello shore (the Rio di Palazzo to the Rio
    dell'Arsenale, 750 m, in 37 tiles), the order and sides of every place kept (OSM, section 1.2)."""
    st = Stage('venice', 40, 78, ':', note='San Marco and the Castello shore')
    W, H = st.W, st.H
    st.region('BACINO DI SAN MARCO', 24, W, 0, H, '~')
    st.region('RIVA', 19, 24, 0, 42, ':')
    st.region('MOLO', 19, 24, 44, 75, ':')
    for name, j0, i0 in RII:
        st.region(name, i0, 24, j0, j0 + 2, '~')
    st.rect(14, 24, 75, H, '~')                               # the Grand Canal's mouth past the Molo
    for name, j0, i0 in RII:                                  # flat timber bridges on the riva
        st.rect(20, 23, j0, j0 + 2, '^')
    # --- the Arsenale (up-right): its water gate at the head of the rio, the slips' roofs behind
    st.bld('arsenaleGate', 4, 4)
    st.bld('arsenaleShed', 0, 4)
    # --- the squero on the rio's west bank, Campo Bragora NW of its church
    st.region('SQUERO', 14, 19, 7, 14, '=')
    st.bld('vHullOnStocks', 14, 7)
    st.region('CAMPO BRAGORA', 5, 14, 11, 15, ':')
    st.rect(5, 9, 8, 11, ':')                                 # the campo along the church's north side
    st.bld('bragora', 9, 8)
    # --- the inner calle west over the Pieta and the Greci, along San Zaccaria's south flank
    st.region('CALLE', 9, 12, 15, 27, ':')
    for j0 in (15, 21):
        st.rect(9, 12, j0, j0 + 2, '^')
    st.bld('sanZaccaria', 6, 23)
    st.region('CAMPO S. ZACCARIA', 5, 13, 27, 31, ':')
    st.region('SOTOPORTEGO', 13, 19, 28, 31, ':')
    st.region('CAMPO S. PROVOLO', 1, 8, 31, 35, ':')
    st.rect(2, 5, 35, 37, '^')                                # bridge over the Rio del Vin
    st.region('CALLE DE LA CANONICA', 2, 5, 37, 42, ':')
    st.rect(2, 5, 42, 44, '^')                                # Ponte della Canonica
    # --- San Marco
    st.region("CANONS' YARD", 1, 7, 44, 56, ':')
    st.bld('sanMarcoCanonica', 7, 44)
    st.bld('sanMarco', 7, 47)
    st.bld('palazzoDucale', 13, 44)
    st.region('PIAZZETTA', 13, 19, 50, 54, ':')
    st.region('PIAZZA SAN MARCO', 7, 14, 53, 63, ':')
    st.rect(7, 13, 63, 71, ':')                               # the square narrows to the west (south edge LIKELY)
    st.bld('sanMarcoCampanile', 14, 54)
    for j0 in (56, 60, 64):
        st.bld('procuratia', 3, j0)
    st.bld('procuratiaEnd', 3, 68)
    st.bld('sanGeminiano', 7, 71)
    st.bld('ospizioOrseolo', 14, 56)
    st.bld('ospizioOrseolo', 14, 61)
    st.region('BOCCA DI PIAZZA', 13, 19, 66, 69, ':')
    # --- piers (timber, 3 wide, 4 long) and the fleet (plain: summer 1202)
    for name, j0 in PIERS.items():
        st.rect(24, 28, j0, j0 + 3, '^')
    st.bld('vTransportI', 24, 45)                            # beside M1
    st.bld('vGalleyI', 24, 52)                               # beside M2, two moored side by side, water
    st.bld('vGalleyI', 24, 55)                               # between them (a drawn hull is wider than its tile)
    st.bld('vRoundShipI', 24, 62)                            # beside M3
    st.bld('vRoundShipI', 31, 50)                            # at anchor
    st.bld('vTransportI', 31, 38)
    st.bld('vGalleyI', 30, 68)
    st.bld('vTransportI', 32, 26)
    st.bld('vGalleyI', 31, 18)
    st.bld('vBargeI', 24, 6)                                  # a barge at the Arsenale rio's mouth
    for (gi, gj) in ((36, 4), (38, 14), (36, 33), (37, 58), (36, 74)):
        st.set(gi, gj, 'G')
    # --- props
    for (i, j) in ((8, 14), (10, 30), (7, 34), (1, 50), (10, 60)):
        assert try_prop(st, i, j, 'F'), (i, j)                # wellheads: the campi, the canons' yard, the Piazza
    for (i, j) in ((23, 0), (23, 4), (23, 9), (23, 13), (23, 27), (23, 31), (23, 18), (23, 24)):
        try_prop(st, i, j, 'P')                               # mooring posts at the empty berths
    for (i, j) in ((19, 57), (19, 62), (19, 59)):
        try_prop(st, i, j, 'M')                               # stalls against the hospice on the Molo
    for (i, j) in ((10, 56), (10, 64), (11, 68)):
        try_prop(st, i, j, 'M')                               # the Piazza's market
    for (i, j) in ((18, 7), (14, 12), (18, 8)):
        try_prop(st, i, j, 'X')                               # timber in the squero
    # --- markers (S and '2' must stay: tests/tiledImport.test.ts)
    st.mark('S', 21, 9)
    st.mark('1', 26, PIERS['M1'] + 1)                         # THE HORSE TRANSPORTS
    st.mark('2', 26, PIERS['M2'] + 1)                         # THE GALLEYS
    st.mark('3', 26, PIERS['M3'] + 1)                         # THE GREAT SHIPS
    st.mark('8', 26, PIERS['M4'] + 1)                         # the pulley (One-Dog Band) on the landing pier
    st.mark('4', 26, PIERS['E2'] + 1)                         # AN EMPTY BERTH
    st.mark('5', 26, PIERS['E1'] + 1)                         # ANOTHER EMPTY BERTH
    st.mark('6', 26, PIERS['E0'] + 1)                         # EMPTY, EMPTY, EMPTY
    st.mark('7', 20, 52)                                      # the Molo at the Piazzetta's foot: Pierre's walk ends
    sx, sy = st.marker('S')
    st.place('PIERRE', sx - 0.8, sy - 0.6)
    lead = [(17.5, 11.0), (12.0, 12.5), (10.5, 15.5), (10.5, 25.5), (10.0, 28.5), (4.5, 32.5), (3.5, 47.5),
            (5.5, 54.0), (10.5, 54.5), (13.5, 53.5), (17.5, 51.5)]
    for k, (x, y) in enumerate(lead):
        st.place(f'LEAD{k}', x, y)
    st.lines.append(Line('3.1 Pierre leads (followLeader)', 'man', ['PIERRE'] + [f'LEAD{k}' for k in range(len(lead))] + ['7']))
    st.lines.append(Line('3.1 Pierre leads (dog radius)', 'dog', ['PIERRE'] + [f'LEAD{k}' for k in range(len(lead))] + ['7']))
    for m, who in (('S', 'dog'), ('1', 'pickup'), ('2', 'pickup'), ('3', 'pickup'), ('4', 'pickup'), ('5', 'pickup'),
                   ('6', 'pickup'), ('7', 'dog'), ('8', 'pickup')):
        x, y = st.marker(m)
        st.spots.append(Spot(m, x, y, who))
    st.spots.append(Spot('PIERRE', *st.places['PIERRE'], 'dog'))
    st.says.append(Say('3.1', 'sbrimbrulon', 'PIERRE', 'S', 'STAY BEHIND ME, LITTLE ONE...'))
    pack_houses(st, seed=3)
    return st


# ============================================================================ stage 2: stMarks
def stmarks() -> Stage:
    """Inside the Basilica, 22 x 26 (north = -i, east = -j: the apse up-right, the west door at the
    bottom left, the crossing in the middle). Walls up-screen tall (gold mosaic), down-screen cut to a
    stub (a doll's-house cut). Every line of 3.3 and 3.4 is said within 5 h-units of the player."""
    st = Stage('stMarks', 22, 26, ':', apron='%', note='inside San Marco')
    W, H = st.W, st.H
    st.rect(0, W, 0, H, '%')
    st.region('NAVE AND CROSSING', 2, 20, 2, 24, ':')
    st.rect(8, 14, 2, 3, '%')                          # the apse's third row
    for i0 in (0, 4, 14, 18):
        st.bld('smWallE', i0, 0)
    st.bld('smApse', 8, 0)
    for j0 in (2, 6, 10, 14, 18, 22):
        st.bld('smWallN', 0, j0)
        st.bld('smCutS', 20, j0)
    st.bld('smCutW', 2, 24)
    st.bld('smCutW', 6, 24)
    st.rect(10, 13, 24, 26, ':')                       # the west door
    st.bld('smCutW', 13, 24)
    st.bld('smCutW3', 17, 24)
    st.region('PRESBYTERY', 2, 20, 2, 7)
    st.bld('smCiborium', 10, 3)
    st.bld('smScreen', 5, 7)
    st.bld('smScreen', 13, 7)
    for (i0, j0) in ((6, 13), (6, 19)):
        st.bld('smPier', i0, j0)                       # the north piers of the crossing, whole
    for (i0, j0) in ((15, 13), (15, 19)):
        st.bld('smPierCut', i0, j0)                    # the south ones cut like the south wall
    st.bld('smAmbo', 18, 8)                            # against the south wall, past the screen's end (not in front of it)
    # The tableau of 3.3 (tests/venicePlan.test.ts): a man is three times a dog's height and fades
    # for the player only, so no man stands in front of the marshal ('7') or the Doge ('0', 3.4)
    # covering him; and no man stands in front of another, covering him (World.hidesSpot, the
    # measured box of a 120 px man: at the same depth two men stand 5 h-units apart, 2.5 when 8
    # rows of depth part them). So the people stand round the crossing, not in a block: one in the
    # nave beside the dogs' lane (CROWD0, the first moved, the nearest), one in the north transept,
    # one by the presbytery's north side, two down the nave toward the west door; the two envoys
    # kneel either side of THE FRONT ('2'); the cantor below the ambo ('4'). Every one within 5
    # h-units of '2'. The dogs keep their lane from S up to '2'.
    st.mark('S', 12, 14)                               # the crossing: 3.3's start
    st.mark('2', 10, 9)                                # THE FRONT: he kneels (3.3), stands (3.4)
    st.mark('7', 12, 10)                               # the marshal at the head of the envoys, off S's way to '2'
    st.mark('4', 17, 11)                               # the cantor (the noise) below the ambo (3.3)
    st.mark('0', 15, 10)                               # the Doge at the ambo's foot (3.4)
    crowd = [(10.5, 14.5), (3.5, 7.5), (6.0, 4.0), (18.5, 18.0), (18.0, 22.0)]
    for k, (x, y) in enumerate(crowd):
        st.place(f'CROWD{k}', x, y)                    # the Venetians (3.3, and 3.4's people)
    st.place('ENVOY1', 11.5, 7.0)                      # the two envoys, kneeling either side of '2'
    st.place('ENVOY2', 9.0, 9.5)
    for m in 'S7240':
        x, y = st.marker(m)
        man = m == '4'
        st.spots.append(Spot(m, x, y, 'man' if man else 'dog', scenes=('3.3',) if man else ()))
    for k in range(len(crowd)):
        st.spots.append(Spot(f'CROWD{k}', *st.places[f'CROWD{k}'], 'man', scenes=('3.3', '3.4')))
    st.spots.append(Spot('ENVOY1', *st.places['ENVOY1'], 'man', scenes=('3.3',)))
    st.spots.append(Spot('ENVOY2', *st.places['ENVOY2'], 'man', scenes=('3.3',)))
    for k in range(2):
        st.says.append(Say('3.3', 'marshal', '7', 'S' if k == 0 else '2', ['I WAS AT THE FRONT... TAKE MY PLACE.', 'THAT IS HOW IT WAS...'][k]))
    for k in range(len(crowd)):
        st.says.append(Say('3.3', f'crowd {k} (SOB! YES!)', f'CROWD{k}', '2'))
    st.says.append(Say('3.3', 'cantor (the noise)', '4', '2'))
    st.says.append(Say('3.4', 'doge', '0', '2', 'I AM OLD AND I CANNOT SEE...'))
    return st


# ============================================================================== stage 3: lido
def lido():
    """The north end of the Lido in 1202, 72 x 44. Across (j) about 15 m a tile: the island's 1202
    width of about 450 m is j 4-33 (CONJECTURE: narrower than today's, which grew after the
    19th-century jetties). Along (i) about 20 m a tile in the camp (i 24-68, 900 m); the stretch from
    the church to the port inlet (i 6-12) is compressed about 4:1 (the church stands 1.1 km from
    today's tip; the 1202 tip was nearer, by how much is CONJECTURE), so that the port, the precinct
    and the camp are one walk."""
    st = Stage('lido', 72, 44, '-', fill='-', note='the Lido: San Nicolo and the camp')
    W, H = st.W, st.H
    st.region('ADRIATIC', 0, W, 0, 4, '~')
    st.region('LAGOON', 0, W, 34, H, '~')
    st.region('PORTO DI SAN NICOLO', 0, 6, 0, H, '~')
    # The island narrows to its tip at the port (OSM: the Lido's Adriatic shore runs NNE-SSW and
    # bends in toward the lagoon at San Nicolo; its 1202 line is CONJECTURE): the beach's edge runs
    # obliquely from j 4 (i 40 and beyond) to j 9 at the tip, the dunes behind it down to j 10, the
    # tip rounded on both shores.
    shore = {i: 4 + (max(0, 40 - i) * 5 + 17) // 34 for i in range(W)}
    for i in range(6, 69):
        st.rect(i, i + 1, 4, shore[i], '~')
        st.rect(i, i + 1, shore[i], shore[i] + 3, '-')
        st.rect(i, i + 1, shore[i] + 3, 11, ',')
    st.region('BEACH', 6, 69, 4, 7)
    st.region('DUNES', 6, 69, 7, 11)
    for i in range(8, 69, 5):
        for (ii, jj) in ((i, 9), (i + 1, 8), (i + 2, 10)):
            if st.get(ii, jj) == ',':
                st.set(ii, jj, '-')
    for j in range(4, 34):
        # (not beside the precinct's north-west corner, rows 12-13: three tiles of shore there)
        tip = 6 if 12 <= j <= 13 else 6 + max(0, (abs(j - 20) - 5) // 2)
        st.rect(6, tip, j, j + 1, '~')
    st.region('THICKET', 69, W, 4, 34, '#')
    st.region('SAN NICOLO', 9, 23, 13, 34)
    st.rect(9, 23, 13, 31, '.')
    st.bld('sanNicoloMonastery', 9, 19)
    st.bld('sanNicolo', 13, 20)
    st.bld('sanNicoloCampanile', 16, 23)
    for (i, j) in ((10, 13), (18, 13), (19, 16), (13, 16)):
        st.set(i, j, 'T')
    for (i, j) in ((10, 28), (11, 28), (10, 29), (11, 29)):
        st.set(i, j, 'V')
    st.set(19, 27, 'F')
    for j in range(12, 34):
        if j not in (17, 18, 19, 27, 28, 29):
            st.set(23, j, '%')
    for i in range(9, 24):
        if i not in (14, 15, 16):
            st.set(i, 12, '%')
    st.rect(13, 16, 31, 39, '^')
    st.region('MAIN ROAD', 24, 69, 27, 30, '=')
    st.rect(6, 9, 27, 30, '=')
    for i0 in (24, 37, 50, 63):
        st.rect(i0, i0 + 3, 11, 34, '=')
    st.region('DUNE PATH', 24, 69, 11, 13, '=')
    st.region("LORDS' QUARTER", 27, 37, 13, 27)
    st.bld('vPavilionA', 28, 14)
    st.bld('vPavilionB', 33, 14)
    st.bld('vPavilionB', 28, 19)
    st.bld('vCouncilAwning', 33, 19)
    st.bld('vPavilionA', 28, 24)
    st.bld('vPavilionA', 30, 25)
    st.bld('vBannerRed', 31, 13)
    tents, pitches = [], []
    for (i0, i1, name) in ((40, 50, 'BATTALION (CHAMPAGNE)'), (53, 63, 'BATTALION (BLOIS)'), (66, 69, 'EMPTY PITCHES')):
        st.region(name, i0, i1, 13, 27)
        pitches.append((i0, i1, 13, 27))
        if name == 'EMPTY PITCHES':
            continue
        for j in (14, 18, 22):
            for i in range(i0, i1, 4):
                if (i * 5 + j * 3) % 7 == 0:
                    continue
                st.set(i, j, 'N'); tents.append((i, j))
        # each battalion's banner at the lane's foot, not on the screen column of a tent behind it
        # (a pole that meets a tent's door reads as a parasol)
        st.bld('vBannerBlue' if i0 == 40 else 'vBannerGreen', i0 + (4 if i0 == 40 else 6), 26)
    st.region("PILGRIMS' TENTS", 27, 37, 30, 34)
    pitches.append((27, 37, 30, 34))
    for i in (28, 32, 36):
        st.set(i, 30, 'N'); tents.append((i, 30))
    st.region('LANDING', 40, 50, 30, 34)
    st.bld('vLandingShed', 47, 32)
    st.rect(43, 46, 34, 41, '^')                    # the main jetty
    st.set(42, 37, '^')                             # the gangplank stub toward the Doge's galley
    st.region('VENETIAN MARKET', 53, 63, 30, 34)
    st.bld('vMarketBooth', 53, 32)
    for (i, j) in ((61, 33), (62, 33)):
        st.set(i, j, 'M')
    st.rect(57, 60, 34, 39, '^')                    # the boats' jetty
    st.rect(30, 33, 34, 38, '^')                    # the lords' jetty
    st.bld('vDogeGalleyJ', 41, 35)
    st.bld('vBargeJ', 56, 35)
    st.bld('vBargeJ', 29, 35)
    st.bld('vTransportJ', 49, 38)                  # clear of the gangplank stub's view
    st.bld('vRoundShipJ', 63, 37)
    st.bld('vGalleyJ', 36, 37)
    for (gi, gj) in ((20, 41), (55, 42), (70, 41), (8, 39)):  # ships at anchor, clear of the moored ones
        st.set(gi, gj, 'G')
    for (i, j) in ((40, 33), (41, 33)):
        st.set(i, j, 'X')
    st.mark('S', 44, 32)                              # the landing at the main jetty's root
    st.mark('0', 46, 30)                              # Pierre beside the player at S
    st.mark('7', 42, 37)                              # the gangplank stub (3.4), water at j-1 and j+1
    st.mark('9', 58, 30)                              # the bread seller at the market (3.4)
    st.mark('8', 35, 22)                              # the council: where he listens (3.4)
    return st, tents, pitches


def lido_script_points(st: Stage, tents):
    st.place('MARSHAL', 42.5, 30.8)                  # where he stands; the hand-over ends in front of him, at S (bug 1)
    picks = [(44, 22), (44, 18), (40, 14), (53, 14), (61, 18), (57, 22)]
    for m, (i, j) in zip('123456', picks):
        assert (i, j) in tents, (i, j)
        st.mark(m, i + 1, j + 1)
    for k, (x, y) in enumerate(((30.5, 16.8), (35.5, 16.8), (30.8, 21.8), (28.5, 26.6), (32.7, 26.3))):
        st.place(f'LORD{k}', x, y)
    # 3.2's errand starts before San Nicolo's front (its kit hides at the tip of the market's jetty,
    # probe/errands.mts); 3.4's at the market (its kit hides on the beach at the NNE end): the two hideouts lie far apart (tests/forage.test.ts).
    st.place('NICOLO', 14.5, 26.5)
    st.place('PIERRE_NICOLO', 16.0, 27.2)
    st.place('MARKET', 60.5, 31.5)                    # 3.4's errand and the follow start: within 3 of '9'
    st.place('PIERRE_MARKET', 61.8, 30.4)
    st.place('SEL0', 57.5, 28.5)
    st.place('SEL1', 38.5, 28.5)
    st.place('SEL2', 38.5, 22.5)
    st.place('COUNCIL_DOGE', 34.0, 22.3)
    st.place('COUNCIL_MARSHAL', 32.6, 22.8)
    st.place('GUARD_A', 51.5, 30.5)                   # a short beat across the shore lane, off the road
    st.place('GUARD_B', 51.5, 32.5)
    st.place('SELLER_AWAY', 45.5, 28.5)                # off along the road, not in front of the council
    st.lines.append(Line('3.4 the seller (followLeader)', 'man', ['9', 'SEL0', 'SEL1', 'SEL2', '8']))
    st.lines.append(Line('3.4 the seller leaves (goto)', 'man', ['8', 'SELLER_AWAY']))
    st.lines.append(Line('3.4 the guard (patrol)', 'man', ['GUARD_A', 'GUARD_B']))
    for m, who in (('S', 'dog'), ('0', 'dog'), ('1', 'pickup'), ('2', 'pickup'), ('3', 'pickup'), ('4', 'pickup'),
                   ('5', 'pickup'), ('6', 'pickup'), ('7', 'threshold'), ('8', 'dog'), ('9', 'man')):
        x, y = st.marker(m)
        st.spots.append(Spot(m, x, y, who, scenes=('3.4',) if m == '9' else ()))
    for n, who in (('MARSHAL', 'dog'), ('COUNCIL_DOGE', 'dog'), ('COUNCIL_MARSHAL', 'dog'), ('GUARD_A', 'man'),
                   ('GUARD_B', 'man'), ('SEL0', 'man'), ('SEL1', 'man'), ('SEL2', 'man'), ('SELLER_AWAY', 'man'),
                   ('NICOLO', 'dog'), ('PIERRE_NICOLO', 'dog'), ('MARKET', 'dog'), ('PIERRE_MARKET', 'dog')):
        # the men who stand (not the seller's waypoints, passed before the council sits)
        stands = n in ('GUARD_A', 'GUARD_B', 'SELLER_AWAY')
        st.spots.append(Spot(n, *st.places[n], who, scenes=('3.4',) if stands else ()))
    for k in range(5):
        st.spots.append(Spot(f'LORD{k}', *st.places[f'LORD{k}'], 'pickup'))
    # every line said by somebody standing on the island, with the player where the script has him
    for t in ('I SIGNED IT MYSELF...', 'A MARK IS NOT A COIN...', 'THE WHOLE ARMY DID NOT COME...'):
        st.says.append(Say('3.2', 'marshal', 'MARSHAL', 'S', t))
    st.says.append(Say('3.2', 'marshal', 'MARSHAL', 'S', 'SIX TENTS... (after SHOW THE MARSHAL THE BOWL)'))
    st.says.append(Say('3.2', 'sbrimbrulon', 'PIERRE_NICOLO', 'NICOLO', 'THE DOGE HAS MEN ON THE ISLAND...'))
    st.says.append(Say('3.2', 'sbrimbrulon', '0', 'S', 'A FULL BOWL... (after the card, Pierre beside him)'))
    st.says.append(Say('3.2', 'marshal', 'MARSHAL', 'S', 'AGAIN. THIS TIME THE GREAT LORDS...'))
    st.says.append(Say('3.2', 'marshal', 'MARSHAL', 'S', 'THIRTY-FOUR THOUSAND... (after the hand-over)'))
    st.says.append(Say('3.2', 'marshal', 'MARSHAL', 'S', 'THEN ONE OF US IS WRONG... (after the hand-over)'))
    for t in ('YOU ORDERED SHIPS...', 'AND UNTIL YOU PAY...'):
        st.says.append(Say('3.4', 'doge', 'MARSHAL', 'S', t))
    st.says.append(Say('3.4', 'sbrimbrulon', 'PIERRE_MARKET', 'MARKET', 'THE DOGE SAYS NO BREAD...'))
    st.says.append(Say('3.4', 'sbrimbrulon', 'PIERRE_MARKET', 'MARKET', 'HALF A LOAF TODAY... (after the errand, set back at MARKET)'))
    st.says.append(Say('3.4', 'council (overheard at 8)', '8', (36.5, 23.5), '...ZARA...'))
    st.says.append(Say('3.4', 'council (the Doge under the awning)', 'COUNCIL_DOGE', (36.5, 23.5)))
    st.says.append(Say('3.4', 'council (the marshal under the awning)', 'COUNCIL_MARSHAL', (36.5, 23.5)))


def guard_cone(st: Stage, seller_path, at, face, rng=3.0, half=0.5):
    """Which of the seller's path points the guard's sight cone covers from `at` facing `face`."""
    fx, fy = face
    inside = []
    for (x, y) in seller_path:
        dx, dy = x - at[0], y - at[1]
        d = math.hypot(dx, dy)
        if 0 < d <= rng and math.acos(max(-1, min(1, (dx * fx + dy * fy) / d))) <= half:
            inside.append((round(x, 2), round(y, 2)))
    return inside


# ================================================================================== floor designs
def venice_material(st):
    campi = [(5, 14, 11, 15), (5, 9, 8, 11), (5, 13, 27, 31), (1, 8, 31, 35)]
    wells = [(i, j) for j in range(st.H) for i in range(st.W) if st.grid[j][i] == 'F']

    def m(i, j, ch, g):
        if g == 'dock':
            return 'planks'
        if g == 'path':
            return 'earth'                       # the squero
        if ch == 'F':
            return 'flagstone'                   # the wellhead's stone step
        if any(abs(i - a) <= 1 and abs(j - b) <= 1 for a, b in wells) and any(i0 <= i < i1 and j0 <= j < j1 for i0, i1, j0, j1 in campi):
            return 'meadow'                      # the grass round a campo's well
        if any(i0 <= i < i1 and j0 <= j < j1 for i0, i1, j0, j1 in campi):
            return 'earth'                       # the campi were unpaved in 1202
        if 19 <= i <= 23:
            return 'quay'                        # the riva and the Molo
        if (7 <= i <= 13 and 53 <= j <= 70) or (13 <= i <= 18 and 50 <= j <= 53):
            return 'brick'                       # the Piazza and the Piazzetta (herringbone, LIKELY)
        return 'cobble'                          # calli, the sotoportego, the canons' yard
    return m


def stmarks_material(st):
    def m(i, j, ch, g):
        return 'marble' if j <= 6 else 'mosaic'
    return m


def lido_material(st, pitches, pitch_as):
    garden = (9, 23, 13, 31)

    def m(i, j, ch, g):
        if g == 'dock' or ch == '7':
            return 'planks'
        if ch in 'FVT' or g == 'grass':
            return 'meadow' if garden[0] <= i < garden[1] and garden[2] <= j < garden[3] else None
        if g == 'path':
            return 'earth'
        if any(i0 <= i < i1 and j0 <= j < j1 for i0, i1, j0, j1 in pitches):
            return pitch_as                      # 'sand' until the pitch frames are delivered, then 'pitch'
        return 'sand'
    return m


def pitch_ready(li, pitches, frames):
    """True once the Lido's pitches can be drawn as pitch: every edge mask their design asks has a
    floorArt_pitch_<phase>_<edges> frame of some phase (the carry rule's exact match; the brief's
    essential pitch frames), so no pitch tile is approximated."""
    allnames = {f'floorArt_pitch_{p}_{e}' for p in range(4) for e in range(16)}
    d, _, _, _ = floor_design(li, lido_material(li, pitches, 'pitch'), frames | allnames)
    edges = {int(f.split('_')[3]) for f in d['tiles'].values() if '_pitch_' in f}
    return bool(edges) and all(any(f'floorArt_pitch_{p}_{e}' in frames for p in range(4)) for e in edges)


def plain(v):
    """A spot's, line's or said line's data as JSON (points as [x, y], names as they are)."""
    return [round(v[0], 3), round(v[1], 3)] if isinstance(v, tuple) else v


if __name__ == '__main__':
    argv = sys.argv[1:]
    root = REPO
    if '--root' in argv:
        k = argv.index('--root')
        root = os.path.abspath(argv[k + 1])
        del argv[k:k + 2]
    args = [a for a in argv if not a.startswith('--')]
    if len(args) != 1:
        sys.exit('usage: python3 -I scripts/venice/plan.py OUT [--render] [--root DIR]')
    OUT = os.path.abspath(args[0])
    os.makedirs(OUT, exist_ok=True)
    render = '--render' in argv
    manifest = json.load(open(os.path.join(root, 'godot', 'art', 'environment-ink-vibrant', 'manifest.json')))
    frames = set(manifest['zones']['ch03_venice']['frames'])
    stages = []
    v = venice(); stages.append(v)
    s = stmarks(); stages.append(s)
    li, tents, pitches = lido(); lido_script_points(li, tents); stages.append(li)
    report = {}
    for st in stages:
        rep = check(st)
        report[st.key] = rep
        with open(os.path.join(OUT, st.key + '.txt'), 'w') as f:
            f.write(ruler_rows(st) + '\n')
        with open(os.path.join(OUT, st.key + '.json'), 'w') as f:
            json.dump({'key': st.key, 'theme': st.theme, 'base': st.base, 'apron': st.apron, 'rows': st.rows(),
                       'buildings': [{'kind': p.kind, 'i': p.i, 'j': p.j} for p in st.buildings],
                       'places': st.places, 'markers': st.markers(),
                       'spots': [{'name': x.name, 'who': x.who, 'clear': x.clear, 'scenes': list(x.scenes)} for x in st.spots],
                       'lines': [{'name': x.name, 'who': x.who, 'points': [plain(p) for p in x.points]} for x in st.lines],
                       'says': [{'scene': x.scene, 'speaker': x.speaker, 'at': plain(x.at), 'player': plain(x.player), 'text': x.text} for x in st.says]},
                      f, indent=1)
        if render:
            render_plan(st, os.path.join(OUT, st.key + '_plan.png'))
            render_iso(st, os.path.join(OUT, st.key + '_iso.png'))
    # floor designs: existing frames only (the pitches drawn as sand until pitch_ready); the pitch
    # frames the lido design calls for once delivered (every name the rule asks, exact)
    floors = {}
    pitch_as = 'pitch' if pitch_ready(li, pitches, frames) else 'sand'
    for st, fn in ((v, venice_material(v)), (s, stmarks_material(s)), (li, lido_material(li, pitches, pitch_as))):
        d, approx, missing, mat = floor_design(st, fn, frames)
        json.dump(d, open(os.path.join(OUT, f'floor_{st.key}.json'), 'w'), indent=0)
        used = sorted(set(d['tiles'].values()))
        floors[st.key] = {'tiles': len(d['tiles']), 'approximated': approx, 'missing': missing[:10], 'frames_used': used,
                          'materials': sorted({x for x in mat.values()})}
    allnames = {f'floorArt_pitch_{p}_{e}' for p in range(4) for e in range(16)}
    dp, _, _, matp = floor_design(li, lido_material(li, pitches, 'pitch'), frames | allnames)
    floors['pitch_frames'] = sorted({f for f in dp['tiles'].values() if '_pitch_' in f}, key=lambda n: tuple(int(x) for x in n.split('_')[2:]))
    floors['pitch_tiles'] = sum(1 for f in dp['tiles'].values() if '_pitch_' in f)
    floors['pitch_as'] = pitch_as
    report['floors'] = floors
    # 3.4's guard: the seller's path sampled every 0.5 tile, and what the cone covers at each end
    path = [li.pt(p) for p in ['9', 'SEL0', 'SEL1', 'SEL2', '8']]
    samples = []
    for a, b in zip(path, path[1:]):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.5))
        samples += [(a[0] + (b[0] - a[0]) * t / n, a[1] + (b[1] - a[1]) * t / n) for t in range(n)]
    ga, gb = li.places['GUARD_A'], li.places['GUARD_B']
    cone = {'at A facing the road (N)': guard_cone(li, samples, ga, (0, -1)), 'at A facing the shore (S)': guard_cone(li, samples, ga, (0, 1)),
            'at B facing the road (N)': guard_cone(li, samples, gb, (0, -1)), 'at B facing the shore (S)': guard_cone(li, samples, gb, (0, 1))}
    xs = [x for x, y in cone['at A facing the road (N)']]
    cone['covered stretch of the road at its worst'] = (min(xs), max(xs)) if xs else None
    report['guard'] = cone
    with open(os.path.join(OUT, 'report.json'), 'w') as f:
        json.dump(report, f, indent=1, default=str)
    for k, rep in report.items():
        if k in ('floors', 'guard'):
            continue
        print(k, rep['size'], 'walk', rep['walkable'], 'reach', rep['reachable'], 'unreach', rep['unreachable_count'],
              'narrow', len(rep['narrow']), rep['narrow'][:12], 'bare', rep['bare_wall'], 'wallBlocks', rep['wall_blocks'], 'bld', rep['buildings'],
              'treats', rep['treats'], 'far', rep['farthest'], 'dead', rep['dead_end_tiles'])
        print('   markers unreachable', rep['markers_unreachable'])
        for ln in rep['lines']:
            print('   line', ln['name'], 'clear' if ln['all_clear'] else 'BLOCKED', [(l['from'], l['to'], l['clear'], l['stuck_at']) for l in ln['legs'] if not l['clear']])
        for sp in rep['spots']:
            if not sp['ok']:
                print('   SPOT', sp['name'], sp['who'], sp['at'], 'walk', sp['walkable'], 'reach', sp['reach'], 'clear', sp['clearance'], '<', sp['want'], 'hidden', sp['hidden_by'])
        for sy in rep['says']:
            if not sy['ok']:
                print('   SAY OFF-SCREEN', sy)
        for a, b, d in rep['ships_touching']:
            print('   SHIPS DRAWN INTO EACH OTHER', a, b, 'at', d, 'tiles')
    print('floors', {k: (v['tiles'], v['approximated'], v['materials'], len(v['missing'])) for k, v in floors.items() if isinstance(v, dict)})
    print('pitch frames', len(floors['pitch_frames']), 'tiles', floors['pitch_tiles'], 'drawn as', pitch_as)
    print('guard', {k: (len(v) if isinstance(v, list) else v) for k, v in cone.items()})
