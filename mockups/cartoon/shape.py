"""The shape language of the cartoon style: tapered, swooping lofts with bands, patches and pillows that follow the surface, clean eyes, gloves, boots."""
import sys; sys.path.insert(0, "/home/user/firefighter_multiplayer/mockups/kit")
from kit import *
import kit
from scipy.interpolate import CubicSpline, PchipInterpolator
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
A = np.array
rad = math.radians


def unit(v):
    v = A(v, float); return v / np.linalg.norm(v)


def build(name, V, F, flip=None):
    m = bpy.data.meshes.new(name); m.from_pydata([tuple(map(float, v)) for v in V], [], F); m.update()
    bm = bmesh.new(); bm.from_mesh(m); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    if flip is None: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(m); bm.free()
    o = kit._obj(name, m); smooth(o); return o


class Loft:
    """keys = [(x, y, z, rx, ry[, power])]: rings along a curve. rx goes towards `side`, ry across it. u counts the keys (0 .. n-1).
    angle a: 0 = side, -90 = front for a standing body. power 2 = ellipse, 5 = rounded box"""
    def __init__(s, keys, side=(1, 0, 0), p=2.0):
        K = A([list(k) + [p] * (6 - len(k)) for k in keys], float); s.n = len(K); s.side = None if side is None else unit(side)
        d = np.r_[0, np.cumsum(np.maximum(1e-4, np.linalg.norm(np.diff(K[:, :3], axis=0), axis=1) + .3 * np.abs(np.diff(K[:, 3]))))]; s.s = d
        s.c = CubicSpline(d, K[:, :3], bc_type='natural') if s.n > 2 else PchipInterpolator(d, K[:, :3]); s.r = PchipInterpolator(d, K[:, 3:]); s.dc = s.c.derivative()
        if side is None:  # carry the frame along the curve: no twist where it turns upwards
            s.tt = np.linspace(d[-1] * 1e-3, d[-1] * .999, 60); T = [unit(s.dc(t)) for t in s.tt]; S = unit(np.cross(T[0], (0, 0, 1) if abs(T[0][2]) < .9 else (0, 1, 0))); s.S = []
            for t in T: S = unit(S - (S @ t) * t); s.S.append(S)
            s.S = A(s.S)

    def frame(s, u):
        t = np.interp(u, range(s.n), s.s); c = s.c(t); T = unit(s.dc(np.clip(t, s.s[-1] * 1e-3, s.s[-1] * .999))); sd = s.side if s.side is not None else A([np.interp(t, s.tt, s.S[:, i]) for i in range(3)]); S = unit(sd - (sd @ T) * T); return c, T, S, np.cross(T, S), s.r(t)

    def ring(s, u, angs, off=0.0, shrink=1.0, push=0.0):
        c, T, S, D, r = s.frame(u); a = np.radians(angs); q = 2 / r[2]; off = np.broadcast_to(off, a.shape)
        x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** q * (r[0] + off) * shrink; y = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** q * (r[1] + off) * shrink
        return c + T * push + x[:, None] * S + y[:, None] * D

    def fa(s, face, f):
        """angle for a place on one flat side of a rounded box: face = angle of its middle, f = -1 .. 1 across"""
        return face + math.degrees(math.asin(max(-.999, min(.999, math.copysign(abs(f) ** (s.r.c[3, 0, 2] / 2), f)))))

    def at(s, u, a, off=0.0):
        """point on the surface and its normal"""
        p = s.ring(u, A([a]), off)[0]; e = .02; e2 = .02 if u < s.n - 1.1 else -.02
        du = (s.ring(u + e2, A([a]), off)[0] - p) * np.sign(e2); da = s.ring(u, A([a + 1.0]), off)[0] - p; n = unit(np.cross(da, du)); return p, n

    def mesh(s, name="loft", n=24, seg=24, cap=(.3, .3), u0=0, u1=None, off=0.0):
        u1 = s.n - 1 if u1 is None else u1; angs = np.arange(seg) * 360 / seg + .01; R = []
        def ends(u, k, sgn):
            h = k * min(s.frame(u)[4][:2]); th = np.linspace(90, 0, 6 if k > .55 else 4 if k > .35 else 3)[:-1] if k > .05 else [90]
            rr = [s.ring(u, angs, off, max(1e-4, math.cos(rad(t))), sgn * h * math.sin(rad(t))) for t in th]; return rr if sgn < 0 else rr[::-1]
        if cap[0] is not None: R += ends(u0, cap[0], -1)
        R += [s.ring(u, angs, off) for u in np.linspace(u0, u1, n)]
        if cap[1] is not None: R += ends(u1, cap[1], 1)
        return grid(name, R, True)

    def band(s, u0, u1, d=.012, seg=32, n=4, name="band", ang=None):
        """a raised stripe around the body"""
        full = ang is None; angs = np.arange(seg) * 360 / seg if full else np.linspace(ang[0], ang[1], seg); e = (u1 - u0) * .12; R = []
        for u, k in [(u0, -.4), (u0, .6), (u0 + e, 1)] + [(u, 1) for u in np.linspace(u0 + e, u1 - e, n)[1:-1]] + [(u1 - e, 1), (u1, .6), (u1, -.4)]: R.append(s.ring(u, angs, d * k))
        return grid(name, R, full)

    def patch(s, u0, u1, a0, a1, d=.02, nu=10, na=12, round=4.0, name="patch", sink=-.004, flat=6, bend=None, face=None):
        """a pillow or plate on the surface (pocket, window, badge). round: 2 = oval, 4 = rounded, 10 = nearly square. flat: how flat the top is"""
        R = []; N = 7
        # polar grid mapped onto a superellipse: clean round corners
        na = max(10, int(na * .62)); ks = [0, .55, .86, .97, 1, 1.0]
        for i, k in enumerate(ks):
            row = []
            for j in range(na * 2):
                a = math.pi * j / na; c, q = math.cos(a), math.sin(a); f = (abs(c) ** round + abs(q) ** round) ** (-1 / round); x, y = c * f * k, q * f * k
                h = d * max(0, 1 - k ** flat) ** .5 if i < len(ks) - 1 else 0
                aa = (a0 + a1) / 2 + (a1 - a0) / 2 * x; uu = (u0 + u1) / 2 + (u1 - u0) / 2 * y
                if bend: aa, uu = bend(aa, uu, x, y)
                if face is not None: aa = s.fa(face, aa)
                row.append(s.ring(uu, A([aa]), (h if i < len(ks) - 1 else sink))[0])
            R.append(A(row))
        return grid(name, R, True)


