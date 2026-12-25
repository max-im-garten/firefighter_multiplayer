"""The burning garden shed: single boards with gaps, nails and grain; black and cracked where the fire is"""
from rk import *
from rk import _obj
PARTS = []; R = random.Random(4)


def add(o, m, c="#ffffff", var=0.0): mat(o, m, c, var); PARTS.append(rest(bake(o))); return PARTS[-1]


def fire(P):
    """how burnt is it at this place? 0..1+"""
    x, y, z = P[:, 0], -P[:, 1], P[:, 2]; a = np.exp(-np.maximum(0, y + 11.35) * .95) * np.clip((x + 2.6) / 1.6, .0, 1.15); b = np.exp(-np.maximum(0, 2.9 - x) * 1.15) * np.clip((-6.45 - y) / 1.3 + .35, 0, 1.2)
    c = np.clip((x + .35) / 1.0, 0, 1.2) * np.clip((z - 2.5) / .5, 0, 1); return np.maximum(np.maximum(a, b), c) + (noise3(P, 1.7, 7) - .5) * .62 + (noise3(P, 6, 8) - .5) * .25


def board(a, b, w, t, up, tone="#a69e90", name="board", n=None, off=None, end=.0, burn=True):
    """a board from a to b. up = direction of its width; u runs along the grain. Boards that burn get a second, black material"""
    a, b, up = V(a), V(b), V(up); d = b - a; L = d.length; d.normalize(); s = (up - d * up.dot(d)).normalized(); k = d.cross(s); n = n or max(2, int(L / .42)); v, uvs, f = [], [], []; u0, v0 = R.random() * 7, R.random(); cr = [(R.uniform(-.0012, .0012) * w * 10, R.uniform(-.006, .006)) for _ in range(3)]
    bow = R.uniform(-1, 1) * .006 * L; tw = R.uniform(-.04, .04); e = .0025
    pr = [(-w / 2, -t / 2 + e), (-w / 2 + e, -t / 2), (w / 2 - e, -t / 2), (w / 2, -t / 2 + e), (w / 2, t / 2 - e), (w / 2 - e, t / 2), (-w / 2 + e, t / 2), (-w / 2, t / 2 - e)]; m = len(pr); per = [0]
    for i in range(m): q = pr[(i + 1) % m]; per.append(per[-1] + math.hypot(q[0] - pr[i][0], q[1] - pr[i][1]))
    for i in range(n + 1):
        x = L * i / n; c = a + d * x + k * (bow * math.sin(math.pi * i / n)); an = tw * (i / n - .5)
        for j in range(m + 1): p, q = pr[j % m]; v.append(c + s * (p * math.cos(an) - q * math.sin(an)) + k * (p * math.sin(an) + q * math.cos(an))); uvs.append((u0 + x, v0 + per[j] / .25))
    for i in range(n): f += [(i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1) for j in range(m)]
    f += [tuple(range(m)), tuple(n * (m + 1) + j for j in range(m - 1, -1, -1))]; o = poly(name, v, f); fix_normals(o); P = np.array([q[:] for q in v]); B = fire(P) if burn is True else np.zeros(len(P)); base = np.array(hexcol(tone)) * R.uniform(.72, 1.2) * np.array([R.uniform(.95, 1.08), 1, R.uniform(.88, 1.03)])
    ch = np.clip((B - .28) / .30, 0, 1)[:, None]; sc = np.clip((B - .10) / .3, 0, 1)[:, None]; low = np.clip(1 - P[:, 2] / .35, 0, 1)[:, None] * .45
    col = base * (1 - .55 * sc) * (1 - low) + np.array([.02, .035, .01]) * low; mat(o, "wood"); paint(o, col); uv(o, np.array(uvs)); a_ = o.data.uv_layers.new(name="UV2"); idx = np.array([l.vertex_index for l in o.data.loops]); q = np.stack([ch[idx, 0], 1 - B[idx]], -1).astype(np.float32); a_.data.foreach_set("uv", q.ravel()); PARTS.append(rest(o)); return o


