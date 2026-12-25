"""Toy workshop: turned, sawn and sanded wooden parts, all with numpy. Z up, metres, models look towards -Y.
A Part keeps for every corner: position, normal, colour, wear (1 = edge where the paint is rubbed off) and its place in the plank
it was cut from (g, grain runs along g.z), so that the shader can show real grain, also on the sawn ends.
kind: paint, raw, tin, gloss, cord, cloth, felt, paper, glow, char, rubber = the materials in world.gd"""
import sys, os, json, struct, math
sys.path.insert(0, "/home/user/firefighter_multiplayer/mockups/kit")
import numpy as np
import bpy  # brings mathutils
from mathutils import Vector, Matrix, Euler
from mathutils.geometry import tessellate_polygon
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
rng = np.random.RandomState(7)


def hexcol(h):
    if not isinstance(h, str): return np.array(h, float)
    h = h.lstrip("#")
    return np.array([(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))])


class Part:
    def __init__(s, v, f, n=None, wear=None, col="#ffffff", kind="paint", g=None, grain="z", seed=None):
        s.v = np.asarray(v, float); s.f = np.asarray(f, int).reshape(-1, 3); k = len(s.v)
        s.n = normals(s.v, s.f) if n is None else np.asarray(n, float)
        s.w = np.zeros(k) if wear is None else np.asarray(wear, float)
        c = hexcol(col); s.c = np.tile(c, (k, 1)) if c.ndim == 1 else c
        s.kind = kind
        if g is None: g = s.v[:, {"z": [0, 1, 2], "x": [1, 2, 0], "y": [2, 0, 1]}[grain]]
        s.g = np.asarray(g, float).copy(); s.id = np.full(k, (rng.rand() if seed is None else seed))

    def at(s, pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
        """rot in degrees or a 3x3 matrix"""
        M = np.array(Euler([math.radians(a) for a in rot]).to_matrix()) if not isinstance(rot, np.ndarray) else rot
        s.v = (s.v * scale) @ M.T + np.array(pos, float)
        k = np.ones(3) * scale; n = (s.n / k) @ M.T; s.n = n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
        return s

    def copy(s):
        p = Part.__new__(Part)
        for k, x in s.__dict__.items(): p.__dict__[k] = x.copy() if isinstance(x, np.ndarray) else x
        return p

    def split(s, edge):
        """cuts triangles until no side is longer than edge (soft shadows need corners)"""
        for _ in range(9):
            a, b, c = (s.v[s.f[:, i]] for i in range(3)); L = np.stack([np.linalg.norm(b - a, axis=1), np.linalg.norm(c - b, axis=1), np.linalg.norm(a - c, axis=1)], 1)
            big = L.max(1) > edge
            if not big.any(): break
            # longest side only, but on both neighbours: mark sides that are the longest of a big triangle
            E = np.sort(np.stack([s.f[:, [0, 1]], s.f[:, [1, 2]], s.f[:, [2, 0]]], 1), 2); key = E[..., 0].astype(np.int64) * (len(s.v) + 1) + E[..., 1]
            cut = np.unique(key[np.arange(len(L)), L.argmax(1)][big]); i = np.searchsorted(cut, key); i = np.minimum(i, len(cut) - 1); m = cut[i] == key
            A, B = cut // (len(s.v) + 1), cut % (len(s.v) + 1); n0 = len(s.v)
            for k in ("v", "n", "c", "g"): x = s.__dict__[k]; s.__dict__[k] = np.concatenate([x, (x[A] + x[B]) / 2])
            for k in ("w", "id"): x = s.__dict__[k]; s.__dict__[k] = np.concatenate([x, (x[A] + x[B]) / 2])
            s.n /= np.maximum(np.linalg.norm(s.n, axis=1), 1e-9)[:, None]
            new = np.where(m, n0 + i, -1); out = []
            for t, q in zip(s.f, new):
                k = (q >= 0).sum()
                if k == 0: out.append(t); continue
                if k == 3: out += [[t[0], q[0], q[2]], [q[0], t[1], q[1]], [q[2], q[1], t[2]], [q[0], q[1], q[2]]]; continue
                r = int(np.argmax(q >= 0)) if k == 1 else int((np.argmin(q >= 0) + 1) % 3)
                t = np.roll(t, -r); q = np.roll(q, -r)
                if k == 1: out += [[t[0], q[0], t[2]], [q[0], t[1], t[2]]]
                else: out += [[q[0], t[1], q[1]], [t[0], q[0], q[1]], [t[0], q[1], t[2]]]
            s.f = np.array(out)
        return s


def c2(a, b): return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


def normals(v, f):
    n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3): np.add.at(n, f[:, i], c)
    return n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]