def grid(name, R, closed):
    n = len(R[0]); V = np.concatenate(R); F = []
    for i in range(len(R) - 1):
        for j in range(n if closed else n - 1):
            k = (j + 1) % n; F.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
    return build(name, V, F)


def swoop(name, pts, side=(1, 0, 0), n=20, seg=12, cap=(.8, .8), p=2.0):
    """pts = (x, y, z, r) or (x, y, z, rx, ry): a tapered tube"""
    return Loft([k if len(k) > 4 else (*k, k[3]) for k in pts], side, p).mesh(name, n, seg, cap)


# ---------- colour ----------
def srgb(h): return A(hexcol(h))
def mixc(a, b, t): return a + (b - a) * np.clip(t, 0, 1)[:, None] if np.ndim(t) else a + (b - a) * t
def world_verts(o):
    M = o.matrix_basis; v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", v); v = v.reshape(-1, 3); m = A(M); return v @ m[:3, :3].T + m[:3, 3]


def col(o, c, rough=.75, c2=None, g=.5, metal=0.0, emit=0.0, axis=2, lohi=None):
    """painted colour: darker and cooler at the bottom, lighter and warmer at the top. c2 = own top colour. g = strength"""
    color(o, c, rough, metal, emit); P = world_verts(o)[:, axis]; lo, hi = lohi or (P.min(), P.max()); t = np.clip((P - lo) / max(1e-4, hi - lo), 0, 1); t = t * t * (3 - 2 * t)
    a = srgb(c)
    if c2: paint(o, mixc(a, srgb(c2), t)); return o
    paint(o, mixc(a * (1 - g * A([.62, .5, .34])), np.minimum(1, a * (1 + g * A([.30, .26, .16])) + .015 * g), t)); return o