def nails(p, n, r=.005): o = tube("nail", V(p) - V(n) * .002, V(p) + V(n) * .003, r, r * .8, 5); add(o, "rusty", "#5d5048")


def post(a, b, w=.09, tone="#8f8472"): d = V(b) - V(a); up = V((1, 0, 0)) if abs(d.normalized().x) < .8 else V((0, 0, 1)); return board(a, b, w, w, up, tone, "post")


def frame_():
    zr = lambda x: 4.40 - abs(x) * .533  # height of the roof
    for x in (-2.93, 2.93):
        for y in (6.56, 8.2, 9.85, 11.44): post((x, y, 0), (x, y, 2.80))
        post((x, 6.45, 2.80), (x, 11.6, 2.80), .10); post((x, 6.5, .06), (x, 11.5, .06), .10); post((x, 6.5, 1.45), (x, 11.5, 1.45), .07)
    for x in (-1.5, 0, 1.5): post((x, 11.44, 0), (x, 11.44, zr(x) - .12))
    post((-2.93, 11.44, 1.45), (2.93, 11.44, 1.45), .07)
    post((-3.0, 6.55, 2.80), (3.0, 6.55, 2.80), .12); post((0, 6.55, 2.85), (0, 6.55, 4.2), .09); post((0, 6.35, 4.24), (0, 11.65, 4.24), .11)
    for s in (-1, 1): post((s * .95, 6.55, 2.86), (0, 6.55, 3.75), .07)
    for y in (6.55, 7.5, 8.5, 9.5, 10.5, 11.44):
        for s in (-1, 1): post((0, y, zr(0) - .10), (s * 3.28, y, zr(3.28) - .10), .085)
        if y > 7: post((-2.9, y, 2.82), (2.9, y, 2.82), .07) if y in (8.5, 10.5) else None
    # walls: boards standing side by side, with gaps
    def wall(pt, n, L, hz):
        x = 0
        while x < L - .05:
            w = R.uniform(.115, .165); g = R.uniform(.004, .013); xc = x + w / 2; p = V(pt(xc)); h = hz(p); miss = float(fire(np.array([p[:]]) + [[0, 0, 1.6]])[0]); z0 = R.uniform(.02, .07); z1 = h - R.uniform(0, .03)
            side = V((-n.y, n.x, 0)); jag = 0
            if miss > .75 and R.random() < .42: z1 = R.uniform(.5, 1.9)  # burnt off
            if miss > .95 and R.random() < .25: x += w + g; continue
            off = n * R.uniform(-.004, .006); t = R.uniform(-.006, .006); board(p + off + V((0, 0, z0)), p + off + side * t + V((0, 0, z1)), w, .021, side)
            for z in (.10, 1.45):
                if z < z1 - .05:
                    for q in (R.choice((-1, 1)),): nails(p + off + side * q * w * .28 + n * .0115 + V((0, 0, z)), n)
            x += w + g
    wall(lambda x: (-3.0, 6.5 + x, 0), V((-1, 0, 0)), 5.0, lambda p: 2.80); wall(lambda x: (3.0, 6.5 + x, 0), V((1, 0, 0)), 5.0, lambda p: 2.80); wall(lambda x: (-2.98 + x, 11.5, 0), V((0, 1, 0)), 5.96, lambda p: zr(p.x) - .10)
    for i in range(9):  # gable in front
        z = 2.93 + i * .145; half = (4.30 - z - .10) / .533
        if half > .1: board((-half, 6.485, z), (half, 6.485, z), .135, .02, (0, 0, 1))
    for s in (-1, 1): board((0, 6.40, 4.43), (s * 3.42, 6.40, 4.43 - 3.42 * .533), .16, .024, (0, 0, 1), "#e2ddcf"); 
    for y in range(6):  # roof battens
        for s in (-1, 1): x = .18 + y * .60; board((s * x, 6.30, zr(x) - .035), (s * x, 11.7, zr(x) - .035), .06, .035, (1, 0, -s * .533))
    # floor
    x = -2.9
    while x < 2.9: w = R.uniform(.13, .18); board((x + w / 2, 6.45, .035), (x + w / 2, 11.45, .035), w - .006, .03, (1, 0, 0), "#8a8072"); x += w


