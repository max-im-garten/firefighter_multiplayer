"""Helpers for the realistic look, on top of mockups/kit"""
import sys, os, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "..", "kit"))
from kit import *
from kit import _obj, _mats
from mathutils.bvhtree import BVHTree
V = Vector
_named = {}


import kit as _kit
_apply = _kit.apply
def apply(o): return _apply(o) if len(o.modifiers) else o
_kit.apply = apply
def rest(o):
    """takes a finished part out of the scene, everything gets much faster"""
    if o.name in bpy.context.scene.collection.objects: bpy.context.scene.collection.objects.unlink(o)
    return o
def wake(L):
    for o in L: bpy.context.scene.collection.objects.link(o)


def out(n): return os.path.join(HERE, "out", n + ".glb")


def mat(o, name, c="#ffffff", var=0.0, seed=0):
    """Material by name (world.gd gives every name its surface) plus one colour in the corners"""
    apply(o); m = _named.get(name)
    try: m and m.name
    except ReferenceError: m = None
    if m is None: m = bpy.data.materials.new(name); _named[name] = m
    o.data.materials.clear(); o.data.materials.append(m); k = np.array(hexcol(c)) * (1 + (random.uniform(-var, var) if var else 0))
    paint(o, np.tile(k, (len(o.data.vertices), 1))); return o


def pipe(name, points, r, seg=12, closed=False, res=4):
    """like the one in the kit, with fewer triangles"""
    c = bpy.data.curves.new(name, "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = max(0, seg // 4 - 1); c.use_fill_caps = True; c.resolution_u = res
    s = c.splines.new("NURBS"); s.points.add(len(points) - 1); s.use_endpoint_u = not closed; s.use_cyclic_u = closed; s.order_u = min(4, len(points)); s.resolution_u = res
    for p, q in zip(s.points, points): p.co = (*q, 1)
    return to_mesh(_obj(name, c))


def coords(o): a = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", a); return a.reshape(-1, 3).astype(float)
def world(o): M = np.array(o.matrix_basis); p = coords(o); return p @ M[:3, :3].T + M[:3, 3]
def normals(o): a = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("normal", a); return a.reshape(-1, 3).astype(float)
def set_coords(o, p): o.data.vertices.foreach_set("co", np.asarray(p, np.float32).ravel()); o.data.update()
def cols(o): a = np.empty(len(o.data.vertices) * 4, np.float32); o.data.color_attributes["Color"].data.foreach_get("color", a); return a.reshape(-1, 4)[:, :3]


def uv(o, per_vertex, name="UVMap"):
    """per_vertex (N,2). glTF turns v over, so that Godot gets exactly these numbers"""
    l = o.data.uv_layers.get(name) or o.data.uv_layers.new(name=name); i = np.empty(len(o.data.loops), np.int32); o.data.loops.foreach_get("vertex_index", i)
    d = np.asarray(per_vertex, np.float32)[i]; d[:, 1] = 1 - d[:, 1]; l.data.foreach_set("uv", d.ravel())


def bake(o):
    """moves the place and turn of the object into its corners"""
    apply(o); o.data.transform(o.matrix_basis); o.matrix_basis = Matrix.Identity(4); return o


def xf(o, M): o.matrix_basis = M @ o.matrix_basis; return bake(o)


def param(name, f, nu, nv, closed=False, keep=None, thick=0.0, bevel=0.0, inward=True):
    """surface f(u, v) with u, v in 0..1"""
    U, W = np.meshgrid(np.arange(nu) / (nu if closed else nu - 1), np.arange(nv) / (nv - 1), indexing="ij"); P = f(U.ravel(), W.ravel())
    F = [(i * nv + j, ((i + 1) % nu) * nv + j, ((i + 1) % nu) * nv + j + 1, i * nv + j + 1) for i in range(nu if closed else nu - 1) for j in range(nv - 1)]
    if keep is not None: k = keep(U.ravel(), W.ravel()); F = [q for q in F if all(k[x] for x in q)]
    o = poly(name, P.tolist(), F); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-4); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS"); bm.to_mesh(o.data); bm.free()
    fix_normals(o); smooth(o)
    if thick: mod(o, "SOLIDIFY", thickness=thick, offset=-1 if inward else 1)
    if bevel: mod(o, "BEVEL", width=bevel, segments=2, limit_method="ANGLE", angle_limit=1.0)
    return apply(o)


def bvh(objs):
    vs, fs, n = [], [], 0
    for o in objs:
        p = world(o); vs += p.tolist(); fs += [tuple(i + n for i in q.vertices) for q in o.data.polygons]; n += len(p)
    return BVHTree.FromPolygons(vs, fs)


def _lift(H, rounds=12):
    """a stiff cloth lies on the high places and spans the low ones"""
    from scipy import ndimage as ndi
    base = H.copy()
    for _ in range(rounds): H = np.maximum(base, ndi.gaussian_filter(H, 1.2, mode="nearest"))
    return ndi.gaussian_filter(H, .7, mode="nearest")


