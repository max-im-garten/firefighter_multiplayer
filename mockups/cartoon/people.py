from shape import *
SKIN, SKIN2 = "#f8b993", "#f6c3a0"
GOLD, NAVY, CREAM = "#e8ac2a", "#2b4a72", "#f6e6bd"


def teeth(mouth, head, z0, z1, depth, thick=.012):
    return lambda P: np.maximum.reduce([mouth(P) - .003, -(head(P) + depth), head(P) + depth - thick * 1.0 - .0, z0 - P[:, 2], P[:, 2] - z1])


def helmet(r, c, trim, badge="#f4e3b0", brim=.30, back=.55, flat=1.0, rx=1.0, tall=1.0, comb=True):
    """old brass-band style fire helmet: dome with ribs, comb, wide brim that sweeps down at the back. Rim at z = 0"""
    out = []; N = 56; R = []; th = np.arange(N) * 2 * math.pi / N; fr = -np.sin(th)  # 1 at the front (-Y)
    def rim(k, dz=0.0):  # k = 0 at the dome .. 1 at the edge
        w = brim * r * (1 + back * np.clip(-fr, 0, 1) ** 2 - .08 * np.abs(np.cos(th)) ** 3); q = r + w * k; z = -r * (.10 * k + .16 * k * k * np.clip(-fr, 0, 1) ** 1.5) + r * .10 * k * k * np.clip(fr, 0, 1) + r * .16 * np.abs(np.cos(th)) ** 2 * k * k
        return np.stack([q * np.cos(th) * rx, q * np.sin(th) * 1.10, z + dz], 1)
    def dome(a, off=0.0):
        rib = 1 + .018 * np.cos(th * 8) ** 6 * math.sin(a) ** .5
        q = (r + off) * math.sin(a) ** .82 * rib; return np.stack([q * np.cos(th) * rx, q * np.sin(th) * 1.10, np.full(N, (r + off) * 1.02 * tall * math.cos(a) ** .9 if a < 1.57 else 0)], 1)
    o = grid("dome", [dome(a) for a in np.linspace(.02, 1.5707, 16)], True); col(o, c, .28, g=.75); out.append(o)
    o = grid("brim", [rim(0, .0), rim(.35, .003), rim(.7, .003), rim(.95, .004), rim(1.03, -.004), rim(1.0, -.016), rim(.7, -.014), rim(.3, -.014), rim(-.12, -.012)], True); col(o, c, .28, g=.6); out.append(o)
    o = grid("edge", [rim(.97, .009), rim(1.05, .006), rim(1.09, -.006), rim(1.05, -.019), rim(.97, -.021)], True); col(o, trim, .3, g=.3); out.append(o)
    b = Loft([(0, 0, .02 * r, r * 1.0 * rx, r * 1.10), (0, 0, .2 * r, r * .995 * rx, r * 1.095)]); o = b.band(0, 1, .014 * r / .16, 48, 4); col(o, trim, .5, g=.2); out.append(o)
    if comb:
        o = Loft([(0, -r * 1.0, r * .62 * tall, .02, .012), (0, -r * .62, r * .98 * tall, .034 * r / .16, .022 * r / .16), (0, 0, r * 1.14 * tall, .036 * r / .16, .034 * r / .16), (0, r * .66, r * .98 * tall, .03 * r / .16, .03 * r / .16), (0, r * 1.09, r * .52 * tall, .018, .012)], (1, 0, 0), 2.6).mesh("comb", 22, 12, (.8, .8)); col(o, trim, .3, g=.4); out.append(o)
    s = r / .16; sh = [(0, -.075), (.035, -.055), (.056, -.015), (.060, .03), (.045, .055), (.02, .052), (0, .072)]; ol = [(x * s, z * s) for x, z in sh] + [(-x * s, z * s) for x, z in sh[::-1][1:-1]]
    for k, cc, d in ((1.0, trim, .0), (.78, badge, .010)):
        e = extrude("badge", [(x * k, z * k) for x, z in ol], .016 * s, (0, -r * 1.10 - .004 - d * s, r * .50), (rad(-14), 0, 0), .005 * s); col(e, cc, .35, g=.3); out.append(e)
    e = Loft([(0, 0, -.026 * s, .02 * s, .006 * s), (0, 0, -.008 * s, .024 * s, .008 * s), (0, 0, .015 * s, .012 * s, .006 * s), (0, 0, .036 * s, .002, .002)]).mesh("drop", 10, 14, (.9, .1)); e.location = (0, -r * 1.10 - .022 * s, r * .50 - .002); e.rotation_euler = (rad(-14), 0, 0); col(e, c, .3, g=.3); out.append(e)
    o = grid('inside', [rim(-.02, -.006), rim(-.12, -.008) , np.stack([.001 * np.cos(th), .001 * np.sin(th), np.full(N, .02)], 1)], True); o.data.flip_normals() if o.data.polygons[5].normal.z > 0 else None; col(o, '#4a3a34', .9, g=0); out.append(o)
    return [fix(o) for o in out]


