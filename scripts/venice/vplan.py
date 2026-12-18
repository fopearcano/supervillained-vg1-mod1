"""Level 3 (Venice, 1201-1202) map plan: the library.

Stages are laid out from shapes (rectangles in grid tiles) placed on real anchors; every check the
engine makes, or the design rules ask for, is computed here the same way the game computes it (the
TS game's functions named below, ported to godot/src/systems/world/ and core/stage/world.gd):
- ground / props from a copy of the game's legend (tiles.ts; godot/data/tools.json's LEGEND, Ground,
  WALKABLE_GROUNDS and PROP_INFO), checked against it when this module loads (`legend_problems`);
- BFS 4-connected reach (GameMap.bfs), lineClear / circleBlocked (systems/world/map.ts);
- building columns (buildingPieces, BUILDING_BACKOFF) and hidesSpot (World.hidesSpot, compareDepth)
  with the full-height column rectangles the engine uses;
- room rule (0 or >= 3 open tiles between solids along a row or a column), '%' coverage (under a
  building or within 2 tiles of walkable ground), footprints on '%' (or on '~' for water kinds).
Python 3, Pillow; run with python3 -I. Nothing here writes into the repository (it reads
godot/data/tools.json to check its legend).
"""
from __future__ import annotations
import json, math
from dataclasses import dataclass, field

# ----------------------------------------------------------------------------------------- legend
GROUND = {'.': 'grass', '=': 'path', ',': 'tallGrass', 'W': 'water', '#': 'forest', ' ': 'void',
          '_': 'floor', ':': 'stone', '-': 'sand', '*': 'snow', '~': 'deep', '%': 'wall', '^': 'dock',
          '+': 'carpet'}
BLOCKED_GROUND = {'void', 'forest', 'deep', 'wall'}
# prop letter: (kind, ground ('base' or a symbol), solid, radius, tall, frame w, h, anchorX, anchorY)
PROPS = {
    'T': ('tree', '.', True, 0.32, True, 40, 60, 20, 56), 'B': ('bush', '.', False, 0, True, 26, 18, 13, 14),
    'P': ('pole', 'base', True, 0.16, True, 12, 52, 6, 50), 'F': ('fountain', 'base', True, 0.36, False, 18, 26, 9, 22),
    'C': ('column', 'base', True, 0.25, True, 16, 52, 8, 48), 'D': ('desk', 'base', True, 0.45, False, 40, 30, 20, 22),
    'K': ('shelf', 'base', True, 0.45, True, 32, 48, 16, 42), 'H': ('house', 'base', True, 0.5, True, 40, 58, 20, 48),
    'N': ('tent', 'base', True, 0.42, True, 40, 40, 20, 34), 'G': ('galley', '~', True, 0.5, True, 72, 60, 36, 44),
    'R': ('rock', 'base', True, 0.35, False, 24, 18, 12, 14), 'U': ('statue', 'base', True, 0.3, True, 20, 50, 10, 46),
    'X': ('crate', 'base', True, 0.35, False, 20, 20, 10, 16), 'Y': ('palm', 'base', True, 0.25, True, 36, 56, 18, 52),
    'A': ('altar', 'base', True, 0.4, False, 28, 26, 14, 20), 'M': ('stall', 'base', True, 0.45, True, 36, 40, 18, 32),
    'O': ('throne', 'base', True, 0.4, True, 28, 40, 14, 34), 'V': ('vine', 'base', False, 0, True, 26, 24, 13, 20),
    'Q': ('gate', 'base', True, 0.5, True, 64, 66, 32, 58), 'J': ('wicket', 'base', True, 0.45, False, 30, 24, 15, 20),
    'Z': ('bones', 'base', False, 0, False, 22, 10, 11, 6), 'L': ('table', 'base', True, 0.42, False, 40, 24, 20, 16),
}


