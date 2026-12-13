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
on landmarks. Delivered sprites are reused where a figure is needed (the Hippodrome horses, the statue).
Deterministic: no clock, no unseeded randomness; two runs write byte-identical PNGs.

Usage (from the repository root):
  python3 -I scripts/city_art.py                  write the two atlases and the two manifest entries
  python3 -I scripts/city_art.py --check          build twice (determinism) and compare with the repo;
                                                  writes nothing, exits 1 on a difference
  python3 -I scripts/city_art.py --preview DIR    also write contact sheets and a street composite to DIR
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
        'vibrant': ['#5d4930', '#8a7663', '#a8a297', '#cecdc4', '#ddd9c5', '#ebe3bf', '#efe7cb', '#f1e8ce', '#f0f7f4']},
    'ochre': {   # yellow-ochre render
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#cb973d', '#d9a643', '#e2b453', '#edc667', '#f3d37b'],
        'vibrant': ['#392513', '#6b421e', '#9a623b', '#ac7946', '#c49842', '#d2a44e', '#dab265', '#e3c583', '#f0ddaa']},
    'pink': {    # rose render (vibrant), a warmer gold (current)
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#c49d59', '#d0a85a', '#dab462', '#e5c77f', '#f3d682'],
        'vibrant': ['#3d2521', '#6a3f31', '#a05d47', '#c0a49d', '#d1a29a', '#d8aea4', '#e4cabd', '#ecb5a0', '#e6cec3']},
    'brick': {   # the red brick courses of the walls and churches
        'current': ['#392513', '#5d3a1b', '#6f451f', '#764a25', '#895424', '#b48035', '#c6923c'],
        'vibrant': ['#3b201f', '#5b332b', '#83382f', '#954033', '#a54e41', '#bf6345', '#d36743']},
    'terracotta': {  # roof tiles
        'current': ['#392513', '#5d3a1b', '#764a25', '#895424', '#b48035', '#c6923c', '#d4a041', '#e2b453'],
        'vibrant': ['#392513', '#7d362e', '#954033', '#b14c39', '#bf6345', '#d36743', '#db7650', '#e6ae92']},
    'lead': {    # lead sheet roofs and domes
        'current': ['#17354c', '#224a5e', '#2a4958', '#2a647a', '#57818c', '#8bb3ba', '#b7caba'],
        'vibrant': ['#233643', '#35454f', '#44505d', '#596677', '#6d899c', '#97afbf', '#aeb6c2', '#d1dee1']},
    'copper': {  # verdigris domes
        'current': ['#17354c', '#224a5e', '#2a647a', '#318d8f', '#57818c', '#81e2d0', '#b7caba'],
        'vibrant': ['#042c23', '#2a6a56', '#3b7a63', '#3b8970', '#5d9c7e', '#6ba282', '#9bb8b1', '#b6c59c']},
    'marble': {  # white marble
        'current': ['#6b421e', '#895424', '#c39950', '#e5c77f', '#f4d787', '#f9e296', '#fdeaab', '#fff0ba', '#fff5ba'],
        'vibrant': ['#6d7a85', '#8a7663', '#a89b8d', '#c6c1b6', '#d7d6ce', '#ebe3bf', '#efe7cb', '#f1e8ce', '#f0f7f4']},
    'porphyry': {
        'current': ['#211b2b', '#502345', '#502345', '#9d4879', '#9d4879', '#dd9bb8'],
        'vibrant': ['#211b2b', '#3e2838', '#633246', '#79395e', '#8d3f73', '#b86f95', '#d69eba']},
    'granite': {  # the obelisk's pink granite
        'current': ['#392513', '#6b421e', '#895424', '#b48035', '#d0a85a', '#e5c77f', '#f3d682'],
        'vibrant': ['#3d2521', '#6a3f31', '#a05d47', '#b86f49', '#d1a29a', '#d8aea4', '#ecb5a0']},
    'gilt': {
        'current': ['#6b421e', '#8e552b', '#d29a42', '#f5bb54', '#ffe8a6'],
        'vibrant': ['#6b421e', '#8e552b', '#c3833e', '#d29a42', '#f5bb54', '#ffe8a6']},
    'bronze': {
        'current': ['#392513', '#5d3a1b', '#6b421e', '#8e552b', '#b48035', '#d29a42', '#f5bb54'],
        'vibrant': ['#2f241f', '#4c3222', '#6c482b', '#865633', '#9b6634', '#c3833e', '#d29a42', '#f5bb54']},
    'patina': {  # bronze gone green (the Serpent Column)
        'current': ['#17354c', '#224a5e', '#2a647a', '#318d8f', '#81e2d0'],
        'vibrant': ['#073a2b', '#2a6a56', '#3b8970', '#6ba282', '#b6c59c']},
    'wood': {
        'current': ['#392513', '#613e27', '#764a25', '#8e552b', '#b48035', '#c6923c'],
        'vibrant': ['#392513', '#4c3222', '#5a3925', '#865633', '#a77d55', '#d1b588']},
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
        'vibrant': ['#2a4229', '#3b6551', '#3b8c72', '#a5bd96']},
    'cloth': {   # the pale stripes of awnings
        'current': ['#c39950', '#f4d787', '#fdeaab', '#fff0ba'],
        'vibrant': ['#c5a96b', '#e6cc8a', '#f0e1b8', '#f2e0b0']},
    'foliage': {
        'current': ['#392513', '#3a431c', '#8f9a41', '#c7bd63'],
        'vibrant': ['#2a4229', '#3a4435', '#3b6551', '#3b8c72', '#6ba282', '#a5bd96']},
    'cypress': {
        'current': ['#392513', '#3a431c', '#8f9a41', '#c7bd63'],
        'vibrant': ['#243526', '#2b4329', '#3a4d3c', '#3b6551', '#3b8970']},
    'fire': {
        'current': ['#895424', '#d29a42', '#f5bb54', '#fff0a0', '#fff5ba'],
        'vibrant': ['#8f3d32', '#d36743', '#f5bb54', '#ffe8a6', '#f2f1c4']},
    'void': {    # inside an opening: ink at the head, dark brown below
        'current': ['#211b2b', '#392513', '#5d3a1b'],
        'vibrant': ['#211b2b', '#392513', '#4c3222']},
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

    # -- building the solid ------------------------------------------------------------------
    def add(self, top, paint, bot=0.0, tag=None):
        """top: heights over the grid (< 0: none); bot: the solid's underside."""
        top = np.asarray(top, float)
        bot = np.broadcast_to(np.asarray(bot, float), top.shape)
        here = (top >= 0) & (top > bot)
        prim = dict(paint=paint, top=np.where(here, top, -np.inf), bot=np.where(here, bot, np.inf), tag=tag)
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
        self.overlays.append((sprite_by_bank, gx, gy, z, anchor))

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
                 corner=True, quoins=None, top_light=None):
    """Paint function for a box's walls and its flat top."""
    def paint(cv, sel):
        ctx = cv.ctx
        f = ctx['face']
        u, v = face_uv(ctx, i0, j0, w, d)
        v = v - z0
        L = lambert(ctx)
        light = np.where(f == 1, lit, np.where(f == 2, shade, topl if top_light is None else top_light))
        mat_a = np.where(f == 0, MID[top], MID[mat]).astype(np.int32)
        steps = grain(ctx, grain_amt, seed=seed)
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
    def paint(cv, sel):
        ctx = cv.ctx
        L = lambert(ctx)
        f = ctx['face']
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
        if pattern in ('rows', 'sheet', 'checker'):
            steps = np.where(f > 0, grain(ctx, 0.06, seed), steps)
        if eave:
            steps = steps - ((ctx['z'] - z0) < 1.2) * 1.0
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


def parapet(sc, i0, j0, w, d, z0, height=3, mat='stone', merlon=0, t=0.09, seed=9, sides='all', period=None, lit=0.78, shade=0.38):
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
    p = wall_painter(i0, j0, w, d, mat=mat, top=mat, z0=z0, H=height, lit=lit, shade=shade, topl=0.86,
                     seed=seed, cornice=False, plinth=False, corner=False)
    return sc.add(top, p, bot=z0)


def dome_painter(ci, cj, r, z0, squash, mat, ribs=0, windows=0, win_band=(0.0, 0.16), cap=None, seed=13,
                 bands=4, grain_amt=0.03, rib_mat=None, lo=0.12, hi=0.98, piers=True):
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
        if ribs:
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
            p['paint'](cv, sel)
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
    def __init__(self, name, a, b, build, landmark=False, join=None, note=''):
        self.name, self.a, self.b, self.build, self.landmark, self.join, self.note = name, a, b, build, landmark, join, note


def render_kind(kind):
    """Returns {bank: RGBA array (h x w)} for one catalogue kind."""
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