def patch(name, tree, c, n, up, w, h, off=.004, thick=.006, step=.012, bevel=.002, stiff=10, shape=None):
    """A pocket, flap or badge, laid on a surface. c = in front of it, n = direction it looks to"""
    c, n, up = V(c), V(n).normalized(), V(up); x = up.cross(n).normalized(); up = n.cross(x); a, b = max(3, int(w / step) + 1), max(3, int(h / step) + 1); H = np.full((a, b), np.nan)
    pts = [[c + x * (i / (a - 1) - .5) * w + up * (j / (b - 1) - .5) * h for j in range(b)] for i in range(a)]
    for i in range(a):
        for j in range(b):
            r = tree.ray_cast(pts[i][j] + n * .15, -n, .5)
            if r[0] is not None: H[i, j] = (r[0] - pts[i][j]).dot(n)
    if np.isnan(H).all(): print("patch misses", name); H[:] = 0
    H[np.isnan(H)] = np.nanmin(H); H = _lift(H, stiff); v = [pts[i][j] + n * (H[i, j] + off) for i in range(a) for j in range(b)]
    f = [(i * b + j, (i + 1) * b + j, (i + 1) * b + j + 1, i * b + j + 1) for i in range(a - 1) for j in range(b - 1) if shape is None or shape((i + .5) / (a - 1), (j + .5) / (b - 1))]
    o = poly(name, v, f); smooth(o); mod(o, "SOLIDIFY", thickness=thick, offset=1); mod(o, "BEVEL", width=bevel, segments=2, limit_method="ANGLE", angle_limit=1.0); return apply(o)


def ribbon(name, tree, path, center, w, off=.004, thick=.004, step=.015, closed=False, stiff=8, normal=None, bevel=.0012, lift=.06):
    """A belt or strap along points near a surface. center(p) = point inside the body, so that we know where outside is"""
    P = [V(p) for p in path]; n = len(P); dense = []
    for i in range(n if closed else n - 1):
        p0, p1, p2, p3 = (P[(i + k) % n] if closed else P[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2)); m = max(2, int((p2 - p1).length / step))
        for q in range(m): t = q / m; dense.append(.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    if not closed: dense.append(P[-1])
    m = len(dense); nr, H = [], np.zeros((m, 3)); k = 3
    for i, p in enumerate(dense):
        t = dense[(i + 1) % m if closed else min(i + 1, m - 1)] - dense[i - 1 if closed else max(i - 1, 0)]; t.normalize(); o = V(normal(p)) if normal else p - V(center(p)); o = (o - t * o.dot(t)).normalized(); s = t.cross(o); nr.append((o, s))
        for j in range(3):
            q = p + s * w * (j - 1) * .5; r = tree.ray_cast(q + o * .12, -o, .3) if normal or center is None else tree.ray_cast(q - o * max(.03, (p - V(center(p))).dot(o) * .75), o, .4); H[i, j] = (r[0] - q).dot(o) if r[0] is not None else np.nan
    bad = np.isnan(H); H[bad] = np.nanmedian(H) if not bad.all() else 0; H = np.repeat(H.max(1)[:, None], 3, 1) * .7 + H * .3; H = np.minimum(H, np.median(H) + lift)
    from scipy import ndimage as ndi
    base = H.copy(); md = "wrap" if closed else "nearest"
    for _ in range(stiff): H = np.maximum(base, ndi.gaussian_filter1d(H, 1.5, axis=0, mode=md))
    H = ndi.gaussian_filter1d(H, 1.0, axis=0, mode=md); v = [dense[i] + nr[i][1] * w * (j - 1) * .5 + nr[i][0] * (H[i, j] + off) for i in range(m) for j in range(3)]
    f = [(i * 3 + j, ((i + 1) % m) * 3 + j, ((i + 1) % m) * 3 + j + 1, i * 3 + j + 1) for i in range(m if closed else m - 1) for j in range(2)]
    o = poly(name, v, f); fix_normals(o); smooth(o); mod(o, "SOLIDIFY", thickness=thick, offset=0); mod(o, "BEVEL", width=bevel, segments=1, limit_method="ANGLE", angle_limit=1.0); apply(o); o["mid"] = 0; return o


def text(name, s, size, depth=.003, pos=(0, 0, 0), rot=(math.pi / 2, 0, 0), bold=.0, spacing=1.0):
    c = bpy.data.curves.new(name, "FONT"); c.body = s; c.size = size; c.extrude = depth / 2; c.align_x = "CENTER"; c.align_y = "CENTER"; c.offset = bold; c.resolution_u = 2; c.space_character = spacing
    o = _obj(name, c); o.location = pos; o.rotation_euler = rot; bpy.context.view_layer.update(); o = to_mesh(o); smooth(o, False); return o


def onto(o, tree, n, off=.003):
    """presses a flat thing (text) onto a surface along direction n"""
    n = V(n).normalized(); bake(o); p = coords(o); d0 = (p @ np.array(n)).min(); q = []
    for a in p:
        a = V(a); h = a.dot(n) - d0; r = tree.ray_cast(a + n * .3, -n, .8); q.append((r[0] + n * (h + off)) if r[0] is not None else a)
    set_coords(o, [x[:] for x in q]); return o


def frame(y, z):
    """turn matrix: local +Y goes to y, local +Z as near as possible to z"""
    y = V(y).normalized(); x = y.cross(V(z)).normalized(); z = x.cross(y); return Matrix((x, y, z)).transposed()


def ik(a, c, l1, l2, pole):
    a, c = V(a), V(c); d = c - a; L = min(d.length, (l1 + l2) * .999); d.normalize(); x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = math.sqrt(max(0, l1 * l1 - x * x)); p = V(pole); p = (p - d * p.dot(d)).normalized(); return a + d * x + p * h


def thin(o, n):
    """fewer triangles"""
    k = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if k > n: mod(o, "DECIMATE", ratio=n / k); apply(o); smooth(o)
    return o