def brow(p0, p1, p2, w, c, side=1):
    o = Loft([(*p0, w * .55, w * .5), (*p1, w, w * .62), (*p2, w * .30, w * .35)], (0, 0, 1)).mesh("brow", 12, 12, (.9, .9)); col(o, c, .85, g=.5); return o


def big_head(expr="proud", singed=True):
    out = []; hair = "#aebfc9"
    def skull(P):
        q = P.copy(); q[:, 0] = np.abs(q[:, 0])
        d = s_egg(q, (0, .02, .09), (.120, .125, .13)); d = join_soft(d, s_box(q, (0, .0, -.085), (.180, .115, .105), .085), .07)
        d = join_soft(d, s_egg(q, (0, -.095, -.185), (.155, .100, .085)), .05); d = join_soft(d, s_ball(q, (.095, -.095, .012), .052), .04)
        d = cut_soft(d, s_limb(q, (0, -.215, -.17), (0, -.185, -.26), .010), .03); d = join_soft(d, s_egg(q, (0, -.112, .085), (.07, .02, .03)), .03); return d
    def mouth(P):
        x, z = P[:, 0], P[:, 2]; a = np.hypot(x, z - .020) - .172; b = .30 - np.hypot(x, z - .245); w = -join_soft(-a, -b, .012); return np.maximum(w, P[:, 1] + .045)
    fn = lambda P: cut_soft(skull(P), mouth(P), .008)
    o = sdf("head", fn, (-.22, -.22, -.29), (.22, .16, .23), .0055, 5000); col(o, SKIN, .65, g=.35)
    def skin(P, c):
        m = mouth(P); r = np.exp(-((np.abs(P[:, 0]) - .105) ** 2 + (P[:, 2] - .005) ** 2) / .0022) * (P[:, 1] < -.03)
        c = mixc(c, srgb("#ec6f55"), .6 * r); return mixc(c, srgb("#5a1420"), np.minimum((.007 - m) / .002, (-.006 - skull(P)) / .004))
    tint(o, skin); out.append(o)
    t = sdf("teeth", teeth(mouth, skull, -.092, .05, .010, .022), (-.17, -.21, -.10), (.17, -.03, .06), .0045, 1600); col(t, "#fffaf0", .3, g=.1); out.append(t)
    t = sdf("tongue", lambda P: np.maximum(s_egg(P, (0, -.10, -.150), (.085, .07, .035)), mouth(P) + .001), (-.12, -.20, -.17), (.12, 0, -.06), .006, 700); col(t, "#e2605f", .5, g=.4); out.append(t)
    n = sdf("nose", lambda P: join_soft(s_egg(P, (0, -.185, .012), (.062, .062, .052)), join_soft(s_ball(P * A([[1, 1, 1]]) * 1, (.046, -.155, .002), .032), s_ball(P, (-.046, -.155, .002), .032), .01), .02), (-.1, -.26, -.06), (.1, -.08, .08), .006, 1500); col(n, "#ee8f6c", .5, "#f6ad8c"); out.append(n)
    for s in (-1, 1):
        e = sdf("ear", lambda P: cut_soft(s_egg(P, (0, 0, 0), (.022, .034, .05)), s_egg(P, (s * .016, -.012, .004), (.012, .02, .03)), .008), (-.03, -.05, -.06), (.03, .05, .06), .005, 700); e.location = (s * .145, .01, .055); e.rotation_euler = (0, 0, rad(-s * 25)); col(e, SKIN, .65, g=.6); out.append(e)
        # moustache: one big wing with three strands
        for k, (dz, w, ln) in enumerate(((.020, .95, 1.0), (.000, .80, .86), (-.014, .55, .66))):
            m = Loft([(s * .004, -.178, -.026 + dz * .4, .020 * w, .022), (s * .075, -.196, -.026 + dz, .034 * w, .030), (s * .165 * ln, -.172, -.040 + dz, .030 * w, .026), (s * .240 * ln, -.140, (-.005 if k == 0 else -.030) + dz, .018 * w, .017), (s * (.250 if k == 0 else .275) * ln, -.128, (.068 if k == 0 else -.012) + dz, .005, .005)], (0, 0, 1)).mesh("moustache", 22, 14, (.8, .9)); col(m, hair, .8, "#f4f6f2")
            if singed and s > 0: tint(m, lambda P, c: mixc(c, srgb("#17120f"), (P[:, 0] - .15) / .05))
            out.append(m)
        out += eye((s * .052, -.108, .083), .048, look=(.10, -1, .05) if expr == "proud" else (0, -1, .05), up=40 if expr == "proud" else 46, low=-26, roll=-s * 9, iris="#7a4a22", skin="#e99a74", size=36, pupil=18, tall=1.22)
        out.append(brow((s * .020, -.168, .168), (s * .072, -.172, .200), (s * .146, -.125, .150), .023, hair, s))
        h = Loft([(s * .128, .0, .02, .012, .02), (s * .135, .01, .08, .018, .045), (s * .125, .02, .13, .012, .05)], (1, 0, 0)).mesh("side", 8, 12, (.8, .5)); col(h, hair, .85, g=.5); out.append(h)
    if singed:
        g = ball("ember", (.253, -.127, .082), .011, seg=12); col(g, "#ff7a1c", .5, g=0, emit=3.0); out.append(g)
        z = swoop("curl", [(.255, -.127, .095, .005), (.272, -.13, .135, .010), (.250, -.13, .175, .014), (.275, -.13, .22, .015), (.312, -.13, .232, .013), (.312, -.13, .20, .009), (.292, -.13, .198, .004)], (0, 1, 0), 36, 10); col(z, "#8f98a6", .9, "#dfe6ea"); out.append(z)
    hm = helmet(.150, "#d8322b", "#f0b93a", brim=.34, back=.5, tall=.95); place(hm, Matrix.Translation((0, .055, .185)) @ Euler((rad(-16), rad(9), 0)).to_matrix().to_4x4()); out += hm
    # chin strap: lies on the skin
    pts = []
    for a in np.linspace(-150, 150, 25):
        d = A([math.sin(rad(a)), -.32 - .10 * math.cos(rad(a)), -math.cos(rad(a))]); d = unit(d); ts = np.arange(.05, .5, .003); q = skull(A([0, .03, -.02]) + ts[:, None] * d); k = np.argmax(q > 0); pts.append((*(A([0, .03, -.02]) + (ts[k] + .001) * d), .011, .006))
    L = Loft(pts, (0, 1, 0)); o = L.mesh("strap", 40, 8, (.2, .2)); col(o, "#3a2a24", .7, g=.3); out.append(o)
    return out