def roof():
    """corrugated iron: whole and rusty on the left, torn and bent on the right where the fire comes through"""
    def sheet(s, x0, x1, y0, y1, lift=0, bend=0, tone="#9a9c98", hole=None):
        nx, ny = 9, int((y1 - y0) / .0255); 
        def f(u, v):
            x = x0 + (x1 - x0) * u; y = y0 + (y1 - y0) * v; w = .0125 * np.sin(y / .076 * 2 * np.pi); curl = bend * (np.clip(u - .35, 0, 1) ** 2 + .4 * np.clip(.3 - v, 0, 1)); z = 4.40 - x * .533 + .012 + lift + w + curl + .008 * np.sin(u * 7 + v * 3); return np.stack([s * x, y, z], -1)
        kp = None if hole is None else (lambda u, v: noise3(np.stack([u * 1.0, v * 1.0, u * 0 + hole], -1), 4.2, int(hole)) < .56)
        o = param("sheet", f, nx, ny, keep=kp); o.data.materials.clear(); mat(o, "iron"); P = coords(o); B = np.clip(fire(P) * 1.0 - .15, 0, 1)[:, None] * (s > 0); r = np.clip(noise3(P, 1.3, 5) * 1.7 - .55 + .25 * np.abs(np.sin(P[:, 1] / .076 * np.pi)) * noise3(P, 5, 2), 0, 1)[:, None]
        c = np.array(hexcol(tone)) * (1 - r) + np.array(hexcol("#7a3f1f")) * r; paint(o, c * (1 - .80 * B)); PARTS.append(rest(o))
    for i in range(6):
        y0 = 6.28 + i * .905; sheet(-1, 0.0, 1.86, y0, y0 + .965, .012 * (i % 2)); sheet(-1, 1.72, 3.46, y0, y0 + .965, -.012 + .012 * (i % 2), .05 if i == 4 else 0)
    sheet(1, 0.0, 1.80, 6.28, 7.24); sheet(1, 1.74, 3.46, 6.28, 7.24, -.01, .55); sheet(1, 0.0, 1.8, 7.2, 8.15, 0, .30, hole=3); sheet(1, 1.9, 3.4, 8.4, 9.3, -.06, -.35, hole=5); sheet(1, 0.0, 1.5, 10.6, 11.6, .0, .5, hole=9); sheet(1, 1.8, 3.4, 10.7, 11.65, -.02, .2, hole=11)
    add(param("ridge", lambda u, v: np.stack([(v - .5) * .44, 6.24 + u * 5.5, 4.455 - np.abs(v - .5) * .20 - .02 * (np.abs(v - .5) < .1)], -1), 20, 7, thick=.003), "iron", "#83786c")