def legend_problems() -> list[str]:
    """Where this copy of the legend (GROUND, BLOCKED_GROUND, PROPS' kind, ground, solid, radius and tall; 'S' the start
    on the base ground) differs from the game's, godot/data/tools.json (LEGEND, Ground, WALKABLE_GROUNDS, PROP_INFO):
    one line per symbol, none when they agree. The props' frames and the digits (markers) are not in the legend."""
    import os
    import sys
    shared = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'shared')
    if shared not in sys.path:
        sys.path.insert(0, shared)   # python3 -I ignores PYTHONPATH
    import godot_data
    data = godot_data.read('tools')
    if data is None:
        return [f"{godot_data.path_of('tools')}: no such file"]
    tools = data[1]
    by_num = {v: n[0].lower() + n[1:] for n, v in tools['Ground'].items()}   # 1 -> 'grass', 3 -> 'tallGrass'
    walkable = set(tools['WALKABLE_GROUNDS'])
    out = []
    blocked = {name for v, name in by_num.items() if v not in walkable}
    if blocked != BLOCKED_GROUND:
        out.append(f'the blocked grounds: {sorted(BLOCKED_GROUND)} here, {sorted(blocked)} in the game')

    def theirs(g):
        return 'base' if g == 'base' else by_num.get(g, f'ground {g!r}')

    def ours(g):
        return 'base' if g == 'base' else GROUND.get(g, f'symbol {g!r}')

    legend = tools['LEGEND']
    for sym, e in legend.items():
        if 'marker' in e:
            if sym in GROUND or sym in PROPS:
                out.append(f"{sym!r}: a ground or a prop here, the {e['marker']} marker in the game")
            elif e['marker'] == 'start' and (sym != 'S' or e['ground'] != 'base'):
                out.append(f"{sym!r}: the start marker in the game on {theirs(e['ground'])}; here 'S' on the base ground")
        elif 'prop' in e:
            if sym not in PROPS:
                out.append(f"{sym!r}: the prop {e['prop']} on {theirs(e['ground'])} in the game, not a prop here")
                continue
            kind, g, solid, radius, tall = PROPS[sym][:5]
            if kind != e['prop'] or ours(g) != theirs(e['ground']):
                out.append(f"{sym!r}: the prop {kind} on {ours(g)} here, {e['prop']} on {theirs(e['ground'])} in the game")
            info = tools['PROP_INFO'].get(e['prop'])
            if info is None:
                out.append(f"{sym!r}: the prop {e['prop']} has no PROP_INFO in the game")
            elif (solid, radius, tall) != (info['solid'], info['radius'], info['tall']):
                out.append(f"{sym!r}: {kind} solid {solid}, radius {radius}, tall {tall} here; solid {info['solid']}, "
                           f"radius {info['radius']}, tall {info['tall']} in the game")
        else:
            if sym not in GROUND:
                out.append(f"{sym!r}: the ground {theirs(e['ground'])} in the game, not a ground here")
            elif GROUND[sym] != theirs(e['ground']):
                out.append(f"{sym!r}: the ground {GROUND[sym]} here, {theirs(e['ground'])} in the game")
    for sym in list(GROUND) + list(PROPS) + ['S']:
        if sym not in legend:
            out.append(f'{sym!r}: in the legend here, not in the game\'s')
    return out


_LEGEND_PROBLEMS = legend_problems()
if _LEGEND_PROBLEMS:
    raise SystemExit("scripts/venice/vplan.py: its copy of the legend differs from the game's (godot/data/tools.json):\n  "
                     + '\n  '.join(_LEGEND_PROBLEMS))

WALLBLOCK = (32, 40, 16, 32)       # wallBlock_0..1, fadeable
CAST_BOX = (-15, -32, 30, 35)      # entities/actor.ts CAST_BOX (dogs, the Doge)
PLAYER_BOX = (-10, -28, 20, 30)    # about Zampano's drawn body (fade test: 8 px of his width)
SPOT_HIDDEN = 0.25                 # STORY.SPOT_HIDDEN
BUILDING_MIN_COVER = 8
BUILDING_BACKOFF = 0.75
R_MAN, R_DOG = 0.45, 0.25          # nativeCast body radius; CAST_RADIUS


@dataclass
class Kind:
    """A building kind. Under the wip/no-code-art semantics (BuildingDef.height = px of drawing above
    the footprint's diamond): frame w = 16 (a+b), frame h = 8 (a+b) + height, anchor (16 a, h).
    height = wall + roof (wall: the walls' px above the ground at the back corner; roof: the roof or
    the domes, masts, spire above the walls)."""
    key: str
    a: int
    b: int
    wall: int
    roof: int
    group: str          # landmark / house / ship / boat / camp / interior
    water: bool = False
    depicts: str = ''
    avoid: str = ''
    cert: str = 'LIKELY'   # KNOWN / LIKELY / CONJECTURE / ADAPTATION (what the drawing shows, for 1202)
    family: str = ''       # variants of one footprint share a family (vh2x4a/b/c)

    @property
    def height(self) -> int:
        return self.wall + self.roof

    @property
    def w(self) -> int:
        return (self.a + self.b) * 16

    @property
    def h(self) -> int:
        return 8 * (self.a + self.b) + self.height


CAT: dict[str, Kind] = {}
MIN_HEIGHT = 12      # placeholders/buildingArt.ts: one 8 px label line needs 12 px of drawing above the diamond


def kind(key, a, b, wall, roof, group, depicts='', avoid='', cert='LIKELY', water=False, family=''):
    if key in CAT:
        raise ValueError(f'kind {key} twice')
    if a + b > 12:
        raise ValueError(f'{key}: a+b = {a + b} > 12 (wider than 192 px, more than the upright view shows whole)')
    if wall + roof < MIN_HEIGHT:
        raise ValueError(f'{key}: height {wall + roof} < {MIN_HEIGHT}')
    CAT[key] = Kind(key, a, b, wall, roof, group, water, depicts, avoid, cert, family)


@dataclass
class Placement:
    kind: str
    i: int
    j: int
    note: str = ''


@dataclass
class Line:
    name: str
    who: str            # 'man' (0.45) or 'dog' (0.25)
    points: list        # [(x, y), ...]


# The clearance a script point needs (tiles from the nearest solid, map.circleBlocked): a dog-sized
# actor (CAST_RADIUS 0.25: the dogs, the Doge, Pierre, the marshal) stands and turns at 1.0; a man
# (nativeCast radius 0.45) at 1.2; a pickup only has to be reachable by the player (0.5); a threshold
# (the gangplank stub) is a 1-tile passage by design (0.45: the player's own radius plus a margin).
CLEAR_WANT = {'dog': 1.0, 'man': 1.2, 'pickup': 0.5, 'threshold': 0.45}