def sleeve(pts, c, band, side=None, bands=(), cuff=None):
    L = Loft(pts, side); a = np.arange(24) * 15.0; n = len(pts) - 1; R = []
    for u in np.r_[[-.001] * 4, np.linspace(0, n, 44), n]:  # folds around the elbow and above the cuff
        r = L.frame(max(0, u))[4][0]; w = math.exp(-((u - n * .5) / (n * .22)) ** 2) + .5 * math.exp(-((u - n * .82) / (n * .08)) ** 2); R.append(L.ring(max(0, u), a, off=.050 * r * w * np.sin(2 * math.pi * (u * 1.55 + .22 * np.sin(np.radians(a) * 1 + 1)))))
    for k, t in enumerate((84, 60, 38, 18)): R[k] = L.ring(0, a, 0, math.cos(rad(t)), -.8 * L.frame(0)[4][0] * math.sin(rad(t)))
    R[-1] = L.ring(n, a, -.03); o = grid("sleeve", R, True); col(o, c, .75, g=.55); out = [o]
    for u0, u1 in bands: b = L.band(u0, u1, .010, 28, 4); col(b, band, .45, g=.2); out.append(b)
    return out


def coat(L, c, band, front=-90, bands=(), pockets=(), flap=(0, 5), dark="#7a4a14", seg=48, buttons=3, w=9):
    out = []; o = L.mesh("coat", 34, seg, (.35, .4)); col(o, c, .75, g=.55); out.append(o)
    for u0, u1 in bands: b = L.band(u0, u1, .012, 56, 5); col(b, band, .45, g=.2); out.append(b)
    f = L.patch(flap[0], flap[1], front - w, front + w, .024, round=9, na=30, flat=8, name="flap"); 
    f = sheet(L, flap[0], flap[1], front - w, front + w, .020); col(f, c, .75, g=.35); out.append(f)
    for k in range(buttons):
        u = flap[0] + (flap[1] - flap[0]) * (k + .6) / (buttons + .1)
        q = L.patch(u - .16, u + .16, front - w * .72, front + w * .72, .018, round=6, name="toggle", nu=6); q2 = shift(q, L, u, front, .022); col(q, "#d8dde0", .3, g=.3, metal=0); out.append(q)
    for u0, u1, a0, a1 in pockets:
        q = L.patch(u0, u1, a0, a1, .026, round=5, na=24); col(q, c, .75, g=.5); out.append(q); q = L.patch(u1 - (u1 - u0) * .42, u1 + (u1 - u0) * .06, a0 - 2, a1 + 2, .038, round=6, na=24); col(q, c, .75, g=.25); out.append(q)
    return out


