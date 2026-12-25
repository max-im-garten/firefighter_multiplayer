"""Voxels: numpy grid of palette numbers -> Blender mesh with visible faces only, merged, classic corner AO in the colours."""
import sys, math, random
sys.path.insert(0, "/home/user/firefighter_multiplayer/mockups/kit")
from kit import *

# the Pal colours of "Drop Everything!" (src/pal.gd) and some hue-shifted shades of them
P = dict(RUST="be4a2f", ORANGE="d77643", SAND="ead4aa", TAN="e4a672", BROWN="b86f50", DBROWN="733e39", BARK="3e2731", WINE="a22633", RED="e43b44", FLAME="f77622", AMBER="feae34", YELLOW="fee761", LIME="63c74d", GREEN="3e8948", DGREEN="265c42", TEAL="193c3e", BLUE="124e89", SKY="0099db", CYAN="2ce8f5", WHITE="ffffff", SILVER="c0cbdc", GREY="8b9bb4", SLATE="5a6988", NAVY="3a4466", DARK="262b44", BLACK="181425", PLUM="68386c", MAUVE="b55088", PINK="f6757a", SKIN="e8b796", SKIN2="c28569", SKIN3="8a5a44",
         REDL="f5605a", REDD="86203a", BRASS="f0b443", BRASSD="b06a2c", COAT="3f4a78", COATL="55679a", COATD="2b2c52", TROUS="343a62", LEAF="4f9a4b", SOOT="2a1f2c", CHAR="1d1724", ASH="57475a", WOODL="c98a5a", WOOD="a8664a", WOODD="7d4640", GLOVE="b3a48c", GLOVED="5d5060", GLOVEL="fee761", FUR="8b9bb4", FURD="5a6988", SKINL="f8d5b4", SKIND="d29478", CREAM="f6e6c4")
NAMES = [None]
def C(n):
    """colour number of a name; a trailing ! makes it glow"""
    if n is None: return 0
    if n not in NAMES: NAMES.append(n)
    return NAMES.index(n)

DIRS = [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]


