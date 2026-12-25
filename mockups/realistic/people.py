"""The people. The body is a rough shape made of distance functions, the clothes are really thrown over it with Blender's cloth simulation"""
from rk import *
from rk import _obj, _named
T0 = time.time()


def hand(s, curl, thumb, spread=0.03, r=1.0, cuff=True, gaunt=1.0):
    """Distance function of a glove. Wrist at the origin, fingers along +Y, palm looks to -Z. s = -1 right hand, 1 left hand. curl = 4 x three angles in degrees"""
    fx = [.034, .0115, -.0115, -.034]; ln = [(.044, .029, .026), (.049, .032, .027), (.045, .030, .026), (.036, .024, .023)]; bones = []
    for i in range(4):
        p = np.array([s * fx[i], .092 - .004 * (i == 3) - .003 * (i == 0), 0.002]); a = 0; sp = s * (1.2 - i) * spread * 1.6; seg = []
        for j in range(3):
            a += math.radians(curl[i][j]); d = np.array([math.sin(sp) * math.cos(a), math.cos(sp) * math.cos(a), -math.sin(a)]); q = p + d * ln[i][j]; seg.append((p, q, (.0142 - .0009 * j) * r * (.93 if i == 3 else 1))); p = q
        bones.append(seg)
    p = np.array([s * .030, .022, -.006]); th = []
    for j, (d, l, rr) in enumerate(zip(thumb, (.046, .036, .031), (.0195, .0165, .0155))):
        d = np.array(d, float); d[0] *= s; d /= np.linalg.norm(d); q = p + d * l; th.append((p, q, rr * r)); p = q
    def f(P):
        pm = join_soft(s_box(P, (0, .050, 0), (.046 * r, .050, .0175 * r), .0165), s_egg(P, (s * .026, .034, -.012), (.026, .036, .017)), .015)
        d = pm; fin = None
        for seg in bones:
            g = None
            for a, b, rr in seg: e = s_limb(P, a, b, rr); e = e + .0016 * np.exp(-(np.linalg.norm(P - a, axis=1) - rr) ** 2 / .00002) * 0; g = e if g is None else join_soft(g, e, .004)
            fin = g if fin is None else join_soft(fin, g, .0022)
        d = join_soft(d, fin, .012); g = None
        for a, b, rr in th: e = s_limb(P, a, b, rr); g = e if g is None else join_soft(g, e, .005)
        d = join_soft(d, g, .014)
        if cuff: d = join_soft(d, s_limb(P, (0, .02, 0), (0, -.02, 0), .030, .034), .02); c = s_limb(P, (0, -.015, 0), (0, -.10, 0), .041 * gaunt, .052 * gaunt ** 1.6); d = join_soft(d, np.maximum(c, -(P[:, 1] + .115)), .008)
        w = noise3(P, 95, 3) - .5; d = d - .0016 * w - .0022 * (1 - np.abs(2 * noise3(P * [1, 1.7, 1], 42, 5) - 1)) ** 3
        return d + .0013 * np.exp(-((P[:, 1] + .012) / .003) ** 2)
    return f


def glove(name, s, M, curl, thumb, colr="#3a3f47", pad="#c8a24a", step=.0036, tris=4600, palm="#8a6a42", band="#c9d64a", **kw):
    f = hand(s, curl, thumb, **kw); o = sdf(name, f, (-.13, -.13, -.13), (.13, .22, .10), step, target=tris); P = coords(o); c = np.tile(hexcol(colr), (len(P), 1)); N = normals(o)
    pl = np.clip((-N[:, 2] - .25) * 4, 0, 1)[:, None] * (P[:, 1] > .005)[:, None]; c = c * (1 - pl) + np.array(hexcol(palm)) * pl
    k = ((np.abs(P[:, 1] - .078) < .020) & (N[:, 2] > .55))[:, None]; c = np.where(k, np.array(hexcol(pad)), c); b = ((P[:, 1] < -.062) & (P[:, 1] > -.084))[:, None]; c = np.where(b, np.array(hexcol(band)), c)
    mat(o, "leather"); paint(o, c); return xf(o, M)


def helmet_f(top, r, brow=80, side=112, back=121, rim=.0):
    """round shell: u = around (0 = back, .5 = front), v = from the top to the edge"""
    def f(u, v):
        a = (u - .5) * 2 * np.pi; ca = np.cos(a); fr = np.clip(ca, 0, 1); bk = np.clip(-ca, 0, 1); lim = side + (brow - side) * fr ** 1.6 + (back - side) * bk ** 1.3; t = np.radians(lim) * v
        rx, ry, rz = r; st, ct = np.sin(t), np.cos(t); sq = 1 + .035 * np.sin(2 * a) ** 2 * st; fl = 1 + rim * np.clip((v - .86) / .14, 0, 1) ** 2 * (.35 + .65 * bk + .75 * fr)
        x = np.sin(a) * st * rx * sq * fl; y = -ca * st * ry * sq * fl; z = ct * rz + .007 * np.exp(-(np.sin(a) * st / .16) ** 2) * np.clip(1.25 - t, 0, 1) * 1.0
        return np.stack([x, y, z], -1) + np.array(top)
    return f


def head(parts, H, hel="#f2f0e8", visor=None, mask=False, up=False, hood="#2a2b2e", lamp=True, stripe="#d7dc3a", fancy=0, front=None, tris=1.0):
    """H = matrix of the head: origin in the middle of the skull, looks to -Y"""
    L = []
    def fh(P):
        d = join_soft(s_egg(P, (0, 0, 0), (.088, .106, .125)), s_egg(P, (0, -.035, -.085), (.062, .070, .055)), .04); d = join_soft(d, s_limb(P, (0, .02, -.08), (0, .035, -.25), .068, .085), .03)
        return d - .0035 * (1 - np.abs(2 * noise3(P * [1, 1, 2.2], 26, 8) - 1)) ** 2 - .004
    h = sdf("hood", fh, (-.16, -.16, -.30), (.16, .16, .15), .009, target=int(1500 * tris)); mat(h, "knit", hood); L.append(h)
    c = (0, .008, .022); R = (.121, .148, .135); F = helmet_f(c, R, rim=.05); n = int(44 * tris ** .5); sh = param("shell", F, n, 17, True, thick=.006); mat(sh, "shell", hel); L.append(sh)
    ed = pipe("edge", [tuple(F(np.array([i / 40]), np.array([1.0]))[0]) for i in range(40)], .0052, 8, True); mat(ed, "rubber", "#1b1c1e"); L.append(ed)
    big = helmet_f(c, tuple(x + .0035 for x in R))
    for s in (-1, 1):  # reflecting strips on the sides, visor hinge, screws
        st = param("strip", lambda u, v: big(.5 + s * (.17 + .22 * u), .60 + .10 * v + .05 * u), 12, 3, thick=.0012, inward=False); mat(st, "reflex", stripe); L.append(st)
        q = V(big(np.array([.5 + s * .245]), np.array([.93]))[0]); L.append(mat(tube("hinge", q - V((s * .004, 0, 0)), q + V((s * .012, 0, 0)), .021, .017, 20, .002), "plastic", "#26282b")); L.append(mat(tube("screw", q + V((s * .012, 0, 0)), q + V((s * .015, 0, 0)), .008, .007, 10), "steel", "#b9bcc0"))
    comb = param("comb", lambda u, v: helmet_f(c, tuple(x + .010 * (1 - abs(0)) for x in R))(.5 + (v - .5) * .055 * (1.05 - u * .25), .05 + u * .80) - np.stack([v * 0, v * 0, v * 0 + 0], -1), 16, 5, thick=.012); mat(comb, "shell", hel); L.append(comb)
    if front: q = helmet_f(c, tuple(x + .004 for x in R)); b = param("badge", lambda u, v: q(.5 + (u - .5) * .15 * (1 - .75 * np.clip(v - .45, 0, 1) ** 1.0), .56 + .32 * v), 9, 8, thick=.0025, inward=False); mat(b, "shell", front); L.append(b)
    if lamp:
        q = V(big(np.array([.5 - .20]), np.array([.80]))[0]) + V((-.017, -.01, .012)); L.append(mat(tube("torch", q + V((0, .055, 0)), q + V((0, -.045, 0)), .0135, None, 16, .002), "plastic", "#202224")); L.append(mat(tube("torchhead", q + V((0, -.03, 0)), q + V((0, -.062, 0)), .0145, .0185, 16, .002), "plastic", "#d8c21e"))
        L.append(mat(tube("lens", q + V((0, -.062, 0)), q + V((0, -.064, 0)), .0155, None, 16), "lamp", "#fff6dd"))
    nk = param("neckguard", lambda u, v: np.stack([np.sin((u - .5) * 3.6) * (.122 + .024 * v + .006 * np.sin(u * 22) * v), .012 + np.cos((u - .5) * 3.6) * (.140 + .026 * v + .006 * np.sin(u * 22) * v), -.035 - .125 * v + .02 * np.abs(u - .5) * 2], -1), 40, 8, thick=.005); mat(nk, "cloth_plain", "#30343c"); L.append(nk)
    if visor:
        tilt = Matrix.Rotation(math.radians(-58), 4, "X") if up else Matrix.Identity(4)
        def fv(u, v): a = (u - .5) * 2.75; e = np.abs(u - .5) * 2; lo = -.118 + .062 * e ** 2.6; hi = .050 - .012 * e; z = hi + (lo - hi) * v; k = 1.0 + .035 * np.sin(np.clip((.05 - z) / .17, 0, 1) * np.pi) - .10 * np.clip((.0 - z) / .12, 0, 1) ** 2; return np.stack([np.sin(a) * .138 * k, .008 - np.cos(a) * (.168 + .006 * np.cos(a) ** 8) * k, z], -1)
        vis = param("visor", fv, 28, 12, thick=.0035); mat(vis, visor, "#ffffff"); L.append(xf(vis, tilt)); P = [tuple(fv(np.array([i / 24]), np.array([1.0]))[0]) for i in range(25)]; L.append(xf(mat(pipe("visoredge", P, .0032, 8), "rubber", "#222426"), tilt))
    if mask: L += facemask(tris)
    for o in L: xf(o, H)
    parts += L; return L


