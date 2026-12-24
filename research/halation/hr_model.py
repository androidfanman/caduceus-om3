"""Halation Radius (hr_run, Tight / Medium / Wide): the exact integer model of the firmware pass, step for step as
hradius.s does it.

Buffer as v0.40 (YCbYCr 4:2:2, W pixels a row, a multiple of 4, `pitch` bytes a row). Radius r = 1, 2, 3.
  grid   16 x 16 px cells (8 pairs x 16 rows): GW = (W + 15) >> 4, GH = (H + 15) >> 4; a 64 px grid
         GW6 = (W + 63) >> 6, GH6 = (H + 63) >> 6 for the bright-frame decision
  A.     rows 0, 4, 8, ..: per cell Ef += sum of max(0, Y0 - T), Qf += sum of Y0 >> 2 (u16)
  w      B = 4 Qf // N (N = the cell's sampled rows x its pairs; a full cell 32: Qf >> 3), w = min(255, 2 (255 - B))
  skip   E6[i][j] = 2 x the sum of the 4 x 4 cells' Ef (the 64 px excess); v6 = (blur(E6, 3) (256 - MIX) + blur(E6, 10) MIX + 128) >> 8; u6 by v0.40's table; n = cells with
         u6 >= COV_U; n >= n_hi: no halation; sc as v0.40
  B.     v = (32 Ef GAIN + 128) >> 8; across every row: forward v[i] = max(v[i], (v[i-1] D) >> 8), then back the same
         from the right; then down every column, forward and back; then one [1 2 1] pass across and down (v0.40's
         hl_blur, edges repeated, rounded)
  map    u by v0.40's table; g = (((u gmax) >> 8) sc) >> 8
  C.     bands: rows 0..7 (cell row 0 alone), rows 8 + 16 k .. 23 + 16 k (cell rows k, k + 1; wy = (y - 8) & 15),
         then the last rows (cell row GH - 1 alone); segments j = 0..GW of the pairs [0, 4), [8 j - 4, 8 j + 4),
         [8 GW - 4, pairs); a segment's ends lerped down ((16 a + (b - a) wy + 8) >> 4), its pairs across
         ((8 a + 4 + i (b - a)) >> 3); v0.40's paint; pairs with g <= 1 left as they are.
A big photo (W > 5184 or H > 3888: High Res Shot, #229): A and B as on a photo of half the size, its rows 0, 2, 4, .. and pairs
0, 2, 4, .. (32 px cells, 32 samples each), with D, GAIN and the decision's grid for the photo's size (BIG_D); then up2 makes C's 16 px cells from the map.
`edge`: the 128 MB bus window's edge, in bytes from the buffer's start. A row across it is not counted in A; in C a
normal photo's is left as it is, a big one's only where the segment holds the edge.
GAIN = 66 (the owner's research tune_one.py, Medium's edge glow matched to Bloom's); D = 81, 144, 192 (round(256 exp(-16 ln 10 / R)) for
R = 32, 64, 128 px: the glow falls to 10 % at R px)."""
import sys, pathlib
import numpy as np
UP = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(UP / 'research/halation'))
sys.path.insert(0, str(UP / 'firmware'))
import model  # noqa: E402  (v0.40's)
from halation import T, BLUR, BLUR2, MIX, GMAX, KY, KCB, KCR, WMUL, COV_U, COV_LO, COV_HI, tables  # noqa: E402

GAIN = 66
D = {1: 81, 2: 144, 3: 192}
RADIUS_PX = {1: 32, 2: 64, 3: 128}
NW, NH = 5184, 3888                # the largest normal photo; a big one is at most twice that each way
BIG_D = (   # up to (W, H): D = round(256 exp(-32 ln 10 / R)) with R = 32, 64, 128 px x the size; the bright-frame
            # decision's grid: cells a side and its E6 factor (x 16), so that it is near 64 px on a
    # normal photo; GAIN by radius (hr_match.py)
    (6480, 4860, {1: 32, 2: 91, 3: 152}, 2, 128, {1: 78, 2: 110, 3: 130}),    # 5760 x 4320, 1.11 x
    (9216, 6912, {1: 59, 2: 123, 3: 178}, 3, 57, {1: 80, 2: 96, 3: 98}),      # 8160 x 6120, 1.57 x
    (2 * NW, 2 * NH, D, 4, 32, {1: GAIN, 2: GAIN, 3: GAIN}))                  # 10368 x 7776, 2 x
_lo, _hi = (np.frombuffer(x, np.uint8).astype(np.int64) for x in tables())


def u_of(v):
    return np.where(v < 1024, _lo[np.minimum(v >> 2, 255)], _hi[np.minimum(v >> 8, 255)])


def fits(W, H):
    return W <= 2 * NW and H <= 2 * NH


def big(W, H):
    return W > NW or H > NH


def up2(A, GH, GW):
    """The GH x GW grid of half the cell size: between the four nearest centers, (9 a + 3 b + 3 c + d + 8) >> 4."""
    def near(n, m):
        i = np.arange(n)
        return i >> 1, np.clip((i >> 1) + np.where(i & 1, 1, -1), 0, m - 1)
    r, r1 = near(GH, A.shape[0]); c, c1 = near(GW, A.shape[1])
    s = 3 * A[r] + A[r1]
    return (3 * s[:, c] + s[:, c1] + 8) >> 4