def junk():
    B = lambda *a, **k: board(*a, burn=k.pop("burn", True), **k)
    # shelf on the left wall
    for z in (.5, 1.05, 1.6): B((-2.72, 7.6, z), (-2.72, 10.4, z), .34, .024, (1, 0, 0), "#a88a5e")
    for y in (7.65, 10.35):
        for x in (-2.87, -2.57): post((x, y, 0), (x, y, 1.75), .045, "#a88a5e")
    tin = lambda x, y, z, r, h, c, lid="#a9abad": (add(lathe("can", [(0, 0), (r, 0), (r, h), (r * 1.03, h + .004), (r * .9, h + .004), (r * .88, h - .006), (0, h - .006)], (x, y, z), 20), "paintplain", c), add(lathe("lid", [(r * 1.003, h * .72), (r * 1.003, h * .95)], (x, y, z), 20), "steel", lid))
    for y, z, r, h, c in ((7.85, .512, .085, .19, "#35618f"), (8.08, .512, .085, .19, "#c8c4b8"), (7.95, .705, .085, .19, "#a33a2a"), (8.5, .512, .11, .26, "#4c7a3d"), (7.8, 1.062, .06, .13, "#c9a227"), (7.97, 1.062, .06, .13, "#7c2d25"), (8.7, 1.062, .075, .16, "#d8d5ca"), (9.2, 1.062, .085, .19, "#35618f"), (7.9, 1.612, .1, .24, "#cfcabc"), (9.0, .512, .11, .26, "#b9862b")): tin(-2.70 + R.uniform(-.04, .04), y, z, r, h, c)
    for y in (8.25, 8.42): add(lathe("jar", [(0, 0), (.04, 0), (.042, .1), (.03, .12), (.03, .135), (0, .135)], (-2.7, y, 1.062), 14), "glaze", "#8b5a2b")
    # crates
    def crate(x, y, z, s, a, w=.52, h=.34, t="#a98a5a"):
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(a, 4, "Z"); n0 = len(PARTS)
        for i in range(3):
            zz = .055 + i * .105
            for q in (-1, 1): B((-w / 2, q * s / 2, zz), (w / 2, q * s / 2, zz), .088, .012, (0, 0, 1), t, n=4, burn=False); B((q * w / 2, -s / 2, zz), (q * w / 2, s / 2, zz), .088, .012, (0, 0, 1), t, n=4, burn=False)
        for q in (-1, 1):
            for r in (-1, 1): post((q * (w / 2 - .025), r * (s / 2 - .025), 0), (q * (w / 2 - .025), r * (s / 2 - .025), h), .032, t)
        for i in range(4): B((-w / 2, -s / 2 + .05 + i * s / 4.2, .01), (w / 2, -s / 2 + .05 + i * s / 4.2, .01), .09, .01, (0, 1, 0), t, n=3, burn=False)
        for o in PARTS[n0:]: o.data.transform(M)
    crate(-1.85, 10.6, .05, .38, .2); crate(-1.80, 10.55, .40, .38, -.15); crate(-1.2, 10.9, .05, .38, .05); crate(1.9, 7.4, .05, .38, .5)
    grill(); gnome((-1.75, 6.95, .05), 1.0); bike(); 
    # tools on the left wall and at the back
    for i, (y, c) in enumerate(((7.0, "#9a7a4c"), (7.18, "#8e6e42"), (7.36, "#a08352"))):
        a, b = V((-2.55 - i * .02, y, .06)), V((-2.88, y + .05, 1.62)); add(tube("stick", a, b, .014, .013, 10), "varnish", c)
        if i == 0: add(param("spade", lambda u, v: np.stack([(-2.86) + .02 * np.cos((u - .5) * 3), 7.05 + (u - .5) * .20 * (1 - .25 * v ** 3), 1.62 + v * .27], -1), 9, 7, thick=.004), "rusty", "#77716a")
        elif i == 1:
            for k in range(4): add(pipe("tine", [(-2.88, 7.23, 1.60), (-2.88, 7.15 + k * .055, 1.64), (-2.87, 7.15 + k * .055, 1.90)], .005, 6), "rusty", "#77716a")
        else: add(tube("rake", (-2.88, 7.22, 1.64), (-2.88, 7.62, 1.64), .010, None, 8), "rusty", "#77716a"); [add(tube("rk", (-2.88, 7.23 + k * .035, 1.64), (-2.82, 7.23 + k * .035, 1.66), .004, None, 5), "rusty", "#77716a") for k in range(12)]
    # sign over the front: NO SMOKING, hangs crooked
    B((-.62, 6.455, 3.02), (.62, 6.455, 3.02), .30, .016, (0, 0, 1), "#efece2", burn=False); xf(PARTS[-1], Matrix.Translation((0, 6.45, 3.02)) @ Matrix.Rotation(-.09, 4, "Y") @ Matrix.Translation((0, -6.45, -3.02)))
    t = text("sign", "NO SMOKING", .165, .004, (0, 6.440, 3.02), (math.pi / 2, .09, 0), bold=.004); add(t, "paintplain", "#a01616")