def facemask(q=1.0):
    L = []; reg = lambda P, w, zc, h: np.sqrt((P[:, 0] / w) ** 2 + ((P[:, 2] - zc) / h) ** 2)
    def face(P): return join_soft(s_egg(P, (0, -.012, -.02), (.086, .112, .118)), s_egg(P, (0, -.060, -.085), (.052, .062, .046)), .03)
    def body(P):
        d = np.maximum(face(P) - .012, -(face(P) + .004)); k = (reg(P, .083, -.030, .112) - 1) * .08; d = cut_soft(np.maximum(d, k), -(-k) * 0 + (reg(P, .066, .004, .062) - 1) * .06, .004); return np.maximum(d, P[:, 1] + .02)
    b = sdf("maskrubber", body, (-.12, -.17, -.17), (.12, .02, .12), .005, target=int(4000 * q)); L.append(mat(b, "rubber", "#17181a"))
    def lens(u, v):
        a = u * 2 * np.pi; r = v; x = np.cos(a) * r * .071; z = .004 + np.sin(a) * r * .067; y = -.142 + .050 * (x / .071) ** 2 + .020 * ((z - .004) / .067) ** 2; return np.stack([x, y, z], -1)
    L.append(mat(param("lens", lens, 32, 7, True, thick=.003), "visor_dark", "#ffffff")); L.append(mat(pipe("lensring", [tuple(lens(np.array([i / 36]), np.array([1.0]))[0] - np.array([0, .001, 0])) for i in range(36)], .0062, 8, True), "plastic", "#2b2d30"))
    a = V((0, -.118, -.088)); d = V((0, -.86, -.50)).normalized(); L.append(mat(lathe("valve", [(0, -.01), (.034, -.01), (.034, .010), (.030, .013), (.030, .030), (.033, .032), (.033, .042), (.026, .046), (.024, .040), (0, .040)], seg=28), "plastic", "#1d1f22")); L[-1].matrix_basis = Matrix.Translation(a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(); bake(L[-1])
    L.append(mat(tube("valvecap", a + d * .040, a + d * .043, .021, .019, 24), "plastic", "#c8a21c"))
    for s in (-1, 1):
        for z, z2 in ((.055, .04), (-.055, -.045)):
            L.append(mat(pipe("maskstrap", [(s * .066, -.085, z), (s * .092, -.045, z + .004), (s * .103, .0, z2), (s * .098, .05, z2)], .006, 8), "rubber", "#141516")); L.append(mat(cube("buckle", (s * .080, -.066, z), (.012, .024, .020), (0, 0, s * .9), .003), "steel", "#a9adb2"))
    return L


def hold(m, i, C, axis, outward, reach=.078, gap=.046, pole=None, bias=0.0):
    """puts hand i around a bar through C. The hand follows the lower arm, so that the wrist is not broken. Gives the place of the glove"""
    C, axis, outward = V(C), V(axis).normalized(), V(outward); f = (C - (m.sh[i] if hasattr(m, "sh") else m.el[i])).normalized()
    for _ in range(4):
        y = f - axis * f.dot(axis) * (1 - bias); y.normalize(); z = outward - y * outward.dot(y); z.normalize(); w = C - y * reach + z * gap
        if hasattr(m, "sh"): m.wr[i] = w; m.el[i] = ik(m.sh[i], w, m.up, m.fo, pole); f = (w - m.el[i]).normalized()
        else: m.wr[i] = w; f = (w - m.el[i]).normalized()
    if hasattr(m, "sh"): print(m.name, "hold", i, "reach", round((w - m.sh[i]).length - m.up - m.fo, 3))
    return Matrix.Translation(w) @ frame(y, z).to_4x4()


def bandmap(o, d):
    """where the reflecting bands are: distance to the middle of the nearest band. Triangles between two parts of the coat get none"""
    uv(o, np.stack([d, np.abs(d)], -1)); l = o.data.uv_layers["UVMap"]; k = 0
    for p in o.data.polygons:
        q = d[list(p.vertices)]
        if q.max() - q.min() > .035:
            for i in p.loop_indices: l.data[i].uv = (.3, 1 - .3)


class Man:
    """joints in metres, looks to -Y, right hand is at -X"""
    def __init__(s, name, belly=0.0, tall=1.0, wide=1.0, lean=(0, 0, 0), root=(0, 0, .97), headturn=(0, 0, 0), feet=((-.17, 0), (.17, .02)), toes=(-.25, .25), knee=(0, -1, 0), hands=None, poles=((-1, .5, -.6), (1, .5, -.6)), headpos=(0, -.025, .70)):
        s.name, s.b, s.w = name, belly, wide; s.T = Matrix.Translation(root) @ Euler([math.radians(a) for a in lean]).to_matrix().to_4x4() @ Matrix.Scale(tall, 4); s.Ti = np.array(s.T.inverted()); s.k = tall
        s.sh = [s.T @ V((-.187 * wide, .01, .455)), s.T @ V((.187 * wide, .01, .455))]; s.wr = [V(h) for h in hands]; s.up, s.fo = .300 * tall, .275 * tall
        s.el = [ik(s.sh[i], s.wr[i], s.up, s.fo, poles[i]) for i in (0, 1)]; R = s.T.to_3x3().normalized().to_4x4()
        for i in (0, 1):
            if (s.wr[i] - s.sh[i]).length > s.up + s.fo: print(name, "arm", i, "too short by", (s.wr[i] - s.sh[i]).length - s.up - s.fo)
        s.hip = [s.T @ V((-.098, 0, -.03)), s.T @ V((.098, 0, -.03))]; s.an = [V((f[0], f[1], .10 if len(f) < 3 else f[2])) for f in feet]; s.toes = toes; L = max((s.hip[i] - s.an[i]).length for i in (0, 1)) / 2 * 1.004; s.thigh = max(L, .42 * tall)
        s.kn = [ik(s.hip[i], s.an[i], s.thigh, s.thigh, V(knee) + V((-.35 if i == 0 else .35, 0, 0))) for i in (0, 1)]
        s.H = Matrix.Translation(s.T @ V(headpos)) @ R @ Euler([math.radians(a) for a in headturn]).to_matrix().to_4x4(); s.parts = []

    def loc(s, P): return P @ s.Ti[:3, :3].T + s.Ti[:3, 3]
    def at(s, x, y, z): return s.T @ V((x, y, z))
    def dir(s, x, y, z): return (s.T.to_3x3() @ V((x, y, z))).normalized()

    def torso(s, P, g=0.0):
        Q = s.loc(P); b, w = s.b, s.w; d = join_soft(s_egg(Q, (0, .005, .31), (.165 * w + g, .118 + g + .02 * b, .23 + g)), s_egg(Q, (0, 0, .0), (.165 * w + g, .125 + g + .02 * b, .16 + g)), .10)
        if b: d = join_soft(d, s_egg(Q, (0, -.045 - .055 * b, .12), (.155 * w + .05 * b + g, .115 + .075 * b + g, .175 + g)), .06)
        return join_soft(d, s_limb(Q, (-.14 * w, .012, .445), (.14 * w, .012, .445), .062 + g), .07) * s.k

    def body(s, P, shrink=0.0):
        d = s.torso(P)
        for i in (0, 1): d = join_soft(d, np.minimum(s_limb(P, s.sh[i], s.el[i], .056, .046), s_limb(P, s.el[i], s.wr[i], .046, .034)), .04); d = join_soft(d, np.minimum(s_limb(P, s.hip[i], s.kn[i], .085, .060), s_limb(P, s.kn[i], s.an[i], .058, .046)), .05)
        return d + shrink

    def bounds(s, pts, m=.33): a = np.array([p[:] for p in pts]); return a.min(0) - m, a.max(0) + m

    def cloth(s, name, f, lo, hi, cuts, pin, frames=26, voxel=.0125, bend=1.2, collide=None, slack=.12, soft=.0, tris=None, mass=.35, selfc=False):
        o = sdf(name, f, lo, hi, .015); mod(o, "REMESH", mode="VOXEL", voxel_size=voxel, use_smooth_shade=True); apply(o); bm = bmesh.new(); bm.from_mesh(o.data)
        for p, n, rad in cuts:
            p, n = V(p), V(n).normalized(); g = [q for q in bm.faces if (q.calc_center_median() - p).length < rad]; gs = set(g); e = {x for q in g for x in q.edges}; v = {x for q in g for x in q.verts}
            bmesh.ops.bisect_plane(bm, geom=list(v) + list(e) + g, plane_co=p, plane_no=n, clear_outer=True)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=voxel * .5); isl = max(_islands(bm), key=len); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in isl], context="VERTS"); bm.to_mesh(o.data); bm.free(); smooth(o)
        P = coords(o)
        vg = o.vertex_groups.new(name="pin"); w = pin(P); [vg.add([int(i)], float(w[i]), "REPLACE") for i in np.nonzero(w > .01)[0]]
        c = sdf("collider", lambda P: s.body(P) if collide is None else collide(P), *s.bounds([*s.wr, *s.an, *s.el, s.T @ V((0, 0, .6))], .25), .022); mod(c, "COLLISION"); c.collision.thickness_outer = .006; c.collision.cloth_friction = 12
        m = mod(o, "CLOTH"); t = m.settings; t.quality = 6; t.mass = mass; t.tension_stiffness = t.compression_stiffness = 14; t.shear_stiffness = 6; t.bending_stiffness = bend; t.air_damping = 2; t.vertex_group_mass = "pin"; t.pin_stiffness = 3; t.shrink_min = -slack; t.tension_damping = t.compression_damping = 8; t.bending_damping = .8
        q = m.collision_settings; q.distance_min = .008; q.collision_quality = 2; q.use_self_collision = selfc; q.self_distance_min = .006; sc = bpy.context.scene; m.point_cache.frame_end = frames; sc.frame_end = frames
        for fr in range(1, frames + 1): sc.frame_set(fr)
        dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); n = _obj(name + "_c", me); bpy.data.objects.remove(o); bpy.data.objects.remove(c); smooth(n)
        bm = bmesh.new(); bm.from_mesh(n.data); bm.verts.ensure_lookup_table(); k0 = bm.verts.layers.int.new("i"); [v.__setitem__(k0, i) for i, v in enumerate(bm.verts)]; mv = np.linalg.norm(coords(n) - P, axis=1); bad = [v for i, v in enumerate(bm.verts) if mv[i] > .19 or any(e.calc_length() > voxel * 2.6 for e in v.link_edges)]
        bmesh.ops.delete(bm, geom=bad, context="VERTS"); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS"); P = P[[v[k0] for v in bm.verts]]; bm.to_mesh(n.data); bm.free(); print(len(bad), "loose threads cut off"); n["P0"] = 0; sc.frame_set(1)
        print(name, "sewn", round(time.time() - T0), "s", len(P), "corners, moved", round(float(np.abs(coords(n) - P).max()), 3), flush=True); return n, P

    def jacket(s, c="#262c3a", bands=(.33, -.11), skirt=-.20, slack=.12, frames=26, bend=1.2, mate="cloth", voxel=.0125, ease=0.0, short=False, tris=12000):
        ax = [(s.el[i] - s.sh[i]).normalized() for i in (0, 1)]; bx = [(s.wr[i] - s.el[i]).normalized() for i in (0, 1)]; b = s.b
        def f(P):
            Q = s.loc(P); d = s.torso(P, .028 - ease); z = np.clip((.36 - Q[:, 2]) / .56, 0, 1); ex, ey = -ease + .200 * s.w + .020 * z + .045 * b * z, -ease + .150 + .018 * z + .075 * b * np.exp(-((Q[:, 2] - .10) / .20) ** 2) + .03 * b; yc = -.055 * b * np.exp(-((Q[:, 2] - .10) / .22) ** 2)
            k = (np.sqrt((Q[:, 0] / ex) ** 2 + ((Q[:, 1] - yc) / ey) ** 2) - 1) * .16; d = join_soft(d, np.maximum(k, np.abs(Q[:, 2] - .03) - .33), .05)
            for i in (0, 1): d = join_soft(d, np.minimum(s_limb(P, s.sh[i], s.el[i], .083 - ease, .076 - ease * .3), s_limb(P, s.el[i], s.wr[i] + bx[i] * .05, .076, .064)), .045)
            return d
        def which(P):
            d = [s.torso(P, .02)]; [d.extend((s_limb(P, s.sh[i] + ax[i] * .06, s.el[i], .083, .076), s_limb(P, s.el[i], s.wr[i], .076, .062))) for i in (0, 1)]; return np.argmin(d, 0)
        def pin(P):
            Q = s.loc(P); w = np.clip((Q[:, 2] - .50) / .03, 0, 1) * .9
            if short: w = np.maximum(w, np.clip(1 - (Q[:, 2] - skirt) / .03, 0, 1) * .9)
            for i in (0, 1): w = np.maximum(w, np.clip(1 - np.abs((P - np.array(s.wr[i])) @ np.array(bx[i]) + .0) / .022, 0, 1) * (np.linalg.norm(P - np.array(s.wr[i]), axis=1) < .12) * (0 if short else .7))
            return w
        cuts = [((s.wr[i] + bx[i] * .004, bx[i], .14) if not short else (s.sh[i] + ax[i] * .20, ax[i], .13)) for i in (0, 1)] + [(s.at(0, 0, .53), s.dir(0, -.25, 1), .15), (s.at(0, 0, skirt), s.dir(0, 0, -1), .6)]
        pts = [*s.wr, *s.el, *s.sh, s.at(0, 0, -.2), s.at(0, 0, .5)]; o, P = s.cloth("jacket", f, *s.bounds(pts, .30), cuts, pin, frames, voxel, bend, slack=slack, collide=lambda P: np.minimum(s.body(P), s.trf(P) + (.03 if short else -.012)) if hasattr(s, 'trf') else s.body(P)); Q = s.loc(P); w = which(P); d = np.full(len(P), 1.0)
        for z in bands: d = np.where((w == 0) & (np.abs(Q[:, 2] - z) < np.abs(d)), Q[:, 2] - z, d)
        for i in (0, 1): t = (P - np.array(s.sh[i])) @ np.array(ax[i]); u = (P - np.array(s.el[i])) @ np.array(bx[i]); d = np.where(w == 1 + 2 * i, t - s.up * .62, np.where(w == 2 + 2 * i, u - s.fo * .74, d))
        mat(o, mate, c); bandmap(o, d); mod(o, "SOLIDIFY", thickness=.007, offset=-1, use_rim_only=True); apply(o); smooth(o); thin(o, tris); 
        if short:  # a clean end of the shirt
            bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=s.at(0, 0, skirt + .012), plane_no=s.dir(0, 0, -1), clear_outer=True); bm.to_mesh(o.data); bm.free()
        s.jk = o; s.tree = bvh([o]); s.parts.append(o); s.ax, s.bx = ax, bx; return o

    def trousers(s, c="#262c3a", top=.0, slack=.13, frames=24, mate="cloth", bend=1.2, bands=(.45,), voxel=.0135, wide=1.0, tris=6000):
        ax = [(s.kn[i] - s.hip[i]).normalized() for i in (0, 1)]; bx = [(s.an[i] - s.kn[i]).normalized() for i in (0, 1)]
        def f(P):
            Q = s.loc(P); d = s_egg(Q, (0, .0, .02), (.180 * s.w + .02 * s.b, .145 + .03 * s.b, .17)); d = join_soft(d, np.maximum(np.sqrt((Q[:, 0] / (.185 * s.w + .035 * s.b)) ** 2 + ((Q[:, 1] + .03 * s.b) / (.148 + .06 * s.b)) ** 2) * .15 - .15, np.abs(Q[:, 2] - .10) - .12), .04)
            for i in (0, 1): d = join_soft(d, np.minimum(s_limb(P, s.hip[i], s.kn[i], .112 * wide, .096 * wide), s_limb(P, s.kn[i], s.an[i] + bx[i] * .06, .096 * wide, .092 * wide)), .035)
            return d
        def pin(P):
            w = np.clip((s.loc(P)[:, 2] - top + .05) / .03, 0, 1)
            for i in (0, 1): w = np.maximum(w, (np.linalg.norm(P - np.array(s.an[i] - bx[i] * .0), axis=1) < .125) * np.clip(1 - np.abs((P - np.array(s.an[i])) @ np.array(bx[i])) / .02, 0, 1) * .8)
            return w
        s.trf = f; cuts = [(s.an[i], bx[i], .16) for i in (0, 1)] + [(s.at(0, 0, top), s.dir(0, 0, 1), .5)]
        o, P = s.cloth("trousers", f, *s.bounds([*s.an, *s.kn, *s.hip, s.at(0, -.1, .1)], .26), cuts, pin, frames, voxel, bend, slack=slack); d = np.full(len(P), 1.0)
        for i in (0, 1):
            m = np.linalg.norm(P - np.array(s.kn[i]), axis=1) <= np.linalg.norm(P - np.array(s.kn[1 - i]), axis=1); u = (P - np.array(s.kn[i])) @ np.array(bx[i])
            for b in bands: d = np.where(m & (np.abs(u - s.thigh * b) < np.abs(d)), u - s.thigh * b, d)
        mat(o, mate, c); bandmap(o, d); mod(o, "SOLIDIFY", thickness=.006, offset=-1, use_rim_only=True); apply(o); smooth(o); thin(o, tris); s.tr = o; s.ttree = bvh([o]); s.parts.append(o); return o

    def boots(s, c="#1c1b1a", tris=1300):
        for i in (0, 1):
            def f(P):
                d = join_soft(s_limb(P, (0, .01, .06), (0, .015, .19), .054, .056), s_limb(P, (0, .02, .045), (0, -.12, .035), .048, .046), .05); d = join_soft(d, s_egg(P, (0, -.135, .045), (.056, .075, .048)), .02)
                return np.maximum(d - .0022 * (1 - np.abs(2 * noise3(P * [1, 1, 2], 30, 3) - 1)) ** 2, -(P[:, 2] - .018))
            o = sdf("boot", f, (-.1, -.23, 0), (.1, .1, .31), .008, target=tris); mat(o, "leather", c); s_ = sdf("sole", lambda P: np.maximum(join_soft(s_limb(P * [1, 1, 0], (0, .025, 0), (0, -.06, 0), .054, .050), s_limb(P * [1, 1, 0], (0, -.06, 0), (0, -.145, 0), .050, .060), .02), np.abs(P[:, 2] - .014) - .014), (-.1, -.23, -.01), (.1, .1, .05), .008, target=350); mat(s_, "rubber", "#0f0f10")
            tc = sdf("toecap", lambda P: np.maximum(s_egg(P, (0, -.140, .042), (.061, .079, .052)), np.maximum(P[:, 1] + .150, .020 - P[:, 2])), (-.1, -.24, 0), (.1, -.1, .12), .007, target=250); mat(tc, "leather", "#2d2b28")
            M = Matrix.Translation((s.an[i].x, s.an[i].y, s.an[i].z - .10)) @ Matrix.Rotation(s.toes[i], 4, "Z")
            for q in (o, s_, tc): xf(q, M); s.parts.append(q)

    def tuck(s, z=-.04):
        """removes the part of the trousers that nobody can see below the coat"""
        bm = bmesh.new(); bm.from_mesh(s.tr.data); Q = s.loc(coords(s.tr)); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[int(i)] for i in np.nonzero(Q[:, 2] > z)[0]], context="VERTS"); bm.to_mesh(s.tr.data); bm.free()

    def collar(s, c, open_=.10, h=.075, tilt=-14, inner="#111318"):
        def f(u, v): a = (u - .5) * 2 * (np.pi - open_); r = 1 + .06 * v + .015 * np.sin(a * 5); return np.stack([np.sin(a) * .098 * r, np.cos(a) * .108 * r + .012, h * v * (1 + .12 * np.cos(a)) + .004 * np.sin(a * 7)], -1)
        o = param("collar", f, 44, 6, thick=.011, bevel=.003, inward=False); uv(o, np.full((len(o.data.vertices), 2), .3)); mat(o, "cloth_plain", c); xf(o, s.T @ Matrix.Translation((0, .0, .492)) @ Matrix.Rotation(math.radians(-tilt), 4, "X")); s.parts.append(o)

    def add(s, o, m, c): mat(o, m, c); s.parts.append(o); return o

    def details(s, c, light="#d8dbd6", flap=True, pockets=True, radio=True):
        t = s.tree; f = lambda n, *a, **k: s.add(patch(n, t, *a, **k), "cloth_plain", c); D = s.dir
        if flap:
            s.add(patch("flap", t, s.at(0, -.2, .14), D(0, -1, 0), D(0, 0, 1), .062, .60, step=.014, thick=.007, stiff=14), "cloth_plain", c)
            for z in (.37, .245, .12, -.005): x = patch("clasp", t, s.at(-.004, -.2, z), D(0, -1, 0), D(0, 0, 1), .072, .017, off=.013, thick=.005, step=.012, bevel=.0015); s.add(x, "steel", "#b4b7ba")
        if pockets:
            for q in (-1, 1): f("pocket", s.at(q * .125, -.2, -.045), D(q * .45, -1, 0), D(0, 0, 1), .135, .125, thick=.010, stiff=16); f("pocketflap", s.at(q * .125, -.2, .025), D(q * .45, -1, 0), D(0, 0, 1), .142, .050, off=.014, thick=.006, stiff=16)
            f("chestpocket", s.at(.11, -.2, .345), D(.2, -1, .1), D(0, 0, 1), .10, .10, thick=.010, stiff=16)
        if radio:
            p, n = s.at(.11, -.2, .36), D(.2, -1, .1); r = t.ray_cast(p + n * .2, -n)[0]; p = (r or p) + n * .024; R = Matrix.Translation(p) @ s.T.to_3x3().normalized().to_4x4() @ Matrix.Rotation(.2, 4, "Z"); L = [cube("radio", (0, 0, 0), (.056, .032, .108), bevel=.006), cube("rad2", (0, -.017, -.012), (.040, .004, .044), bevel=.001), tube("ant", (-.018, .004, .05), (-.018, .004, .17), .0055, .004, 10), tube("knob", (.014, 0, .05), (.014, 0, .068), .009, None, 14, .001)]
            for o, k in zip(L, ("#1d1f22", "#3a3d41", "#0e0f10", "#c8451c")): xf(o, R); s.add(o, "plastic", k)

    def tank(s, c="#d9b81c", straps="#17181a", chest=True, mask=False):
        R = s.T @ Matrix.Translation((0, .155 + .006, .20)) @ Matrix.Rotation(math.radians(4), 4, "X"); L = []
        def a(o, m, k): mat(o, m, k); xf(o, R); s.parts.append(o); L.append(o)
        a(cube("plate", (0, .03, .0), (.26, .022, .50), bevel=.010), "plastic", "#1b1d20"); a(lathe("bottle", [(0, -.30), (.012, -.30), (.012, -.272), (.028, -.268), (.056, -.250), (.072, -.222), (.076, -.19), (.076, .17), (.071, .205), (.052, .235), (.026, .252), (0, .256)], (0, .125, .02), 32), "shell", c)
        for z in (-.08, .12): a(lathe("bstrap", [(.0765, -.018), (.080, -.018), (.080, .018), (.0765, .018)], (0, .125, z), 32), "webbing", "#17181a")
        a(lathe("label", [(.0768, -.045), (.0772, .035)], (0, .125, .02), 32), "reflex", "#d9dcd8"); a(tube("bvalve", (0, .125, -.29), (0, .125, -.335), .016, None, 16, .002), "steel", "#a7aaad"); a(tube("bknob", (0, .125, -.335), (0, .125, -.365), .024, .022, 14, .003), "rubber", "#121314"); a(pipe("bhose", [(.012, .125, -.31), (.07, .09, -.30), (.09, .045, -.2), (.085, .04, .1), (.075, .045, .26)], .0075, 8), "rubber", "#101112")
        allt = bvh([s.jk] + [L[0]]); cen = lambda p: s.at(0, .02, min(.42, s.loc(np.array([p[:]]))[0][2])); loc = lambda P: [s.at(*p) for p in P]
        if chest:
            for q in (-1, 1): st = s.add(ribbon("strap", s.tree, loc([(q * .075, .17, .42), (q * .088, .10, .53), (q * .10, .0, .56), (q * .108, -.11, .50), (q * .118, -.17, .36), (q * .15, -.19, .20), (q * .19, -.12, .09), (q * .20, .02, .04)]), cen, .058, thick=.010, off=.007), "webbing", straps); s.add(ribbon("strap2", bvh([st]), loc([(q * .112, -.17, .42), (q * .122, -.19, .32), (q * .145, -.20, .22)]), None, .024, thick=.003, off=.003, normal=lambda p: p - s.at(0, .02, s.loc(np.array([p[:]]))[0][2])), "reflex", "#e6e62e")
        n = 14; s.add(ribbon("belt", s.tree, [s.at(math.sin(i / n * 2 * math.pi) * .24, -math.cos(i / n * 2 * math.pi) * (.20 + .1 * s.b), .035) for i in range(n)], lambda p: s.at(0, -.03 * s.b, .035), .045, thick=.005, off=.005, closed=True, stiff=14), "webbing", straps)
        p, nn = s.at(0, -.3, .035), s.dir(0, -1, 0); r = s.tree.ray_cast(p + nn * .2, -nn)[0]
        if r: o = cube("bbuckle", (0, 0, 0), (.070, .016, .056), bevel=.005); o.matrix_basis = Matrix.Translation(r + nn * .020) @ s.T.to_3x3().normalized().to_4x4(); bake(o); s.add(o, "plastic", "#222428")
        return R

    def gauge(s, side=-1):
        p, n = s.at(side * .125, -.2, .23), s.dir(side * .3, -1, 0); r = s.tree.ray_cast(p + n * .2, -n)[0] or p; q = r + n * .035; R = Matrix.Translation(q) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()
        for o, m, k in ((lathe("gauge", [(0, -.014), (.030, -.014), (.034, -.008), (.034, .010), (.029, .013), (.028, .008), (0, .008)], seg=24), "rubber", "#141516"), (lathe("dial", [(0, .0085), (.027, .0085)], seg=24), "plastic", "#e8e6da"), (cube("needle", (.004, .006, .0095), (.003, .022, .001), (0, 0, -.6)), "plastic", "#c1271f")): mat(o, m, k); xf(o, R); s.parts.append(o)
        s.add(pipe("ghose", [q + s.dir(0, 0, 1) * .03, s.at(side * .13, -.21, .34) + s.dir(0, -1, 0) * .02, s.at(side * .115, -.16, .47) + s.dir(0, -1, .5) * .03, s.at(side * .10, -.0, .57) + s.dir(0, 0, 1) * .03, s.at(side * .07, .14, .46) + s.dir(0, .5, .8) * .03], .006, 8), "rubber", "#101112")

    def finish(s, extra=(), tiny=True):
        L = [o for o in s.parts]; bake_ao(L, .35, 40, .80); groups = {}
        for o in L: groups.setdefault(o.data.materials[0].name, []).append(o)
        for k, g in groups.items():
            if k == "cloth_plain" or any(o.data.uv_layers for o in g):
                for o in g:
                    if not o.data.uv_layers: uv(o, np.full((len(o.data.vertices), 2), .3))
            for o in g:
                for l in o.data.uv_layers: l.name = "UVMap"
            join(g, k)
        n = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.context.scene.objects}; print(s.name, n, round(time.time() - T0), "s"); save(out(s.name))