def group(parts, pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    for p in flat(parts): p.at(pos, rot, scale)
    return flat(parts)


def flat(x):
    return [x] if isinstance(x, Part) else [q for p in x for q in flat(p)]


def aim(d, up=(0, 0, 1)):
    """rotation that turns +Z towards d"""
    d = np.array(d, float); d /= np.linalg.norm(d); x = np.cross(np.array(up, float), d)
    if np.linalg.norm(x) < 1e-3: x = np.cross((0, 1, 0), d)
    x /= np.linalg.norm(x); return np.stack([x, np.cross(d, x), d], 1)


def fillet(pts, r, closed=True, steps=2):
    """rounds the corners of a 2D line. pts: (x, y[, own radius]). Gives points and wear (1 in the middle of an outer corner)"""
    pts = [p for i, p in enumerate(pts) if (i == 0 and not closed) or math.dist(p[:2], pts[i - 1][:2]) > 1e-6]
    n = len(pts); P, W = [], []; area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    for i in range(n):
        p = np.array(pts[i][:2], float); q = pts[i][2] if len(pts[i]) > 2 else r
        if (not closed and i in (0, n - 1)) or q <= 0: P.append(p); W.append(0); continue
        a, b = np.array(pts[i - 1][:2], float) - p, np.array(pts[(i + 1) % n][:2], float) - p; la, lb = np.linalg.norm(a), np.linalg.norm(b); a /= la; b /= lb
        if a @ b < -.94: P.append(p); W.append(0); continue
        ang = math.acos(np.clip(a @ b, -1, 1)); t = min(q / math.tan(ang / 2), la * .48, lb * .48); convex = ((-a)[0] * b[1] - (-a)[1] * b[0]) * area > 0
        st = max(steps, int(q / .05)); st += st % 2; s = p + a * t; e = p + b * t; cen = p + (a + b) / np.linalg.norm(a + b) * t / math.cos(ang / 2); rad = np.linalg.norm(s - cen)
        for k in range(st + 1):
            m = s + (e - s) * k / st - cen; m = cen + m / np.linalg.norm(m) * rad
            P.append(m); W.append(max(0, 1 - abs(k / st * 2 - 1)) ** .5 * (1 if convex else 0) * min(1, .06 / max(q, .001)) ** .3)
    return np.array(P), np.array(W)


def shape(outline, depth, b=.03, r=None, holes=(), **kw):
    """sawn from a plank: outline in XZ, thickness along Y, all edges sanded round (b). r = radius of the corners in the outline"""
    loops = []
    for k, o in enumerate([outline, *holes]):
        A = sum(o[i][0] * o[(i + 1) % len(o)][1] - o[(i + 1) % len(o)][0] * o[i][1] for i in range(len(o)))
        if (A > 0) != (k == 0): o = o[::-1]
        loops.append(fillet(o, b if r is None else r))
    V, F, W = [], [], []; caps = [[], []]; n0 = 0; s45 = math.sin(math.pi / 4)
    rings = [(-1, b), (-1 + b * (1 - s45) / (depth / 2), b * (1 - s45)), (-1 + b / (depth / 2), 0), (1 - b / (depth / 2), 0), (1 - b * (1 - s45) / (depth / 2), b * (1 - s45)), (1, b)]
    if LO[0]: rings = [rings[0], rings[1], rings[4], rings[5]]  # one edge less
    m_ = len(rings)
    for P, w in loops:
        n = len(P); e = np.roll(P, -1, 0) - P; e /= np.maximum(np.linalg.norm(e, axis=1), 1e-9)[:, None]; nn = np.stack([-e[:, 1], e[:, 0]], 1)
        a, c = np.roll(nn, 1, 0), nn; m = a + c; m /= np.maximum((m * c).sum(1), .3)[:, None]
        for k, (y, off) in enumerate(rings):
            Q = P + m * off; V.append(np.stack([Q[:, 0], np.full(n, y * depth / 2), Q[:, 1]], 1)); W.append(np.full(n, 0.0 if LO[0] else 1.0) if k in (1, m_ - 2) else w * (.0 if k in (0, m_ - 1) else 1))
            if k in (0, m_ - 1): caps[k > 0].append((n0 + k * n, Q))
        i = np.arange(n); j = (i + 1) % n
        for k in range(m_ - 1): a_, b_ = n0 + k * n, n0 + (k + 1) * n; F += [np.stack([a_ + i, b_ + j, a_ + j], 1), np.stack([a_ + i, b_ + i, b_ + j], 1)]
        n0 += m_ * n
    for side, c in enumerate(caps):
        idx = np.concatenate([np.arange(s, s + len(q)) for s, q in c]); t = np.array(tessellate_polygon([[Vector((x, z, 0)) for x, z in q] for _, q in c])); q = np.concatenate([q for _, q in c])
        ar = c2(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]); t = t[np.abs(ar) > 1e-12]; ar = ar[np.abs(ar) > 1e-12]
        fl = (ar < 0) != (side == 1); t[fl] = t[fl][:, ::-1]; F.append(idx[t])
    split = kw.pop("split", None); p = Part(np.concatenate(V), np.concatenate(F), wear=np.concatenate(W), **kw)
    return p.split(split) if split else p