def column(sc, ci, cj, r, z0, h, mat='marble', capital='marble', base=True, seed=101, **kw):
    """A column: a base, a shaft (a cylinder), a capital (a slightly wider block)."""
    if base:
        box(sc, ci - r * 1.5, cj - r * 1.5, r * 3, r * 3, 2, z0=z0, mat=mat, top=mat, cornice=False, plinth=False,
            corner=False, seed=seed, lit=0.8, shade=0.45)
    cylinder(sc, ci, cj, r, z0 + (2 if base else 0), h - (5 if base else 3), mat=mat, seed=seed + 1, rim=False, lo=0.25, hi=0.92, **kw)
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


def hagia_sophia(sc, oi, oj, primary):
    """6 x 6: the Great Church as it stood in 1204 (no minarets: they are Ottoman). The long axis
    runs along i; its west front (the narthex, nine doors) faces +i, the apse is behind at -i."""
    wall, roofm = 'ochre', 'lead'
    # the narthex: two storeys, nine doors, the Imperial Door in the middle
    nj0, nj1 = 0.85, 5.15
    nd = Deco()
    for k, uc in enumerate(centres((nj1 - nj0) * 16, 9, 2)):
        if k == 4:
            nd.add(2, 'archdoor', uc=uc, v0=0, w=6, h=17, fill='bronze', rim_mat='gilt')
        else:
            nd.add(2, 'archdoor', uc=uc, v0=0, w=4, h=11)
        nd.add(2, 'arch', uc=uc, v0=19, w=3, h=7)
    nd.add(1, 'arch', uc=6.5, v0=19, w=3, h=7)
    nd.add(0, 'line', v=16, light=1, shadow=1)
    for it in bands(0, 30, every=10, thick=2, start=11):
        nd.add(it[0], it[1], **it[2])
    box(sc, oi + 5.12, oj + nj0, 0.8, nj1 - nj0, 30, mat=wall, top=roofm, deco=nd, seed=31, courses=4, lit=0.74, shade=0.42, grain_amt=0.05)
    shed_roof(sc, oi + 5.08, oj + nj0 - 0.03, 0.86, nj1 - nj0 + 0.06, 30, 6, toward='+i', mat=roofm, pattern='sheet')
    # the body: aisles below, galleries above
    bd = Deco()
    for uc in centres(4.62 * 16, 11, 3):
        bd.add(1, 'arch', uc=uc, v0=5, w=4, h=11)
        bd.add(1, 'bifora', uc=uc, v0=27, w=6, h=11)
    for uc in centres(4.7 * 16, 5, 3):
        bd.add(2, 'arch', uc=uc, v0=5, w=4, h=11)
        bd.add(2, 'bifora', uc=uc, v0=27, w=6, h=11)
    bd.add(0, 'line', v=22, light=1, shadow=1)
    for it in bands(0, 44, every=11, thick=2, start=2):
        bd.add(it[0], it[1], **it[2])
    box(sc, oi + 0.5, oj + 0.62, 4.62, 4.76, 44, mat=wall, top=roofm, deco=bd, seed=33, courses=4, lit=0.74, shade=0.42, grain_amt=0.05)
    hip_roof(sc, oi + 0.5, oj + 0.62, 4.62, 4.76, 44, 8, mat=roofm, overhang=0.04, pattern='sheet')
    # the four great buttresses on the long sides, stepped, their tops sloping outward
    for (pi, pj, side) in [(1.0, E, '-j'), (3.85, E, '-j'), (1.0, 5.2, '+j'), (3.85, 5.2, '+j')]:
        pd = deco_of(bands(0, 96, every=11, thick=2, start=2))
        pd.add(0, 'slit', uc=[5.5, 12], v0=52, w=1, h=7)
        pd.add(0, 'arch', uc=8.5, v0=30, w=3, h=8)
        jj = pj if side == '-j' else pj
        box(sc, oi + pi, oj + jj, 0.82, 6 - E - 5.2 if side == '+j' else 0.8, 70, mat=wall, top=roofm, deco=pd, seed=35,
            courses=4, lit=0.76, shade=0.4, grain_amt=0.05)
        shed_roof(sc, oi + pi - 0.02, oj + jj - 0.02, 0.86, (6 - E - 5.2 if side == '+j' else 0.8) + 0.04, 70, 9,
                  toward=side, mat=roofm, pattern='sheet')
    # the central square over the roofs: the tympanum walls with their windows
    cd = Deco()
    for uc in centres(3.1 * 16, 7, 4):
        cd.add(0, 'arch', uc=uc, v0=55, w=3, h=8)
    for uc in centres(3.1 * 16, 5, 7):
        cd.add(0, 'arch', uc=uc, v0=66, w=4, h=10)
    cd.add(0, 'line', v=64, light=1, shadow=1)
    for it in bands(48, 80, every=11, thick=2, start=50):
        cd.add(it[0], it[1], **it[2])
    box(sc, oi + 1.25, oj + 1.45, 3.1, 3.1, 80, mat=wall, top=roofm, deco=cd, seed=37, courses=4, lit=0.74, shade=0.42, grain_amt=0.05)
    # the semi-domes: west (+i, over the narthex side) and east (-i), and the west exedrae
    for (ci, cj) in [(4.95, 1.95), (4.95, 4.05)]:
        cylinder(sc, oi + ci, oj + cj, 0.52, 50, 8, mat=wall, windows=drum_windows(9, 2, 6, 0.18), seed=39, lo=0.3, hi=0.95)
        half_dome(sc, oi + ci, oj + cj, 0.52, 58, '+i', mat=roofm, squash=0.9, ribs=6, lo=0.15)
    half_dome(sc, oi + 4.35, oj + 3.0, 1.5, 60, '+i', mat=roofm, squash=0.68, ribs=12, lo=0.12)
    half_dome(sc, oi + 1.25, oj + 3.0, 1.5, 60, '-i', mat=roofm, squash=0.68, ribs=12, lo=0.12)
    # the drum with its ring of forty windows, and the great dome
    cylinder(sc, oi + 2.8, oj + 3.0, 1.52, 80, 9, mat=wall, top_mat=roofm, windows=drum_windows(30, 1.5, 7.5, 0.26),
             bands=((0, 1.5, 'light'),), lo=0.3, hi=0.96, seed=41)
    dome(sc, oi + 2.8, oj + 3.0, 1.62, 89, mat=roofm, squash=0.84, ribs=24, cap='gilt', grain_amt=0.02, lo=0.1, hi=1.0)
    if primary:
        ov_cross(sc, oi + 2.8, oj + 3.0, 89 + ZT * 0.84 * 1.62 - 1, big=True)


def hagia_eirene(sc, oi, oj, primary):
    """4 x 3: Saint Irene, a red-brick basilica with a high drum and dome, stone bands, arched windows."""
    brick, stone, roofm = 'brick', 'stone', 'terracotta'
    def win_row(face, L, n, v0, w, h, margin=3):
        return [(face, 'arch', dict(uc=uc, v0=v0, w=w, h=h, rim_mat='stone')) for uc in centres(L, n, margin)]
    ad = deco_of(bands(0, 34, every=11, thick=2, start=4, mat=stone), win_row(1, 3.7 * 16, 6, 10, 3, 9), win_row(2, 0.6 * 16, 1, 10, 3, 9))
    for (j0, d) in [(0.12, 0.65), (2.23, 0.65)]:
        box(sc, oi + 0.25, oj + j0, 3.7, d, 30, mat=brick, top=roofm, deco=ad, seed=43, lit=0.72, shade=0.38)
        shed_roof(sc, oi + 0.22, oj + j0 - 0.02, 3.76, d + 0.04, 30, 7, toward='+j' if j0 > 1 else '-j', mat=roofm)
    nd = deco_of(bands(0, 56, every=11, thick=2, start=4, mat=stone), win_row(1, 3.7 * 16, 6, 40, 3, 9), win_row(2, 1.46 * 16, 2, 40, 3, 9))
    nd.add(2, 'archdoor', uc=1.46 * 8, v0=0, w=6, h=16, fill='wood', rim_mat='stone')
    nd.add(2, 'arch', uc=1.46 * 8, v0=22, w=6, h=10, rim_mat='stone')
    box(sc, oi + 0.25, oj + 0.77, 3.7, 1.46, 48, mat=brick, top=roofm, deco=nd, seed=44, lit=0.72, shade=0.38)
    gable_roof(sc, oi + 0.22, oj + 0.74, 3.76, 1.52, 48, 10, along='i', mat=roofm, gable_mat='brick')
    # the apse behind (-i): a half drum
    cylinder(sc, oi + 0.35, oj + 1.5, 0.62, 0, 40, mat=brick, top_mat=roofm, seed=45)
    # the high drum and the dome; a lower second dome over the west bay
    cylinder(sc, oi + 1.6, oj + 1.5, 0.78, 48, 12, mat=brick, top_mat='lead', windows=drum_windows(12, 3, 10, 0.2),
             bands=((0, 2, 'stone', 0), (10, 12, 'stone', 0)), seed=46, lo=0.25, hi=0.92)
    dome(sc, oi + 1.6, oj + 1.5, 0.84, 60, mat='lead', squash=0.92, ribs=12, cap='gilt', lo=0.12)
    cylinder(sc, oi + 3.05, oj + 1.5, 0.5, 48, 7, mat=brick, top_mat='lead', windows=drum_windows(8, 2, 6, 0.2), seed=47)
    dome(sc, oi + 3.05, oj + 1.5, 0.52, 55, mat='lead', squash=0.8, ribs=8, lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.6, oj + 1.5, 60 + ZT * 0.92 * 0.84 - 1)