def shift(o, L, u, a, d):
    _, n = L.at(u, a); o.data.transform(Matrix.Translation(Vector(n * d))); return o


def sheet(L, u0, u1, a0, a1, d, nu=22, na=8):
    """a strip with thickness that lies on the surface"""
    aa = np.linspace(a0, a1, na); e = (a1 - a0) * .06; angs = np.r_[a0, a0, a0 + e, aa[1:-1], a1 - e, a1, a1]; h = np.r_[-.01, d * .6, d, np.full(na - 2, d), d, d * .6, -.01]; m = (u1 - u0) * .02
    R = [L.ring(u0, angs, -.01), L.ring(u0, angs, h * .6), L.ring(u0 + m, angs, h)] + [L.ring(u, angs, h) for u in np.linspace(u0 + m, u1 - m, nu)[1:-1]] + [L.ring(u1 - m, angs, h), L.ring(u1, angs, h * .6), L.ring(u1, angs, -.01)]
    return grid("sheet", R, False)


def hose_nozzle(tip, back, body="#d8322b", R=.034, long=False, Rk=None):
    """brass nozzle from `back` to `tip`; the bar to hold has radius R"""
    a, b = A(back, float), A(tip, float); L = np.linalg.norm(b - a); out = []
    def part(prof, c, rough=.3, g=.5):
        o = lathe("nz", prof, seg=28); fix(o, frame(a, b - a, (0, .01, -1) if abs(unit(b - a)[2]) < .9 else (0, -1, 0))); col(o, c, rough, g=g); out.append(o)
    k = Rk or L / .62
    if Rk: k = L / .62; long = False
    part([(0, -.06 * k), (.045, -.06 * k), (.05, -.045 * k), (.05, .02 * k), (.042, .03 * k), (0, .03 * k)], "#c9962e")
    part([(0, .02 * k), (R, .02 * k), (R, (.46 if long else .36) * k), (0, (.46 if long else .36) * k)], "#2a3038", .8); 
    e = .10 if long else 0; f = lambda z: .57 + (z - .57) * .55 if long else z
    for q in (.03, .12, .21, .30) + ((.39,) if long else ()): part([(R - .002, (q) * k), (R + .003, (q + .004) * k), (R + .003, (q + .02) * k), (R - .002, (q + .024) * k)], "#39424e", .8)
    if long: part([(0, .445 * k), (.050, .447 * k), (.058, .46 * k), (.058, .50 * k), (.050, .515 * k), (0, .515 * k)], "#2f9c95", .3)
    else: part([(0, .34 * k), (.052, .345 * k), (.064, .37 * k), (.064, .43 * k), (.052, .46 * k), (0, .46 * k)], body, .3)
    part([(0, .45 * k), (.046, f(.45) * k), (.036, f(.50) * k), (.032, .55 * k), (.040, .58 * k), (.052, .60 * k), (.052, .62 * k), (.036, .62 * k), (.030, .57 * k), (0, .57 * k)], "#e2ae3a", .25)
    return out