def box(size, b=.03, r=None, **kw):
    x, y, z = size[0] / 2, size[1], size[2] / 2; b = min(b, x * .45, y * .45, z * .45)
    kw.setdefault("grain", "xyz"[int(np.argmax(size))]); return shape([(-x, -z), (x, -z), (x, z), (-x, z)], y, b, r, **kw)


def arc(r, a0, a1, n=20, c=(0, 0)): return [(c[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), c[1] + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), 0) for i in range(n + 1)]


LO = [False]  # simple edges (fences)
DETAIL = [1.0]  # less for things that stand far away
RING = [.14]  # longest piece of a turned part without a ring of corners (needed for the soft shadows)
def turn(prof, r=.02, seg=32, cols=None, col="#ffffff", ring=None, **kw):
    """turned on the lathe: prof = [(radius, height[, corner radius])] from bottom to top. cols = [(up to height, colour), ...] painted bands (put corners there)"""
    pr = [(max(p[0], 0), *p[1:]) for p in prof]; P, W = fillet([(x[0], x[1], *(x[2:])) for x in pr], r, closed=False)
    seg = max(8, int(seg * DETAIL[0]))
    k = np.ceil(np.linalg.norm(np.diff(P, axis=0), axis=1) / (ring or RING[0])).astype(int); k = np.maximum(k, 1); a_ = [(P[i] + (P[i + 1] - P[i]) * t / m, W[i] * (t == 0)) for i, m in enumerate(k) for t in range(m)] + [(P[-1], W[-1])]; P, W = np.array([x[0] for x in a_]), np.array([x[1] for x in a_])
    n = len(P); d = np.diff(P, axis=0); L = np.linalg.norm(d, axis=1); nn = np.stack([d[:, 1], -d[:, 0]], 1)  # outwards when going up
    mid = (P[:-1, 0] + P[1:, 0]) / 2; wn = nn * mid[:, None]; N = np.zeros_like(P); N[:-1] += wn; N[1:] += wn; N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    if P[0, 0] < 1e-6: N[0] = (0, -1 if d[0, 0] > abs(d[0, 1]) * .3 else 0) if N[0, 1] <= 0 else N[0]; N[0] = (0, np.sign(N[0, 1]) or -1)
    if P[-1, 0] < 1e-6: N[-1] = (0, 1)
    a = np.arange(seg) * 2 * math.pi / seg; ca, sa = np.cos(a), np.sin(a); V, NN, WW, C, F = [], [], [], [], []; k0 = 0; base = hexcol(col)
    def bandcol(h):
        for up, c in cols or []:
            if h < up: return hexcol(c)
        return base
    i = np.arange(seg); j = (i + 1) % seg
    for k in range(n - 1):
        c = bandcol((P[k, 1] + P[k + 1, 1]) / 2)
        for q in (k, k + 1): V.append(np.stack([P[q, 0] * ca, P[q, 0] * sa, np.full(seg, P[q, 1])], 1)); NN.append(np.stack([N[q, 0] * ca, N[q, 0] * sa, np.full(seg, N[q, 1])], 1)); WW.append(np.full(seg, W[q])); C.append(np.tile(c, (seg, 1)))
        lo, hi = k0, k0 + seg
        if P[k, 0] > 1e-6: F.append(np.stack([lo + i, lo + j, hi + j], 1))
        if P[k + 1, 0] > 1e-6: F.append(np.stack([lo + i, hi + j, hi + i], 1))
        if P[k, 0] <= 1e-6 and P[k + 1, 0] > 1e-6: pass
        k0 += 2 * seg
    return Part(np.concatenate(V), np.concatenate(F), np.concatenate(NN), np.concatenate(WW), np.concatenate(C), **kw)


