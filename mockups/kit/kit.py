"""Small helpers for making mockup models with Blender (module bpy) from code.
Blender: Z up, metres, a model looks towards -Y. In Godot that is: Y up, the model looks towards +Z.

    import sys; sys.path.insert(0, "/home/user/firefighter_multiplayer/mockups/kit"); from kit import *
    new(); o = cube("body", (0,0,1), (.4,.3,.6), bevel=.05); color(o, "#c3222d"); bake_ao([o]); save("out/body.glb")
"""
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector, Matrix, Euler


def new():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _obj(name, mesh):
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    return o


def hexcol(h):
    """'#rrggbb' (as seen on screen) -> linear rgb"""
    h = h.lstrip("#")
    return tuple((c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))


def cube(name, pos, size, rot=(0, 0, 0), bevel=0.0, segments=2):
    """size = full edge lengths"""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector(v.co) * Vector(size)
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    o = _obj(name, m); o.location = pos; o.rotation_euler = rot
    if bevel: mod(o, "BEVEL", width=bevel, segments=segments, limit_method="ANGLE")
    return o


def ball(name, pos, r, scale=(1, 1, 1), seg=24, rot=(0, 0, 0)):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(4, seg // 2), radius=r)
    for v in bm.verts: v.co = Vector(v.co) * Vector(scale)
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    o = _obj(name, m); o.location = pos; o.rotation_euler = rot; smooth(o); return o


def tube(name, a, b, r0, r1=None, seg=24, bevel=0.0):
    """A cylinder or cone from point a to point b"""
    a, b = Vector(a), Vector(b); d = b - a
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r0 if r1 is None else r1, depth=d.length)
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    o = _obj(name, m); o.location = (a + b) / 2; o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    if bevel: mod(o, "BEVEL", width=bevel, segments=2, limit_method="ANGLE")
    smooth(o); return o


def lathe(name, profile, pos=(0, 0, 0), seg=32, rot=(0, 0, 0)):
    """profile = [(radius, height), ...] turned around Z"""
    v, f = [], []
    n = len(profile)
    for s in range(seg):
        a = 2 * math.pi * s / seg
        v += [(r * math.cos(a), r * math.sin(a), h) for r, h in profile]
    for s in range(seg):
        t = (s + 1) % seg
        f += [(s * n + k, t * n + k, t * n + k + 1, s * n + k + 1) for k in range(n - 1)]
    m = bpy.data.meshes.new(name); m.from_pydata(v, [], f); m.update()
    bm = bmesh.new(); bm.from_mesh(m); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(m); bm.free()
    o = _obj(name, m); o.location = pos; o.rotation_euler = rot; smooth(o); return o