def grill():
    """the cause of it all: a kettle barbecue, lid on the floor"""
    x, y = .55, 7.45; prof = lambda s: [(0, -.20 * s), (.10, -.19 * s), (.19, -.145 * s), (.255, -.07 * s), (.28, 0), (.274, 0), (.25, -.068 * s), (.18, -.138 * s), (0, -.19 * s)]
    add(lathe("kettle", prof(1), (x, y, .78), 32), "enamel", "#17181b"); add(lathe("rim", [(.284, -.006), (.288, 0), (.284, .006), (.276, .004)], (x, y, .78), 32), "chrome", "#d5d7d9")
    LM = Matrix.Translation((x + .72, y - .50, .075)) @ Matrix.Rotation(.16, 4, "Y"); o = lathe("lid", prof(-1), (0, 0, 0), 32); o.matrix_basis = LM; add(o, "enamel", "#a51d17"); add(xf(pipe("lidh", [(-.07, 0, .185), (-.065, 0, .235), (0, 0, .25), (.065, 0, .235), (.07, 0, .185)], .011, 10), LM), "blackpl", "#141517")
    for i in range(3): a = i / 3 * 6.283 + .5; add(tube("leg", (x + .17 * math.cos(a), y + .17 * math.sin(a), .64), (x + .30 * math.cos(a), y + .30 * math.sin(a), .05), .010, None, 10), "steel", "#a4a7a9")
    for i in range(13): c = -.24 + i * .04; h = math.sqrt(.265 ** 2 - c * c); add(tube("bar", (x + c, y - h, .785), (x + c, y + h, .785), .003, None, 5), "steel", "#8d8f91")
    for i in range(4): a = i * 1.5 + .3; add(pipe("bur", [(x + .10 * math.cos(a) - .055, y + .10 * math.sin(a), .806), (x + .10 * math.cos(a), y + .10 * math.sin(a) + .012, .806), (x + .10 * math.cos(a) + .055, y + .10 * math.sin(a), .806)], .016, 8), "sausage", "#2a140c")


def gnome(p, s):
    M = Matrix.Translation(p) @ Matrix.Rotation(.45, 4, "Z") @ Matrix.Scale(s, 4)
    def g(name, f, lo, hi, m, c, st=.010, t=700): o = sdf(name, f, lo, hi, st, target=t); mat(o, m, c); xf(o, M); PARTS.append(rest(o))
    g("coat", lambda P: join_soft(join_soft(s_egg(P, (0, 0, .20), (.115, .105, .15)), s_limb(P, (-.10, 0, .27), (-.13, -.06, .17), .035, .030), .02), s_limb(P, (.10, 0, .27), (.09, -.10, .22), .035, .030), .02), (-.2, -.2, 0), (.2, .2, .4), "clayware", "#2f5c93"); g("legs", lambda P: np.minimum(join_soft(s_limb(P, (-.05, 0, .10), (-.055, -.01, .04), .045), s_egg(P, (-.06, -.05, .028), (.040, .070, .030)), .02), join_soft(s_limb(P, (.05, 0, .10), (.055, -.01, .04), .045), s_egg(P, (.06, -.05, .028), (.040, .070, .030)), .02)), (-.15, -.2, -.01), (.15, .1, .15), "clayware", "#5a3a22")
    g("face", lambda P: join_soft(s_ball(P, (0, -.01, .39), .070), s_ball(P, (0, -.082, .385), .018), .006), (-.1, -.12, .3), (.1, .1, .48), "clayware", "#d9a07c", .008); g("beard", lambda P: join_soft(s_egg(P, (0, -.055, .31), (.070, .040, .095)), s_egg(P, (0, -.078, .362), (.050, .018, .016)), .01) - .004 * np.sin(P[:, 0] * 260 + P[:, 2] * 40), (-.1, -.12, .18), (.1, .02, .42), "clayware", "#e9e6dc", .007)
    g("hat", lambda P: join_soft(join_soft(s_limb(P, (0, 0, .43), (0, .015, .56), .080, .045), s_limb(P, (0, .015, .56), (.02, .05, .67), .045, .012), .02), s_limb(P * [1, 1, 1], (0, 0, .430), (0, 0, .432), .086), .01), (-.12, -.12, .34), (.12, .12, .7), "clayware", "#b1241c")
    for q in (-1, 1): o = ball("eye", (q * .027, -.074, .405), .009, seg=10); mat(o, "clayware", "#0d0d0e"); xf(o, M); PARTS.append(rest(o))