def _islands(bm):
    left = set(bm.verts); r = []
    while left:
        a = [left.pop()]; isl = set(a)
        while a:
            v = a.pop()
            for e in v.link_edges:
                w = e.other_vert(v)
                if w in left: left.discard(w); isl.add(w); a.append(w)
        r.append(isl)
    return r


FIST = [(62, 80, 55)] * 4
OPEN = [(12, 14, 10)] * 4
def grip(r): a = {.02: (58, 72, 50), .03: (46, 62, 42), .04: (36, 54, 36), .05: (28, 46, 32)}[r]; return [a] * 4


def chief():
    """crew, left: round, sand coloured gear, white helmet, golden visor; thumb up and a rubber duck on the flat hand"""
    m = Man("chief", belly=1.0, tall=.975, wide=1.10, lean=(-8, 5, 4), root=(.03, .01, .945), headturn=(7, -13, 6), feet=((-.23, .02), (.20, -.04)), hands=((-.37, -.33, 1.31), (.32, -.36, 1.08)), poles=((-1, .5, -.8), (1, .45, -.8)))
    c = "#b5a583"; m.trousers(c, slack=.13, bend=.5); m.jacket(c, slack=.13, bend=.5); m.tuck(); m.collar("#a08f6c"); m.details(c); m.boots(); m.tank(); m.gauge()
    head(m.parts, m.H, "#eeebe0", visor="visor_gold", hood="#b9ab8c", front="#b3202a", stripe="#d9dcd8")
    m.parts.append(glove("gr", -1, Matrix.Translation(m.wr[0] + m.bx[0] * .045) @ frame(m.bx[0] + V((.10, -.15, .1)), (-1, .1, .1)).to_4x4(), [(80, 92, 60), (82, 92, 60), (84, 92, 60), (86, 92, 60)], ((.35, .2, -.15), (1, .05, .05), (1, -.08, .16)), colr="#6b7078"))
    M = Matrix.Translation(m.wr[1] + m.bx[1] * .045) @ frame(V((.05, -1, .10)), (0, 0, -1)).to_4x4(); m.parts.append(glove("gl", 1, M, [(8, 16, 16), (6, 14, 14), (8, 16, 14), (12, 18, 16)], ((1, .55, .1), (.8, .8, -.1), (.6, .9, -.2)), colr="#6b7078")); duck(m, M @ V((0, .072, -.022)))
    m.finish()