def ball(r, seg=28, **kw): 
    m = max(5, int(seg * DETAIL[0]) // 2); return turn([(r * math.sin(math.pi * k / m), -r * math.cos(math.pi * k / m), 0) for k in range(m + 1)], 0, seg, **kw)


def dowel(a, b, r, r1=None, e=None, seg=16, **kw):
    """round stick from a to b"""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); e = min(r * .3, L * .2) if e is None else e; r1 = r if r1 is None else r1
    return turn([(0, 0), (r, 0, e), (r1, L, e), (0, L)], e, seg, **kw).at(a, aim(b - a))


def spline(pts, n=8, closed=False):
    P = np.array(pts, float); m = len(P); out = []
    for i in range(m if closed else m - 1):
        p = [P[(i + k) % m] if closed else P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2)]
        for t in np.arange(n) / n: out.append(.5 * (2 * p[1] + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3))
    if not closed: out.append(P[-1])
    return np.array(out)


def sweep(pts, r, seg=10, smooth=6, caps=True, flat_=1.0, **kw):
    """string, rope, hose, cloth roll along points. r = number or function of 0..1. g = (angle 0..1, radius, length)"""
    P = spline(pts, smooth) if smooth else np.array(pts, float); n = len(P); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); x = np.cross(T[0], (0, 0, 1.0)); x = np.cross(T[0], (1.0, 0, 0)) if np.linalg.norm(x) < .1 else x; V, N, G = [], [], []
    a = np.linspace(0, 2 * math.pi, seg + 1)
    for i in range(n):
        x = x - T[i] * (x @ T[i]); x /= np.linalg.norm(x); y = np.cross(T[i], x); q = r(i / (n - 1)) if callable(r) else r
        d = np.outer(np.cos(a), x) + np.outer(np.sin(a), y) * flat_; V.append(P[i] + d * q); N.append(d); G.append(np.stack([a / (2 * math.pi), np.full(seg + 1, q), np.full(seg + 1, s[i])], 1))
    i = np.arange(seg); F = []
    for k in range(n - 1): A, B = k * (seg + 1), (k + 1) * (seg + 1); F += [np.stack([A + i, A + i + 1, B + i + 1], 1), np.stack([A + i, B + i + 1, B + i], 1)]
    V, N, G = np.concatenate(V), np.concatenate(N), np.concatenate(G); m = len(V)
    if caps:
        V = np.concatenate([V, P[:1], P[-1:]]); N = np.concatenate([N, -T[:1], T[-1:]]); G = np.concatenate([G, G[:1], G[-1:]]); e = (n - 1) * (seg + 1)
        F += [np.stack([np.full(seg, m), i + 1, i], 1), np.stack([np.full(seg, m + 1), e + i, e + i + 1], 1)]
    return Part(V, np.concatenate(F), N, g=G, **kw)