def halate(buf, W, H, pitch, level, r, edge=None):
    """In place. -> 'off' (bright frame), 'none' (no g >= 2) or 'done'."""
    b = np.asarray(buf, np.uint8)
    P = b[:H * pitch].reshape(H, pitch)[:, :2 * W].reshape(H, W // 2, 4)
    full, is_big = (W, H), big(W, H)
    S = P
    d, f6, k6, gain = D[r], 4, 32, GAIN
    if is_big:
        S = P[::2, ::2]
        W, H = W // 2, (H + 1) // 2
        ds, f6, k6, gs = next(t[2:] for t in BIG_D if full[0] <= t[0] and full[1] <= t[1])
        d, gain = ds[r], gs[r]
    pairs = W // 2
    GW, GH = (W + 15) >> 4, (H + 15) >> 4
    GW6, GH6 = -(-GW // f6), -(-GH // f6)
    ys = np.arange(0, H, 4)
    y0 = S[ys, :, 0].astype(np.int64)
    at = -1                                       # the row across the window's edge, and the edge's pair in it
    if edge is not None and 0 < edge % pitch < 2 * full[0]:
        at, at_pair = edge // pitch, edge % pitch // 4
    cs = np.arange(0, pairs, 8)
    exc = np.add.reduceat(np.where(y0 > T, y0 - T, 0), cs, axis=1)
    qc = np.add.reduceat(y0 >> 2, cs, axis=1)
    crossed = ys * (2 if is_big else 1) == at
    exc[crossed] = 0; qc[crossed] = 0
    Ef = np.zeros((GH, GW), np.int64); Qf = np.zeros((GH, GW), np.int64)
    np.add.at(Ef, ys >> 4, exc); np.add.at(Qf, ys >> 4, qc)
    assert Ef.max() < 65536 and Qf.max() < 65536
    rows = (np.minimum(16, H - 16 * np.arange(GH)) + 3) >> 2
    pc = np.minimum(8, pairs - 8 * np.arange(GW))
    N = rows[:, None] * pc[None, :]
    Bm = np.where(N == 32, Qf >> 3, (4 * Qf) // N)
    w = np.minimum(255, WMUL * (255 - Bm))
    # the bright-frame decision
    E6 = np.zeros((GH6, GW6), np.int64)
    np.add.at(E6, (np.arange(GH)[:, None] // f6, np.arange(GW)[None, :] // f6), Ef)
    assert E6.max() < 65536
    E6 = (E6 * k6) >> 4
    assert E6.max() < 65536
    v6 = (model.blur_n(E6, BLUR) * (256 - MIX) + model.blur_n(E6, BLUR2) * MIX + 128) >> 8
    n = int((u_of(v6) >= COV_U).sum()); cells6 = GW6 * GH6
    n_lo, n_hi = cells6 * COV_LO // 100, cells6 * COV_HI // 100
    if n >= n_hi:
        return 'off'
    sc = 256 if n <= n_lo else ((n_hi - n) * 256) // (n_hi - n_lo)
    # B: the peak-preserving spread
    v = (32 * Ef * gain + 128) >> 8
    for i in range(1, GW):
        v[:, i] = np.maximum(v[:, i], (v[:, i - 1] * d) >> 8)
    for i in range(GW - 2, -1, -1):
        v[:, i] = np.maximum(v[:, i], (v[:, i + 1] * d) >> 8)
    for i in range(1, GH):
        v[i] = np.maximum(v[i], (v[i - 1] * d) >> 8)
    for i in range(GH - 2, -1, -1):
        v[i] = np.maximum(v[i], (v[i + 1] * d) >> 8)
    v = model.blur_n(v, 1)
    G = (((u_of(v) * GMAX[level]) >> 8) * sc) >> 8
    if G.max() < 2:
        return 'none'
    # C: lerp and paint
    if is_big:
        W, H = full
        pairs, GW, GH = W // 2, (W + 15) >> 4, (H + 15) >> 4
        G, w = up2(G, GH, GW), up2(w, GH, GW)
    f = np.arange(H) - 8
    r0 = np.clip(f >> 4, 0, GH - 1); r1 = np.minimum(r0 + 1, GH - 1); wy = (f & 15)[:, None]
    def down(A):
        mid = (16 * A[r0] + (A[r1] - A[r0]) * wy + 8) >> 4
        out = np.where((f < 0)[:, None], A[0][None, :], mid)
        return np.where(((f >= 0) & ((f >> 4) >= GH - 1))[:, None], A[GH - 1][None, :], out)
    q = np.arange(pairs); qq = np.maximum(q - 4, 0)
    k = np.minimum(qq >> 3, GW - 1); i = qq & 7; k1 = np.minimum(k + 1, GW - 1)
    def across(L):
        v_ = np.where(k >= GW - 1, L[:, [GW - 1]], (8 * L[:, k] + 4 + i * (L[:, k1] - L[:, k])) >> 3)
        return np.where(q < 4, L[:, [0]], v_)
    g = across(down(G)); wp = across(down(w))
    gm = np.where(g > 1, g, 0)
    if at >= 0:
        seg = (q + 4) >> 3
        gm[at, (seg == (at_pair + 4) >> 3) & (at_pair & 7 != 4) if is_big else slice(None)] = 0
    c = (gm * wp) >> 8
    Y0 = P[..., 0].astype(np.int64); Y1 = P[..., 2].astype(np.int64)
    Cb = P[..., 1].astype(np.int64); Cr = P[..., 3].astype(np.int64)
    P[..., 0] = Y0 + (((255 - Y0) * gm * KY) >> 16)
    P[..., 2] = Y1 + (((255 - Y1) * gm * KY) >> 16)
    P[..., 1] = np.clip(Cb + ((c * KCB) >> 8), 0, 255)
    P[..., 3] = np.clip(Cr + ((c * KCR) >> 8), 0, 255)
    return 'done'