def duck(m, p, s=1.0, yaw=.5):
    def f(P):
        d = join_soft(s_egg(P, (0, .008, .040), (.046, .060, .038)), s_ball(P, (0, -.030, .096), .033), .014); d = join_soft(d, s_limb(P, (0, .05, .052), (0, .078, .076), .016, .006), .02)
        for q in (-1, 1): d = join_soft(d, s_egg(P, (q * .044, .016, .046), (.010, .034, .020)), .004)
        return np.maximum(d, -P[:, 2])
    M = Matrix.Translation(p) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(s, 4)
    for o, mt, c in ((sdf("duck", f, (-.07, -.08, -.01), (.07, .10, .14), .004, target=3000), "vinyl", "#f2bd0c"), (sdf("beak", lambda P: join_soft(s_egg(P, (0, -.066, .094), (.017, .017, .0055)), s_egg(P, (0, -.063, .086), (.013, .013, .004)), .002), (-.03, -.09, .07), (.03, -.04, .11), .003, target=900), "vinyl", "#e0540f")): mat(o, mt, c); xf(o, M); m.parts.append(o)
    for q in (-1, 1):
        for o, c in ((ball("eye", (q * .0190, -.0535, .108), .0072, seg=14), "#f4f2ea"), (ball("pup", (q * .0212, -.0578, .1087), .0044, seg=12), "#0b0b0c")): mat(o, "vinyl", c); xf(o, M); m.parts.append(o)