@dataclass
class Spot:
    name: str
    x: float
    y: float
    who: str = 'dog'    # dog (CAST_BOX), man (the 120 px box), pickup / threshold (the player's box)
    clear: float = -1   # wanted clearance; -1: CLEAR_WANT[who]
    scenes: tuple = ()  # a man: the scenes he stands there in (none: a point he only passes)

    def __post_init__(self):
        if self.clear < 0:
            self.clear = CLEAR_WANT[self.who]


@dataclass
class Say:
    """A line spoken by somebody standing in the world, with the player where the script has him.
    The tableau rule (tests/cityPlan.test.ts): |h(speaker) - h(player)| <= 5, h = x - y, and the
    speaker within 12 diagonal steps up or down (|dsy| <= 192 px): on the screen, since a dialogue
    does not move the camera (DECISIONS.md: a line is never spoken from off the screen)."""
    scene: str
    speaker: str
    at: object          # where the speaker stands (a place / marker name or a point)
    player: object      # where the player is when the line is said
    text: str = ''


MAN_BOX = (-54, -100, 104, 104)    # venetian (nativeCast HUMANS.venetian.box)


@dataclass
class Stage:
    key: str
    W: int
    H: int
    base: str
    fill: str = '%'
    theme: str = 'venice'
    apron: str | None = None
    note: str = ''
    grid: list = field(default_factory=list)
    buildings: list = field(default_factory=list)
    places: dict = field(default_factory=dict)
    lines: list = field(default_factory=list)
    spots: list = field(default_factory=list)
    says: list = field(default_factory=list)
    regions: list = field(default_factory=list)   # (name, i0, i1, j0, j1) for the plan's labels
    anchors: list = field(default_factory=list)   # (name, real E/N or None, i, j)

    def __post_init__(self):
        self.grid = [[self.fill] * self.W for _ in range(self.H)]
        self._under: dict = {}

    # -------------------------------------------------------------------------- drawing the rows
    def get(self, i, j):
        if 0 <= i < self.W and 0 <= j < self.H:
            return self.grid[j][i]
        return None

    def set(self, i, j, ch):
        if 0 <= i < self.W and 0 <= j < self.H:
            if (i, j) in self._under and ch not in '%~':
                raise ValueError(f'{self.key}: ({i},{j}) is under building {self._under[(i, j)]}')
            self.grid[j][i] = ch

    def rect(self, i0, i1, j0, j1, ch):
        """Half-open [i0, i1) x [j0, j1)."""
        for j in range(j0, j1):
            for i in range(i0, i1):
                self.set(i, j, ch)

    def region(self, name, i0, i1, j0, j1, ch=None):
        if ch is not None:
            self.rect(i0, i1, j0, j1, ch)
        self.regions.append((name, i0, i1, j0, j1))

    def bld(self, key, i, j, note=''):
        k = CAT[key]
        want = '~' if k.water else '%'
        for jj in range(j, j + k.b):
            for ii in range(i, i + k.a):
                if not (0 <= ii < self.W and 0 <= jj < self.H):
                    raise ValueError(f'{self.key}: {key} at ({i},{j}) leaves the map')
                if (ii, jj) in self._under:
                    raise ValueError(f'{self.key}: {key} at ({i},{j}) overlaps {self._under[(ii, jj)]} on ({ii},{jj})')
                self.grid[jj][ii] = want
                self._under[(ii, jj)] = f'{key}@{i},{j}'
        self.buildings.append(Placement(key, i, j, note))

    def place(self, name, x, y):
        self.places[name] = (x, y)
        return (x, y)

    def mark(self, ch, i, j):
        self.set(i, j, ch)

    def rows(self) -> list[str]:
        return [''.join(r) for r in self.grid]

    # -------------------------------------------------------------------------------- the legend
    def ground_of(self, ch):
        if ch in GROUND:
            return GROUND[ch]
        if ch in PROPS:
            g = PROPS[ch][1]
            return GROUND[self.base if g == 'base' else g]
        if ch == 'S' or ch.isdigit():
            return GROUND[self.base]
        raise ValueError(f'{self.key}: unknown symbol {ch!r}')

    def blocked_tile(self, i, j):
        ch = self.get(i, j)
        return ch is None or self.ground_of(ch) in BLOCKED_GROUND

    def prop_at(self, i, j):
        ch = self.get(i, j)
        return PROPS.get(ch) if ch in PROPS else None

    def walkable(self, i, j):
        if self.blocked_tile(i, j):
            return False
        p = self.prop_at(i, j)
        return not (p and p[2])

    def marker(self, m):
        for j in range(self.H):
            for i in range(self.W):
                if self.grid[j][i] == m:
                    return (i + 0.5, j + 0.5)
        raise KeyError(f'{self.key}: marker {m} missing')

    def markers(self):
        out = {}
        for j in range(self.H):
            for i in range(self.W):
                c = self.grid[j][i]
                if c == 'S' or c.isdigit():
                    if c in out:
                        raise ValueError(f'{self.key}: marker {c} twice')
                    out[c] = (i, j)
        return out

    def pt(self, p):
        if isinstance(p, str):
            return self.places[p] if p in self.places else self.marker(p)
        return p

    # ------------------------------------------------------------------------------ collision
    def circle_blocked(self, x, y, r):
        for j in range(math.floor(y - r - 1), math.floor(y + r + 1) + 1):
            for i in range(math.floor(x - r - 1), math.floor(x + r + 1) + 1):
                if self.blocked_tile(i, j):
                    cx = max(i, min(x, i + 1)); cy = max(j, min(y, j + 1))
                    if (x - cx) ** 2 + (y - cy) ** 2 < r * r:
                        return True
                else:
                    p = self.prop_at(i, j)
                    if p and p[2]:
                        rr = r + p[3]
                        if (x - i - 0.5) ** 2 + (y - j - 0.5) ** 2 < rr * rr:
                            return True
        return False

    def line_clear(self, a, b, r, step=0.25):
        (x0, y0), (x1, y1) = a, b
        n = max(1, math.ceil(math.hypot(x1 - x0, y1 - y0) / step))
        for k in range(1, n + 1):
            t = k / n
            if self.circle_blocked(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r):
                return False, (round(x0 + (x1 - x0) * t, 2), round(y0 + (y1 - y0) * t, 2))
        return True, None

    def clearance(self, x, y, cap=3.0):
        r = 0.05
        while r < cap and not self.circle_blocked(x, y, r):
            r += 0.05
        return round(r, 2)

    def bfs(self, si, sj):
        d = {(si, sj): 0}
        q = [(si, sj)]
        k = 0
        while k < len(q):
            i, j = q[k]; k += 1
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (i + di, j + dj)
                if n not in d and self.walkable(*n):
                    d[n] = d[(i, j)] + 1
                    q.append(n)
        return d

    # ------------------------------------------------------------------------- depth & hiding
    def fadeables(self):
        """Sortable screen rectangles: (depth, gx, rect, name) of everything that can hide a figure."""
        out = []
        for p in self.buildings:
            k = CAT[p.kind]
            for piece in pieces(p.i, p.j, k):
                gx, gy, x0, x1, ax, ay = piece
                sx, sy = (gx - gy) * 16, (gx + gy) * 8
                out.append((gx + gy, gx, (sx - ax, sy - ay, x1 - x0, k.h), f'{p.kind}@{p.i},{p.j}'))
        for j in range(self.H):
            for i in range(self.W):
                ch = self.grid[j][i]
                pr = PROPS.get(ch)
                gx, gy = i + 0.5, j + 0.5
                sx, sy = (gx - gy) * 16, (gx + gy) * 8
                if pr and pr[4]:
                    _, _, _, _, _, w, h, ax, ay = pr
                    out.append((gx + gy + (0.1 if pr[0] in ('bush', 'vine') else 0), gx, (sx - ax, sy - ay, w, h), f'{pr[0]}@{i},{j}'))
                elif ch == '%' and (i, j) not in self._under and self.near_walkable(i, j, 2):
                    w, h, ax, ay = WALLBLOCK
                    out.append((gx + gy, gx, (sx - ax, sy - ay, w, h), f'wallBlock@{i},{j}'))
        return out

    def near_walkable(self, i, j, r):
        for b in range(-r, r + 1):
            for a in range(-r, r + 1):
                if self.walkable(i + a, j + b):
                    return True
        return False

    def hidden(self, x, y, box=CAST_BOX, fades=None, share=SPOT_HIDDEN):
        """World.hidesSpot: something drawn after the figure covers `share` of its box."""
        fades = fades if fades is not None else self.fadeables()
        sx, sy = (x - y) * 16, (x + y) * 8
        rx, ry, rw, rh = sx + box[0], sy + box[1], box[2], box[3]
        by = []
        for depth, gx, (fx, fy, fw, fh), name in fades:
            if depth < x + y - 1e-6 or (abs(depth - (x + y)) <= 1e-6 and gx <= x):
                continue
            w = min(fx + fw, rx + rw) - max(fx, rx)
            h = min(fy + fh, ry + rh) - max(fy, ry)
            if w > 0 and h > 0 and w * h >= share * rw * rh:
                by.append(name)
        return by

    def fades_player(self, x, y, fades):
        sx, sy = (x - y) * 16, (x + y) * 8
        rx, ry, rw, rh = sx + PLAYER_BOX[0], sy + PLAYER_BOX[1], PLAYER_BOX[2], PLAYER_BOX[3]
        for depth, gx, (fx, fy, fw, fh), name in fades:
            if depth < x + y - 1e-6 or (abs(depth - (x + y)) <= 1e-6 and gx <= x):
                continue
            w = min(fx + fw, rx + rw) - max(fx, rx)
            h = min(fy + fh, ry + rh) - max(fy, ry)
            if w >= BUILDING_MIN_COVER and h > 4:
                return name
        return None