def boukoleon(sc, oi, oj, primary):
    """7 x 3: the palace of the Lion's Mouth on the sea wall: marble and brick, two end pavilions,
    big arched windows, an open loggia with a balcony over the forecourt (+j), a roof terrace with
    a belvedere."""
    mar = 'marble'
    # the end pavilions: two storeys of big arched windows, lead roofs
    for (i0, w) in [(0.12, 1.5), (5.38, 1.5)]:
        d = deco_of(bands(0, 36, every=9, thick=2, start=8, mat='brick'))
        d.add(1, 'arch', uc=centres(w * 16, 2, 3), v0=2, w=7, h=12, rim_mat='marble')
        d.add(1, 'bifora', uc=centres(w * 16, 2, 3), v0=20, w=8, h=11, rim_mat='marble')
        d.add(2, 'arch', uc=centres(2.4 * 16, 3, 3), v0=2, w=6, h=11, rim_mat='marble')
        d.add(2, 'bifora', uc=centres(2.4 * 16, 3, 3), v0=20, w=7, h=10, rim_mat='marble')
        d.add(0, 'line', v=17, light=1, shadow=1, t=2)
        box(sc, oi + i0, oj + 0.2, w, 2.4, 36, mat=mar, top='lead', deco=d, seed=51, lit=0.8, shade=0.44, quoins='brick')
        hip_roof(sc, oi + i0 - 0.04, oj + 0.16, w + 0.08, 2.48, 36, 8, mat='lead', overhang=0.0, pattern='sheet')
    # the central range: an open arcade below (the forecourt's portico), the loggia above
    i0, w = 1.62, 3.76
    d = deco_of(bands(0, 28, every=9, thick=2, start=8, mat='brick'))
    d.add(0, 'line', v=14, light=1, shadow=1, t=2)
    box(sc, oi + i0, oj + 0.25, w, 1.6, 28, mat=mar, top='stone', deco=d, seed=52, lit=0.8, shade=0.44)
    arcade_slab(sc, oi + i0, oj + 1.85, w, 0.42, 13, along='i', bays=6, margin=1, arch_w=7, arch_h=11, mat=mar, seed=53,
                deco=deco_of(bands(0, 13, every=9, thick=2, start=8, mat='brick')), lit=0.82, shade=0.45, corner=False)
    ld = Deco()
    for uc in centres(w * 16, 3, 4):
        ld.add(1, 'arch', uc=[uc - 6.5, uc + 6.5], v0=3, w=4, h=9, rim_mat='marble')
        ld.add(1, 'archdoor', uc=uc, v0=0, w=6, h=12, rim_mat='gilt')
    ld.add(0, 'line', v=13, light=1, shadow=1)
    box(sc, oi + i0, oj + 1.85, w, 0.42, 15, z0=13, mat=mar, top='stone', deco=ld, seed=54, lit=0.8, shade=0.44, corner=False)
    # the balcony: one marble slab along the loggia on corbels, a balustrade of little posts
    cd = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 4 == 0) & (v < 2), add=-2)
    box(sc, oi + i0 + 0.1, oj + 2.27, w - 0.2, 0.3, 2, z0=11, mat=mar, top='marble', cornice=False, plinth=False, seed=55,
        deco=cd, lit=0.88, shade=0.48, corner=False)
    bal = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 3 == 0) & (v < 3), add=-3)
    box(sc, oi + i0 + 0.1, oj + 2.53, w - 0.2, 0.05, 4, z0=13, mat=mar, top='marble', cornice=False, plinth=False, seed=56,
        deco=bal, lit=0.9, shade=0.5, corner=False)
    # the roof terrace: a balustrade, potted orange trees, the belvedere
    parapet(sc, oi + i0, oj + 0.25, w, 2.02, 28, 3, mat=mar, t=0.06, sides=('-j', '+j'))
    for k in range(4):
        pi = i0 + 0.5 + k * 0.92
        cylinder(sc, oi + pi, oj + 1.95, 0.08, 28, 3, mat='terracotta', seed=57 + k)
        dome(sc, oi + pi, oj + 1.95, 0.14, 31, mat='foliage', squash=1.1, lo=0.15)
    bd = Deco()
    bd.add(1, 'arch', uc=centres(1.4 * 16, 3, 2), v0=2, w=4, h=6, rim_mat='marble')
    bd.add(2, 'arch', uc=centres(0.9 * 16, 2, 2), v0=2, w=4, h=6, rim_mat='marble')
    box(sc, oi + 2.8, oj + 0.45, 1.4, 0.9, 10, z0=28, mat=mar, top='lead', deco=bd, seed=58, lit=0.8, shade=0.42, quoins='brick')
    hip_roof(sc, oi + 2.76, oj + 0.41, 1.48, 0.98, 38, 6, mat='lead', overhang=0.0, pattern='sheet')


def palace_hall(sc, oi, oj, primary):
    """4 x 3: a terraced palace hall: two tiers of arcades on the +i face, lead roof, marble."""
    mar = 'marble'
    H = 31
    d = Deco()
    for uc in centres(2.95 * 16, 5, 3):
        d.add(1, 'arch', uc=uc, v0=17, w=4, h=10, rim_mat='gilt')
        d.add(1, 'arch', uc=uc, v0=3, w=4, h=10, rim_mat='marble')
    for it in bands(0, H, every=14, thick=2, start=15, mat='porphyry'):
        d.add(it[0], it[1], **it[2])
    box(sc, oi + 0.15, oj + 0.2, 2.95, 2.6, H, mat=mar, top='lead', deco=d, seed=61, lit=0.8, shade=0.44)
    hip_roof(sc, oi + 0.12, oj + 0.17, 3.01, 2.66, H, 9, mat='lead', overhang=0.05, pattern='sheet')
    # the two tiers of arcades stepping down toward +i
    arcade_slab(sc, oi + 3.1, oj + 0.2, 0.42, 2.6, 15, along='j', bays=6, margin=2, arch_w=6, arch_h=12, mat=mar, seed=62,
                lit=0.84, shade=0.46)
    parapet(sc, oi + 3.1, oj + 0.2, 0.42, 2.6, 15, 3, mat=mar, t=0.06, sides=('+i', '-j', '+j'))
    arcade_slab(sc, oi + 2.62, oj + 0.2, 0.48, 2.6, 15, z0=15, along='j', bays=6, margin=2, arch_w=5, arch_h=11, mat=mar,
                seed=63, lit=0.84, shade=0.46, sill=3)


def octagon(sc, oi, oj, primary):
    """3 x 3: the Chrysotriklinos, the golden hall: an octagon with apses, a drum, a golden dome."""
    mar = 'marble'
    c = 1.5
    polygon_prism(sc, oi + c, oj + c, 1.3, 0, 40, n=8, rot=math.pi / 8, mat=mar,
                  windows=lambda ang, v: np.where((v > 18) & (v < 32) & (np.abs(((ang / (2 * np.pi) * 16) % 1) - 0.5) < 0.18), 1, 0),
                  bands=((14, 16, 'porphyry', 0), (37, 40, 'light')), lo=0.3, hi=0.95, seed=71)
    for k in range(8):
        a_ = k * math.pi / 4
        ci, cj = c + 1.18 * math.cos(a_), c + 1.18 * math.sin(a_)
        cylinder(sc, oi + ci, oj + cj, 0.32, 0, 22, mat=mar, top_mat='lead', windows=drum_windows(6, 6, 16, 0.16), seed=72 + k, lo=0.3, hi=0.95)
        half_dome(sc, oi + ci, oj + cj, 0.32, 22, '+i' if math.cos(a_) > 0.3 else '-i' if math.cos(a_) < -0.3 else ('+j' if math.sin(a_) > 0 else '-j'),
                  mat='lead', squash=0.9, lo=0.15)
    polygon_prism(sc, oi + c, oj + c, 0.9, 40, 10, n=8, rot=math.pi / 8, mat=mar,
                  windows=lambda ang, v: np.where((v > 2) & (v < 8) & (np.abs(((ang / (2 * np.pi) * 8) % 1) - 0.5) < 0.22), 1, 0),
                  bands=((8, 10, 'light'),), lo=0.3, hi=0.95, seed=80)
    dome(sc, oi + c, oj + c, 0.98, 50, mat='gilt', squash=1.0, ribs=8, lo=0.05, hi=1.0, grain_amt=0.0)
    if primary:
        ov_cross(sc, oi + c, oj + c, 50 + ZT * 0.98 - 1)