class V:
    def __init__(self, s, lo, hi):
        self.s = s; self.lo = np.array(lo); self.g = np.zeros(np.array(hi) - self.lo, np.int16)

    def _sl(self, x0, x1, y0, y1, z0, z1):
        return tuple(slice(max(0, a - l), max(0, b - l)) for a, b, l in zip((x0, y0, z0), (x1, y1, z1), self.lo))

    def box(self, x0, x1, y0, y1, z0, z1, c):
        self.g[self._sl(x0, x1, y0, y1, z0, z1)] = C(c); return self

    def rbox(self, x0, x1, y0, y1, z0, z1, c, k=4.0):
        """a box with rounded corners (superellipsoid)"""
        X, Y, Z = self.grid()
        d = sum(np.abs((A - (a + b) / 2) / ((b - a) / 2)) ** k for A, a, b in ((X, x0, x1), (Y, y0, y1), (Z, z0, z1)))
        self.g[d <= 1.15] = C(c); return self

    def grid(self):
        return np.meshgrid(*[np.arange(n) + l + .5 for n, l in zip(self.g.shape, self.lo)], indexing="ij")

    def ball(self, c, r, col, only=None):
        X, Y, Z = self.grid(); m = ((X - c[0]) / r[0]) ** 2 + ((Y - c[1]) / r[1]) ** 2 + ((Z - c[2]) / r[2]) ** 2 <= 1
        if only is not None: m &= self.g == C(only)
        self.g[m] = C(col); return self

    def put(self, x, y, z, c):
        i = (x - self.lo[0], y - self.lo[1], z - self.lo[2])
        if all(0 <= a < n for a, n in zip(i, self.g.shape)): self.g[i] = C(c)
        return self

    def get(self, x, y, z):
        i = (x - self.lo[0], y - self.lo[1], z - self.lo[2])
        return self.g[i] if all(0 <= a < n for a, n in zip(i, self.g.shape)) else 0

    def art(self, rows, leg, x0, ztop, y, depth=1):
        """pixel art on a front plane: rows top to bottom, '.' leaves as is. depth voxels from y towards +y"""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in leg:
                    for d in range(depth): self.put(x0 + i, y + d, ztop - j, leg[ch])
        return self

    def skin(self, rows, leg, x0, ztop, out=0, front=-1):
        """pixel art painted onto whatever is in front (looking along -front on y). out>0: stick out that many voxels"""
        ys = np.arange(self.g.shape[1]) + self.lo[1]
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch not in leg: continue
                x, z = x0 + i, ztop - j
                hit = [y for y in ys if self.get(x, y, z)]
                if not hit: continue
                y = hit[0]
                if out == 0: self.put(x, y, z, leg[ch])
                for d in range(1, out + 1): self.put(x, y - d, z, leg[ch])
        return self

    def side(self, rows, leg, y0, ztop, x, out=0):
        """same on a +x side (seen from +x: +y is to the right)"""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in leg:
                    for d in range(out + 1): self.put(x + d, y0 + i, ztop - j, leg[ch])
        return self

    def dither(self, frm, to, frac, seed=1, where=None):
        r = np.random.RandomState(seed).rand(*self.g.shape); m = (self.g == C(frm)) & (r < frac)
        if where is not None: m &= where(*self.grid())
        self.g[m] = C(to); return self

    def recolor(self, frm, to, where):
        self.g[(self.g == C(frm)) & where(*self.grid())] = C(to); return self

    # ---- meshing ----
    def mesh(self, glow):
        g = np.pad(self.g, 1); solid = g > 0
        isglow = np.array([bool(n) and n.endswith("!") for n in NAMES])
        verts, cols = [], []
        for ax, sg in DIRS:
            if getattr(self, "nobottom", False) and ax == 2 and sg < 0: continue  # never seen: stands on the ground
            u, v = [a for a in range(3) if a != ax]
            nb = np.roll(solid, -sg, ax)
            vis = solid & ~nb & (isglow[g] == glow)
            if not vis.any(): continue
            occ = np.roll(solid, -sg, ax)  # layer in front of the face
            ao = []
            for cu, cv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                a = np.roll(occ, -cu, u); b = np.roll(occ, -cv, v); d = np.roll(a, -cv, v)
                ao.append(np.where(a & b, 0, 3 - (a.astype(int) + b + d)))
            ao = np.stack(ao, -1)
            code = ao[..., 0] + 4 * ao[..., 1] + 16 * ao[..., 2] + 64 * ao[..., 3]
            flat = np.isin(code, [0, 85, 170, 255])
            key = np.where(vis, g.astype(np.int64) * 512 + code + 1, 0)
            key = np.moveaxis(key, (ax, u, v), (0, 1, 2)); flat = np.moveaxis(flat, (ax, u, v), (0, 1, 2))
            for k in np.nonzero(key.reshape(len(key), -1).any(1))[0]:
                m = key[k].copy(); W, H = m.shape
                for i, j in zip(*np.nonzero(m)):
                    q = m[i, j]
                    if not q: continue
                    w = h = 1
                    if flat[k, i, j]:
                        while j + h < H and m[i, j + h] == q: h += 1
                        while i + w < W and (m[i + w, j:j + h] == q).all(): w += 1
                    m[i:i + w, j:j + h] = 0
                    c = (q - 1) % 512; a = [(c >> s) & 3 for s in (0, 2, 4, 6)]
                    quad = []
                    for (du, dv) in ((0, 0), (w, 0), (w, h), (0, h)):
                        p = [0.0, 0.0, 0.0]; p[ax] = k + (1 if sg > 0 else 0); p[u] = i + du; p[v] = j + dv
                        quad.append(p)
                    # counter-clockwise seen from outside
                    e1 = np.subtract(quad[1], quad[0]); e2 = np.subtract(quad[3], quad[0])
                    order = [0, 1, 2, 3] if np.cross(e1, e2)[ax] * sg > 0 else [0, 3, 2, 1]
                    if a[order[0]] + a[order[2]] < a[order[1]] + a[order[3]]: order = order[1:] + order[:1]
                    name = NAMES[(q - 1) // 512].rstrip("!")
                    base = np.array(hexcol(P.get(name, name)))
                    for n in order:
                        verts.append(quad[n])
                        f = (0.42, 0.62, 0.8, 1.0)[a[n]]
                        cols.append(base * (np.array([f ** 1.05, f ** 1.12, f ** 0.8]) if not glow else 1.0))
        return verts, cols

    def obj(self, name="v", pivot=(0, 0, 0), loc=(0, 0, 0), rot=None):
        """pivot (voxel coords) goes to loc (metres), turned by the matrix or euler rot. Returns list of objects"""
        out = []
        for glow in (False, True):
            verts, cols = self.mesh(glow)
            if not verts: continue
            v = (np.array(verts) - 1 + self.lo - np.array(pivot)) * self.s
            me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], [tuple(range(i, i + 4)) for i in range(0, len(v), 4)]); me.update()
            o = bpy.data.objects.new(name + ("_glow" if glow else ""), me); bpy.context.scene.collection.objects.link(o)
            me.materials.append(mat(glow)); paint(o, np.array(cols))
            M = Matrix.Translation(Vector(loc))
            if rot is not None: M = M @ (rot.to_4x4() if isinstance(rot, Matrix) else Euler(rot).to_matrix().to_4x4())
            o.matrix_world = M
            out.append(o)
        return out