def pipe(name, points, r, seg=12, closed=False):
    """A round hose, strap or handle along points"""
    c = bpy.data.curves.new(name, "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = max(1, seg // 4); c.use_fill_caps = True
    s = c.splines.new("NURBS"); s.points.add(len(points) - 1); s.use_endpoint_u = not closed; s.use_cyclic_u = closed; s.order_u = min(4, len(points))
    for p, q in zip(s.points, points): p.co = (*q, 1)
    o = _obj(name, c); return to_mesh(o)


def poly(name, verts, faces, pos=(0, 0, 0)):
    m = bpy.data.meshes.new(name); m.from_pydata(verts, [], faces); m.update(); o = _obj(name, m); o.location = pos; return o


def extrude(name, outline, depth, pos=(0, 0, 0), rot=(0, 0, 0), bevel=0.0):
    """A flat shape (2D outline in XZ) with a thickness along Y"""
    n = len(outline)
    v = [(x, -depth / 2, z) for x, z in outline] + [(x, depth / 2, z) for x, z in outline]
    f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    o = poly(name, v, f, pos); o.rotation_euler = rot; fix_normals(o)
    if bevel: mod(o, "BEVEL", width=bevel, segments=2, limit_method="ANGLE")
    return o


def sdf(name, fn, lo, hi, step=0.02, target=None, col=None):
    """Turns a distance function into a smooth organic mesh (numpy: fn(P) -> distances, P is (N,3)). Best for clay, faces, bodies, hands.
    col(P) -> (N,3) linear colours is painted on the corners. target = number of triangles to keep"""
    from skimage import measure
    ax = [np.arange(l - 2 * step, h + 2 * step, step) for l, h in zip(lo, hi)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1); shp = g.shape[:3]; flat = g.reshape(-1, 3)
    d = np.concatenate([fn(flat[i:i + 400000]) for i in range(0, len(flat), 400000)]).reshape(shp)
    v, f, _, _ = measure.marching_cubes(d, 0.0, spacing=(step,) * 3); v += np.array([a[0] for a in ax])
    if target and len(f) > target:
        import fast_simplification
        v, f = fast_simplification.simplify(v.astype(np.float32), f, 1 - target / len(f))
    m = bpy.data.meshes.new(name); m.from_pydata(v.tolist(), [], f.tolist()); m.update(); o = _obj(name, m); fix_normals(o); smooth(o)
    if col is not None: paint(o, col(np.array([x.co[:] for x in o.data.vertices])))
    return o


# distance functions for sdf(); P is (N,3)
def s_ball(P, c, r): return np.linalg.norm(P - np.array(c), axis=1) - r
def s_egg(P, c, r):  # r = three radii, not exact but good enough
    q = (P - np.array(c)) / np.array(r); k = np.linalg.norm(q, axis=1); return (k - 1) * min(r)
def s_limb(P, a, b, r0, r1=None):
    a, b = np.array(a, float), np.array(b, float); r1 = r0 if r1 is None else r1
    t = np.clip(((P - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); return np.linalg.norm(P - (a + t[:, None] * (b - a)), axis=1) - (r0 + (r1 - r0) * t)
def s_box(P, c, half, r=0.0):
    q = np.abs(P - np.array(c)) - (np.array(half) - r); return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
def join_soft(a, b, k=0.05):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def cut_soft(a, b, k=0.02): return -join_soft(-a, b, k)  # a without b


def noise3(P, scale, seed=0):
    """smooth noise 0..1"""
    rng = np.random.RandomState(seed); t = rng.rand(32, 32, 32); q = P * scale + 500; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); r = 0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1):
                w = (f[:, 0] if x else 1 - f[:, 0]) * (f[:, 1] if y else 1 - f[:, 1]) * (f[:, 2] if z else 1 - f[:, 2])
                r = r + w * t[(i[:, 0] + x) % 32, (i[:, 1] + y) % 32, (i[:, 2] + z) % 32]
    return r


def mod(o, kind, **kw):
    m = o.modifiers.new(kind.title(), kind)
    for k, v in kw.items(): setattr(m, k, v)
    return m


def apply(o):
    """applies all modifiers"""
    dg = bpy.context.evaluated_depsgraph_get(); m = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear(); o.data = m; return o


def to_mesh(o):
    dg = bpy.context.evaluated_depsgraph_get(); m = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); n = _obj(o.name, m); n.matrix_world = o.matrix_world
    bpy.data.objects.remove(o); smooth(n); return n


def smooth(o, on=True):
    for p in o.data.polygons: p.use_smooth = on


