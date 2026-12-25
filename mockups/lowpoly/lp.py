"""Folded-paper geometry. Everything is in GODOT coordinates (Y up, a model looks towards +Z);
every face gets its own corners (flat facets) and one colour."""
import sys, math, random
sys.path.insert(0, "/home/user/firefighter_multiplayer/mockups/kit")
from kit import *
from scipy.spatial import ConvexHull

rng = np.random.RandomState(7)
V = lambda *a: np.array(a[0] if len(a) == 1 else a, float)
UP = V(0, 1, 0)


def norm(v):
    v = np.asarray(v, float); n = np.linalg.norm(v); return v / n if n > 1e-9 else V(0, 1, 0)


def rot(yaw=0, pitch=0, roll=0):
    """degrees; yaw about Y, then pitch about X, roll about Z"""
    a, b, c = np.radians([yaw, pitch, roll])
    Y = V([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    X = V([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    Z = V([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Y @ X @ Z


class M:
    def __init__(self):
        self.t = []; self.c = []; self.g = []  # triangles, linear colours, glow flag

    def face(self, pts, col, j=0.07, glow=0):
        k = 1 + rng.uniform(-j, j)
        c = V(hexcol(col)) * k
        for i in range(1, len(pts) - 1):
            a, b, d = V(pts[0]), V(pts[i]), V(pts[i + 1])
            if np.linalg.norm(np.cross(b - a, d - a)) < 1e-8: continue
            self.t.append((a, b, d)); self.c.append(c); self.g.append(glow)

    def add(self, o, R=None, p=(0, 0, 0)):
        R = np.eye(3) if R is None else R
        for t in o.t: self.t.append(tuple(R @ v + V(p) for v in t))
        self.c += o.c; self.g += o.g; return self

    def hull(self, pts, col, j=0.07, glow=0):
        P = V(pts); h = ConvexHull(P)
        for s, eq in zip(h.simplices, h.equations):
            a, b, c = P[s]
            if np.dot(np.cross(b - a, c - a), eq[:3]) < 0: b, c = c, b
            self.face([a, b, c], col, j, glow)

    def box(self, c, size, R=None, col="#888888", ch=0.0, j=0.07, glow=0):
        R = np.eye(3) if R is None else R
        h = V(size) / 2; ch = min(ch, min(h) * 0.9)
        pts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    q = V(sx, sy, sz) * h
                    if ch > 0:
                        for ax in range(3):
                            w = q - V(sx, sy, sz) * ch; w[ax] = q[ax]; pts.append(w)
                    else:
                        pts.append(q)
        self.hull([R @ q + V(c) for q in pts], col, j, glow)

    def loft(self, rings, col, caps=True, j=0.07):
        """rings: list of lists of points (same count). col: one colour or one per band"""
        n = len(rings[0]); faces = []
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]; cc = col[i] if isinstance(col, list) else col
            for s in range(n):
                t = (s + 1) % n
                faces.append(([a[s], a[t], b[t]], cc)); faces.append(([a[s], b[t], b[s]], cc))
        if caps:
            for ring, flip, cc in ((rings[0], True, col[0] if isinstance(col, list) else col), (rings[-1], False, col[-1] if isinstance(col, list) else col)):
                m = sum(V(x) for x in ring) / n
                for s in range(n):
                    tri = [m, ring[s], ring[(s + 1) % n]]
                    faces.append((tri[::-1] if flip else tri, cc))
        vol = sum(np.dot(V(f[0]), np.cross(V(f[1]), V(f[2]))) for f, _ in faces)
        for f, cc in faces: self.face(f if vol >= 0 else f[::-1], cc, j)

    def seg(self, a, b, r0, r1=None, col="#888888", n=6, bulge=0.0, at=0.45, j=0.07, phase=0.3):
        a, b = V(a), V(b); r1 = r0 if r1 is None else r1
        d = norm(b - a); x = norm(np.cross(d, V(0, 0, 1) if abs(d[2]) < 0.9 else V(1, 0, 0))); y = np.cross(d, x)
        def ring(c, r, ph): return [c + (x * math.cos(2 * math.pi * s / n + ph) + y * math.sin(2 * math.pi * s / n + ph)) * r for s in range(n)]
        rings = [ring(a, r0, phase)]
        if bulge: rings.append(ring(a + (b - a) * at, (r0 + (r1 - r0) * at) * (1 + bulge), phase + math.pi / n))
        rings.append(ring(b, r1, phase))
        self.loft(rings, col, True, j)

    def path(self, pts, r, col, n=5, j=0.09):
        P = [V(p) for p in pts]; rings = []; x = None
        for i, p in enumerate(P):
            d = norm(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)])
            if x is None: x = norm(np.cross(d, V(0.3, 0.9, 0.2)))
            x = norm(x - d * np.dot(x, d)); y = np.cross(d, x)
            rings.append([p + (x * math.cos(2 * math.pi * s / n) + y * math.sin(2 * math.pi * s / n)) * r for s in range(n)])
        self.loft(rings, col, True, j)

    def rock(self, c, r, col, n=11, squash=(1, 0.7, 1), j=0.1):
        d = rng.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
        self.hull(V(c) + d * rng.uniform(0.75, 1.15, (n, 1)) * r * V(squash), col, j)


def spline(pts, step=0.14):
    """Catmull-Rom through the points"""
    P = [V(p) for p in pts]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1], P[i], P[i + 1], P[i + 2]; k = max(1, int(np.linalg.norm(c - b) / step))
        for s in range(k):
            t = s / k
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-2]); return out


def _mat(name):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF"); b.inputs["Roughness"].default_value = 0.9
    a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Color"
    m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m


def build(m, name):
    """M -> blender object (Godot coordinates turned into Blender ones)"""
    v = np.array(m.t).reshape(-1, 3); v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
    n = len(m.t)
    me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], np.arange(n * 3).reshape(n, 3).tolist()); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(_mat("lp")); me.materials.append(_mat("glow"))
    for p, g in zip(me.polygons, m.g): p.material_index = g; p.use_smooth = False
    paint(o, np.repeat(np.array(m.c), 3, axis=0))
    return o


def shade(objs, ground, dist=0.5, strength=0.7):
    """bake_ao, then one value per facet. Corners are pulled inwards while baking, so joints do not turn facets black"""
    keep = []
    for o in objs:
        n = len(o.data.vertices); v = np.empty(n * 3, np.float32); o.data.vertices.foreach_get("co", v); keep.append(v.copy())
        t = v.reshape(-1, 3, 3); t = t.mean(1, keepdims=True) * 0.4 + t * 0.6
        o.data.vertices.foreach_set("co", t.ravel()); o.data.update()
    bake_ao(objs, dist=dist, rays=32, strength=strength, ground=ground)
    for o, v in zip(objs, keep):
        o.data.vertices.foreach_set("co", v); o.data.update()
        n = len(o.data.vertices); d = np.empty(n * 4, np.float32); o.data.color_attributes["Color"].data.foreach_get("color", d)
        d = d.reshape(-1, 3, 4); d[:] = d.mean(1, keepdims=True); o.data.color_attributes["Color"].data.foreach_set("color", d.ravel())


def export(models, path, ground=True, ao=True, dist=0.5, strength=0.7):
    """models: {name: M}"""
    new()
    objs = [build(m, k) for k, m in models.items()]
    if ao: shade(objs, ground, dist, strength)
    save(path)