def bike():
    """an old bicycle, leans on the shelf"""
    M = Matrix.Translation((-2.18, 8.9, .05)) @ Matrix.Rotation(-.16, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "Z"); n0 = len(PARTS); r = .33; a = lambda o, m, c: add(o, m, c)
    for x in (-.52, .52):
        a(pipe("ty", [(x + r * math.cos(i / 28 * 6.283), 0, r + r * math.sin(i / 28 * 6.283)) for i in range(28)], .018, 8, True, 1), "tyre", "#1a1a1a"); a(pipe("ri", [(x + .30 * math.cos(i / 28 * 6.283), 0, r + .30 * math.sin(i / 28 * 6.283)) for i in range(28)], .010, 6, True, 1), "chrome", "#bfc2c4")
        for i in range(18): an = i / 18 * 6.283; a(tube("sp", (x, .02 * (-1) ** i, r), (x + .30 * math.cos(an), 0, r + .30 * math.sin(an)), .0013, None, 3), "steel", "#a5a8aa")
        a(tube("hub", (x, -.05, r), (x, .05, r), .018, None, 10), "steel", "#a5a8aa"); a(param("guard", lambda u, v: np.stack([x + np.cos(.2 + u * 2.6) * .365, (v - .5) * .05, r + np.sin(.2 + u * 2.6) * .365], -1), 18, 3, thick=.002), "paintplain", "#1e4d3a")
    bb, st, hd, hb = (-.10, 0, .30), (-.24, 0, .80), (.34, 0, .82), (.38, 0, .66)
    for p, q, w in ((bb, st, .015), (bb, hb, .016), (st, hd, .014), (bb, (-.52, 0, r), .010), (st, (-.52, 0, r), .008), (hd, hb, .018), (hb, (.52, 0, r), .012), (st, (-.265, 0, .92), .012), (hd, (.325, 0, .98), .012)): a(tube("fr", p, q, w, None, 10), "paintplain", "#1e4d3a")
    a(pipe("bar", [(.22, -.29, .98), (.32, -.22, 1.02), (.35, 0, .99), (.32, .22, 1.02), (.22, .29, .98)], .011, 8), "chrome", "#c6c9cb"); a(sdf("saddle", lambda P: join_soft(s_egg(P, (-.31, 0, .95), (.10, .085, .03)), s_limb(P, (-.24, 0, .95), (-.13, 0, .955), .025, .018), .03), (-.45, -.12, .88), (-.08, .12, 1.0), .01, target=700), "leather", "#3b2416")
    a(lathe("chainring", [(.0, .0), (.085, 0), (.085, .006), (0, .006)], (-.10, -.05, .30), 24, (math.pi / 2, 0, 0)), "steel", "#8f9294"); a(tube("crank", (-.10, -.07, .30), (-.02, -.07, .16), .008, None, 8), "steel", "#a5a8aa"); a(cube("pedal", (-.02, -.12, .16), (.08, .09, .02), bevel=.003), "blackpl", "#161718")
    for o in PARTS[n0:]: o.data.transform(M)


if __name__ == "__main__":
    new(); frame_(); roof(); junk(); wake(PARTS); print("parts", len(PARTS), flush=True); bake_ao(PARTS, .8, 32, .85); g = {}
    for o in PARTS: g.setdefault(o.data.materials[0].name, []).append(o)
    print({k: sum(len(p.vertices) - 2 for o in v for p in o.data.polygons) for k, v in g.items()})
    for k, v in g.items(): join(v, k)
    save(out("shed"))