def pharos(sc, oi, oj, primary):
    """2 x 2: the palace lighthouse: a tall square stone tower narrowing upward, a fire on top."""
    tiers_ = [(0.12, 0, 56), (0.3, 56, 50), (0.46, 106, 26)]
    for k, (ins, z0, h) in enumerate(tiers_):
        d = deco_of(bands(0, h, every=12, thick=2, start=5, mat='brick'))
        d.add(0, 'slit', uc=[(2 - 2 * ins) * 8], v0=h * 0.45, w=1, h=6)
        box(sc, oi + ins, oj + ins, 2 - 2 * ins, 2 - 2 * ins, h, z0=z0, mat='stone', top='stone', deco=d, courses=3, seed=81 + k,
            lit=0.74, shade=0.38)
        if k < 2:
            parapet(sc, oi + ins, oj + ins, 2 - 2 * ins, 2 - 2 * ins, z0 + h, 3, mat='stone', t=0.06)
    # the lantern: four piers, a gilt fire basket, the flames
    zl = 132
    for (pi, pj) in [(0.5, 0.5), (1.4, 0.5), (0.5, 1.4), (1.4, 1.4)]:
        box(sc, oi + pi, oj + pj, 0.1, 0.1, 6, z0=zl, mat='stone', top='stone', cornice=False, plinth=False, corner=False, seed=90)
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


def chalke(sc, oi, oj, primary):
    """3 x 2: the Chalke, the bronze gatehouse of the palace: a domed block, bronze doors on +j."""
    mar = 'marble'
    H = 34
    d = deco_of(bands(0, H, every=10, thick=2, start=6, mat='brick'))
    d.add(1, 'archdoor', uc=2.7 * 8, v0=0, w=12, h=24, fill='bronze', rim_mat='gilt')
    for uc in (6, 2.7 * 16 - 6):
        d.add(1, 'arch', uc=uc, v0=12, w=4, h=10, rim_mat='marble')
    d.add(2, 'arch', uc=centres(1.6 * 16, 2, 3), v0=12, w=4, h=10, rim_mat='marble')
    d.add(0, 'line', v=27, light=1, shadow=1, mat='gilt')
    box(sc, oi + 0.15, oj + 0.2, 2.7, 1.6, H, mat=mar, top='bronze', deco=d, seed=101, lit=0.8, shade=0.42)
    parapet(sc, oi + 0.15, oj + 0.2, 2.7, 1.6, H, 3, mat=mar, t=0.06)
    cylinder(sc, oi + 1.5, oj + 1.0, 0.62, H, 9, mat=mar, top_mat='bronze', windows=drum_windows(10, 2, 7, 0.2), seed=102, lo=0.3, hi=0.95)
    dome(sc, oi + 1.5, oj + 1.0, 0.66, H + 9, mat='bronze', squash=1.0, ribs=10, cap='gilt', lo=0.08)
    for (ci, cj) in [(0.3, 0.35), (2.7, 0.35), (0.3, 1.65), (2.7, 1.65)]:
        cone(sc, oi + ci, oj + cj, 0.14, H + 3, 7, mat='gilt', n=4)
    if primary:
        ov_cross(sc, oi + 1.5, oj + 1.0, H + 9 + ZT * 0.66 - 1)


def plinth_steps(sc, oi, oj, a, steps=((0.1, 3), (0.26, 6), (0.42, 9)), mat='marble', seed=110):
    for k, (ins, h) in enumerate(steps):
        box(sc, oi + ins, oj + ins, a - 2 * ins, a - 2 * ins, h, mat=mat, top=mat, cornice=False, plinth=False, seed=seed + k,
            lit=0.84, shade=0.48)


def horseman_sprite(bank):
    """Justinian's bronze horseman: the leftmost delivered Hippodrome horse, gilt, a small rider."""
    hs = horses_sprite().crop((4, 1, 21, 40))
    a = np.array(hs)
    g = 'gilt'
    # the rider: torso, head with the plumed helmet (the toupha), the right arm raised toward the east
    rider = [(8, 9, 2), (9, 9, 3), (8, 10, 2), (9, 10, 3), (10, 10, 2), (8, 11, 1), (9, 11, 2), (10, 11, 2),
             (8, 8, 3), (9, 8, 4), (9, 7, 4), (8, 7, 3), (9, 6, 4), (8, 6, 3), (9, 5, 4), (10, 5, 3), (8, 5, 2),
             (11, 9, 3), (12, 8, 4), (13, 7, 4), (7, 9, 1), (7, 10, 1)]
    out = np.array(recolour(Image.fromarray(a, 'RGBA'), bank, g))
    rr = ramp(bank, g)
    for (x, y, k) in rider:
        if 0 <= x < out.shape[1] and 0 <= y < out.shape[0]:
            out[y, x, :3] = rr[min(k, len(rr) - 1)]
            out[y, x, 3] = 255
    return Image.fromarray(out, 'RGBA')


def justinian_column(sc, oi, oj, primary):
    """2 x 2: the column of Justinian in the Augustaion: a stepped plinth, a very tall shaft of
    masonry bound with bronze bands, a capital, the bronze horseman on top."""
    plinth_steps(sc, oi, oj, 2)
    box(sc, oi + 0.58, oj + 0.58, 0.84, 0.84, 16, z0=9, mat='marble', top='marble', seed=113, lit=0.84, shade=0.48,
        deco=Deco().add(0, 'panel', uc=6.7, v0=4, w=8, h=8))
    bands_ = [(v, v + 2, 'bronze', 0) for v in range(6, 104, 9)]
    cylinder(sc, oi + 1.0, oj + 1.0, 0.27, 25, 106, mat='stone', bands=bands_, seed=114, lo=0.25, hi=0.92, flutes=0)
    box(sc, oi + 0.66, oj + 0.66, 0.68, 0.68, 4, z0=131, mat='marble', top='marble', seed=115, lit=0.9, shade=0.5, cornice=False)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.31, 129, 2, mat='gilt', seed=116, rim=False)
    if primary:
        sc.overlay(horseman_sprite, oi + 1.0, oj + 1.0, 135, (9, 37))


def milion(sc, oi, oj, primary):
    """2 x 2: the Milion, the mile-stone of the Empire: a four-way arch under a small dome."""
    d = deco_of(bands(0, 44, every=11, thick=2, start=6, mat='brick'))
    d.add(0, 'line', v=40, light=1, shadow=1, mat='gilt')
    vaulted_block(sc, oi + 0.15, oj + 0.15, 1.7, 1.7, 44, w_i=0.86, w_j=0.86, spring=16, mat='marble', seed=121, deco=d,
                  lit=0.8, shade=0.42, quoins='brick')
    parapet(sc, oi + 0.15, oj + 0.15, 1.7, 1.7, 44, 3, mat='marble', t=0.06)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.5, 44, 6, mat='marble', top_mat='lead', windows=drum_windows(8, 1.5, 5, 0.2), seed=122)
    dome(sc, oi + 1.0, oj + 1.0, 0.54, 50, mat='lead', squash=0.95, ribs=8, cap='gilt', lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.0, oj + 1.0, 50 + ZT * 0.95 * 0.54 - 1)


def senate(sc, oi, oj, primary):
    """4 x 2: the Senate house: a portico of white columns with a pediment on +j, lead roof."""
    mar = 'marble'
    d = Deco()
    d.add(1, 'archdoor', uc=centres(3.7 * 16, 3, 10), v0=0, w=6, h=14, fill='bronze', rim_mat='marble')
    d.add(2, 'rect', uc=centres(1.1 * 16, 1), v0=9, w=3, h=9)
    box(sc, oi + 0.15, oj + 0.12, 3.7, 1.1, 23, mat=mar, top='lead', deco=d, seed=131, lit=0.8, shade=0.44)
    hip_roof(sc, oi + 0.12, oj + 0.09, 3.76, 1.16, 23, 8, mat='lead', overhang=0.04, pattern='sheet')
    # the porch: a stylobate, six columns, the entablature, the pediment (a gable along j)
    box(sc, oi + 0.55, oj + 1.22, 2.9, 0.72, 3, mat=mar, top=mar, cornice=False, seed=132, lit=0.85, shade=0.45)
    colonnade(sc, oi + 0.62, oj + 1.78, 2.76, 'i', 6, 0.075, 3, 18)
    box(sc, oi + 0.55, oj + 1.22, 2.9, 0.72, 4, z0=21, mat=mar, top=mar, seed=133, lit=0.88, shade=0.48,
        deco=Deco().add(0, 'dash', v=1, p=4, n=2, mat='gilt'))
    gable_roof(sc, oi + 0.55, oj + 1.22, 2.9, 0.72, 25, 8, along='j', mat='lead', overhang=0.02, pattern='sheet', gable_mat='marble')