def big(pose):
    """the enormous triangle"""
    up, legs = [], []
    T = Loft([(0, .01, .40, .275, .215, 2.4), (0, .01, .52, .30, .235, 2.4), (0, -.01, .66, .325, .25, 2.4), (0, -.035, .88, .43, .295, 2.5), (0, -.045, 1.10, .57, .335, 2.6), (0, -.02, 1.28, .635, .325, 2.5), (0, .02, 1.41, .52, .26, 2.3), (0, .02, 1.49, .27, .19, 2)])
    up += coat(T, GOLD, CREAM, bands=((.45, .85), (3.35, 3.85)), pockets=((1.7, 2.6, -138, -112), (1.7, 2.6, -68, -42)), flap=(.05, 5.6), buttons=3, w=7)
    b = T.band(1.55, 1.95, .02, 56, 4); col(b, "#3a2a24", .6, g=.3); up.append(b)
    q = T.patch(1.42, 2.08, -103, -77, .045, round=6); col(q, "#e2ae3a", .3, g=.5); up.append(q); q = T.patch(1.57, 1.93, -97, -83, .055, round=6); col(q, "#3a2a24", .6, g=.3); up.append(q)
    c = Loft([(0, .02, 1.40, .30, .22), (0, .0, 1.47, .235, .20), (0, -.01, 1.53, .215, .19)]).mesh("collar", 8, 36, (.1, .1)); col(c, "#7c3b2a", .8, g=.5); up.append(c)
    w, sb = "#c9512c", CREAM
    def arm(s, pts, kind, z, palm, size=1.25, **k):
        o = sleeve([(s * p[0], *p[1:]) for p in pts], GOLD, CREAM, bands=((3.25, 3.75),)); up.extend(o); p = pts[-1]
        if kind: up.extend(place(glove(kind, w, sb, **k), frame(A([s * p[0], p[1], p[2]]) + unit(A(z) * A([s, 1, 1])) * .10 * size, A(z) * A([s, 1, 1]), A(palm) * A([s, 1, 1]), size, s > 0)))
    q = Loft([(0, .02, 1.36, .20, .18), (0, -.03, 1.52, .175, .16), (0, -.09, 1.66, .15, .14)]).mesh('neck', 5, 24, (.1, .1)); col(q, '#dd9270', .65, g=.3); up.append(q)
    HM = Matrix.Translation((0, -.15, 1.70)); H = Euler((rad(pose.get("nod", 0)), rad(pose.get("tilt", 0)), rad(pose.get("turn", 0)))).to_matrix().to_4x4(); up += place(big_head(pose.get("face", "proud"), pose.get("singed", True)), HM @ H @ Matrix.Scale(1.16, 4))
    info = {}
    if pose["name"] == "crew":
        # his right fist on the hip, his left thumb up, right in front of us
        arm(-1, [(.50, .02, 1.28, .20, .20), (.68, .03, 1.20, .19, .19), (.86, .04, 1.02, .165, .165), (.79, -.03, .86, .16, .15), (.61, -.10, .80, .135, .13)], "fist", (-1, -.35, -.10), (.0, .4, -1), 1.2)
        arm(1, [(.50, .02, 1.28, .20, .20), (.69, .0, 1.17, .19, .19), (.80, -.10, 1.00, .165, .165), (.76, -.32, .96, .17, .16), (.64, -.50, 1.02, .135, .13)], "thumb", (-.55, -.80, .22), (-1, .5, .15), 1.45)
    if pose["name"] == "play":
        # both hands on the nozzle
        tip, back = A([.02, -.98, 1.12]), A([.10, -.30, .92]); d = unit(tip - back); up += hose_nozzle(tip, back, R=.04); info["tip"] = tip
        for s, k, out_, pal in ((-1, .10, (.5, 0, -.86), 0), (1, .29, (-.5, 0, -.86), 0)):
            p = back + d * k * np.linalg.norm(tip - back) / .62; g, wr, Z = grip(p, d if s < 0 else d, out_, R=.04, size=1.25, left=s > 0, c=w, cuff=sb); up += g
            sh = A([s * .52, .02, 1.28]); el = A([s * .80, -.02 if s < 0 else -.10, .92]); e = wr - Z * .02
            up.extend(sleeve([(*sh, .20, .20), (*(sh * .5 + el * .5 + A([s * .08, 0, .05])), .185, .185), (*el, .165, .165), (*(el * .45 + e * .55 + A([0, 0, -.02])), .16, .15), (*e, .125, .12)], GOLD, CREAM, bands=((3.2, 3.7),)))
        info["back"] = back
        o = Loft([(0, .19, 1.34, .30, .10, 3), (0, .245, 1.05, .25, .10, 3), (0, .24, .80, .20, .08, 3)]).mesh("bottle", 8, 24, (.6, .6))  # rucksack-like air bottle
        for s in (-1, 1):
            q = Loft([(s * .105, .33, .74, .06, .06), (s * .115, .37, .80, .095, .095), (s * .125, .40, 1.18, .10, .10), (s * .115, .39, 1.28, .07, .07), (s * .11, .385, 1.33, .03, .03)]).mesh("bottle", 18, 20, (.4, .5)); col(q, "#2f9c95", .3, g=.7); up.append(q)
        q = Loft([(0, .30, .72, .24, .05, 5), (0, .33, 1.30, .28, .05, 5)]).mesh("plate", 6, 28, (.4, .4)); col(q, "#30363f", .7, g=.4); up.append(q); bpy.data.objects.remove(o)
        for z in (.88, 1.12):
            q = Loft([(-.26, .30, z, .03, .012), (-.20, .47, z, .03, .012), (0, .515, z, .03, .012), (.20, .47, z, .03, .012), (.26, .30, z, .03, .012)], (0, 0, 1)).mesh("belt", 24, 8, (.2, .2)); col(q, "#e2ae3a", .6, g=.2); up.append(q)
    st = pose.get("stance", .17); 
    for s in (-1, 1):
        f = pose.get("feet", {}).get(s, (s * st * 1.35, -.02, 0)); an = pose.get("toes", 24)
        L = Loft([(s * st * .8, .01, .56, .165, .175), (s * st, .0, .40, .155, .165), (f[0] * .92, f[1] * .85, .37, .112, .115), (f[0], f[1], .27, .098, .098)]); o = L.mesh("leg", 12, 24, (.2, .2)); col(o, NAVY, .8, g=.5); legs.append(o)
        legs += place(boot(h=.27), Matrix.Translation(f) @ Euler((0, 0, rad(s * an))).to_matrix().to_4x4() @ Matrix.Scale(1.18, 4))
    if pose.get("lean"):
        M = Matrix.Translation((0, 0, .45)) @ Euler((rad(-pose["lean"]), 0, 0)).to_matrix().to_4x4() @ Matrix.Translation((0, pose.get("shift", 0), -.45)); place(up, M)
        for k in ("tip", "back"):
            if k in info: info[k] = A((M @ Vector(info[k]))[:])
    return up + legs, info