def pieces(i0, j0, k: Kind):
    """buildingPieces (systems/world/buildings.ts, Buildings.building_pieces in the port): (gx, gy, x0, x1, anchorX, anchorY)
    per column."""
    a, b, w, h = k.a, k.b, k.w, k.h
    anchorX, anchorY = 16 * a, h
    fx, fy = i0 + a, j0 + b
    n = a + b
    out = []
    for c_ in range(n):
        dx0 = -anchorX if c_ == 0 else 16 * (c_ - a)
        dx1 = w - anchorX if c_ == n - 1 else 16 * (c_ - a + 1)
        c = 16 * (c_ - a) + 8
        front = (fx + c / 16, fy) if c < 0 else (fx, fy - c / 16)
        t = (c + 16 * a) / 16
        back = (i0, fy - t) if t < b else (i0 + (t - b), j0)
        depth = front[0] + front[1] - (back[0] + back[1])
        off = math.floor((min(BUILDING_BACKOFF, depth / 2) / 2) * 16) / 16
        gx, gy = front[0] - off, front[1] - off
        sx = (gx - gy - (fx - fy)) * 16
        sy = (gx + gy - (fx + fy)) * 8
        out.append((gx, gy, anchorX + dx0, anchorX + dx1, anchorX + sx - (anchorX + dx0), anchorY + sy))
    return out