def honorific(sc, oi, oj, primary, shaft='porphyry', laurel=True):
    plinth_steps(sc, oi, oj, 2)
    d = Deco().add(0, 'panel', uc=6.7, v0=4, w=8, h=10)
    box(sc, oi + 0.56, oj + 0.56, 0.88, 0.88, 20, z0=9, mat='marble', top='marble', seed=141, lit=0.84, shade=0.48, deco=d)
    box(sc, oi + 0.62, oj + 0.62, 0.76, 0.76, 3, z0=29, mat='marble', top='marble', seed=142, lit=0.9, shade=0.5, cornice=False)


def porphyry_column(sc, oi, oj, primary):
    """2 x 2: the column of Constantine: purple porphyry drums bound with gilt laurel bands on a white
    plinth, a gilt cross on top."""
    honorific(sc, oi, oj, primary)
    bands_ = []
    for v in range(10, 98, 11):
        bands_ += [(v, v + 3, 'gilt', 0)]
    def laurel(ang, v, side):
        m2 = np.full(v.shape, -1)
        s2 = np.zeros(v.shape)
        for v0 in range(10, 98, 11):
            leaf = side & (v >= v0) & (v < v0 + 3) & (np.mod(np.floor(ang * 14 / np.pi + (v - v0)), 2) == 0)
            s2 = s2 + leaf * 1.0
        return m2, s2
    cylinder(sc, oi + 1.0, oj + 1.0, 0.27, 32, 98, mat='porphyry', bands=bands_, spiral=laurel, seed=143, lo=0.2, hi=0.95)
    box(sc, oi + 0.68, oj + 0.68, 0.64, 0.64, 4, z0=130, mat='marble', top='gilt', seed=144, lit=0.9, shade=0.5, cornice=False)
    if primary:
        ov_cross(sc, oi + 1.0, oj + 1.0, 134, big=True)


def carved_column(sc, oi, oj, primary):
    """2 x 2: the column of Theodosius: white marble with a spiral of reliefs climbing it (ships,
    ladders, men as specks), a capital on top."""
    honorific(sc, oi, oj, primary)
    def spiral(ang, v, side):
        turns = 7.0
        ph = (ang / (2 * np.pi) + (v - 32) / 96.0 * turns) % 1.0
        band = side & (ph < 0.12) & (v > 2) & (v < 94)
        m2 = np.where(band, MID['stone'], -1)
        s2 = band * -1.0
        x = np.floor(ang * 40).astype(np.int64)
        speck = side & ~band & (hash2(x, np.floor(v).astype(np.int64), 7) < 0.16) & (v > 2) & (v < 94)
        s2 = s2 - speck * 2.0
        return m2, s2
    cylinder(sc, oi + 1.0, oj + 1.0, 0.27, 32, 94, mat='marble', spiral=spiral, seed=145, lo=0.25, hi=0.98)
    box(sc, oi + 0.64, oj + 0.64, 0.72, 0.72, 5, z0=126, mat='marble', top='marble', seed=146, lit=0.92, shade=0.5,
        deco=Deco().add(0, 'paint', fn=lambda u, v: v < 2, add=-1))
    box(sc, oi + 0.78, oj + 0.78, 0.44, 0.44, 5, z0=131, mat='marble', top='gilt', seed=147, lit=0.92, shade=0.5)


def basilica(sc, oi, oj, primary):
    """5 x 2: the Basilica of Theodosius: a long hall with a clerestory, lead roof, doors on +j."""
    d = deco_of(bands(0, 26, every=8, thick=2, start=4, mat='brick'))
    d.add(1, 'archdoor', uc=centres(4.8 * 16, 3, 8), v0=0, w=6, h=14, fill='wood', rim_mat='marble')
    for uc in centres(4.8 * 16, 9, 3):
        d.add(1, 'arch', uc=uc, v0=7, w=3, h=7)
    d.add(2, 'arch', uc=centres(1.8 * 16, 2, 3), v0=7, w=3, h=7)
    box(sc, oi + 0.1, oj + 0.1, 4.8, 1.8, 17, mat='stone', top='lead', deco=d, seed=151, lit=0.76, shade=0.4)
    shed_roof(sc, oi + 0.08, oj + 1.2, 4.84, 0.72, 17, 5, toward='+j', mat='lead', pattern='sheet')
    shed_roof(sc, oi + 0.08, oj + 0.08, 4.84, 0.72, 17, 5, toward='-j', mat='lead', pattern='sheet')
    c = deco_of(bands(0, 30, every=8, thick=2, start=20, mat='brick'))
    for uc in centres(4.8 * 16, 12, 3):
        c.add(1, 'arch', uc=uc, v0=23, w=3, h=5)
    c.add(2, 'oculus', uc=0.6 * 16, v0=23, w=5)
    box(sc, oi + 0.1, oj + 0.7, 4.8, 0.6, 30, mat='stone', top='lead', deco=c, seed=152, lit=0.76, shade=0.4)
    gable_roof(sc, oi + 0.08, oj + 0.68, 4.84, 0.64, 30, 5, along='i', mat='lead', overhang=0.0, pattern='sheet', gable_mat='stone')


def quadriga_sprite(bank):
    return recolour(horses_sprite().crop((4, 1, 61, 46)), bank, 'gilt')


def quadriga_gate(sc, oi, oj, primary):
    """3 x 2: the Hippodrome's gate (the carceres) with the four bronze horses on top, the arch on +j."""
    H = 52
    d = deco_of(bands(0, H, every=12, thick=2, start=4, mat='brick'))
    d.add(1, 'archdoor', uc=2.8 * 8, v0=0, w=14, h=30, fill='void', rim_mat='marble')
    for uc in (5.5, 2.8 * 16 - 5.5):
        d.add(1, 'arch', uc=uc, v0=18, w=4, h=10, rim_mat='marble')
    d.add(2, 'arch', uc=centres(1.5 * 16, 2, 2), v0=4, w=6, h=16, rim_mat='marble')
    d.add(0, 'arch', uc=centres(2.8 * 16, 6, 3), v0=36, w=3, h=8)
    d.add(0, 'line', v=33, light=1, shadow=1)
    box(sc, oi + 0.1, oj + 0.25, 2.8, 1.5, H, mat='stone', top='marble', deco=d, seed=161, lit=0.76, shade=0.4, quoins='marble')
    box(sc, oi + 0.06, oj + 0.21, 2.88, 1.58, 4, z0=H, mat='marble', top='marble', seed=162, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=1, p=5, n=3, mat='gilt'))
    box(sc, oi + 0.55, oj + 0.6, 1.9, 0.8, 4, z0=H + 4, mat='marble', top='marble', seed=163, lit=0.9, shade=0.5, cornice=False)
    if primary:
        sc.overlay(quadriga_sprite, oi + 1.5, oj + 1.0, H + 7, (29, 40))


def stand_seats(sc, oi, oj, primary):
    """2 x 4: Hippodrome tiers seen from the arena: seats rising from the +i edge toward -i, a
    parapet along the top. Pieces join end to end along j."""
    tiers(sc, oi + 0.3, oj + 0.0, 1.62, 4.0, rise_toward='-i', steps_n=8, z_lo=1, z_hi=24, mat='marble', seed=171)
    d = Deco().add(0, 'arch', uc=[(k + 0.5) * 8 for k in range(8)], v0=4, w=4, h=6)
    box(sc, oi + 0.06, oj + 0.0, 0.26, 4.0, 29, mat='stone', top='marble', deco=d, seed=172, lit=0.76, shade=0.42, corner=False,
        cornice=True)
    box(sc, oi + 1.92, oj + 0.0, 0.06, 4.0, 4, mat='marble', top='marble', seed=173, corner=False, cornice=False, lit=0.85, shade=0.5)


def stand_arcade(sc, oi, oj, primary):
    """2 x 4: the stand seen from outside: a two-storey arcaded outer wall on its +i face, the
    tiers' top behind it. Joins end to end along j."""
    tiers(sc, oi + 0.0, oj + 0.0, 1.5, 4.0, rise_toward='+i', steps_n=6, z_lo=6, z_hi=24, mat='marble', seed=181)
    d = deco_of(bands(0, 27, every=13, thick=2, start=12, mat='brick'))
    for k in range(8):
        d.add(2, 'archdoor', uc=(k + 0.5) * 8, v0=0, w=5, h=10)
        d.add(2, 'arch', uc=(k + 0.5) * 8, v0=15, w=4, h=8)
    d.add(0, 'line', v=12, light=1, shadow=1)
    box(sc, oi + 1.5, oj + 0.0, 0.44, 4.0, 27, mat='stone', top='marble', deco=d, seed=182, lit=0.76, shade=0.4, corner=False, courses=4)
    parapet(sc, oi + 1.5, oj + 0.0, 0.44, 4.0, 27, 3, mat='stone', t=0.08, sides=('+i', '-i'))


