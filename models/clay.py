"""Clay helpers: everything is a lump from a distance function, gets wobbles, thumb dents and slightly uneven colour."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *
from mathutils import Quaternion

V = lambda *a: np.array(a, float)
def unit(v): v = np.array(v, float); return v / np.linalg.norm(v)
def rad(*a): return tuple(math.radians(x) for x in a)


# ---------- distance functions ----------
def curve(pts, n=8):
    """Catmull-Rom through pts (each may have a 4th value: the radius)"""
    p = np.array(pts, float); p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])

def s_path(P, pts, r=None, n=6, bend=True):
    """sausage through points (x,y,z,r)"""
    q = np.array([(*a[:3], a[3] if len(a) > 3 else r) for a in pts], float)
    if bend and len(q) > 2: q = curve(q, n)
    d = None
    for a, b in zip(q[:-1], q[1:]):
        e = s_limb(P, a[:3], b[:3], a[3], b[3]); d = e if d is None else np.minimum(d, e)
    return d

def frame(x, z):
    """3x3 with columns x', y', z'"""
    z = unit(z); x = np.array(x, float); x = unit(x - z * (x @ z)); return np.stack([x, np.cross(z, x), z], 1)
def loc(P, c, R): return (P - np.array(c)) @ R
def rotm(rx, ry, rz): return np.array(Euler(rad(rx, ry, rz)).to_matrix())
def s_torus(P, c, R, r, n=(0, 0, 1), sq=(1, 1)):
    q = loc(P, c, frame((1, 0, 0) if abs(n[0]) < .9 else (0, 1, 0), n)); q[:, 0] /= sq[0]; q[:, 1] /= sq[1]
    return np.hypot(np.hypot(q[:, 0], q[:, 1]) - R, q[:, 2]) - r
def s_puck(P, c, R, h, n=(0, 0, 1), r=.01):
    """flat round pat of clay, h = half thickness"""
    q = loc(P, c, frame((1, 0, 0) if abs(n[0]) < .9 else (0, 1, 0), n))
    a, b = np.hypot(q[:, 0], q[:, 1]) - R + r, np.abs(q[:, 2]) - h + r
    return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r
def s_slab(P, c, half, R=None, r=.02): return s_box(loc(P, c, R) if R is not None else P - np.array(c), (0, 0, 0), half, r)
def both(a, b, k=.01): return -join_soft(-a, -b, k)
def band(body, z, h, thick=.02, k=.012):
    """a strip of clay pressed around a body. z may be a function of P"""
    return lambda P: both(body(P) - thick, np.abs(P[:, 2] - (z(P) if callable(z) else z)) - h, k)


# ---------- meshes ----------
def lump(name, fn, lo, hi, step, target):
    """like sdf() of the kit, but only looks closely near the surface: much faster"""
    from skimage import measure
    from scipy.ndimage import map_coordinates
    k = 4; lo = np.array(lo, float) - 2 * step; n = [int(math.ceil((h + 2 * step - l) / step / k)) * k + 1 for l, h in zip(lo, hi)]
    c = [np.arange(0, m, k) for m in n]; G = np.stack(np.meshgrid(*c, indexing="ij"), -1); dc = fn(G.reshape(-1, 3) * step + lo).reshape(G.shape[:3])
    near = np.abs(dc) < k * step * 1.9; cell = np.zeros([len(q) - 1 for q in c], bool)
    for a in (0, 1):
        for b in (0, 1):
            for d in (0, 1): cell |= near[a:near.shape[0] - 1 + a, b:near.shape[1] - 1 + b, d:near.shape[2] - 1 + d]
    full = np.repeat(np.repeat(np.repeat(np.where(dc < 0, -1.0, 1.0).astype(np.float32), k, 0), k, 1), k, 2)[:n[0], :n[1], :n[2]]
    m = np.zeros(n, bool); up = np.repeat(np.repeat(np.repeat(cell, k, 0), k, 1), k, 2)
    for a in (0, 1):
        for b in (0, 1):
            for d in (0, 1): m[a:a + up.shape[0], b:b + up.shape[1], d:d + up.shape[2]] |= up
    i = np.argwhere(m); full[m] = np.concatenate([fn(i[j:j + 300000] * step + lo) for j in range(0, len(i), 300000)])
    v, f, _, _ = measure.marching_cubes(full, 0.0, spacing=(step,) * 3, mask=None); v = v + lo
    if target and len(f) > target:
        import fast_simplification
        v, f = fast_simplification.simplify(v.astype(np.float32), f, 1 - target / len(f))
    me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], f.tolist()); me.validate(); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); fix_normals(o); smooth(o); return o
