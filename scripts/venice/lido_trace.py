"""The modern Lido's outline near San Nicolo, traced into the `lido` stage's frame (docs/VENICE.md).

    python3 -I scripts/venice/lido_trace.py [METRES_A_TILE [I0 J0]]

prints the island as rows ('-' land, '~' water, 'N' San Nicolo) at 20 m a tile by default, in the
stage's frame: -i = bearing 28 deg (NNE, along the island), -j = bearing 118 deg (ESE, the sea
side), San Nicolo's church at (I0, J0) (13, 23 by default: where plan.py puts it). It reads only
osm/lido.json, the island's outline from OpenStreetMap (Nominatim's polygon of the relation "Isola
del Lido"). plan.py placed San Nicolo from it, on the lagoon side; the island of 1202 is narrower
than today's (the land on the sea side came after the jetties of 1872-1910: docs/VENICE.md).

Map data (c) OpenStreetMap contributors (ODbL 1.0, https://osm.org/copyright).
"""
import json, math, os, sys
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'osm')
o = (45.4345479, 12.3398218)
kx = 111320*math.cos(math.radians(o[0])); ky = 110950
def xy(lon, lat): return ((lon-o[1])*kx, (lat-o[0])*ky)
NIC = (3205, -735)     # San Nicolo church, metres E, N from the Basilica
S = float(sys.argv[1]) if len(sys.argv) > 1 else 20.0
I0, J0 = int(sys.argv[2]) if len(sys.argv) > 2 else 13, int(sys.argv[3]) if len(sys.argv) > 3 else 23
B = math.radians(28)
ux, uy = math.sin(B), math.cos(B)          # unit along bearing 28 (NNE)
vx, vy = math.sin(B+math.pi/2), math.cos(B+math.pi/2)  # bearing 118 (ESE)
def grid(E, N):
    dx, dy = E-NIC[0], N-NIC[1]
    a = dx*ux + dy*uy      # metres toward NNE
    b = dx*vx + dy*vy      # metres toward ESE
    return I0 - a/S, J0 - b/S
def ungrid(i, j):
    a = (I0 - i)*S; b = (J0 - j)*S
    return NIC[0] + a*ux + b*vx, NIC[1] + a*uy + b*vy
d = json.load(open(os.path.join(G, 'lido.json')))[0]['geojson']
rings = [d['coordinates']] if d['type'] == 'Polygon' else d['coordinates']
polys = [[[xy(*p) for p in r] for r in poly] for poly in rings]
def inside(x, y):
    c = False
    for poly in polys:
        for r in poly:
            for (x1,y1),(x2,y2) in zip(r, r[1:]):
                if (y1 > y) != (y2 > y) and x < x1 + (y-y1)*(x2-x1)/(y2-y1): c = not c
    return c
W, H = 72, 44
print(f'scale {S} m/tile; rows = j (0 = sea side ESE), columns = i (0 = NNE end)')
for j in range(H):
    row = ''
    for i in range(W):
        E, N = ungrid(i+0.5, j+0.5)
        ch = '-' if inside(E, N) else '~'
        if (i, j) == (I0, J0): ch = 'N'
        row += ch
    print('%2d %s' % (j, row))