def stand_end(sc, oi, oj, primary):
    """4 x 2: the curved end (the sphendone) as a straight piece: seats rising from the +j edge
    toward -j. Joins end to end along i."""
    tiers(sc, oi + 0.0, oj + 0.3, 4.0, 1.62, rise_toward='-j', steps_n=8, z_lo=1, z_hi=24, mat='marble', seed=191)
    d = Deco().add(0, 'arch', uc=[(k + 0.5) * 8 for k in range(8)], v0=4, w=4, h=6)
    box(sc, oi + 0.0, oj + 0.06, 4.0, 0.26, 29, mat='stone', top='marble', deco=d, seed=192, lit=0.76, shade=0.42, corner=False)
    box(sc, oi + 0.0, oj + 1.92, 4.0, 0.06, 4, mat='marble', top='marble', seed=193, corner=False, cornice=False, lit=0.85, shade=0.5)


def kathisma(sc, oi, oj, primary):
    """2 x 3: the emperor's box: a stand base, a columned loggia facing +i, a purple canopy."""
    d = deco_of(bands(0, 36, every=12, thick=2, start=5, mat='brick'))
    d.add(2, 'arch', uc=centres(2.8 * 16, 3, 3), v0=6, w=6, h=16, rim_mat='marble')
    d.add(1, 'arch', uc=centres(1.7 * 16, 2, 3), v0=6, w=5, h=14, rim_mat='marble')
    box(sc, oi + 0.15, oj + 0.1, 1.75, 2.8, 36, mat='stone', top='marble', deco=d, seed=201, lit=0.76, shade=0.4, quoins='marble')
    box(sc, oi + 0.12, oj + 0.08, 1.81, 2.84, 3, z0=36, mat='marble', top='marble', seed=202, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=1, p=5, n=3, mat='gilt'))
    # the loggia: a back wall (purple hangings), columns on the +i edge and the sides
    bw = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 6 < 3), mat='purple', light=lambda f: np.where(f == 1, 0.66, 0.4), steps=0)
    box(sc, oi + 0.2, oj + 0.2, 0.25, 2.6, 22, z0=39, mat='marble', top='marble', deco=bw, seed=203, lit=0.8, shade=0.45)
    colonnade(sc, oi + 1.75, oj + 0.22, 2.56, 'j', 5, 0.07, 39, 20)
    colonnade(sc, oi + 0.55, oj + 2.75, 1.1, 'i', 2, 0.07, 39, 20)
    # the canopy: purple cloth with a gilt fringe, pitched along j
    box(sc, oi + 0.15, oj + 0.15, 1.75, 2.7, 3, z0=59, mat='marble', top='marble', seed=204, lit=0.9, shade=0.5,
        deco=Deco().add(0, 'dash', v=1, p=3, n=2, mat='gilt'))
    gable_roof(sc, oi + 0.15, oj + 0.15, 1.75, 2.7, 62, 6, along='j', mat='purple', overhang=0.03, pattern='checker', gable_mat='purple')
    if primary:
        pass


def obelisk(sc, oi, oj, primary):
    """1 x 1: the Obelisk of Theodosius: pink granite on a carved marble base (on four bronze cubes)."""
    box(sc, oi + 0.1, oj + 0.1, 0.8, 0.8, 4, mat='marble', top='marble', cornice=False, seed=211, lit=0.85, shade=0.46)
    d = Deco().add(0, 'panel', uc=5.5, v0=4, w=7, h=9).add(0, 'line', v=15, light=1, shadow=0)
    box(sc, oi + 0.2, oj + 0.2, 0.6, 0.6, 16, z0=4, mat='marble', top='marble', deco=d, seed=212, lit=0.85, shade=0.46)
    for (ci, cj) in [(0.34, 0.34), (0.58, 0.34), (0.34, 0.58), (0.58, 0.58)]:
        box(sc, oi + ci, oj + cj, 0.08, 0.08, 3, z0=20, mat='bronze', top='bronze', cornice=False, plinth=False, seed=213, corner=False)
    hier = Deco().add(0, 'paint', fn=lambda u, v: (hash2(np.floor(u + 64).astype(np.int64), np.floor(v).astype(np.int64), 21) < 0.22)
                       & (np.mod(np.floor(u + 64), 3) != 0) & (v > 4) & (v < 70), add=-1)
    frustum(sc, oi + 0.5, oj + 0.5, 0.17, 0.1, 22, 88, mat='granite', deco=hier, seed=214, lit=0.74, shade=0.36, cornice=False, plinth=False)
    cone(sc, oi + 0.5, oj + 0.5, 0.115, 88, 7, mat='gilt', n=4)


def walled_obelisk(sc, oi, oj, primary):
    """1 x 1: the Walled Obelisk: rough masonry blocks, a little bronze at the top."""
    box(sc, oi + 0.1, oj + 0.1, 0.8, 0.8, 5, mat='stone', top='stone', cornice=False, seed=221, lit=0.8, shade=0.42)
    box(sc, oi + 0.18, oj + 0.18, 0.64, 0.64, 10, z0=5, mat='stone', top='stone', seed=222, lit=0.8, shade=0.42, courses=3)
    blocks = Deco().add(0, 'paint', fn=lambda u, v: ((np.floor(v) % 5 == 0) | (np.floor(u + 64 + (np.floor(v / 5) % 2) * 3) % 6 == 0)) & (v > 1), add=-1)
    frustum(sc, oi + 0.5, oj + 0.5, 0.21, 0.12, 15, 98, mat='stone', deco=blocks, seed=223, lit=0.74, shade=0.36, cornice=False, plinth=False)
    cone(sc, oi + 0.5, oj + 0.5, 0.13, 98, 9, mat='bronze', n=4)


def serpent_column(sc, oi, oj, primary):
    """1 x 1: the Serpent Column: a twisted bronze column, three snake heads at the top, a small base."""
    box(sc, oi + 0.22, oj + 0.22, 0.56, 0.56, 6, mat='marble', top='marble', seed=231, lit=0.84, shade=0.46)
    def twist(ang, v, side):
        ph = (ang / (2 * np.pi) * 3 + v / 7.0) % 1.0
        groove = side & (np.abs(ph - 0.5) > 0.38)
        return np.full(v.shape, -1), groove * -2.0 + (side & (np.abs(ph - 0.25) < 0.08)) * 1.0
    cylinder(sc, oi + 0.5, oj + 0.5, 0.11, 6, 34, mat='patina', spiral=twist, seed=232, lo=0.2, hi=0.95, rim=False)
    if primary:
        def heads(bank):
            rows = ['11....11', '221..122', '.21221.2', '..1221..', '...22...', '...11...']
            rows = [r.replace('.', ' ') for r in rows]
            return pixels_sprite(rows, {'1': ('patina', 1), '2': ('patina', 3)}, bank)
        sc.overlay(heads, oi + 0.5, oj + 0.5, 39, (4, 5))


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


HERCULES_TOP = 6.0     # the pedestal's top (px), shared by the empty pedestal