def branch(M, add, hose=None, pistol=True):
    """the nozzle: +Y is where the water goes, origin at the coupling, tip at y = .37"""
    q = Matrix.Rotation(-math.pi / 2, 4, "X")  # turned things stand on Z, now they point to +Y
    def a(o, m, c): mat(o, m, c); xf(o, M); add(o)
    def l(name, prof, m, c, seg=36): o = lathe(name, prof, seg=seg); xf(o, q); a(o, m, c)
    l("coupling", [(.022, -.045), (.030, -.045), (.030, -.03), (.037, -.028), (.037, -.004), (.031, .0), (.031, .012), (.040, .014), (.040, .034), (.030, .038), (.024, .05)], "steel", "#b7b9bb")
    for i in range(2): o = cube("lug", (0, 0, 0), (.022, .018, .014), bevel=.003); o.matrix_basis = Matrix.Rotation(i * math.pi + .5, 4, "Y") @ Matrix.Translation((.043, .024, 0)); a(o, "steel", "#aeb1b4")
    l("body", [(.024, .045), (.029, .05), (.029, .10), (.034, .105), (.034, .165), (.029, .17), (.029, .19)], "anodized", "#1f2226"); l("ring", [(.030, .185), (.037, .19), (.038, .20), (.038, .222), (.036, .228), (.030, .23)], "anodized", "#b3201c"); l("band", [(.0345, .125), (.0352, .127), (.0352, .147), (.0345, .149)], "reflex", "#d8b51c")
    for i in range(16): o = cube("knurl", (0, 0, 0), (.006, .026, .004), bevel=.001); o.matrix_basis = Matrix.Rotation(i / 16 * 2 * math.pi, 4, "Y") @ Matrix.Translation((0, .2085, .0385)); a(o, "anodized", "#8f1815")
    l("bumper", [(.030, .228), (.040, .232), (.047, .25), (.050, .285), (.051, .335), (.048, .345), (.042, .345), (.034, .325), (.028, .30), (.012, .295), (0, .295)], "rubber", "#141517", 44); l("bafflerod", [(.016, .29), (.016, .322), (.012, .328), (0, .328)], "steel", "#b9bbbe", 20)
    for i in range(18): o = cube("tooth", (0, 0, 0), (.0085, .020, .010), bevel=.002, segments=1); o.matrix_basis = Matrix.Rotation(i / 18 * 2 * math.pi, 4, "Y") @ Matrix.Translation((0, .352, .0455)); a(o, "rubber", "#141517")
    for i in range(12): o = cube("rib", (0, 0, 0), (.006, .06, .005), bevel=.0015, segments=1); o.matrix_basis = Matrix.Rotation(i / 12 * 2 * math.pi, 4, "Y") @ Matrix.Translation((0, .295, .0515)); a(o, "rubber", "#17181b")
    g = sdf("grip", lambda P: np.minimum(join_soft(s_limb(P * [1.25, 1, 1], (0, .075, -.03), (0, .045, -.150), .019, .020), s_box(P, (0, .072, -.034), (.014, .026, .014), .008), .02), 9) - .0016 * np.sin(np.clip((-P[:, 2] - .055) * 330, 0, 25)), (-.04, 0, -.19), (.04, .12, -.0), .004, target=1800); a(g, "rubber", "#1a1b1e") if pistol else bpy.data.objects.remove(g)
    a(pipe("bale", [(-.036, .135, 0), (-.046, .13, .012), (-.050, .10, .060), (-.040, .085, .083), (0, .080, .088), (.040, .085, .083), (.050, .10, .060), (.046, .13, .012), (.036, .135, 0)], .0075, 12), "anodized", "#c9cbcd")
    for s in (-1, 1): a(tube("pivot", (s * .030, .135, 0), (s * .044, .135, 0), .013, .012, 16, .002), "steel", "#b7b9bb")
    if hose: o = pipe("hose", [M @ V((0, -.03, 0)), M @ V((0, -.12, 0))] + [V(p) for p in hose], .031, 16); mat(o, "hose", "#c8bfa6"); add(o)