def tint(o, c, seed=0, amount=1.0, cols=None):
    P = np.array([v.co[:] for v in o.data.vertices]) if len(o.data.vertices) else np.zeros((0, 3))
    b = np.tile(hexcol(c), (len(P), 1)) if cols is None else cols
    n1, n2, n3 = noise3(P, 4, seed), noise3(P + 7, 13, seed + 1), noise3(P * V(1, 1, 3) + 3, 5, seed + 2)
    b = b * (1 + amount * (.20 * (n1 - .5) + .14 * (n2 - .5)))[:, None]
    s = (np.clip((n3 - .68) / .2, 0, 1) * .10 * amount)[:, None]
    paint(o, np.clip(b * (1 - s) + s * V(.62, .52, .40), 0, 1)); return o

def dent(o, n, r, depth, seed=0, zmin=None):
    """presses n thumbs into the mesh: real geometry"""
    if not n: return o
    me = o.data; k = len(me.vertices); co = np.empty(k * 3, np.float32); no = np.empty(k * 3, np.float32)
    me.vertices.foreach_get("co", co); me.vertices.foreach_get("normal", no); co = co.reshape(-1, 3).astype(float); no = no.reshape(-1, 3)
    rng = np.random.RandomState(seed + 11); add = np.zeros_like(co)
    for i in rng.randint(0, k, n):
        if zmin is not None and co[i, 2] < zmin: continue
        rr = r * rng.uniform(.7, 1.35); ax = unit(rng.normal(size=3)); q = co - co[i]
        d = np.sqrt(np.maximum((q * q).sum(1) + .9 * (q @ ax) ** 2, 0)) / rr
        w = np.where(d < 1, (1 - d * d) ** 2, 0) - .22 * np.exp(-((d - 1.08) / .2) ** 2)
        add -= no[i] * (w * np.clip(no @ no[i] * 1.6 - .3, 0, 1) * depth * rng.uniform(.6, 1.3))[:, None]
    me.vertices.foreach_set("co", (co + add).astype(np.float32).ravel()); me.update(); return o

Q = 1.0  # share of triangles to keep
def clay(name, fn, c, step=.02, target=None, wob=.008, wf=5, seed=0, dents=0, dr=.06, dd=.012, rough=.8, col=None, lo=None, hi=None, area=((-1.6, -1.6, -.3), (1.6, 1.6, 2.6)), mott=1.0):
    if lo is None:
        s = max((b - a) for a, b in zip(*area)) / 44
        g = np.stack(np.meshgrid(*[np.arange(a, b + s, s) for a, b in zip(*area)], indexing="ij"), -1).reshape(-1, 3)
        d = fn(g); k = g[d < max(s, d.min() + s * 1.2)]; lo, hi = k.min(0) - s * .9, k.max(0) + s * .9
    f = (lambda P: fn(P) + wob * 2 * (noise3(P, wf, seed) - .5)) if wob else fn
    try: o = lump(name, f, lo, hi, step, int(target * Q) if target else None)
    except ValueError as e: raise ValueError('%s %s %s: %s' % (name, lo, hi, e))
    dent(o, dents, dr, dd, seed); color(o, c, rough)
    cols = col(np.array([v.co[:] for v in o.data.vertices])) if col else None
    return tint(o, c, seed, mott, cols)

def place(objs, pos=(0, 0, 0), rot=(0, 0, 0), size=1.0):
    """moves a group of objects; rot in degrees"""
    M = Matrix.Translation(pos) @ Euler(rad(*rot)).to_matrix().to_4x4() @ Matrix.Scale(size, 4)
    for o in objs: o.matrix_basis = M @ o.matrix_basis
    return objs

def finish(objs, file, dist=.6, strength=.85, ground=True, rays=64):
    """joins by material, shades, saves"""
    objs = [o for o in objs if o]; bake_ao(objs, dist, rays, strength, ground)
    groups = {}
    for o in objs: groups.setdefault(o.data.materials[0].name, []).append(o)
    out = [join(g, "%s_%d" % (file, i)) for i, g in enumerate(groups.values())]
    save(os.path.join(HERE, "..", "assets", "clay", file + ".glb"), out); return out