def seated_hercules(sc, oi, oj, z0=HERCULES_TOP, facing=125.0, hs=0.92, vs=1.07):
    """The bronze Hercules of Lysippos as Niketas Choniates saw him: seated on a basket spread with
    the lion's skin, the right leg and arm stretched out, the left knee bent with the elbow on it,
    the head resting in the left hand, downcast. Statue coordinates (f forward, r his right, u up)
    in tiles; the figure is centred on the pedestal's top."""
    th = math.radians(facing)
    F = np.array([math.cos(th), math.sin(th)])
    Rv = np.array([-F[1], F[0]])
    parts = [  # (f, r, u) -> (f, r, u), radius, tone
        ((-0.12, -0.46, 0.84), (-0.1, 0.46, 0.82), 0.12, -1),       # the lion's skin over the basket
        ((-0.14, 0.48, 0.8), (-0.08, 0.52, 0.18), 0.08, -1),        # its paw hanging down
        ((-0.12, -0.2, 1.08), (-0.12, 0.2, 1.08), 0.26, 0),        # the hips
        ((-0.05, -0.2, 1.05), (0.76, -0.24, 1.06), 0.21, 0),       # the left thigh, the knee up
        ((0.78, -0.24, 1.0), (0.7, -0.24, 0.12), 0.15, 0),         # the left shank
        ((0.7, -0.24, 0.07), (0.92, -0.26, 0.07), 0.08, 0),        # the left foot
        ((-0.05, 0.2, 1.05), (0.72, 0.32, 0.8), 0.21, 0),          # the right thigh, stretched
        ((0.72, 0.32, 0.8), (1.12, 0.38, 0.12), 0.14, 0),          # the right shank
        ((1.12, 0.38, 0.07), (1.24, 0.4, 0.12), 0.08, 0),          # the right foot
        ((-0.12, 0.0, 1.12), (0.16, 0.0, 1.85), 0.3, 0),           # the body, bent forward
        ((0.14, -0.36, 1.95), (0.14, 0.36, 1.95), 0.2, 0),         # the shoulders
        ((0.32, -0.12, 2.3), (0.33, -0.12, 2.33), 0.2, 0),         # the head, bowed
        ((0.42, -0.12, 2.12), (0.45, -0.12, 2.06), 0.1, -1),       # the beard
        ((0.16, -0.42, 1.95), (0.68, -0.3, 1.34), 0.13, 0),        # the left arm down to the knee
        ((0.68, -0.3, 1.34), (0.46, -0.16, 2.06), 0.11, 0),        # the forearm up to the chin
        ((0.16, 0.42, 1.95), (0.42, 0.52, 1.45), 0.13, 0),         # the right arm stretched out
        ((0.42, 0.52, 1.45), (0.76, 0.42, 1.02), 0.11, 0),         # the hand on the right knee
    ]
    basket = (-0.15, 0.0, 0.42, 0.8)    # f, r, radius, height (u)

    def world(f, r_):
        return F * f * hs + Rv * r_ * hs
    pts = [world(p[0], p[1]) for (a_, b_, rr, _) in parts for p in (a_, b_)]
    rad = [rr * hs for (_, _, rr, _) in parts for _ in (0, 1)]
    bc = world(basket[0], basket[1])
    lo = np.min([p - r_ for p, r_ in zip(pts, rad)] + [bc - basket[2] * hs], axis=0)
    hi = np.max([p + r_ for p, r_ in zip(pts, rad)] + [bc + basket[2] * hs], axis=0)
    shift = np.array([oi + 1.0, oj + 1.0]) - (lo + hi) / 2
    lo_w, hi_w = lo + shift, hi + shift
    assert lo_w[0] >= oi + 0.1 and lo_w[1] >= oj + 0.1 and hi_w[0] <= oi + 1.9 and hi_w[1] <= oj + 1.9, (lo_w, hi_w)

    def P(p):
        w_ = world(p[0], p[1]) + shift
        return (w_[0], w_[1], z0 + p[2] * ZT * vs)
    bxy = bc + shift
    cylinder(sc, bxy[0], bxy[1], basket[2] * hs, z0, basket[3] * ZT * vs, mat='bronze', top_mat='bronze', seed=243,
             bands=((2, 3, 'dark'), (6, 7, 'dark'), (10, 11, 'dark')), lo=0.1, hi=0.62, top_light=0.5)
    fig = Figure(sc, 'bronze')
    for (a_, b_, rr, tone) in parts:
        fig.capsule(P(a_), P(b_), rr * hs, tone=tone)


def pedestal(sc, oi, oj, primary):
    """2 x 2: the marble pedestal of the Hercules (empty in 7.9): a low plinth, a moulded block."""
    box(sc, oi + 0.08, oj + 0.08, 1.84, 1.84, 2, mat='marble', top='marble', cornice=False, plinth=False, seed=241,
        lit=0.85, shade=0.46)
    d = Deco().add(0, 'dash', v=1, p=5, n=2, mat='gilt')
    box(sc, oi + 0.16, oj + 0.16, 1.68, 1.68, HERCULES_TOP - 2, z0=2, mat='marble', top='marble', deco=d, cornice=False,
        plinth=False, seed=242, lit=0.85, shade=0.46)


def hercules(sc, oi, oj, primary):
    """2 x 2: the bronze Hercules of Lysippos, seated, huge, on his marble pedestal (the same
    pedestal, pixel for pixel, as the empty one: nothing of the figure overlaps it in front)."""
    pedestal(sc, oi, oj, primary)
    seated_hercules(sc, oi, oj)


def sea_tower(sc, oi, oj, primary):
    """2 x 2: a tower of the sea walls: limestone with red brick bands, arrow slits, a corbelled
    crenellated parapet."""
    H = 56
    d = deco_of(bands(0, H, every=12, thick=3, start=5))
    d.add(0, 'slit', uc=[8, 17], v0=24, w=1, h=7)
    d.add(1, 'arch', uc=12.5, v0=38, w=4, h=9)
    d.add(2, 'slit', uc=12.5, v0=40, w=1, h=7)
    box(sc, oi + 0.2, oj + 0.2, 1.6, 1.6, H, mat='stone', top='stone', deco=d, courses=3, seed=251, lit=0.74, shade=0.38)
    cd = Deco().add(0, 'paint', fn=lambda u, v: (np.floor(u + 64) % 4 < 2) & (v < 3), add=-2)
    box(sc, oi + 0.11, oj + 0.11, 1.78, 1.78, 4, z0=H, mat='stone', top='stone', deco=cd, seed=252, cornice=False, plinth=False, lit=0.8, shade=0.4)
    parapet(sc, oi + E, oj + E, 2 - 2 * E, 2 - 2 * E, H + 4, 8, mat='stone', merlon=4, t=0.2)


def curtain(sc, oi, oj, primary, along='i'):
    """A crenellated curtain wall segment (2 tiles), brick bands; joins end to end."""
    H = 26
    d = deco_of(bands(0, H, every=11, thick=3, start=4))
    if along == 'i':
        box(sc, oi + 0.0, oj + 0.32, 2.0, 0.5, H, mat='stone', top='stone', deco=d, courses=3, seed=261, lit=0.74, shade=0.38, corner=False)
        parapet(sc, oi + 0.0, oj + 0.28, 2.0, 0.58, H, 8, mat='stone', merlon=4, t=0.13, sides=('+j', '-j'))
    else:
        box(sc, oi + 0.32, oj + 0.0, 0.5, 2.0, H, mat='stone', top='stone', deco=d, courses=3, seed=261, lit=0.74, shade=0.38, corner=False)
        parapet(sc, oi + 0.28, oj + 0.0, 0.58, 2.0, H, 8, mat='stone', merlon=4, t=0.13, sides=('+i', '-i'))


def mitaton(sc, oi, oj, primary):
    """3 x 2: the Mitaton (the mosque of the Saracen merchants): a low domed hall, plain plaster, a
    small porch on +j. No minaret."""
    d = Deco()
    d.add(1, 'arch', uc=centres(2.6 * 16, 4, 4), v0=6, w=3, h=9)
    d.add(2, 'arch', uc=centres(1.4 * 16, 2, 3), v0=6, w=3, h=9)
    d.add(0, 'grille', uc=[], v0=0)
    box(sc, oi + 0.2, oj + 0.2, 2.6, 1.4, 19, mat='plaster', top='plaster', deco=d, seed=271, lit=0.76, shade=0.42)
    parapet(sc, oi + 0.2, oj + 0.2, 2.6, 1.4, 19, 2, mat='plaster', t=0.05)
    polygon_prism(sc, oi + 1.5, oj + 0.9, 0.62, 19, 5, n=8, rot=math.pi / 8, mat='plaster',
                  windows=lambda ang, v: np.where((v > 2) & (v < 6) & (np.abs(((ang / (2 * np.pi) * 8) % 1) - 0.5) < 0.16), 1, 0), seed=272)
    dome(sc, oi + 1.5, oj + 0.9, 0.64, 24, mat='plaster', squash=0.92, lo=0.2, hi=0.84, cap='gilt', grain_amt=0.02)
    # the porch: two columns and a lean-to roof over the door
    pd = Deco().add(1, 'archdoor', uc=0.9 * 8, v0=0, w=6, h=12, fill='wood')
    box(sc, oi + 1.05, oj + 1.6, 0.9, 0.02, 1, mat='plaster', top='plaster', seed=273)
    colonnade(sc, oi + 1.05, oj + 1.86, 0.9, 'i', 2, 0.06, 0, 14)
    shed_roof(sc, oi + 1.0, oj + 1.58, 1.0, 0.38, 14, 4, toward='+j', mat='terracotta')
    box(sc, oi + 1.05, oj + 1.57, 0.9, 0.03, 14, mat='plaster', top='plaster', deco=pd, seed=274)