HIP = [(28, 30, 22), (30, 30, 22), (32, 32, 22), (34, 34, 24)]


def lanky():
    """crew, right: tall and thin, dark blue gear, yellow-green helmet. Tries to drink coffee through a breathing mask"""
    m = Man("lanky", belly=0.0, tall=1.045, wide=.93, lean=(3, -5, -8), root=(.02, 0, 1.0), headturn=(-3, 5, 10), feet=((-.15, .03), (.19, -.05)), hands=((-.17, -.30, 1.50), (.315, .02, 1.05)), poles=((-1, .1, -.7), (1, .55, -.1)))
    mouth = m.H @ V((0, -.172, -.118)); f = (m.H.to_3x3() @ V((0, -1, 0))).normalized(); mug = mouth + f * .040 + V((0, 0, .012)); ax = (V((0, 0, 1)) * .55 - f * .85).normalized(); side = ax.cross(f).normalized()
    if side.x > 0: side = -side
    gripc = mug + side * .058 - ax * .010; d = (V((-side.x * .35, -.25, .75))).normalized(); d = (-f * .15 + V((0, 0, .8)) + V((.35, 0, 0))).normalized(); m.wr[0] = gripc - d * .115 + side * .045 + f * .01
    m.el[0] = ik(m.sh[0], m.wr[0], m.up, m.fo, (-1, .0, -.8)); c = "#36415c"
    m.trousers(c, slack=.14, bend=.5); m.jacket(c, slack=.14, bend=.5); m.tuck(); m.collar("#2f3950"); m.details(c, radio=False); m.boots(); m.tank("#c9cfd2"); m.gauge(1)
    head(m.parts, m.H, "#cfe01e", mask=True, hood="#2f3136", front="#20242c", stripe="#d9dcd8")
    pn = (-side).normalized(); zz = (d.cross(V((0, 0, 1)).cross(d))); M = Matrix.Translation(m.wr[0]) @ frame(d, side * 1.0 + f * .35).to_4x4(); m.parts.append(glove("gr", -1, M, [(50, 78, 50), (54, 78, 50), (58, 78, 50), (62, 78, 50)], ((.1, .7, -.75), (-.5, .75, -.45), (-.75, .6, -.2)), colr="#d3b27a", palm="#9a7a50", pad="#3b4048", band="#c9cbcd"))
    M = Matrix.Translation(m.wr[1] + V((-.012, -.03, -.03))) @ frame(V((-.45, -.88, -.16)), (1, -.5, .10)).to_4x4(); m.parts.append(glove("gl", 1, M, HIP, ((.7, .45, -.35), (.55, .8, -.3), (.4, .9, -.3)), colr="#d3b27a", palm="#9a7a50", pad="#3b4048", band="#c9cbcd"))
    R = Matrix.Translation(mug) @ ax.to_track_quat("Z", "Y").to_matrix().to_4x4()
    o = lathe("mug", [(0, -.046), (.033, -.046), (.037, -.043), (.039, -.02), (.0395, .046), (.0385, .0485), (.0360, .0475), (.0355, .040), (.035, -.030), (0, -.036)], seg=40); mat(o, "glaze", "#f1efe8"); xf(o, R); m.parts.append(o)
    hx = (R.inverted().to_3x3() @ side).normalized(); hx.z = 0; hx.normalize(); o = pipe("ear", [hx * .037 + V((0, 0, .027)), hx * .058 + V((0, 0, .030)), hx * .070 + V((0, 0, .012)), hx * .068 + V((0, 0, -.014)), hx * .054 + V((0, 0, -.028)), hx * .037 + V((0, 0, -.026))], .0058, 10); mat(o, "glaze", "#f1efe8"); xf(o, R); m.parts.append(o)
    for i in range(1): o = lathe("mugband", [(.0397, -.012), (.0400, -.010), (.0400, .016), (.0397, .018)], seg=40); mat(o, "glaze", "#b3202a"); xf(o, R); m.parts.append(o)
    # the coffee runs over the mask and down the coat
    r = random.Random(3); t = m.tree
    def drip(pts, rr): o = pipe("coffee", pts, rr, 8); mat(o, "coffee", "#b08d5c"); m.parts.append(o)
    lip = mug + ax * .046 - f * .012; side.normalize()
    for q, l, rr in ((-.034, .30, .0065), (.036, .20, .0055), (.004, .36, .0075)):  # falls in front of the coat
        p0 = lip + side * q; z0 = p0.z; pts = [p0 + f * -.01, p0 + f * .012]; k = 0
        while k < l: k += .03; pts.append(V((p0.x + .005 * math.sin(k * 55 + q * 90), p0.y + f.y * (.030 + .05 * min(1, k * 3)), z0 - .015 - k)))
        drip(pts, rr); e_ = pts[-1]
        for i in range(9): o = ball("drop", e_ + V((r.gauss(0, .012), r.gauss(0, .008), -.015 - i * .022 + r.gauss(0, .005))), r.uniform(.003, .007), (1, 1, 1.5), 8); mat(o, "coffee", "#b08d5c"); m.parts.append(o)
    for i in range(22): p = lip + V((r.gauss(0, .075), -.03 + r.gauss(0, .03), r.uniform(-.10, .06))); o = ball("drop", p, r.uniform(.0025, .0065), (1, 1, 1.2), 8); mat(o, "coffee", "#b08d5c"); m.parts.append(o)
    for x, z, w in ((.01, .25, .085), (-.045, .16, .05)):  # stains on the coat
        o = patch("stain", bvh([p for p in m.parts if p.name.startswith(("flap", "jacket", "pocket"))]), m.at(x, -.25, z), m.dir(0, -1, 0), m.dir(0, 0, 1), w, w * 1.7, off=.003, thick=.002, step=.006, bevel=.0004, stiff=1, shape=lambda u, v: (u - .5) ** 2 * 4 + (v - .5) ** 2 * 4 < .72 + .13 * math.sin(math.atan2(v - .5, u - .5) * 5 + x * 90)); mat(o, "coffee", "#7d6444"); m.parts.append(o)
    m.finish()