def carve(fn, lo, hi, step, target=None, colf=None, wearf=None, **kw):
    """free form from a distance function (hands, dog, teddy)"""
    from skimage import measure
    ax = [np.arange(l - 2 * step, h + 2 * step, step) for l, h in zip(lo, hi)]; g = np.stack(np.meshgrid(*ax, indexing="ij"), -1); q = g.reshape(-1, 3)
    d = np.concatenate([fn(q[i:i + 300000]) for i in range(0, len(q), 300000)]).reshape(g.shape[:3]); v, f, _, _ = measure.marching_cubes(d, 0.0, spacing=(step,) * 3); v = v + np.array([a[0] for a in ax])
    if target and len(f) > target:
        import fast_simplification
        v, f = fast_simplification.simplify(v.astype(np.float32), f, 1 - target / len(f)); v = v.astype(float)
    e = step * .5; n = np.stack([fn(v + np.eye(3)[i] * e) - fn(v - np.eye(3)[i] * e) for i in range(3)], 1); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); bad = (c * n[f[:, 0]]).sum(1).mean() < 0
    if bad: f = f[:, ::-1]
    p = Part(v, f, n, wear=None if wearf is None else wearf(v), **kw)
    if colf is not None: p.c = colf(v)
    return p


def decal(outline, on, col, lift=.003, edge=.03, kind="paint", **kw):
    """paint on a curved surface: outline (x, z), on(x, z) -> y of the front surface (towards -Y)"""
    o = [Vector((p[0], p[1], 0)) for p in outline]; t = np.array(tessellate_polygon([o])); v = np.array([(p[0], 0, p[1]) for p in outline]); a = c2(v[t[:, 1]][:, [0, 2]] - v[t[:, 0]][:, [0, 2]], v[t[:, 2]][:, [0, 2]] - v[t[:, 0]][:, [0, 2]]); t[a < 0] = t[a < 0][:, ::-1]
    p = Part(v, t, np.tile((0., -1, 0), (len(v), 1)), col=col, kind=kind, **kw).split(edge); x, z = p.v[:, 0], p.v[:, 2]; e = 1e-3
    y = on(x, z); n = np.stack([(on(x + e, z) - on(x - e, z)) / (2 * e), -np.ones_like(x), (on(x, z + e) - on(x, z - e)) / (2 * e)], 1); n /= np.linalg.norm(n, axis=1)[:, None]
    p.v[:, 1] = y; p.v += n * lift; p.n = n; p.g = p.v.copy(); return p


def oval(x, z, rx, rz, n=24, rot=0):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot)); return [(x + rx * math.cos(a) * c - rz * math.sin(a) * s, z + rx * math.cos(a) * s + rz * math.sin(a) * c) for a in np.arange(n) * 2 * math.pi / n]


def band(pts, w, n=6):
    """a painted line: outline of a stroke with thickness w (number or function 0..1) along 2D points"""
    P = spline([(x, y, 0) for x, y in pts], n)[:, :2]; T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.stack([-T[:, 1], T[:, 0]], 1); k = np.linspace(0, 1, len(P)); q = np.array([w(t) if callable(w) else w * min(1, 1.2 * (1 - abs(2 * t - 1)) + .5) for t in k])[:, None] / 2
    return [tuple(x) for x in np.concatenate([P + N * q, (P - N * q)[::-1]])]