# ------------------------------------------------------------------------------------- checks
def check(st: Stage) -> dict:
    rep: dict = {'key': st.key, 'size': f'{st.W}x{st.H}'}
    mk = st.markers()
    rep['markers'] = {k: v for k, v in sorted(mk.items())}
    s = mk['S']
    reach = st.bfs(*s)
    walk = [(i, j) for j in range(st.H) for i in range(st.W) if st.walkable(i, j)]
    rep['walkable'] = len(walk)
    rep['reachable'] = len(reach)
    rep['unreachable'] = [t for t in walk if t not in reach][:40]
    rep['unreachable_count'] = len([t for t in walk if t not in reach])
    rep['markers_unreachable'] = [k for k, (i, j) in mk.items() if (i, j) not in reach]
    rep['farthest'] = max(reach.values())
    rep['treats'] = min(160, round(0.047 * len(reach)))
    # room rule: runs of 1 or 2 open tiles between two solids along a row or a column
    narrow = set()
    for j in range(st.H):
        run = []
        for i in range(-1, st.W + 1):
            if 0 <= i < st.W and st.walkable(i, j):
                run.append((i, j))
            else:
                if 0 < len(run) < 3 and run[0][0] > 0 and run[-1][0] < st.W - 1:
                    narrow.update(run)
                run = []
    for i in range(st.W):
        run = []
        for j in range(-1, st.H + 1):
            if 0 <= j < st.H and st.walkable(i, j):
                run.append((i, j))
            else:
                if 0 < len(run) < 3 and run[0][1] > 0 and run[-1][1] < st.H - 1:
                    narrow.update(run)
                run = []
    rep['narrow'] = sorted(narrow)
    # '%' not under a building and farther than 2 from walkable (drawn as flat masonry)
    bare = [(i, j) for j in range(st.H) for i in range(st.W)
            if st.grid[j][i] == '%' and (i, j) not in st._under and not st.near_walkable(i, j, 2)]
    rep['bare_wall'] = len(bare)
    rep['bare_wall_tiles'] = bare[:30]
    rep['wall_blocks'] = len([1 for j in range(st.H) for i in range(st.W)
                              if st.grid[j][i] == '%' and (i, j) not in st._under and st.near_walkable(i, j, 2)])
    # buildings on their ground (done when placing) and kinds
    rep['buildings'] = len(st.buildings)
    rep['kinds'] = sorted({p.kind for p in st.buildings})
    # dead ends: walkable tiles with one walkable neighbour, and how deep the corridor is
    dead = []
    for (i, j) in reach:
        n = sum(1 for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)) if st.walkable(i + di, j + dj))
        if n == 1:
            dead.append((i, j))
    rep['dead_end_tiles'] = len(dead)
    # lines and spots
    fades = st.fadeables()
    lines = []
    for ln in st.lines:
        r = R_MAN if ln.who == 'man' else R_DOG
        pts = [st.pt(p) for p in ln.points]
        res = []
        for a, b in zip(pts, pts[1:]):
            ok, at = st.line_clear(a, b, r)
            ok15, _ = st.line_clear(a, b, 1.0 if ln.who == 'man' else 0.8)
            res.append({'from': a, 'to': b, 'len': round(math.hypot(b[0] - a[0], b[1] - a[1]), 1),
                        'clear': ok, 'stuck_at': at, 'roomy': ok15})
        lines.append({'name': ln.name, 'who': ln.who, 'legs': res, 'all_clear': all(x['clear'] for x in res)})
    rep['lines'] = lines
    spots = []
    for sp in st.spots:
        box = MAN_BOX if sp.who == 'man' else CAST_BOX if sp.who == 'dog' else PLAYER_BOX
        x, y = sp.x, sp.y
        i, j = math.floor(x), math.floor(y)
        hid = st.hidden(x, y, box, fades)
        cl = st.clearance(x, y)
        ok = st.walkable(i, j) and reach.get((i, j)) is not None and cl >= sp.clear and (sp.who in ('pickup', 'threshold') or not hid)
        spots.append({'name': sp.name, 'who': sp.who, 'at': (x, y), 'walkable': st.walkable(i, j), 'reach': reach.get((i, j)),
                      'clearance': cl, 'want': sp.clear, 'hidden_by': hid[:3], 'ok': ok, 'scenes': list(sp.scenes)})
    rep['spots'] = spots
    says = []
    for sy in st.says:
        a, p = st.pt(sy.at), st.pt(sy.player)
        dh = (a[0] - a[1]) - (p[0] - p[1])
        dsy = ((a[0] + a[1]) - (p[0] + p[1])) * 8
        says.append({'scene': sy.scene, 'speaker': sy.speaker, 'at': a, 'player': p, 'dh': round(dh, 2), 'dsx_px': round(dh * 16),
                     'dsy_px': round(dsy), 'ok': abs(dh) <= 5 and abs(dsy) <= 192, 'text': sy.text})
    rep['says'] = says
    rep['ships_touching'] = ships_touching(st)
    return rep