def cols(o): a = o.data.color_attributes["Color"]; d = np.empty(len(o.data.vertices) * 4, np.float32); a.data.foreach_get("color", d); return d.reshape(-1, 4)[:, :3]
def tint(o, fn): paint(o, fn(world_verts(o), cols(o))); return o


def fix(o, M=None):
    """bakes the place of an object (and a further matrix) into its mesh"""
    T = (M @ o.matrix_basis) if M is not None else o.matrix_basis.copy(); apply(o); o.data.transform(T)
    if T.determinant() < 0: o.data.flip_normals()
    o.matrix_basis = Matrix.Identity(4); return o


def place(objs, M): return [fix(o, M) for o in objs]


def frame(pos, z, minus_y, size=1.0, mirror=False):
    """matrix that turns local +Z to `z` and the local front (-Y) to `minus_y`"""
    Z = unit(z); Y = -A(minus_y, float); Y = unit(Y - (Y @ Z) * Z); X = np.cross(Y, Z); M = Matrix.Identity(4)
    for i in range(3): M[i][0], M[i][1], M[i][2], M[i][3] = X[i] * size * (-1 if mirror else 1), Y[i] * size, Z[i] * size, pos[i]
    return M


def triangles_of(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
def finish(objs, name, ao=.5, dist=.3, ground=True, rays=40, lean=0, far=0):
    """soft shadows, one mesh, saved. Colours are stored as their square root (8 bit is too coarse for dark colours); the shader squares them"""
    for o in objs:
        fix(o); n = len(o.data.polygons)
        n = triangles_of(o)
        if lean and not o.name.startswith(("eye", "lid", "txt", "head", "stitch", "brim", "edge")) and n > 60: r = max(lean, 60 / n); mod(o, "DECIMATE", ratio=r, use_symmetry=False); apply(o); smooth(o)
    from collections import Counter; c = Counter()
    for o in objs: c[o.name.split('.')[0]] += triangles_of(o)
    print('line', name, c.most_common(9))
    keep = {o.name: cols(o).copy() for o in objs if o.name.startswith(("eye", "teeth", "tongue"))}
    if ao: bake_ao(objs, dist, rays, ao, ground)
    for o in objs:
        if o.name in keep: paint(o, cols(o) * .35 + keep[o.name] * .65)
    for o in objs: paint(o, np.sqrt(np.clip(cols(o), 0, 1)))
    o = join(objs, name)
    if far: mod(o, 'DECIMATE', ratio=far); apply(o)
    save(os.path.join(OUT, name + ".glb"), [o]); return o


# ---------- parts of bodies ----------
def cap(axis, a0, a1, R, n=6, seg=28):
    Z = unit(axis); X = unit(np.cross(Z, (0, .3, 1) if abs(Z[2]) < .9 else (1, 0, 0))); Y = np.cross(Z, X); R_ = []
    for a in np.radians(np.linspace(a0, a1, n)):
        b = np.arange(seg) * 2 * math.pi / seg; R_.append(R * (math.cos(a) * Z + math.sin(a) * (np.cos(b)[:, None] * X + np.sin(b)[:, None] * Y)))
    return R_


def eye(c, r, look=(0, -1, 0), iris="#2f8f8a", up=30, low=-40, roll=0, skin="#f0b48c", size=33, pupil=17, tall=1.2, lid=1.09):
    """c = centre, r = radius. up/low = where the lids end (degrees above/below the middle, None = no lid), roll > 0: angry, < 0: worried (seen as the right half of the picture)"""
    out = []; L = unit(look)
    def cp(axis, a0, a1, R, cc, rough, n=5): o = grid("eye", cap(axis, a0, a1, R, n, 24), True); orient(o); col(o, cc, rough, g=0); out.append(o); return o
    def orient(o):  # normals outwards
        bm = bmesh.new(); bm.from_mesh(o.data)
        for f in bm.faces:
            if f.normal.dot(f.calc_center_median()) < 0: f.normal_flip()
        bm.to_mesh(o.data); bm.free()
    cp(L, 0, 180, 1, "#fbf6ea", .25, 9); cp(L, size - 3, size + 3, 1.012, "#17394a", .25, 2); i = cp(L, 0, size, 1.02, iris, .25, 4)
    cp(L, 0, pupil, 1.032, "#0c1218", .2, 3); up_ = unit(L + A([.30, 0, .36])); cp(up_, 0, 8.5, 1.05, "#ffffff", .2, 2)
    P = world_verts(i); a = srgb(iris); paint(i, mixc(np.minimum(1, a * 2.2 + .05), a * .55, (P[:, 2] - L[2]) * 1.2 + .5))
    for e, sg in ((up, 1), (low, -1)):
        if e is None: continue
        ax = (math.sin(rad(-roll)) * sg, .10, math.cos(rad(roll)) * sg); A1 = 90 - sg * e
        o = grid("lid", cap(ax, 0, A1, lid, 7, 24) + cap(ax, A1, A1, .97, 1, 24), True); col(o, skin, .7, g=.25); out.append(o)
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    M = Matrix.Translation(c) @ Matrix.Diagonal((r, r, r * tall, 1)); return place(out, M)


F3 = {"open": [(8, 12, 10)] * 3, "relaxed": [(25, 35, 25), (30, 40, 30), (35, 45, 30)], "fist": [(80, 95, 60)] * 3, "point": [(85, 95, 60), (82, 95, 60), (0, 6, 6)], "claw": [(-5, 40, 40)] * 3}
F3["thumb"] = F3["fist"]
THUMB = {"open": [(.055, -.01, .02), (.115, -.015, .065), (.15, -.015, .11)], "fist": [(.055, -.02, .03), (.085, -.07, .075), (.02, -.108, .10)], "thumb": [(.05, -.02, .05), (.10, -.035, .085), (.185, -.03, .095)]}
THUMB.update(relaxed=[(.055, -.015, .02), (.095, -.045, .065), (.095, -.075, .11)], point=THUMB["fist"], claw=THUMB["open"])


def glove(kind, c="#c9562c", cuff="#f3d9a4", stitch="#7c1f1a", R=.03, step=.0075, target=3600, cuff_len=.10, spread=1.0, trigger=False):
    """right hand: wrist at the origin, fingers +Z, palm towards -Y, thumb towards +X. kind 'grip': closed around a bar along X with radius R, middle at bar_at(R)"""
    prims = [("box", (0, 0, .055), (.078, .04, .072), .036), ("limb", (0, 0, -.04), (0, 0, .03), .046, .05)]; fr = .0315; fing = []
    if kind == "grip":
        cy, cz = bar_at(R)[1:]; rr = R + fr * .88
        for i, x in enumerate((-.058, 0, .058)):
            ph = [38, 92, 146, 205]; pts = [(x, .0 - .004, .085)] + [(x + (.0 if k else 0), cy + rr * math.cos(rad(a)), cz + rr * math.sin(rad(a))) for k, a in enumerate(ph)]
            if trigger and i == 2: pts = [(x, -.004, .085), (x + .03, -.02, .135), (x + .05, -.05, .175)]
            fing.append(pts)
        th = [(.055, -.01, .015), (.085, cy + rr * math.cos(rad(-62)), cz + rr * math.sin(rad(-62))), (.088, cy + rr * math.cos(rad(-128)), cz + rr * math.sin(rad(-128)))]
    else:
        for i, (x, cu) in enumerate(zip((-.056, 0, .056), F3[kind])):
            sp = (i - 1) * 9 * spread if kind in ("open", "claw") else (i - 1) * 2; p = A([x, 0, .115]); pts = [tuple(p)]; ang = 0
            for l, k in zip((.052, .045, .034), cu):
                ang += k; p = p + l * (1.12 if i == 1 else 1) * A([math.sin(rad(sp)), -math.sin(rad(ang)), math.cos(rad(ang))]); pts.append(tuple(p))
            fing.append(pts)
        th = THUMB[kind]
    def fn(P):
        d = join_soft(s_box(P, *prims[0][1:]), s_limb(P, *prims[1][1:]), .03)
        for pts in fing:
            f = None
            for k in range(len(pts) - 1):
                q = s_limb(P, pts[k], pts[k + 1], fr * (1 - .03 * k), fr * (.97 - .03 * k)); f = q if f is None else join_soft(f, q, .008)
            d = join_soft(d, f, .011)
        t = join_soft(s_limb(P, th[0], th[1], .036, .035), s_limb(P, th[1], th[2], .035, .031), .01); return join_soft(d, t, .014)
    pts = A([q for f in fing for q in f] + list(th) + [(-.08, .04, -.08), (.08, -.04, 0)]); o = sdf("glove", fn, pts.min(0) - .045, pts.max(0) + .045, step, target); col(o, c, .7, g=.35); out = [o]
    for x in (-.040, 0, .040): q = swoop('stitch', [(x * .8, .044, .018, .004), (x, .0475, .050, .0075), (x * 1.1, .043, .092, .004)], (1, 0, 0), 7, 6); col(q, stitch, .7, g=0); out.append(q)
    # cuff: a wide funnel with a fat rim
    L = Loft([(0, 0, -.045 - cuff_len, .083, .078), (0, 0, -.05 - cuff_len * .5, .072, .066), (0, 0, -.03, .054, .05), (0, 0, -.01, .052, .048)]); q = L.mesh("cuff", 8, 24, (.1, .1)); col(q, c, .7, g=.2); out.append(q)
    q = L.band(0, .42, .012, 28); col(q, cuff, .7, g=.2); out.append(q); return out


def bar_at(R): return (0, -.036 - R, .088)


def grip(at, bar, palm_out, R=.03, size=1.0, left=False, **kw):
    """a glove closed around a bar: `at` = middle of the grip, bar = direction of the thumb side, palm_out = direction from the bar to the back of the hand"""
    X = unit(bar); Y = A(palm_out, float); Y = unit(Y - (Y @ X) * X); Z = np.cross(X, Y) if not left else -np.cross(X, Y); g = glove("grip", R=R / size, **kw)
    M = Matrix.Identity(4); o = A(at, float) - (Y * bar_at(R / size)[1] + Z * bar_at(R / size)[2]) * size
    for i in range(3): M[i][0], M[i][1], M[i][2], M[i][3] = X[i] * size, Y[i] * size, Z[i] * size, o[i]
    wrist = o - Z * .13 * size; return place(g, M), wrist, Z


def boot(c="#39424f", sole="#1c222b", top="#e9a92f", h=.30, toe=1.0):
    def fn(P):
        d = s_limb(P, (0, .01, h), (0, 0, .11), .098, .088); d = join_soft(d, s_egg(P, (0, -.03, .09), (.095, .13, .09)), .05); d = join_soft(d, s_egg(P, (0, -.17 * toe, .085), (.115, .135, .098)), .05); return np.maximum(d, np.maximum(.028 - P[:, 2], P[:, 2] - h))
    o = sdf("boot", fn, (-.13, -.33 * toe, 0), (.13, .16, h + .02), .0095, 2600); col(o, c, .45, g=.5); out = [o]
    out_l = [(.0, .135), (.07, .115), (.098, .05), (.09, -.05), (.122, -.17 * toe), (.105, -.27 * toe), (.05, -.318 * toe)]; ol = out_l + [(-x, y) for x, y in out_l[::-1] if x > 0] + []
    s = extrude("sole", [(x, y) for x, y in ol], .042, (0, 0, .021), (rad(-90), 0, 0), .012); s.scale = (1.03, 1, 1); fix(s, Matrix.Diagonal((1, 1, 1, 1)))
    P = world_verts(s); 
    col(s, sole, .8, g=.2); out.append(s)
    L = Loft([(0, .01, h - .05, .102, .102), (0, .01, h + .012, .108, .108)]); b = L.mesh("rim", 4, 24, (.1, .1)); col(b, top, .7, g=.2); out.append(b)
    L = Loft([(0, .01, h + .005, .092, .092), (0, .01, h + .02, .088, .088)]); b = L.mesh("in", 2, 20, (.1, .1)); col(b, "#20262e", .9, g=0); out.append(b); return out