def nozzleman():
    """play, left: seen from behind, leans back against the push of the water"""
    m = Man("nozzleman", belly=.25, tall=1.0, wide=1.0, lean=(-13, 0, -14), root=(0, .13, .90), headturn=(12, 0, 6), feet=((-.24, .30), (.20, -.20)), toes=(-.55, .1), hands=((-.15, -.18, 1.09), (.03, -.36, 1.16)), poles=((-1, .6, -.6), (1, .2, -.9)))
    d = V((0, -.97, .245)).normalized(); M = Matrix.Translation((-.07, -.23, 1.17)) @ frame(d, (0, 0, 1)).to_4x4(); m.wr[0] = M @ V((.012, -.028, -.085)); ML = hold(m, 1, M @ V((0, .05, .0)), d, V((.55, .1, -1)), gap=.052, pole=(1, .3, -1))
    for i in (0,): m.el[i] = ik(m.sh[i], m.wr[i], m.up, m.fo, ((-1, .5, -.5), (1, .3, -1))[i]); print("reach", i, (m.wr[i] - m.sh[i]).length)
    c = "#36415c"; m.trousers(c, slack=.12, bend=.5, tris=4000); m.jacket(c, slack=.12, bend=.5, tris=8000); m.tuck(); m.collar("#2f3950"); m.boots(); m.tank("#d2ae17")
    head(m.parts, m.H, "#c02a1e", visor="visor_gold", stripe="#e2e4dd", tris=.6); R = M.to_3x3()
    m.parts.append(glove("gr", -1, Matrix.Translation(m.wr[0]) @ frame(R @ V((-.12, .95, .10)), R @ V((1, .15, 0))).to_4x4(), [(62, 78, 45)] * 4, ((.0, .75, -.7), (-.35, .8, -.4), (-.55, .75, .1)), tris=3500, colr="#d3b27a", palm="#9a7a50", pad="#3b4048"))
    m.parts.append(glove("gl", 1, ML, [(34, 52, 38)] * 4, ((.35, .75, -.55), (-.2, .8, -.75), (-.45, .5, -.8)), tris=3500, colr="#d3b27a", palm="#9a7a50", pad="#3b4048"))
    # letters on the back would be hidden by the bottle: they are on the coat tail
    branch(M, m.parts.append, None); o = pipe("hose", [M @ V((0, -.03, 0)), M @ V((0, -.14, 0)), (-.12, .10, 1.02), (-.30, .24, .90), (-.38, .36, .60), (-.40, .50, .22), (-.42, .72, .045), (-.55, 1.1, .034), (-.9, 1.4, .034)], .031, 16); mat(o, "hose", "#c8bfa6"); m.parts.append(o)
    tip = M @ V((0, .36, 0)); print("NOZZLE", tip[:]); open(os.path.join(HERE, "out", "nozzle.txt"), "w").write("%f %f %f" % tip[:]); m.finish()