# Ships drawn into each other: a drawn hull is wider than its footprint's beam, and a galley at anchor
# ('G', a 72 px drawing on one tile) about two tiles wide. So two ships' footprints keep a tile of
# water between them, and a 'G' two tiles from any ship (tests/venicePlan.test.ts, the same rule).
SHIP_GAP = 2       # least Chebyshev distance (tiles) between two water buildings' footprints
GALLEY_GAP = 3     # ... between a 'G' prop's tile and a water building's footprint or another 'G'


def ships_touching(st: Stage) -> list:
    ships = [(f'{p.kind}@{p.i},{p.j}', [(i, j) for j in range(p.j, p.j + CAT[p.kind].b) for i in range(p.i, p.i + CAT[p.kind].a)], SHIP_GAP)
             for p in st.buildings if CAT[p.kind].water]
    ships += [(f'G@{i},{j}', [(i, j)], GALLEY_GAP) for j in range(st.H) for i in range(st.W) if st.grid[j][i] == 'G']
    out = []
    for n, (a, ta, ga) in enumerate(ships):
        for b, tb, gb in ships[n + 1:]:
            d = min(max(abs(x - u), abs(y - v)) for x, y in ta for u, v in tb)
            if d < max(ga, gb):
                out.append((a, b, d))
    return out


def route_fades(st: Stage, pts, fades=None, step=0.5):
    """Share of a route's samples where the player makes something fade (World: 8 px of his width)."""
    fades = fades if fades is not None else st.fadeables()
    n = hit = 0
    names = {}
    for a, b in zip(pts, pts[1:]):
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        for k in range(max(1, int(L / step))):
            t = k * step / L if L else 0
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            n += 1
            nm = st.fades_player(x, y, fades)
            if nm:
                hit += 1
                names[nm.split('@')[0]] = names.get(nm.split('@')[0], 0) + 1
    return round(hit / max(1, n), 2), names


# ------------------------------------------------------------------------------------ rendering
COL = {'grass': (104, 160, 90), 'path': (196, 170, 120), 'tallGrass': (80, 130, 70), 'water': (90, 170, 200),
       'forest': (40, 80, 60), 'void': (10, 10, 14), 'floor': (150, 105, 70), 'stone': (214, 204, 184),
       'sand': (236, 216, 168), 'snow': (240, 240, 240), 'deep': (30, 100, 124), 'wall': (150, 120, 90),
       'dock': (122, 86, 54), 'carpet': (160, 40, 50)}


def font():
    from PIL import ImageFont
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/dejavu/DejaVuSans.ttf'):
        try:
            return ImageFont.truetype(p, 10), ImageFont.truetype(p, 13)
        except OSError:
            pass
    f = ImageFont.load_default()
    return f, f


def render_plan(st: Stage, path, cell=14, extra=None):
    """Top-down plan: columns = i (left to right), rows = j (top to bottom), as the ASCII rows."""
    from PIL import Image, ImageDraw
    f, fb = font()
    m = 28
    img = Image.new('RGB', (st.W * cell + 2 * m, st.H * cell + 2 * m + 18), (250, 250, 246))
    d = ImageDraw.Draw(img)
    for j in range(st.H):
        for i in range(st.W):
            ch = st.grid[j][i]
            g = st.ground_of(ch)
            c = COL[g]
            if (i, j) in st._under:
                c = (205, 150, 110) if not st._under[(i, j)].split('@')[0] in CAT or not CAT[st._under[(i, j)].split('@')[0]].water else (60, 130, 150)
            elif ch == '%':
                c = (170, 150, 130) if st.near_walkable(i, j, 2) else (225, 215, 200)
            x, y = m + i * cell, m + j * cell
            d.rectangle([x, y, x + cell - 1, y + cell - 1], fill=c)
            if ch in PROPS:
                pr = PROPS[ch]
                d.ellipse([x + 3, y + 3, x + cell - 4, y + cell - 4], fill=(60, 60, 60) if pr[2] else (90, 150, 90))
                d.text((x + 3, y), ch, fill=(255, 255, 255), font=f)
            if ch == 'S' or ch.isdigit():
                d.rectangle([x + 1, y + 1, x + cell - 2, y + cell - 2], outline=(200, 0, 0), width=2)
                d.text((x + 3, y), ch, fill=(200, 0, 0), font=fb)
    for p in st.buildings:
        k = CAT[p.kind]
        x0, y0 = m + p.i * cell, m + p.j * cell
        d.rectangle([x0, y0, x0 + k.a * cell - 1, y0 + k.b * cell - 1], outline=(40, 30, 20), width=2)
        lab = p.kind if k.a * cell >= 60 or k.group in ('landmark', 'ship') else ''
        if lab:
            d.text((x0 + 3, y0 + 2), lab, fill=(20, 20, 20), font=f)
    for name, i0, i1, j0, j1 in st.regions:
        d.text((m + i0 * cell + 2, m + j0 * cell + 2), name, fill=(0, 70, 140), font=f)
    for ln in st.lines:
        pts = [st.pt(p) for p in ln.points]
        xy = [(m + x * cell, m + y * cell) for x, y in pts]
        d.line(xy, fill=(220, 40, 160) if ln.who == 'man' else (120, 40, 220), width=2)
        for (x, y) in xy:
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(220, 40, 160))
    for name, (x, y) in st.places.items():
        px, py = m + x * cell, m + y * cell
        d.ellipse([px - 4, py - 4, px + 4, py + 4], outline=(0, 0, 0), fill=(255, 220, 0))
    if extra:
        extra(d, m, cell)
    for i in range(0, st.W, 5):
        d.text((m + i * cell, 4), str(i), fill=(0, 0, 0), font=f)
        d.text((m + i * cell, m + st.H * cell + 4), str(i), fill=(0, 0, 0), font=f)
        d.line([m + i * cell, m - 4, m + i * cell, m], fill=(0, 0, 0))
    for j in range(0, st.H, 5):
        d.text((2, m + j * cell), str(j), fill=(0, 0, 0), font=f)
        d.line([m - 4, m + j * cell, m, m + j * cell], fill=(0, 0, 0))
    d.text((m, m + st.H * cell + 16), f'{st.key} {st.W}x{st.H}: columns = i, rows = j (the ASCII rows as written)', fill=(0, 0, 0), font=f)
    img.save(path)


