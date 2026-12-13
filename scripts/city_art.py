#!/usr/bin/env python3
"""
The big Constantinople's buildings (development only: the game never runs this).

Draws every kind of the building catalogue (the landmarks and the houses of the city stage) in both
environment art banks, pixel by pixel, in the game's projection, and writes:
  public/environment-ink/ch07_constantinople-buildings.png          (CURRENT: the Color Ink gold bank)
  public/environment-ink-vibrant/ch07_constantinople-buildings.png  (VIBRANT)
and, in each bank's manifest.json, the zone ch07_constantinople's "buildings" entry (inserted after
its "terrain" line; every other byte of the manifest is kept).

The image convention (the engine's contract): a building of footprint a x b tiles (a along gx = i, b
along gy = j) is one frame w = (a + b) * 16 px wide, anchored at the footprint's front vertex at the
bottom of the image: anchorX = 16 a, anchorY = h. Light comes from the left: the +j face (lower left)
is lit, the +i face (lower right) is in shade.

How it draws: every building is a small 3D scene of solids on a height field (boxes, roofs, domes,
drums, arcades with real openings...), ray-cast in the game's projection sx = (gx - gy) * 16,
sy = (gx + gy) * 8 - z, then painted with the bank's own colour ramps (every colour snapped to a colour
the bank already has: the CURRENT bank to the delivered Constantinople atlas, the VIBRANT bank to the
vibrant bank's atlases), the bank's 1-2 px grain, dark brown edges on houses and the gate's ink outline
on landmarks. The Hippodrome's delivered horses are reused (the quadriga, Justinian's horseman); the
seated Hercules is modelled (the delivered statue frame, enlarged, reads as a blob). Every frame stands
on a 1 px footing over its whole footprint (no ground that looks walkable shows inside it).

No invisible walls: the footprint blocks whole tiles, so along every edge of it something solid rises
at least EDGE_MIN (4) px right at the edge: walls flush with it (1 px in, for the outline), or a base
the size of the footprint: a stepped marble podium under the free-standing monuments, a socle or
terrace under the palaces and churches, a stoop, a loading dock, a shop's counter and cheek walls, a
garden's wall or kerb. The build checks it (edge_profile: the height field sampled R times a tile
along the four edges) and refuses to write when a kind fails; an edge whose only solid is above the
ground (an open arch, an arcade, a jetty) is reported as a warning.

Heights: a landmark's catalogue target is the top's height above the ground in z px (LANDMARK_TOPS,
the frame's h - 8 (a + b) - 2), as a house's wall tops (18 px a storey) and the low pieces' 24 px;
roofs on top. The Hercules and the empty pedestal share one pedestal (the build checks the two frames
are equal pixel for pixel below the pedestal's top).
Deterministic: no clock, no unseeded randomness; two runs write byte-identical PNGs.

Usage (from the repository root):
  python3 -I scripts/city_art.py                  write the two atlases and the two manifest entries
  python3 -I scripts/city_art.py --check          build twice (determinism) and compare with the repo;
                                                  writes nothing, exits 1 on a difference
  python3 -I scripts/city_art.py --preview DIR    also write contact sheets, a sheet of the landmarks, one of
                                                  the newest house kinds and a street of every house kind
                                                  (both banks) to DIR
  python3 -I scripts/city_art.py --dry-run        build and report, write nothing in the repository
"""
import argparse
import hashlib
import io
import json
import math
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
PUBLIC = ROOT / 'public'
BANKS = {'current': 'environment-ink', 'vibrant': 'environment-ink-vibrant'}
ZONE = 'ch07_constantinople'
ATLAS_NAME = 'ch07_constantinople-buildings.png'
ATLAS_MAX_W = 1024
R = 32                                         # height-field samples per tile
ZT = 16 * math.sqrt(2) * math.cos(math.radians(30))   # px of height per tile of horizontal length (19.6)
INK = '#211b2b'                                # the delivered gate's outline

# ================================================================================================
# The banks' colours
# ================================================================================================
def hexrgb(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def rgbhex(c):
    return '#%02x%02x%02x' % tuple(int(v) for v in c)


def _lab(rgb):
    c = np.asarray(rgb, np.float64) / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124564, 0.3575761, 0.1804375], [0.2126729, 0.7151522, 0.0721750], [0.0193339, 0.1191920, 0.9503041]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 216 / 24389, np.cbrt(xyz), (24389 / 27 * xyz + 16) / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def _opaque_colours(path):
    a = np.array(Image.open(path).convert('RGBA'))
    return set(map(tuple, a[a[..., 3] == 255][:, :3].tolist()))


_manifests = {}


def manifest(bank):
    if bank not in _manifests:
        _manifests[bank] = json.loads((PUBLIC / BANKS[bank] / 'manifest.json').read_text(encoding='utf-8'))
    return _manifests[bank]


_bankcols = {}


def bank_colours(bank):
    """CURRENT: the delivered Constantinople atlas (the gold Color Ink ramp and its accents).
    VIBRANT: every atlas of the vibrant bank (zones and terrain supplements)."""
    if bank not in _bankcols:
        m = manifest(bank)
        if bank == 'current':
            files = [m['zones'][ZONE]['image']]
        else:
            files = []
            for z in m['zones'].values():
                files.append(z['image'])
                if z.get('terrain'):
                    files.append(z['terrain'])
        cols = set()
        for f in sorted(set(files)):
            cols |= _opaque_colours(PUBLIC / BANKS[bank] / f)
        arr = np.array(sorted(cols), np.int64)
        _bankcols[bank] = (cols, arr, _lab(arr))
    return _bankcols[bank]


def snap(bank, rgb):
    cols, arr, lab = bank_colours(bank)
    if tuple(rgb) in cols:
        return tuple(rgb)
    d = ((lab - _lab(np.array(rgb, np.float64))) ** 2).sum(-1)
    return tuple(int(v) for v in arr[int(np.argmin(d))])


# Material ramps, dark -> light. CURRENT: picked from the delivered Constantinople atlas (a monochrome
# gold ink, with its few accents: lapis blue, the water's teal-greys, the cloth's purple, the
# foliage's olive). VIBRANT: the material ramps of the vibrant bank. Every colour is snapped to the
# bank at load time (so a typo cannot invent a colour), and the final images are audited again.
RAMPS = {
    'stone': {   # warm limestone, the delivered house walls
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#c0944a', '#d9a643', '#e8be5e', '#f5d476', '#fff0ba'],
        'vibrant': ['#392513', '#6b421e', '#7a6240', '#a28857', '#c5a96b', '#d6b975', '#e6cc8a', '#edd79f', '#f2e0b0']},
    'plaster': {  # whitewash
        'current': ['#6b421e', '#895424', '#c39950', '#dbb15b', '#f4d787', '#f9e093', '#fbe59f', '#fdeaab', '#fff0ba'],
        'vibrant': ['#5d4930', '#8a7663', '#a8a297', '#cecdc4', '#ded9c5', '#ebe3bf', '#efe7cb', '#f1e8ce', '#f0f7f4']},
    'ochre': {   # yellow-ochre render
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#cb973d', '#d9a643', '#e2b453', '#edc667', '#f3d37b'],
        'vibrant': ['#392513', '#6b421e', '#9a623b', '#ac7946', '#c49842', '#d2a44e', '#dab265', '#e3c583', '#f0ddaa']},
    'pink': {    # rose render (vibrant), a warmer gold (current)
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#c49d59', '#d0a85a', '#dab462', '#e5c77f', '#f3d682'],
        'vibrant': ['#3d2521', '#6a3f31', '#a05d47', '#c0a49d', '#d1a29a', '#d8aea4', '#e4cabd', '#ecb5a0', '#e6cec3']},
    'brick': {   # the red brick courses of the walls and churches (CURRENT: the gold ink's darkest browns)
        'current': ['#392513', '#5d3a1b', '#613e27', '#6f451f', '#764a25', '#895424', '#8e552b'],
        'vibrant': ['#3b201f', '#5b332b', '#83382f', '#954033', '#a54e41', '#bf6345', '#d36743']},
    'terracotta': {  # roof tiles (CURRENT: a step darker than the walls they cover)
        'current': ['#392513', '#5d3a1b', '#6f451f', '#764a25', '#895424', '#b48035', '#c18d3a', '#c6923c'],
        'vibrant': ['#392513', '#7d362e', '#954033', '#b14c39', '#bf6345', '#d36743', '#db7650', '#e6ae92']},
    'lead': {    # lead sheet roofs and domes
        'current': ['#17354c', '#224a5e', '#2a4958', '#2a647a', '#57818c', '#8bb3ba', '#b7caba'],
        'vibrant': ['#233643', '#35454f', '#44505d', '#596677', '#6d899c', '#97afbf', '#aeb6c2', '#d1dee1']},
    'leadroof': {  # lead sheet on pitched roofs: two steps darker than the domes' lead, greyed (not glass or water)
        'current': ['#17354c', '#224a5e', '#2a4958', '#2a647a', '#57818c', '#8bb3ba'],
        'vibrant': ['#233643', '#3b4145', '#455158', '#596677', '#6d7a85', '#778283', '#868c8f', '#95a1a8']},
    'houselead': {  # a house's lead roof: CURRENT keeps its one distinct hue (the blues) for the landmarks, so a
                    # house's lead is the gold ink's dark brown-greys there; VIBRANT as the pitched lead
        'current': ['#392513', '#5d3a1b', '#613e27', '#764a25', '#8e552b', '#af8141', '#c49d59'],
        'vibrant': ['#233643', '#3b4145', '#455158', '#596677', '#6d7a85', '#778283', '#868c8f', '#95a1a8']},
    'housecopper': {  # a house's verdigris roof: CURRENT the olive greens (the teal is the landmarks' domes)
        'current': ['#392513', '#3a431c', '#613e27', '#8f9a41', '#af8141', '#c7bd63'],
        'vibrant': ['#042c23', '#2a6a56', '#3b7a63', '#3b8970', '#5d9c7e', '#6ba282', '#9bb8b1', '#b6c59c']},
    'copper': {  # verdigris domes
        'current': ['#17354c', '#224a5e', '#2a647a', '#318d8f', '#57818c', '#81e2d0', '#b7caba'],
        'vibrant': ['#042c23', '#2a6a56', '#3b7a63', '#3b8970', '#5d9c7e', '#6ba282', '#9bb8b1', '#b6c59c']},
    'marble': {  # white marble
        'current': ['#6b421e', '#895424', '#c39950', '#e5c77f', '#f4d787', '#f9e296', '#fdeaab', '#fff0ba', '#fff0ba'],
        'vibrant': ['#6d7a85', '#8a7663', '#a89b8d', '#c6c1b6', '#d7d6ce', '#ebe3bf', '#efe7cb', '#f1e8ce', '#f0f7f4']},
    'porphyry': {
        'current': ['#211b2b', '#502345', '#502345', '#9d4879', '#9d4879', '#dd9bb8'],
        'vibrant': ['#211b2b', '#3a2634', '#633246', '#79395e', '#8d3f73', '#b86f95', '#d69eba']},
    'granite': {  # the obelisk's pink granite
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#d0a85a', '#e5c77f', '#f3d682'],
        'vibrant': ['#3d2521', '#6a3f31', '#a05d47', '#b86f49', '#d1a29a', '#d8aea4', '#ecb5a0']},
    'gilt': {
        'current': ['#6b421e', '#8e552b', '#d29a42', '#f5bb54', '#ffe8a6'],
        'vibrant': ['#6b421e', '#8e552b', '#c3833e', '#d29a42', '#f5bb54', '#ffe8a6']},
    'bronze': {
        'current': ['#392513', '#5d3a1b', '#6b421e', '#8e552b', '#b48035', '#d29a42', '#f5bb54'],
        'vibrant': ['#2f241f', '#473324', '#6c482b', '#865633', '#9b6634', '#c3833e', '#d29a42', '#f5bb54']},
    'patina': {  # bronze gone green (the Serpent Column; CURRENT: dark bronze with olive lights, not the cyan)
        'current': ['#211b2b', '#3a431c', '#5d3a1b', '#8e552b', '#8f9a41', '#c7bd63'],
        'vibrant': ['#073a2b', '#2a6a56', '#3b8970', '#6ba282', '#b6c59c']},
    'wood': {
        'current': ['#392513', '#613e27', '#764a25', '#8e552b', '#b48035', '#c6923c'],
        'vibrant': ['#392513', '#473324', '#5a3925', '#865633', '#a77d55', '#d1b588']},
    'purple': {  # imperial cloth
        'current': ['#211b2b', '#502345', '#9d4879', '#dd9bb8'],
        'vibrant': ['#211b2b', '#7c3a61', '#a4478c', '#d1a0a1']},
    'red': {     # awning reds
        'current': ['#392513', '#6b421e', '#895424', '#c6923c'],
        'vibrant': ['#3b1418', '#8c4446', '#b0595b', '#d1a0a1']},
    'blue': {    # lapis cloth, friezes
        'current': ['#211b2b', '#17354c', '#3156bc', '#8bb3ba'],
        'vibrant': ['#13354d', '#2f5289', '#3f6ea5', '#8ca6b8']},
    'green': {   # cloth greens
        'current': ['#3a431c', '#8f9a41', '#c7bd63', '#c7bd63'],
        'vibrant': ['#2a4229', '#3b6652', '#3b8c72', '#a5bd96']},
    'cloth': {   # the pale stripes of awnings
        'current': ['#c39950', '#f4d787', '#fdeaab', '#fff0ba'],
        'vibrant': ['#c5a96b', '#e6cc8a', '#f0e1b8', '#f2e0b0']},
    'foliage': {
        'current': ['#392513', '#3a431c', '#8f9a41', '#c7bd63'],
        'vibrant': ['#2a4229', '#3a4435', '#3b6652', '#3b8c72', '#6ba282', '#a5bd96']},
    'cypress': {
        'current': ['#392513', '#3a431c', '#8f9a41', '#c7bd63'],
        'vibrant': ['#243526', '#2b4329', '#3a4d3c', '#3b6652', '#3b8970']},
    'fire': {
        'current': ['#895424', '#d29a42', '#f5bb54', '#f9e296', '#fff0ba'],
        'vibrant': ['#8f3d32', '#d36743', '#f5bb54', '#ffe8a6', '#f2f1c4']},
    'void': {    # inside an opening: ink at the head, dark brown below
        'current': ['#211b2b', '#392513', '#5d3a1b'],
        'vibrant': ['#211b2b', '#392513', '#473324']},
    'glass': {   # the ring of windows of a dome, seen from outside by day
        'current': ['#211b2b', '#17354c', '#2a4958'],
        'vibrant': ['#211b2b', '#233643', '#35454f']},
    'goods': {
        'current': ['#392513', '#764a25', '#c6923c', '#f5d476'],
        'vibrant': ['#392513', '#865633', '#c49842', '#e6cc8a']},
    'ink': {'current': [INK], 'vibrant': [INK]},
    'dark': {'current': ['#392513'], 'vibrant': ['#392513']},
    'edge': {'current': ['#392513', '#6b421e'], 'vibrant': ['#392513', '#6b421e']},
}
MATS = list(RAMPS)
MID = {m: k for k, m in enumerate(MATS)}

_ramps = {}


def ramp(bank, mat):
    key = (bank, mat)
    if key not in _ramps:
        _ramps[key] = [snap(bank, hexrgb(c)) for c in RAMPS[mat][bank]]
    return _ramps[key]


def ramp_report():
    """Ramp colours that were not already bank colours (snapped): there should be none."""
    out = []
    for bank in BANKS:
        cols = bank_colours(bank)[0]
        for mat in MATS:
            for c in RAMPS[mat][bank]:
                if hexrgb(c) not in cols:
                    out.append((bank, mat, c, rgbhex(snap(bank, hexrgb(c)))))
    return out


# ================================================================================================
# Hash noise (deterministic)
# ================================================================================================
def hash2(x, y, seed=0):
    x = np.asarray(x, dtype=np.int64)
    y = np.asarray(y, dtype=np.int64)
    h = (x * 374761393 + y * 668265263 + (seed * 2147483647 & 0xffffffff)) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    h = h ^ (h >> 16)
    return (h & 0xffff) / 65535.0


class Rand:
    """A tiny deterministic generator (xorshift), so a house's details never depend on numpy's RNG."""
    def __init__(self, seed):
        self.s = (seed * 2654435761 + 0x9E3779B9) & 0xffffffff or 1

    def next(self):
        s = self.s
        s ^= (s << 13) & 0xffffffff
        s ^= s >> 17
        s ^= (s << 5) & 0xffffffff
        self.s = s & 0xffffffff
        return self.s / 4294967296.0

    def pick(self, seq):
        return seq[int(self.next() * len(seq)) % len(seq)]

    def chance(self, p):
        return self.next() < p

    def int(self, lo, hi):
        return lo + int(self.next() * (hi - lo + 1)) % (hi - lo + 1)


# ================================================================================================
# The scene: solids on a height field, ray-cast in the game's projection
# ================================================================================================
LIGHT = np.array([0.30, 0.80, 0.75])
LIGHT = LIGHT / np.linalg.norm(LIGHT)


class Scene:
    """A building on a footprint of a x b tiles, (0, 0) its back corner. Solids are vertical
    intervals [bottom, top] per height-field sample (K layers), so arches and overhangs exist.
    `lo`/`hi` widen the grid (a predecessor segment for pieces that join end to end)."""
    K = 5

    def __init__(self, a, b, lo=(0, 0), hi=None, landmark=False):
        self.a, self.b = a, b
        self.i0, self.j0 = lo
        self.i1, self.j1 = hi if hi else (a, b)
        self.gw = int(round((self.i1 - self.i0) * R))
        self.gh = int(round((self.j1 - self.j0) * R))
        self.B = np.full((self.K, self.gh, self.gw), np.inf)
        self.T = np.full((self.K, self.gh, self.gw), -np.inf)
        self.prims = []
        gy, gx = np.mgrid[0:self.gh, 0:self.gw]
        self.GX = self.i0 + (gx + 0.5) / R
        self.GY = self.j0 + (gy + 0.5) / R
        self.landmark = landmark
        self.overlays = []      # (sprite RGBA by bank, gx, gy, z, anchor)
        self.decals = []        # functions(img_array, bank, helpers) drawn after painting
        self.geom = None
        # a vertical offset (px) added to every solid and overlay added while it is set: a building
        # raised on its socle or podium is built as on the ground and painted in its own heights
        self.zoff = 0.0

    # -- building the solid ------------------------------------------------------------------
    def add(self, top, paint, bot=0.0, tag=None):
        """top: heights over the grid (< 0: none); bot: the solid's underside."""
        top = np.asarray(top, float)
        bot = np.broadcast_to(np.asarray(bot, float), top.shape)
        if self.zoff:
            top = np.where(top >= 0, top + self.zoff, top)
            bot = bot + self.zoff
        here = (top >= 0) & (top > bot)
        prim = dict(paint=paint, top=np.where(here, top, -np.inf), bot=np.where(here, bot, np.inf), tag=tag,
                    zoff=self.zoff)
        self.prims.append(prim)
        placed = np.zeros(top.shape, bool)
        for k in range(self.K):
            Bk, Tk = self.B[k], self.T[k]
            ov = here & ~placed & (Bk <= top + 0.5) & (Tk >= bot - 0.5)
            Bk[ov] = np.minimum(Bk[ov], bot[ov])
            Tk[ov] = np.maximum(Tk[ov], top[ov])
            placed |= ov
        for k in range(self.K):
            Bk, Tk = self.B[k], self.T[k]
            em = here & ~placed & ~np.isfinite(Tk)
            Bk[em] = bot[em]
            Tk[em] = top[em]
            placed |= em
        while (here & ~placed).any():
            # a column with more separate solids than layers (a figure's limbs): one layer more
            self.B = np.concatenate([self.B, np.full((1, self.gh, self.gw), np.inf)])
            self.T = np.concatenate([self.T, np.full((1, self.gh, self.gw), -np.inf)])
            self.K += 1
            em = here & ~placed
            self.B[-1][em] = bot[em]
            self.T[-1][em] = top[em]
            placed |= em
        return prim

    def zmax(self):
        return float(max(np.max(p['top'][np.isfinite(p['top'])]) for p in self.prims if np.isfinite(p['top']).any()))

    def _idx(self, gx, gy):
        ix = np.floor((gx - self.i0) * R).astype(np.int64)
        iy = np.floor((gy - self.j0) * R).astype(np.int64)
        inside = (ix >= 0) & (iy >= 0) & (ix < self.gw) & (iy < self.gh)
        return np.clip(ix, 0, self.gw - 1), np.clip(iy, 0, self.gh - 1), inside

    def solid_at(self, gx, gy, z):
        ix, iy, inside = self._idx(gx, gy)
        s = np.zeros(gx.shape, bool)
        for k in range(self.K):
            s |= (self.B[k][iy, ix] <= z) & (z <= self.T[k][iy, ix])
        return s & inside

    def top_of(self, gx, gy, z):
        ix, iy, inside = self._idx(gx, gy)
        t = np.full(gx.shape, -np.inf)
        for k in range(self.K):
            Bk = self.B[k][iy, ix]
            Tk = self.T[k][iy, ix]
            c = (Bk - 0.01 <= z) & (z <= Tk + 0.01)
            t = np.where(c, Tk, t)
        return np.where(inside, t, -np.inf)

    # -- overlays ----------------------------------------------------------------------------
    def overlay(self, sprite_by_bank, gx, gy, z, anchor):
        """A delivered or hand-built sprite whose anchor lands on grid (gx, gy) at height z."""
        self.overlays.append((sprite_by_bank, gx, gy, z + self.zoff, anchor))

    # -- ray casting -------------------------------------------------------------------------
    def trace(self, extra_top=0):
        a, b = self.a, self.b
        top = int(math.ceil(self.zmax())) + 2 + extra_top
        # overlays may reach higher than the solids
        for (spr, gx, gy, z, anc) in self.overlays:
            y_top = (gx + gy) * 8 - z - anc[1]
            top = max(top, int(math.ceil(-y_top)) + 2)
        W = 16 * (a + b)
        H = top + 8 * (a + b)
        sx = (np.arange(W)[None, :] + 0.5 - 16 * b) + np.zeros((H, 1))
        sy = (np.arange(H)[:, None] + 0.5 - top) + np.zeros((1, W))
        d = sx / 16.0
        hit = np.zeros(sx.shape, bool)
        hgx = np.zeros(sx.shape)
        hgy = np.zeros(sx.shape)
        hz = np.zeros(sx.shape)
        zmax = self.zmax()
        dt = 1.0 / (2 * R)
        t = self.i1 + self.j1 + 0.01
        tlo = self.i0 + self.j0 - 0.01
        while t > tlo:
            gx = (t + d) / 2
            gy = (t - d) / 2
            z = 8 * t - sy
            live = ~hit & (z >= -0.5) & (z <= zmax + 1) & (gx >= self.i0) & (gy >= self.j0) & (gx < self.i1) & (gy < self.j1)
            if live.any():
                s = np.zeros(sx.shape, bool)
                s[live] = self.solid_at(gx[live], gy[live], z[live])
                if s.any():
                    hit |= s
                    hgx[s] = gx[s]
                    hgy[s] = gy[s]
                    hz[s] = z[s]
            t -= dt
        e = 1.0 / R
        tc = np.where(hit, self.top_of(hgx, hgy, hz), -np.inf)
        wall = hit & ((tc - hz) > 1.0)
        open_i = ~self.solid_at(hgx + e, hgy, hz)
        open_j = ~self.solid_at(hgx, hgy + e, hz)
        face = np.zeros(sx.shape, np.int8)
        right = wall & open_i & ~(open_j & (np.mod(hgy * R, 1) > np.mod(hgx * R, 1)))
        face[wall] = 1
        face[right] = 2
        prim = np.full(sx.shape, -1, np.int32)
        best = np.full(sx.shape, np.inf)
        ix, iy, _ = self._idx(hgx, hgy)
        for pid, p in enumerate(self.prims):
            T = p['top'][iy, ix]
            Bt = p['bot'][iy, ix]
            c = hit & (Bt - 0.6 <= hz) & (hz <= T + 0.6) & (T < best)
            prim[c] = pid
            best[c] = T[c]
        dzdx = np.zeros(sx.shape)
        dzdy = np.zeros(sx.shape)
        for pid, p in enumerate(self.prims):
            c = prim == pid
            if not c.any():
                continue
            T = p['top']
            ia, ja, _ = self._idx(hgx[c] + e, hgy[c])
            ib, jb, _ = self._idx(hgx[c] - e, hgy[c])
            ic, jc, _ = self._idx(hgx[c], hgy[c] + e)
            id_, jd, _ = self._idx(hgx[c], hgy[c] - e)
            t0 = T[iy[c], ix[c]]

            def nb(v):
                return np.where(np.isfinite(v), v, t0)
            dzdx[c] = (nb(T[ja, ia]) - nb(T[jb, ib])) / (2 * e * ZT)
            dzdy[c] = (nb(T[jc, ic]) - nb(T[jd, id_])) / (2 * e * ZT)
        dzdx = np.clip(dzdx, -6, 6)
        dzdy = np.clip(dzdy, -6, 6)
        self.geom = dict(gx=hgx, gy=hgy, z=hz, face=face, hit=hit, dzdx=dzdx, dzdy=dzdy,
                         sx=sx, sy=sy, prim=prim, top=top, W=W, H=H)
        return self.geom


# ================================================================================================
# Painting: every primitive paints its own pixels as (material, light 0..1, ramp steps)
# ================================================================================================
class Canvas:
    """Per-pixel paint buffers of one primitive's pass."""
    def __init__(self, ctx, bank):
        shp = ctx['sx'].shape
        self.ctx = ctx
        self.bank = bank
        self.mat = np.full(shp, -1, np.int32)
        self.light = np.zeros(shp)
        self.steps = np.zeros(shp)


def lambert(ctx):
    f = ctx['face']
    nx = np.where(f == 2, 1.0, np.where(f == 1, 0.0, -ctx['dzdx']))
    ny = np.where(f == 1, 1.0, np.where(f == 2, 0.0, -ctx['dzdy']))
    nz = np.where(f == 0, 1.0, 0.0)
    nl = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
    return np.clip((nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]) / nl, 0, 1)


def grain(ctx, amount=0.10, seed=1, pits=0.02):
    """The delivered art's grain: short horizontal dabs (2 px) and single pixels a step lighter or
    darker, the shaded faces dirtier, a few dark pits."""
    x = np.floor(ctx['sx']).astype(np.int64) + 4096
    y = np.floor(ctx['sy']).astype(np.int64) + 4096
    f = ctx['face']
    r1 = hash2(x, y, seed)
    r2 = hash2((x + (y % 2)) // 2, y, seed + 3)
    dark_p = np.where(f == 2, amount * 2.2, amount * 1.1)
    light_p = np.where(f == 2, amount * 0.4, amount * 0.9)
    g = np.where(r2 < dark_p, -1.0, np.where(r2 > 1 - light_p, 1.0, 0.0))
    g = g + np.where(r1 < amount * 0.4, -1.0, 0.0)
    g = np.where(hash2(x, y, seed + 7) < pits * np.where(f == 2, 1.6, 1.0), -2.0, g)
    return g


def levels(bank, mat, light, steps):
    """material indices + light 0..1 + steps -> ramp index arrays (per material length)."""
    idx = np.zeros(mat.shape, np.int32)
    for mi, name in enumerate(MATS):
        sel = mat == mi
        if not sel.any():
            continue
        n = len(RAMPS[name][bank]) - 1
        if n == 0:
            continue
        idx[sel] = np.clip(np.round(light[sel] * n + steps[sel]), 0, n).astype(np.int32)
    return idx


def to_rgb(bank, mat, idx):
    H, W = mat.shape
    out = np.zeros((H, W, 4), np.uint8)
    for mi, name in enumerate(MATS):
        sel = mat == mi
        if not sel.any():
            continue
        r = np.array(ramp(bank, name), np.uint8)
        out[sel, :3] = r[np.clip(idx[sel], 0, len(r) - 1)]
        out[sel, 3] = 255
    return out


def face_uv(ctx, i0, j0, w, d):
    """Wall coordinates in px: u runs left to right on screen along the face (from the face's left
    end on the lit +j face, from the front corner on the shaded +i face), v = height."""
    f = ctx['face']
    u = np.where(f == 1, (ctx['gx'] - i0) * 16, np.where(f == 2, (j0 + d - ctx['gy']) * 16, 0.0))
    return u, ctx['z']


# ---- openings and wall decoration, in face coordinates -----------------------------------------
def in_arch(u, v, uc, v0, w, h):
    """Inside a round-headed opening of width w and total height h (the head a half circle)."""
    r = w / 2.0
    spring = v0 + h - r
    rect = (np.abs(u - uc) < r) & (v >= v0) & (v < spring)
    head = ((u - uc) ** 2 + (v - spring) ** 2 < r * r) & (v >= spring)
    return rect | head


def in_rect(u, v, uc, v0, w, h):
    return (np.abs(u - uc) < w / 2.0) & (v >= v0) & (v < v0 + h)


def centres(L, n, margin=0.0):
    """n bay centres spread evenly along a face of length L (px)."""
    if n <= 0:
        return []
    step = (L - 2 * margin) / n
    return [margin + step * (k + 0.5) for k in range(n)]


class Deco:
    """A wall's decoration: a list of (face, kind, params). Applied to a Canvas by a wall painter."""
    def __init__(self):
        self.items = []

    def add(self, face, kind, **kw):
        self.items.append((face, kind, kw))
        return self

    def apply(self, cv, sel, u, v, f, wall_mat, lit_face):
        mat, light, steps = cv.mat, cv.light, cv.steps
        for (face, kind, kw) in self.items:
            on = sel & (f > 0) if face == 0 else sel & (f == face)
            if not on.any():
                continue
            if kind == 'band':        # a band of another material (brick courses), mortar lines
                m = on & (v >= kw['v0']) & (v < kw['v1'])
                mat[m] = MID[kw.get('mat', 'brick')]
                if kw.get('mortar', True):
                    vi = np.floor(v).astype(np.int64)
                    ln = m & ((vi - int(kw['v0'])) % 2 == 1)
                    steps[ln] -= 1
            elif kind == 'line':      # a string course: a light line with its shadow under
                vv = kw['v']
                m1 = on & (v >= vv) & (v < vv + kw.get('t', 1))
                steps[m1] += kw.get('light', 1)
                m2 = on & (v >= vv - 1) & (v < vv)
                steps[m2] -= kw.get('shadow', 1)
                if kw.get('mat'):
                    mat[m1] = MID[kw['mat']]
            elif kind == 'dash':      # the delivered houses' blue frieze dashes
                vi = np.floor(v)
                ui = np.floor(u)
                m = on & (vi == kw['v']) & ((ui + kw.get('ph', 0)) % kw.get('p', 6) < kw.get('n', 4))
                mat[m] = MID[kw.get('mat', 'blue')]
                light[m] = np.where(f[m] == 1, 0.7, 0.4)
                steps[m] = 0
            elif kind in ('arch', 'rect', 'door', 'slit', 'bifora', 'shutter', 'archdoor', 'oculus', 'niche', 'grille'):
                self._opening(kind, kw, on, u, v, f, mat, light, steps, wall_mat)
            elif kind == 'panel':     # a sunken panel (relief): a darker rectangle with a lit bottom edge
                for uc in (kw['uc'] if isinstance(kw['uc'], (list, tuple)) else [kw['uc']]):
                    m = on & in_rect(u, v, uc, kw['v0'], kw['w'], kw['h'])
                    steps[m] -= kw.get('depth', 1)
                    bot = on & in_rect(u, v, uc, kw['v0'], kw['w'], 1)
                    steps[bot] += 1
            elif kind == 'paint':     # any mask function -> material / steps
                m = on & kw['fn'](u, v)
                if kw.get('mat'):
                    mat[m] = MID[kw['mat']]
                if 'light' in kw:
                    light[m] = kw['light'] if not callable(kw['light']) else kw['light'](f[m])
                if 'steps' in kw:
                    steps[m] = kw['steps']
                if 'add' in kw:
                    steps[m] += kw['add']

    def _opening(self, kind, kw, on, u, v, f, mat, light, steps, wall_mat):
        ucs = kw['uc'] if isinstance(kw['uc'], (list, tuple)) else [kw['uc']]
        v0 = kw.get('v0', 0)
        w = kw.get('w', 3)
        h = kw.get('h', 6)
        fill = kw.get('fill', 'void')
        rim = kw.get('rim', 1)
        for uc in ucs:
            if kind in ('arch', 'archdoor', 'niche'):
                ins = on & in_arch(u, v, uc, v0, w, h)
                rimm = on & in_arch(u, v, uc, v0 - (0 if kind == 'archdoor' else 1), w + 2, h + 1) & ~ins
            elif kind == 'oculus':
                r = w / 2.0
                ins = on & ((u - uc) ** 2 + (v - v0 - r) ** 2 < r * r)
                rimm = on & ((u - uc) ** 2 + (v - v0 - r) ** 2 < (r + 1) ** 2) & ~ins
            elif kind == 'bifora':   # two little arches sharing a column
                ins = on & (in_arch(u, v, uc - w / 4.0 - 0.25, v0, w / 2.0 - 0.5, h) | in_arch(u, v, uc + w / 4.0 + 0.25, v0, w / 2.0 - 0.5, h))
                rimm = on & in_arch(u, v, uc, v0 - 1, w + 2, h + 1) & ~ins
            elif kind == 'slit':
                ins = on & in_rect(u, v, uc, v0, w, h)
                rimm = np.zeros_like(ins)
            else:                    # rect, door, shutter, grille
                ins = on & in_rect(u, v, uc, v0, w, h)
                rimm = on & in_rect(u, v, uc, v0 - 1, w + 2, h + 2) & ~ins
            if fill == 'void':
                mat[ins] = MID['void']
                # darker at the head, the lit face's openings a touch lighter at the foot
                hh = np.clip((v[ins] - v0) / max(1.0, h), 0, 1)
                light[ins] = np.where(hh > 0.55, 0.0, np.where(f[ins] == 1, 0.5, 0.5))
                steps[ins] = 0
            elif fill == 'niche':
                steps[ins] -= 2
            else:
                mat[ins] = MID[fill]
                light[ins] = np.where(f[ins] == 1, kw.get('fill_lit', 0.55), kw.get('fill_shade', 0.3))
                steps[ins] = 0
                if kind in ('door', 'archdoor') and fill == 'wood':
                    # planks and a dark slot between the leaves
                    pl = ins & (np.floor(u - uc + 50) % 2 == 0)
                    steps[pl] -= 1
                    mid = ins & (np.abs(u - uc) < 0.5)
                    mat[mid] = MID['void']
                    light[mid] = 0.0
            if kind == 'shutter':
                for s in (-1, 1):
                    sm = on & in_rect(u, v, uc + s * (w / 2.0 + 0.75), v0, 1.5, h)
                    mat[sm] = MID[kw.get('shutter_mat', 'wood')]
                    light[sm] = np.where(f[sm] == 1, 0.6, 0.3)
                    steps[sm] = 0
            if kind == 'grille':
                gm = ins & ((np.floor(u + 64) + np.floor(v + 64)) % 2 == 0)
                mat[gm] = MID[kw.get('grille_mat', 'wood')]
                light[gm] = 0.4
            if rim:
                rm = rimm & (mat != MID['void'])
                if kw.get('rim_mat'):
                    mat[rm] = MID[kw['rim_mat']]
                    light[rm] = np.where(f[rm] == 1, 0.8, 0.45)
                    steps[rm] = 0
                else:
                    steps[rm] += rim
            if kw.get('sill', kind in ('rect', 'shutter', 'arch', 'bifora')):
                sm = on & in_rect(u, v, uc, v0 - 1, w + 2, 1)
                steps[sm] += 1


def wall_painter(i0, j0, w, d, *, mat='stone', top='stone', z0=0.0, H=10.0, deco=None, courses=0,
                 lit=0.72, shade=0.36, topl=0.8, seed=3, cornice=True, plinth=True, grain_amt=0.07,
                 corner=True, quoins=None, top_light=None, top_grain=None):
    """Paint function for a box's walls and its flat top (top_grain: the top's own grain, a terrace)."""
    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        u, v = face_uv(ctx, i0, j0, w, d)
        v = v - z0
        L = lambert(ctx)
        light = np.where(f == 1, lit, np.where(f == 2, shade, topl if top_light is None else top_light))
        mat_a = np.where(f == 0, MID[top], MID[mat]).astype(np.int32)
        steps = grain(ctx, grain_amt, seed=seed)
        if top_grain is not None:
            steps = np.where(f == 0, grain(ctx, top_grain, seed=seed, pits=0.005), steps)
        if courses:
            vi = np.floor(v).astype(np.int64)
            ui = np.floor(u).astype(np.int64)
            course = vi // courses
            line = (f > 0) & (vi % courses == 0) & (hash2(ui // 3, vi, seed + 11) < 0.75)
            steps = steps - line * 1.0
            joint = (f > 0) & ((ui + (course % 2) * 4) % 8 == 0) & (vi % courses != 0) & (hash2(ui, course, seed + 5) < 0.6)
            steps = steps - joint * 1.0
        if cornice:
            steps = steps + ((f > 0) & (v > H - 1.0)) * 1.0
            steps = steps - ((f > 0) & (v > H - 2.0) & (v <= H - 1.0)) * 1.0
        if plinth:
            steps = steps - ((f > 0) & (v < 1.0)) * 1.0
        if corner:
            # the front corner: a light edge on the lit face, the shaded face starts darker
            uc_left = (f == 1) & ((i0 + w - ctx['gx']) * 16 < 1.0)
            uc_right = (f == 2) & ((j0 + d - ctx['gy']) * 16 < 1.0)
            steps = steps + uc_left * 1.0 - uc_right * 1.0
        if quoins:   # corner stones of another material, alternating
            qm = MID[quoins]
            vi = np.floor(v).astype(np.int64)
            ql = (f == 1) & ((i0 + w - ctx['gx']) * 16 < np.where((vi // 3) % 2 == 0, 3.0, 2.0))
            qr = (f == 2) & ((j0 + d - ctx['gy']) * 16 < np.where((vi // 3) % 2 == 0, 3.0, 2.0))
            mat_a = np.where(ql | qr, qm, mat_a)
            steps = steps + ((ql | qr) & (vi % 3 == 0)) * -1.0
        cv.mat[sel] = mat_a[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
        if deco is not None:
            deco.apply(cv, sel, u, v, f, mat, lit)
    return paint


# ================================================================================================
# Primitives. Units: tiles for gx / gy, screen px for heights (ZT px = one tile of height).
# ================================================================================================
def rect_mask(sc, i0, j0, w, d):
    return (sc.GX >= i0) & (sc.GX < i0 + w) & (sc.GY >= j0) & (sc.GY < j0 + d)


def box(sc, i0, j0, w, d, H, z0=0.0, paint=None, tag=None, **kw):
    """A block from z0 to z0 + H; kw: wall_painter's options."""
    m = rect_mask(sc, i0, j0, w, d)
    top = np.where(m, float(z0 + H), -1.0)
    p = paint or wall_painter(i0, j0, w, d, z0=z0, H=H, **kw)
    return sc.add(top, p, bot=z0, tag=tag)


def roof_painter(mat, z0, pattern='rows', seed=5, eave=True, lit_bias=0.0, ridge_mat=None, ridge_z=None, ramp_lo=0.18,
                 gable_mat=None):
    if mat == 'lead':          # pitched lead roofs: the darker grey lead with standing seams (domes keep 'lead')
        mat, pattern = 'leadroof', 'seams'
    elif mat == 'houselead':   # a house's lead roof: the same seams in the house lead's ramp
        pattern = 'seams'
    def paint(cv, sel):
        ctx = cv.ctx
        L = lambert(ctx)
        f = ctx['face']
        if pattern == 'seams':
            light = np.where(f == 0, 0.2 + 0.62 * L + lit_bias, np.where(f == 1, 0.7, 0.32))
        else:
            light = np.where(f == 0, ramp_lo + (1 - ramp_lo) * L + lit_bias, np.where(f == 1, 0.7, 0.32))
        mm = np.full(ctx['sx'].shape, MID[mat], np.int32)
        if gable_mat:
            mm = np.where(f > 0, MID[gable_mat], mm)
        steps = grain(ctx, 0.06, seed)
        zz = np.floor(ctx['z']).astype(np.int64)
        xx = np.floor(ctx['sx']).astype(np.int64) + 4096
        if pattern == 'rows':        # courses of round tiles: a dark gap every 3 px, staggered tiles
            course = zz // 3
            steps = steps - ((zz % 3) == 0) * 1.0
            steps = steps + ((((xx + course) // 2) % 2 == 0) & ((zz % 3) == 2)) * 1.0
        elif pattern == 'sheet':     # lead sheets: vertical seams every 4 px along the slope
            gxp = np.floor((ctx['gx'] + ctx['gy']) * 4).astype(np.int64)
            seam = (np.floor((ctx['gx'] - ctx['gy']) * 16 / 4).astype(np.int64) % 2 == 0) & (np.mod((ctx['gx'] - ctx['gy']) * 16, 4) < 1)
            steps = steps - seam * 1.0
        elif pattern == 'checker':
            chk = (((xx // 2) + (zz // 2)) % 2 == 0)
            steps = steps + chk * 1.0 - (~chk) * 0.0
        elif pattern == 'seams':     # standing seams down the slope: 1 px a step darker every 4 px, no streaks
            gi = np.floor(ctx['gx'] * 16 + 4096).astype(np.int64)
            gj = np.floor(ctx['gy'] * 16 + 4096).astype(np.int64)
            down_j = np.abs(ctx['dzdy']) > np.abs(ctx['dzdx'])      # a slope falling toward +j or -j
            seam = np.where(down_j, gi % 4 == 0, gj % 4 == 0)
            steps = grain(ctx, 0.015, seed, pits=0.0) - seam * 1.0
        if pattern in ('rows', 'sheet', 'checker', 'seams'):
            steps = np.where(f > 0, grain(ctx, 0.06, seed), steps)
        if eave:
            steps = steps - ((ctx['z'] - z0) < 1.2) * (2.0 if pattern == 'seams' else 1.0)
        if ridge_mat and ridge_z is not None:
            rm = ctx['z'] > ridge_z - 1.2
            mm = np.where(rm, MID[ridge_mat], mm)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = np.clip(light[sel], 0, 1)
        cv.steps[sel] = steps[sel]
    return paint


def hip_roof(sc, i0, j0, w, d, z0, rise, mat='terracotta', overhang=0.06, pattern='rows', seed=5, ridge_frac=None):
    """A hipped roof: slopes to every side, the ridge along the longer side."""
    a0, a1 = i0 - overhang, i0 + w + overhang
    b0, b1 = j0 - overhang, j0 + d + overhang
    inside = (sc.GX >= a0) & (sc.GX < a1) & (sc.GY >= b0) & (sc.GY < b1)
    dist = np.minimum.reduce([sc.GX - a0, a1 - sc.GX, sc.GY - b0, b1 - sc.GY])
    half = min(w, d) / 2 + overhang
    top = np.where(inside, z0 + rise * np.clip(dist / half, 0, 1), -1.0)
    return sc.add(top, roof_painter(mat, z0, pattern, seed), bot=z0 - 1.5)


def gable_roof(sc, i0, j0, w, d, z0, rise, along='i', mat='terracotta', overhang=0.06, pattern='rows', seed=5, gable_mat=None):
    """A gabled roof, the ridge along i or j; the gable ends are walls of the roof's material."""
    a0, a1 = i0 - overhang, i0 + w + overhang
    b0, b1 = j0 - overhang, j0 + d + overhang
    inside = (sc.GX >= a0) & (sc.GX < a1) & (sc.GY >= b0) & (sc.GY < b1)
    if along == 'i':
        dist = np.minimum(sc.GY - b0, b1 - sc.GY)
        half = d / 2 + overhang
    else:
        dist = np.minimum(sc.GX - a0, a1 - sc.GX)
        half = w / 2 + overhang
    top = np.where(inside, z0 + rise * np.clip(dist / half, 0, 1), -1.0)
    return sc.add(top, roof_painter(mat, z0, pattern, seed, gable_mat=gable_mat), bot=z0 - 1.5)


def shed_roof(sc, i0, j0, w, d, z0, rise, toward='+j', mat='terracotta', overhang=0.0, pattern='rows', seed=5):
    """A lean-to roof sloping down toward one side."""
    a0, a1 = i0 - overhang, i0 + w + overhang
    b0, b1 = j0 - overhang, j0 + d + overhang
    inside = (sc.GX >= a0) & (sc.GX < a1) & (sc.GY >= b0) & (sc.GY < b1)
    t = {'+j': (b1 - sc.GY) / (b1 - b0), '-j': (sc.GY - b0) / (b1 - b0),
         '+i': (a1 - sc.GX) / (a1 - a0), '-i': (sc.GX - a0) / (a1 - a0)}[toward]
    top = np.where(inside, z0 + rise * np.clip(t, 0, 1), -1.0)
    return sc.add(top, roof_painter(mat, z0, pattern, seed), bot=z0 - 1.5)


def parapet(sc, i0, j0, w, d, z0, height=3, mat='stone', merlon=0, t=0.09, seed=9, sides='all', period=None, lit=0.78, shade=0.38,
            cap=None):
    """A parapet ring on a flat roof; merlon > 0 cuts crenels (merlon width px, period 2*merlon)."""
    inside = rect_mask(sc, i0, j0, w, d)
    ring = np.zeros(inside.shape, bool)
    if 'all' in sides or '-i' in sides:
        ring |= sc.GX < i0 + t
    if 'all' in sides or '+i' in sides:
        ring |= sc.GX >= i0 + w - t
    if 'all' in sides or '-j' in sides:
        ring |= sc.GY < j0 + t
    if 'all' in sides or '+j' in sides:
        ring |= sc.GY >= j0 + d - t
    ring &= inside
    top = np.where(ring, z0 + height, -1.0)
    if merlon:
        per = period or 2 * merlon
        ki = np.floor((sc.GX * 16 + 0.001) / merlon).astype(int)
        kj = np.floor((sc.GY * 16 + 0.001) / merlon).astype(int)
        along_i = (sc.GY < j0 + t) | (sc.GY >= j0 + d - t)
        along_j = (sc.GX < i0 + t) | (sc.GX >= i0 + w - t)
        cut = (along_i & (ki % 2 == 1)) | (along_j & ~along_i & (kj % 2 == 1))
        top = np.where(ring & cut, z0 + height * 0.4, top)
    p = wall_painter(i0, j0, w, d, mat=mat, top=cap or mat, z0=z0, H=height, lit=lit, shade=shade, topl=0.86,
                     seed=seed, cornice=False, plinth=False, corner=False)
    return sc.add(top, p, bot=z0)


def dome_painter(ci, cj, r, z0, squash, mat, ribs=0, windows=0, win_band=(0.0, 0.16), cap=None, seed=13,
                 bands=4, grain_amt=0.03, rib_mat=None, lo=0.12, hi=0.98, piers=True, rib_px=None):
    """A dome's shading: a clean banded Lambert (lit left, dark right), a highlight, a ring of windows."""
    def paint(cv, sel):
        ctx = cv.ctx
        dx = ctx['gx'] - ci
        dy = ctx['gy'] - cj
        hz = (ctx['z'] - z0) / (ZT * squash)
        nz = np.clip(hz, 0, None) / max(squash, 1e-3)
        nl = np.sqrt(dx * dx + dy * dy + nz * nz) + 1e-9
        L = np.clip((dx * LIGHT[0] + dy * LIGHT[1] + nz * LIGHT[2]) / nl, 0, 1)
        light = lo + (hi - lo) * L
        mm = np.full(ctx['sx'].shape, MID[mat], np.int32)
        steps = grain(ctx, grain_amt, seed, pits=0.005)
        ang = np.arctan2(dy, dx)
        elev = np.clip(hz / max(r, 1e-6), 0, 1)
        if ribs and rib_px:      # straight meridians rib_px wide (px of plan), up to near the crown
            dphi = (((ang / (2 * np.pi) * ribs) + 0.5) % 1.0 - 0.5) * 2 * np.pi / ribs
            rib = (np.abs(dphi) * np.hypot(dx, dy) * 16 < rib_px) & (elev < 0.86) & (elev > win_band[1] + 0.05)
            if rib_mat:
                mm = np.where(rib, MID[rib_mat], mm)
            else:
                steps = steps - rib * 1.0
        elif ribs:
            ph = (ang / (2 * np.pi) * ribs) % 1.0
            rib = (np.abs(ph - 0.5) > 0.44) & (elev < 0.93) & (elev > win_band[1] + 0.04)
            if rib_mat:
                mm = np.where(rib, MID[rib_mat], mm)
            else:
                steps = steps - rib * 1.0
        if windows:
            band = (elev > win_band[0]) & (elev < win_band[1])
            ph = (ang / (2 * np.pi) * windows) % 1.0
            win = band & (np.abs(ph - 0.5) < 0.25)
            mm = np.where(win, MID['glass'], mm)
            light = np.where(win, np.where(L > 0.5, 0.5, 0.0), light)
            steps = np.where(win, 0, steps)
            if piers:
                pier = band & ~win
                steps = steps + pier * 1.0
            rim = (elev >= win_band[1]) & (elev < win_band[1] + 0.05)
            steps = steps + rim * 1.0
        if cap:
            crown = np.hypot(dx, dy) < max(0.07, 0.09 * r)
            mm = np.where(crown, MID[cap], mm)
            light = np.where(crown, 0.8, light)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    return paint


def dome(sc, ci, cj, r, z0, mat='lead', squash=1.0, **kw):
    rho = np.hypot(sc.GX - ci, sc.GY - cj)
    top = np.where(rho < r, z0 + ZT * squash * np.sqrt(np.clip(r * r - rho * rho, 0, None)), -1.0)
    return sc.add(top, dome_painter(ci, cj, r, z0, squash, mat, **kw), bot=z0 - 0.5)


def half_dome(sc, ci, cj, r, z0, facing, mat='lead', squash=1.0, **kw):
    """A semi-dome (a quarter sphere) against a wall, opening toward `facing`."""
    dx = sc.GX - ci
    dy = sc.GY - cj
    rho = np.hypot(dx, dy)
    side = {'+i': dx >= 0, '-i': dx < 0, '+j': dy >= 0, '-j': dy < 0}[facing]
    top = np.where((rho < r) & side, z0 + ZT * squash * np.sqrt(np.clip(r * r - rho * rho, 0, None)), -1.0)
    return sc.add(top, dome_painter(ci, cj, r, z0, squash, mat, **kw), bot=z0 - 0.5)


def half_shell(sc, ci, cj, ru, rw, z0, rise, theta, mat='lead', ribs=0, rib_px=1.0, windows=0,
               win_band=(0.0, 0.2), lo=0.12, hi=0.98, grain_amt=0.02, seed=17):
    """A semi-dome on an ellipse: the quarter of an ellipsoid (ru out from its wall, rw along it, `rise`
    z px high) whose flat side is the wall through (ci, cj), opening toward the angle theta (radians in
    the grid: 0 = +i, pi/2 = +j). Banded Lambert shading, ribs from the crown, windows at its foot."""
    ct, st = math.cos(theta), math.sin(theta)
    dx = sc.GX - ci
    dy = sc.GY - cj
    u = dx * ct + dy * st
    w = -dx * st + dy * ct
    q2 = (u / ru) ** 2 + (w / rw) ** 2
    top = np.where((u >= 0) & (q2 < 1), z0 + rise * np.sqrt(np.clip(1 - q2, 0, None)), -1.0)
    Hz = rise / ZT

    def paint(cv, sel):
        ctx = cv.ctx
        ex = ctx['gx'] - ci
        ey = ctx['gy'] - cj
        uu = ex * ct + ey * st
        ww = -ex * st + ey * ct
        zz = np.clip((ctx['z'] - z0) / ZT, 0, None)
        nu, nw, nz = uu / ru ** 2, ww / rw ** 2, zz / Hz ** 2
        ngx, ngy = nu * ct - nw * st, nu * st + nw * ct
        nl = np.sqrt(ngx * ngx + ngy * ngy + nz * nz) + 1e-9
        L = np.clip((ngx * LIGHT[0] + ngy * LIGHT[1] + nz * LIGHT[2]) / nl, 0, 1)
        light = lo + (hi - lo) * L
        mm = np.full(ctx['sx'].shape, MID[mat], np.int32)
        steps = grain(ctx, grain_amt, seed, pits=0.005)
        elev = np.clip(zz / Hz, 0, 1)
        ang = np.arctan2(ww / rw, np.maximum(uu, 0) / ru)          # -pi/2 .. pi/2 across the shell
        if ribs:
            dphi = (((ang / np.pi * ribs) + 0.5) % 1.0 - 0.5) * np.pi / ribs
            rib = (np.abs(dphi) * np.hypot(uu, ww) * 16 < rib_px) & (elev < 0.86) & (elev > win_band[1] + 0.05)
            steps = steps - rib * 1.0
        if windows:
            band = (elev > win_band[0]) & (elev < win_band[1])
            ph = ((ang + np.pi / 2) / np.pi * windows) % 1.0
            win = band & (np.abs(ph - 0.5) < 0.25)
            mm = np.where(win, MID['glass'], mm)
            light = np.where(win, np.where(L > 0.5, 0.5, 0.0), light)
            steps = np.where(win, 0, steps)
            steps = steps + (band & ~win) * 1.0
            rim = (elev >= win_band[1]) & (elev < win_band[1] + 0.06)
            steps = steps + rim * 1.0
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    return sc.add(top, paint, bot=z0 - 0.5)


def half_drum(sc, ci, cj, ru, rw, z0, h, theta, mat='ochre', windows=0, win=(2, 8), win_w=0.2, **kw):
    """The curved wall under a half_shell: half an elliptic cylinder from z0, h px high, opening toward
    theta; `windows` arched lights across it between the heights win (v0, v1)."""
    ct, st = math.cos(theta), math.sin(theta)
    dx = sc.GX - ci
    dy = sc.GY - cj
    u = dx * ct + dy * st
    w = -dx * st + dy * ct
    m = (u >= 0) & ((u / ru) ** 2 + (w / rw) ** 2 < 1)
    top = np.where(m, float(z0 + h), -1.0)
    wfn = None
    if windows:
        full = drum_windows(2 * windows, win[0], win[1], win_w)
        wfn = lambda ang, v: full(ang - theta + np.pi / 2, v)
    return sc.add(top, cyl_painter(ci, cj, z0, h, mat, windows=wfn, **kw), bot=z0)


def cyl_painter(ci, cj, z0, h, mat, top_mat=None, flutes=0, bands=(), windows=None, seed=19, rim=True,
                lo=0.2, hi=0.88, top_light=0.85, grain_amt=0.05, spiral=None, edge_dark=True):
    def paint(cv, sel):
        ctx = cv.ctx
        dx = ctx['gx'] - ci
        dy = ctx['gy'] - cj
        f = ctx['face']
        side = f > 0
        nl = np.hypot(dx, dy) + 1e-9
        Ls = np.clip((dx * LIGHT[0] + dy * LIGHT[1]) / nl / np.hypot(LIGHT[0], LIGHT[1]), -1, 1)
        light = np.where(side, lo + (hi - lo) * (0.5 + 0.5 * Ls), top_light)
        mm = np.full(ctx['sx'].shape, MID[mat], np.int32)
        if top_mat:
            mm = np.where(~side, MID[top_mat], mm)
        steps = grain(ctx, grain_amt, seed)
        v = ctx['z'] - z0
        ang = np.arctan2(dy, dx)
        if flutes:
            fl = side & (np.abs(((ang / (2 * np.pi) * flutes) % 1.0) - 0.5) > 0.38)
            steps = steps - fl * 1.0
        for bnd in bands:
            b0, b1, bm = bnd[:3]
            bb = side & (v >= b0) & (v < b1)
            if bm == 'light':
                steps = steps + bb * 1.0
            elif bm == 'dark':
                steps = steps - bb * 1.0
            else:
                mm = np.where(bb, MID[bm], mm)
                if len(bnd) > 3:
                    steps = np.where(bb, bnd[3], steps)
        if spiral is not None:
            m2, s2 = spiral(ang, v, side)
            mm = np.where(m2 >= 0, m2, mm)
            steps = steps + s2
        if rim:
            steps = steps + (side & (v > h - 1.0)) * 1.0
            steps = steps - (side & (v < 1.0)) * 1.0
        if windows is not None:
            code = windows(ang, v)
            mm = np.where(code == 1, MID['void'], mm)
            light = np.where(code == 1, np.where(Ls > 0.2, 0.5, 0.0), light)
            steps = np.where(code == 1, 0, steps)
            steps = np.where(code == 2, steps + 1.0, steps)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    return paint


def cylinder(sc, ci, cj, r, z0, h, mat='stone', **kw):
    rho = np.hypot(sc.GX - ci, sc.GY - cj)
    top = np.where(rho < r, float(z0 + h), -1.0)
    return sc.add(top, cyl_painter(ci, cj, z0, h, mat, **kw), bot=z0)


def polygon_prism(sc, ci, cj, r, z0, h, n=8, rot=0.0, paint=None, mat='stone', **kw):
    """A regular n-gon prism (the octagon's drum)."""
    dx = sc.GX - ci
    dy = sc.GY - cj
    ang = np.arctan2(dy, dx) - rot
    sector = 2 * np.pi / n
    a_ = np.mod(ang + sector / 2, sector) - sector / 2
    rho = np.hypot(dx, dy) * np.cos(a_)
    m = rho < r * math.cos(math.pi / n)
    top = np.where(m, float(z0 + h), -1.0)
    return sc.add(top, paint or cyl_painter(ci, cj, z0, h, mat, **kw), bot=z0)


def cone(sc, ci, cj, r, z0, rise, mat='lead', n=0, seed=23, pattern='rows'):
    """A cone (n = 0) or an n-sided pyramid."""
    dx = sc.GX - ci
    dy = sc.GY - cj
    if n:
        ang = np.arctan2(dy, dx)
        sector = 2 * np.pi / n
        a_ = np.mod(ang + sector / 2, sector) - sector / 2
        rho = np.hypot(dx, dy) * np.cos(a_) / math.cos(math.pi / n)
    else:
        rho = np.hypot(dx, dy)
    top = np.where(rho < r, z0 + rise * (1 - rho / r), -1.0)
    return sc.add(top, roof_painter(mat, z0, pattern, seed), bot=z0 - 0.5)


def pyramid(sc, i0, j0, w, d, z0, rise, mat='lead', pattern='sheet', seed=27):
    return hip_roof(sc, i0, j0, w, d, z0, rise, mat=mat, overhang=0.0, pattern=pattern, seed=seed)


def arcade_slab(sc, i0, j0, w, d, H, *, along='i', bays=3, z0=0.0, arch_w=None, arch_h=None,
                mat='stone', topmat=None, seed=31, deco=None, pierce=True, margin=0.0, sill=0.0, **kw):
    """A wall slab pierced by `bays` round arches running through it (real openings: what is behind
    shows through). Arches along i open on the +j face (and the -j face); along j on the +i face.
    sill > 0 closes each opening below that height (a parapet, a balustrade)."""
    L = (w if along == 'i' else d) * 16
    pitch = (L - 2 * margin) / bays
    aw = arch_w if arch_w is not None else pitch * 0.62
    ah = arch_h if arch_h is not None else H * 0.75
    m = rect_mask(sc, i0, j0, w, d)
    u = ((sc.GX - i0) if along == 'i' else (j0 + d - sc.GY)) * 16
    k = np.floor((u - margin) / pitch)
    uc = margin + (k + 0.5) * pitch
    r = aw / 2.0
    spr = ah - r
    du = np.abs(u - uc)
    inside_bays = (u >= margin) & (u < L - margin)
    head = np.where(du < r, spr + np.sqrt(np.clip(r * r - du * du, 0, None)), -1.0)
    hole = m & inside_bays & (du < r)
    top = np.where(m, float(z0 + H), -1.0)
    p = wall_painter(i0, j0, w, d, mat=mat, top=topmat or mat, z0=z0, H=H, seed=seed, deco=deco, **kw)
    if not pierce:
        return sc.add(top, p, bot=z0)
    sc.add(top, p, bot=np.where(hole, z0 + head, z0))
    if sill > 0:
        sc.add(np.where(hole, z0 + sill, -1.0), p, bot=z0)
    return None


# ================================================================================================
# Sprites reused from the delivered art
# ================================================================================================
_img_cache = {}


def load_rgba(path):
    if path not in _img_cache:
        _img_cache[path] = Image.open(path).convert('RGBA')
    return _img_cache[path]


def zone_frame(bank, name):
    z = manifest(bank)['zones'][ZONE]
    im = load_rgba(PUBLIC / BANKS[bank] / z['image'])
    f = z['frames'][name]
    return im.crop((f['x'], f['y'], f['x'] + f['w'], f['y'] + f['h'])), (f['anchorX'], f['anchorY'])


def recolour(sprite, bank, mat, lo_pct=3, hi_pct=97, gamma=1.0, keep_dark=None):
    """Re-ink a sprite into one material ramp by luminance rank (keeps its alpha, opaque only)."""
    a = np.array(sprite.convert('RGBA'))
    rr = np.array(ramp(bank, mat), np.uint8)
    lum = a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11
    vis = a[..., 3] > 127
    if not vis.any():
        return sprite
    lo, hi = np.percentile(lum[vis], lo_pct), np.percentile(lum[vis], hi_pct)
    t = np.clip((lum - lo) / max(1.0, hi - lo), 0, 1) ** gamma
    idx = np.clip(np.round(t * (len(rr) - 1)), 0, len(rr) - 1).astype(int)
    out = np.zeros_like(a)
    out[..., :3] = rr[idx]
    out[..., 3] = np.where(vis, 255, 0)
    if keep_dark is not None:
        out[vis & (lum < keep_dark), :3] = ramp(bank, 'dark')[0]
    return Image.fromarray(out, 'RGBA')


def horses_sprite():
    return load_rgba(PUBLIC / 'sprites' / 'plunder' / 'world' / 'hippodrome_horses.png')


def pixels_sprite(rows, palette, bank):
    """A tiny hand-pixelled sprite: rows of characters, palette char -> (material, ramp index)."""
    H = len(rows)
    W = max(len(r) for r in rows)
    a = np.zeros((H, W, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                mat, k = palette[ch]
                rr = ramp(bank, mat)
                a[y, x, :3] = rr[max(0, min(len(rr) - 1, k if k >= 0 else len(rr) + k))]
                a[y, x, 3] = 255
    return Image.fromarray(a, 'RGBA')


CROSS_ROWS = ['  1  ', ' 141 ', '  2  ', '13431', '  2  ', '  2  ', '  1  ']
CROSS_PAL = {'1': ('gilt', 1), '2': ('gilt', 2), '3': ('gilt', 3), '4': ('gilt', -1)}


def cross_sprite(bank, big=False):
    rows = CROSS_ROWS if not big else ['   1   ', '  141  ', '   3   ', ' 13431 ', '1344431', ' 13431 ', '   3   ', '   2   ', '   2   ', '   1   ']
    s = pixels_sprite(rows, CROSS_PAL, bank)
    return s


# ================================================================================================
# Painting a traced scene into an image
# ================================================================================================
def paint_scene(sc, bank):
    """The scene's pixels (H x W x 4) and its hit mask; edges are worked out on the whole scene."""
    g = sc.geom
    ctx = dict(g)
    ctx['bank'] = bank
    cv = Canvas(ctx, bank)
    prim = g['prim']
    for pid, p in enumerate(sc.prims):
        sel = prim == pid
        if sel.any():
            if p['zoff']:       # painted in its own heights (a building on its socle)
                c2 = dict(ctx)
                c2['z'] = ctx['z'] - p['zoff']
                cv.ctx = c2
            p['paint'](cv, sel)
            cv.ctx = ctx
    hit = g['hit'] & (cv.mat >= 0)
    mat = np.where(hit, cv.mat, -1)
    idx = levels(bank, np.maximum(mat, 0), cv.light, cv.steps)
    depth = np.where(hit, g['gx'] + g['gy'], -1e9)
    face = g['face']
    # inner lines: where a nearer mass overlaps a farther one the farther pixel darkens; on a
    # landmark a big jump in depth is drawn in the gate's ink (houses keep dark brown, never black)
    behind_any = np.zeros(hit.shape, bool)
    behind_big = np.zeros(hit.shape, bool)
    for (dy_, dx_) in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        nb_d = np.roll(depth, (dy_, dx_), (0, 1))
        nb_p = np.roll(prim, (dy_, dx_), (0, 1))
        nb_h = np.roll(hit, (dy_, dx_), (0, 1))
        behind_any |= hit & nb_h & (nb_p != prim) & (nb_d > depth + 0.2)
        behind_big |= hit & nb_h & (nb_d > depth + 0.9)
    soft = cv.mat == MID['void']
    idx = np.where(behind_any & ~soft, idx - 2, idx)
    if sc.landmark:
        mat = np.where(behind_big & ~soft, MID['ink'], mat)
    # silhouette: bottom and right edges dark brown on houses; top-left edges catch the light
    up = np.zeros_like(hit)
    up[1:, :] = hit[:-1, :]
    dn = np.zeros_like(hit)
    dn[:-1, :] = hit[1:, :]
    lf = np.zeros_like(hit)
    lf[:, 1:] = hit[:, :-1]
    rt = np.zeros_like(hit)
    rt[:, :-1] = hit[:, 1:]
    bottom = hit & ~dn
    rside = hit & ~rt & ~bottom
    topl = hit & (~up | ~lf) & ~bottom & ~rside & ~soft
    idx = np.where(topl & (face != 2), idx + 1, idx)
    if not sc.landmark:
        edge = (bottom | rside) & ~soft
        mat = np.where(edge, MID['edge'], mat)
        idx = np.where(edge, np.where(face == 1, 1, 0), idx)
    idx = clamp_idx(bank, np.maximum(mat, 0), idx)
    return to_rgb(bank, np.where(hit, mat, -1), idx), hit


def clamp_idx(bank, mat, idx):
    out = idx.copy()
    for mi, name in enumerate(MATS):
        sel = mat == mi
        if sel.any():
            out[sel] = np.clip(idx[sel], 0, len(RAMPS[name][bank]) - 1)
    return out


def ink_ring(alpha):
    """The 1 px ring outside a silhouette (4-neighbourhood)."""
    al = alpha
    grow = al.copy()
    grow[1:, :] |= al[:-1, :]
    grow[:-1, :] |= al[1:, :]
    grow[:, 1:] |= al[:, :-1]
    grow[:, :-1] |= al[:, 1:]
    return grow & ~al


def neighbours(mask):
    g = mask.copy()
    g[1:, :] |= mask[:-1, :]
    g[:-1, :] |= mask[1:, :]
    g[:, 1:] |= mask[:, :-1]
    g[:, :-1] |= mask[:, 1:]
    return g


def compose_overlays(arr, sc, bank):
    top = sc.geom['top']
    b = sc.b
    img = Image.fromarray(arr, 'RGBA')
    for (spr, gx, gy, z, anc) in sc.overlays:
        s = spr(bank)
        x = int(round((gx - gy) * 16 + 16 * b - anc[0]))
        y = int(round((gx + gy) * 8 - z + top - anc[1]))
        layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
        layer.alpha_composite(s, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
        img.alpha_composite(layer)
    return np.array(img)


# ================================================================================================
# Frames: a building drawn for both banks, cut to the engine's frame, checked
# ================================================================================================
class Kind:
    def __init__(self, name, a, b, build, landmark=False, join=None, note='', plate=None):
        self.name, self.a, self.b, self.build, self.landmark, self.join, self.note = name, a, b, build, landmark, join, note
        # the ground the building stands on, over its whole footprint where nothing else stands
        # (the footprint blocks whole tiles: no ground that looks walkable may show)
        self.plate = plate or ('stone', 'stone', 'flags')


def ground_plate(sc, plate, seed=991, h=1.0):
    """A paved (or grassed) footing 1 px high over the scene's whole grid, where no other solid
    stands on the ground."""
    side, top_mat, pattern = plate
    occupied = np.zeros(sc.GX.shape, bool)
    for p in sc.prims:
        occupied |= (p['bot'] <= 0.5) & (p['top'] >= 0.5)
    top = np.where(~occupied, h, -1.0)

    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        mm = np.where(f == 0, MID[top_mat], MID[side]).astype(np.int32)
        light = np.where(f == 0, 0.6, np.where(f == 1, 0.48, 0.28))
        steps = grain(ctx, 0.05, seed)
        if pattern == 'flags':
            g3 = ctx['gx'] * 3 + 64
            h3 = ctx['gy'] * 3 + 64 + 0.5 * np.floor(g3)
            line = (f == 0) & ((np.mod(g3, 1) < 0.07) | (np.mod(h3, 1) < 0.07))
            steps = steps - line * 1.0
        elif pattern == 'grass':
            x = np.floor(ctx['sx']).astype(np.int64) + 4096
            y = np.floor(ctx['sy']).astype(np.int64) + 4096
            cl = hash2(x // 2, y, seed + 1)
            steps = np.where(f == 0, np.where(cl < 0.3, -1.0, np.where(cl > 0.85, 1.0, 0.0)), steps)
            light = np.where(f == 0, 0.45, light)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    sc.add(top, paint, bot=0.0)


def footprint_cover(a, b, arr):
    """The share of the footprint's ground diamond the frame hides (the engine's test wants 0.97)."""
    h, w = arr.shape[:2]
    P = [(16 * b, h - 8 * (a + b)), (16 * (a + b), h - 8 * b), (16 * a, h), (0, h - 8 * a)]
    ys, xs = np.mgrid[0:h, 0:w]
    X, Y = xs + 0.5, ys + 0.5
    inside = np.ones((h, w), bool)
    for n in range(4):
        (x1, y1), (x2, y2) = P[n], P[(n + 1) % 4]
        inside &= (x2 - x1) * (Y - y1) - (y2 - y1) * (X - x1) >= 0
    return float((arr[..., 3][inside] > 0).mean())


# The footprint blocks whole tiles: along every edge of it something solid must rise at least
# EDGE_MIN px (the projection's z) right at the edge, or the dog bumps into ground that looks walkable.
EDGE_MIN = 4.0   # px of height (z) along every edge of a footprint
EDGE_TOL = 2     # samples = 1 px: a wall may stand 0-1 px inside the edge (and its corner)
EDGES = ('+j', '+i', '-j', '-i')


def edge_profile(sc, a, b, ground_only=False):
    """The height field (top of the highest solid) along the 4 edges of the frame's own footprint
    (a joined piece's predecessor segment left out), each sample the highest within EDGE_TOL samples.
    ground_only: only solids standing on the ground (open arches, arcades, jetties at the edge show)."""
    T = sc.T if not ground_only else np.where(sc.B <= 0.5, sc.T, -np.inf)
    T = np.where(np.isfinite(T), T, -1.0).max(axis=0)
    ox, oy = int(round(-sc.i0 * R)), int(round(-sc.j0 * R))
    H = T[oy:oy + b * R, ox:ox + a * R]
    P = np.pad(H, EDGE_TOL, constant_values=-1.0)
    L = H.copy()
    for dy in range(2 * EDGE_TOL + 1):
        for dx in range(2 * EDGE_TOL + 1):
            L = np.maximum(L, P[dy:dy + H.shape[0], dx:dx + H.shape[1]])
    return {'+j': L[-1, :], '+i': L[:, -1], '-j': L[0, :], '-i': L[:, 0]}


def render_kind(kind):
    """Returns {bank: RGBA array (h x w)} for one catalogue kind (its scene kept in kind.scene)."""
    a, b = kind.a, kind.b
    if kind.join == 'i':
        sc = Scene(a, b, lo=(-a, 0), landmark=kind.landmark)
        kind.build(sc, -a, 0, False)
        kind.build(sc, 0, 0, True)
    elif kind.join == 'j':
        sc = Scene(a, b, lo=(0, -b), landmark=kind.landmark)
        kind.build(sc, 0, -b, False)
        kind.build(sc, 0, 0, True)
    else:
        sc = Scene(a, b, landmark=kind.landmark)
        kind.build(sc, 0, 0, True)
    ground_plate(sc, kind.plate)
    kind.scene = sc
    g = sc.trace()
    own = None
    if kind.join:
        own = g['hit'] & (g['gx'] >= 0) & (g['gy'] >= 0)
    out = {}
    for bank in BANKS:
        arr, hit = paint_scene(sc, bank)
        if sc.overlays:
            arr = compose_overlays(arr, sc, bank)
        if kind.landmark:
            al = arr[..., 3] > 0
            ring = ink_ring(al)
            if own is not None:
                kept = own | (al & ~hit)        # overlays belong to the piece
                ring &= neighbours(kept)
            arr = arr.copy()
            arr[ring, :3] = hexrgb(INK)
            arr[ring, 3] = 255
            if own is not None:
                drop = hit & ~own
                arr[drop] = 0
        elif own is not None:
            arr = arr.copy()
            arr[hit & ~own] = 0
        out[bank] = arr
    return out


def front_edge_y(w, h, a, x):
    """The y of the footprint's front edges at image column centre x (+0.5)."""
    xc = x + 0.5
    return np.where(xc <= 16 * a, h - 8 * a + xc / 2.0, h - (xc - 16 * a) / 2.0)


def check_frame(name, a, b, arr):
    """The engine contract: w = (a + b) 16, nothing below the two front edges by more than 3 px."""
    h, w = arr.shape[:2]
    problems = []
    if w != 16 * (a + b):
        problems.append(f'{name}: width {w} != {16 * (a + b)}')
    al = arr[..., 3] > 0
    ys, xs = np.nonzero(al)
    over = (ys + 1) - front_edge_y(w, h, a, xs)
    worst = float(over.max()) if len(over) else 0.0
    if worst > 3.0:
        problems.append(f'{name}: overhangs the street by {worst:.1f} px')
    return problems, worst


# ================================================================================================
# Atlas, manifest
# ================================================================================================
def pack(frames, max_w=ATLAS_MAX_W, gap=1):
    """Shelf packing, tallest first; frames 1 px apart and 1 px from the atlas edge."""
    order = sorted(frames, key=lambda n: (-frames[n].shape[0], -frames[n].shape[1], n))
    rects = {}
    x, y, shelf_h, used_w = gap, gap, 0, 0
    for n in order:
        h, w = frames[n].shape[:2]
        if x + w + gap > max_w:
            x = gap
            y += shelf_h + gap
            shelf_h = 0
        rects[n] = (x, y, w, h)
        x += w + gap
        used_w = max(used_w, x)
        shelf_h = max(shelf_h, h)
    H = y + shelf_h + gap
    return rects, used_w, H


def atlas_image(frames, rects, W, H):
    out = np.zeros((H, W, 4), np.uint8)
    for n, (x, y, w, h) in rects.items():
        out[y:y + h, x:x + w] = frames[n]
    return out


def png_bytes(arr):
    bio = io.BytesIO()
    Image.fromarray(arr, 'RGBA').save(bio, format='PNG', optimize=False, compress_level=9)
    return bio.getvalue()


def buildings_entry(order, rects, kinds_by_name):
    frames = {}
    for n in order:
        x, y, w, h = rects[n]
        k = kinds_by_name[n]
        frames[n] = {'x': x, 'y': y, 'w': w, 'h': h, 'anchorX': 16 * k.a, 'anchorY': h}
    return {'image': ATLAS_NAME, 'frames': frames}


def manifest_with_buildings(raw, entry):
    """The manifest's text with the zone's "buildings" entry inserted (or replaced) after its
    "terrain" line; every other byte kept (line ends and indentation as the file has them)."""
    nl = '\r\n' if '\r\n' in raw else '\n'
    lines = raw.split(nl)
    zone_line = f'    "{ZONE}": {{'
    zi = lines.index(zone_line)
    ti = next(k for k in range(zi, len(lines)) if lines[k].startswith(f'      "terrain": "{ZONE}-terrain.png"'))
    k = ti + 1
    if lines[k].startswith('      "buildings": {'):
        e = k
        while lines[e] not in ('      }', '      },'):
            e += 1
        more = lines[e].endswith(',')
        del lines[k:e + 1]
    else:
        more = lines[ti].endswith(',')
    lines[ti] = f'      "terrain": "{ZONE}-terrain.png",'
    body = json.dumps({'buildings': entry}, indent=2).split('\n')[1:-1]
    body = ['    ' + ln for ln in body]
    if more:
        body[-1] += ','
    lines[ti + 1:ti + 1] = body
    return nl.join(lines)


# ================================================================================================
# More primitives for the landmarks
# ================================================================================================
def frustum(sc, ci, cj, w0, w1, z0, z1, paint=None, mat='granite', cap=None, **kw):
    """A tapered square shaft (an obelisk): half-width w0 at z0 to w1 at z1 (tiles), centre (ci, cj).
    Its steep sides are painted as walls (the lit +j side, the shaded +i side)."""
    s_ = np.maximum(np.abs(sc.GX - ci), np.abs(sc.GY - cj))
    t = np.clip((w0 - s_) / max(1e-6, w0 - w1), 0, 1)
    top = np.where(s_ < w0, z0 + t * (z1 - z0), -1.0)
    def paint_(cv, sel):
        ctx = cv.ctx
        dx = ctx['gx'] - ci
        dy = ctx['gy'] - cj
        f = np.where(ctx['z'] > z1 - 0.6, 0, np.where(dy >= dx, 1, 2)).astype(np.int8)
        ctx2 = dict(ctx)
        ctx2['face'] = f
        cv2 = Canvas(ctx2, cv.bank)
        (paint or wall_painter(ci - w0, cj - w0, 2 * w0, 2 * w0, mat=mat, top=cap or mat, z0=z0, H=z1 - z0, **kw))(cv2, sel)
        cv.mat[sel] = cv2.mat[sel]
        cv.light[sel] = cv2.light[sel]
        cv.steps[sel] = cv2.steps[sel]
    return sc.add(top, paint_, bot=z0)


def tiers(sc, i0, j0, w, d, *, rise_toward='-i', steps_n=7, z_lo=4, z_hi=28, mat='marble', seed=91, tread_hi=None):
    """Hippodrome seating: steps rising toward one side. Each step: a riser (wall) and a tread (top)."""
    m = rect_mask(sc, i0, j0, w, d)
    if rise_toward == '-i':
        t = (i0 + w - sc.GX) / w
    elif rise_toward == '-j':
        t = (j0 + d - sc.GY) / d
    elif rise_toward == '+i':
        t = (sc.GX - i0) / w
    else:
        t = (sc.GY - j0) / d
    k = np.clip(np.floor(t * steps_n), 0, steps_n - 1)
    zk = z_lo + (k + 1) * (z_hi - z_lo) / steps_n
    top = np.where(m, zk, -1.0)
    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        zz = ctx['z']
        light = np.where(f == 1, 0.5, np.where(f == 2, 0.26, 0.8))
        steps = grain(ctx, 0.05, seed)
        mm = np.full(ctx['sx'].shape, MID[mat], np.int32)
        # the nosing of each tread a step lighter, the riser's foot two steps darker (seat shadows)
        st = (z_hi - z_lo) / steps_n
        rel = np.mod(zz - z_lo, st)
        steps = steps + ((f > 0) & (rel > st - 1.0)) * 1.0
        steps = steps - ((f > 0) & (rel < 1.2)) * 2.0
        # stairs every 32 px along the run (lighter steps), vomitoria (dark doorways) between them
        run = (ctx['gy'] if rise_toward in ('-i', '+i') else ctx['gx']) * 16
        aisle = np.mod(run, 32) < 3
        steps = steps + (aisle & (f == 0)) * 1.0 - (aisle & (f > 0)) * 1.0
        kz = np.floor((zz - z_lo) / st)
        vom = (f > 0) & (np.abs(np.mod(run, 32) - 16) < 2.6) & (kz == steps_n // 2) & (rel < st - 1.5)
        mm = np.where(vom, MID['void'], mm)
        light = np.where(vom, 0.2, light)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    return sc.add(top, paint, bot=0.0)


def vaulted_block(sc, i0, j0, w, d, H, *, w_i=None, w_j=None, spring=None, mat='marble', seed=81, deco=None, **kw):
    """A block pierced by two crossing barrel vaults (a tetrapylon): one passage along i (through the
    +i face), one along j (through the +j face)."""
    m = rect_mask(sc, i0, j0, w, d)
    ci, cj = i0 + w / 2, j0 + d / 2
    ri = (w_i if w_i is not None else d * 0.5) / 2    # the passage along i: half its width in j (tiles)
    rj = (w_j if w_j is not None else w * 0.5) / 2
    spr = spring if spring is not None else H * 0.45
    hz = np.zeros(sc.GX.shape)
    in_i = np.abs(sc.GY - cj) < ri
    in_j = np.abs(sc.GX - ci) < rj
    head_i = spr + ZT * np.sqrt(np.clip(ri * ri - (sc.GY - cj) ** 2, 0, None)) * 0.9
    head_j = spr + ZT * np.sqrt(np.clip(rj * rj - (sc.GX - ci) ** 2, 0, None)) * 0.9
    hz = np.where(in_i, head_i, hz)
    hz = np.where(in_j, np.maximum(hz, head_j), hz)
    top = np.where(m, float(H), -1.0)
    p = wall_painter(i0, j0, w, d, mat=mat, top=kw.pop('topmat', mat), z0=0, H=H, seed=seed, deco=deco, **kw)
    return sc.add(top, p, bot=np.where(in_i | in_j, hz, 0.0))


def column(sc, ci, cj, r, z0, h, mat='marble', capital='marble', base=True, seed=101, lo=0.25, hi=0.92, **kw):
    """A column: a base, a shaft (a cylinder), a capital (a slightly wider block)."""
    if base:
        box(sc, ci - r * 1.5, cj - r * 1.5, r * 3, r * 3, 2, z0=z0, mat=mat, top=mat, cornice=False, plinth=False,
            corner=False, seed=seed, lit=0.8, shade=0.45)
    cylinder(sc, ci, cj, r, z0 + (2 if base else 0), h - (5 if base else 3), mat=mat, seed=seed + 1, rim=False, lo=lo, hi=hi, **kw)
    box(sc, ci - r * 1.6, cj - r * 1.6, r * 3.2, r * 3.2, 3, z0=z0 + h - 3, mat=capital, top=capital, cornice=False,
        plinth=False, corner=False, seed=seed + 2, lit=0.9, shade=0.5)


def colonnade(sc, i0, j0, length, along, n, r, z0, h, **kw):
    for k in range(n):
        t = (k + 0.5) / n * length
        if along == 'i':
            column(sc, i0 + t, j0, r, z0, h, seed=101 + k, **kw)
        else:
            column(sc, i0, j0 + t, r, z0, h, seed=101 + k, **kw)


# ================================================================================================
# The catalogue: landmarks (each: build(scene, offset i, offset j, primary))
# ================================================================================================
E = 1.0 / 16          # one px of inset (keeps the ink outline inside the frame)
ST = 18               # a storey of wall, px


def bands(z0, z1, every=14, thick=3, start=None, face=0, mat='brick'):
    """Deco items: brick courses (the Theodosian banding) from z0 to z1."""
    out = []
    v = (start if start is not None else z0 + every // 2)
    while v + thick <= z1:
        out.append((face, 'band', dict(v0=v, v1=v + thick, mat=mat)))
        v += every
    return out


def deco_of(*groups):
    d = Deco()
    for items in groups:
        for (face, kind, kw) in items:
            d.add(face, kind, **kw)
    return d


def ov_cross(sc, gx, gy, z, big=False):
    s = cross_sprite('current', big)
    sc.overlay(lambda bank: cross_sprite(bank, big), gx, gy, z, (s.width // 2, s.height - 1))


def drum_windows(n, v0, v1, width=0.22):
    return lambda ang, v: np.where((v > v0) & (v < v1) & (np.abs(((ang / (2 * np.pi) * n) % 1) - 0.5) < width), 1, 0)


def closed_door(d, face, uc, w, h, *, v0=0, step=2, arch=True, rim_mat='stone', step_mat='stone'):
    """A closed wooden door on its step (a solid footprint: no opening to the ground): the step `step` px
    high, a px wider than the door either side (its tread a lit line), the leaves above it (planks, the
    dark slot between them), framed by rim_mat."""
    d.add(face, 'archdoor' if arch else 'door', uc=uc, v0=v0 + step, w=w, h=h, fill='wood', rim_mat=rim_mat)
    if step:
        d.add(face, 'paint', fn=lambda u, v: in_rect(u, v, uc, v0, w + 2, step), mat=step_mat,
              light=lambda f: np.where(f == 1, 0.6, 0.3), steps=0)
        d.add(face, 'paint', fn=lambda u, v: in_rect(u, v, uc, v0 + step - 1, w + 2, 1), add=1)
    return d


def shop_window_items(face, uc, w, h, *, v0=0, sill=5, rim_mat='wood', goods_mats=('terracotta', 'goods', 'blue', 'red'),
                      seed=0):
    """A shop's open front that is not a way in, as Deco items: a counter `sill` px high across its foot (wood
    planks, its top edge lit, jars standing on it), above it the shallow shop and its back wall close behind
    (dark wood panelling, lit, never the void), a lit shelf with its goods on it, the void only as the lintel's
    shadow along the head (2 px). With sill=0 the counter is in front of it (a street counter)."""
    lt = lambda a, b: (lambda f: np.where(f == 1, a, b))
    items = [(face, 'rect', dict(uc=uc, v0=v0, w=w, h=h, fill='wood', fill_lit=0.36, fill_shade=0.2, rim_mat=rim_mat,
                                 sill=False))]
    top = v0 + h
    items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, v0 + sill, w, h - sill) & (np.mod(np.floor(u - uc + 64), 3) == 0),
                                      add=-1)))
    shelf = v0 + sill + max(3, (h - sill) // 2)
    if shelf < top - 3:
        items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, shelf, w, 1), mat='wood', light=lt(0.72, 0.42), steps=0)))
        n_ = len(goods_mats)

        def on_shelf(k):
            def fn(u, v):
                ui = np.floor(u - uc + w / 2.0 + 64).astype(np.int64) - 64
                return in_rect(u, v, uc, shelf + 1, w - 1, 2) & (ui % 3 != 2) & (((ui // 3) + seed) % n_ == k)
            return fn
        for k, m in enumerate(goods_mats):
            items.append((face, 'paint', dict(fn=on_shelf(k), mat=m, light=lt(0.78, 0.5), steps=0)))
    items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, top - 2, w, 2), mat='void', light=0.5, steps=0)))
    if sill:
        items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, v0, w + 2, sill), mat='wood', light=lt(0.6, 0.32),
                                          steps=0)))
        items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, v0, w + 2, sill) & (np.mod(np.floor(u - uc + 64), 4) == 0),
                                          add=-1)))
        items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, v0 + sill - 1, w + 2, 1), add=2)))
        items.append((face, 'paint', dict(fn=lambda u, v: in_rect(u, v, uc, v0 + sill, w - 2, 2)
                                          & (np.mod(np.floor(u - uc + w / 2.0 + 64) + seed, 4) == 1), mat='terracotta',
                                          light=lt(0.82, 0.5), steps=0)))
    return items


def shop_window(d, face, uc, w, h, **kw):
    for ucc in (uc if isinstance(uc, (list, tuple)) else [uc]):
        for it in shop_window_items(face, ucc, w, h, **kw):
            d.add(it[0], it[1], **it[2])
    return d


def alcoves(d, face, ucs, *, sill=5, w=5, h=18, stairs=()):
    """Arched openings in a wall's foot that are not passages (the Hippodrome's outer arcade: its shops and
    stairs): the wall closed `sill` px up under each (a lit line on its top), the inside dark brown (the
    back wall), a step darker in the shadow of the head and of the left jamb, ink under the head; in the
    bays listed in `stairs` (indices) a stair rising inside from the left foot (lit treads), in the others
    a shop's shelf and its jars."""
    v0 = sill
    spring = v0 + h - w / 2.0
    for n_, uc in enumerate(ucs):
        x0 = uc - w / 2.0

        def ins(u, v, uc=uc):
            return in_arch(u, v, uc, v0, w, h) & (v < spring - 1)
        d.add(face, 'arch', uc=uc, v0=v0, w=w, h=h, fill='void')
        d.add(face, 'paint', fn=ins, mat='void', light=1.0, steps=0)
        d.add(face, 'paint', fn=lambda u, v, ins=ins, x0=x0: ins(u, v) & ((u - x0 < 1) | (v >= spring - 3)), mat='void',
              light=0.5, steps=0)
        if n_ in stairs:
            def stair(u, v, ins=ins, x0=x0):
                return ins(u, v) & (v - v0 < 2 * np.floor(u - x0) + 2)

            def tread(u, v, ins=ins, x0=x0):
                return stair(u, v) & (v - v0 >= 2 * np.floor(u - x0) + 1)
            d.add(face, 'paint', fn=stair, mat='wood', light=0.55, steps=0)
            d.add(face, 'paint', fn=tread, mat='stone', light=0.55, steps=0)
        else:
            d.add(face, 'paint', fn=lambda u, v, ins=ins: ins(u, v) & (np.floor(v) == v0 + 6), mat='wood', light=0.6, steps=0)
            d.add(face, 'paint', fn=lambda u, v, ins=ins, x0=x0: ins(u, v) & ((np.floor(v) == v0 + 7) | (np.floor(v) == v0 + 8))
                  & ((np.floor(u - x0) == 1) | (np.floor(u - x0) == 3)), mat='terracotta', light=0.85, steps=0)
    return d


def socle(sc, oi, oj, a, b, h, mat='marble', top=None, seed=105, lit=0.8, shade=0.44, courses=0, paving=True,
          top_light=0.72, inset=E):
    """A raised base the size of the footprint, flush with its edges (E in, for the ink outline): lit and
    shaded risers, a 1 px cornice line at its top and a dark line at its foot, its top paved. A building
    on it is built with sc.zoff = h. The footprint blocks whole tiles: no ground that looks walkable shows.
    Its risers are always clearly darker than its top (the lit one two ramp steps or more, the shaded darker
    still), so a step up reads in both banks."""
    i0, j0, w, d = oi + inset, oj + inset, a - 2 * inset, b - 2 * inset
    lit = min(lit, top_light - 0.24)
    shade = min(shade, lit - 0.18)
    wp = wall_painter(i0, j0, w, d, mat=mat, top=top or mat, z0=0.0, H=h, seed=seed, lit=lit, shade=shade,
                      courses=courses, cornice=True, plinth=True, top_light=top_light, grain_amt=0.04)

    def paint(cv, sel):
        wp(cv, sel)
        if paving:
            ctx = cv.ctx
            f = ctx['face']
            g3 = ctx['gx'] * 3 + 64
            h3 = ctx['gy'] * 3 + 64 + 0.5 * np.floor(g3)
            line = sel & (f == 0) & ((np.mod(g3, 1) < 0.07) | (np.mod(h3, 1) < 0.07))
            cv.steps[line] -= 1
    return box(sc, i0, j0, w, d, h, paint=paint)


def podium(sc, oi, oj, a, b, steps, mat='marble', seed=110, dark_rect=None):
    """A stepped podium the size of the footprint: steps (inset tiles, top z px), the lowest flush with the
    edges (E in). Lit treads at the ramp's top, the lit risers three steps under them (their nosing one
    lighter), the shaded risers darker still, a dark line at the foot of each riser (the tread's back
    edge) so the steps read in both banks. dark_rect (i0, j0, w, d): the top tread in deep shade
    there (the floor under a vault). Returns the top's height."""
    z = 0.0
    for k, (ins, h) in enumerate(steps):
        e = max(ins, E)
        i0, j0, w, d = oi + e, oj + e, a - 2 * e, b - 2 * e
        wp = wall_painter(i0, j0, w, d, mat=mat, top=mat, z0=z, H=h - z, seed=seed + k, lit=0.56, shade=0.3,
                          top_light=0.97, cornice=False, plinth=True, corner=False, grain_amt=0.04)
        last = k == len(steps) - 1

        def paint(cv, sel, wp=wp, last=last, z_=z, h_=h):
            wp(cv, sel)
            ctx = cv.ctx
            f = ctx['face']
            # the nosing: the riser's top row a step lighter on the lit face (the tread's edge catches the light)
            nose = sel & (f == 1) & (ctx['z'] > h_ - 1.0)
            cv.steps[nose] += 1
            if last and dark_rect is not None:
                ri0, rj0, rw, rd = dark_rect
                m = sel & (f == 0) & (ctx['gx'] >= ri0) & (ctx['gx'] < ri0 + rw) & (ctx['gy'] >= rj0) & (ctx['gy'] < rj0 + rd)
                cv.steps[m] -= 2
        box(sc, i0, j0, w, d, h - z, z0=z, paint=paint)
        z = h
    return z


def talus(sc, i0, j0, w, d, h_edge, h_top, run, mat='stone', seed=255):
    """A sloping base (a batter) round a tower: h_edge px high at the rectangle's edge, rising to h_top
    over `run` tiles inward; its slope shaded by the light, its courses every 3 px."""
    m = rect_mask(sc, i0, j0, w, d)
    dist = np.minimum.reduce([sc.GX - i0, i0 + w - sc.GX, sc.GY - j0, j0 + d - sc.GY])
    top = np.where(m, h_edge + (h_top - h_edge) * np.clip(dist / run, 0, 1), -1.0)

    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        L = lambert(ctx)
        light = np.where(f == 1, 0.7, np.where(f == 2, 0.34, 0.16 + 0.74 * L))
        steps = grain(ctx, 0.05, seed)
        zz = np.floor(ctx['z'] + 64).astype(np.int64)
        steps = steps - ((zz % 3 == 0) & (f == 0)) * 1.0
        steps = steps - ((f > 0) & (ctx['z'] < 1.0)) * 1.0
        cv.mat[sel] = MID[mat]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    return sc.add(top, paint, bot=0.0)


def finial_sprite(bank):
    rows = [' 3 ', '343', ' 3 ', ' 2 ', '121']
    return pixels_sprite(rows, {'1': ('gilt', 1), '2': ('gilt', 2), '3': ('gilt', 3), '4': ('gilt', -1)}, bank)


def pediment(sc, i0, j0, w, d, z0, rise, mat='marble', roof='lead', overhang=0.02, seed=135):
    """A classical pediment over a porch: a gable along j, its +j triangle in marble outlined in ink, a
    gilt wreath in the tympanum, a gilt finial on the apex."""
    a0, a1 = i0 - overhang, i0 + w + overhang
    half = w / 2 + overhang
    prim = gable_roof(sc, i0, j0, w, d, z0, rise, along='j', mat=roof, overhang=overhang, seed=seed, gable_mat=mat)
    rp = prim['paint']

    def paint(cv, sel):
        rp(cv, sel)
        ctx = cv.ctx
        f = ctx['face']
        gx = ctx['gx']
        top_here = z0 + rise * np.clip(np.minimum(gx - a0, a1 - gx) / half, 0, 1)
        g = sel & (f > 0)
        border = g & ((top_here - ctx['z'] < 1.5) | (ctx['z'] - z0 < 1.0))
        cv.mat[border] = MID['ink']
        cv.light[border] = 0
        cv.steps[border] = 0
        u = (gx - (i0 + w / 2)) * 16
        v = ctx['z'] - z0 - rise * 0.38
        rr = u * u + v * v
        wr = g & (rr < 2.6 ** 2) & (rr > 1.1 ** 2)
        cv.mat[wr] = MID['gilt']
        cv.light[wr] = np.where(f[wr] == 1, 0.8, 0.5)
        cv.steps[wr] = 0
    prim['paint'] = paint
    s = finial_sprite('current')
    sc.overlay(finial_sprite, i0 + w / 2, j0 + d, z0 + rise - 1, (s.width // 2, s.height - 1))
    return prim


HS_DOME_RISE = 22.0      # Hagia Sophia's great dome: its rise over the ring of windows (px), huge and shallow


def hagia_sophia(sc, oi, oj, primary):
    """6 x 6: the Great Church as it stood in 1204 (no minarets: they are Ottoman), on its paved precinct,
    seen from the south-west: a broad, low cascade of lead roofs under the great dome. The long axis runs
    along i; its west front faces +i (the low outer narthex, its nine doors closed bronze, the Imperial Door
    in the middle), the east is behind at -i. The aisles and galleries are one massive block over the whole
    plan; the four great buttress piers stand out from its long sides at the square's corners, rising to
    about the dome's foot with their tops sloping outward; the central square rises only a little over them
    (on +j and -j its tympana under the great arches); the two great half-domes lean on it west (+i, the one
    on the west face) and east, each with its two smaller exedrae, stepping down to the galleries' roofs; the
    great dome, the widest thing on the roof, sits on its ring of forty windows almost on the mass."""
    T = 7
    socle(sc, oi, oj, 6, 6, T, mat='stone', top='marble', seed=29, lit=0.76, shade=0.4)
    sc.zoff = T
    wall, roofm = 'ochre', 'lead'
    bi0, bi1, bj0, bj1 = 0.15, 5.25, 0.55, 5.45         # the body: aisles below, galleries above
    BH = 56                                             # its walls
    si0, si1, sj0, sj1 = 1.05, 4.45, 1.3, 4.7           # the central square under the dome
    ci, cj = (si0 + si1) / 2, (sj0 + sj1) / 2
    RH = 13                                             # the ring of forty windows
    HS = 111                                            # the square's walls (the tympana's top, the dome's foot)
    HD0, RU, RW = 82, 0.75, 1.4                          # the half-domes: spring (their crowns at HS - 2), depth, half-width
    NH = 34                                             # the narthex
    # the outer narthex: one storey, nine doors closed in bronze, the Imperial Door (gilt frame) in the middle
    L = (bj1 - bj0) * 16
    nd = Deco()
    for it in bands(0, NH, every=12, thick=2, start=11):
        nd.add(it[0], it[1], **it[2])
    nd.add(2, 'archdoor', uc=L / 2, v0=0, w=13, h=27, fill='gilt', rim_mat='gilt')
    nd.add(2, 'archdoor', uc=L / 2, v0=0, w=11, h=25, fill='bronze', rim_mat='gilt')
    side = [L / 2 + s_ * (10.5 + 6.5 * k) for s_ in (-1, 1) for k in range(4)]
    nd.add(2, 'arch', uc=side, v0=21, w=3, h=7)
    nd.add(0, 'line', v=30, light=1, shadow=1)
    for f_, ucs in ((2, side), (1, [4.4])):
        nd.add(f_, 'archdoor', uc=ucs, v0=0, w=4, h=16, fill='bronze', fill_lit=0.42, fill_shade=0.3)
        nd.add(f_, 'paint', fn=lambda u, v, ucs=ucs: np.any([in_arch(u, v, c, 0, 4, 16) for c in ucs], axis=0) & (np.floor(v) == 7),
               mat='gilt', light=0.8, steps=0)
    box(sc, oi + bi1, oj + bj0, 6 - E - bi1, bj1 - bj0, NH, mat=wall, top=roofm, deco=nd, seed=31, courses=4, lit=0.74,
        shade=0.42, grain_amt=0.05)
    shed_roof(sc, oi + bi1 - 0.02, oj + bj0 - 0.02, 6 - E - bi1 + 0.02, bj1 - bj0 + 0.04, NH, 7, toward='+i', mat=roofm)
    # the body: arched aisle windows, the galleries' paired windows, the west gallery's over the narthex
    bd = Deco()
    for uc in centres((bi1 - bi0) * 16, 9, 3):
        bd.add(1, 'arch', uc=uc, v0=8, w=5, h=15)
        bd.add(1, 'bifora', uc=uc, v0=36, w=7, h=15)
    for uc in centres((bj1 - bj0) * 16, 7, 4):
        bd.add(2, 'arch', uc=uc, v0=NH + 9, w=4, h=12)
    bd.add(0, 'line', v=32, light=1, shadow=1)
    for it in bands(0, BH, every=12, thick=2, start=3):
        bd.add(it[0], it[1], **it[2])
    box(sc, oi + bi0, oj + bj0, bi1 - bi0, bj1 - bj0, BH, mat=wall, top=roofm, deco=bd, seed=33, courses=4, lit=0.74,
        shade=0.42, grain_amt=0.05)
    # the galleries' lead roofs: low lean-to's from the outer walls up to the square (12 px over the walls there)
    hb = min(bi1 - bi0, bj1 - bj0) / 2 + 0.04
    hip_roof(sc, oi + bi0, oj + bj0, bi1 - bi0, bj1 - bj0, BH, 14 * hb / (sj0 - bj0 + 0.04), mat=roofm, overhang=0.04)
    # the four great buttress piers at the square's corners, out from the long sides to the footprint's edges,
    # stepping down outward in three stages, each under a lead cap sloping outward: from about the dome's foot
    # by the square, to just over the galleries' walls where they stand out from them
    PW = 0.7
    stages = ((0.0, 0.42, HS - 9), (0.42, sj0 - bj0, BH + 20), (sj0 - bj0, sj0 - E, BH + 6))   # (from, to the square, top)
    for pi in (si0 - PW / 2, si1 - PW / 2):
        for sd in ('-j', '+j'):
            for n_, (d0, d1, zt) in enumerate(stages):
                pj0, pj1 = (sj0 - d1, sj0 - d0) if sd == '-j' else (sj1 + d0, sj1 + d1)
                pd = deco_of(bands(0, zt, every=12, thick=2, start=3))
                if n_ == 2:
                    pd.add(1, 'slit', uc=PW * 8, v0=zt - 18, w=1, h=8)
                    pd.add(1, 'arch', uc=PW * 8, v0=18, w=3, h=11)
                box(sc, oi + pi, oj + pj0, PW, pj1 - pj0, zt - 4, mat=wall, top=roofm, deco=pd, seed=35 + n_, courses=4,
                    lit=0.76, shade=0.4, grain_amt=0.05)
                shed_roof(sc, oi + pi - 0.02, oj + pj0 - 0.02, PW + 0.04, pj1 - pj0 + 0.04, zt - 4, 5, toward=sd, mat=roofm)
    # the central square: on +j and -j the tympana under the great arches (the arch in relief, two rows of
    # windows in it); on +i and -i the great arches round the half-domes
    cw = (si1 - si0) * 16
    r_ = cw / 2 - 2.5
    vc = HS - 3 - r_

    def great_arch(u, v, a=0.0, b=2.2):        # the arch's ring and its jambs, a..b px in from its outer edge
        du = np.abs(u - cw / 2)
        rr = np.where(v > vc, np.hypot(du, v - vc), du)
        return (v > vc - 8) & (rr > r_ - b) & (rr <= r_ - a)

    def shell_arch(u, v, a=0.0, b=2.2):        # on +i, the arch round the half-dome (its outline + a..b px)
        q = np.hypot((u - cw / 2) / (RW * 16 + 0.5), (v - HD0) / (HS - 2 - HD0 + 0.5))
        return (v > HD0) & (q > 1 + a / 26) & (q <= 1 + b / 26)
    cd = Deco()
    cd.add(1, 'paint', fn=lambda u, v: great_arch(u, v, 0.0, 2.6), mat='brick', light=0.62, steps=0)
    cd.add(1, 'paint', fn=lambda u, v: great_arch(u, v, 2.6, 3.6), add=2)
    cd.add(1, 'paint', fn=lambda u, v: great_arch(u, v, -1.0, 0.0), add=-1)
    cd.add(2, 'paint', fn=lambda u, v: shell_arch(u, v, 1.0, 3.2), add=2)
    cd.add(2, 'paint', fn=lambda u, v: shell_arch(u, v, 3.2, 4.4), add=-1)
    for uc in centres(cw, 7, 8):
        cd.add(1, 'arch', uc=uc, v0=HS - 34, w=3, h=9)
    for uc in centres(cw, 5, 15):
        cd.add(1, 'arch', uc=uc, v0=HS - 22, w=4, h=11)
    for it in bands(BH, HS, every=12, thick=2, start=BH + 6):
        cd.add(it[0], it[1], **it[2])
    box(sc, oi + si0, oj + sj0, si1 - si0, sj1 - sj0, HS, mat=wall, top=roofm, deco=cd, seed=37, courses=4, lit=0.74,
        shade=0.42, grain_amt=0.05)
    hip_roof(sc, oi + si0, oj + sj0, si1 - si0, sj1 - sj0, HS, 12, mat=roofm, overhang=0.03)
    # the half-domes, west (+i) and east (-i): quarter-ellipsoids leaning on the square, springing over the
    # galleries' roofs from a band of five windows, their crowns at the square's top; the exedrae, smaller and
    # lower, on their diagonals
    for (x0, th) in [(si1, 0.0), (si0, math.pi)]:
        half_drum(sc, oi + x0, oj + cj, RU, RW, BH, HD0 - BH, th, mat=wall, windows=5, win=(HD0 - BH - 11, HD0 - BH - 3),
                  win_w=0.17, bands=((HD0 - BH - 2, HD0 - BH, 'light'),), seed=39, lo=0.3, hi=0.95, top_mat=roofm)
        half_shell(sc, oi + x0, oj + cj, RU, RW, HD0, HS - 2 - HD0, th, mat=roofm, ribs=8, rib_px=1.1, lo=0.12)
        for sg in (-1, 1):
            phi = sg * math.radians(56)
            ex = x0 + math.cos(th) * RU * math.cos(phi)
            ey = cj + RW * math.sin(phi)
            eth = th + (-sg if th else sg) * math.radians(45)
            er = 0.42
            half_drum(sc, oi + ex, oj + ey, er, er, BH - 4, 14, eth, mat=wall, windows=3, win=(5, 11), win_w=0.18,
                      bands=((12, 14, 'light'),), seed=40, lo=0.3, hi=0.95, top_mat=roofm)
            half_shell(sc, oi + ex, oj + ey, er, er, BH + 10, 12, eth, mat=roofm, ribs=4, rib_px=1.0, lo=0.15)
    # the ring of forty windows between their buttresses, and the great dome, huge and shallow on it
    r = (si1 - si0) / 2
    cylinder(sc, oi + ci, oj + cj, r - 0.06, HS, RH, mat=wall, windows=drum_windows(40, 3, RH - 2, 0.2),
             bands=((RH - 2, RH, 'light'),), seed=41, lo=0.3, hi=0.96)
    nb = 20
    for k in range(nb):
        a_ = 2 * np.pi * (k + 0.5) / nb
        bx, by = ci + (r - 0.04) * math.cos(a_), cj + (r - 0.04) * math.sin(a_)
        box(sc, oi + bx - 0.07, oj + by - 0.07, 0.14, 0.14, RH - 3, z0=HS, mat=wall, top=wall, cornice=False,
            plinth=False, corner=False, seed=42, lit=0.84, shade=0.44)
    sq = HS_DOME_RISE / (ZT * (r - 0.04))
    dome(sc, oi + ci, oj + cj, r - 0.04, HS + RH, mat=roofm, squash=sq, ribs=20, rib_px=1.0, cap='gilt',
         grain_amt=0.02, lo=0.12, hi=1.0)
    if primary:
        ov_cross(sc, oi + ci, oj + cj, HS + RH + ZT * sq * (r - 0.04) - 1, big=True)
    sc.zoff = 0


def hagia_eirene(sc, oi, oj, primary):
    """4 x 3: Saint Irene, a red-brick basilica on a stone socle: aisles under lean-to roofs, the nave
    gabled to the west (+i, its door), the apse at -i, a high drum and its dome, a lower west dome."""
    T = 6
    socle(sc, oi, oj, 4, 3, T, mat='stone', seed=43, lit=0.76, shade=0.4)
    sc.zoff = T
    brick, stone, roofm = 'brick', 'stone', 'terracotta'

    def win_row(face, L, n, v0, w, h, margin=3):
        return [(face, 'arch', dict(uc=uc, v0=v0, w=w, h=h, rim_mat='stone')) for uc in centres(L, n, margin)]
    i0, i1 = 0.55, 4 - E
    for (j0, d, side) in [(E, 0.8 - E, '-j'), (2.2, 0.8 - E, '+j')]:
        ad = deco_of(bands(0, 44, every=11, thick=2, start=4, mat=stone), win_row(1, (i1 - i0) * 16, 6, 14, 4, 13),
                     win_row(2, d * 16, 1, 14, 4, 13))
        box(sc, oi + i0, oj + j0, i1 - i0, d, 44, mat=brick, top=roofm, deco=ad, seed=43, lit=0.72, shade=0.38)
        shed_roof(sc, oi + i0 - 0.02, oj + j0 - 0.02, i1 - i0 + 0.04, d + 0.04, 44, 8, toward=side, mat=roofm)
    nd = deco_of(bands(0, 80, every=11, thick=2, start=4, mat=stone), win_row(1, (i1 - i0) * 16, 6, 56, 4, 13))
    nd.add(2, 'archdoor', uc=1.4 * 8, v0=0, w=10, h=30, fill='wood', rim_mat='stone')
    nd.add(2, 'arch', uc=1.4 * 8, v0=40, w=8, h=16, rim_mat='stone')
    nd.add(2, 'arch', uc=[1.4 * 8 - 7.5, 1.4 * 8 + 7.5], v0=56, w=3, h=10, rim_mat='stone')
    box(sc, oi + i0, oj + 0.8, i1 - i0, 1.4, 76, mat=brick, top=roofm, deco=nd, seed=44, lit=0.72, shade=0.38)
    gable_roof(sc, oi + i0 - 0.02, oj + 0.77, i1 - i0 + 0.02, 1.46, 76, 12, along='i', mat=roofm, gable_mat='brick')
    # the apse behind (-i): a half drum with its half-dome
    cylinder(sc, oi + 0.62, oj + 1.5, 0.6, 0, 56, mat=brick, top_mat=roofm, windows=drum_windows(9, 18, 32, 0.14),
             bands=((8, 10, 'stone', 0), (44, 46, 'stone', 0)), seed=45)
    half_dome(sc, oi + 0.62, oj + 1.5, 0.6, 56, '-i', mat=roofm, squash=1.0, lo=0.15)
    # the high drum and the dome; a lower dome over the west bay
    cylinder(sc, oi + 1.75, oj + 1.5, 0.78, 76, 26, mat=brick, top_mat='lead', windows=drum_windows(12, 6, 20, 0.2),
             bands=((0, 2, 'stone', 0), (24, 26, 'stone', 0)), seed=46, lo=0.25, hi=0.92)
    dome(sc, oi + 1.75, oj + 1.5, 0.84, 102, mat='lead', squash=0.92, ribs=12, rib_px=1.0, cap='gilt', lo=0.12)
    cylinder(sc, oi + 3.15, oj + 1.5, 0.5, 76, 12, mat=brick, top_mat='lead', windows=drum_windows(8, 3, 10, 0.2), seed=47)
    dome(sc, oi + 3.15, oj + 1.5, 0.52, 88, mat='lead', squash=0.85, ribs=8, rib_px=1.0, lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.75, oj + 1.5, 102 + ZT * 0.92 * 0.84 - 1)
    sc.zoff = 0


def boukoleon(sc, oi, oj, primary):
    """7 x 3: the palace of the Lion's Mouth on the sea wall, on its stone terrace: two end pavilions of
    three storeys (big arched windows, lead roofs), the central range between them with an open arcade
    over the forecourt (+j), a loggia and its balcony above, a roof terrace with orange trees and a belvedere."""
    T = 8
    socle(sc, oi, oj, 7, 3, T, mat='stone', top='marble', seed=50, lit=0.74, shade=0.38, courses=4)
    sc.zoff = T
    mar = 'marble'
    for (i0, w) in [(E, 1.62 - E), (5.38, 1.62 - E)]:
        d = deco_of(bands(0, 96, every=16, thick=2, start=14, mat='brick'))
        d.add(1, 'arch', uc=centres(w * 16, 2, 3), v0=10, w=8, h=15, rim_mat='marble')
        d.add(1, 'arch', uc=centres(w * 16, 2, 3), v0=36, w=8, h=20, rim_mat='marble')
        d.add(1, 'bifora', uc=centres(w * 16, 2, 3), v0=68, w=9, h=18, rim_mat='marble')
        d.add(2, 'arch', uc=centres(2.5 * 16, 3, 3), v0=10, w=7, h=14, rim_mat='marble')
        d.add(2, 'arch', uc=centres(2.5 * 16, 3, 3), v0=36, w=7, h=19, rim_mat='marble')
        d.add(2, 'bifora', uc=centres(2.5 * 16, 3, 3), v0=68, w=8, h=17, rim_mat='marble')
        d.add(0, 'line', v=31, light=1, shadow=1, t=2)
        d.add(0, 'line', v=63, light=1, shadow=1, t=2)
        box(sc, oi + i0, oj + 0.2, w, 2.5, 96, mat=mar, top='lead', deco=d, seed=51, lit=0.8, shade=0.44, quoins='brick')
        hip_roof(sc, oi + i0 - 0.03, oj + 0.17, w + 0.06, 2.56, 96, 12, mat='lead', overhang=0.0)
    # the central range: the hall behind, an open arcade below (the forecourt's portico), the loggia above
    i0, w = 1.62, 3.76
    SB = 5                                              # the arcade's stylobate: the porch floor a step up
    d = deco_of(bands(0, 62, every=15, thick=2, start=14, mat='brick'))
    d.add(0, 'line', v=30, light=1, shadow=1, t=2)
    box(sc, oi + i0, oj + 0.25, w, 1.6, 62, mat=mar, top='stone', deco=d, seed=52, lit=0.8, shade=0.44)
    sty = Deco().add(0, 'paint', fn=lambda u, v: v >= SB - 1, add=2)
    sp = box(sc, oi + i0, oj + 1.85, w, 0.42, SB, mat=mar, top='marble', deco=sty, seed=59, corner=False, cornice=False,
             lit=0.56, shade=0.32, top_light=0.42)
    sp_paint = sp['paint']

    def sty_paint(cv, sel):
        sp_paint(cv, sel)
        nose = sel & (cv.ctx['face'] == 0) & (cv.ctx['gy'] > oj + 2.27 - 1.3 / 16)
        cv.light[nose] = 0.95
    sp['paint'] = sty_paint
    arcade_slab(sc, oi + i0, oj + 1.85, w, 0.42, 30, along='i', bays=6, margin=1, arch_w=8, arch_h=24, mat=mar, seed=53,
                deco=deco_of(bands(0, 30, every=15, thick=2, start=14, mat='brick')), lit=0.82, shade=0.45, corner=False,
                sill=SB)
    ld = Deco()
    for uc in centres(w * 16, 3, 4):
        ld.add(1, 'arch', uc=[uc - 7, uc + 7], v0=6, w=5, h=16, rim_mat='marble')
        ld.add(1, 'archdoor', uc=uc, v0=0, w=7, h=22, fill='wood', rim_mat='gilt')
        ld.add(1, 'paint', fn=lambda u, v, uc=uc: in_arch(u, v, uc, 0, 7, 22) & (v >= 17), mat='glass', light=0.5, steps=0)
    ld.add(0, 'line', v=30, light=1, shadow=1)
    box(sc, oi + i0, oj + 1.85, w, 0.42, 32, z0=30, mat=mar, top='stone', deco=ld, seed=54, lit=0.8, shade=0.44, corner=False)
    # the balcony: one marble slab along the loggia on corbels, a balustrade of little posts
    cd = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 4 == 0) & (v < 2), add=-2)
    box(sc, oi + i0 + 0.1, oj + 2.27, w - 0.2, 0.3, 3, z0=27, mat=mar, top='marble', cornice=False, plinth=False, seed=55,
        deco=cd, lit=0.88, shade=0.48, corner=False)
    bal = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 3 == 0) & (v < 4), add=-3)
    box(sc, oi + i0 + 0.1, oj + 2.53, w - 0.2, 0.05, 5, z0=30, mat=mar, top='marble', cornice=False, plinth=False, seed=56,
        deco=bal, lit=0.9, shade=0.5, corner=False)
    # the roof terrace: a balustrade, potted orange trees, the belvedere
    parapet(sc, oi + i0, oj + 0.25, w, 2.02, 62, 4, mat=mar, t=0.06, sides=('-j', '+j'))
    for k in range(4):
        pi = i0 + 0.5 + k * 0.92
        cylinder(sc, oi + pi, oj + 1.95, 0.08, 62, 3, mat='terracotta', seed=57 + k)
        dome(sc, oi + pi, oj + 1.95, 0.15, 65, mat='foliage', squash=1.1, lo=0.15)
    bd = Deco()
    bd.add(1, 'arch', uc=centres(1.4 * 16, 3, 2), v0=3, w=4, h=10, rim_mat='marble')
    bd.add(2, 'arch', uc=centres(0.9 * 16, 2, 2), v0=3, w=4, h=10, rim_mat='marble')
    box(sc, oi + 2.8, oj + 0.45, 1.4, 0.9, 18, z0=62, mat=mar, top='lead', deco=bd, seed=58, lit=0.8, shade=0.42, quoins='brick')
    hip_roof(sc, oi + 2.76, oj + 0.41, 1.48, 0.98, 80, 8, mat='lead', overhang=0.0)
    sc.zoff = 0


def palace_hall(sc, oi, oj, primary):
    """4 x 3: a palace hall on its marble terrace, long and low: one tall storey of arched windows
    (gilt rims, a porphyry band), a lead hip roof, and an arcaded portico toward +i on the terrace.
    Kept low (PALACE_HALL_TOP): the hall at (24, 12) stands in front of the 7.5 Doge's places by the
    last chest, and a frame taller than 100 px hides them (tests/clearNear.test.ts)."""
    T = 5
    socle(sc, oi, oj, 4, 3, T, mat='marble', seed=60, lit=0.82, shade=0.46)
    sc.zoff = T
    mar = 'marble'
    H = 29
    jw = 3 - 2 * E
    d = Deco()
    for uc in centres(2.95 * 16, 6, 3):
        d.add(1, 'arch', uc=uc, v0=6, w=5, h=17, rim_mat='gilt')
    for uc in centres(jw * 16, 5, 3):
        d.add(2, 'arch', uc=uc, v0=6, w=5, h=17, rim_mat='gilt')
    d.add(0, 'band', v0=2, v1=4, mat='porphyry', mortar=False)
    d.add(0, 'line', v=H - 3, light=1, shadow=1)
    box(sc, oi + E, oj + E, 3.0 - E, jw, H, mat=mar, top='lead', deco=d, seed=61, lit=0.8, shade=0.44)
    hip_roof(sc, oi + E - 0.02, oj + E - 0.02, 3.04 - E, jw + 0.04, H, PALACE_HALL_TOP - T - H, mat='lead', overhang=0.0)
    # the portico toward +i: an arcade on the terrace, its roof a parapeted walk
    arcade_slab(sc, oi + 3.0, oj + E, 4 - E - 3.0, jw, 21, along='j', bays=5, margin=2, arch_w=8, arch_h=16, mat=mar, seed=62,
                lit=0.84, shade=0.46, sill=5)
    parapet(sc, oi + 3.0, oj + E, 4 - E - 3.0, jw, 21, 4, mat=mar, t=0.06, sides=('+i', '-j', '+j'))
    sc.zoff = 0


PALACE_HALL_TOP = 42     # z px: the frame's h at most 100 (see palace_hall)


def octagon(sc, oi, oj, primary):
    """3 x 3: the Chrysotriklinos, the golden hall, on its marble terrace: an octagon, a deep round-headed
    niche in each of its eight faces below (the apses inside), a porphyry string course, tall windows
    above, a drum, a golden dome."""
    T = 8
    socle(sc, oi, oj, 3, 3, T, mat='marble', seed=70, lit=0.82, shade=0.46)
    sc.zoff = T
    mar = 'marble'
    c = 1.5
    sector = math.pi / 4

    def niches(ang, v, side):       # one niche per face: a recess with a dark head and a lit sill
        a_ = np.mod(ang - math.pi / 8 + sector / 2, sector) - sector / 2
        uu = a_ * 1.3 * 16                                  # px across the face from its middle
        hw = 4.5
        head = 22 + np.sqrt(np.clip(hw * hw - uu * uu, 0, None))
        inn = side & (np.abs(uu) < hw) & (v >= 5) & (v < head)
        rim = side & (np.abs(uu) < hw + 1) & (v >= 4) & (v < head + 1) & ~inn
        sill = side & (np.abs(uu) < hw + 1) & (v >= 4) & (v < 5)
        s2 = inn * -3.0 - (inn & (v > head - 3)) * 1.0 + rim * 1.0 + sill * 1.0
        return np.full(v.shape, -1), s2
    polygon_prism(sc, oi + c, oj + c, 1.3, 0, 60, n=8, rot=math.pi / 8, mat=mar,
                  windows=lambda ang, v: np.where((v > 36) & (v < 54) & (np.abs(((ang / (2 * np.pi) * 16) % 1) - 0.5) < 0.18), 1, 0),
                  bands=((30, 32, 'porphyry', 0), (57, 60, 'light')), lo=0.3, hi=0.95, seed=71, spiral=niches)
    polygon_prism(sc, oi + c, oj + c, 0.9, 60, 23, n=8, rot=math.pi / 8, mat=mar,
                  windows=lambda ang, v: np.where((v > 4) & (v < 18) & (np.abs(((ang / (2 * np.pi) * 8) % 1) - 0.5) < 0.22), 1, 0),
                  bands=((21, 23, 'light'),), lo=0.3, hi=0.95, seed=80)
    dome(sc, oi + c, oj + c, 0.98, 83, mat='gilt', squash=1.0, ribs=8, lo=0.05, hi=1.0, grain_amt=0.0)
    if primary:
        ov_cross(sc, oi + c, oj + c, 83 + ZT * 0.98 - 1)
    sc.zoff = 0


def pharos(sc, oi, oj, primary):
    """2 x 2: the palace lighthouse on its quay socle: a tall square stone tower narrowing upward, a fire
    basket glowing on top."""
    T = 8
    socle(sc, oi, oj, 2, 2, T, mat='stone', seed=80, lit=0.74, shade=0.38, courses=4, paving=False)
    sc.zoff = T
    tiers_ = [(0.12, 0, 62), (0.28, 62, 54), (0.44, 116, 30)]
    for k, (ins, z0, h) in enumerate(tiers_):
        d = deco_of(bands(0, h, every=13, thick=2, start=6, mat='brick'))
        d.add(0, 'slit', uc=[(2 - 2 * ins) * 8], v0=h * 0.45, w=1, h=7)
        box(sc, oi + ins, oj + ins, 2 - 2 * ins, 2 - 2 * ins, h, z0=z0, mat='stone', top='stone', deco=d, courses=3, seed=81 + k,
            lit=0.74, shade=0.38)
        if k < 2:
            parapet(sc, oi + ins, oj + ins, 2 - 2 * ins, 2 - 2 * ins, z0 + h, 3, mat='stone', t=0.06)
    zl = 146
    for (pi, pj) in [(0.5, 0.5), (1.4, 0.5), (0.5, 1.4), (1.4, 1.4)]:
        box(sc, oi + pi, oj + pj, 0.1, 0.1, 7, z0=zl, mat='stone', top='stone', cornice=False, plinth=False, corner=False, seed=90)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.34, zl, 4, mat='gilt', top_mat='fire', bands=((1, 2, 'dark'),), seed=92)
    if primary:
        def flame(bank):
            rows = ['     1     ',
                    '    12   1 ',
                    '    121  1 ',
                    '   1231 12 ',
                    ' 1 12321 1 ',
                    ' 1123332121',
                    '  12344321 ',
                    ' 1234444321',
                    ' 1234444321',
                    '  12344321 ',
                    '   122221  ']
            return pixels_sprite(rows, {'1': ('fire', 0), '2': ('fire', 1), '3': ('fire', 2), '4': ('fire', 3)}, bank)
        sc.overlay(flame, oi + 1.0, oj + 1.0, zl + 3, (5, 10))
    sc.zoff = 0


def chalke(sc, oi, oj, primary):
    """3 x 2: the Chalke, the bronze gatehouse of the palace, on a marble socle: a domed block flush with
    its footprint, the great bronze doors (32 px, a gilt frame) on +j."""
    T = 6
    socle(sc, oi, oj, 3, 2, T, mat='marble', seed=100, lit=0.82, shade=0.46)
    sc.zoff = T
    mar = 'marble'
    H = 56
    w, dd = 3 - 2 * E, 2 - 2 * E
    d = deco_of(bands(0, H, every=12, thick=2, start=7, mat='brick'))
    d.add(1, 'archdoor', uc=w * 8, v0=0, w=16, h=34, fill='gilt', rim_mat='gilt')
    d.add(1, 'archdoor', uc=w * 8, v0=0, w=14, h=32, fill='bronze', rim_mat='gilt')
    for uc in (8, w * 16 - 8):
        d.add(1, 'arch', uc=uc, v0=20, w=6, h=16, rim_mat='marble')
    d.add(2, 'arch', uc=centres(dd * 16, 2, 4), v0=20, w=6, h=16, rim_mat='marble')
    d.add(0, 'line', v=44, light=1, shadow=1, mat='gilt')
    box(sc, oi + E, oj + E, w, dd, H, mat=mar, top='bronze', deco=d, seed=101, lit=0.8, shade=0.42)
    parapet(sc, oi + E, oj + E, w, dd, H, 3, mat=mar, t=0.06)
    cylinder(sc, oi + 1.5, oj + 1.0, 0.62, H, 16, mat=mar, top_mat='bronze', windows=drum_windows(10, 3, 12, 0.2), seed=102,
             lo=0.3, hi=0.95)
    dome(sc, oi + 1.5, oj + 1.0, 0.66, H + 16, mat='bronze', squash=1.0, ribs=10, rib_px=1.0, cap='gilt', lo=0.08)
    for (ci, cj) in [(0.22, 0.22), (2.78, 0.22), (0.22, 1.78), (2.78, 1.78)]:
        cone(sc, oi + ci, oj + cj, 0.14, H + 3, 8, mat='gilt', n=4)
    if primary:
        ov_cross(sc, oi + 1.5, oj + 1.0, H + 16 + ZT * 0.66 - 1)
    sc.zoff = 0


MONUMENT_STEPS = ((0, 5), (0.12, 9), (0.24, 13))     # the free-standing monuments' podium (2 x 2)
SMALL_STEPS = ((0, 5), (0.15, 9))                    # and the 1 x 1 pieces'


def horseman_sprite(bank):
    """Justinian's bronze horseman: the leftmost delivered Hippodrome horse, gilt, and a small rider
    on its back in darker bronze: his plumed helmet (the toupha), his right arm raised to the east."""
    hs = horses_sprite().crop((4, 1, 21, 40))
    out = np.array(recolour(hs, bank, 'gilt'))
    br, gl = ramp(bank, 'bronze'), ramp(bank, 'gilt')
    px = {}
    for y in range(8, 15):                      # the body, lit on the left
        px[(1, y)], px[(2, y)], px[(3, y)] = ('b', 4), ('b', 3), ('b', 1)
    for (x, y) in [(2, 5), (1, 6), (2, 6), (3, 6), (1, 7), (2, 7), (3, 7)]:   # the head
        px[(x, y)] = ('b', 4 if x < 3 else 2)
    for (x, y) in [(1, 4), (2, 4), (3, 4), (2, 3), (3, 2)]:                    # the helmet and its plume
        px[(x, y)] = ('g', 3 if y > 3 else 4)
    for (x, y) in [(4, 8), (5, 7), (6, 6), (7, 5)]:                            # the raised right arm
        px[(x, y)] = ('b', 3)
    for (x, y) in [(3, 15), (3, 16), (4, 17), (4, 18)]:                        # the leg along the flank
        px[(x, y)] = ('b', 2)
    for (x, y), (m, k) in px.items():
        rr = br if m == 'b' else gl
        out[y, x, :3] = rr[min(k, len(rr) - 1)]
        out[y, x, 3] = 255
    return Image.fromarray(out, 'RGBA')


def quadriga_sprite(bank):
    return recolour(horses_sprite().crop((4, 1, 61, 46)), bank, 'gilt')


def justinian_column(sc, oi, oj, primary):
    """2 x 2: the column of Justinian in the Augustaion: a stepped marble podium, a die, a very tall
    shaft of masonry bound with bronze bands, a capital, the bronze horseman on top."""
    z = podium(sc, oi, oj, 2, 2, MONUMENT_STEPS, seed=110)
    sc.zoff = z - 9                     # the die block stands on the podium's top (it stood at 9 px)
    box(sc, oi + 0.58, oj + 0.58, 0.84, 0.84, 16, z0=9, mat='marble', top='marble', seed=113, lit=0.84, shade=0.48,
        deco=Deco().add(0, 'panel', uc=6.7, v0=4, w=8, h=8))
    bands_ = [(v, v + 2, 'bronze', 0) for v in range(6, 124, 9)]
    cylinder(sc, oi + 1.0, oj + 1.0, 0.27, 25, 126, mat='stone', bands=bands_, seed=114, lo=0.25, hi=0.92, flutes=0)
    box(sc, oi + 0.66, oj + 0.66, 0.68, 0.68, 4, z0=151, mat='marble', top='marble', seed=115, lit=0.9, shade=0.5, cornice=False)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.31, 149, 2, mat='gilt', seed=116, rim=False)
    if primary:
        sc.overlay(horseman_sprite, oi + 1.0, oj + 1.0, 155, (9, 37))
    sc.zoff = 0


# The Milion's statues: Constantine and Helena, gilt bronze, each holding the tall cross (hand-pixelled to read
# at 1x against the dark vault: the crowned head, the chlamys or the veiled robe, the staff of the cross).
# 1..4: the gilt ramp from dark to light; on the shaded (+i) face every tone a step darker.
CONSTANTINE_ROWS = [
    '.4.....',
    '.3..4.4',
    '343.443',
    '.3..432',
    '.3..322',
    '.3443322',
    '.3.4432',
    '.3.4332',
    '.3.4321',
    '.3.4321',
    '.3.4321',
    '.3.4321',
    '.344321',
    '.343321',
    '.2.2.21',
]
HELENA_ROWS = [
    '.....4.',
    '4.4..3.',
    '344.343',
    '3432.3.',
    '3322.3.',
    '233443.',
    '23443.3',
    '.3433.3',
    '.3432.3',
    '.3432.3',
    '.3432.3',
    '34432.3',
    '34432.3',
    '34332.3',
    '.2.21.2',
]


def statue_sprite(rows, shade, bank):
    k = -1 if shade else 0
    pal = {c: ('gilt', max(0, int(c) - 1 + k) if c != '4' else (-1 if not shade else 3)) for c in '1234'}
    return pixels_sprite([r.replace('.', ' ') for r in rows], pal, bank)


def milion(sc, oi, oj, primary):
    """2 x 2: the Milion, the mile-stone of the Empire, on its stepped podium: a four-way arch under a
    small dome. Its two arches on the street are not ways in: each is closed at its foot by a marble dais
    (a raised block, its top edge lit) bearing a gilt statue, Constantine under the +j arch, Helena under the
    +i one, each holding the cross; the vault dark above them, the dais's top in the vault's shade (never
    lighter than it), the crossing behind a dark mass: no light and no ground show through."""
    z = podium(sc, oi, oj, 2, 2, MONUMENT_STEPS, seed=120, dark_rect=(oi + 0.24, oj + 0.24, 1.52, 1.52))
    sc.zoff = z
    d = deco_of(bands(0, 52, every=12, thick=2, start=7, mat='brick'))
    d.add(0, 'line', v=46, light=1, shadow=1, mat='gilt')
    b0, bw, pw, spr = 0.24, 1.52, 0.78, 20
    prim = vaulted_block(sc, oi + b0, oj + b0, bw, bw, 52, w_i=pw, w_j=pw, spring=spr, mat='marble', seed=121, deco=d,
                         lit=0.8, shade=0.42, quoins='brick')
    # the vaults' insides in deep shade: dark brown walls going to ink under the crowns, and the crossing
    # closed by a dark mass (the arches are deep, nothing beyond them shows through)
    ci_, cj_, ri = oi + 1.0, oj + 1.0, pw / 2
    crown = spr + ZT * ri * 0.9
    DH = 5                                   # the daises

    def vault_paint(cv, sel, z_top=crown):
        ctx = cv.ctx
        lt = np.clip(1.0 - (ctx['z'] - DH) / max(1.0, z_top - DH - 2), 0.0, 1.0)
        cv.mat[sel] = MID['void']
        cv.light[sel] = np.where(lt > 0.66, 1.0, np.where(lt > 0.25, 0.5, 0.0))[sel]
        cv.steps[sel] = 0
    rp = prim['paint']

    def block_paint(cv, sel):
        rp(cv, sel)
        ctx = cv.ctx
        gx, gy = ctx['gx'], ctx['gy']
        inner = np.minimum.reduce([gx - (oi + b0), oi + b0 + bw - gx, gy - (oj + b0), oj + b0 + bw - gy]) > 4.0 / R
        hollow = sel & inner & ((np.abs(gy - cj_) < ri + 1.5 / R) | (np.abs(gx - ci_) < ri + 1.5 / R)) & (ctx['z'] < crown + 1)
        if hollow.any():
            vault_paint(cv, hollow)
        # the reveals of the two street arches: the jambs and the soffit 2 px in from the face, shaded marble
        f = ctx['face']
        rev = hollow & (((gy > oj + b0 + bw - 2.2 / 16) & (np.abs(gx - ci_) < ri + 1.5 / R)) |
                        ((gx > oi + b0 + bw - 2.2 / 16) & (np.abs(gy - cj_) < ri + 1.5 / R))) & (ctx['z'] > DH)
        cv.mat[rev] = MID['marble']
        cv.light[rev] = np.where(f[rev] == 1, 0.42, 0.24)
        cv.steps[rev] = 0
    prim['paint'] = block_paint
    core = (np.abs(sc.GX - ci_) < ri) & (np.abs(sc.GY - cj_) < ri)
    sc.add(np.where(core, crown + 1.0, -1.0), vault_paint, bot=0.0)
    # the back passages' floors (hidden), in the vault's shade
    back = rect_mask(sc, oi + b0, oj + b0, bw, bw) & (((np.abs(sc.GX - ci_) < ri) & (sc.GY < cj_)) |
                                                      ((np.abs(sc.GY - cj_) < ri) & (sc.GX < ci_))) & ~core

    def floor_paint(cv, sel):
        cv.mat[sel] = MID['void']
        cv.light[sel] = 0.5
        cv.steps[sel] = 0
    sc.add(np.where(back, 1.5, -1.0), floor_paint, bot=0.0)
    # the daises in the two street arches: from the crossing to the arch's face, DH px high; the riser
    # marble (lit on +j, in shade on +i) with a lit top edge and a dark foot, the top in the vault's shade
    def dais_paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        zz = ctx['z']
        front = (ctx['gy'] > oj + b0 + bw - 1.3 / 16) | (ctx['gx'] > oi + b0 + bw - 1.3 / 16)
        lip = (f == 0) & front                         # the top's front edge: lit
        mm = np.where((f == 0) & ~lip, MID['void'], MID['marble'])
        light = np.where(f == 1, 0.36, np.where(f == 2, 0.2, np.where(lip, 1.0, 0.5)))
        steps = np.where((f > 0) & (zz > DH - 1.2), 2.0, 0.0) - np.where((f > 0) & (zz < 1.0), 1.0, 0.0)
        steps = np.where(f == 0, 0.0, steps)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    edge = oj + b0 + bw
    sc.add(np.where((np.abs(sc.GX - ci_) < ri) & (sc.GY >= cj_ + ri) & (sc.GY < edge), float(DH), -1.0), dais_paint, bot=0.0)
    edge = oi + b0 + bw
    sc.add(np.where((np.abs(sc.GY - cj_) < ri) & (sc.GX >= ci_ + ri) & (sc.GX < edge), float(DH), -1.0), dais_paint, bot=0.0)
    if primary:
        sc.overlay(lambda bank: statue_sprite(CONSTANTINE_ROWS, False, bank), ci_ - 0.04, oj + b0 + bw - 0.16, DH, (4, 14))
        sc.overlay(lambda bank: statue_sprite(HELENA_ROWS, True, bank), oi + b0 + bw - 0.16, cj_ - 0.04, DH, (3, 14))
    parapet(sc, oi + 0.24, oj + 0.24, 1.52, 1.52, 52, 3, mat='marble', t=0.06)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.48, 52, 11, mat='marble', top_mat='lead', windows=drum_windows(8, 2, 9, 0.2), seed=122)
    dome(sc, oi + 1.0, oj + 1.0, 0.52, 63, mat='lead', squash=0.95, ribs=8, rib_px=1.0, cap='gilt', lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.0, oj + 1.0, 63 + ZT * 0.95 * 0.52 - 1)
    sc.zoff = 0


def senate(sc, oi, oj, primary):
    """4 x 2: the Senate house on its three-step stylobate: the hall (lead hip roof) and, on +j, a
    portico of six white columns before a wall in shade, its roof at the hall's eave, a marble pediment
    outlined in ink with a gilt finial."""
    z = podium(sc, oi, oj, 4, 2, ((0, 4), (0.1, 7), (0.2, 10)), seed=130)
    sc.zoff = z
    mar = 'marble'
    H = 49
    hj1 = 1.08                       # the hall's +j face (the portico before it, to the stylobate's edge)
    pi0, pw = 0.5, 3.0               # the portico's span along i
    d = Deco()
    d.add(1, 'archdoor', uc=[(pi0 - 0.25) * 16 + pw * 8 + du for du in (-14, 0, 14)], v0=0, w=6, h=22, fill='bronze', rim_mat='gilt')
    d.add(1, 'paint', fn=lambda u, v: (u > (pi0 - 0.25) * 16) & (u < (pi0 - 0.25 + pw) * 16), add=-2)
    d.add(1, 'rect', uc=[6, 3.5 * 16 - 6], v0=14, w=3, h=10)
    d.add(2, 'rect', uc=centres((hj1 - 0.2) * 16, 1), v0=14, w=3, h=10)
    d.add(0, 'line', v=H - 4, light=1, shadow=1)
    box(sc, oi + 0.25, oj + 0.2, 3.5, hj1 - 0.2, H, mat=mar, top='lead', deco=d, seed=131, lit=0.8, shade=0.44)
    hip_roof(sc, oi + 0.22, oj + 0.17, 3.56, hj1 - 0.14, H, 16, mat='lead', overhang=0.0)
    # the portico: six 2 px columns, the entablature, the pediment (a gable along j) at the hall's eave
    colonnade(sc, oi + pi0 + 0.06, oj + 1.7, pw - 0.12, 'i', 6, 0.066, 0, H - 6, capital='marble', hi=0.98, lo=0.45)
    box(sc, oi + pi0, oj + hj1, pw, 1.8 - hj1, 6, z0=H - 6, mat=mar, top=mar, seed=133, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=2, p=4, n=2, mat='gilt'))
    pediment(sc, oi + pi0, oj + hj1, pw, 1.8 - hj1, H, 14, mat=mar, roof='lead', overhang=0.0)
    sc.zoff = 0


def honorific(sc, oi, oj, primary):
    """The podium and the die of an honorific column; returns the die's top (z px)."""
    z = podium(sc, oi, oj, 2, 2, MONUMENT_STEPS, seed=140)
    d = Deco().add(0, 'panel', uc=6.7, v0=4, w=8, h=10)
    box(sc, oi + 0.56, oj + 0.56, 0.88, 0.88, 20, z0=z, mat='marble', top='marble', seed=141, lit=0.84, shade=0.48, deco=d)
    box(sc, oi + 0.62, oj + 0.62, 0.76, 0.76, 3, z0=z + 20, mat='marble', top='marble', seed=142, lit=0.9, shade=0.5, cornice=False)
    return z + 23


def porphyry_column(sc, oi, oj, primary):
    """2 x 2: the column of Constantine: purple porphyry drums bound with gilt laurel bands on a white
    podium, a gilt cross on top."""
    z0 = honorific(sc, oi, oj, primary)
    H = 126
    bands_ = [(v, v + 3, 'gilt', 0) for v in range(10, H, 12)]

    def laurel(ang, v, side):
        m2 = np.full(v.shape, -1)
        s2 = np.zeros(v.shape)
        for v0 in range(10, H, 12):
            leaf = side & (v >= v0) & (v < v0 + 3) & (np.mod(np.floor(ang * 14 / np.pi + (v - v0)), 2) == 0)
            s2 = s2 + leaf * 1.0
        return m2, s2
    cylinder(sc, oi + 1.0, oj + 1.0, 0.27, z0, H, mat='porphyry', bands=bands_, spiral=laurel, seed=143, lo=0.2, hi=0.95)
    box(sc, oi + 0.68, oj + 0.68, 0.64, 0.64, 4, z0=z0 + H, mat='marble', top='gilt', seed=144, lit=0.9, shade=0.5, cornice=False)
    if primary:
        ov_cross(sc, oi + 1.0, oj + 1.0, z0 + H + 4, big=True)


def carved_column(sc, oi, oj, primary):
    """2 x 2: the column of Theodosius: its shaft a weathered marble darker than its white die, a spiral
    band of reliefs climbing it (a 4 px band of warm stone a step darker, a deep shadow under its upper
    edge and a lit fillet below it, its ships, ladders and men as light and dark specks), a capital."""
    z0 = honorific(sc, oi, oj, primary)
    H = 120
    turns = 8.0

    def spiral(ang, v, side):
        ph = (ang / (2 * np.pi) + v / H * turns) % 1.0
        pitch = H / turns                                   # px of height per turn
        t = ph * pitch                                      # px up from the band's lower edge
        live = side & (v > 3) & (v < H - 4)
        band = live & (t < 4.0)
        under = live & (t >= 4.0) & (t < 5.0)               # the shadow under the band's upper edge
        over = live & (t >= pitch - 1.0)                    # the lit fillet below the band
        m2 = np.where(band, MID['stone'], -1)
        s2 = band * -1.0 + under * -3.0 + over * 2.0
        x = np.floor(ang * 30).astype(np.int64)
        fig = band & (hash2(x, np.floor(v).astype(np.int64), 7) < 0.36)
        s2 = s2 + np.where(fig, np.where(hash2(x, np.floor(v).astype(np.int64), 9) < 0.5, 2.0, -2.0), 0.0)
        return m2, s2
    cylinder(sc, oi + 1.0, oj + 1.0, 0.27, z0, H, mat='marble', spiral=spiral, seed=145, lo=0.15, hi=0.66)
    box(sc, oi + 0.64, oj + 0.64, 0.72, 0.72, 5, z0=z0 + H, mat='marble', top='marble', seed=146, lit=0.92, shade=0.5,
        deco=Deco().add(0, 'paint', fn=lambda u, v: v < 2, add=-1))
    box(sc, oi + 0.78, oj + 0.78, 0.44, 0.44, 5, z0=z0 + H + 5, mat='marble', top='gilt', seed=147, lit=0.92, shade=0.5)


def basilica(sc, oi, oj, primary):
    """5 x 2: the Basilica of Theodosius: a long hall flush with its footprint, aisles under lean-to roofs,
    a high clerestory, lead roofs, three doors (30 px) on +j."""
    w, dd = 5 - 2 * E, 2 - 2 * E
    d = deco_of(bands(0, 44, every=11, thick=2, start=5, mat='brick'))
    d.add(1, 'archdoor', uc=[w * 8 - 26, w * 8, w * 8 + 26], v0=0, w=10, h=30, fill='wood', rim_mat='marble')
    d.add(1, 'arch', uc=[w * 8 + du for du in (-36, -16, 16, 36)], v0=8, w=4, h=12)
    d.add(1, 'arch', uc=[w * 8 + du for du in (-36, -16, 16, 36)], v0=30, w=4, h=10)
    d.add(2, 'arch', uc=centres(dd * 16, 2, 4), v0=8, w=4, h=12)
    d.add(2, 'arch', uc=centres(dd * 16, 2, 4), v0=30, w=4, h=10)
    box(sc, oi + E, oj + E, w, dd, 44, mat='stone', top='lead', deco=d, seed=151, lit=0.76, shade=0.4, courses=4)
    shed_roof(sc, oi + E - 0.02, oj + 1.2, w + 0.04, 0.8 - E, 44, 8, toward='+j', mat='lead')
    shed_roof(sc, oi + E - 0.02, oj + E - 0.02, w + 0.04, 0.8 - E, 44, 8, toward='-j', mat='lead')
    c = deco_of(bands(0, 78, every=11, thick=2, start=49, mat='brick'))
    for uc in centres(w * 16, 12, 3):
        c.add(1, 'arch', uc=uc, v0=58, w=4, h=12)
    c.add(2, 'oculus', uc=0.6 * 16, v0=60, w=6)
    box(sc, oi + E, oj + 0.7, w, 0.6, 78, mat='stone', top='lead', deco=c, seed=152, lit=0.76, shade=0.4, courses=4)
    gable_roof(sc, oi + E - 0.02, oj + 0.68, w + 0.04, 0.64, 78, 9, along='i', mat='lead', overhang=0.0, gable_mat='stone')


def quadriga_gate(sc, oi, oj, primary):
    """3 x 2: the Hippodrome's gate (the carceres) on its marble socle, the four bronze horses on its attic,
    the great arch on +j."""
    T = 6
    socle(sc, oi, oj, 3, 2, T, mat='marble', seed=160, lit=0.82, shade=0.46)
    sc.zoff = T
    H = 81
    w = 3 - 2 * E
    d = deco_of(bands(0, H, every=13, thick=2, start=5, mat='brick'))
    # the great arch closed by its bronze doors: two dark leaves, a slot between them, gilt studs in rows
    d.add(1, 'archdoor', uc=w * 8, v0=0, w=20, h=50, fill='bronze', fill_lit=0.3, rim_mat='marble')
    d.add(1, 'paint', fn=lambda u, v: in_arch(u, v, w * 8, 0, 20, 50) & (np.abs(u - w * 8) < 0.6), mat='void', light=0.0,
          steps=0)
    d.add(1, 'paint', fn=lambda u, v: in_arch(u, v, w * 8, 0, 20, 50) & ((np.floor(v) == 22) | (np.floor(v) == 23)),
          add=-1)
    d.add(1, 'paint', fn=lambda u, v: in_arch(u, v, w * 8, 1, 16, 46) & (np.mod(np.floor(u - w * 8 + 64), 4) == 1)
          & (np.mod(np.floor(v), 5) == 3) & (np.abs(u - w * 8) > 1.0), mat='gilt', light=0.8, steps=0)
    for uc in (7, w * 16 - 7):
        d.add(1, 'arch', uc=uc, v0=28, w=6, h=18, rim_mat='marble')
    # the side gate on +i, closed by bronze doors like the great arch's (a slot, a rail, gilt studs)
    sc_, sw, shh = 1.6 * 8, 12, 34
    d.add(2, 'archdoor', uc=sc_, v0=0, w=sw, h=shh, fill='bronze', fill_shade=0.3, rim_mat='marble')
    d.add(2, 'paint', fn=lambda u, v: in_arch(u, v, sc_, 0, sw, shh) & (np.abs(u - sc_) < 0.6), mat='void', light=0.0, steps=0)
    d.add(2, 'paint', fn=lambda u, v: in_arch(u, v, sc_, 0, sw, shh) & (np.floor(v) == 15), add=-1)
    d.add(2, 'paint', fn=lambda u, v: in_arch(u, v, sc_, 1, sw - 4, shh - 4) & (np.mod(np.floor(u - sc_ + 64), 4) == 1)
          & (np.mod(np.floor(v), 5) == 3) & (np.abs(u - sc_) > 1.0), mat='gilt', light=0.6, steps=0)
    d.add(0, 'arch', uc=centres(w * 16, 7, 3), v0=63, w=3, h=10)
    d.add(0, 'line', v=58, light=1, shadow=1)
    box(sc, oi + E, oj + 0.2, w, 1.6, H, mat='stone', top='marble', deco=d, seed=161, lit=0.76, shade=0.4, quoins='marble')
    box(sc, oi + E, oj + 0.17, w, 1.66, 5, z0=H, mat='marble', top='marble', seed=162, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=2, p=5, n=3, mat='gilt'))
    box(sc, oi + 0.55, oj + 0.6, 1.9, 0.8, 4, z0=H + 5, mat='marble', top='marble', seed=163, lit=0.9, shade=0.5, cornice=False)
    if primary:
        sc.overlay(quadriga_sprite, oi + 1.5, oj + 1.0, H + 8, (29, 40))
    sc.zoff = 0


STAND_TOP = 74      # the Hippodrome's stands: the top of the back wall (z px)


def stand_seats(sc, oi, oj, primary):
    """2 x 4: Hippodrome tiers seen from the arena: an arena wall at the +i edge, eleven rows of seats
    rising toward -i, the high back wall with its windows and parapet. Pieces join end to end along j."""
    tiers(sc, oi + 0.3, oj + 0.0, 1.56, 4.0, rise_toward='-i', steps_n=11, z_lo=3, z_hi=62, mat='marble', seed=171)
    d = Deco().add(0, 'arch', uc=[(k + 0.5) * 8 for k in range(8)], v0=64, w=3, h=6)
    box(sc, oi + E, oj + 0.0, 0.3 - E, 4.0, STAND_TOP, mat='stone', top='marble', deco=d, seed=172, lit=0.76, shade=0.42,
        corner=False, cornice=True, courses=4)
    wd = Deco().add(0, 'band', v0=3, v1=5, mat='porphyry', mortar=False)
    box(sc, oi + 1.86, oj + 0.0, 2 - E - 1.86, 4.0, 8, mat='marble', top='marble', seed=173, corner=False, cornice=True,
        lit=0.85, shade=0.5, deco=wd)


def stand_arcade(sc, oi, oj, primary):
    """2 x 4: the stand seen from outside: a two-storey arcaded outer wall on its +i face, the tiers' top
    behind it. Joins end to end along j. The ground storey's arches are the outer arcade's shops and
    stairs (a sill, a dark-brown inside with its shelf or its stair), not passages: the stand is solid."""
    tiers(sc, oi + 0.0, oj + 0.0, 1.5, 4.0, rise_toward='+i', steps_n=9, z_lo=10, z_hi=64, mat='marble', seed=181)
    box(sc, oi + E, oj + 0.0, 1.5 - E, 4.0, 6, mat='stone', top='marble', seed=184, corner=False, cornice=False, lit=0.7, shade=0.4)
    d = deco_of(bands(0, 68, every=17, thick=2, start=15, mat='brick'))
    alcoves(d, 2, [(k + 0.5) * 8 for k in range(8)], sill=5, w=5, h=18, stairs=(1, 4, 6))
    for k in range(8):
        d.add(2, 'arch', uc=(k + 0.5) * 8, v0=38, w=4, h=18)
    d.add(0, 'line', v=34, light=1, shadow=1)
    box(sc, oi + 1.5, oj + 0.0, 2 - E - 1.5, 4.0, 68, mat='stone', top='marble', deco=d, seed=182, lit=0.76, shade=0.4,
        corner=False, courses=4)
    parapet(sc, oi + 1.5, oj + 0.0, 2 - E - 1.5, 4.0, 68, STAND_TOP - 68, mat='stone', t=0.08, sides=('+i', '-i'), merlon=0)


def stand_end(sc, oi, oj, primary):
    """4 x 2: the curved end (the sphendone) as a straight piece: seats rising from the +j edge toward -j.
    Joins end to end along i."""
    tiers(sc, oi + 0.0, oj + 0.3, 4.0, 1.56, rise_toward='-j', steps_n=11, z_lo=3, z_hi=62, mat='marble', seed=191)
    d = Deco().add(0, 'arch', uc=[(k + 0.5) * 8 for k in range(8)], v0=64, w=3, h=6)
    box(sc, oi + 0.0, oj + E, 4.0, 0.3 - E, STAND_TOP, mat='stone', top='marble', deco=d, seed=192, lit=0.76, shade=0.42,
        corner=False, courses=4)
    wd = Deco().add(0, 'band', v0=3, v1=5, mat='porphyry', mortar=False)
    box(sc, oi + 0.0, oj + 1.86, 4.0, 2 - E - 1.86, 8, mat='marble', top='marble', seed=193, corner=False, cornice=True,
        lit=0.85, shade=0.5, deco=wd)


def kathisma(sc, oi, oj, primary):
    """2 x 3: the emperor's box on a marble socle: a stand base flush with its footprint, a columned
    loggia facing +i before purple hangings, a purple canopy."""
    T = 6
    socle(sc, oi, oj, 2, 3, T, mat='marble', seed=200, lit=0.82, shade=0.46)
    sc.zoff = T
    w, dd = 2 - 2 * E, 3 - 2 * E
    d = deco_of(bands(0, 52, every=13, thick=2, start=6, mat='brick'))
    d.add(2, 'arch', uc=centres(dd * 16, 3, 4), v0=8, w=8, h=26, rim_mat='marble')
    d.add(1, 'arch', uc=centres(w * 16, 2, 4), v0=8, w=7, h=22, rim_mat='marble')
    box(sc, oi + E, oj + E, w, dd, 52, mat='stone', top='marble', deco=d, seed=201, lit=0.76, shade=0.4, quoins='marble')
    box(sc, oi + E, oj + E, w, dd, 3, z0=52, mat='marble', top='marble', seed=202, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=1, p=5, n=3, mat='gilt'))
    bw = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 6 < 3), mat='purple', light=lambda f: np.where(f == 1, 0.66, 0.4), steps=0)
    box(sc, oi + 0.2, oj + 0.2, 0.25, 2.6, 28, z0=55, mat='marble', top='marble', deco=bw, seed=203, lit=0.8, shade=0.45)
    colonnade(sc, oi + 1.75, oj + 0.22, 2.56, 'j', 5, 0.07, 55, 26)
    colonnade(sc, oi + 0.55, oj + 2.75, 1.1, 'i', 2, 0.07, 55, 26)
    box(sc, oi + 0.12, oj + 0.12, 1.76, 2.76, 3, z0=81, mat='marble', top='marble', seed=204, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=1, p=3, n=2, mat='gilt'))
    gable_roof(sc, oi + 0.12, oj + 0.12, 1.76, 2.76, 84, 11, along='j', mat='purple', overhang=0.03, pattern='checker', gable_mat='purple')
    sc.zoff = 0


def obelisk(sc, oi, oj, primary):
    """1 x 1: the Obelisk of Theodosius: pink granite on a carved marble base (on four bronze cubes), on two
    marble steps."""
    z = podium(sc, oi, oj, 1, 1, SMALL_STEPS, seed=210)
    sc.zoff = z
    box(sc, oi + 0.2, oj + 0.2, 0.6, 0.6, 4, mat='marble', top='marble', cornice=False, seed=211, lit=0.85, shade=0.46)
    d = Deco().add(0, 'panel', uc=4.5, v0=4, w=5, h=9).add(0, 'line', v=15, light=1, shadow=0)
    box(sc, oi + 0.25, oj + 0.25, 0.5, 0.5, 16, z0=4, mat='marble', top='marble', deco=d, seed=212, lit=0.85, shade=0.46)
    for (ci, cj) in [(0.33, 0.33), (0.59, 0.33), (0.33, 0.59), (0.59, 0.59)]:
        box(sc, oi + ci, oj + cj, 0.08, 0.08, 3, z0=20, mat='bronze', top='bronze', cornice=False, plinth=False, seed=213, corner=False)
    hier = Deco().add(0, 'paint', fn=lambda u, v: (hash2(np.floor(u + 64).astype(np.int64), np.floor(v).astype(np.int64), 21) < 0.22)
                       & (np.mod(np.floor(u + 64), 3) != 0) & (v > 4) & (v < 74), add=-1)
    frustum(sc, oi + 0.5, oj + 0.5, 0.17, 0.1, 22, 94, mat='granite', deco=hier, seed=214, lit=0.74, shade=0.36, cornice=False, plinth=False)
    cone(sc, oi + 0.5, oj + 0.5, 0.115, 94, 7, mat='gilt', n=4)
    sc.zoff = 0


def walled_obelisk(sc, oi, oj, primary):
    """1 x 1: the Walled Obelisk: rough masonry blocks, a little bronze at the top, on two steps."""
    z = podium(sc, oi, oj, 1, 1, SMALL_STEPS, mat='stone', seed=220)
    sc.zoff = z
    box(sc, oi + 0.2, oj + 0.2, 0.6, 0.6, 5, mat='stone', top='stone', cornice=False, seed=221, lit=0.8, shade=0.42)
    box(sc, oi + 0.24, oj + 0.24, 0.52, 0.52, 10, z0=5, mat='stone', top='stone', seed=222, lit=0.8, shade=0.42, courses=3)
    blocks = Deco().add(0, 'paint', fn=lambda u, v: ((np.floor(v) % 5 == 0) | (np.floor(u + 64 + (np.floor(v / 5) % 2) * 3) % 6 == 0)) & (v > 1), add=-1)
    frustum(sc, oi + 0.5, oj + 0.5, 0.21, 0.12, 15, 102, mat='stone', deco=blocks, seed=223, lit=0.74, shade=0.36, cornice=False, plinth=False)
    cone(sc, oi + 0.5, oj + 0.5, 0.13, 102, 9, mat='bronze', n=4)
    sc.zoff = 0


def serpent_column(sc, oi, oj, primary):
    """1 x 1: the Serpent Column: a twisted bronze column, three snake heads at the top, on a small base
    and two marble steps."""
    z = podium(sc, oi, oj, 1, 1, SMALL_STEPS, seed=230)
    sc.zoff = z
    box(sc, oi + 0.25, oj + 0.25, 0.5, 0.5, 6, mat='marble', top='marble', seed=231, lit=0.84, shade=0.46)

    def twist(ang, v, side):
        ph = (ang / (2 * np.pi) * 3 + v / 7.0) % 1.0
        groove = side & (np.abs(ph - 0.5) > 0.38)
        return np.full(v.shape, -1), groove * -2.0 + (side & (np.abs(ph - 0.25) < 0.08)) * 1.0
    cylinder(sc, oi + 0.5, oj + 0.5, 0.11, 6, 40, mat='patina', spiral=twist, seed=232, lo=0.2, hi=0.95, rim=False)
    if primary:
        def heads(bank):
            rows = ['11....11', '221..122', '.21221.2', '..1221..', '...22...', '...11...']
            rows = [r.replace('.', ' ') for r in rows]
            return pixels_sprite(rows, {'1': ('patina', 1), '2': ('patina', 3)}, bank)
        sc.overlay(heads, oi + 0.5, oj + 0.5, 45, (4, 5))
    sc.zoff = 0


class Figure:
    """A figure modelled from capsules (limbs, torso) and spheres (head), shaded as one smooth body:
    every pixel takes the normal of the nearest capsule surface (bronze statues)."""
    def __init__(self, sc, mat='bronze', seed=241, darks=()):
        self.sc, self.mat, self.seed, self.caps, self.darks = sc, mat, seed, [], darks

    def capsule(self, p0, p1, r, tone=0):
        p0 = np.array(p0, float)
        p1 = np.array(p1, float)
        self.caps.append((p0, p1, r, tone))
        sc = self.sc
        n = max(2, int(math.ceil(np.linalg.norm((p1 - p0) * np.array([1, 1, 1 / ZT])) / (r * 0.35))) + 1)
        top = np.full(sc.GX.shape, -1.0)
        bot = np.full(sc.GX.shape, np.inf)
        for k in range(n):
            c = p0 + (p1 - p0) * k / (n - 1)
            rho2 = (sc.GX - c[0]) ** 2 + (sc.GY - c[1]) ** 2
            h = ZT * np.sqrt(np.clip(r * r - rho2, 0, None))
            inside = rho2 < r * r
            top = np.where(inside, np.maximum(top, c[2] + h), top)
            bot = np.where(inside, np.minimum(bot, c[2] - h), bot)
        bot = np.where(np.isfinite(bot), np.maximum(bot, 0.0), 0.0)
        sc.add(top, self.paint, bot=bot)

    def paint(self, cv, sel):
        ctx = cv.ctx
        P = np.stack([ctx['gx'], ctx['gy'], ctx['z'] / ZT], -1)
        best = np.full(ctx['gx'].shape, np.inf)
        N = np.zeros(P.shape)
        tone = np.zeros(ctx['gx'].shape)
        for (p0, p1, r, tn) in self.caps:
            a = p0 * np.array([1, 1, 1 / ZT])
            b = p1 * np.array([1, 1, 1 / ZT])
            dvec = b - a
            dd = float(dvec @ dvec) or 1e-9
            t = np.clip(((P - a) @ dvec) / dd, 0, 1)
            q = a + t[..., None] * dvec
            v = P - q
            dist = np.sqrt((v * v).sum(-1)) + 1e-9
            err = np.abs(dist - r)
            take = err < best
            best = np.where(take, err, best)
            N = np.where(take[..., None], v / dist[..., None], N)
            tone = np.where(take, tn, tone)
        L = np.clip(N @ LIGHT, -1, 1)
        spec = np.clip(N @ (LIGHT + np.array([0, 0, 1.0])) / np.linalg.norm(LIGHT + np.array([0, 0, 1.0])), 0, 1) ** 12
        light = 0.03 + 0.74 * np.clip(L * 0.5 + 0.5, 0, 1) ** 1.7 + 0.4 * spec
        steps = grain(ctx, 0.02, self.seed, pits=0.0) + tone
        cv.mat[sel] = MID[self.mat]
        cv.light[sel] = np.clip(light[sel], 0, 1)
        cv.steps[sel] = steps[sel]


HERCULES_TOP = 32.0    # the pedestal's top (px), shared by the empty pedestal
PEDESTAL_INSET = 0.28  # the pedestal's top (its cornice) inset in the 2 x 2 footprint (tiles)
PEDESTAL_STEPS = ((0, 5), (0.12, 10))


def seated_hercules(sc, oi, oj, z0=HERCULES_TOP, facing=125.0, top=95.0):
    """The bronze Hercules of Lysippos as Niketas Choniates saw him: seated on a basket spread with
    the lion's skin, the right leg and arm stretched out, the left knee bent with the elbow on it,
    the head resting in the left hand, downcast. Statue coordinates (f forward, r his right, u up)
    in tiles. The figure is sized to stand wholly on the pedestal's top (nothing of it hangs over the
    pedestal's faces) and to reach `top` px above the ground."""
    th = math.radians(facing)
    F = np.array([math.cos(th), math.sin(th)])
    Rv = np.array([-F[1], F[0]])
    parts = [  # (f, r, u) -> (f, r, u), radius, tone
        ((-0.12, -0.42, 0.84), (-0.1, 0.42, 0.82), 0.12, -1),       # the lion's skin over the basket
        ((-0.14, 0.44, 0.8), (-0.1, 0.47, 0.22), 0.08, -1),         # its paw hanging down the basket
        ((-0.12, -0.2, 1.08), (-0.12, 0.2, 1.08), 0.26, 0),         # the hips
        ((-0.05, -0.2, 1.05), (0.7, -0.24, 1.06), 0.21, 0),         # the left thigh, the knee up
        ((0.72, -0.24, 1.0), (0.66, -0.24, 0.12), 0.15, 0),         # the left shank
        ((0.66, -0.24, 0.07), (0.84, -0.26, 0.07), 0.08, 0),        # the left foot
        ((-0.05, 0.2, 1.05), (0.62, 0.3, 0.8), 0.21, 0),            # the right thigh, stretched
        ((0.62, 0.3, 0.8), (0.94, 0.34, 0.12), 0.14, 0),            # the right shank
        ((0.94, 0.34, 0.07), (1.04, 0.36, 0.1), 0.08, 0),           # the right foot, on the pedestal's top
        ((-0.12, 0.0, 1.12), (0.16, 0.0, 1.85), 0.3, 0),            # the body, bent forward
        ((0.14, -0.36, 1.95), (0.14, 0.36, 1.95), 0.2, 0),          # the shoulders
        ((0.32, -0.12, 2.3), (0.33, -0.12, 2.33), 0.2, 0),          # the head, bowed
        ((0.42, -0.12, 2.12), (0.45, -0.12, 2.06), 0.1, -1),        # the beard
        ((0.16, -0.42, 1.95), (0.64, -0.3, 1.34), 0.13, 0),         # the left arm down to the knee
        ((0.64, -0.3, 1.34), (0.46, -0.16, 2.06), 0.11, 0),         # the forearm up to the chin
        ((0.16, 0.42, 1.95), (0.42, 0.5, 1.45), 0.13, 0),           # the right arm stretched out
        ((0.42, 0.5, 1.45), (0.68, 0.4, 1.02), 0.11, 0),            # the hand on the right knee
    ]
    basket = (-0.15, 0.0, 0.36, 0.8)    # f, r, radius, height (u)
    RK = 1.35                           # the limbs' thickness: a colossus, heavier than life

    def extent(hs):
        def world(f, r_):
            return F * f * hs + Rv * r_ * hs
        pts = [world(p[0], p[1]) for (a_, b_, rr, _) in parts for p in (a_, b_)]
        rad = [rr * RK * hs for (_, _, rr, _) in parts for _ in (0, 1)]
        bc = world(basket[0], basket[1])
        lo = np.min([p - r_ for p, r_ in zip(pts, rad)] + [bc - basket[2] * hs], axis=0)
        hi = np.max([p + r_ for p, r_ in zip(pts, rad)] + [bc + basket[2] * hs], axis=0)
        return lo, hi
    room = 2 - 2 * PEDESTAL_INSET - 0.2            # a margin of about 1.5 px on each side
    lo1, hi1 = extent(1.0)
    hs = room / float(np.max(hi1 - lo1))
    # the vertical scale: the highest capsule's top (its centre plus its radius) at `top`
    vs = min((top - z0 - rr * RK * hs * ZT) / (max(a_[2], b_[2]) * ZT) for (a_, b_, rr, _) in parts)

    def world(f, r_):
        return F * f * hs + Rv * r_ * hs
    lo, hi = extent(hs)
    shift = np.array([oi + 1.0, oj + 1.0]) - (lo + hi) / 2
    lo_w, hi_w = lo + shift, hi + shift
    m = PEDESTAL_INSET + 0.03
    assert lo_w[0] >= oi + m and lo_w[1] >= oj + m and hi_w[0] <= oi + 2 - m and hi_w[1] <= oj + 2 - m, (lo_w, hi_w)

    def P(p):
        w_ = world(p[0], p[1]) + shift
        return (w_[0], w_[1], z0 + p[2] * ZT * vs)
    bxy = world(basket[0], basket[1]) + shift
    cylinder(sc, bxy[0], bxy[1], basket[2] * hs, z0, basket[3] * ZT * vs, mat='bronze', top_mat='bronze', seed=243,
             bands=((2, 3, 'dark'), (6, 7, 'dark'), (10, 11, 'dark'), (14, 15, 'dark')), lo=0.1, hi=0.62, top_light=0.5)
    fig = Figure(sc, 'bronze')
    for (a_, b_, rr, tone) in parts:
        fig.capsule(P(a_), P(b_), rr * RK * hs, tone=tone)


def pedestal(sc, oi, oj, primary):
    """2 x 2: the marble pedestal of the Hercules (empty in 7.9): two steps the size of the footprint, a
    moulded block (a base moulding, a gilt-lettered panel on +j, a cornice) rising to HERCULES_TOP."""
    z = podium(sc, oi, oj, 2, 2, PEDESTAL_STEPS, seed=240)
    ins = PEDESTAL_INSET
    bi = ins + 0.05                                    # the die, between its base moulding and its cornice
    box(sc, oi + ins, oj + ins, 2 - 2 * ins, 2 - 2 * ins, 3, z0=z, mat='marble', top='marble', cornice=False, plinth=True,
        seed=241, lit=0.88, shade=0.5)

    uc = (2 - 2 * bi) * 8                              # the die's faces' middle (px)

    def letters(u, v):
        ui = np.floor(u + 64).astype(np.int64)
        vi = np.floor(v + 64).astype(np.int64)
        row = ((vi - 64) == 9) | ((vi - 64) == 12)
        return row & (np.abs(u - uc) < 6.5) & (hash2(ui, vi, 17) < 0.7) & (ui % 3 != 0)
    d = Deco().add(1, 'panel', uc=uc, v0=6, w=16, h=10, depth=1).add(1, 'paint', fn=letters, mat='gilt', light=0.75, steps=0)
    d.add(2, 'panel', uc=uc, v0=6, w=14, h=10, depth=1)
    box(sc, oi + bi, oj + bi, 2 - 2 * bi, 2 - 2 * bi, HERCULES_TOP - 3 - z, z0=z, mat='marble', top='marble', deco=d,
        cornice=False, plinth=False, seed=242, lit=0.85, shade=0.46)
    box(sc, oi + ins, oj + ins, 2 - 2 * ins, 2 - 2 * ins, 3, z0=HERCULES_TOP - 3, mat='marble', top='marble', cornice=True,
        plinth=False, seed=244, lit=0.92, shade=0.52, top_light=0.86)


def hercules(sc, oi, oj, primary):
    """2 x 2: the bronze Hercules of Lysippos, seated, huge, on his marble pedestal (the same pedestal,
    pixel for pixel, as the empty one: the figure stands wholly on its top)."""
    pedestal(sc, oi, oj, primary)
    seated_hercules(sc, oi, oj)


def sea_tower(sc, oi, oj, primary):
    """2 x 2: a tower of the sea walls: a sloping base flush with its footprint, limestone with red brick
    bands, arrow slits, a corbelled crenellated parapet."""
    H = 84
    talus(sc, oi + E, oj + E, 2 - 2 * E, 2 - 2 * E, 6, 16, 0.2 - E + 0.01, seed=250)
    d = deco_of(bands(0, H, every=13, thick=3, start=6))
    d.add(0, 'slit', uc=[8, 17], v0=30, w=1, h=8)
    d.add(1, 'arch', uc=12.5, v0=56, w=5, h=11)
    d.add(2, 'slit', uc=12.5, v0=58, w=1, h=8)
    box(sc, oi + 0.2, oj + 0.2, 1.6, 1.6, H, mat='stone', top='stone', deco=d, courses=3, seed=251, lit=0.74, shade=0.38)
    cd = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 4 < 2) & (v < 3), add=-2)
    box(sc, oi + 0.11, oj + 0.11, 1.78, 1.78, 4, z0=H, mat='stone', top='stone', deco=cd, seed=252, cornice=False, plinth=False,
        lit=0.8, shade=0.4)
    parapet(sc, oi + E, oj + E, 2 - 2 * E, 2 - 2 * E, H + 4, 9, mat='stone', merlon=4, t=0.2)


def curtain(sc, oi, oj, primary, along='i'):
    """A crenellated curtain wall segment (2 tiles) as deep as its footprint, brick bands: the outer face
    (+j, or +i) flush with its merlons, the inner face with the wall-walk's parapet; joins end to end."""
    H = 46
    d = deco_of(bands(0, H, every=12, thick=3, start=5))
    if along == 'i':
        box(sc, oi + 0.0, oj + E, 2.0, 1 - 2 * E, H, mat='stone', top='stone', deco=d, courses=3, seed=261, lit=0.74, shade=0.38,
            corner=False)
        parapet(sc, oi + 0.0, oj + E, 2.0, 1 - 2 * E, H, 10, mat='stone', merlon=4, t=0.14, sides=('+j',))
        parapet(sc, oi + 0.0, oj + E, 2.0, 1 - 2 * E, H, 6, mat='stone', t=0.08, sides=('-j',))
    else:
        box(sc, oi + E, oj + 0.0, 1 - 2 * E, 2.0, H, mat='stone', top='stone', deco=d, courses=3, seed=261, lit=0.74, shade=0.38,
            corner=False)
        parapet(sc, oi + E, oj + 0.0, 1 - 2 * E, 2.0, H, 10, mat='stone', merlon=4, t=0.14, sides=('+i',))
        parapet(sc, oi + E, oj + 0.0, 1 - 2 * E, 2.0, H, 6, mat='stone', t=0.08, sides=('-i',))


def mitaton(sc, oi, oj, primary):
    """3 x 2: the Mitaton (the mosque of the Saracen merchants) on a stone socle: a low domed hall, plain
    plaster, a small porch on +j standing on the socle. No minaret."""
    T = 6
    socle(sc, oi, oj, 3, 2, T, mat='stone', seed=270, lit=0.76, shade=0.4)
    sc.zoff = T
    H = 40
    d = Deco()
    d.add(1, 'arch', uc=[6, 12, 30.5, 36.5], v0=12, w=4, h=14)
    d.add(1, 'archdoor', uc=21.3, v0=0, w=8, h=22, fill='wood', rim_mat='stone')
    d.add(2, 'arch', uc=centres(1.32 * 16, 2, 3), v0=12, w=4, h=14)
    d.add(0, 'line', v=H - 4, light=1, shadow=1)
    box(sc, oi + 0.14, oj + 0.14, 2.72, 1.32, H, mat='plaster', top='plaster', deco=d, seed=271, lit=0.76, shade=0.42)
    parapet(sc, oi + 0.14, oj + 0.14, 2.72, 1.32, H, 3, mat='plaster', t=0.05)
    polygon_prism(sc, oi + 1.5, oj + 0.8, 0.62, H, 12, n=8, rot=math.pi / 8, mat='plaster',
                  windows=lambda ang, v: np.where((v > 3) & (v < 10) & (np.abs(((ang / (2 * np.pi) * 8) % 1) - 0.5) < 0.16), 1, 0), seed=272)
    dome(sc, oi + 1.5, oj + 0.8, 0.66, H + 12, mat='plaster', squash=0.92, lo=0.2, hi=0.84, cap='gilt', grain_amt=0.02)
    s = finial_sprite('current')
    sc.overlay(finial_sprite, oi + 1.5, oj + 0.8, H + 12 + ZT * 0.92 * 0.66 - 1, (s.width // 2, s.height - 1))
    # the porch: two columns and a lean-to roof before the door
    colonnade(sc, oi + 1.0, oj + 1.84, 0.66, 'i', 2, 0.06, 0, 26)
    shed_roof(sc, oi + 0.92, oj + 1.46, 0.82, 0.48, 26, 5, toward='+j', mat='terracotta')
    sc.zoff = 0


def niketas_house(sc, oi, oj, primary):
    """3 x 2: the house of Niketas's friend on its stone stoop: two storeys, a corbelled upper floor
    (3 px out), a terracotta roof and its chimney, a dark arched entrance under a low portico on +j.
    Warm, homely."""
    T = 5
    socle(sc, oi, oj, 3, 2, T, mat='stone', seed=280, lit=0.74, shade=0.38, courses=0)
    sc.zoff = T
    d = Deco()
    closed_door(d, 1, 1.3 * 16, 8, 18, step=2, rim_mat='stone')
    d.add(1, 'shutter', uc=[7, 2.62 * 16 - 7], v0=10, w=4, h=8, shutter_mat='blue')
    d.add(2, 'shutter', uc=centres(1.4 * 16, 2, 3), v0=10, w=4, h=8, shutter_mat='blue')
    box(sc, oi + 0.24, oj + 0.18, 2.62, 1.4, 28, mat='stone', top='stone', deco=d, seed=281, courses=4, lit=0.74, shade=0.4)
    u = Deco()
    u.add(1, 'shutter', uc=centres(2.86 * 16, 4, 3), v0=8, w=4, h=10, shutter_mat='blue')
    u.add(2, 'shutter', uc=centres(1.6 * 16, 2, 3), v0=8, w=4, h=10, shutter_mat='blue')
    u.add(0, 'paint', fn=lambda u_, v: v < 1.5, add=-2)
    box(sc, oi + 0.07, oj + 0.1, 2.86, 1.66, 26, z0=28, mat='ochre', top='ochre', deco=u, seed=282, lit=0.76, shade=0.4)
    for k in range(9):
        box(sc, oi + 0.2 + k * 0.32, oj + 1.58, 0.08, 0.18, 2, z0=26, mat='wood', top='wood', cornice=False, plinth=False,
            corner=False, seed=283)
    hip_roof(sc, oi + 0.04, oj + 0.07, 2.92, 1.72, 54, 14, mat='terracotta', overhang=0.0)
    box(sc, oi + 0.5, oj + 0.4, 0.22, 0.22, 26, z0=46, mat='stone', top='dark', seed=286, cornice=True, lit=0.74, shade=0.38)
    # the portico: a lean-to on two posts before the door
    colonnade(sc, oi + 0.92, oj + 1.86, 0.8, 'i', 2, 0.05, 0, 18, mat='wood', capital='wood')
    shed_roof(sc, oi + 0.86, oj + 1.58, 0.92, 0.36, 18, 5, toward='+j', mat='terracotta')
    # a vine on the lit wall, pots on the stoop
    vine = Deco().add(1, 'paint', fn=lambda u_, v: (hash2(np.floor(u_ + 64).astype(np.int64) // 2, np.floor(v).astype(np.int64) // 2, 9) < 0.6)
                      & (u_ > 32) & (u_ < 44) & (v < 40 - np.abs(u_ - 38) * 1.8), mat='foliage', light=0.55, steps=0)
    box(sc, oi + 0.24, oj + 1.58, 2.62, 0.02, 28, mat='stone', top='stone', deco=vine, seed=284, plinth=False, cornice=False)
    for (pi, pj) in [(0.55, 1.78), (1.92, 1.8), (2.2, 1.76)]:
        cylinder(sc, oi + pi, oj + pj, 0.07, 0, 4, mat='terracotta', seed=285)
        dome(sc, oi + pi, oj + pj, 0.09, 4, mat='foliage', squash=1.2, lo=0.2)
    sc.zoff = 0


def aqueduct(sc, oi, oj, primary):
    """3 x 1: the Aqueduct of Valens: two tiers as deep as the footprint, along i, brick and stone; the
    lower arches blind (walled up with coursed masonry 3 px in from each face, in shade: nothing to walk
    through), the upper ones the open arches under the water channel (dark, well above head height);
    segments join end to end."""
    j0, dd = E, 1 - 2 * E
    d1 = deco_of(bands(0, 54, every=11, thick=2, start=4))
    arcade_slab(sc, oi + 0.0, oj + j0, 3.0, dd, 54, along='i', bays=3, arch_w=12, arch_h=42, mat='stone', seed=291,
                deco=d1, courses=3, corner=False, lit=0.74, shade=0.38, sill=5)
    rec = 3.0 / 16

    def infill(cv, sel):          # the blind arches' walling: coursed stone in the recess's shade
        ctx = cv.ctx
        f = ctx['face']
        vi = np.floor(ctx['z']).astype(np.int64)
        ui = np.floor((ctx['gx'] - oi) * 16).astype(np.int64)
        course = vi // 4
        steps = grain(ctx, 0.05, 294)
        steps = steps - ((vi % 4 == 0) & (f > 0)) * 1.0
        steps = steps - (((ui + (course % 2) * 3) % 6 == 0) & (vi % 4 != 0) & (f > 0)) * 1.0
        brick = (f > 0) & (vi >= 26) & (vi < 28)
        cv.mat[sel] = np.where(brick, MID['brick'], MID['stone'])[sel]
        cv.light[sel] = np.where(f == 0, 0.5, np.where(f == 1, 0.4, 0.26))[sel]
        cv.steps[sel] = steps[sel]
    u = (sc.GX - oi) * 16
    k = np.floor(u / 16.0)
    du = np.abs(u - (k + 0.5) * 16.0)
    inside = (sc.GX >= oi) & (sc.GX < oi + 3.0) & (sc.GY >= oj + j0 + rec) & (sc.GY < oj + j0 + dd - rec) & (du < 6.5)
    sc.add(np.where(inside, 43.0, -1.0), infill, bot=0.0)
    d2 = deco_of(bands(0, 34, every=11, thick=2, start=4))
    arcade_slab(sc, oi + 0.0, oj + j0, 3.0, dd, 34, z0=54, along='i', bays=6, arch_w=6, arch_h=24, mat='stone', seed=292,
                deco=d2, courses=3, corner=False, lit=0.74, shade=0.38)

    def dark(cv, sel):            # the upper arches open: what shows through them is the dark under the channel
        ctx = cv.ctx
        cv.mat[sel] = MID['void']
        cv.light[sel] = np.where(ctx['face'][sel] == 0, 0.5, 0.0)
        cv.steps[sel] = 0
    k2 = np.floor(u / 8.0)
    du2 = np.abs(u - (k2 + 0.5) * 8.0)
    inside2 = (sc.GX >= oi) & (sc.GX < oi + 3.0) & (sc.GY >= oj + j0 + rec) & (sc.GY < oj + j0 + dd - rec) & (du2 < 3.2)
    sc.add(np.where(inside2, 54.0 + 25.0, -1.0), dark, bot=54.0)
    box(sc, oi + 0.0, oj + j0, 3.0, dd, 5, z0=88, mat='stone', top='stone', seed=293, corner=False, lit=0.8, shade=0.42)


def church2(sc, oi, oj, primary):
    small_church(sc, oi, oj, primary, wall='plaster', dome_mat='lead', roof='terracotta', banded=False, seed=301)


def small_church(sc, oi, oj, primary, wall='stone', dome_mat='copper', roof='terracotta', banded=True, seed=311):
    """2 x 2: a cross-in-square church: the square full to the footprint's edges, the cross shown in the
    roofs (the arms gabled at H, the corner bays hipped at H - 8), a drum and its dome, a gilt cross."""
    H = 42
    Hc = H - 8
    w = 2 - 2 * E

    def deco(extra):
        d = deco_of(bands(0, H + 24, every=9, thick=2, start=4)) if banded else Deco()
        for it in extra:
            d.add(it[0], it[1], **it[2])
        return d
    trim = 'stone' if wall != 'stone' else 'marble'
    box(sc, oi + E, oj + E, w, w, Hc, mat=wall, top=roof, deco=deco([(0, 'arch', dict(uc=[5, 27], v0=10, w=3, h=10))]), seed=seed)
    hip_roof(sc, oi + E, oj + E, w, w, Hc, 5, mat=roof, overhang=0.0)
    arm_j = deco([(1, 'archdoor', dict(uc=12.8 - 0.62 * 16 + 0.62 * 16, v0=0, w=7, h=22, fill='wood', rim_mat=trim)),
                  (1, 'arch', dict(uc=12.8 - 0.62 * 16 + 0.62 * 16, v0=27, w=4, h=9, rim_mat=trim))])
    arm_i = deco([(2, 'archdoor', dict(uc=12.8, v0=0, w=7, h=22, fill='wood', rim_mat=trim)),
                  (2, 'arch', dict(uc=12.8, v0=27, w=4, h=9, rim_mat=trim)),
                  (1, 'bifora', dict(uc=[6, 0.8 * 16 + 1.0 * 16 + 4], v0=14, w=7, h=12))])
    box(sc, oi + 0.6, oj + E, 0.8, w, H, mat=wall, top=roof, deco=arm_j, seed=seed + 1)
    box(sc, oi + E, oj + 0.6, w, 0.8, H, mat=wall, top=roof, deco=arm_i, seed=seed + 2)
    gable_roof(sc, oi + 0.6, oj + E, 0.8, w, H, 9, along='j', mat=roof, overhang=0.02, gable_mat=wall)
    gable_roof(sc, oi + E, oj + 0.6, w, 0.8, H, 9, along='i', mat=roof, overhang=0.02, gable_mat=wall)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.4, H + 4, 20, mat=wall, top_mat=dome_mat, windows=drum_windows(8, 5, 16, 0.2),
             bands=((18, 20, 'light'),), seed=seed + 3)
    dome(sc, oi + 1.0, oj + 1.0, 0.44, H + 24, mat=dome_mat, squash=1.0, ribs=8, rib_px=1.0, cap='gilt', lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.0, oj + 1.0, H + 24 + ZT * 0.44 - 1)


def church3(sc, oi, oj, primary):
    """3 x 3: a bigger church with five domes (one high, four low), brick and stone bands: the square
    full to the edges, the cross gabled above it."""
    H = 38
    w = 3 - 2 * E
    d = deco_of(bands(0, 90, every=9, thick=2, start=4))
    for f in (1, 2):
        d.add(f, 'arch', uc=[7, 13, 34, 40], v0=10, w=4, h=14, rim_mat='marble')
    box(sc, oi + E, oj + E, w, w, H, mat='stone', top='terracotta', deco=d, seed=321, lit=0.74, shade=0.4)
    hip_roof(sc, oi + E, oj + E, w, w, H, 6, mat='terracotta', overhang=0.0)
    nx = deco_of(bands(0, 90, every=9, thick=2, start=4))
    nx.add(1, 'archdoor', uc=8, v0=0, w=8, h=26, fill='wood', rim_mat='marble')
    nx.add(2, 'archdoor', uc=8, v0=0, w=8, h=26, fill='wood', rim_mat='marble')
    nx.add(0, 'bifora', uc=8, v0=32, w=8, h=12)
    box(sc, oi + 1.0, oj + E, 1.0, w, H + 12, mat='stone', top='terracotta', deco=nx, seed=322, lit=0.74, shade=0.4)
    box(sc, oi + E, oj + 1.0, w, 1.0, H + 12, mat='stone', top='terracotta', deco=nx, seed=323, lit=0.74, shade=0.4)
    gable_roof(sc, oi + 1.0, oj + E, 1.0, w, H + 12, 9, along='j', mat='terracotta', overhang=0.02, gable_mat='stone')
    gable_roof(sc, oi + E, oj + 1.0, w, 1.0, H + 12, 9, along='i', mat='terracotta', overhang=0.02, gable_mat='stone')
    for (ci, cj) in [(0.55, 0.55), (2.45, 0.55), (0.55, 2.45), (2.45, 2.45)]:
        cylinder(sc, oi + ci, oj + cj, 0.3, H + 4, 12, mat='stone', top_mat='lead', windows=drum_windows(6, 3, 10, 0.2),
                 bands=((5, 7, 'brick', 0),), seed=324)
        dome(sc, oi + ci, oj + cj, 0.33, H + 16, mat='lead', squash=1.0, ribs=6, rib_px=1.0, lo=0.12)
    cylinder(sc, oi + 1.5, oj + 1.5, 0.5, H + 14, 34, mat='stone', top_mat='lead', windows=drum_windows(10, 8, 26, 0.2),
             bands=((0, 2, 'brick', 0), (15, 17, 'brick', 0), (32, 34, 'light')), seed=325)
    dome(sc, oi + 1.5, oj + 1.5, 0.55, H + 48, mat='lead', squash=0.96, ribs=10, rib_px=1.0, cap='gilt', lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.5, oj + 1.5, H + 48 + ZT * 0.55 * 0.96 - 1)


# the catalogue's targets for the top above the ground: z px (as LOW_TOP and the houses read heights); the
# palace hall is the exception, kept low (PALACE_HALL_TOP: its frame must not hide the 7.5 Doge's places)
LANDMARK_TOPS = {
    'hagiaSophia': (150, 170), 'hagiaEirene': (120, 140), 'boukoleon': (110, 130), 'palaceHall': (36, 42),
    'octagon': (110, 120), 'pharos': (160, 180), 'chalke': (90, 100), 'justinianColumn': (180, 195),
    'milion': (85, 95), 'senate': (75, 85), 'porphyryColumn': (165, 175), 'carvedColumn': (160, 170),
    'basilica': (85, 95), 'quadrigaGate': (115, 125), 'standSeats': (70, 80), 'standArcade': (70, 80),
    'standEnd': (70, 80), 'kathisma': (100, 110), 'obelisk': (105, 115), 'walledObelisk': (115, 125),
    'serpentColumn': (55, 65), 'hercules': (90, 100), 'pedestal': (30, 40), 'tower': (95, 105),
    'curtainI': (55, 62), 'curtainJ': (55, 62), 'mosque': (70, 80), 'niketasHouse': (75, 85),
    'aqueduct': (90, 100), 'church': (75, 85), 'church2': (75, 85), 'church3': (95, 110),
}


def LANDMARKS():
    K = Kind
    return [
        K('hagiaSophia', 6, 6, hagia_sophia, True),
        K('hagiaEirene', 4, 3, hagia_eirene, True),
        K('boukoleon', 7, 3, boukoleon, True),
        K('palaceHall', 4, 3, palace_hall, True),
        K('octagon', 3, 3, octagon, True),
        K('pharos', 2, 2, pharos, True),
        K('chalke', 3, 2, chalke, True),
        K('justinianColumn', 2, 2, justinian_column, True),
        K('milion', 2, 2, milion, True),
        K('senate', 4, 2, senate, True),
        K('porphyryColumn', 2, 2, porphyry_column, True),
        K('carvedColumn', 2, 2, carved_column, True),
        K('basilica', 5, 2, basilica, True),
        K('quadrigaGate', 3, 2, quadriga_gate, True),
        K('standSeats', 2, 4, stand_seats, True, join='j'),
        K('standArcade', 2, 4, stand_arcade, True, join='j'),
        K('standEnd', 4, 2, stand_end, True, join='i'),
        K('kathisma', 2, 3, kathisma, True),
        K('obelisk', 1, 1, obelisk, True),
        K('walledObelisk', 1, 1, walled_obelisk, True),
        K('serpentColumn', 1, 1, serpent_column, True),
        K('hercules', 2, 2, hercules, True),
        K('pedestal', 2, 2, pedestal, True),
        K('tower', 2, 2, sea_tower, True),
        K('curtainI', 2, 1, lambda sc, oi, oj, p: curtain(sc, oi, oj, p, 'i'), True, join='i'),
        K('curtainJ', 1, 2, lambda sc, oi, oj, p: curtain(sc, oi, oj, p, 'j'), True, join='j'),
        K('mosque', 3, 2, mitaton, True),
        K('niketasHouse', 3, 2, niketas_house, True),
        K('aqueduct', 3, 1, aqueduct, True, join='i'),
        K('church', 2, 2, small_church, True),
        K('church2', 2, 2, church2, True),
        K('church3', 3, 3, church3, True),
    ]


# ================================================================================================
# Houses: no ink outline (the delivered houses have none), the bank's grain, dark-brown edges.
# Each frame is a spec (storeys, materials, roof, features) and its own seeded details.
# ================================================================================================
def awning(sc, i0, j0, w, d, z_hi, z_lo, toward, cols=('cloth', 'red'), seed=401, posts=True, stripe=3, deep=False):
    """A striped cloth awning sloping from a wall (z_hi) down to its hem (z_lo) toward `toward`
    ('+j' or '+i'), inside the footprint; two thin posts under the hem. `stripe`: the stripes' width
    (px); `deep`: the coloured stripes two steps darker than the cloth's (they read in both banks: the
    CURRENT bank's pale greens and browns do not part from the pale cloth at the same light) and the
    hem (the cloth's edge) dark in the stripes' colour."""
    inside = rect_mask(sc, i0, j0, w, d)
    t = (sc.GY - j0) / d if toward == '+j' else (sc.GX - i0) / w
    top = np.where(inside, z_hi + (z_lo - z_hi) * np.clip(t, 0, 1), -1.0)

    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        rr = (ctx['gx'] if toward == '+j' else ctx['gy']) * 16 + 64
        k = np.floor(rr / stripe).astype(np.int64) % len(cols)
        mm = np.zeros(ctx['sx'].shape, np.int32)
        for n_, c in enumerate(cols):
            mm = np.where(k == n_, MID[c], mm)
        light = np.where(f == 0, 0.62, np.where(f == 1, 0.5, 0.3))
        if deep:
            plain = mm == MID['cloth']
            light = np.where(plain, np.where(f == 0, 0.62, 0.34), np.where(f == 0, 0.3, 0.0))
            mm = np.where(f != 0, MID[cols[-1]], mm)
            light = np.where(f != 0, 0.0, light)
        steps = grain(ctx, 0.02, seed, pits=0.0)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    sc.add(top, paint, bot=np.where(inside, top - 1.6, 0.0))
    if posts:
        if toward == '+j':
            pts = [(i0 + 0.05, j0 + d - 0.07), (i0 + w - 0.09, j0 + d - 0.07)]
        else:
            pts = [(i0 + w - 0.07, j0 + 0.05), (i0 + w - 0.07, j0 + d - 0.09)]
        for (pi, pj) in pts:
            box(sc, pi, pj, 0.05, 0.05, z_lo, mat='wood', top='wood', cornice=False, plinth=False, corner=False,
                seed=seed + 1, lit=0.6, shade=0.3)


def leaf_painter(ci, cj, zc, r, rz, mat, seed, lo=0.1, hi=0.95):
    """Leaves: a lit left side, a dark right side, clumps of 2 px a step lighter or darker."""
    def paint(cv, sel):
        ctx = cv.ctx
        dx = (ctx['gx'] - ci) / r
        dy = (ctx['gy'] - cj) / r
        dz = (ctx['z'] - zc) / max(rz, 1e-6)
        n = np.stack([dx, dy, dz * 0.9 + 0.25], -1)
        n = n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9)
        L = np.clip(n @ LIGHT, -1, 1)
        light = lo + (hi - lo) * np.clip(L * 0.5 + 0.5, 0, 1) ** 1.3
        x = np.floor(ctx['sx']).astype(np.int64) + 4096
        y = np.floor(ctx['sy']).astype(np.int64) + 4096
        cl = hash2(x // 2, (y + (x // 2) % 2) // 2, seed)
        steps = np.where(cl < 0.28, -1.0, np.where(cl > 0.82, 1.0, 0.0))
        steps = steps - (hash2(x, y, seed + 1) < 0.07) * 1.0
        cv.mat[sel] = MID[mat]
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    return paint


def leafy(sc, ci, cj, r, zc, rz, mat='foliage', seed=411, bot=None):
    """An ellipsoid of leaves (a bush, a tree's crown); bot: a flat underside (a bush on the ground)."""
    rho2 = ((sc.GX - ci) ** 2 + (sc.GY - cj) ** 2) / (r * r)
    inside = rho2 < 1
    hh = rz * np.sqrt(np.clip(1 - rho2, 0, None))
    top = np.where(inside, zc + hh, -1.0)
    b = np.where(inside, np.maximum(zc - hh if bot is None else bot, 0.0), 0.0)
    return sc.add(top, leaf_painter(ci, cj, zc, r, rz, mat, seed), bot=b)


def tree(sc, ci, cj, r, trunk, rz=None, seed=415, mat='foliage'):
    """A small tree: a trunk and a round crown."""
    cylinder(sc, ci, cj, 0.035, 0, trunk + 2, mat='wood', seed=seed, lo=0.2, hi=0.6, rim=False)
    rz = rz or r * ZT * 0.8
    leafy(sc, ci, cj, r, trunk + rz * 0.75, rz, mat=mat, seed=seed + 1)


def cypress(sc, ci, cj, r, z0, h, seed=421):
    """A cypress: a dark green flame, widest a third of the way up, a pointed top."""
    rho = np.hypot(sc.GX - ci, sc.GY - cj) / r
    inside = rho < 1
    top = np.where(inside, z0 + h * (1 - 0.74 * rho ** 1.15), -1.0)
    bot = np.where(inside, z0 + h * 0.26 * rho ** 2, 0.0)

    def paint(cv, sel):
        ctx = cv.ctx
        dx = ctx['gx'] - ci
        dy = ctx['gy'] - cj
        nl = np.hypot(dx, dy) + 1e-9
        Ls = (dx * LIGHT[0] + dy * LIGHT[1]) / nl / np.hypot(LIGHT[0], LIGHT[1])
        light = 0.12 + 0.75 * np.clip(Ls * 0.5 + 0.5, 0, 1) ** 1.2
        x = np.floor(ctx['sx']).astype(np.int64) + 4096
        y = np.floor(ctx['sy']).astype(np.int64) + 4096
        cl = hash2(x // 2, (y + x // 2) // 3, seed)
        steps = np.where(cl < 0.3, -1.0, np.where(cl > 0.8, 1.0, 0.0))
        cv.mat[sel] = MID['cypress']
        cv.light[sel] = light[sel]
        cv.steps[sel] = steps[sel]
    sc.add(top, paint, bot=bot)
    cylinder(sc, ci, cj, 0.04, 0, 3, mat='wood', seed=seed + 2, rim=False, lo=0.2, hi=0.5)


def goods(sc, i, j, kind, seed):
    """A shop's goods on the street: a crate, a jar, a basket of fruit, a sack, bolts of cloth."""
    if kind == 'crate':
        box(sc, i - 0.09, j - 0.09, 0.18, 0.18, 5, mat='wood', top='wood', cornice=False, plinth=False, corner=False,
            seed=seed, lit=0.66, shade=0.34, deco=Deco().add(0, 'line', v=2, light=0, shadow=1))
    elif kind == 'jar':
        cylinder(sc, i, j, 0.07, 0, 5, mat='terracotta', top_mat='terracotta', seed=seed, rim=False, lo=0.25, hi=0.85)
        dome(sc, i, j, 0.07, 5, mat='terracotta', squash=0.8, lo=0.25, hi=0.9)
    elif kind == 'basket':
        cylinder(sc, i, j, 0.1, 0, 3, mat='wood', top_mat='goods', seed=seed, lo=0.3, hi=0.8)
        dome(sc, i, j, 0.09, 3, mat='goods', squash=0.6, lo=0.3, hi=0.95, grain_amt=0.2)
    elif kind == 'sack':
        leafy(sc, i, j, 0.1, 2.5, 3.5, mat='cloth', seed=seed, bot=0.0)
    elif kind == 'bolts':
        col = ['red', 'blue', 'green'][seed % 3]
        box(sc, i - 0.1, j - 0.08, 0.2, 0.16, 3, mat=col, top=col, cornice=False, plinth=False, corner=False, seed=seed,
            lit=0.66, shade=0.36, deco=Deco().add(0, 'line', v=1, light=1, shadow=0))
        box(sc, i - 0.08, j - 0.06, 0.16, 0.12, 2, z0=3, mat='cloth', top='cloth', cornice=False, plinth=False, corner=False,
            seed=seed + 1, lit=0.7, shade=0.4)


def vine_fn(uc, half, vtop, seed):
    """A vine climbing a wall from the ground: a ragged triangle of leaves (u, v of the storey)."""
    def fn(u, v):
        ui = np.floor(u + 64).astype(np.int64)
        vi = np.floor(v + 64).astype(np.int64)
        reach = vtop - np.abs(u - uc) * vtop / max(half, 1e-6) * 0.8
        return (np.abs(u - uc) < half) & (v < reach) & (hash2(ui // 2, vi // 2, seed) < 0.64)
    return fn


def timber_fn(H, pitch, seed):
    """A timber frame on plaster: posts, a sill beam and a plate, a brace in some bays."""
    def fn(u, v):
        uu = u + 64
        post = np.mod(np.floor(uu), pitch) == 0
        beam = (v < 1) | (v >= H - 2)
        k = np.floor(uu / pitch).astype(np.int64)
        flip = hash2(k, k * 0 + 3, seed) < 0.5
        t = np.mod(uu, pitch) / pitch
        diag = np.where(flip, t, 1 - t)
        brace = (hash2(k, k * 0 + 7, seed) < 0.6) & (np.abs(diag - v / H) < 0.8 / pitch)
        return post | beam | brace
    return fn


def storey_openings(face, L, H, k, R, S, door=False):
    """The openings of one face of one storey: doors on the ground floor, windows above."""
    items = []
    pitch = R.pick(S.get('pitch', (9, 10, 12)))
    nb = max(1, int(L // pitch))
    cs = centres(L, nb, 1.0)
    pitch = (L - 2) / nb
    door_bay = None
    if door:
        door_bay = nb // 2 if nb % 2 else R.int(0, nb - 1)
    style = S['win'] if k > 0 else S.get('ground_win', 'small')
    for n_, uc in enumerate(cs):
        uc = uc + (R.int(-1, 1) if pitch > 9 else 0)
        if n_ == door_bay:
            kind = S.get('door_kind', 'archdoor')
            dh = min(H - 4, 13)
            dw = 5 if pitch < 9 else 6
            items.append((face, kind, dict(uc=uc, v0=0, w=dw, h=dh, fill=S.get('door_fill', 'wood'),
                                           rim_mat=S.get('trim'))))
            continue
        if k == 0:
            if style == 'small' and R.chance(0.8):
                items.append((face, 'rect', dict(uc=uc, v0=H - 9, w=2 if pitch < 8 else 3, h=3)))
            elif style == 'grille':
                items.append((face, 'grille', dict(uc=uc, v0=5, w=4, h=6, grille_mat='wood')))
            elif style == 'shop':
                items += shop_window_items(face, uc, min(pitch - 2, 7), min(H - 5, 11), sill=5, rim_mat=S.get('trim') or 'wood',
                                           seed=n_)
            continue
        if R.chance(S.get('blank', 0.08)) and nb > 1:
            continue
        st = style if not isinstance(style, (list, tuple)) else R.pick(style)
        if st == 'shutter' and pitch >= 8:
            items.append((face, 'shutter', dict(uc=uc, v0=5, w=3, h=min(7, H - 8), shutter_mat=S['shutter'])))
        elif st == 'bifora' and pitch >= 8:
            items.append((face, 'bifora', dict(uc=uc, v0=5, w=6, h=min(8, H - 7), rim_mat=S.get('trim'))))
        elif st in ('arch', 'shutter', 'bifora'):
            items.append((face, 'arch', dict(uc=uc, v0=5, w=3 if pitch >= 6 else 2, h=min(8, H - 7), rim_mat=S.get('trim'))))
        elif st == 'square':
            items.append((face, 'rect', dict(uc=uc, v0=7, w=3, h=4)))
        elif st == 'grille':
            items.append((face, 'grille', dict(uc=uc, v0=5, w=4, h=min(7, H - 8), grille_mat=S['shutter'])))
    return items


def terrace_furniture(sc, i0, j0, w, d, z, items, seed):
    """What stands on a roof terrace, by the house: big jars, a chimney stack, a laundry line, a kiosk."""
    R = Rand(seed)
    for it in items:
        if it == 'jars':
            for q, (pi, pj) in enumerate([(i0 + w - 0.2, j0 + 0.22), (i0 + w - 0.2, j0 + 0.42), (i0 + w - 0.4, j0 + 0.2)][:2 + R.int(0, 1)]):
                cylinder(sc, pi, pj, 0.08, z, 5, mat='terracotta', top_mat='terracotta', seed=seed + q, rim=False, lo=0.25, hi=0.85)
                dome(sc, pi, pj, 0.08, z + 5, mat='terracotta', squash=0.7, lo=0.25, hi=0.9)
        elif it == 'chimney':
            box(sc, i0 + w * 0.62, j0 + 0.14, 0.16, 0.16, 10, z0=z, mat='stone', top='dark', seed=seed + 3, cornice=True,
                lit=0.74, shade=0.38)
        elif it == 'laundry':
            (pa, pb) = ((i0 + 0.2, j0 + d * 0.5), (i0 + w - 0.2, j0 + d * 0.5))
            for (pi, pj) in (pa, pb):
                box(sc, pi - 0.025, pj - 0.025, 0.05, 0.05, 9, z0=z, mat='wood', top='wood', cornice=False, plinth=False,
                    corner=False, seed=seed + 4)
            box(sc, pa[0], pa[1] - 0.01, pb[0] - pa[0], 0.02, 0.6, z0=z + 8.4, mat='dark', top='dark', cornice=False,
                plinth=False, corner=False, seed=seed + 5)
            span = pb[0] - pa[0]
            for q, t_ in enumerate(np.arange(0.1, span - 0.12, 0.2)):
                col = ('cloth', 'blue', 'red', 'cloth', 'green')[(q + R.int(0, 4)) % 5]
                box(sc, pa[0] + t_, pa[1] - 0.01, 0.13, 0.02, 4 + (q % 2), z0=z + 8.4 - 4 - (q % 2), mat=col, top=col,
                    cornice=False, plinth=False, corner=False, seed=seed + 6 + q, lit=0.7, shade=0.4)
        elif it == 'kiosk':
            ki, kj, kw = i0 + w - 0.62, j0 + 0.16, 0.46
            for (pi, pj) in [(ki, kj), (ki + kw - 0.05, kj), (ki, kj + kw - 0.05), (ki + kw - 0.05, kj + kw - 0.05)]:
                box(sc, pi, pj, 0.05, 0.05, 7, z0=z, mat='marble', top='marble', cornice=False, plinth=False, corner=False,
                    seed=seed + 7, lit=0.84, shade=0.46)
            box(sc, ki - 0.02, kj - 0.02, kw + 0.04, kw + 0.04, 2, z0=z + 7, mat='marble', top='marble', cornice=False,
                plinth=False, corner=False, seed=seed + 8, lit=0.86, shade=0.48)
            pyramid(sc, ki - 0.02, kj - 0.02, kw + 0.04, kw + 0.04, z + 9, 4, mat='housecopper', pattern='rows', seed=seed + 9)


HOUSE_DEFAULTS = dict(storeys=2, sh=18, wall='ochre', ground=None, top_wall=None, bands=False, quoins=None,
                      roof='hip', roof_mat='terracotta', rise=None, jetty=False, timber=False, win='shutter',
                      shutter='blue', doors=(1,), door_kind='archdoor', shop=None, awning=('cloth', 'red'),
                      goods=('crate', 'jar', 'basket'), arcade=None, balcony=None, loggia=None, vine=None,
                      tower=False, plants=True, trim=None, ground_win='small', frieze=None, pergola=False,
                      grain=0.07, courses=0)


HOUSE_ROOF = {'lead': 'houselead', 'copper': 'housecopper'}   # a house's lead and copper: the house ramps


def house(sc, oi, oj, a, b, spec, seed):
    """A town house on a x b tiles from a spec; seeded details (window bays, plants, goods)."""
    S = dict(HOUSE_DEFAULTS)
    S.update(spec)
    S['roof_mat'] = HOUSE_ROOF.get(S['roof_mat'], S['roof_mat'])
    R = Rand(seed)
    n, sh = S['storeys'], S['sh']
    e = 0.06
    shop = S['shop']
    rec = {1: 0.0, 2: 0.0}            # recess of the body on +j (1) and +i (2) for a shop's stall
    if shop:
        for f in (shop if isinstance(shop, tuple) else (shop,)):
            rec[f] = 0.36
    arc = S['arcade'] if isinstance(S['arcade'], tuple) else ((S['arcade'],) if S['arcade'] else ())
    log = S['loggia'] if isinstance(S['loggia'], tuple) else ((S['loggia'],) if S['loggia'] else ())
    bal = S['balcony']                 # (face, storey)
    i0, j0 = oi + e, oj + e
    i1, j1 = oi + a - e - rec[2], oj + b - e - rec[1]
    ztop = n * sh
    rect_k = []
    for k in range(n):
        z0 = k * sh
        bi0, bj0, bi1, bj1 = i0, j0, i1, j1
        if S['jetty'] and k == 0:
            bi1 -= 0.12
            bj1 -= 0.12
        if k == 0:
            if 1 in arc:
                bj1 -= 0.3
            if 2 in arc:
                bi1 -= 0.3
        if bal and k >= bal[1]:
            if bal[0] == 1:
                bj1 -= 0.2
            else:
                bi1 -= 0.2
        if k == n - 1:
            if 1 in log:
                bj1 -= 0.28
            if 2 in log:
                bi1 -= 0.28
        if S['tower'] and k == n - 1:
            bi0 += 0.2
            bj0 += 0.2
            bi1 -= 0.2
            bj1 -= 0.2
        rect_k.append((bi0, bj0, bi1, bj1))
        wall = S['ground'] if (k == 0 and S['ground']) else (S['top_wall'] if (k == n - 1 and S['top_wall']) else S['wall'])
        L1, L2 = (bi1 - bi0) * 16, (bj1 - bj0) * 16
        d = Deco()
        if S['timber'] and k > 0:
            d.add(0, 'paint', fn=timber_fn(sh, R.pick((5, 6, 7)), seed + k), mat='wood', light=lambda f: np.where(f == 1, 0.5, 0.26), steps=0)
        if S['bands']:
            for it in bands(0, sh, every=7, thick=2, start=R.int(2, 4), mat='brick' if wall != 'brick' else 'stone'):
                d.add(it[0], it[1], **it[2])
        if S['vine'] and k * sh < 40:
            vf, vu = S['vine']
            Lf = L1 if vf == 1 else L2
            uc = Lf * vu
            d.add(vf, 'paint', fn=vine_fn(uc, 5.5, 40 - z0, seed + 31), mat='foliage',
                  light=lambda f: np.where(f == 1, 0.62, 0.3), steps=0)
        if S['frieze'] and k < n - 1:
            d.add(0, 'dash', v=sh - 3, p=4, n=2, mat=S['frieze'])
        for f, L in ((1, L1), (2, L2)):
            if L < 4:
                continue
            for it in storey_openings(f, L, sh, k, R, S, door=(k == 0 and f in S['doors'] and f not in arc)):
                d.add(it[0], it[1], **it[2])
        lit_, shade_ = (0.5, 0.26) if (k == 0 and arc) else (0.74, 0.38)
        if k == n - 1 and log:      # the wall behind a loggia is in its shade
            lit_ = 0.4 if 1 in log else lit_
            shade_ = 0.22 if 2 in log else shade_
        terrace_floor = k == n - 1 and S['roof'] == 'terrace'
        box(sc, bi0, bj0, bi1 - bi0, bj1 - bj0, sh, z0=z0, mat=wall,
            top=(('terracotta' if wall == 'stone' else 'stone') if terrace_floor else wall), deco=d, seed=seed + 3 * k,
            courses=S['courses'] if wall == 'stone' else 0, quoins=S['quoins'], grain_amt=S['grain'],
            cornice=(k < n - 1 or S['roof'] == 'terrace'), plinth=(k == 0), lit=lit_, shade=shade_,
            top_light=(0.62 if terrace_floor else None), top_grain=(0.04 if terrace_floor else None))
        # the jettied house's ground floor: a stone step to the footprint's edges under the jetty
        if S['jetty'] and k == 0:
            stp = Deco().add(0, 'line', v=3, light=1, shadow=0)
            box(sc, i0, bj1, i1 - i0, j1 - bj1, 4, mat='stone', top='stone', deco=stp, seed=seed + 8, corner=False,
                lit=0.74, shade=0.38)
            box(sc, bi1, j0, i1 - bi1, bj1 - j0, 4, mat='stone', top='stone', deco=stp, seed=seed + 8, corner=False,
                lit=0.74, shade=0.38)
        # the jetty's joists under the upper floor
        if S['jetty'] and k == 1:
            for t_ in np.arange(0.12, bi1 - bi0, 0.3):
                box(sc, bi0 + t_, bj1 - 0.14, 0.06, 0.14, 2, z0=z0 - 2, mat='wood', top='wood', cornice=False,
                    plinth=False, corner=False, seed=seed + 9, lit=0.5, shade=0.28)
            for t_ in np.arange(0.12, bj1 - bj0, 0.3):
                box(sc, bi1 - 0.14, bj0 + t_, 0.14, 0.06, 2, z0=z0 - 2, mat='wood', top='wood', cornice=False,
                    plinth=False, corner=False, seed=seed + 10, lit=0.5, shade=0.28)
    # the ground floor's arcade (a portico before the shops)
    for f in arc:
        L = ((i1 - i0) if f == 1 else (j1 - j0)) * 16
        bays = max(1, int(round(L / 15)))
        ad = Deco()
        if S['bands']:
            for it in bands(0, sh, every=7, thick=2, start=3, mat='brick'):
                ad.add(it[0], it[1], **it[2])
        am = S['ground'] or S['wall']
        if f == 1:
            arcade_slab(sc, i0, j1 - 0.14, i1 - i0, 0.14, sh, along='i', bays=bays, margin=1.5, arch_w=min(9, L / bays - 4),
                        arch_h=sh - 5, mat=am, seed=seed + 41, deco=ad, corner=False, sill=4)
            for ei in (i0, i1 - 0.12):
                box(sc, ei, j1 - 0.3, 0.12, 0.16, sh, mat=am, top=am, seed=seed + 42, corner=False, cornice=False, lit=0.5, shade=0.26)
        else:
            arcade_slab(sc, i1 - 0.14, j0, 0.14, j1 - j0, sh, along='j', bays=bays, margin=1.5, arch_w=min(9, L / bays - 4),
                        arch_h=sh - 5, mat=am, seed=seed + 41, deco=ad, corner=False, sill=4)
            for ej in (j0, j1 - 0.12):
                box(sc, i1 - 0.3, ej, 0.16, 0.12, sh, mat=am, top=am, seed=seed + 42, corner=False, cornice=False, lit=0.5, shade=0.26)
        # stalls in the portico: goods by the back wall
        for t_ in np.arange(0.3, (L / 16) - 0.2, 0.45):
            kind = R.pick(S['goods'])
            if f == 1:
                goods(sc, i0 + t_, j1 - 0.22, kind, seed + int(t_ * 10))
            else:
                goods(sc, i1 - 0.22, j1 - t_, kind, seed + int(t_ * 10))
    # a hanging balcony: the ledge, its rail of posts, brackets below
    if bal:
        f, kb = bal
        zb = kb * sh
        bi0, bj0, bi1, bj1 = rect_k[kb]
        rail = Deco().add(0, 'paint', fn=lambda u, v: (np.mod(np.floor(u + 64), 3) != 0) & (v < 3.5), add=-3)
        if f == 1:
            box(sc, bi0 + 0.1, bj1, bi1 - bi0 - 0.2, 0.2, 1.5, z0=zb - 1.5, mat='wood', top='wood', cornice=False, plinth=False,
                corner=False, seed=seed + 51, lit=0.55, shade=0.3)
            box(sc, bi0 + 0.1, bj1 + 0.15, bi1 - bi0 - 0.2, 0.05, 5, z0=zb, mat='wood', top='wood', cornice=False, plinth=False,
                corner=False, seed=seed + 52, deco=rail, lit=0.6, shade=0.3)
        else:
            box(sc, bi1, bj0 + 0.1, 0.2, bj1 - bj0 - 0.2, 1.5, z0=zb - 1.5, mat='wood', top='wood', cornice=False, plinth=False,
                corner=False, seed=seed + 51, lit=0.55, shade=0.3)
            box(sc, bi1 + 0.15, bj0 + 0.1, 0.05, bj1 - bj0 - 0.2, 5, z0=zb, mat='wood', top='wood', cornice=False, plinth=False,
                corner=False, seed=seed + 52, deco=rail, lit=0.6, shade=0.3)
    # a loggia on the top floor: an arcade with a balustrade before the recessed wall
    zl = (n - 1) * sh
    for f in log:
        bi0, bj0, bi1, bj1 = rect_k[n - 1]
        L = ((bi1 - bi0) if f == 1 else (bj1 - bj0)) * 16
        bays = max(2, int(round(L / 9)))
        if f == 1:
            arcade_slab(sc, bi0, bj1 + 0.16, bi1 - bi0, 0.12, sh, z0=zl, along='i', bays=bays, margin=1, arch_w=min(6, L / bays - 2),
                        arch_h=sh - 5, mat=S['trim'] or 'marble', seed=seed + 61, corner=False, sill=4, lit=0.8, shade=0.42)
        else:
            arcade_slab(sc, bi1 + 0.16, bj0, 0.12, bj1 - bj0, sh, z0=zl, along='j', bays=bays, margin=1, arch_w=min(6, L / bays - 2),
                        arch_h=sh - 5, mat=S['trim'] or 'marble', seed=seed + 61, corner=False, sill=4, lit=0.8, shade=0.42)
    # the roof over the top floor (a loggia or a balcony under the eaves)
    ri0, rj0, ri1, rj1 = rect_k[-1]
    if not S['tower']:
        if 1 in log or (bal and bal[0] == 1):
            rj1 = j1 + (0.0 if 1 in log else 0.0)
        if 2 in log or (bal and bal[0] == 2):
            ri1 = i1
    rw, rd = ri1 - ri0, rj1 - rj0
    rise = S['rise'] or max(6, min(14, round(min(rw, rd) * 16 * 0.5)))
    o = min(0.05, ri0 - oi, rj0 - oj)
    roof = S['roof']
    pat = 'rows' if S['roof_mat'] == 'terracotta' else 'sheet'
    if roof == 'hip':
        hip_roof(sc, ri0, rj0, rw, rd, ztop, rise, mat=S['roof_mat'], overhang=o, pattern=pat, seed=seed + 71)
    elif roof in ('gable_i', 'gable_j'):
        gable_roof(sc, ri0, rj0, rw, rd, ztop, rise, along=roof[-1], mat=S['roof_mat'], overhang=o, pattern=pat,
                   seed=seed + 71, gable_mat=S['top_wall'] or S['wall'])
    elif roof in ('shed_i', 'shed_j'):
        shed_roof(sc, ri0 - o, rj0 - o, rw + 2 * o, rd + 2 * o, ztop, max(4, rise * 0.6),
                  toward='+' + roof[-1], mat=S['roof_mat'], pattern=pat, seed=seed + 71)
        # the high back wall under the shed's top
    elif roof == 'terrace':
        parapet(sc, ri0, rj0, rw, rd, ztop, 3, mat=S['top_wall'] or S['wall'], t=0.06, merlon=S.get('merlon', 0), seed=seed + 72,
                cap='marble')
        terrace_furniture(sc, ri0, rj0, rw, rd, ztop, S.get('furniture', ()), seed + 78)
        if S['plants']:
            spots = [(ri0 + 0.22, rj0 + 0.22), (ri0 + rw - 0.24, rj0 + 0.24), (ri0 + 0.24, rj0 + rd - 0.26)]
            for q, (pi, pj) in enumerate(spots):
                if q and not R.chance(0.6):
                    continue
                cylinder(sc, pi, pj, 0.07, ztop, 3, mat='terracotta', seed=seed + 73 + q, rim=False)
                leafy(sc, pi, pj, 0.12, ztop + 5, 3.5, seed=seed + 74 + q)
        if S['pergola']:
            for (pi, pj) in [(ri0 + rw - 0.16, rj0 + rd - 0.16), (ri0 + rw - 0.16, rj0 + rd * 0.5), (ri0 + rw * 0.5, rj0 + rd - 0.16)]:
                box(sc, pi, pj, 0.05, 0.05, 11, z0=ztop, mat='wood', top='wood', cornice=False, plinth=False, corner=False, seed=seed + 75)
            leafy(sc, ri0 + rw * 0.7, rj0 + rd * 0.7, min(rw, rd) * 0.26, ztop + 12, 2.0, seed=seed + 76, bot=ztop + 10)
        # the stair hut onto the terrace
        if S.get('hut', True) and min(rw, rd) > 0.7:
            hd = Deco().add(1, 'door', uc=5, v0=0, w=4, h=7, fill='wood')
            box(sc, ri0 + 0.12, rj0 + 0.12, 0.42, 0.42, 9, z0=ztop, mat=S['top_wall'] or S['wall'], top=S['top_wall'] or S['wall'],
                deco=hd, seed=seed + 77, cornice=False)
    if S['tower']:
        pass
    # the shop's stall: the awning and the goods before the recessed wall
    if shop:
        for f in (shop if isinstance(shop, tuple) else (shop,)):
            zh, zl = sh - 1, sh - 5          # the awning: from the wall down to its hem, over the counter
            ce, cd, ch = 0.1, 0.2, 6         # the cheek walls' thickness, the counter's depth and height
            cm = S['ground'] or S['wall']
            plank = Deco().add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 4) == 0, add=-1).add(0, 'line', v=ch - 1, light=1, shadow=0)
            if f == 1:
                edge = oj + b - e
                for ei in (i0, i1 - ce):
                    box(sc, ei, j1, ce, edge - j1, zl, mat=cm, top=cm, seed=seed + 83, corner=False, lit=0.74, shade=0.38)
                box(sc, i0 + ce, edge - cd, i1 - i0 - 2 * ce, cd, ch, mat='wood', top='wood', deco=plank, seed=seed + 84,
                    corner=False, lit=0.62, shade=0.32)
                awning(sc, i0, j1, i1 - i0, edge - j1, zh, zl, '+j', cols=S['awning'], seed=seed + 81, posts=False)
                sc.zoff = ch
                for t_ in np.arange(ce + 0.12, i1 - i0 - ce - 0.08, 0.24):
                    goods(sc, i0 + t_, edge - cd / 2, R.pick(S['goods']), seed + 82 + int(t_ * 10))
                sc.zoff = 0
            else:
                edge = oi + a - e
                for ej in (j0, j1 - ce):
                    box(sc, i1, ej, edge - i1, ce, zl, mat=cm, top=cm, seed=seed + 83, corner=False, lit=0.74, shade=0.38)
                box(sc, edge - cd, j0 + ce, cd, j1 - j0 - 2 * ce, ch, mat='wood', top='wood', deco=plank, seed=seed + 84,
                    corner=False, lit=0.62, shade=0.32)
                awning(sc, i1, j0, edge - i1, j1 - j0, zh, zl, '+i', cols=S['awning'], seed=seed + 81, posts=False)
                sc.zoff = ch
                for t_ in np.arange(ce + 0.12, j1 - j0 - ce - 0.08, 0.24):
                    goods(sc, edge - cd / 2, j0 + t_, R.pick(S['goods']), seed + 82 + int(t_ * 10))
                sc.zoff = 0
    if S['tower'] and n >= 2:
        bi0, bj0, bi1, bj1 = rect_k[n - 2]
        parapet(sc, bi0, bj0, bi1 - bi0, bj1 - bj0, (n - 1) * sh, 3, mat=S['wall'], t=0.07, merlon=2, seed=seed + 91)


def courtyard_mansion(sc, oi, oj, seed=601):
    """2 x 2: a mansion around a courtyard: two wings (along -j and -i) of two storeys under one
    tiled roof, the courtyard in the front corner behind a low wall and its gate, a tree, a well."""
    R = Rand(seed)
    e, sh = 0.06, 18
    wa = (oi + e, oj + e, 2 - 2 * e, 0.84)          # the back wing along i
    wb = (oi + e, oj + e + 0.84, 0.84, 2 - 2 * e - 0.84)   # the wing along j
    S = dict(HOUSE_DEFAULTS, win='shutter', shutter='green', trim='marble')
    for (k, (i0, j0, w, d)) in enumerate((wa, wb)):
        for st in range(2):
            dd = Deco()
            for it in bands(0, sh, every=9, thick=2, start=7, mat='brick'):
                dd.add(it[0], it[1], **it[2])
            for f, L in ((1, w * 16), (2, d * 16)):
                for it in storey_openings(f, L, sh, st, R, S, door=(st == 0 and ((k == 0 and f == 1) or (k == 1 and f == 2)))):
                    dd.add(it[0], it[1], **it[2])
            box(sc, i0, j0, w, d, sh, z0=st * sh, mat='ochre', top='ochre', deco=dd, seed=seed + 3 * st + k,
                cornice=(st == 0), plinth=(st == 0), lit=0.74, shade=0.38)
    # one hipped roof over the L: two hips meeting
    hip_roof(sc, wa[0], wa[1], wa[2], wa[3], 2 * sh, 9, mat='terracotta', overhang=0.04, seed=seed + 11)
    hip_roof(sc, wb[0], wb[1] - 0.3, wb[2], wb[3] + 0.3, 2 * sh, 9, mat='terracotta', overhang=0.04, seed=seed + 12)
    # the courtyard: paving, the low wall with its gate on +j, a tree, a well
    ci0, cj0 = oi + e + 0.84, oj + e + 0.84
    cw = oi + 2 - e - ci0
    pv = Deco().add(0, 'paint', fn=lambda u, v: v < 0, add=0)
    box(sc, ci0, cj0, cw, cw, 1, mat='stone', top='marble', cornice=False, plinth=False, corner=False, seed=seed + 21,
        deco=pv, top_light=0.7)
    gate = Deco().add(1, 'archdoor', uc=cw * 8, v0=0, w=6, h=9, fill='wood', rim_mat='marble')
    box(sc, ci0, oj + 2 - e - 0.1, cw, 0.1, 11, mat='ochre', top='terracotta', deco=gate, seed=seed + 22, plinth=True)
    box(sc, oi + 2 - e - 0.1, cj0, 0.1, cw - 0.1, 11, mat='ochre', top='terracotta', seed=seed + 23, plinth=True)
    tree(sc, ci0 + 0.3, cj0 + 0.32, 0.26, 14, seed=seed + 24)
    cylinder(sc, ci0 + 0.68, cj0 + 0.52, 0.13, 1, 4, mat='marble', top_mat='void', seed=seed + 25, lo=0.4, hi=0.95)


def warehouse(sc, oi, oj, along='i', seed=701):
    """3 x 2 (or 2 x 3): a warehouse by the quay: stone with brick bands, wide doors on the long
    face, a hoist gable with a loft door and its crane beam, a rope and a hook."""
    sh = 20
    e = 0.06
    if along == 'i':
        i0, j0, w, d, face = oi + e, oj + e, 3 - 2 * e, 2 - 2 * e - 0.28, 1
    else:
        i0, j0, w, d, face = oi + e, oj + e, 2 - 2 * e - 0.28, 3 - 2 * e, 2
    L = (w if face == 1 else d) * 16
    for st in range(2):
        dd = Deco()
        for it in bands(0, sh, every=10, thick=2, start=8 if st == 0 else 4, mat='brick'):
            dd.add(it[0], it[1], **it[2])
        if st == 0:
            dd.add(face, 'archdoor', uc=[L * 0.27, L * 0.73], v0=0, w=12, h=16, fill='wood', rim_mat='brick')
            dd.add(3 - face, 'rect', uc=centres((d if face == 1 else w) * 16, 2, 4), v0=11, w=2, h=3)
        else:
            dd.add(face, 'grille', uc=[L * 0.12, L * 0.88], v0=6, w=4, h=6, grille_mat='wood')
            dd.add(3 - face, 'slit', uc=centres((d if face == 1 else w) * 16, 2, 4), v0=6, w=1, h=7)
        box(sc, i0, j0, w, d, sh, z0=st * sh, mat='stone', top='stone', deco=dd, seed=seed + st, courses=4, quoins='brick',
            cornice=(st == 0), lit=0.74, shade=0.38)
    roof_along = 'i' if along == 'i' else 'j'
    gable_roof(sc, i0, j0, w, d, 2 * sh, 11, along=roof_along, mat='houselead', overhang=0.04, pattern='sheet', seed=seed + 5,
               gable_mat='stone')
    # the hoist gable over the middle of the long face, the loft door, the beam, the rope and the hook
    hd = Deco().add(face, 'door', uc=9, v0=2, w=7, h=11, fill='wood').add(0, 'line', v=0, light=1, shadow=0)
    if face == 1:
        hi0, hj0, hw, hd_ = i0 + w / 2 - 0.55, j0 + d - 0.5, 1.1, 0.5
    else:
        hi0, hj0, hw, hd_ = i0 + w - 0.5, j0 + d / 2 - 0.55, 0.5, 1.1
    box(sc, hi0, hj0, hw, hd_, 14, z0=2 * sh - 2, mat='stone', top='stone', deco=hd, seed=seed + 6, courses=4, cornice=False)
    gable_roof(sc, hi0, hj0, hw, hd_, 2 * sh + 12, 7, along='j' if face == 1 else 'i', mat='houselead', overhang=0.03,
               pattern='sheet', seed=seed + 7, gable_mat='stone')
    if face == 1:
        bx, by = i0 + w / 2 - 0.04, j0 + d
        box(sc, bx - 0.01, by - 0.05, 0.1, 0.3, 2, z0=2 * sh + 11, mat='wood', top='wood', cornice=False, plinth=False, corner=False,
            seed=seed + 8, lit=0.62, shade=0.3)
        box(sc, bx + 0.01, by + 0.17, 0.06, 0.06, 20, z0=2 * sh - 9, mat='dark', top='dark', cornice=False, plinth=False, corner=False, seed=seed + 9)
        box(sc, bx, by + 0.16, 0.08, 0.08, 3, z0=2 * sh - 12, mat='bronze', top='bronze', cornice=False, plinth=False, corner=False, seed=seed + 10)
        crates = [(i0 + 0.3, j0 + d + 0.14), (i0 + 0.52, j0 + d + 0.16), (i0 + w - 0.3, j0 + d + 0.14)]
    else:
        bx, by = i0 + w, j0 + d / 2 - 0.04
        box(sc, bx - 0.05, by - 0.01, 0.3, 0.1, 2, z0=2 * sh + 11, mat='wood', top='wood', cornice=False, plinth=False, corner=False,
            seed=seed + 8, lit=0.62, shade=0.3)
        box(sc, bx + 0.17, by + 0.01, 0.06, 0.06, 20, z0=2 * sh - 9, mat='dark', top='dark', cornice=False, plinth=False, corner=False, seed=seed + 9)
        box(sc, bx + 0.16, by, 0.08, 0.08, 3, z0=2 * sh - 12, mat='bronze', top='bronze', cornice=False, plinth=False, corner=False, seed=seed + 10)
        crates = [(i0 + w + 0.14, j0 + 0.3), (i0 + w + 0.16, j0 + 0.52), (i0 + w + 0.14, j0 + d - 0.3)]
    # the loading dock: a stone platform 5 px high over the whole bay, flush with the footprint's edges,
    # plank-topped, the goods waiting on it
    dk = 5
    dd = Deco().add(0, 'line', v=dk - 1, light=1, shadow=0)
    if face == 1:
        box(sc, i0, j0 + d, w, oj + 2 - e - (j0 + d), dk, mat='stone', top='wood', deco=dd, seed=seed + 14, courses=3,
            lit=0.74, shade=0.38, corner=False)
        crates += [(i0 + 0.82, j0 + d + 0.15), (i0 + w - 0.56, j0 + d + 0.15), (i0 + 1.1, j0 + d + 0.13)]
    else:
        box(sc, i0 + w, j0, oi + 2 - e - (i0 + w), d, dk, mat='stone', top='wood', deco=dd, seed=seed + 14, courses=3,
            lit=0.74, shade=0.38, corner=False)
        crates += [(i0 + w + 0.15, j0 + 0.82), (i0 + w + 0.15, j0 + d - 0.56), (i0 + w + 0.13, j0 + 1.1)]
    sc.zoff = dk
    for q, (ci, cj) in enumerate(crates):
        goods(sc, ci, cj, ('crate', 'sack', 'jar', 'sack', 'crate', 'basket')[q], seed + 11 + q)
    sc.zoff = 0


def ring_wall(sc, i0, j0, w, d, H, t, *, mat='stone', top='stone', deco=None, seed=850, heights=None, **kw):
    """Four walls round a rectangle (t thick): the -j, -i, +j and +i sides, each its own height if given."""
    hj0, hi0, hj1, hi1 = heights or (H, H, H, H)
    box(sc, i0, j0, w, t, hj0, mat=mat, top=top, deco=deco, seed=seed, **kw)
    box(sc, i0, j0 + t, t, d - 2 * t, hi0, mat=mat, top=top, deco=deco, seed=seed + 1, **kw)
    box(sc, i0, j0 + d - t, w, t, hj1, mat=mat, top=top, deco=deco, seed=seed + 2, **kw)
    box(sc, i0 + w - t, j0 + t, t, d - 2 * t, hi1, mat=mat, top=top, deco=deco, seed=seed + 3, **kw)


def low_shed(sc, oi, oj, seed=801):
    """1 x 1, low: a yard fenced with boards on its four edges, a wooden shed under a lean-to roof at its
    back, a barrel and a stack of firewood."""
    boards = Deco().add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 3) == 0, add=-1).add(0, 'line', v=6, light=1, shadow=0)
    ring_wall(sc, oi + 0.04, oj + 0.04, 0.92, 0.92, 7, 0.07, mat='wood', top='wood', deco=boards, seed=seed + 9,
              cornice=False, corner=False, lit=0.62, shade=0.32)
    d = Deco().add(1, 'door', uc=6, v0=0, w=5, h=10, fill='wood').add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 3) == 0, add=-1)
    box(sc, oi + 0.11, oj + 0.11, 0.56, 0.5, 13, mat='wood', top='wood', deco=d, seed=seed, cornice=False, lit=0.62, shade=0.32)
    shed_roof(sc, oi + 0.09, oj + 0.09, 0.6, 0.58, 13, 6, toward='+j', mat='terracotta', seed=seed + 1)
    cylinder(sc, oi + 0.8, oj + 0.3, 0.09, 0, 8, mat='wood', top_mat='wood', bands=((1, 2, 'dark'), (5, 6, 'dark')), seed=seed + 2)
    for k in range(3):
        for q in range(3 - k):
            cylinder(sc, oi + 0.66 + k * 0.065, oj + 0.5 + q * 0.13 + k * 0.065, 0.055, k * 2.6, 2.6, mat='wood', top_mat='ochre',
                     seed=seed + 3 + q)


def low_corner(sc, oi, oj, seed=811):
    """1 x 1, low: the corner of a garden wall (along the two front edges), a small tree inside."""
    t = 0.12
    cap = Deco().add(0, 'line', v=10, light=1, shadow=1)
    box(sc, oi + 0.04, oj + 1 - 0.04 - t, 0.92, t, 11, mat='plaster', top='terracotta', deco=cap, seed=seed, lit=0.74, shade=0.38)
    box(sc, oi + 1 - 0.04 - t, oj + 0.04, t, 0.92 - t, 11, mat='plaster', top='terracotta', deco=cap, seed=seed + 1, lit=0.74, shade=0.38)
    # the back edges: a kerb of stone under a low hedge
    kb = Deco().add(0, 'line', v=4, light=1, shadow=0)
    box(sc, oi + 0.04, oj + 0.04, 0.92 - t, 0.1, 5, mat='stone', top='stone', deco=kb, seed=seed + 5, corner=False)
    box(sc, oi + 0.04, oj + 0.14, 0.1, 0.82 - t, 5, mat='stone', top='stone', deco=kb, seed=seed + 6, corner=False)
    tree(sc, oi + 0.42, oj + 0.42, 0.3, 9, rz=6.5, seed=seed + 2)
    leafy(sc, oi + 0.7, oj + 0.2, 0.14, 2, 4, seed=seed + 3, bot=0.0)


def low_well(sc, oi, oj, seed=821):
    """1 x 1, low: a paved yard with a well: the stone curb, two posts, the beam, a bucket."""
    box(sc, oi + 0.06, oj + 0.06, 0.88, 0.88, 1, mat='stone', top='marble', cornice=False, plinth=False, corner=False, seed=seed,
        top_light=0.66, deco=Deco())
    ring_wall(sc, oi + 0.04, oj + 0.04, 0.92, 0.92, 8, 0.1, mat='stone', top='stone', seed=seed + 1, courses=3,
              heights=(8, 8, 6, 6), deco=Deco().add(0, 'line', v=5, light=1, shadow=0))
    cylinder(sc, oi + 0.55, oj + 0.55, 0.22, 0, 8, mat='stone', top_mat='void', bands=((7, 8, 'light'),), seed=seed + 3, lo=0.25, hi=0.9)
    cylinder(sc, oi + 0.55, oj + 0.55, 0.15, 7, 1, mat='void', top_mat='void', seed=seed + 4, lo=0.0, hi=0.1)
    for (pi, pj) in [(0.3, 0.55), (0.8, 0.55)]:
        box(sc, oi + pi - 0.03, oj + pj - 0.03, 0.06, 0.06, 15, mat='wood', top='wood', cornice=False, plinth=False, corner=False, seed=seed + 5)
    box(sc, oi + 0.27, oj + 0.53, 0.56, 0.04, 2, z0=15, mat='wood', top='wood', cornice=False, plinth=False, corner=False, seed=seed + 6)
    cylinder(sc, oi + 0.55, oj + 0.55, 0.06, 11, 3, mat='wood', top_mat='wood', seed=seed + 7)
    cylinder(sc, oi + 0.27, oj + 0.25, 0.07, 0, 9, mat='wood', top_mat='blue', bands=((1, 2, 'dark'), (6, 7, 'dark')), seed=seed + 8)


def low_wall(sc, oi, oj, along='i', seed=831):
    """2 x 1 (1 x 2), low: a garden wall along the front edge, greenery and a small tree behind it."""
    R = Rand(seed)
    t = 0.12
    cap = Deco().add(0, 'line', v=9, light=1, shadow=1)
    kb = Deco().add(0, 'line', v=4, light=1, shadow=0)
    if along == 'i':
        box(sc, oi + 0.04, oj + 1 - 0.04 - t, 1.92, t, 10, mat='stone', top='terracotta', deco=cap, seed=seed, courses=3)
        box(sc, oi + 0.04, oj + 0.04, 1.92, 0.1, 5, mat='stone', top='stone', deco=kb, seed=seed + 11, corner=False)
        for ei in (oi + 0.04, oi + 1.86):
            box(sc, ei, oj + 0.14, 0.1, 1 - 0.04 - t - 0.14, 5, mat='stone', top='stone', deco=kb, seed=seed + 12, corner=False)
        spots = [(oi + 0.3, oj + 0.5), (oi + 0.75, oj + 0.62), (oi + 1.2, oj + 0.48), (oi + 1.65, oj + 0.6)]
        tree_at = (oi + 1.3, oj + 0.35)
    else:
        box(sc, oi + 1 - 0.04 - t, oj + 0.04, t, 1.92, 10, mat='stone', top='terracotta', deco=cap, seed=seed, courses=3)
        box(sc, oi + 0.04, oj + 0.04, 0.1, 1.92, 5, mat='stone', top='stone', deco=kb, seed=seed + 11, corner=False)
        for ej in (oj + 0.04, oj + 1.86):
            box(sc, oi + 0.14, ej, 1 - 0.04 - t - 0.14, 0.1, 5, mat='stone', top='stone', deco=kb, seed=seed + 12, corner=False)
        spots = [(oi + 0.5, oj + 0.3), (oi + 0.62, oj + 0.75), (oi + 0.48, oj + 1.2), (oi + 0.6, oj + 1.65)]
        tree_at = (oi + 0.35, oj + 1.3)
    for q, (pi, pj) in enumerate(spots):
        leafy(sc, pi, pj, 0.2 + 0.04 * R.next(), 4, 9 + 3 * R.next(), seed=seed + 1 + q, bot=0.0)
    tree(sc, tree_at[0], tree_at[1], 0.28, 9, rz=6.0, seed=seed + 9)


def walled_garden(sc, oi, oj, seed=841):
    """2 x 2: a walled garden: low walls on every side, a gate on +j, a cypress, a stone bench,
    beds of flowers."""
    t = 0.1
    cap = Deco().add(0, 'line', v=13, light=1, shadow=1)
    gate = Deco().add(1, 'archdoor', uc=1.4 * 8, v0=0, w=6, h=10, fill='wood').add(0, 'line', v=13, light=1, shadow=1)
    box(sc, oi + 0.04, oj + 0.04, 1.92, t, 14, mat='plaster', top='terracotta', deco=cap, seed=seed, lit=0.74, shade=0.38)
    box(sc, oi + 0.04, oj + 0.04 + t, t, 1.92 - t, 14, mat='plaster', top='terracotta', deco=cap, seed=seed + 1, lit=0.74, shade=0.38)
    box(sc, oi + 0.04, oj + 1.96 - t, 1.92, t, 14, mat='plaster', top='terracotta', deco=gate, seed=seed + 2, lit=0.74, shade=0.38)
    box(sc, oi + 1.96 - t, oj + 0.04 + t, t, 1.92 - 2 * t, 14, mat='plaster', top='terracotta', deco=cap, seed=seed + 3, lit=0.74, shade=0.38)
    # the path, the beds, the bench, the cypress
    box(sc, oi + 0.75, oj + 0.2, 0.5, 1.66, 0.6, mat='stone', top='marble', cornice=False, plinth=False, corner=False, seed=seed + 4, top_light=0.7)
    for q, (pi, pj) in enumerate([(0.42, 0.45), (0.42, 1.2), (1.58, 1.4), (1.6, 0.9)]):
        leafy(sc, oi + pi, oj + pj, 0.2, 2, 6, seed=seed + 5 + q, bot=0.0)
        if q % 2 == 0:
            leafy(sc, oi + pi + 0.08, oj + pj + 0.08, 0.07, 6.5, 2, mat='red', seed=seed + 15 + q, bot=4.5)
    box(sc, oi + 1.35, oj + 0.25, 0.45, 0.14, 3, mat='marble', top='marble', cornice=False, plinth=False, corner=False, seed=seed + 9, lit=0.8, shade=0.45)
    box(sc, oi + 1.35, oj + 0.2, 0.45, 0.06, 6, mat='marble', top='marble', cornice=False, plinth=False, corner=False, seed=seed + 10, lit=0.8, shade=0.45)
    cypress(sc, oi + 0.5, oj + 0.62, 0.24, 0, 58, seed=seed + 11)


# ================================================================================================
# The variety round: nineteen more houses and yards, each its own design (not a spec of house()), so
# that a street of them never repeats: their own shapes, materials and details.
# ================================================================================================
def post(sc, i, j, h, z0=0.0, t=0.05, mat='wood', seed=901, lit=0.6, shade=0.3):
    """A square post t tiles thick centred on (i, j), from z0 up h px."""
    box(sc, i - t / 2, j - t / 2, t, t, h, z0=z0, mat=mat, top=mat, cornice=False, plinth=False, corner=False, seed=seed,
        lit=lit, shade=shade)


def slab(sc, i0, j0, w, d, h, z0=0.0, mat='wood', top=None, seed=903, lit=0.62, shade=0.32, deco=None, **kw):
    """A plain block without cornice or plinth lines: beams, benches, tables, ledges, steps."""
    return box(sc, i0, j0, w, d, h, z0=z0, mat=mat, top=top or mat, cornice=False, plinth=False, corner=False, seed=seed,
               lit=lit, shade=shade, deco=deco, **kw)


def decorate(prim, i0, j0, w, d, z0, deco, wall_mat='plaster', lit=0.7):
    """Openings and details on the walls a primitive paints (a gable end): its faces' u from the given
    rectangle, v from z0."""
    rp = prim['paint']

    def paint(cv, sel):
        rp(cv, sel)
        ctx = cv.ctx
        f = ctx['face']
        u, v = face_uv(ctx, i0, j0, w, d)
        deco.apply(cv, sel & (f > 0), u, v - z0, f, wall_mat, lit)
    prim['paint'] = paint
    return prim


def wattle_fn(u, v):
    """Woven withies on stakes: rows 2 px high, over and under every 3 px, a dark stake every 6 px."""
    ui = np.floor(u + 64).astype(np.int64)
    vi = np.floor(v + 64).astype(np.int64)
    row = vi // 2
    return ((ui + 3 * (row % 2)) // 3) % 2 == 0


def fence(sc, oi, oj, a, b, h, kind='boards', sides=('-j', '-i', '+j', '+i'), t=0.07, inset=0.04, seed=931, gate=None,
          mat=None, cap=None):
    """A fence or a low wall along the footprint's edges (inset tiles in, t thick): 'boards' (planks),
    'wattle' (woven withies on stakes), 'stone' (a rough dry-stone wall), 'plaster' (a whitewashed wall,
    its tile cap). gate: (face 1 or 2, u px) a gate in the +j or +i side."""
    if kind == 'boards':
        d = Deco().add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 3) == 0, add=-1).add(0, 'line', v=h - 1, light=1, shadow=0)
        m, top, lit, shade, kw = mat or 'wood', mat or 'wood', 0.62, 0.32, dict(cornice=False)
    elif kind == 'wattle':
        d = Deco().add(0, 'paint', fn=wattle_fn, add=1).add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 6) == 0, add=-2)
        d.add(0, 'paint', fn=lambda u, v: np.mod(np.floor(v + 64), 2) == 0, add=-1)
        m, top, lit, shade, kw = 'wood', 'wood', 0.66, 0.34, dict(cornice=False, plinth=False)
    elif kind == 'stone':
        d = Deco().add(0, 'line', v=h - 1, light=1, shadow=0)
        m, top, lit, shade, kw = mat or 'stone', cap or 'stone', 0.74, 0.38, dict(courses=3)
    else:
        d = Deco().add(0, 'line', v=h - 1, light=1, shadow=1)
        m, top, lit, shade, kw = mat or 'plaster', cap or 'terracotta', 0.74, 0.38, {}
    if gate:
        gf, gu = gate
        d.add(gf, 'archdoor', uc=gu, v0=0, w=6, h=min(h - 2, 10), fill='wood', rim_mat='stone' if kind != 'stone' else 'marble')
    rects = {'-j': (oi + inset, oj + inset, a - 2 * inset, t), '+j': (oi + inset, oj + b - inset - t, a - 2 * inset, t),
             '-i': (oi + inset, oj + inset, t, b - 2 * inset), '+i': (oi + a - inset - t, oj + inset, t, b - 2 * inset)}
    for q, s_ in enumerate(sides):
        i0, j0, w, dd = rects[s_]
        box(sc, i0, j0, w, dd, h, mat=m, top=top, deco=d, seed=seed + q, corner=False, lit=lit, shade=shade, **kw)


def canopy(sc, i0, j0, w, d, z0, h, mat='foliage', seed=941, gaps=0.2, cell=8):
    """A canopy of vine leaves on a pergola: a patchy layer of leaves from z0 up about h px, gaps where
    the light comes through."""
    m = rect_mask(sc, i0, j0, w, d)
    hx = np.floor(sc.GX * cell + 512).astype(np.int64)
    hy = np.floor(sc.GY * cell + 512).astype(np.int64)
    n = hash2(hx, hy, seed)
    m &= n > gaps
    top = np.where(m, z0 + h * (0.45 + 0.55 * hash2(hx, hy, seed + 1)), -1.0)
    ci, cj = i0 + w / 2, j0 + d / 2
    return sc.add(top, leaf_painter(ci, cj, z0 + h / 2, max(w, d) / 2, h, mat, seed + 2, lo=0.2, hi=0.95), bot=z0)


def wheel(sc, ci, cj, r, zc, half=0.03, axis='j', spokes=6, seed=951):
    """A cart wheel that reads at 1x: a vertical disc of radius r tiles (its axle along `axis`: along j its face
    is the lit +j face), a rim 1 px wide catching the light all round (brightest on its upper left), `spokes`
    spokes 1 px wide on the screen, a mid wood darker than the rim, the shadow behind the wheel between them
    (the darkest), a lit hub."""
    if axis == 'j':                          # the disc in the i-z plane
        dd = sc.GX - ci
        m = np.abs(sc.GY - cj) < half
    else:
        dd = sc.GY - cj
        m = np.abs(sc.GX - ci) < half
    hh = ZT * np.sqrt(np.clip(r * r - dd * dd, 0, None))
    inside = m & (np.abs(dd) < r)
    top = np.where(inside, zc + hh, -1.0)
    RZ = r * ZT                              # the radius in px of height
    zo = sc.zoff
    if axis == 'j':                          # the hub on the screen (on the face seen) and a spoke's direction there
        hx, hy = (ci - cj - half) * 16, (ci + cj + half) * 8 - (zc + zo)
        sdir = lambda c, s_: (c * 16 / ZT, c * 8 / ZT - s_)
    else:
        hx, hy = (ci + half - cj) * 16, (ci + half + cj) * 8 - (zc + zo)
        sdir = lambda c, s_: (-c * 16 / ZT, c * 8 / ZT - s_)

    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        a_ = (ctx['gx'] - ci) if axis == 'j' else (ctx['gy'] - cj)
        q = ctx['z'] - zc
        rho = np.hypot(a_ * ZT, q) / RZ
        ox, oy = ctx['sx'] - hx, ctx['sy'] - hy
        # the rim: the wheel's pixels with a screen neighbour off the wheel, or one down or up to the left (a closed
        # 1 px ring on the screen, even where the silhouette steps out by a pixel)
        seen = sel & (f == (1 if axis == 'j' else 2))
        pad = np.pad(seen, 1)
        edge = seen & ~(pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1] & pad[2:, :-2] & pad[:-2, :-2])
        spoke = np.zeros(ox.shape, bool)
        for k in range(max(1, spokes // 2)):
            th = math.pi / 2 + math.pi * k / max(1, spokes // 2)
            vx, vy = sdir(math.cos(th), math.sin(th))
            spoke |= np.abs(ox * vy - oy * vx) / math.hypot(vx, vy) < 0.5
        tread = sel & ~seen                  # the felloe's thickness: a mid wood behind the rim
        rim = (edge | (rho > 1 - 1.2 / RZ)) & ~tread
        hub = (rho < 0.17) & ~tread
        upper_left = q - a_ * ZT > 0
        light = np.where(tread, 0.55, np.where(spoke, 0.8, 0.0))
        # the rim and the hub in the pale ash of a worn felloe (the wood's ramp tops out at a mid tone in CURRENT,
        # no lighter than the cart and the platform around it)
        mm = np.where(rim | hub, MID['goods'], MID['wood'])
        light = np.where(rim | hub, np.where(upper_left | hub, 1.0, 0.84), light)
        cv.mat[sel] = mm[sel]
        cv.light[sel] = light[sel]
        cv.steps[sel] = 0
    sc.add(top, paint, bot=np.where(inside, np.maximum(zc - hh, 0.0), 0.0))


def bird_sprite(bank):
    """A pigeon, 3 x 2 px: pale grey back, a darker head."""
    return pixels_sprite([' 1 ', '232'], {'1': ('plaster', 2), '2': ('plaster', 5), '3': ('plaster', 7)}, bank)


def birds(sc, spots):
    for (gx, gy, z) in spots:
        sc.overlay(bird_sprite, gx, gy, z, (1, 1))


def oculi(prim, ci, cj, z0, r, squash, n=6, rings=(0.45,), size=0.12):
    """Small round skylights (glass) set in a dome's shell: n a ring, at the given elevations (0 foot, 1 crown)."""
    rp = prim['paint']

    def paint(cv, sel):
        rp(cv, sel)
        ctx = cv.ctx
        dx, dy = ctx['gx'] - ci, ctx['gy'] - cj
        elev = np.clip((ctx['z'] - z0) / max(ZT * squash * r, 1e-6), 0, 1)
        ang = np.arctan2(dy, dx)
        hole = np.zeros(dx.shape, bool)
        for k, e_ in enumerate(rings):
            ph = (ang / (2 * np.pi) * n + 0.5 * k) % 1.0
            hole |= (np.abs(elev - e_) < size * 1.1) & (np.abs(ph - 0.5) < size * n / 6)
        hole &= sel
        cv.mat[hole] = MID['glass']
        cv.light[hole] = 0.5
        cv.steps[hole] = 0
    prim['paint'] = paint
    return prim


# ---- the low pieces (at most LOW_TOP px), each fenced on every edge ------------------------------
def cart_shed(sc, oi, oj, seed=1001):
    """1 x 1, low: an open cart shed, no walls: a stone platform flush with the footprint (its kerb along every
    edge), a lean-to of tiles on four posts over its back, the floor in its shade; under the eaves, drawn half
    out toward the street (+j), a two-wheeled cart heaped with hay, its big wheel on the lit side (a lit rim,
    four spokes, a hub), its tailboard toward -i and its shafts resting on the platform toward +i."""
    P, JE = 4.5, 0.62                    # the platform's height, the roof's eave (j)
    ZE, ZB = 12.0, 16.3                  # the roof at its eave and at its back (on the platform)
    plat = socle(sc, oi, oj, 1, 1, P, mat='stone', seed=seed, lit=0.74, shade=0.38)
    rp = plat['paint']

    def plat_paint(cv, sel):
        rp(cv, sel)
        ctx = cv.ctx
        shade = sel & (ctx['face'] == 0) & (ctx['gy'] < oj + JE + 0.03)
        cv.steps[shade] -= 2
        # the front wheel's foot on the platform: its shadow where the rim stands (it stands on the floor)
        foot = sel & (ctx['face'] == 0) & (np.abs(ctx['gx'] - (oi + 0.46)) < 0.13) & (ctx['gy'] > oj + 0.84) & (ctx['gy'] < oj + 0.92)
        cv.steps[foot] -= 2
    plat['paint'] = plat_paint
    sc.zoff = P
    # the lean-to: a thin roof of tiles falling toward +j on four posts
    a0, a1, b0, b1 = oi + 0.04, oi + 0.96, oj + 0.04, oj + JE
    inside = (sc.GX >= a0) & (sc.GX < a1) & (sc.GY >= b0) & (sc.GY < b1)
    rtop = np.where(inside, ZE + (ZB - ZE) * np.clip((b1 - sc.GY) / (b1 - b0), 0, 1), -1.0)
    sc.add(rtop, roof_painter('terracotta', ZE, 'rows', seed + 2), bot=np.where(inside, rtop - 1.5, 0.0))
    for (pi, pj) in ((0.09, 0.09), (0.91, 0.09), (0.09, JE - 0.05), (0.91, JE - 0.05)):
        zr = ZE + (ZB - ZE) * (b1 - (oj + pj)) / (b1 - b0) - 1.5
        post(sc, oi + pi, oj + pj, zr, t=0.06, seed=seed + 3)
    # under the roof at the back: a yoke hung on the beam
    slab(sc, oi + 0.3, oj + 0.1, 0.4, 0.04, 1.5, z0=9, seed=seed + 4, lit=0.7, shade=0.36)
    # the cart: its axle along j, the bed of planks between the wheels, side and end boards, the hay, the shafts
    ci, cjb, cjf, r = 0.46, 0.5, 0.84, 0.32       # the front wheel back from the kerb: it stands on the platform's floor
    zc = r * ZT
    slab(sc, oi + ci - 0.03, oj + cjb, 0.06, cjf - cjb, 1.2, z0=zc - 0.6, seed=seed + 6, lit=0.5, shade=0.3)
    i0, i1, j0, j1 = 0.14, 0.8, cjb + 0.03, cjf - 0.03
    pl = Deco().add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 3) == 0, add=-1)
    slab(sc, oi + i0, oj + j0, i1 - i0, j1 - j0, 1.5, z0=zc + 0.6, seed=seed + 7, deco=pl, lit=0.66, shade=0.34)
    zb = zc + 2.1
    for (bi, bj, bw, bd) in ((i0, j0, i1 - i0, 0.03), (i0, j1 - 0.03, i1 - i0, 0.03), (i0, j0, 0.03, j1 - j0),
                             (i1 - 0.03, j0, 0.03, j1 - j0)):
        slab(sc, oi + bi, oj + bj, bw, bd, 2.2, z0=zb, seed=seed + 8, deco=pl, lit=0.72, shade=0.36)
    hci, hcj, hri, hrj, hz = 0.45, 0.67, 0.31, 0.15, 7.4
    d2 = ((sc.GX - (oi + hci)) / hri) ** 2 + ((sc.GY - (oj + hcj)) / hrj) ** 2
    hay = d2 < 1
    htop = np.where(hay, zb + hz * np.sqrt(np.clip(1 - d2, 0, None)) ** 0.8, -1.0)

    def hay_paint(cv, sel):
        ctx = cv.ctx
        L = lambert(ctx)
        x = np.floor(ctx['sx']).astype(np.int64) + 4096
        y = np.floor(ctx['sy']).astype(np.int64) + 4096
        straw = hash2((x + y) // 2, y, seed + 9)             # short strands slanting down to the right
        steps = np.where(straw < 0.22, -1.0, np.where(straw > 0.8, 1.0, 0.0))
        steps = steps - (hash2(x, y, seed + 10) < 0.06) * 1.0
        cv.mat[sel] = MID['goods']
        cv.light[sel] = np.clip(0.35 + 0.6 * L, 0, 1)[sel]
        cv.steps[sel] = steps[sel]
    sc.add(htop, hay_paint, bot=np.where(hay, zb, 0.0))
    for pj in (0.58, 0.76):
        slab(sc, oi + i1, oj + pj, 0.08, 0.03, 1.2, z0=zc - 0.2, seed=seed + 11, lit=0.7, shade=0.36)
        slab(sc, oi + i1 + 0.08, oj + pj, 0.07, 0.03, 1.2, z0=zc - 2.4, seed=seed + 11, lit=0.7, shade=0.36)
        slab(sc, oi + i1 + 0.15, oj + pj, 0.05, 0.03, 1.2, z0=0, seed=seed + 11, lit=0.7, shade=0.36)
    for cj_ in (cjb, cjf):
        wheel(sc, oi + ci, oj + cj_, r, zc, half=0.025, axis='j', spokes=6, seed=seed + 12)
    sc.zoff = 0


def woodpile_corner(sc, oi, oj, seed=1011):
    """1 x 1, low: a corner of a yard: a high board fence on the back edges, a wattle fence on the front
    ones, the winter's wood stacked against the back (the cut ends of the logs, light rings, on its faces),
    a chopping block with its axe, split logs on the ground."""
    fence(sc, oi, oj, 1, 1, 15, 'boards', sides=('-j', '-i'), seed=seed)
    fence(sc, oi, oj, 1, 1, 6, 'wattle', sides=('+j', '+i'), seed=seed + 1)

    def logs(i0, j0, w, d):
        def paint(cv, sel):
            ctx = cv.ctx
            f = ctx['face']
            u, v = face_uv(ctx, i0, j0, w, d)
            row = np.floor(v / 4)
            off = 2 * (row % 2)
            cx = (np.floor((u + off) / 4) + 0.5) * 4 - off
            cy = (row + 0.5) * 4
            d2 = (u - cx) ** 2 + (v - cy) ** 2
            end = f > 0
            mm = np.where(end & (d2 < 2.2), MID['ochre'], MID['wood'])
            light = np.where(end, np.where(d2 < 2.2, np.where(f == 1, 0.8, 0.5), np.where(d2 < 4.2, np.where(f == 1, 0.5, 0.3), 0.0)),
                             0.55)
            steps = np.where(end & (d2 < 0.6), -1.0, 0.0)
            bark = (f == 0) & (np.mod(np.floor((ctx['gy'] - j0) * 16 + 64), 4) == 0)
            steps = steps - bark * 1.0 + grain(ctx, 0.04, seed + 3, pits=0.0)
            cv.mat[sel] = mm[sel]
            cv.light[sel] = light[sel]
            cv.steps[sel] = steps[sel]
        return paint
    box(sc, oi + 0.12, oj + 0.12, 0.8, 0.28, 12, paint=logs(oi + 0.12, oj + 0.12, 0.8, 0.28))
    box(sc, oi + 0.12, oj + 0.4, 0.28, 0.26, 8, paint=logs(oi + 0.12, oj + 0.4, 0.28, 0.26))
    # the chopping block, the axe in it, split logs
    cylinder(sc, oi + 0.64, oj + 0.66, 0.12, 0, 5, mat='wood', top_mat='ochre', seed=seed + 5, lo=0.25, hi=0.8)
    slab(sc, oi + 0.58, oj + 0.645, 0.1, 0.03, 2.5, z0=5, mat='lead', seed=seed + 6, lit=0.85, shade=0.45)
    for k in range(4):
        slab(sc, oi + 0.67 + 0.04 * k, oj + 0.65, 0.04, 0.02, 1.2, z0=6 + 1.5 * k, mat='ochre', seed=seed + 7, lit=0.8, shade=0.45)
    for (pi, pj) in ((0.44, 0.8), (0.8, 0.44)):
        slab(sc, oi + pi, oj + pj, 0.14, 0.06, 1.8, mat='ochre', seed=seed + 8, lit=0.82, shade=0.45)


def dovecote_yard(sc, oi, oj, seed=1021):
    """1 x 1, low: a grassy yard in a dry-stone wall, a dovecote on a post: a little whitewashed house with
    rows of holes over their ledges, a tiled pyramid roof; pigeons on the ground and the roof, a trough."""
    fence(sc, oi, oj, 1, 1, 5, 'stone', seed=seed)
    post(sc, oi + 0.5, oj + 0.5, 12, t=0.08, seed=seed + 1)
    for (pi, pj, w, d) in ((0.34, 0.46, 0.32, 0.08), (0.46, 0.34, 0.08, 0.32)):
        slab(sc, oi + pi, oj + pj, w, d, 1.5, z0=10.5, seed=seed + 2)
    holes = Deco()
    for f in (1, 2):
        holes.add(f, 'paint', fn=lambda u, v: (np.mod(np.floor(u + 64), 2) == 1) & (np.mod(np.floor(v + 64), 3) == 2)
                  & (u > 0.9) & (u < 6.6) & (v > 0.5) & (v < 7), mat='void', light=0.1, steps=0)
        holes.add(f, 'paint', fn=lambda u, v: (np.mod(np.floor(v + 64), 3) == 1) & (v > 0.5) & (v < 7), add=1)
    box(sc, oi + 0.27, oj + 0.27, 0.46, 0.46, 8.5, z0=12, mat='plaster', top='plaster', deco=holes, seed=seed + 3, cornice=False,
        plinth=False, lit=0.82, shade=0.42)
    hip_roof(sc, oi + 0.24, oj + 0.24, 0.52, 0.52, 20.5, 3.5, mat='terracotta', overhang=0.0, seed=seed + 4)
    slab(sc, oi + 0.6, oj + 0.76, 0.26, 0.07, 2, mat='wood', seed=seed + 5)
    birds(sc, [(oi + 0.26, oj + 0.8, 1), (oi + 0.78, oj + 0.6, 1), (oi + 0.22, oj + 0.5, 1)])


def oven_yard(sc, oi, oj, seed=1031):
    """1 x 1, low: the bread oven of a yard: a domed clay oven on a stone base, its dark mouth to +j, a short
    chimney, loaves cooling on a board, a heap of brushwood; a whitewashed wall round."""
    fence(sc, oi, oj, 1, 1, 6, 'plaster', seed=seed)
    box(sc, oi + 0.12, oj + 0.12, 0.62, 0.62, 5, mat='stone', top='stone', courses=3, seed=seed + 1, lit=0.74, shade=0.38)
    dome(sc, oi + 0.43, oj + 0.43, 0.3, 5, mat='ochre', squash=1.45, lo=0.12, hi=0.95, grain_amt=0.06)
    mouth = Deco().add(1, 'archdoor', uc=3.4, v0=0, w=3.6, h=5, rim_mat='brick').add(0, 'line', v=6, light=1, shadow=0)
    box(sc, oi + 0.32, oj + 0.62, 0.22, 0.12, 7, z0=5, mat='ochre', top='ochre', deco=mouth, seed=seed + 2, cornice=False,
        plinth=False, lit=0.74, shade=0.4)
    box(sc, oi + 0.48, oj + 0.24, 0.12, 0.12, 9, z0=10, mat='brick', top='dark', seed=seed + 3, cornice=True, plinth=False)
    # the board of loaves on +i, the brushwood
    slab(sc, oi + 0.76, oj + 0.16, 0.16, 0.6, 1.5, z0=4.5, seed=seed + 4)
    for (pi, pj) in ((0.77, 0.17), (0.88, 0.17), (0.77, 0.72), (0.88, 0.72)):
        post(sc, oi + pi + 0.015, oj + pj + 0.015, 4.5, t=0.03, seed=seed + 5)
    for pj in (0.25, 0.39, 0.53, 0.67):
        dome(sc, oi + 0.84, oj + pj, 0.065, 6, mat='goods', squash=1.0, lo=0.35, hi=1.0, grain_amt=0.0)
    for q in range(5):
        cylinder(sc, oi + 0.18 + 0.05 * q, oj + 0.84 - 0.02 * (q % 2), 0.035, 0, 2 + q % 3, mat='wood', top_mat='ochre',
                 seed=seed + 7 + q)


def vegetable_plot(sc, oi, oj, seed=1041):
    """2 x 1, low: a vegetable plot in a wattle fence: dark furrowed earth, a row of cabbages, a row of leeks,
    a row of lettuces, beans climbing their canes, a scarecrow in a red coat and a straw hat."""
    fence(sc, oi, oj, 2, 1, 6, 'wattle', seed=seed)

    def earth(cv, sel):
        ctx = cv.ctx
        furrow = np.mod(np.floor(ctx['gy'] * 16 + 64), 3) == 0
        cv.mat[sel] = MID['wood']
        cv.light[sel] = np.where(ctx['face'][sel] == 0, 0.3, 0.22)
        cv.steps[sel] = (grain(ctx, 0.08, seed + 1, pits=0.0) - furrow * 1.0)[sel]
    box(sc, oi + 0.11, oj + 0.11, 1.78, 0.78, 1.2, paint=earth)
    for t_ in np.arange(0.24, 1.4, 0.19):                       # cabbages: round, pale green
        leafy(sc, oi + t_, oj + 0.3, 0.075, 3.2, 3.2, mat='green', seed=seed + 10 + int(t_ * 20), bot=1.2)
    for t_ in np.arange(0.2, 1.42, 0.09):                       # leeks: thin and tall
        leafy(sc, oi + t_, oj + 0.52, 0.03, 4.2, 4.0, mat='foliage', seed=seed + 40 + int(t_ * 30), bot=1.2)
    for t_ in np.arange(0.26, 1.4, 0.16):                       # lettuces: low, dark
        leafy(sc, oi + t_, oj + 0.74, 0.065, 2.4, 2.2, mat='cypress', seed=seed + 80 + int(t_ * 20), bot=1.2)
    for (pi, pj) in ((1.62, 0.3), (1.62, 0.7), (1.82, 0.5)):
        post(sc, oi + pi, oj + pj, 18, t=0.025, seed=seed + 30)
        leafy(sc, oi + pi, oj + pj, 0.08, 9, 8, mat='green', seed=seed + 31 + int(pi * 10 + pj * 10), bot=2)
    post(sc, oi + 1.45, oj + 0.52, 15, t=0.04, seed=seed + 40)
    slab(sc, oi + 1.33, oj + 0.51, 0.24, 0.03, 1.2, z0=12.5, seed=seed + 41)
    slab(sc, oi + 1.39, oj + 0.48, 0.12, 0.08, 6, z0=7.5, mat='red', seed=seed + 42, lit=0.7, shade=0.4)
    dome(sc, oi + 1.45, oj + 0.52, 0.055, 14.5, mat='cloth', squash=0.8, lo=0.3, hi=1.0)
    cone(sc, oi + 1.45, oj + 0.52, 0.13, 16, 3, mat='goods', seed=seed + 43)


def vine_pergola(sc, oi, oj, seed=1051):
    """1 x 2, low: a paved yard under a vine pergola: a stone kerb round it, posts and beams, the vine's
    leaves overhead with bunches of grapes hanging, a table and two benches in the shade."""
    fence(sc, oi, oj, 1, 2, 5, 'stone', seed=seed)
    box(sc, oi + 0.11, oj + 0.11, 0.78, 1.78, 1, mat='stone', top='marble', cornice=False, plinth=False, corner=False,
        seed=seed + 1, top_light=0.62, top_grain=0.05)
    pts = [(0.13, 0.13), (0.87, 0.13), (0.13, 1.0), (0.87, 1.0), (0.13, 1.87), (0.87, 1.87)]
    for q, (pi, pj) in enumerate(pts):
        post(sc, oi + pi, oj + pj, 17, t=0.06, seed=seed + 2)
    for pi in (0.13, 0.87):
        slab(sc, oi + pi - 0.03, oj + 0.1, 0.06, 1.8, 1.5, z0=17, seed=seed + 3)
    for pj in np.arange(0.2, 1.85, 0.28):
        slab(sc, oi + 0.1, oj + pj, 0.8, 0.04, 1, z0=18.5, seed=seed + 4)
    canopy(sc, oi + 0.06, oj + 0.06, 0.88, 1.88, 19, 4.5, seed=seed + 5, gaps=0.24)
    for (pi, pj) in ((0.3, 0.45), (0.7, 0.8), (0.35, 1.3), (0.72, 1.62), (0.5, 1.05)):
        leafy(sc, oi + pi, oj + pj, 0.045, 16.5, 2.2, mat='purple', seed=seed + 6 + int(pj * 10))
    # the vine's trunk round the front post, the table, the benches, a jug
    cylinder(sc, oi + 0.83, oj + 1.83, 0.035, 0, 18, mat='wood', seed=seed + 7, lo=0.15, hi=0.5, rim=False)
    slab(sc, oi + 0.36, oj + 0.7, 0.3, 0.62, 1.2, z0=5, seed=seed + 8)
    for (pi, pj) in ((0.38, 0.72), (0.62, 0.72), (0.38, 1.28), (0.62, 1.28)):
        post(sc, oi + pi, oj + pj, 5, t=0.03, seed=seed + 9)
    for pi in (0.2, 0.74):
        slab(sc, oi + pi, oj + 0.74, 0.08, 0.56, 1, z0=3, seed=seed + 10)
        post(sc, oi + pi + 0.04, oj + 0.8, 3, t=0.03, seed=seed + 11)
        post(sc, oi + pi + 0.04, oj + 1.24, 3, t=0.03, seed=seed + 11)
    cylinder(sc, oi + 0.5, oj + 0.95, 0.04, 6.2, 3, mat='terracotta', seed=seed + 12, rim=False)


def cloister(sc, oi, oj, seed=1061):
    """2 x 2: a small cloister court: on the back sides (-j, -i) walks under lean-to roofs, their arcades
    opening onto the court over a low parapet (the walks in shade behind); the front sides a low wall with
    the gate; in the paved court a well with its iron arch, a cypress, a fig tree."""
    e = 0.06
    wl, ar = 28, 20                 # the back walls' top, the arcades' top
    d = deco_of(bands(0, wl, every=8, thick=2, start=5, mat='brick'))
    box(sc, oi + e, oj + e, 2 - 2 * e, 0.08, wl, mat='stone', top='stone', deco=d, seed=seed, lit=0.36, shade=0.22)
    box(sc, oi + e, oj + e + 0.08, 0.08, 2 - 2 * e - 0.08, wl, mat='stone', top='stone', deco=d, seed=seed + 1, lit=0.36,
        shade=0.22)
    arcade_slab(sc, oi + 0.52, oj + 0.52, 2 - e - 0.52, 0.08, ar, along='i', bays=4, margin=1, arch_w=6, arch_h=15, mat='marble',
                seed=seed + 2, corner=False, sill=3, lit=0.86, shade=0.46)
    arcade_slab(sc, oi + 0.52, oj + 0.6, 0.08, 2 - e - 0.6, ar, along='j', bays=4, margin=1, arch_w=6, arch_h=15, mat='marble',
                seed=seed + 3, corner=False, sill=3, lit=0.86, shade=0.46)
    shed_roof(sc, oi + e, oj + e, 2 - 2 * e, 0.56, ar, wl - ar + 2, toward='+j', mat='terracotta', seed=seed + 4)
    shed_roof(sc, oi + e, oj + 0.62, 0.56, 2 - e - 0.62, ar, wl - ar + 2, toward='+i', mat='terracotta', seed=seed + 5)
    # the walks' ends, closed on the front edges
    box(sc, oi + e, oj + 2 - e - 0.1, 0.54, 0.1, ar, mat='plaster', top='plaster', seed=seed + 14, lit=0.78, shade=0.4)
    box(sc, oi + 2 - e - 0.1, oj + e, 0.1, 0.54, ar, mat='plaster', top='plaster', seed=seed + 15, lit=0.78, shade=0.4)
    # the front: a low wall with its gate on +j
    gate = Deco().add(1, 'archdoor', uc=(1.2 - 0.6) * 16, v0=0, w=6, h=9, fill='wood', rim_mat='marble').add(0, 'line', v=10, light=1, shadow=1)
    box(sc, oi + 0.6, oj + 2 - e - 0.1, 2 - e - 0.6, 0.1, 11, mat='plaster', top='terracotta', deco=gate, seed=seed + 6)
    box(sc, oi + 2 - e - 0.1, oj + 0.6, 0.1, 2 - e - 0.1 - 0.6, 11, mat='plaster', top='terracotta',
        deco=Deco().add(0, 'line', v=10, light=1, shadow=1), seed=seed + 7)
    # the court: paving, the well, the cypress, the fig
    box(sc, oi + 0.6, oj + 0.6, 1.3, 1.3, 1, mat='stone', top='marble', cornice=False, plinth=False, corner=False, seed=seed + 8,
        top_light=0.66, top_grain=0.05)
    cylinder(sc, oi + 1.22, oj + 1.22, 0.16, 1, 6, mat='marble', top_mat='void', bands=((5, 6, 'light'),), seed=seed + 9, lo=0.3,
             hi=0.95)
    for pj in (1.08, 1.36):
        post(sc, oi + 1.22, oj + pj, 9, z0=6, t=0.03, mat='dark', seed=seed + 10)
    slab(sc, oi + 1.205, oj + 1.07, 0.03, 0.32, 1, z0=15, mat='dark', seed=seed + 11)
    cypress(sc, oi + 1.68, oj + 0.84, 0.17, 0, 58, seed=seed + 12)
    tree(sc, oi + 0.88, oj + 1.6, 0.28, 11, rz=7.5, seed=seed + 13)


def tavern(sc, oi, oj, seed=1101):
    """2 x 1: a tavern: two storeys under a tiled gable roof, before it a raised stone terrace under a vine
    pergola, a bench along the wall, a table with its jugs, a barrel; the bush of greenery hanging from a
    bracket at the corner (the wine-seller's sign)."""
    e, jf = 0.06, 0.56
    g = Deco()
    g.add(1, 'archdoor', uc=13, v0=0, w=6, h=13, fill='wood', rim_mat='stone')
    g.add(1, 'grille', uc=[4.5, 22], v0=5, w=4, h=5, grille_mat='wood')
    g.add(2, 'rect', uc=4, v0=8, w=3, h=4)
    box(sc, oi + e, oj + e, 2 - 2 * e, jf - e, 18, mat='stone', top='stone', deco=g, seed=seed, courses=4, lit=0.74, shade=0.38)
    u = Deco()
    u.add(1, 'shutter', uc=[6, 15.5, 25], v0=5, w=3, h=7, shutter_mat='red')
    u.add(2, 'shutter', uc=4, v0=5, w=3, h=7, shutter_mat='red')
    u.add(0, 'paint', fn=lambda u_, v: v < 1.2, add=-1)
    box(sc, oi + e, oj + e, 2 - 2 * e, jf - e, 17, z0=18, mat='ochre', top='ochre', deco=u, seed=seed + 1, lit=0.76, shade=0.4)
    gable_roof(sc, oi + e - 0.02, oj + e - 0.02, 2 - 2 * e + 0.04, jf - e + 0.05, 35, 8, along='i', mat='terracotta',
               overhang=0.0, seed=seed + 2, gable_mat='ochre')
    # the terrace: a stone platform to the footprint's front edge, three steps' height
    box(sc, oi + e, oj + jf, 2 - 2 * e, 1 - e - jf, 4, mat='stone', top='stone', deco=Deco().add(0, 'line', v=3, light=1, shadow=0),
        seed=seed + 3, corner=False, courses=2, lit=0.66, shade=0.34)
    sc.zoff = 4
    for pi in (0.12, 1.0, 1.88):
        post(sc, oi + pi, oj + 0.88, 15, seed=seed + 4)
    slab(sc, oi + 0.08, oj + 0.86, 1.84, 0.04, 1.5, z0=15, seed=seed + 5)
    for pi in np.arange(0.12, 1.9, 0.29):
        slab(sc, oi + pi, oj + jf, 0.04, 0.34, 1, z0=16.5, seed=seed + 6)
    canopy(sc, oi + 0.07, oj + jf, 1.86, 0.37, 17, 4.5, seed=seed + 7, gaps=0.22)
    for (pi, pj) in ((0.4, 0.8), (1.3, 0.76), (1.7, 0.82)):
        leafy(sc, oi + pi, oj + pj, 0.045, 14.5, 2.2, mat='purple', seed=seed + 8 + int(pi * 10))
    slab(sc, oi + 0.2, oj + jf, 0.8, 0.09, 3, seed=seed + 9)                  # the bench along the wall
    slab(sc, oi + 0.36, oj + 0.7, 0.4, 0.14, 1, z0=4, seed=seed + 10)       # the table
    for pi in (0.38, 0.72):
        post(sc, oi + pi, oj + 0.77, 4, t=0.03, seed=seed + 11)
    for pi in (0.45, 0.62):
        cylinder(sc, oi + pi, oj + 0.76, 0.03, 5, 2.5, mat='terracotta', seed=seed + 12, rim=False)
    cylinder(sc, oi + 1.58, oj + 0.74, 0.1, 0, 8, mat='wood', top_mat='wood', bands=((1, 2, 'dark'), (6, 7, 'dark')),
             seed=seed + 13)
    cylinder(sc, oi + 1.38, oj + 0.78, 0.06, 0, 6, mat='terracotta', top_mat='terracotta', seed=seed + 14, rim=False)
    sc.zoff = 0
    # the bush on its bracket at the +i corner
    slab(sc, oi + 1.86, oj + jf - 0.02, 0.06, 0.24, 1.2, z0=27, mat='dark', seed=seed + 15)
    leafy(sc, oi + 1.89, oj + jf + 0.18, 0.08, 23.5, 3.5, mat='foliage', seed=seed + 16)


def icon_shop(sc, oi, oj, seed=1111):
    """1 x 2: an icon-painter's shop on a lane: the shop open toward +i under its upper storey, which
    stands out over it on wooden brackets; the icons on the counter and on the back wall (gilt and lapis);
    the painted sign hanging from the jetty; a tiled gable to +j."""
    e, ir, sh = 0.06, 0.6, 18
    g = Deco()
    # the shop's back wall close behind the counter (not a way in): dark wood panelling, lit, a shelf along it,
    # the jetty's shadow along its head
    g.add(2, 'rect', uc=16, v0=0, w=24, h=14, fill='wood', fill_lit=0.5, fill_shade=0.36, sill=False)
    g.add(2, 'paint', fn=lambda u, v: in_rect(u, v, 16, 0, 24, 12) & (np.mod(np.floor(u + 64), 4) == 0), add=-1)
    g.add(2, 'paint', fn=lambda u, v: in_rect(u, v, 16, 5, 24, 1), mat='wood', light=0.6, steps=0)
    g.add(2, 'paint', fn=lambda u, v: in_rect(u, v, 16, 12, 24, 2), mat='void', light=0.5, steps=0)
    g.add(1, 'archdoor', uc=4.5, v0=0, w=5, h=13, fill='wood', rim_mat='stone')

    def icons(u, v):
        k = np.floor((u - 5) / 5.5)
        uc = 5 + (k + 0.5) * 5.5
        return (k >= 0) & (k < 4) & (np.abs(u - uc) < 1.6) & (v >= 6) & (v < 11)
    g.add(2, 'paint', fn=icons, mat='gilt', light=0.6, steps=0)
    g.add(2, 'paint', fn=lambda u, v: icons(u, v) & (v >= 7) & (v < 10) & (np.abs(np.mod(u - 5, 5.5) - 2.75) < 0.8),
          mat='blue', light=0.5, steps=0)
    box(sc, oi + e, oj + e, ir - e, 2 - 2 * e, sh, mat='stone', top='stone', deco=g, seed=seed, courses=4, lit=0.74, shade=0.4)
    # the counter along the +i edge, its cheek walls, the icons standing on it
    pl = Deco().add(0, 'paint', fn=lambda u, v: np.mod(np.floor(u + 64), 4) == 0, add=-1).add(0, 'line', v=5, light=1, shadow=0)
    box(sc, oi + 1 - e - 0.18, oj + 0.3, 0.18, 1.4, 6, mat='wood', top='wood', deco=pl, seed=seed + 1, corner=False, lit=0.62, shade=0.32)
    for pj in (e, 1.7):
        box(sc, oi + ir, oj + pj, 1 - e - ir, 2 - e - 1.7 if pj > 1 else 0.24, sh - 1, mat='stone', top='stone', seed=seed + 2,
            corner=False, lit=0.74, shade=0.4, courses=4)
    for k, pj in enumerate(np.arange(0.42, 1.62, 0.27)):
        slab(sc, oi + 0.86, oj + pj, 0.04, 0.13, 5, z0=6, mat='gilt', seed=seed + 3, lit=0.8, shade=0.5)
        slab(sc, oi + 0.86, oj + pj + 0.03, 0.045, 0.07, 3, z0=7, mat=('blue', 'red', 'green', 'purple', 'blue')[k], seed=seed + 4,
             lit=0.6, shade=0.45)
    # the upper storey on its brackets, out to the edge
    u = Deco()
    u.add(2, 'shutter', uc=centres(1.88 * 16, 3, 2), v0=5, w=3, h=7, shutter_mat='green')
    u.add(1, 'shutter', uc=6, v0=5, w=3, h=7, shutter_mat='green')
    u.add(0, 'paint', fn=lambda u_, v: v < 1.2, add=-2)
    box(sc, oi + e, oj + e, 1 - 2 * e, 2 - 2 * e, sh, z0=sh, mat='pink', top='pink', deco=u, seed=seed + 5, lit=0.76, shade=0.4)
    for pj in np.arange(0.3, 1.8, 0.3):
        box(sc, oi + ir, oj + pj, 1 - e - ir - 0.02, 0.05, 3, z0=sh - 3, mat='wood', top='wood', cornice=False, plinth=False,
            corner=False, seed=seed + 6, lit=0.5, shade=0.28)
    gable_roof(sc, oi + e - 0.02, oj + e - 0.02, 1 - 2 * e + 0.04, 2 - 2 * e + 0.04, 2 * sh, 8, along='j', mat='terracotta',
               overhang=0.0, seed=seed + 7, gable_mat='pink')
    # the sign: a board in the i-z plane hanging under the jetty near the +j end, its painted saint
    slab(sc, oi + 0.66, oj + 1.62, 0.26, 0.03, 0.8, z0=sh - 3.6, mat='dark', seed=seed + 8)
    sign = Deco().add(1, 'paint', fn=lambda u, v: (u < 1) | (u > 2.9) | (v < 1) | (v > 4), mat='gilt', light=0.75, steps=0)
    sign.add(1, 'paint', fn=lambda u, v: (u - 2.0) ** 2 + (v - 3.0) ** 2 < 1.1, mat='gilt', light=0.95, steps=0)
    slab(sc, oi + 0.68, oj + 1.6, 0.24, 0.035, 5, z0=sh - 9.5, mat='blue', seed=seed + 9, deco=sign, lit=0.62, shade=0.4)


def stoa(sc, oi, oj, along='i', seed=1121):
    """3 x 1 (1 x 3): a stoa of shops along an avenue: three wide arches on marble piers, a porch you cannot
    walk on through: its floor raised a step (a marble stylobate, its nosing lit) from the arches back to the
    shops' brick wall close behind, lit, the shops' doors in it closed (wooden leaves on the floor), a small
    window over each, the goods standing on the porch floor; a lead lean-to roof over it all, a plain end
    wall with a window."""
    e = 0.06
    L = 3 - 2 * e
    SF = 4                          # the porch floor: a step up from the street (the arcade's sill)

    def R_(p0, q0, pl, ql):         # (along, across from the back) -> (i0, j0, w, d)
        return (oi + p0, oj + q0, pl, ql) if along == 'i' else (oi + q0, oj + p0, ql, pl)
    f_front = 1 if along == 'i' else 2
    back = Deco()
    for it in bands(0, 28, every=8, thick=2, start=4, mat='stone'):
        back.add(it[0], it[1], **it[2])
    for uc in centres(L * 16, 3):
        closed_door(back, f_front, uc, 6, 11, v0=SF, step=0, rim_mat='stone')
    back.add(f_front, 'rect', uc=centres(L * 16, 3), v0=19, w=3, h=3)
    BW = 0.6                        # the back wall's face: the porch is shallow (from BW to the arcade)
    box(sc, *R_(e, e, L, BW - e), 28, mat='brick', top='brick', deco=back, seed=seed, lit=0.62, shade=0.34)
    # the porch floor: a marble stylobate from the back wall to the arcade (under it too), its riser in shade
    # under a lit nosing, the floor in the porch's shade behind the arches
    sty = Deco().add(0, 'paint', fn=lambda u, v: v >= SF - 1, add=2)
    sp = box(sc, *R_(e, BW, L, 1 - e - BW), SF, mat='marble', top='marble', deco=sty, seed=seed + 5, corner=False,
             cornice=False, lit=0.5, shade=0.3, top_light=0.36)
    sp_paint = sp['paint']

    def sty_paint(cv, sel):
        sp_paint(cv, sel)
        ctx = cv.ctx
        q = ctx['gy'] - oj if along == 'i' else ctx['gx'] - oi
        nose = sel & (ctx['face'] == 0) & (q > 1 - e - 1.3 / 16)
        cv.light[nose] = 0.9
    sp['paint'] = sty_paint
    # the goods on the porch floor, before the shop doors
    gk = ('jar', 'bolts', 'sack', 'basket', 'crate', 'jar')
    sc.zoff = SF
    for q, t_ in enumerate(np.arange(0.3, L, 0.42)):
        p, qq = (e + t_, 0.71)
        gi, gj = (oi + p, oj + qq) if along == 'i' else (oi + qq, oj + p)
        goods(sc, gi, gj, gk[q % len(gk)], seed + 10 + q)
    sc.zoff = 0
    arc = Deco()
    arc.add(0, 'line', v=21, light=1, shadow=1)
    arcade_slab(sc, *R_(e, 1 - e - 0.12, L, 0.12), 26, along=along, bays=3, margin=2.5, arch_w=11, arch_h=19, mat='marble',
                seed=seed + 1, deco=arc, corner=False, sill=4, lit=0.86, shade=0.46)
    # the end wall (+i, or +j) closing the portico, a small window in it
    ew = Deco().add(3 - f_front, 'arch', uc=4, v0=10, w=3, h=6, rim_mat='marble')
    if along == 'i':
        box(sc, oi + 3 - e - 0.1, oj + BW, 0.1, 1 - e - 0.12 - BW, 26, mat='marble', top='marble', deco=ew, seed=seed + 2,
            corner=False, lit=0.84, shade=0.44)
        box(sc, oi + e, oj + BW, 0.1, 1 - e - 0.12 - BW, 26, mat='marble', top='marble', seed=seed + 3, corner=False)
    else:
        box(sc, oi + BW, oj + 3 - e - 0.1, 1 - e - 0.12 - BW, 0.1, 26, mat='marble', top='marble', deco=ew, seed=seed + 2,
            corner=False, lit=0.84, shade=0.44)
        box(sc, oi + BW, oj + e, 1 - e - 0.12 - BW, 0.1, 26, mat='marble', top='marble', seed=seed + 3, corner=False)
    shed_roof(sc, *R_(e - 0.02, e - 0.02, L + 0.04, 1 - 2 * e + 0.04), 26, 10, toward='+j' if along == 'i' else '+i',
              mat='houselead', seed=seed + 4)


def market_hall(sc, oi, oj, seed=1131):
    """1 x 3: a covered market hall along j, its gable end to the street (+j): the hall's whitewashed nave
    under a tiled gable roof, a clerestory of small arched windows under its eaves on +i, its big door
    closed on a step in the gable end and an oculus in the gable; along +i a lower aisle of coursed stone
    under a lean-to, three booths in its wall, each a dark window over the long counter (planks on a stone
    base) with its goods, a striped awning over each."""
    e, NI, AI = 0.06, 0.58, 0.76         # the nave from e to NI, the aisle to AI, the counter to the edge
    NH, AH, CH = 28, 15, 5               # the nave's walls, the aisle's, the counter
    J, L = 3 - 2 * e, (3 - 2 * e) * 16
    nw = (NI - e) * 16
    nd = Deco()
    closed_door(nd, 1, nw / 2, 5, 11, step=2, rim_mat='stone')
    nd.add(1, 'arch', uc=nw / 2, v0=18, w=2, h=5, rim_mat='stone')
    nd.add(2, 'arch', uc=centres(L, 6, 3), v0=22.5, w=2, h=4)
    nd.add(0, 'line', v=21, light=1, shadow=1)
    box(sc, oi + e, oj + e, NI - e, J, NH, mat='plaster', top='plaster', deco=nd, seed=seed, quoins='stone', lit=0.78,
        shade=0.42)
    gr = gable_roof(sc, oi + e - 0.03, oj + e - 0.03, NI - e + 0.06, J + 0.03, NH, 7.6, along='j', mat='terracotta',
                    overhang=0.0, seed=seed + 1, gable_mat='plaster')
    decorate(gr, oi + e - 0.03, oj + e - 0.03, NI - e + 0.06, J + 0.03, NH,
             Deco().add(1, 'oculus', uc=(NI - e + 0.06) * 8, v0=1.5, w=3, rim_mat='stone'))
    # the aisle: its wall with the booths' windows, its lean-to up to the clerestory's foot
    booths = centres(L, 3, 2)
    ad = Deco()
    for q, uc in enumerate(booths):
        shop_window(ad, 2, uc, 9, 7, v0=CH + 1, sill=0, seed=q)
    box(sc, oi + NI, oj + e, AI - NI, J, AH, mat='stone', top='stone', deco=ad, seed=seed + 2, courses=3, lit=0.74, shade=0.38)
    shed_roof(sc, oi + NI - 0.02, oj + e - 0.02, AI - NI + 0.02, J + 0.04, AH, 6, toward='+i', mat='terracotta', seed=seed + 3)
    # the counter along the street, the awnings over it, the goods on it
    cd = Deco().add(0, 'line', v=CH - 1.5, light=1, shadow=1)
    box(sc, oi + AI, oj + e, 1 - e - AI, J, CH, mat='stone', top='wood', deco=cd, seed=seed + 4, lit=0.7, shade=0.36,
        top_light=0.66)
    gk = (('jar', 'basket'), ('bolts', 'jar'), ('basket', 'crate'))
    cols = (('cloth', 'red'), ('cloth', 'green'), ('cloth', 'blue'))
    for q, uc in enumerate(booths):
        jc = 3 - e - uc / 16
        awning(sc, oi + AI, oj + jc - 0.36, 1 - e - AI - 0.02, 0.72, AH - 1.5, AH - 6, '+i', cols=cols[q], seed=seed + 10 + q,
               posts=False, stripe=2, deep=True)
        sc.zoff = CH
        for n_, s_ in enumerate((-1, 1)):
            goods(sc, oi + AI + 0.09, oj + jc + s_ * 0.18, gk[q][n_], seed + 20 + 2 * q + n_)
        sc.zoff = 0


def gable_house(sc, oi, oj, seed=1201):
    """3 x 2: a house with its broad gable to the street (+j): a stone ground floor (a wide arched portal,
    grilled windows), two plastered storeys set back above it, a wooden balcony on corbels across the
    gable front, a green-copper roof, an oculus in the gable."""
    e, jb, sh = 0.06, 1.7, 18
    g = Deco()
    g.add(1, 'archdoor', uc=23.5, v0=0, w=11, h=15, fill='wood', rim_mat='marble')
    g.add(1, 'grille', uc=[8, 39], v0=6, w=5, h=6, grille_mat='dark')
    g.add(2, 'archdoor', uc=8, v0=0, w=5, h=13, fill='wood')
    g.add(2, 'grille', uc=22, v0=6, w=4, h=6, grille_mat='dark')
    box(sc, oi + e, oj + e, 3 - 2 * e, 2 - 2 * e, 20, mat='stone', top='stone', deco=g, seed=seed, courses=4, lit=0.74, shade=0.38)
    up = Deco()
    up.add(1, 'shutter', uc=[9, 23.5, 38], v0=5, w=3, h=8, shutter_mat='red')
    up.add(1, 'rect', uc=23.5, v0=19, w=5, h=13, fill='wood')
    up.add(1, 'shutter', uc=[9, 38], v0=23, w=3, h=8, shutter_mat='red')
    up.add(2, 'shutter', uc=centres((jb - e) * 16, 2, 3), v0=5, w=3, h=8, shutter_mat='red')
    up.add(2, 'shutter', uc=centres((jb - e) * 16, 2, 3), v0=23, w=3, h=8, shutter_mat='red')
    up.add(0, 'line', v=sh, light=1, shadow=1)
    box(sc, oi + e, oj + e, 3 - 2 * e, jb - e, 2 * sh, z0=20, mat='plaster', top='plaster', deco=up, seed=seed + 1, lit=0.76,
        shade=0.4)
    # the balcony on the third storey's floor: its floor of planks on corbels, its rail of posts
    zb = 20 + sh
    slab(sc, oi + 0.32, oj + jb, 2.36, 2 - e - jb, 1.5, z0=zb - 1.5, seed=seed + 2, lit=0.6, shade=0.3)
    for pi in np.linspace(0.42, 2.52, 6):
        box(sc, oi + pi, oj + jb, 0.06, 0.18, 3.5, z0=zb - 5, mat='wood', top='wood', cornice=False, plinth=False, corner=False,
            seed=seed + 3, lit=0.5, shade=0.28)
    rail = Deco().add(0, 'paint', fn=lambda u, v: (np.mod(np.floor(u + 64), 3) != 0) & (v < 4), add=-3)
    slab(sc, oi + 0.32, oj + 2 - e - 0.05, 2.36, 0.05, 5.5, z0=zb, seed=seed + 4, deco=rail, lit=0.66, shade=0.32)
    for pi in (0.32, 2.63):
        slab(sc, oi + pi, oj + jb, 0.05, 2 - e - jb, 5.5, z0=zb, seed=seed + 4, deco=rail, lit=0.66, shade=0.32)
    # the roof: its ridge along j, the gable on +j with its oculus and a little window
    zr = 20 + 2 * sh
    pr = gable_roof(sc, oi + e - 0.03, oj + e - 0.03, 3 - 2 * e + 0.06, jb - e + 0.03, zr, 21, along='j', mat='housecopper',
                    overhang=0.0, pattern='sheet', seed=seed + 5, gable_mat='plaster')
    gd = Deco().add(1, 'oculus', uc=1.5 * 16, v0=7, w=6, rim_mat='marble').add(1, 'line', v=0.5, light=1, shadow=1)
    decorate(pr, oi + e - 0.03, oj + e - 0.03, 3 - 2 * e + 0.06, jb - e + 0.03, zr, gd)


def tower_house(sc, oi, oj, seed=1211):
    """3 x 2: a corner tower-house: a brick tower of four storeys at the back corner (+i, -j), stone string
    courses, an open belvedere under its pyramid roof; before and beside it a two-storey wing in rose
    render whose roof is a terrace with a pergola of vines and potted plants."""
    e, ti, tj, sh = 0.06, 1.88, 1.1, 18
    A = (oi + e, oj + e, ti - e, 2 - 2 * e)
    B = (oi + ti, oj + tj, 3 - e - ti, 2 - e - tj)
    for k in range(2):
        for (q, (i0, j0, w, d)) in enumerate((A, B)):
            dd = Deco()
            if k == 0:
                if q == 0:
                    dd.add(1, 'archdoor', uc=8, v0=0, w=6, h=13, fill='wood', rim_mat='stone')
                    # the wide door of the store under its wooden lintel: closed, on its step
                    closed_door(dd, 1, 21, 8, 11, step=2, arch=False, rim_mat='stone')
                    dd.add(1, 'paint', fn=lambda u, v: (np.abs(u - 21) < 4.5) & (v > 13) & (v < 14.5), mat='wood', light=0.6, steps=0)
                else:
                    dd.add(1, 'shutter', uc=8.5, v0=6, w=3, h=6, shutter_mat='green')
                    dd.add(2, 'archdoor', uc=7, v0=0, w=5, h=13, fill='wood', rim_mat='stone')
            else:
                dd.add(1, 'shutter', uc=centres(w * 16, max(1, int(w * 16 // 10)), 1), v0=5, w=3, h=7, shutter_mat='green')
                dd.add(2, 'shutter', uc=centres(d * 16, max(1, int(d * 16 // 10)), 1), v0=5, w=3, h=7, shutter_mat='green')
            box(sc, i0, j0, w, d, sh, z0=k * sh, mat='pink', top='stone', deco=dd, seed=seed + 2 * k + q, lit=0.76, shade=0.4,
                cornice=True, plinth=(k == 0), top_light=0.62, top_grain=0.04)
    zt = 2 * sh
    parapet(sc, *A, zt, 3, mat='pink', t=0.06, sides=('-j', '-i', '+j'), cap='marble', seed=seed + 5)
    parapet(sc, *B, zt, 3, mat='pink', t=0.06, sides=('+j', '+i'), cap='marble', seed=seed + 6)
    # the pergola over the front of the terrace, potted plants, a bench
    for (pi, pj) in ((0.2, 1.8), (1.0, 1.8), (1.75, 1.8), (0.2, 1.05), (1.75, 1.05)):
        post(sc, oi + pi, oj + pj, 13, z0=zt, seed=seed + 7)
    canopy(sc, oi + 0.14, oj + 1.0, 1.66, 0.86, zt + 13, 3.5, seed=seed + 8, gaps=0.26)
    for (pi, pj) in ((0.3, 0.3), (1.1, 0.25), (2.75, 1.32)):
        cylinder(sc, oi + pi, oj + pj, 0.08, zt, 4, mat='terracotta', seed=seed + 9, rim=False)
        leafy(sc, oi + pi, oj + pj, 0.13, zt + 6.5, 3.5, seed=seed + 10 + int(pi * 10))
    slab(sc, oi + 0.5, oj + 1.3, 0.8, 0.12, 3, z0=zt, mat='marble', seed=seed + 11, lit=0.82, shade=0.45)
    # the tower
    T = (oi + ti, oj + e, 3 - e - ti, tj - e)
    td = deco_of(bands(0, 4 * sh, every=sh, thick=2, start=sh - 2, mat='stone'))
    for k in range(4):
        if k >= 2:
            td.add(1, 'arch', uc=T[2] * 8, v0=k * sh + 5, w=3, h=8, rim_mat='stone')
        td.add(2, 'arch', uc=centres(T[3] * 16, 2, 2), v0=k * sh + 5, w=3, h=8, rim_mat='stone')
    box(sc, *T, 4 * sh, mat='brick', top='stone', deco=td, seed=seed + 12, quoins='stone', lit=0.74, shade=0.38)
    zb = 4 * sh
    for (pi, pj) in ((0, 0), (1, 0), (0, 1), (1, 1)):
        pc = (T[0] + pi * (T[2] - 0.14), T[1] + pj * (T[3] - 0.14))
        box(sc, pc[0], pc[1], 0.14, 0.14, 12, z0=zb, mat='marble', top='marble', cornice=False, plinth=False, corner=False,
            seed=seed + 13, lit=0.84, shade=0.46)
    bal = Deco().add(0, 'paint', fn=lambda u, v: (np.mod(np.floor(u + 64), 3) == 0) & (v < 4), add=-3)
    parapet(sc, *T, zb, 5, mat='marble', t=0.05, seed=seed + 14, lit=0.84, shade=0.46)
    box(sc, T[0] + 0.14, T[1] + 0.14, T[2] - 0.28, T[3] - 0.28, 12, z0=zb, mat='stone', top='stone', seed=seed + 15, lit=0.4,
        shade=0.22, cornice=False, plinth=False)
    hip_roof(sc, T[0] - 0.05, T[1] - 0.05, T[2] + 0.1, T[3] + 0.1, zb + 12, 12, mat='terracotta', overhang=0.0, seed=seed + 16)


def court_house(sc, oi, oj, seed=1221):
    """3 x 2: a whitewashed courtyard house: the house at the back under a lean-to of tiles toward the court,
    a stair up its front to the upper door, the paved court behind a low wall with the gate on +j, a fig
    tree's crown over the wall, a stone basin and pots."""
    e, jh, sh = 0.06, 0.96, 18
    g = Deco()
    g.add(1, 'archdoor', uc=[29, 38], v0=0, w=5, h=12, fill='blue', rim_mat='stone')
    g.add(1, 'rect', uc=[6, 19], v0=8, w=3, h=4)
    g.add(2, 'rect', uc=7, v0=9, w=3, h=4)
    box(sc, oi + e, oj + e, 3 - 2 * e, jh - e, sh, mat='plaster', top='plaster', deco=g, seed=seed, lit=0.78, shade=0.42)
    u = Deco()
    u.add(1, 'rect', uc=19.5, v0=0, w=5, h=12, fill='blue')
    u.add(1, 'shutter', uc=[6, 31, 41], v0=5, w=3, h=7, shutter_mat='blue')
    u.add(2, 'shutter', uc=7, v0=5, w=3, h=7, shutter_mat='blue')
    box(sc, oi + e, oj + e, 3 - 2 * e, jh - e, sh, z0=sh, mat='plaster', top='plaster', deco=u, seed=seed + 1, lit=0.78, shade=0.42)
    shed_roof(sc, oi + e - 0.03, oj + e - 0.03, 3 - 2 * e + 0.06, jh - e + 0.08, 2 * sh, 7, toward='+j', mat='terracotta',
              seed=seed + 2)
    # the court and its walls
    box(sc, oi + e, oj + jh, 3 - 2 * e, 2 - e - jh, 1, mat='stone', top='marble', cornice=False, plinth=False, corner=False,
        seed=seed + 3, top_light=0.62, top_grain=0.05)
    wd = Deco().add(1, 'archdoor', uc=34, v0=0, w=7, h=11, fill='blue', rim_mat='stone').add(0, 'line', v=13, light=1, shadow=1)
    box(sc, oi + e, oj + 2 - e - 0.1, 3 - 2 * e, 0.1, 14, mat='plaster', top='terracotta', deco=wd, seed=seed + 4, lit=0.78, shade=0.42)
    for pi in (e, 3 - e - 0.1):
        box(sc, oi + pi, oj + jh, 0.1, 2 - e - 0.1 - jh, 14, mat='plaster', top='terracotta',
            deco=Deco().add(0, 'line', v=13, light=1, shadow=1), seed=seed + 5, lit=0.78, shade=0.42)
    # the stair up the house's front to the upper door, its landing
    for k in range(7):
        slab(sc, oi + 0.32 + 0.1 * k, oj + jh, 0.1, 0.22, 2.4 * (k + 1), mat='plaster', seed=seed + 6, lit=0.74, shade=0.38,
             top_light=0.95)
    slab(sc, oi + 1.02, oj + jh, 0.46, 0.22, sh, mat='plaster', seed=seed + 7, lit=0.7, shade=0.36, top_light=0.95)
    slab(sc, oi + 1.02, oj + jh + 0.19, 0.46, 0.03, 4, z0=sh, mat='plaster', seed=seed + 8, lit=0.8, shade=0.4)
    # the fig, the basin, the pots
    tree(sc, oi + 2.28, oj + 1.42, 0.44, 13, rz=8, seed=seed + 9)
    box(sc, oi + 1.5, oj + 1.5, 0.34, 0.24, 4, mat='marble', top='marble', seed=seed + 10, cornice=False, lit=0.82, shade=0.44)
    slab(sc, oi + 1.53, oj + 1.53, 0.28, 0.18, 0.5, z0=3.6, mat='glass', seed=seed + 11, lit=0.6)
    for (pi, pj) in ((0.3, 1.3), (0.5, 1.75), (2.75, 1.15)):
        cylinder(sc, oi + pi, oj + pj, 0.07, 0, 4, mat='terracotta', seed=seed + 12, rim=False)
        leafy(sc, oi + pi, oj + pj, 0.11, 6, 3.2, seed=seed + 13 + int(pj * 10))


def chapel_house(sc, oi, oj, seed=1231):
    """2 x 3: a house in an old chapel: cloisonne brick (stone courses), its nave under a tiled gable roof
    along j, the apse toward +j with its half-dome and three slits, a bell-cote with its bell on the gable
    above it, a little garden round the apse behind a low wall."""
    e, jn = 0.06, 2.24
    d = deco_of(bands(0, 34, every=7, thick=2, start=4, mat='stone'))
    d.add(2, 'archdoor', uc=8, v0=0, w=6, h=15, fill='wood', rim_mat='marble')
    d.add(2, 'arch', uc=[19, 27.5], v0=17, w=3.5, h=9, rim_mat='stone')
    d.add(2, 'rect', uc=[19, 27.5], v0=6, w=2, h=4)
    d.add(1, 'rect', uc=[6, 25], v0=9, w=2, h=4)
    d.add(1, 'bifora', uc=15.7, v0=24, w=7, h=8, rim_mat='stone')
    box(sc, oi + e, oj + e, 2 - 2 * e, jn - e, 34, mat='brick', top='terracotta', deco=d, seed=seed, quoins='stone', lit=0.74,
        shade=0.4)
    gable_roof(sc, oi + e - 0.03, oj + e - 0.03, 2 - 2 * e + 0.06, jn - e + 0.03, 34, 12, along='j', mat='terracotta',
               overhang=0.0, seed=seed + 1, gable_mat='brick')
    # the apse
    cylinder(sc, oi + 1.0, oj + jn, 0.58, 0, 24, mat='brick', top_mat='terracotta', seed=seed + 2,
             windows=lambda ang, v: np.where((v > 9) & (v < 18) & (np.abs(((ang / (2 * np.pi) * 10) % 1) - 0.5) < 0.12)
                                             & (np.cos(ang - math.pi / 2) > 0.3), 1, 0),
             bands=((4, 6, 'stone', 0), (12, 14, 'stone', 0), (21, 23, 'stone', 0)), lo=0.28, hi=0.9)
    half_dome(sc, oi + 1.0, oj + jn, 0.58, 24, '+j', mat='terracotta', squash=0.85, lo=0.18, hi=0.95)
    # the bell-cote on the gable's apex: a pierced brick slab, its bell, a little tiled cap
    arcade_slab(sc, oi + 0.82, oj + jn - 0.14, 0.36, 0.12, 14, z0=43, along='i', bays=1, arch_w=3.4, arch_h=9, mat='brick',
                seed=seed + 3, corner=False, cornice=True, plinth=False, lit=0.74, shade=0.4)
    cylinder(sc, oi + 1.0, oj + jn - 0.08, 0.045, 48, 2.5, mat='bronze', top_mat='bronze', seed=seed + 4, rim=False)
    dome(sc, oi + 1.0, oj + jn - 0.08, 0.045, 50.5, mat='bronze', squash=0.8, lo=0.3)
    gable_roof(sc, oi + 0.8, oj + jn - 0.16, 0.4, 0.16, 57, 3, along='j', mat='terracotta', overhang=0.0, seed=seed + 5,
               gable_mat='brick')
    cross = lambda bank: pixels_sprite([' 1 ', '121', ' 1 ', ' 1 '], {'1': ('gilt', 2), '2': ('gilt', -1)}, bank)
    sc.overlay(cross, oi + 1.0, oj + jn - 0.08, 59.5, (1, 3))
    # the garden round the apse: a low wall on the edges
    fence(sc, oi, oj + jn, 2, 3 - jn, 6, 'stone', sides=('+j', '-i', '+i'), seed=seed + 6, inset=0.05, t=0.09)
    for (pi, pj) in ((0.28, 2.66), (1.72, 2.68), (0.3, 2.4)):
        leafy(sc, oi + pi, oj + pj, 0.13, 3, 5, seed=seed + 7 + int(pi * 10), bot=0.0)


def stepped_house(sc, oi, oj, seed=1241):
    """2 x 3: a house stepping down a slope: the upper block at the back on its rough stone terrace, three
    storeys of ochre under a tiled gable roof; the lower block in front, two storeys of rose render, its
    flat roof the upper house's terrace; an outside stair along +i climbs to it, a stepped parapet beside."""
    e, js, ist, sh = 0.06, 1.42, 1.54, 18
    base = 18
    bd = closed_door(Deco(), 2, centres((js - e) * 16, 1)[0], 6, 11, step=2, rim_mat='stone')
    box(sc, oi + e, oj + e, 2 - 2 * e, js - e, base, mat='stone', top='stone', deco=bd, courses=3, seed=seed, lit=0.7, shade=0.36)
    for k in range(3):
        d = Deco()
        d.add(1, 'shutter', uc=centres((2 - 2 * e) * 16, 3, 2), v0=5, w=3, h=7, shutter_mat='green')
        d.add(2, 'shutter', uc=centres((js - e) * 16, 2, 2), v0=5, w=3, h=7, shutter_mat='green')
        if k == 0:
            d = Deco()
            d.add(1, 'archdoor', uc=9, v0=0, w=6, h=13, fill='wood', rim_mat='stone')
            d.add(1, 'shutter', uc=24, v0=5, w=3, h=7, shutter_mat='green')
            d.add(2, 'shutter', uc=centres((js - e) * 16, 2, 2), v0=5, w=3, h=7, shutter_mat='green')
        box(sc, oi + e, oj + e, 2 - 2 * e, js - e, sh, z0=base + k * sh, mat='ochre', top='ochre', deco=d, seed=seed + 1 + k,
            lit=0.76, shade=0.4, plinth=(k == 0))
    zA = base + 3 * sh
    gable_roof(sc, oi + e - 0.03, oj + e - 0.03, 2 - 2 * e + 0.06, js - e + 0.06, zA, 10, along='i', mat='terracotta',
               overhang=0.0, seed=seed + 5, gable_mat='ochre')
    # the lower block
    for k in range(2):
        d = Deco()
        if k == 0:
            d.add(1, 'archdoor', uc=centres((ist - e) * 16, 1), v0=0, w=6, h=13, fill='wood', rim_mat='stone')
            d.add(2, 'rect', uc=[6, 16], v0=9, w=2, h=4)
        else:
            d.add(1, 'shutter', uc=centres((ist - e) * 16, 2, 2), v0=5, w=3, h=7, shutter_mat='blue')
            d.add(2, 'shutter', uc=centres((2 - e - js) * 16, 2, 3), v0=5, w=3, h=7, shutter_mat='blue')
        box(sc, oi + e, oj + js, ist - e, 2 - e - js + 1, sh, z0=k * sh, mat='pink', top='stone', deco=d, seed=seed + 6 + k,
            lit=0.76, shade=0.4, plinth=(k == 0), top_light=0.62, top_grain=0.04)
    zB = 2 * sh
    parapet(sc, oi + e, oj + js, ist - e, 3 - e - js, zB, 3, mat='pink', t=0.06, sides=('-i', '+j', '+i'), cap='marble',
            seed=seed + 8)
    for (pi, pj) in ((0.3, 2.6), (1.2, 2.7)):
        cylinder(sc, oi + pi, oj + pj, 0.08, zB, 4, mat='terracotta', seed=seed + 9, rim=False)
        leafy(sc, oi + pi, oj + pj, 0.13, zB + 6.5, 3.5, seed=seed + 10 + int(pi * 10))
    # the stair along +i: nine steps up to the terrace, solid masonry under them, a stepped parapet
    n_, top_ = 9, zB
    j_hi = 3 - e
    dj = (j_hi - (js + 0.12)) / n_
    for k in range(n_):
        hk = top_ * (k + 1) / n_
        slab(sc, oi + ist, oj + j_hi - (k + 1) * dj, 2 - e - ist - 0.06, dj, hk, mat='stone', seed=seed + 11, lit=0.56,
             shade=0.32, top_light=0.92, courses=0)
        slab(sc, oi + 2 - e - 0.06, oj + j_hi - (k + 1) * dj, 0.06, dj, hk + 5, mat='pink', seed=seed + 12, lit=0.78, shade=0.4)
    slab(sc, oi + ist, oj + js, 2 - e - ist, j_hi - n_ * dj - js, top_, mat='stone', seed=seed + 13, lit=0.56, shade=0.32,
         top_light=0.92)
    slab(sc, oi + 2 - e - 0.06, oj + js, 0.06, j_hi - n_ * dj - js, top_ + 5, mat='pink', seed=seed + 12, lit=0.78, shade=0.4)


def fondaco(sc, oi, oj, seed=1251):
    """2 x 3: a Venetian fondaco on its quay: two brick corner towers (marble quoins, merlons) at the ends of
    the long face (+i); between them, set back behind the quay, an arcade of warehouse arches (bales and
    sacks in the shade) and above it a loggia of small marble arches; a crane beam over the quay with its
    rope, hook and bale; a lead roof over the hall."""
    e, sh = 0.06, 18
    t0, t1 = 0.62, 2.38          # the towers: j < t0 and j > t1
    ib = 1.5                     # the arcade's front (the quay before it to the +i edge)
    # the hall: two storeys of white plaster, the arcade and the loggia at its +i face
    box(sc, oi + e, oj + t0, ib - 0.12 - e, t1 - t0, 2 * sh, mat='plaster', top='plaster', seed=seed, lit=0.5, shade=0.26,
        deco=Deco().add(2, 'archdoor', uc=centres((t1 - t0) * 16, 4, 1), v0=0, w=6, h=12, fill='wood'))
    arcade_slab(sc, oi + ib - 0.12, oj + t0, 0.12, t1 - t0, sh, along='j', bays=4, margin=1, arch_w=6, arch_h=14, mat='marble',
                seed=seed + 1, corner=False, lit=0.84, shade=0.46,
                deco=Deco().add(0, 'line', v=sh - 2, light=1, shadow=1))
    arcade_slab(sc, oi + ib - 0.12, oj + t0, 0.12, t1 - t0, sh, z0=sh, along='j', bays=7, margin=1, arch_w=3.2, arch_h=11,
                mat='marble', seed=seed + 2, corner=False, sill=5, lit=0.86, shade=0.46,
                deco=Deco().add(0, 'paint', fn=lambda u, v: (np.mod(np.floor(u + 64), 2) == 0) & (v < 5) & (v > 1), add=-2))
    hip_roof(sc, oi + e - 0.02, oj + t0 - 0.02, ib - e + 0.04, t1 - t0 + 0.04, 2 * sh, 9, mat='houselead', overhang=0.0,
             seed=seed + 3)
    # the towers
    for (j0, j1) in ((e, t0), (t1, 3 - e)):
        td = deco_of(bands(0, 3 * sh, every=sh, thick=2, start=sh - 2, mat='marble'))
        for k in range(3):
            td.add(2, 'bifora' if k else 'archdoor', uc=centres((j1 - j0) * 16, 1), v0=(k * sh + 5) if k else 0, w=6 if k else 6,
                   h=8 if k else 12, rim_mat='marble', fill='void' if k else 'wood')
            td.add(1, 'arch', uc=centres((2 - 2 * e) * 16, 2, 4), v0=k * sh + 5, w=3, h=8, rim_mat='marble')
        box(sc, oi + e, oj + j0, 2 - 2 * e, j1 - j0, 3 * sh, mat='brick', top='stone', deco=td, seed=seed + 4, quoins='marble',
            lit=0.74, shade=0.38)
        parapet(sc, oi + e, oj + j0, 2 - 2 * e, j1 - j0, 3 * sh, 5, mat='marble', merlon=2, t=0.07, seed=seed + 5, lit=0.84,
                shade=0.46)
    # the quay: its paving, its kerb with mooring posts at the +i edge
    box(sc, oi + ib, oj + t0, 2 - e - ib, t1 - t0, 1, mat='stone', top='stone', cornice=False, plinth=False, corner=False,
        seed=seed + 6, top_light=0.6, top_grain=0.05)
    box(sc, oi + 2 - e - 0.09, oj + t0, 0.09, t1 - t0, 5, mat='marble', top='marble', seed=seed + 7, corner=False, lit=0.84,
        shade=0.46, deco=Deco().add(0, 'line', v=4, light=1, shadow=0))
    for pj in (t0 + 0.3, t1 - 0.3):
        cylinder(sc, oi + 1.86, oj + pj, 0.05, 5, 4, mat='wood', top_mat='wood', seed=seed + 8)
    for q, (pi, pj) in enumerate(((1.62, 0.9), (1.66, 1.12), (1.62, 2.1), (1.7, 1.9))):
        goods(sc, oi + pi, oj + pj, ('sack', 'crate', 'bolts', 'sack')[q], seed + 20 + q)
    # the crane beam out of the loggia's top, its rope, the hook and a bale
    slab(sc, oi + ib - 0.2, oj + 1.48, 0.62, 0.06, 2, z0=2 * sh - 1, seed=seed + 9, lit=0.6, shade=0.3)
    slab(sc, oi + 1.68, oj + 1.495, 0.03, 0.03, 15, z0=2 * sh - 16, mat='dark', seed=seed + 10)
    slab(sc, oi + 1.6, oj + 1.44, 0.18, 0.14, 5, z0=14, mat='cloth', seed=seed + 11, lit=0.7, shade=0.36,
         deco=Deco().add(0, 'line', v=2.5, light=0, shadow=1))


def bath_house(sc, oi, oj, seed=1261):
    """2 x 2: a bath-house: a low whitewashed block with small round windows, a big dome and three small
    ones on its flat roof, their shells pierced with glazed oculi, the furnace's brick chimney at the back,
    a stone bench and water jars by the door."""
    e, H = 0.06, 24
    d = Deco()
    d.add(1, 'archdoor', uc=19, v0=0, w=7, h=14, fill='wood', rim_mat='marble')
    d.add(1, 'oculus', uc=[6, 30], v0=14, w=3)
    d.add(2, 'oculus', uc=centres((2 - 2 * e) * 16, 3, 3), v0=14, w=3)
    d.add(0, 'line', v=H - 3, light=1, shadow=1)
    box(sc, oi + e, oj + e, 2 - 2 * e, 2 - 2 * e, H, mat='plaster', top='plaster', deco=d, seed=seed, lit=0.8, shade=0.42,
        top_light=0.7)
    parapet(sc, oi + e, oj + e, 2 - 2 * e, 2 - 2 * e, H, 2, mat='plaster', t=0.05, seed=seed + 1)
    cylinder(sc, oi + 1.08, oj + 0.98, 0.5, H, 5, mat='plaster', top_mat='plaster', seed=seed + 2, lo=0.3, hi=0.95,
             bands=((4, 5, 'light'),))
    pr = dome(sc, oi + 1.08, oj + 0.98, 0.52, H + 5, mat='plaster', squash=1.15, lo=0.06, hi=0.95, grain_amt=0.02)
    oculi(pr, oi + 1.08, oj + 0.98, H + 5, 0.52, 1.15, n=6, rings=(0.3, 0.62), size=0.09)
    for q, (pi, pj, r) in enumerate(((0.42, 0.44, 0.28), (0.4, 1.56, 0.27), (1.6, 1.62, 0.28))):
        cylinder(sc, oi + pi, oj + pj, r - 0.02, H, 3, mat='plaster', top_mat='plaster', seed=seed + 20 + q, lo=0.3, hi=0.95)
        pr = dome(sc, oi + pi, oj + pj, r, H + 3, mat='plaster', squash=1.15, lo=0.06, hi=0.95, grain_amt=0.02)
        oculi(pr, oi + pi, oj + pj, H + 3, r, 1.15, n=5, rings=(0.42,), size=0.12)
    box(sc, oi + 1.62, oj + 0.18, 0.2, 0.2, 22, z0=H, mat='brick', top='dark', seed=seed + 3, lit=0.74, shade=0.38)
    slab(sc, oi + 0.2, oj + 1.84, 0.42, 0.1, 3, mat='marble', seed=seed + 4, lit=0.84, shade=0.46)
    for pi in (1.68, 1.82):
        cylinder(sc, oi + pi, oj + 1.86, 0.06, 0, 6, mat='terracotta', top_mat='terracotta', seed=seed + 5, rim=False)


def pigeon_house(sc, oi, oj, seed=1271):
    """2 x 2: a tall narrow brick house: three storeys of brick with stone string courses and quoins, a
    timber-framed top storey, a lead gable roof to +j, a pigeon loft on its ridge (rows of holes and
    perches, a little tiled roof, pigeons); a stone lean-to beside it on -i."""
    e, ia, sh = 0.06, 0.62, 18
    ad = Deco().add(1, 'archdoor', uc=centres((ia - e) * 16, 1), v0=0, w=5, h=12, fill='wood')
    box(sc, oi + e, oj + e, ia - e, 2 - 2 * e, 16, mat='stone', top='stone', deco=ad, seed=seed, courses=3, lit=0.72, shade=0.36)
    shed_roof(sc, oi + e - 0.02, oj + e - 0.02, ia - e + 0.02, 2 - 2 * e + 0.04, 16, 6, toward='-i', mat='terracotta',
              seed=seed + 1)
    W, D = 2 - e - ia, 2 - 2 * e
    for k in range(3):
        d = deco_of([(0, 'band', dict(v0=sh - 2, v1=sh, mat='stone', mortar=False))])
        if k == 0:
            d.add(1, 'archdoor', uc=W * 8, v0=0, w=6, h=13, fill='wood', rim_mat='stone')
            d.add(2, 'grille', uc=centres(D * 16, 2, 4), v0=6, w=3, h=5, grille_mat='dark')
        else:
            d.add(1, 'arch', uc=centres(W * 16, 2, 3), v0=5, w=3, h=8, rim_mat='stone')
            d.add(2, 'arch', uc=centres(D * 16, 3, 3), v0=5, w=3, h=8, rim_mat='stone')
        box(sc, oi + ia, oj + e, W, D, sh, z0=k * sh, mat='brick', top='brick', deco=d, seed=seed + 2 + k, quoins='stone',
            lit=0.74, shade=0.38, plinth=(k == 0))
    t = Deco()
    t.add(0, 'paint', fn=timber_fn(sh, 6, seed + 9), mat='wood', light=lambda f: np.where(f == 1, 0.5, 0.26), steps=0)
    t.add(1, 'shutter', uc=W * 8, v0=6, w=3, h=7, shutter_mat='red')
    t.add(2, 'shutter', uc=centres(D * 16, 2, 4), v0=6, w=3, h=7, shutter_mat='red')
    box(sc, oi + ia, oj + e, W, D, sh, z0=3 * sh, mat='plaster', top='plaster', deco=t, seed=seed + 6, lit=0.78, shade=0.4)
    zr = 4 * sh
    gable_roof(sc, oi + ia - 0.03, oj + e - 0.03, W + 0.06, D + 0.06, zr, 9, along='j', mat='houselead', overhang=0.0,
               pattern='sheet', seed=seed + 7, gable_mat='plaster')
    # the pigeon loft astride the ridge near the back
    ci = ia + W / 2
    holes = Deco()
    for f in (1, 2):
        holes.add(f, 'arch', uc=[1.8, 4.2, 6.6], v0=2, w=1.6, h=2.4, sill=False, rim=0)
        holes.add(f, 'line', v=1.2, light=2, shadow=0)
    box(sc, oi + ci - 0.25, oj + 0.36, 0.5, 0.5, 7, z0=zr + 4, mat='wood', top='wood', deco=holes, seed=seed + 8,
        cornice=False, plinth=False, lit=0.7, shade=0.36)
    hip_roof(sc, oi + ci - 0.28, oj + 0.33, 0.56, 0.56, zr + 11, 4, mat='terracotta', overhang=0.0, seed=seed + 10)
    birds(sc, [(oi + ci, oj + 1.2, zr + 9), (oi + ci, oj + 1.55, zr + 7.5), (oi + ci + 0.1, oj + 0.9, zr + 15.5)])


HOUSE_SPECS = {
    # 1 x 1
    'h11a': (1, 1, dict(storeys=2, wall='ochre', roof='hip', shutter='blue', doors=(1,), vine=(1, 0.75))),
    'h11b': (1, 1, dict(storeys=3, wall='plaster', ground='stone', roof='gable_j', roof_mat='lead', win='arch',
                        doors=(2,), balcony=(1, 2), courses=4)),
    'h11c': (1, 1, dict(storeys=4, wall='stone', bands=True, tower=True, roof='hip', roof_mat='lead', win=('arch', 'square'),
                        doors=(1,), quoins='brick', courses=4)),
    'h11d': (1, 1, dict(storeys=2, wall='pink', roof='hip', shop=1, awning=('cloth', 'red'), shutter='green',
                        goods=('jar', 'basket', 'crate'), doors=(2,))),
    'h11e': (1, 1, dict(storeys=3, wall='stone', bands=True, roof='terrace', win='arch', doors=(2,), trim='marble', courses=4,
                        plants=False, furniture=('chimney', 'jars'))),
    'h11f': (1, 1, dict(storeys=3, wall='plaster', ground='stone', jetty=True, timber=True, roof='gable_i', shutter='green',
                        doors=(1,), courses=4)),
    'h11g': (1, 1, dict(storeys=2, wall='ochre', ground='brick', roof='hip', roof_mat='copper', win='bifora', doors=(1, 2),
                        trim='marble', pitch=(16,))),
    'h11h': (1, 1, dict(storeys=3, wall='plaster', roof='shed_j', win='grille', shutter='red', doors=(1,), vine=(2, 0.3),
                        balcony=(2, 1))),
    # 2 x 1
    'h21a': (2, 1, dict(storeys=2, wall='ochre', roof='gable_i', shutter='blue', doors=(1,), vine=(1, 0.2))),
    'h21b': (2, 1, dict(storeys=3, wall='plaster', ground='stone', roof='hip', roof_mat='lead', balcony=(1, 1),
                        shutter='green', doors=(1,), courses=4)),
    'h21c': (2, 1, dict(storeys=2, wall='ochre', roof='hip', shop=1, awning=('cloth', 'blue'), goods=('bolts', 'crate', 'basket'),
                        doors=(2,), shutter='red')),
    'h21d': (2, 1, dict(storeys=3, wall='brick', bands=True, roof='terrace', pergola=True, win='arch', trim='stone',
                        doors=(1,))),
    'h21e': (2, 1, dict(storeys=2, wall='plaster', ground='stone', jetty=True, timber=True, roof='gable_j', doors=(1,),
                        shutter='blue', courses=4)),
    'h21f': (2, 1, dict(storeys=3, wall='pink', arcade=1, roof='hip', win='bifora', trim='marble', goods=('jar', 'sack'),
                        doors=(2,), pitch=(14,))),
    # 1 x 2
    'h12a': (1, 2, dict(storeys=2, wall='plaster', roof='gable_j', shutter='green', doors=(2,), vine=(2, 0.7))),
    'h12b': (1, 2, dict(storeys=3, wall='ochre', ground='stone', roof='hip', balcony=(2, 1), shutter='blue', doors=(2,),
                        courses=4)),
    'h12c': (1, 2, dict(storeys=2, wall='plaster', roof='hip', shop=2, awning=('cloth', 'green'), goods=('basket', 'jar', 'sack'),
                        doors=(1,), shutter='blue')),
    'h12d': (1, 2, dict(storeys=3, wall='stone', bands=True, roof='terrace', merlon=2, win='arch', doors=(2,), courses=4,
                        trim='marble', plants=False, furniture=('laundry',))),
    'h12e': (1, 2, dict(storeys=2, wall='ochre', ground='stone', jetty=True, timber=True, roof='gable_i', roof_mat='lead',
                        doors=(2,), shutter='red', courses=4)),
    'h12f': (1, 2, dict(storeys=3, wall='pink', roof='hip', roof_mat='copper', loggia=2, trim='marble', win='bifora',
                        doors=(2,), pitch=(14,))),
    # 2 x 2
    'h22b': (2, 2, dict(storeys=3, wall='ochre', ground='stone', roof='hip', loggia=1, trim='marble', win=('shutter', 'arch'),
                        shutter='blue', doors=(1, 2), courses=4)),
    'h22c': (2, 2, dict(storeys=3, wall='brick', bands=True, roof='terrace', pergola=True, arcade=2, trim='stone', win='arch',
                        goods=('jar', 'crate', 'basket'), doors=(1,))),
    'h22d': (2, 2, dict(storeys=4, wall='plaster', ground='stone', jetty=True, timber=True, roof='gable_i', roof_mat='lead',
                        balcony=(1, 2), shutter='green', doors=(1, 2), courses=4)),
    # 3 x 1 and 1 x 3: shop rows
    'h31a': (3, 1, dict(storeys=2, wall='ochre', roof='hip', arcade=1, goods=('jar', 'basket', 'crate', 'sack'), doors=(2,),
                        shutter='blue')),
    'h31b': (3, 1, dict(storeys=2, wall='plaster', roof='gable_i', shop=1, awning=('cloth', 'red'), shutter='green',
                        goods=('bolts', 'basket', 'jar', 'crate'), doors=(2,), ground_win='shop')),
    'h31c': (3, 1, dict(storeys=3, wall='stone', bands=True, roof='terrace', arcade=1, win='arch', trim='marble',
                        goods=('sack', 'jar', 'crate'), courses=4, doors=(2,), plants=False, furniture=('laundry', 'jars'))),
    'h13a': (1, 3, dict(storeys=2, wall='ochre', roof='hip', arcade=2, goods=('jar', 'basket', 'crate', 'sack'), doors=(1,),
                        shutter='red')),
    'h13b': (1, 3, dict(storeys=2, wall='pink', roof='gable_j', shop=2, awning=('cloth', 'blue'), shutter='blue',
                        goods=('basket', 'bolts', 'jar', 'crate'), doors=(1,), ground_win='shop')),
    'h13c': (1, 3, dict(storeys=3, wall='stone', bands=True, roof='terrace', arcade=2, win='arch', trim='marble',
                        goods=('crate', 'sack', 'jar'), courses=4, doors=(1,), furniture=('chimney',))),
    # Italian merchant houses
    'h32a': (3, 2, dict(storeys=4, wall='pink', ground='stone', arcade=1, loggia=1, roof='terrace', merlon=2, trim='marble',
                        win='bifora', doors=(2,), pitch=(14,), goods=('bolts', 'crate', 'sack'), courses=4, hut=False,
                        plants=False, furniture=('kiosk', 'jars'))),
    'h32b': (3, 2, dict(storeys=3, wall='ochre', ground='stone', loggia=1, balcony=(2, 1), roof='hip', trim='marble',
                        win=('bifora', 'shutter'), shutter='green', doors=(1, 2), pitch=(13,), courses=4)),
    # the 2 x 3 houses are their own designs (not the 3 x 2 ones turned): a brick tower house with a
    # loggia under its lead roof, and a whitewashed house with its gable to the street and a balcony
    'h23a': (2, 3, dict(storeys=4, wall='brick', ground='stone', quoins='stone', loggia=2, roof='hip', roof_mat='lead',
                        trim='stone', win=('bifora', 'arch'), doors=(1, 2), pitch=(15,), courses=4, rise=12)),
    'h23b': (2, 3, dict(storeys=3, wall='plaster', ground='stone', balcony=(2, 1), roof='gable_j', roof_mat='terracotta',
                        win='shutter', shutter='blue', frieze='blue', vine=(1, 0.62), doors=(1, 2), courses=4, rise=13)),
}


def HOUSES():
    K = Kind
    out = []
    for n_, (name, (a, b, spec)) in enumerate(HOUSE_SPECS.items()):
        out.append(K(name, a, b, (lambda a_, b_, s_, sd: lambda sc, oi, oj, p: house(sc, oi, oj, a_, b_, s_, sd))(a, b, spec, 500 + 37 * n_)))
    out.append(K('h22a', 2, 2, lambda sc, oi, oj, p: courtyard_mansion(sc, oi, oj)))
    out += [
        K('warehouse', 3, 2, lambda sc, oi, oj, p: warehouse(sc, oi, oj, 'i')),
        K('warehouseJ', 2, 3, lambda sc, oi, oj, p: warehouse(sc, oi, oj, 'j', seed=731)),
        K('low11a', 1, 1, lambda sc, oi, oj, p: low_shed(sc, oi, oj)),
        K('low11b', 1, 1, lambda sc, oi, oj, p: low_corner(sc, oi, oj), plate=('stone', 'foliage', 'grass')),
        K('low11c', 1, 1, lambda sc, oi, oj, p: low_well(sc, oi, oj)),
        K('low21', 2, 1, lambda sc, oi, oj, p: low_wall(sc, oi, oj, 'i'), plate=('stone', 'foliage', 'grass')),
        K('low12', 1, 2, lambda sc, oi, oj, p: low_wall(sc, oi, oj, 'j', seed=851), plate=('stone', 'foliage', 'grass')),
        K('yard22', 2, 2, lambda sc, oi, oj, p: walled_garden(sc, oi, oj), plate=('stone', 'foliage', 'grass')),
    ]
    # the variety round: each its own design
    out += [
        K('h21g', 2, 1, lambda sc, oi, oj, p: tavern(sc, oi, oj)),
        K('h12g', 1, 2, lambda sc, oi, oj, p: icon_shop(sc, oi, oj)),
        K('h22e', 2, 2, lambda sc, oi, oj, p: bath_house(sc, oi, oj)),
        K('h22f', 2, 2, lambda sc, oi, oj, p: pigeon_house(sc, oi, oj)),
        K('h31d', 3, 1, lambda sc, oi, oj, p: stoa(sc, oi, oj, 'i')),
        K('h13d', 1, 3, lambda sc, oi, oj, p: market_hall(sc, oi, oj)),
        K('h32c', 3, 2, lambda sc, oi, oj, p: gable_house(sc, oi, oj)),
        K('h32d', 3, 2, lambda sc, oi, oj, p: tower_house(sc, oi, oj)),
        K('h32e', 3, 2, lambda sc, oi, oj, p: court_house(sc, oi, oj)),
        K('h23c', 2, 3, lambda sc, oi, oj, p: chapel_house(sc, oi, oj), plate=('stone', 'foliage', 'grass')),
        K('h23d', 2, 3, lambda sc, oi, oj, p: stepped_house(sc, oi, oj)),
        K('h23e', 2, 3, lambda sc, oi, oj, p: fondaco(sc, oi, oj)),
        K('low11d', 1, 1, lambda sc, oi, oj, p: cart_shed(sc, oi, oj)),
        K('low11e', 1, 1, lambda sc, oi, oj, p: woodpile_corner(sc, oi, oj)),
        K('low11f', 1, 1, lambda sc, oi, oj, p: dovecote_yard(sc, oi, oj), plate=('stone', 'foliage', 'grass')),
        K('low11g', 1, 1, lambda sc, oi, oj, p: oven_yard(sc, oi, oj)),
        K('low21b', 2, 1, lambda sc, oi, oj, p: vegetable_plot(sc, oi, oj), plate=('stone', 'foliage', 'grass')),
        K('low12b', 1, 2, lambda sc, oi, oj, p: vine_pergola(sc, oi, oj)),
        K('yard22b', 2, 2, lambda sc, oi, oj, p: cloister(sc, oi, oj)),
    ]
    order = ['h11a', 'h11b', 'h11c', 'h11d', 'h11e', 'h11f', 'h11g', 'h11h', 'h21a', 'h21b', 'h21c', 'h21d', 'h21e', 'h21f',
             'h21g', 'h12a', 'h12b', 'h12c', 'h12d', 'h12e', 'h12f', 'h12g', 'h22a', 'h22b', 'h22c', 'h22d', 'h22e', 'h22f',
             'h31a', 'h31b', 'h31c', 'h31d', 'h13a', 'h13b', 'h13c', 'h13d', 'h32a', 'h32b', 'h32c', 'h32d', 'h32e',
             'h23a', 'h23b', 'h23c', 'h23d', 'h23e', 'warehouse', 'warehouseJ', 'low11a', 'low11b', 'low11c', 'low11d',
             'low11e', 'low11f', 'low11g', 'low21', 'low21b', 'low12', 'low12b', 'yard22', 'yard22b']
    by = {k.name: k for k in out}
    assert sorted(by) == sorted(order) and len(order) == 61
    return [by[n_] for n_ in order]


NEW_KINDS = ('h32c', 'h32d', 'h32e', 'h23c', 'h23d', 'h23e', 'h22e', 'h22f', 'h21g', 'h12g', 'h31d', 'h13d', 'low11d', 'low11e',
             'low11f', 'low11g', 'low21b', 'low12b', 'yard22b')   # the variety round's kinds (their own preview sheet)


def catalogue_names():
    """The kinds of the engine's catalogue (BUILDINGS in src/systems/world/buildings.ts), with their footprints."""
    import re
    src = (ROOT / 'src' / 'systems' / 'world' / 'buildings.ts').read_text(encoding='utf-8')
    body = src[src.index('export const BUILDINGS = {'):]
    body = body[:body.index('} as const')]
    return {m.group(1): (int(m.group(2)), int(m.group(3))) for m in re.finditer(r'^\s+(\w+): [LH]\((\d+), (\d+),', body, re.M)}


def CATALOGUE():
    return LANDMARKS() + HOUSES()


# ================================================================================================
# Building, checking, writing
# ================================================================================================
LOW_TOP = 24          # the low pieces: the whole sprite at most this high above the ground (px)


def pedestal_region(h, w, a=2, b=2):
    """The pixels of a 2 x 2 frame (h x w, bottom-aligned) strictly below the front edges of the
    pedestal block's top (PEDESTAL_INSET, HERCULES_TOP): its front faces and its steps."""
    ins, z = PEDESTAL_INSET, HERCULES_TOP
    ys, xs = np.mgrid[0:h, 0:w]
    xc, yc = xs + 0.5, ys + 0.5
    i0, i1, j0, j1 = ins, a - ins, ins, b - ins
    xl, xf, xr = (i0 - j1) * 16 + 16 * b, (i1 - j1) * 16 + 16 * b, (i1 - j0) * 16 + 16 * b
    gx_left = (xc - 16 * b) / 16 + j1                 # the +j edge of the top (gy = j1)
    y_left = h - (a + b - gx_left - j1) * 8 - z
    gy_right = i1 - (xc - 16 * b) / 16                # the +i edge of the top (gx = i1)
    y_right = h - (a + b - i1 - gy_right) * 8 - z
    yedge = np.where(xc <= xf, y_left, y_right)
    return np.where((xc > xl) & (xc < xr), yc > yedge + 0.5, True)


def pedestal_mismatch(frames):
    """Pixels where the hercules frame differs from the empty pedestal's below the pedestal's top."""
    if 'hercules' not in frames or 'pedestal' not in frames:
        return 0
    hp, wp = frames['pedestal'].shape[:2]
    hh = frames['hercules'].shape[0]
    reg = pedestal_region(hp, wp)
    a = frames['hercules'][hh - hp:]
    b = frames['pedestal']
    return int((np.any(a != b, axis=-1) & reg).sum())


def build(kinds):
    """Every kind in both banks: {bank: {name: RGBA array}}, the problems found, per-kind facts and
    warnings."""
    frames = {b: {} for b in BANKS}
    problems, facts, warnings = [], {}, []
    for k in kinds:
        fr = render_kind(k)
        shapes = {fr[b].shape for b in BANKS}
        if len(shapes) != 1:
            problems.append(f'{k.name}: the banks differ in size {shapes}')
        worst = -99.0
        cover = 1.0
        for b in BANKS:
            frames[b][k.name] = fr[b]
            pr, w = check_frame(k.name, k.a, k.b, fr[b])
            problems += [f'{b} {p}' for p in pr]
            worst = max(worst, w)
            cover = min(cover, footprint_cover(k.a, k.b, fr[b]))
        h = fr['current'].shape[0]
        if cover < 0.97:
            problems.append(f'{k.name}: hides only {cover:.1%} of its footprint')
        # the footprint's edges: something at least EDGE_MIN px high right at every edge
        prof = edge_profile(k.scene, k.a, k.b)
        gprof = edge_profile(k.scene, k.a, k.b, ground_only=True)
        del k.scene
        for s_ in EDGES:
            p_ = prof[s_]
            if (p_ < EDGE_MIN).any():
                problems.append(f'{k.name}: {s_} edge under {EDGE_MIN:.0f} px on {(p_ < EDGE_MIN).mean():.0%} of it '
                                f'(lowest {p_.min():.1f} px)')
            g_ = gprof[s_]
            if not (p_ < EDGE_MIN).any() and (g_ < EDGE_MIN).any():
                warnings.append(f'{k.name}: {s_} edge open at the foot on {(g_ < EDGE_MIN).mean():.0%} of it '
                                f'(nothing standing on the ground there: an arch, an arcade, a jetty)')
        zt = h - 8 * (k.a + k.b) - 2          # the top above the ground (z px)
        tgt = LANDMARK_TOPS.get(k.name)
        if tgt and not (tgt[0] <= zt <= tgt[1]):
            problems.append(f'{k.name}: top z {zt} outside the target {tgt}')
        if k.name.startswith('low') and zt > LOW_TOP:
            problems.append(f'{k.name}: higher than {LOW_TOP} px')
        facts[k.name] = dict(a=k.a, b=k.b, w=fr['current'].shape[1], h=h, overhang=worst, cover=cover, z=zt,
                             edges={s_: float(prof[s_].min()) for s_ in EDGES},
                             foot={s_: float(gprof[s_].min()) for s_ in EDGES})
    for b in BANKS:
        n = pedestal_mismatch(frames[b])
        if n:
            problems.append(f'{b}: the hercules frame differs from the empty pedestal below its top in {n} px')
    return frames, problems, facts, warnings


def palette_audit(atlas, bank):
    """The atlas's opaque pixels against the bank's colours: the share outside (must be 0), alpha
    other than 0 / 255, and for VIBRANT the share drawn in colours of its own Constantinople atlas."""
    cols = bank_colours(bank)[0]
    px = atlas.reshape(-1, 4)
    op = px[px[:, 3] > 0]
    partial = int(((px[:, 3] > 0) & (px[:, 3] < 255)).sum())
    uniq, inv, counts = np.unique(op[:, :3], axis=0, return_inverse=True, return_counts=True)
    outside = [(rgbhex(tuple(int(v) for v in u)), int(c)) for u, c in zip(uniq, counts) if tuple(int(v) for v in u) not in cols]
    out = dict(pixels=int(len(op)), colours=int(len(uniq)), outside_px=sum(c for _, c in outside), outside=outside[:8],
               partial_alpha=partial)
    zone = manifest(bank)['zones'][ZONE]
    own = set(_opaque_colours(PUBLIC / BANKS[bank] / zone['image']))
    in_own = np.array([tuple(int(v) for v in u) in own for u in uniq])
    out['in_zone_atlas'] = float(counts[in_own].sum() / max(1, len(op)))
    return out


def atlases(frames):
    """Both banks' atlases on the same rects (packed on the CURRENT frames' sizes)."""
    rects, W, H = pack(frames['current'])
    return rects, W, H, {b: atlas_image(frames[b], rects, W, H) for b in BANKS}


def md5(data):
    return hashlib.md5(data).hexdigest()


# ================================================================================================
# Previews (scratch, outside the repository): contact sheets and a street of the city
# ================================================================================================
def label_font():
    from PIL import ImageFont
    return ImageFont.load_default()


def contact_sheet(frames, kinds, scale, max_w=2600):
    font = label_font()
    cells = []
    for k in kinds:
        im = Image.fromarray(frames[k.name], 'RGBA')
        im = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
        cells.append((im, f'{k.name} {k.a}x{k.b} {frames[k.name].shape[1]}x{frames[k.name].shape[0]}'))
    rows, row, x = [], [], 8
    for im, lab in cells:
        wcell = max(im.width, 6 * len(lab)) + 10
        if row and x + wcell > max_w:
            rows.append(row)
            row, x = [], 8
        row.append((im, lab, wcell))
        x += wcell
    rows.append(row)
    W = max(sum(c[2] for c in r) + 16 for r in rows)
    Hs = [max(c[0].height for c in r) + 22 for r in rows]
    sheet = Image.new('RGBA', (W, sum(Hs) + 8), (52, 44, 40, 255))
    d = ImageDraw.Draw(sheet)
    y = 4
    for r, H in zip(rows, Hs):
        x = 8
        for im, lab, wcell in r:
            sheet.alpha_composite(im, (x, y + H - 18 - im.height))
            d.text((x, y + H - 14), lab, fill=(255, 236, 200, 255), font=font)
            x += wcell
        y += H
    return sheet


def floor_frame(bank, fam, v):
    z = manifest(bank)['zones'][ZONE]['frames']
    names = sorted(n for n in z if n.startswith(f'floorArt_{fam}_') and n.endswith('_0'))
    return zone_frame(bank, names[v % len(names)])


def zampano_sprite():
    im = load_rgba(PUBLIC / 'sprites' / 'zampano.png')
    return im.crop((0, 0, 40, 40)), (20, 36)


def man_sprite(key='pilgrim'):
    j = json.loads((PUBLIC / 'sprites' / 'cast' / f'{key}.json').read_text(encoding='utf-8'))
    im = load_rgba(PUBLIC / 'sprites' / 'cast' / j['image'])
    x, y, w, h, ox, oy = j['frames']['idle'][0][0]
    return im.crop((x, y, x + w, y + h)), (j['anchor'][0] - ox, j['anchor'][1] - oy)


def street_layout(kinds):
    """A patch of the city for the previews: the great landmarks on a marble plaza at the back, then every
    house kind in rows along three cobbled streets (each row's fronts on its street, the kinds mixed in a
    fixed order), figures in the streets for scale."""
    N = 30
    houses = sorted((k for k in kinds if not k.landmark and not k.join),
                    key=lambda k: hashlib.md5(k.name.encode()).hexdigest())
    buildings = [('hagiaSophia', 0, 0), ('justinianColumn', 7, 1), ('milion', 7, 4), ('hagiaEirene', 10, 0),
                 ('church', 15, 1), ('church3', 18, 0), ('octagon', 22, 0), ('quadrigaGate', 26, 1)]
    j = 8
    left = list(houses)
    figures = []
    while left:
        row, x = [], 0
        for k in list(left):
            if x + k.a <= N:
                row.append(k)
                left.remove(k)
                x += k.a
        bmax = max(k.b for k in row)
        jf = j + bmax
        x = 0
        for k in row:
            buildings.append((k.name, x, jf - k.b))
            x += k.a
        figures += [('man' if not figures else 'zampano', 4.6 + 9 * (len(figures) % 3), jf + 1.2),
                    ('zampano', 9.4 + 11 * (len(figures) % 2), jf + 0.9)]
        j = jf + 2
    return dict(size=(N, j), marble=lambda i, jj: (i < 10 and jj < 7) or (i >= 10 and jj < 3),
                buildings=buildings, figures=figures + [('zampano', 8.4, 6.6)])


def street(frames, kinds, bank):
    """A patch of the city as the engine draws it: the floor, then every building cut into 16 px
    columns and every figure, sorted by depth (BUILDING_BACKOFF as src/systems/world/buildings.ts)."""
    STREET = street_layout(kinds)
    N, M = STREET['size']
    by = {k.name: k for k in kinds}
    top = 232
    W, H = (N + M) * 16, top + (N + M) * 8 + 8
    img = Image.new('RGBA', (W, H), (26, 22, 30, 255))
    ox = M * 16

    def scr(gx, gy):
        return ox + (gx - gy) * 16, top + (gx + gy) * 8
    for j in range(M):
        for i in range(N):
            fam = 'marble' if STREET['marble'](i, j) else 'cobble'
            t, _ = floor_frame(bank, fam, (i * 7 + j * 3) % 4)
            x, y = scr(i, j)
            img.alpha_composite(t, (int(x) - 16, int(y)))
    items = []
    for (name, i0, j0) in STREET['buildings']:
        k = by[name]
        arr = frames[name]
        h, w = arr.shape[:2]
        fx, fy = i0 + k.a, j0 + k.b
        n = k.a + k.b
        for c in range(n):
            x0 = 0 if c == 0 else 16 * c
            x1 = w if c == n - 1 else 16 * (c + 1)
            cm = 16 * (c - k.a) + 8
            front = (fx + cm / 16, fy) if cm < 0 else (fx, fy - cm / 16)
            t = (cm + 16 * k.a) / 16
            back = (i0, fy - t) if t < k.b else (i0 + (t - k.b), j0)
            depth = front[0] + front[1] - (back[0] + back[1])
            off = math.floor((min(0.75, depth / 2) / 2) * 16) / 16
            key = (front[0] - off) + (front[1] - off)
            ax, ay = scr(fx, fy)
            piece = Image.fromarray(np.ascontiguousarray(arr[:, x0:x1]), 'RGBA')
            items.append((key, 0, piece, (int(ax - 16 * k.a + x0), int(ay - h))))
    zs, za = zampano_sprite()
    ms, ma = man_sprite()
    for (who, gx, gy) in STREET['figures']:
        sp, an = (zs, za) if who == 'zampano' else (ms, ma)
        x, y = scr(gx, gy)
        items.append((gx + gy, 1, sp, (int(round(x - an[0])), int(round(y - an[1])))))
    for _, _, sp, pos in sorted(items, key=lambda t: (t[0], t[1])):
        img.alpha_composite(sp, pos)
    return img


def previews(frames, kinds, out_dir):
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    written = []
    for bank in BANKS:
        for s in (2, 3):
            p = out / f'contact_{bank}_x{s}.png'
            contact_sheet(frames[bank], kinds, s).save(p)
            written.append(p)
        p = out / f'landmarks_{bank}_x3.png'
        contact_sheet(frames[bank], [k for k in kinds if k.landmark], 3, max_w=2400).save(p)
        written.append(p)
        p = out / f'new_kinds_{bank}_x3.png'
        contact_sheet(frames[bank], [k for k in kinds if k.name in NEW_KINDS], 3, max_w=2400).save(p)
        written.append(p)
        st = street(frames[bank], kinds, bank)
        for s in (1, 3):
            p = out / f'street_{bank}_x{s}.png'
            st.resize((st.width * s, st.height * s), Image.NEAREST).save(p)
            written.append(p)
    return written


# ================================================================================================
def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[1])
    ap.add_argument('--check', action='store_true', help='build twice, compare with the repository, write nothing')
    ap.add_argument('--dry-run', action='store_true', help='build and report, write nothing in the repository')
    ap.add_argument('--preview', metavar='DIR', help='also write contact sheets and a street to DIR')
    args = ap.parse_args(argv)

    bad = ramp_report()
    if bad:
        print('ramp colours outside the banks (snapped):', bad)
    kinds = CATALOGUE()
    frames, problems, facts, warnings = build(kinds)
    # the frame names are the engine catalogue's kinds, with the same footprints
    cat = catalogue_names()
    mine = {k.name: (k.a, k.b) for k in kinds}
    for n_ in sorted(set(cat) ^ set(mine)):
        problems.append(f'{n_}: {"in BUILDINGS but not drawn" if n_ in cat else "drawn but not in BUILDINGS"}')
    for n_ in sorted(set(cat) & set(mine)):
        if cat[n_] != mine[n_]:
            problems.append(f'{n_}: footprint {mine[n_]} but BUILDINGS says {cat[n_]}')
    print(f'names = BUILDINGS (src/systems/world/buildings.ts): {"yes" if set(cat) == set(mine) else "NO"}, '
          f'{len(cat)} kinds')
    rects, W, H, imgs = atlases(frames)
    order = [k.name for k in kinds]
    by = {k.name: k for k in kinds}
    entry = buildings_entry(order, rects, by)
    pngs = {b: png_bytes(imgs[b]) for b in BANKS}

    print(f'{len(kinds)} kinds, atlas {W} x {H} (both banks, the same rects)')
    print('  kind             a x b  w x h      top z  overhang  cover   lowest edge height (z px) +j +i -j -i')
    for n in order:
        f = facts[n]
        e = f['edges']
        print(f"  {n:16s} {f['a']}x{f['b']}  {f['w']:3d} x {f['h']:3d}  z {f['z']:3d}  {f['overhang']:+.2f}  {f['cover']:.3f}  "
              f"edges {e['+j']:5.1f} {e['+i']:5.1f} {e['-j']:5.1f} {e['-i']:5.1f}")
    low = [n for n in order if min(facts[n]['edges'].values()) < EDGE_MIN]
    print(f'edge check (at least {EDGE_MIN:.0f} px of solid along every edge of the footprint, {R} samples a tile): '
          f'{len(order) - len(low)} of {len(order)} kinds pass' + (f'; failing: {", ".join(low)}' if low else ''))
    for b in BANKS:
        n = pedestal_mismatch(frames[b])
        print(f'hercules = pedestal below the pedestal top ({b}): {"yes" if not n else f"NO, {n} px differ"}')
    for w_ in warnings:
        print('warning', w_)
    for b in BANKS:
        au = palette_audit(imgs[b], b)
        share = au['outside_px'] / max(1, au['pixels'])
        print(f"palette {b}: {au['pixels']} opaque px, {au['colours']} colours, outside the bank {au['outside_px']} px "
              f"({share:.4%}), partial alpha {au['partial_alpha']} px, in the zone's own atlas colours {au['in_zone_atlas']:.1%}")
        if au['outside_px'] or au['partial_alpha']:
            problems.append(f'{b}: {au["outside_px"]} px outside the bank, {au["partial_alpha"]} px of partial alpha {au["outside"]}')
        print(f'  {BANKS[b]}/{ATLAS_NAME} md5 {md5(pngs[b])}')
    for p in problems:
        print('PROBLEM', p)

    if args.check:
        frames2, _, _, _ = build(CATALOGUE())
        _, _, _, imgs2 = atlases(frames2)
        same = all(png_bytes(imgs2[b]) == pngs[b] for b in BANKS)
        print('determinism (two builds):', 'byte-identical' if same else 'DIFFERENT')
        repo_same = True
        for b in BANKS:
            path = PUBLIC / BANKS[b] / ATLAS_NAME
            on_disk = path.read_bytes() if path.exists() else b''
            raw = (PUBLIC / BANKS[b] / 'manifest.json').read_bytes().decode('utf-8')
            m_ok = manifest_with_buildings(raw, entry) == raw
            print(f'  {b}: atlas {"= repository" if on_disk == pngs[b] else "DIFFERS from the repository"}, '
                  f'manifest entry {"= repository" if m_ok else "DIFFERS from the repository"}')
            repo_same &= (on_disk == pngs[b]) and m_ok
        if args.preview:
            for p in previews(frames, kinds, args.preview):
                print('preview', p)
        return 0 if (same and repo_same and not problems) else 1

    if args.preview:
        for p in previews(frames, kinds, args.preview):
            print('preview', p)
    if problems:
        print('not written: fix the problems first')
        return 1
    if args.dry_run:
        return 0
    for b in BANKS:
        (PUBLIC / BANKS[b] / ATLAS_NAME).write_bytes(pngs[b])
        mp = PUBLIC / BANKS[b] / 'manifest.json'
        raw = mp.read_bytes().decode('utf-8')
        mp.write_bytes(manifest_with_buildings(raw, entry).encode('utf-8'))
        print('wrote', PUBLIC / BANKS[b] / ATLAS_NAME, 'and the "buildings" entry of', mp)
    return 0


if __name__ == '__main__':
    sys.exit(main())