def cook():
    """play, right: T-shirt, braces, belly. Toasts a sausage"""
    m = Man("cook", belly=1.15, tall=.98, wide=1.05, lean=(-4, 3, 0), root=(0, .0, .95), headturn=(2, -6, -8), feet=((-.16, -.03), (.20, .04)), hands=((-.16, -.50, 1.22), (.325, .03, .99)), poles=((-1, .3, -.8), (1, .6, -.1)))
    c = "#a8936c"; m.trousers(c, slack=.13, bend=.5, top=.085, tris=5000); jt = m.ttree; m.jacket("#e6e3da", slack=.09, bend=.25, mate="tshirt", ease=.018, short=True, skirt=.045, tris=6000)
    for q in (-1, 1):
        cen = lambda p: m.at(0, .0, min(.42, m.loc(np.array([p[:]]))[0][2])); P = [(q * .11, -.26, .05), (q * .115, -.24, .20), (q * .11, -.16, .38), (q * .10, -.06, .50), (q * .095, .04, .51), (q * .07, .13, .40), (q * .035, .15, .26)]
        m.add(ribbon("brace", m.tree, [m.at(*p) for p in P], cen, .038, thick=.004, off=.003, stiff=4), "webbing", "#b5201c")
    m.add(ribbon("bracey", m.tree, [m.at(0, .15, .27), m.at(0, .16, .18), m.at(0, .16, .08), m.at(0, .16, .05)], lambda p: m.at(0, 0, m.loc(np.array([p[:]]))[0][2]), .040, thick=.004, off=.003, stiff=4), "webbing", "#b5201c")
    bt = bvh([m.jk, m.tr]); n = 18; wb = ribbon("waistband", bt, [m.at(math.sin(i / n * 2 * math.pi) * .27, -.035 - math.cos(i / n * 2 * math.pi) * .25, .062) for i in range(n)], None, .050, thick=.006, off=.004, closed=True, stiff=10, normal=lambda p: p - m.at(0, -.035, .062)); uv(wb, np.full((len(wb.data.vertices), 2), .3)); m.add(wb, "cloth_plain", "#94805a")
    pt = patch("bracepatch", m.tree, m.at(0, .3, .265), m.dir(0, 1, 0), m.dir(0, 0, 1), .07, .06, off=.008, thick=.003, step=.01); m.add(pt, "leather", "#4a3221")
    def arms(P):
        d = None
        for i in (0, 1):
            a = np.minimum(s_limb(P, m.sh[i], m.el[i], .060, .047), join_soft(s_limb(P, m.el[i], m.el[i].lerp(m.wr[i], .35), .046, .049), s_limb(P, m.el[i].lerp(m.wr[i], .35), m.wr[i], .049, .031), .03)); d = a if d is None else np.minimum(d, a)
        return d - .001 * noise3(P, 60, 2)
    lo, hi = m.bounds([*m.sh, *m.el, *m.wr], .1); o = sdf("arms", arms, lo, hi, .009, target=2600); m.add(o, "skin", "#c49a84"); nk = sdf("neck", lambda P: join_soft(s_limb(P, m.at(0, .03, .42), m.H @ V((0, .02, -.06)), .066, .064), s_egg(P, m.H @ V((0, 0, 0)), (.086, .10, .12)), .03), *m.bounds([m.at(0, 0, .5), m.H @ V((0, 0, 0))], .16), .010, target=700); m.add(nk, "skin", "#c49a84")
    m.boots(); n0 = len(m.parts); head(m.parts, m.H @ Matrix.Rotation(math.radians(-9), 4, "X"), "#eeebe0", visor=None, front="#b3202a", tris=.6); m.parts = [p for p in m.parts if not p.name.startswith("hood")]
    d = V((.0, -1, .03)).normalized(); h = m.wr[0] + V((.0, -.085, .0)); M = Matrix.Translation(m.wr[0]) @ frame(V((.05, -1, .02)), (-1, 0, .1)).to_4x4(); m.parts.append(glove("gr", -1, M, [(66, 80, 50)] * 4, ((.1, .75, -.7), (-.35, .8, -.4), (-.6, .7, .1)), tris=3500, colr="#d3b27a", palm="#9a7a50", pad="#3b4048")); ctr = M @ V((0, .098, -.034)); d = V((.10, -1, .16)).normalized()
    M = Matrix.Translation(m.wr[1] + V((-.012, -.03, -.02))) @ frame(V((-.45, -.88, -.16)), (1, -.5, .10)).to_4x4(); m.parts.append(glove("gl", 1, M, HIP, ((.7, .45, -.35), (.55, .8, -.3), (.4, .9, -.3)), cuff=False, tris=3500, colr="#d3b27a", palm="#9a7a50", pad="#3b4048"))
    f_ = (m.wr[1] - m.el[1]).normalized(); gp = M @ V((0, .012, 0)); g_ = sdf("cuffh", lambda P: join_soft(s_ball(P, gp, .036), s_limb(P, m.wr[1] + f_ * .012, m.wr[1] - f_ * .075, .038, .046), .02) - .0015 * noise3(P, 60, 4), [x - .13 for x in m.wr[1]], [x + .13 for x in m.wr[1]], .006, target=1200); mat(g_, "leather", "#d3b27a"); m.parts.append(g_)
    a = m.parts.append
    for o, mt, col in ((tube("handle", ctr - d * .12, ctr + d * .14, .013, .012, 14, .003), "varnish", "#7a4a22"), (tube("rod", ctr + d * .13, ctr + d * 1.35, .0055, .005, 10), "steel", "#a9abad"), (pipe("hook", [ctr - d * .12, ctr - d * .15 + V((.02, 0, 0)), ctr - d * .17, ctr - d * .15 - V((.02, 0, 0)), ctr - d * .12], .003, 8), "steel", "#a9abad")): mat(o, mt, col); a(o)
    e = ctr + d * 1.35; s_ = d.cross(V((0, 0, 1))).normalized()
    for q in (-1, 1): o = pipe("prong", [e - d * .02, e + s_ * q * .022 + d * .03, e + s_ * q * .024 + d * .22], .0040, 8); mat(o, "steel", "#a9abad"); a(o)
    sc = e + d * .15
    def saus(P): Q = P - np.array(sc[:]); t = Q @ np.array(s_[:]); w = Q - t[:, None] * np.array(s_[:]) - np.array([0, 0, 1]) * (-.012 + 1.6 * t[:, None] ** 2); return np.sqrt((w ** 2).sum(1) + np.maximum(np.abs(t) - .12, 0) ** 2) - .034 + .0012 * noise3(P, 70)
    o = sdf("sausage", saus, [x - .18 for x in sc], [x + .18 for x in sc], .006, target=1200); mat(o, "sausage", "#a3502a"); P = coords(o); k = np.clip(noise3(P, 38, 4) * 2.2 - .9, 0, 1)[:, None]; paint(o, np.array(hexcol("#b0582c")) * (1 - k) + np.array(hexcol("#2a120a")) * k); a(o); m.finish()


def hands():
    """your own hands: built in the space of the camera, +Y = ahead, +Z = up"""
    m = Man.__new__(Man); m.name = "hands"; m.parts = []; m.T = Matrix.Identity(4); m.b = 0; tip = V((.32, .95, -.22)); d = V((-.10, 1, .13)).normalized(); M = Matrix.Translation(tip - d * .36) @ frame(d, (.05, 0, 1)).to_4x4(); R = M.to_3x3(); G = 1.0
    m.wr = [None, None]; m.el = [V((.68, .30, -.44)), V((-.04, .38, -.62))]; c = "#36415c"; TAN = dict(step=.0032, tris=7000, colr="#d3b27a", palm="#9a7a50", pad="#3b4048", band="#d8dc4a", gaunt=.86)
    MR = hold(m, 0, M @ V((0, .028, 0)), d, R @ V((.55, .0, .84)), gap=.059, reach=.082, bias=.35); ML = hold(m, 1, M @ V((0, .135, 0)), d, R @ V((-.30, -.05, -1)), gap=.054, reach=.080); m.an = m.wr; m.el = [m.wr[i] - (q.to_3x3() @ V((0, 1, 0))) * .36 + V((.05 - .10 * i, 0, -.07)) for i, q in enumerate((MR, ML))]
    m.parts.append(glove("gr", -1, MR, [(26, 52, 40), (28, 54, 40), (30, 56, 42), (34, 58, 44)], ((.65, .55, -.45), (.25, .75, -.75), (-.1, .7, -.8)), **TAN)); m.parts.append(glove("gl", 1, ML, [(30, 56, 40), (32, 56, 40), (34, 58, 40), (36, 60, 40)], ((.55, .65, -.45), (.05, .85, -.7), (-.25, .7, -.8)), **TAN))
    for i in (0, 1):
        w, e = m.wr[i], m.el[i]; ax = (w - e).normalized(); w2 = w - ax * .050; L = (w2 - e).length; ee = e - ax * .06
        f = lambda P: s_limb(P, ee, w2 + ax * .06, .078, .064); pin = lambda P: np.maximum(np.clip(1 - np.abs((P - np.array(w2)) @ np.array(ax)) / .02, 0, 1) * .9, np.clip(1 - np.abs((P - np.array(e)) @ np.array(ax)) / .02, 0, 1))
        lo, hi = m.bounds([ee, w2 + ax * .06], .12); m.bounds_ = None; col = lambda P: s_limb(P, ee, w2, .055, .044); o, P = m.cloth("sleeve", f, lo, hi, [(w2, ax, .2), (e, -ax, .2)], pin, 30, .0085, .35, collide=col, slack=.16); t = L - (P - np.array(e)) @ np.array(ax)
        mat(o, "cloth", c); bandmap(o, t - .075); mod(o, "SOLIDIFY", thickness=.007, offset=-1, use_rim_only=True); apply(o); smooth(o); thin(o, 5000); m.parts.append(o)
        x = param("cuff", lambda u, v: np.stack([np.cos(u * 6.2832) * (.047 + .002 * np.sin(u * 25)), np.sin(u * 6.2832) * (.047 + .002 * np.sin(u * 25)), v * .06], -1), 40, 5, True, thick=.004); x.matrix_basis = Matrix.Translation(w2 - ax * .03) @ ax.to_track_quat("Z", "Y").to_matrix().to_4x4(); bake(x); mat(x, "knit", "#3c3f45"); m.parts.append(x)
    branch(M, m.parts.append, pistol=False); o = pipe("hose", [M @ V((0, -.03, 0)), M @ V((0, -.085, -.01)), (.355, .455, -.40), (.335, .43, -.62), (.32, .47, -.95), (.30, .5, -1.4)], .031, 20); mat(o, "hose", "#c8bfa6"); m.parts.append(o)
    bake_ao(m.parts, .25, 48, .8, ground=False); groups = {}
    for o in m.parts: groups.setdefault(o.data.materials[0].name, []).append(o)
    [join(g, k) for k, g in groups.items()]; save(out("hands"))


if __name__ == "__main__":
    for w in sys.argv[1:]: new(); _named.clear(); globals()[w]()