def render_iso(st: Stage, path, scale=1, labels=True, crop=None):
    """The stage as the game projects it: tiles 32x16, buildings as labelled blocks of their exact
    frame (footprint diamond + walls up to the frame height), props as small blocks."""
    from PIL import Image, ImageDraw
    f, fb = font()
    xs = [(i - j) * 16 for j in (0, st.H) for i in (0, st.W)]
    ys = [(i + j) * 8 for j in (0, st.H) for i in (0, st.W)]
    pad_top = 260
    X0, Y0 = min(xs) - 40, min(ys) - pad_top
    Wd, Hd = max(xs) - min(xs) + 80, max(ys) - min(ys) + pad_top + 40
    img = Image.new('RGB', (Wd, Hd), (18, 30, 36))
    d = ImageDraw.Draw(img)

    def S(gx, gy):
        return ((gx - gy) * 16 - X0, (gx + gy) * 8 - Y0)

    for j in range(st.H):
        for i in range(st.W):
            ch = st.grid[j][i]
            g = st.ground_of(ch)
            c = COL[g]
            if ch == '%' and (i, j) not in st._under:
                c = (190, 175, 150) if st.near_walkable(i, j, 2) else (120, 112, 100)
            poly = [S(i, j), S(i + 1, j), S(i + 1, j + 1), S(i, j + 1)]
            d.polygon(poly, fill=c, outline=tuple(max(0, v - 18) for v in c))
    items = []
    for p in st.buildings:
        k = CAT[p.kind]
        items.append((p.i + k.a + p.j + k.b, 'b', p))
    for j in range(st.H):
        for i in range(st.W):
            ch = st.grid[j][i]
            if ch in PROPS and PROPS[ch][4]:
                items.append((i + j + 1, 'p', (i, j, ch)))
            elif ch == '%' and (i, j) not in st._under and st.near_walkable(i, j, 2):
                items.append((i + j + 1, 'w', (i, j)))
            elif ch in PROPS:
                items.append((i + j + 1, 'p', (i, j, ch)))
            if ch == 'S' or ch.isdigit():
                items.append((i + j + 1.01, 'm', (i, j, ch)))
    for name, (x, y) in st.places.items():
        items.append((x + y, 'n', (x, y, name)))
    items.sort(key=lambda t: t[0])
    for _, t, o in items:
        if t == 'b':
            k = CAT[o.kind]
            i0, j0 = o.i, o.j
            fx, fy = S(i0 + k.a, j0 + k.b)
            lx, ly = S(i0, j0 + k.b)
            rx, ry = S(i0 + k.a, j0)
            bx, by = S(i0, j0)
            top = fy - k.h
            wall = k.height                       # walls up to the frame top (a block of the exact frame)
            lit = (230, 200, 160) if not k.water else (120, 90, 60)
            shade = (180, 140, 110) if not k.water else (90, 65, 45)
            roof = (200, 90, 70) if not k.water else (210, 200, 170)
            if k.group == 'interior':
                lit, shade, roof = (220, 190, 90), (170, 140, 60), (235, 210, 120)
            d.polygon([(lx, ly), (fx, fy), (fx, fy - wall), (lx, ly - wall)], fill=lit, outline=(40, 30, 20))
            d.polygon([(fx, fy), (rx, ry), (rx, ry - wall), (fx, fy - wall)], fill=shade, outline=(40, 30, 20))
            d.polygon([(bx, by - wall), (rx, ry - wall), (fx, fy - wall), (lx, ly - wall)], fill=roof, outline=(40, 30, 20))
            d.rectangle([lx, top, rx, fy], outline=(255, 255, 255))
            if labels:
                d.text((lx + 3, top + 2), o.kind, fill=(255, 255, 255), font=f)
        elif t == 'w':
            i, j = o
            x, y = S(i + 0.5, j + 0.5)
            d.rectangle([x - 16, y - 32, x + 15, y + 7], fill=(150, 130, 110), outline=(60, 50, 40))
        elif t == 'p':
            i, j, ch = o
            pr = PROPS[ch]
            x, y = S(i + 0.5, j + 0.5)
            w, h, ax, ay = pr[5:9]
            col = {'tent': (230, 120, 90), 'tree': (60, 120, 70), 'stall': (230, 200, 150), 'pole': (90, 60, 40),
                   'galley': (110, 80, 50), 'fountain': (220, 220, 220)}.get(pr[0], (200, 190, 170))
            d.rectangle([x - ax, y - ay, x - ax + w, y - ay + h], fill=col, outline=(30, 30, 30))
            if labels:
                d.text((x - ax + 2, y - ay + 1), ch, fill=(0, 0, 0), font=f)
        elif t == 'm':
            i, j, ch = o
            x, y = S(i + 0.5, j + 0.5)
            d.ellipse([x - 7, y - 7, x + 7, y + 7], outline=(255, 40, 40), width=2)
            d.text((x - 4, y - 7), ch, fill=(255, 40, 40), font=fb)
        elif t == 'n':
            x, y, name = o
            sx, sy = S(x, y)
            d.ellipse([sx - 3, sy - 3, sx + 3, sy + 3], fill=(255, 230, 0))
            if labels:
                d.text((sx + 4, sy - 6), name, fill=(255, 230, 0), font=f)
    if crop:
        (cx0, cy0), (cx1, cy1) = S(*crop[0]), S(*crop[1])
        img = img.crop((min(cx0, cx1) - 200, min(cy0, cy1) - 260, max(cx0, cx1) + 200, max(cy0, cy1) + 60))
    if scale != 1:
        img = img.resize((int(img.width * scale), int(img.height * scale)), Image.NEAREST)
    img.save(path)