def ao(parts, dist=.6, rays=48, strength=.85, ground=True):
    import trimesh
    from trimesh.ray.ray_pyembree import RayMeshIntersector
    V, N, F, n = [], [], [], 0
    for p in parts: V.append(p.v); N.append(p.n); F.append(p.f + n); n += len(p.v)
    V, N, F = np.concatenate(V), np.concatenate(N), np.concatenate(F)
    B = V
    if ground: F = np.concatenate([F, [[n, n + 1, n + 2], [n, n + 2, n + 3]]]); B = np.concatenate([V, [[-99, -99, 0], [99, -99, 0], [99, 99, 0], [-99, 99, 0]]])
    T = RayMeshIntersector(trimesh.Trimesh(B, F, process=False)); r = np.random.RandomState(1); hit = np.zeros(n)
    for _ in range(rays):
        d = r.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; d += N * 1.02; d /= np.linalg.norm(d, axis=1)[:, None]
        o = V + N * .006; loc, ri, _ = T.intersects_location(o, d, multiple_hits=False)
        if len(ri): hit[ri] += np.clip(1 - np.linalg.norm(loc - o[ri], axis=1) / dist, 0, 1)
    k = 1 - strength * hit / rays; i = 0
    for p in parts: m = len(p.v); q = k[i:i + m, None]; p.c = p.c * (q ** np.array([.9, 1.0, 1.08])); i += m  # shadows a little warm


def save(name, parts, bake=True, **kw):
    """Writes out/<name>.glb. One surface per kind. Colours are stored as square roots (finer dark tones); the shader squares them"""
    parts = flat(parts)
    if bake: ao(parts, **kw)
    kinds = sorted({p.kind for p in parts}); blob = b""; views, acc, prims = [], [], []; tris = 0
    def add(a, ctype, typ, target, norm=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target)); blob += a.tobytes()
        d = dict(bufferView=len(views) - 1, componentType=ctype, count=len(a), type=typ)
        if typ == "VEC3" and ctype == 5126: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        if norm: d["normalized"] = True
        acc.append(d); return len(acc) - 1
    for m, k in enumerate(kinds):
        ps = [p for p in parts if p.kind == k]; n = 0; F = []
        for p in ps: F.append(p.f + n); n += len(p.v)
        cat = lambda f: np.concatenate([f(p) for p in ps]); yup = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1).astype(np.float32)
        F = np.concatenate(F).astype(np.uint32); tris += len(F); c = np.concatenate([np.sqrt(np.clip(cat(lambda p: p.c), 0, 1)), 1 - np.clip(cat(lambda p: p.w), 0, 1)[:, None]], 1).astype(np.float32); g = cat(lambda p: p.g); i = cat(lambda p: p.id)
        prims.append(dict(material=m, indices=add(F.ravel(), 5125, "SCALAR", 34963), attributes=dict(POSITION=add(yup(cat(lambda p: p.v)), 5126, "VEC3", 34962), NORMAL=add(yup(cat(lambda p: p.n)), 5126, "VEC3", 34962), COLOR_0=add(c, 5126, "VEC4", 34962), TEXCOORD_0=add(g[:, :2].astype(np.float32).copy(), 5126, "VEC2", 34962), TEXCOORD_1=add(np.stack([g[:, 2], i], 1).astype(np.float32), 5126, "VEC2", 34962))))
    blob += b"\0" * (-len(blob) % 4)
    j = json.dumps(dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=name)], meshes=[dict(primitives=prims, name=name)], materials=[dict(name=k) for k in kinds], buffers=[dict(byteLength=len(blob))], bufferViews=views, accessors=acc)).encode(); j += b" " * (-len(j) % 4)
    os.makedirs(OUT, exist_ok=True)
    with open(f"{OUT}/{name}.glb", "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x004E4942) + blob)
    print("saved", name, tris, "triangles", len(blob) // 1024, "KB"); return tris


def s_ball(P, c, r): return np.linalg.norm(P - np.array(c), axis=1) - r
def s_egg(P, c, r): q = (P - np.array(c)) / np.array(r); k = np.linalg.norm(q, axis=1); return (k - 1) * min(r)
def s_limb(P, a, b, r0, r1=None):
    a, b = np.array(a, float), np.array(b, float); r1 = r0 if r1 is None else r1; t = np.clip(((P - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); return np.linalg.norm(P - (a + t[:, None] * (b - a)), axis=1) - (r0 + (r1 - r0) * t)
def uni(a, b, k=.02): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def cut(a, b, k=.01): return -uni(-a, b, k)