# ---------- hands: three fat fingers and a thumb ----------
def grip(c, t, R, wrist, col, s=1.0, thumb=1, step=.012, target=2600, up=None, seed=0, cuff=None, curl=235):
    """A hand around a stick through c along t with radius R. wrist = where the arm ends. thumb = +1/-1: side along t. up = thumb sticks out this way.
    swap the winding of the fingers by giving a negative s"""
    flip = 1 if s > 0 else -1; s = abs(s); c = V(*c); t = unit(t); w = V(*wrist)
    a = c - w; a = unit(a - t * (a @ t)); b = np.cross(t, a) * flip; fr = .040 * s; gap = .073 * s
    pc = c - a * (R + .045 * s)
    def at(th, off, r): th = math.radians(th); return c + t * off + r * (-a * math.cos(th) + b * math.sin(th))
    palm = np.stack([t, a, np.cross(t, a)], 1)
    fingers = [[(*at(th, gap * i * (1 - .10 * k / 4), R + fr * (1.05 if k else .9)), fr * (1.08 - .05 * k)) for k, th in enumerate(np.linspace(35, curl + 10 * i, 6))] for i in (-1, 0, 1)]
    off = thumb * gap * 1.55
    if up is None:  # thumb lies along the stick
        th = [(*at(x, thumb * gap * y, R + fr * z), fr * w) for x, y, z, w in ((-20, .5, .5, 1.25), (-62, 1.25, 1.0, 1.25), (-84, 2.05, 1.1, 1.12), (-92, 2.8, 1.05, 1.25))]
    else:
        u = unit(up); p0 = pc + t * off * .55; th = [(*p0, fr * 1.2), (*(p0 + t * off * .5 + u * .05 * s + a * .02), fr * 1.25), (*(p0 + t * off * .45 + u * .115 * s + a * .03 * s), fr * 1.30), (*(p0 + t * off * .4 + u * .165 * s), fr * 1.42)]
    def f(P):
        d = join_soft(s_slab(P, pc, (.115 * s, .05 * s, .085 * s), palm, .045 * s), s_limb(P, pc - a * .02 * s, w, .062 * s, .058 * s), .05 * s)
        for q in fingers: d = join_soft(d, s_path(P, q, n=4), .007 * s)
        return join_soft(d, s_path(P, th, n=4), .014 * s)
    m = .33 * s + R; mid = (c + w) / 2; e = np.abs(c - w) / 2 + m
    out = [clay("hand", f, col, step, target, .003 * s, 12, seed, 8, .04 * s, .004 * s, lo=mid - e, hi=mid + e)]
    if cuff:
        n = unit(w - pc); out.append(clay("cuff", lambda P: join_soft(s_torus(P, w - n * .005, .062 * s, .034 * s, n), s_torus(P, w + n * .035 * s, .066 * s, .034 * s, n), .008), cuff, step * 1.2, target // 4, .004, 12, seed, 3, .04, .006, lo=w - .16 * s, hi=w + .16 * s))
    return out


# ---------- pieces that move ----------
def part(name, objs, pivot=(0, 0, 0), parent=None):
    """Makes one object of many, which turns around pivot. In Godot it is a node with this name"""
    for o in objs:
        apply(o); o.data.transform(o.matrix_basis); o.matrix_basis = Matrix.Identity(4); o.data.transform(Matrix.Translation(-Vector(pivot)))
    o = join(objs, name) if len(objs) > 1 else objs[0]; o.name = name; o.location = pivot
    if parent: o.parent = parent; o.location = Vector(pivot) - parent.location
    return o

def rest_uv(o, mask=0.0):
    """Remembers where every corner is before the skeleton bends the mesh, so that the thumb prints stick (shader: rest = true).
    mask: how much of the tint colour it takes, a number or f(P) -> (N,)"""
    me = o.data; P = np.array([(o.matrix_basis @ v.co)[:] for v in me.vertices]); m = mask(P) if callable(mask) else np.full(len(P), mask)
    i = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", i)
    for n, uv in (("rest", np.stack([P[:, 0], 1 - P[:, 2]], 1)), ("rest2", np.stack([-P[:, 1], 1 - m], 1))):  # Godot's axes; v is turned over by the export
        l = me.uv_layers.get(n) or me.uv_layers.new(name=n); l.data.foreach_set("uv", uv[i].astype(np.float32).ravel())
    return o

def write(file, objs):
    save(os.path.join(HERE, "..", "assets", "clay", file + ".glb"), objs)