def ruler_rows(st: Stage) -> str:
    out = []
    W = st.W
    tens = ''.join(str((i // 10) % 10) if i % 10 == 0 else ' ' for i in range(W))
    ones = ''.join(str(i % 10) for i in range(W))
    out.append('     ' + tens)
    out.append('     ' + ones)
    for j, r in enumerate(st.rows()):
        out.append('%4d %s' % (j, r))
    return '\n'.join(out)


# ------------------------------------------------------------------------------- floor designs
ART_GROUNDS = {'grass', 'path', 'floor', 'stone', 'sand', 'snow', 'dock', 'carpet'}


def _bits(n):
    return (n & 1) + ((n >> 1) & 1) + ((n >> 2) & 1) + ((n >> 3) & 1)


def floor_frame(material, phase, edges, frames):
    """scripts/floors/carry.ts floorFrame, line for line."""
    name = lambda p, e: f'floorArt_{material}_{p}_{e}'
    if name(phase, edges) in frames:
        return name(phase, edges), True
    for p in range(4):
        if name(p, edges) in frames:
            return name(p, edges), True
    best, score = None, -1
    for e in range(16):
        if (e & edges) != e:
            continue
        for p in range(4):
            if name(p, e) not in frames:
                continue
            sc = _bits(e) * 10 + (1 if p == phase else 0)
            if sc > score:
                best, score = name(p, e), sc
    return (best, False) if best else (None, False)


def floor_design(st: Stage, material_at, frames, env='ch03_venice'):
    """A design for st: material_at(i, j, ch, ground) -> material or None on every tile whose ground
    shows floor art (ART_GROUNDS, props and markers included), and on every building's footprint
    (the floor round it). Frames by the carry rule, so the floorCarry test's 'carried over to its
    own map, it is as delivered' holds."""
    mat = {}
    for j in range(st.H):
        for i in range(st.W):
            ch = st.grid[j][i]
            g = st.ground_of(ch)
            if g in ART_GROUNDS:
                m = material_at(i, j, ch, g)
                if m:
                    mat[(i, j)] = m
    # The ground under a building ('%' footprints): the floor around it, so where a drawing leaves
    # its footprint open (posts, awnings, round tents, a pole, a hull on its stocks) the street, the
    # sand or the church floor shows, not masonry (core/assets/environment.ts floorFrameForGround,
    # Ground.Wall). Its material: the one most used on the ground round its footprint (8 sides; ties
    # by name), else the stage's material for its base ground at its back corner.
    for p in st.buildings:
        k = CAT[p.kind]
        if k.water:
            continue
        foot = {(i, j) for j in range(p.j, p.j + k.b) for i in range(p.i, p.i + k.a)}
        count = {}
        for (i, j) in foot:
            for dj in (-1, 0, 1):
                for di in (-1, 0, 1):
                    t = (i + di, j + dj)
                    if t not in foot and t not in st._under and t in mat:
                        count[mat[t]] = count.get(mat[t], 0) + 1
        m = min(count, key=lambda x: (-count[x], x)) if count else material_at(p.i, p.j, st.base, st.ground_of(st.base))
        if m:
            for t in foot:
                mat[t] = m
    tiles, approx, missing = {}, 0, []
    for j in range(st.H):
        for i in range(st.W):
            m = mat.get((i, j))
            if not m:
                continue
            e = (1 if mat.get((i, j - 1)) != m else 0) | (2 if mat.get((i + 1, j)) != m else 0) | \
                (4 if mat.get((i, j + 1)) != m else 0) | (8 if mat.get((i - 1, j)) != m else 0)
            f, exact = floor_frame(m, i % 2 + 2 * (j % 2), e, frames)
            if not f:
                missing.append((i, j, m))
                continue
            approx += 0 if exact else 1
            tiles[str(j * st.W + i)] = f
    return {'width': st.W, 'height': st.H, 'environment': env, 'tiles': tiles}, approx, missing, mat