def mat(glow):
    n = "glow" if glow else "vox"
    m = bpy.data.materials.get(n)
    if m is None:
        m = bpy.data.materials.new(n); m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF"); b.inputs["Roughness"].default_value = 0.92
    return m


def soft_ao(objs, dist=0.3, strength=0.45, rays=24, ground=True, nudge=0.012):
    """like kit.bake_ao (contact shadows between the parts), but from points a little inside each face"""
    import trimesh
    from trimesh.ray.ray_pyembree import RayMeshIntersector
    vs, fs, os_, ns, n = [], [], [], [], 0
    bpy.context.view_layer.update()
    for o in objs:
        M = np.array(o.matrix_world); v = np.array([x.co[:] for x in o.data.vertices]) @ M[:3, :3].T + M[:3, 3]
        q = v.reshape(-1, 4, 3); c = q.mean(1, keepdims=True)
        d = c - q; d /= np.maximum(np.linalg.norm(d, axis=2, keepdims=True), 1e-9)
        nr = np.cross(q[:, 1] - q[:, 0], q[:, 3] - q[:, 0]); nr /= np.linalg.norm(nr, axis=1)[:, None]
        os_.append((q + d * nudge + nr[:, None] * 0.004).reshape(-1, 3)); ns.append(np.repeat(nr, 4, 0)); vs.append(v)
        f = np.arange(len(v)).reshape(-1, 4) + n; fs.append(np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])); n += len(v)
    V_, F, O, N = map(np.concatenate, (vs, fs, os_, ns))
    if ground: F = np.concatenate([F, [[n, n + 1, n + 2], [n, n + 2, n + 3]]]); V_ = np.concatenate([V_, [[-99, -99, -.002], [99, -99, -.002], [99, 99, -.002], [-99, 99, -.002]]])
    T = RayMeshIntersector(trimesh.Trimesh(V_, F, process=False)); rng = np.random.RandomState(1); hit = np.zeros(n)
    for _ in range(rays):
        d = rng.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; d = d + N * 1.02; d /= np.linalg.norm(d, axis=1)[:, None]
        loc, ri, _ = T.intersects_location(O, d, multiple_hits=False)
        if len(ri): hit[ri] += np.clip(1 - np.linalg.norm(loc - O[ri], axis=1) / dist, 0, 1)
    ao = 1 - strength * hit / rays; i = 0
    for o in objs:
        k = len(o.data.vertices); a = o.data.color_attributes["Color"]
        d = np.empty(k * 4, np.float32); a.data.foreach_get("color", d); d = d.reshape(-1, 4)
        if not o.name.startswith("v_glow") and "_glow" not in o.name: d[:, :3] *= ao[i:i + k, None]
        a.data.foreach_set("color", d.ravel()); i += k


def finish(path, ao=None):
    """joins all parts into 'body' and 'glow' and saves"""
    bpy.context.view_layer.update()
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if ao is not None: soft_ao(objs, **ao)
    groups = [(False, [o for o in objs if "_glow" not in o.name]), (True, [o for o in objs if "_glow" in o.name])]
    for glow, g in groups:
        if not g: continue
        for o in bpy.context.scene.objects: o.select_set(False)
        for o in g: o.select_set(True)
        bpy.context.view_layer.objects.active = g[0]
        if len(g) > 1: bpy.ops.object.join()
        g[0].name = "glow" if glow else "body"
    save(path)


def aim(d, up=(0, 0, 1)):
    """rotation that turns local -Z (hanging down, like an arm) into direction d, local -Y as near to 'front' as possible"""
    z = -Vector(d).normalized(); f = Vector((0, -1, 0))
    y = -(f - z * f.dot(z))
    if y.length < 0.15: y = -(Vector(up) - z * Vector(up).dot(z))
    y.normalize(); x = y.cross(z)
    return Matrix((x, y, z)).transposed()


def fwd(d, up=(0, 0, 1)):
    """rotation that turns local +Y into direction d, local +Z as near to up as possible"""
    y = Vector(d).normalized(); u = Vector(up); z = (u - y * u.dot(y)).normalized(); x = y.cross(z)
    return Matrix((x, y, z)).transposed()


def ik(a, b, l1, l2, pole):
    """middle joint of a two-bone limb from a to b"""
    a, b = Vector(a), Vector(b); d = b - a; L = max(1e-4, d.length); L2 = min(L, (l1 + l2) * .999); n = d / L
    x = (l1 * l1 - l2 * l2 + L2 * L2) / (2 * L2); h = math.sqrt(max(0, l1 * l1 - x * x))
    p = Vector(pole); p = (p - n * p.dot(n)).normalized()
    return a + n * x + p * h