def fix_normals(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()


_mats = {}
def color(o, c, rough=0.8, metal=0.0, emit=0.0):
    """One colour for the whole object ('#rrggbb'). Written on the corners, so that joined objects keep their colours; roughness and metal go into the material"""
    apply(o); key = (round(rough, 2), round(metal, 2), c if emit else "", emit)
    m = _mats.get(key)
    try: m and m.name
    except ReferenceError: m = None
    if m is None:
        m = bpy.data.materials.new("m_%s_%s%s" % (key[0], key[1], "_glow" if emit else "")); m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF"); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
        if emit:
            b.inputs["Emission Color"].default_value = (*hexcol(c), 1); b.inputs["Emission Strength"].default_value = emit
        _mats[key] = m
    o.data.materials.clear(); o.data.materials.append(m)
    paint(o, np.tile(hexcol(c), (len(o.data.vertices), 1))); return o


def paint(o, cols):
    """cols: (number of vertices, 3) linear colours"""
    a = o.data.color_attributes.get("Color") or o.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    d = np.ones((len(o.data.vertices), 4), np.float32); d[:, :3] = cols; a.data.foreach_set("color", d.ravel()); o.data.color_attributes.active_color = a


def join(objs, name):
    for o in objs: apply(o)
    for o in bpy.context.scene.objects: o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); objs[0].name = name; return objs[0]


def bake_ao(objs, dist=0.6, rays=48, strength=0.85, ground=True):
    """Soft contact shadows, multiplied into the corner colours. Makes a huge difference: do it for everything.
    Works per corner: big flat faces need subdividing (see subdivide) before the shadow can show on them."""
    import trimesh
    from trimesh.ray.ray_pyembree import RayMeshIntersector
    vs, fs, ns, n = [], [], [], 0
    for o in objs:
        apply(o); o.data.calc_loop_triangles(); M = o.matrix_world if o.parent else o.matrix_basis
        v = np.array([(M @ x.co)[:] for x in o.data.vertices]); vs.append(v); N = M.to_3x3().inverted().transposed()
        ns.append(np.array([(N @ x.normal).normalized()[:] for x in o.data.vertices])); fs.append(np.array([t.vertices[:] for t in o.data.loop_triangles]) + n); n += len(v)
    V, F, N = np.concatenate(vs), np.concatenate(fs), np.concatenate(ns)
    if ground: F = np.concatenate([F, [[n, n + 1, n + 2], [n, n + 2, n + 3]]]); V = np.concatenate([V, [[-99, -99, 0], [99, -99, 0], [99, 99, 0], [-99, 99, 0]]])
    T = RayMeshIntersector(trimesh.Trimesh(V, F, process=False)); V = V[:n]
    rng = np.random.RandomState(1); hit = np.zeros(n)
    for _ in range(rays):
        d = rng.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N * 1.02; d /= np.linalg.norm(d, axis=1)[:, None]
        org = V + N * 0.004; loc, ri, _ = T.intersects_location(org, d, multiple_hits=False)
        if len(ri): hit[ri] += np.clip(1 - np.linalg.norm(loc - org[ri], axis=1) / dist, 0, 1)
    ao = 1 - strength * hit / rays; i = 0
    for o in objs:
        k = len(o.data.vertices); a = o.data.color_attributes.get("Color")
        if a is None: paint(o, np.ones((k, 3))); a = o.data.color_attributes["Color"]
        d = np.empty(k * 4, np.float32); a.data.foreach_get("color", d); d = d.reshape(-1, 4); d[:, :3] *= ao[i:i + k, None]; a.data.foreach_set("color", d.ravel()); i += k


def subdivide(o, edge=0.2):
    """cuts long edges until none is longer than `edge` metres"""
    apply(o); bm = bmesh.new(); bm.from_mesh(o.data)
    for _ in range(8):
        e = [x for x in bm.edges if x.calc_length() > edge]
        if not e: break
        bmesh.ops.subdivide_edges(bm, edges=e, cuts=1, use_grid_fill=True)
    bm.to_mesh(o.data); bm.free(); return o


def triangles():
    return sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)


def save(path, objs=None):
    """Writes the scene (or some objects) as .glb for Godot"""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    for o in bpy.context.scene.objects: o.select_set(objs is None or o in objs)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(path), export_format="GLB", use_selection=True, export_apply=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True, export_animations=False)
    print("saved", path, triangles(), "triangles", os.path.getsize(path) // 1024, "KB")