def niketas_house(sc, oi, oj, primary):
    """3 x 2: the house of Niketas's friend: two storeys, a corbelled upper floor, a terracotta
    roof, a dark arched entrance under a low portico on +j. Warm, homely."""
    d = Deco()
    d.add(1, 'archdoor', uc=1.3 * 16, v0=0, w=6, h=14)
    d.add(1, 'shutter', uc=[7, 2.6 * 16 - 7], v0=6, w=3, h=6, shutter_mat='blue')
    d.add(2, 'shutter', uc=centres(1.4 * 16, 2, 3), v0=6, w=3, h=6, shutter_mat='blue')
    box(sc, oi + 0.25, oj + 0.2, 2.6, 1.42, 17, mat='stone', top='stone', deco=d, seed=281, courses=4, lit=0.74, shade=0.4)
    u = Deco()
    u.add(1, 'shutter', uc=centres(2.9 * 16, 4, 3), v0=4, w=3, h=7, shutter_mat='blue')
    u.add(2, 'shutter', uc=centres(1.6 * 16, 2, 3), v0=4, w=3, h=7, shutter_mat='blue')
    u.add(0, 'paint', fn=lambda u_, v: v < 1.5, add=-2)
    box(sc, oi + 0.06, oj + 0.12, 2.86, 1.7, 15, z0=17, mat='ochre', top='ochre', deco=u, seed=282, lit=0.76, shade=0.4)
    for k in range(9):
        box(sc, oi + 0.2 + k * 0.32, oj + 1.62, 0.08, 0.2, 2, z0=15, mat='wood', top='wood', cornice=False, plinth=False, corner=False, seed=283)
    hip_roof(sc, oi + 0.03, oj + 0.09, 2.92, 1.76, 32, 9, mat='terracotta', overhang=0.03)
    # the portico: a lean-to on two posts before the door
    colonnade(sc, oi + 0.9, oj + 1.9, 0.8, 'i', 2, 0.05, 0, 12, mat='wood', capital='wood')
    shed_roof(sc, oi + 0.85, oj + 1.62, 0.9, 0.34, 12, 4, toward='+j', mat='terracotta')
    # a vine on the lit wall, pots by the door
    vine = Deco().add(1, 'paint', fn=lambda u_, v: (hash2(np.floor(u_ + 64).astype(np.int64) // 2, np.floor(v).astype(np.int64) // 2, 9) < 0.6)
                      & (u_ > 34) & (u_ < 44) & (v < 31 - np.abs(u_ - 39) * 1.6), mat='foliage', light=0.55, steps=0)
    box(sc, oi + 0.25, oj + 1.62, 2.6, 0.02, 17, mat='stone', top='stone', deco=vine, seed=284, plinth=False, cornice=False)
    for (pi, pj) in [(0.55, 1.78), (1.88, 1.8), (2.15, 1.76)]:
        cylinder(sc, oi + pi, oj + pj, 0.07, 0, 4, mat='terracotta', seed=285)
        dome(sc, oi + pi, oj + pj, 0.09, 4, mat='foliage', squash=1.2, lo=0.2)


def aqueduct(sc, oi, oj, primary):
    """3 x 1: the Aqueduct of Valens: a two-tier arcade along i, arches open on +j, brick and
    stone; segments join end to end."""
    d1 = deco_of(bands(0, 34, every=9, thick=2, start=3))
    arcade_slab(sc, oi + 0.0, oj + 0.3, 3.0, 0.42, 34, along='i', bays=3, arch_w=10, arch_h=26, mat='stone', seed=291,
                deco=d1, courses=3, corner=False, lit=0.74, shade=0.38)
    d2 = deco_of(bands(0, 26, every=9, thick=2, start=3))
    arcade_slab(sc, oi + 0.0, oj + 0.33, 3.0, 0.36, 26, z0=34, along='i', bays=6, arch_w=5, arch_h=17, mat='stone', seed=292,
                deco=d2, courses=3, corner=False, lit=0.74, shade=0.38)
    box(sc, oi + 0.0, oj + 0.3, 3.0, 0.42, 3, z0=60, mat='stone', top='stone', seed=293, corner=False, lit=0.8, shade=0.42)


def church2(sc, oi, oj, primary):
    small_church(sc, oi, oj, primary, wall='plaster', dome_mat='lead', roof='terracotta', banded=False, seed=301)


def small_church(sc, oi, oj, primary, wall='stone', dome_mat='copper', roof='terracotta', banded=True, seed=311):
    """2 x 2: a cross-in-square church: four gabled arms, low corner bays, a drum and its dome."""
    H = 24
    def deco(extra):
        d = deco_of(bands(0, H + 14, every=7, thick=2, start=3)) if banded else Deco()
        for it in extra:
            d.add(it[0], it[1], **it[2])
        return d
    box(sc, oi + 0.2, oj + 0.2, 1.6, 1.6, H - 7, mat=wall, top=roof, deco=deco([(0, 'arch', dict(uc=6.5, v0=5, w=3, h=7))]), seed=seed)
    hip_roof(sc, oi + 0.2, oj + 0.2, 1.6, 1.6, H - 7, 4, mat=roof, overhang=0.03)
    arm = deco([(1, 'archdoor', dict(uc=6.1, v0=0, w=5, h=11, fill='wood', rim_mat='stone' if wall != 'stone' else 'marble')),
                (2, 'bifora', dict(uc=6.1, v0=10, w=6, h=9)), (1, 'arch', dict(uc=6.1, v0=15, w=3, h=6))])
    box(sc, oi + 0.62, oj + 0.06, 0.76, 1.88, H, mat=wall, top=roof, deco=arm, seed=seed + 1)
    box(sc, oi + 0.06, oj + 0.62, 1.88, 0.76, H, mat=wall, top=roof, deco=arm, seed=seed + 2)
    gable_roof(sc, oi + 0.62, oj + 0.06, 0.76, 1.88, H, 7, along='j', mat=roof, overhang=0.02, gable_mat=wall)
    gable_roof(sc, oi + 0.06, oj + 0.62, 1.88, 0.76, H, 7, along='i', mat=roof, overhang=0.02, gable_mat=wall)
    cylinder(sc, oi + 1.0, oj + 1.0, 0.4, H + 3, 13, mat=wall, top_mat=dome_mat, windows=drum_windows(8, 3, 10, 0.2),
             bands=((11, 13, 'light'),), seed=seed + 3)
    dome(sc, oi + 1.0, oj + 1.0, 0.44, H + 16, mat=dome_mat, squash=1.0, ribs=8, cap='gilt', lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.0, oj + 1.0, H + 16 + ZT * 0.44 - 1)


def church3(sc, oi, oj, primary):
    """3 x 3: a bigger church with five domes (one high, four low), brick and stone bands."""
    H = 24
    d = deco_of(bands(0, 60, every=7, thick=2, start=3))
    for f in (1, 2):
        d.add(f, 'arch', uc=centres(2.6 * 16, 5, 4), v0=8, w=3, h=9, rim_mat='marble')
    box(sc, oi + 0.2, oj + 0.2, 2.6, 2.6, H, mat='stone', top='terracotta', deco=d, seed=321, lit=0.74, shade=0.4)
    hip_roof(sc, oi + 0.18, oj + 0.18, 2.64, 2.64, H, 6, mat='terracotta', overhang=0.02)
    nx = deco_of(bands(0, 60, every=7, thick=2, start=3))
    nx.add(1, 'archdoor', uc=centres(1.0 * 16, 1), v0=0, w=6, h=14, fill='wood', rim_mat='marble')
    nx.add(2, 'archdoor', uc=centres(1.0 * 16, 1), v0=0, w=6, h=14, fill='wood', rim_mat='marble')
    nx.add(0, 'bifora', uc=centres(1.0 * 16, 1), v0=18, w=7, h=10)
    box(sc, oi + 1.0, oj + 0.08, 1.0, 2.84, H + 6, mat='stone', top='terracotta', deco=nx, seed=322, lit=0.74, shade=0.4)
    box(sc, oi + 0.08, oj + 1.0, 2.84, 1.0, H + 6, mat='stone', top='terracotta', deco=nx, seed=323, lit=0.74, shade=0.4)
    gable_roof(sc, oi + 1.0, oj + 0.08, 1.0, 2.84, H + 6, 8, along='j', mat='terracotta', overhang=0.02, gable_mat='stone')
    gable_roof(sc, oi + 0.08, oj + 1.0, 2.84, 1.0, H + 6, 8, along='i', mat='terracotta', overhang=0.02, gable_mat='stone')
    for (ci, cj) in [(0.6, 0.6), (2.4, 0.6), (0.6, 2.4), (2.4, 2.4)]:
        cylinder(sc, oi + ci, oj + cj, 0.3, H + 4, 8, mat='stone', top_mat='lead', windows=drum_windows(6, 2, 6, 0.2),
                 bands=((3, 5, 'brick', 0),), seed=324)
        dome(sc, oi + ci, oj + cj, 0.33, H + 12, mat='lead', squash=1.0, ribs=6, lo=0.12)
    cylinder(sc, oi + 1.5, oj + 1.5, 0.5, H + 8, 13, mat='stone', top_mat='lead', windows=drum_windows(10, 3, 10, 0.2),
             bands=((0, 2, 'brick', 0), (11, 13, 'light')), seed=325)
    dome(sc, oi + 1.5, oj + 1.5, 0.55, H + 21, mat='lead', squash=0.96, ribs=10, cap='gilt', lo=0.12)
    if primary:
        ov_cross(sc, oi + 1.5, oj + 1.5, H + 21 + ZT * 0.55 * 0.96 - 1)


LANDMARK_TOPS = {   # the catalogue's targets for the frame height h (the sprite's top above its anchor)
    'hagiaSophia': (200, 220), 'hagiaEirene': (120, 140), 'boukoleon': (110, 130), 'palaceHall': (90, 100),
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


def CATALOGUE():
    return LANDMARKS()
