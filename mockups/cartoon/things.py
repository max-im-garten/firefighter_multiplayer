from people import *
from shape import *
BURNT = srgb("#2b2321")


def plank(keys, w, th, c, side, rough=.8, g=.4, n=4, p=5):
    """a bent board; keys = middle points, w = width, th = thickness"""
    o = Loft([(*k[:3], w / 2 * (k[3] if len(k) > 3 else 1), th / 2) for k in keys], side, p).mesh("plank", n, 10, (.25, .25)); col(o, c, rough, g=g); return o


def char_at(P):
    """0 fresh .. 1 burnt, seen from the middle of the shed"""
    x, y, z = P.T; k = np.clip((x + .75 + .35 * (y - 1)) / 2.0, 0, 1); k = np.maximum(k, np.clip((x - 1.6) / .8, 0, 1) * np.clip((y + 2.6) / 1.2 + .4, 0, 1)); n = noise3(P, 2.2, 3) - .5
    return np.clip(k * 1.25 + n * .55 * (k > .02) - .05, 0, 1)
def burn(o): return tint(o, lambda P, c: mixc(c, BURNT * (1 + 1.2 * noise3(P, 9, 1)[:, None]), char_at(P)))


def shed():
    rng = np.random.RandomState(2); out = []; fresh = ["#3f98a0", "#4aa6a8", "#3a8c98", "#54b0ac"]; trim = "#f2e3c2"
    lean = lambda z: .30 * (z / 2.9) ** 2 - .05  # walls lean out: top-heavy
    ridge = lambda y: 4.30 + .040 * y * y - .02 * y; roof = lambda x, y: ridge(y) - .56 * abs(x) + .10 * max(0, abs(x) - 2.3) ** 2 + .03 * math.sin(x * 2)
    def add(o, b=True): out.append(burn(o) if b else o)
    for s in (-1, 1):  # side walls
        for k in range(9):
            y = -2.25 + k * .56; h = 2.95 + rng.uniform(-.05, .05); 
            if s > 0 and k in (3, 6): h *= rng.uniform(.55, .8)
            t = rng.uniform(-.03, .03); add(plank([(s * (2.78 + lean(z)), y + t * z, z) for z in (.02, h * .35, h * .7, h)], .53, .11, fresh[rng.randint(4)], (0, 1, 0)))
        for z in (.55, 2.2): add(plank([(s * (2.70 + lean(z) - .05), y, z + .05 * math.sin(y * 2 + s)) for y in (-2.4, -.8, .8, 2.4)], .20, .10, "#8a5a3a", (0, 0, 1)))
        # corner posts of the front: fat, swinging outwards, cream
        add(Loft([(s * 2.72, -2.52, 0, .20, .17), (s * 2.70, -2.52, .5, .165, .15), (s * 2.82, -2.54, 1.8, .16, .15), (s * 3.05, -2.56, 2.95, .20, .16)], (1, 0, 0), 4).mesh("post", 14, 20, (.25, .25)), False); col(out[-1], trim, .7, g=.5); burn(out[-1])
        b = Loft([(s * 1.55, -2.56, 2.98, .10, .10), (s * 2.2, -2.56, 2.72, .11, .10), (s * 2.80, -2.56, 2.15, .10, .10)], (0, 1, 0), 4).mesh("brace", 12, 14, (.3, .3)); col(b, trim, .7, g=.4); add(b)
    for k in range(11):  # back wall
        x = -2.70 + k * .54; top = min(3.0 + (3.0 - abs(x)) * .5, 4.2) - .1; 
        if k in (6, 8, 9): top *= rng.uniform(.5, .75)
        add(plank([(x * (1 + .10 * (z / 3) ** 2) + .02 * math.sin(z * 2 + k), 2.35 + .10 * (z / 3) ** 2, z) for z in (.02, top * .4, top * .75, top)], .52, .10, fresh[rng.randint(4)], (1, 0, 0)))
    b = Loft([(-3.12, -2.56, 2.98, .17, .15), (-1.5, -2.58, 3.10, .17, .15), (0, -2.60, 3.04, .16, .15), (1.5, -2.58, 3.12, .17, .15), (3.12, -2.56, 2.98, .17, .15)], (0, 0, 1), 4).mesh("lintel", 24, 18, (.3, .3)); col(b, trim, .7, g=.5); add(b)
    # gable over the opening, with a heart
    for k in range(-5, 6):
        x = k * .48; top = roof(x, -2.6) - .16
        if top < 3.35: continue
        z0 = 3.16
        if k > 1: top -= rng.uniform(.0, .35)
        add(plank([(x, -2.52, z0), (x + .01, -2.54, (z0 + top) / 2), (x, -2.55, top)], .46, .09, fresh[(k + 5) % 4], (1, 0, 0)))
    t = np.linspace(0, 2 * math.pi, 28, endpoint=False); ht = [(.0155 * 16 * math.sin(a) ** 3 * .95, .0155 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))) for a in t]
    for f, cc, y in ((1.0, trim, -2.60), (.74, "#22343c", -2.63)): h = extrude("heart", [(x * f - .0, z * f) for x, z in ht], .06, (0, y, 3.62), bevel=.015); col(h, cc, .7, g=.3); add(h, False)
    # barge boards along the gable, curling up at the ends
    for yy in (-2.86, 2.75):
        for s in (-1, 1): add(Loft([(s * x, yy, roof(x, yy) + .06 + (.0 if x < 3.4 else .05), .15 if x < 3.4 else .10, .07) for x in (0, .9, 1.8, 2.7, 3.4, 3.78)], (0, 0, 1), 4).mesh("barge", 22, 14, (.4, .8)), False); col(out[-1], trim, .7, g=.4); burn(out[-1])
    # roof: thick round tiles on the left; on the right only burnt rafters and a few tiles
    tile = ["#5b4a7c", "#66548a", "#514372", "#6f5a92"]
    for r in range(9):
        xa = .30 + r * .415
        for k in range(11):
            y = -2.62 + (k + (.5 if r % 2 else 0)) * .53
            if y > 2.75: continue
            for s in (-1, 1):
                if s > 0 and not (r < 3 and (k + r) % 3 != 0 or k == 0 or (r > 5 and k in (1, 2))): continue
                x0, x1 = xa - .30, xa + .27; z0, z1 = roof(x0, y) + .05, roof(x1, y) + .15; j = rng.uniform(-.02, .02)
                q = Loft([(s * x0, y, z0, .245, .035), (s * (x0 * .4 + x1 * .6), y, z0 * .4 + z1 * .6 + .03 + j, .255, .045), (s * (x1 - .06), y, z1 + .005 + j, .22, .045), (s * x1, y, z1 - .02 + j, .13, .035)], (0, 1, 0), 3.4).mesh("tile", 4, 10, (.2, .3)); col(q, tile[rng.randint(4)], .6, g=.35, axis=0, lohi=(s * x1, s * x0)); add(q)
    q = Loft([(0, y, ridge(y) + .10, .19, .13) for y in np.linspace(-2.9, 2.8, 7)], (1, 0, 0)).mesh("ridge", 22, 16, (.6, .6)); col(q, "#7d68a0", .6, g=.6); add(q)
    R_ = [[(-x, y, roof(x, y) + .02) for y in np.linspace(-2.8, 2.7, 6)] for x in np.linspace(0, 3.45, 9)]; q = grid("under", [A(r) for r in R_], False); mod(q, "SOLIDIFY", thickness=.03); col(q, "#5a4030", .9, g=0); add(q)
    for y in np.linspace(-2.1, 2.4, 6): add(plank([(x, y, roof(x, y) - .03) for x in (0, 1.2, 2.4, 3.35 + rng.uniform(-.4, .1))], .13, .16, "#6a4630", (0, 1, 0), n=8))
    for x in (.7, 1.5, 2.3, 3.0): add(plank([(x, y, roof(x, y) + .04) for y in (-2.7, -1, .8, 2.4)], .10, .06, "#6a4630", (1, 0, 0), n=8))
    # doors: the left one hangs open, the right one lies on its corner
    def door(M, burnt):
        d = []
        for k in range(5): d.append(plank([(.16 + k * .30, 0, .05 + .02 * (k % 2)), (.16 + k * .30, .02, 1.3), (.16 + k * .30 + .02, 0, 2.52 + .10 * math.sin(k * .9))], .285, .08, fresh[k % 4], (1, 0, 0)))
        for a, b in (((.05, .35), (1.48, .42)), ((.05, 2.15), (1.48, 2.05)), ((.12, .42), (1.40, 2.05))): d.append(plank([(a[0], -.06, a[1]), ((a[0] + b[0]) / 2, -.065, (a[1] + b[1]) / 2 + .03), (b[0], -.06, b[1])], .20, .07, trim, (0, 0, 1)))
        for o in place(d, M):
            if burnt: tint(o, lambda P, c: mixc(c, BURNT, np.clip((P[:, 2] - .7) / 1.2 + noise3(P, 3, 5) * .8 - .3, 0, 1)))
            out.append(o)
    door(Matrix.Translation((-3.02, -2.66, .04)) @ Euler((0, rad(-2), rad(-118))).to_matrix().to_4x4(), False)
    door(Matrix.Translation((3.12, -2.72, .0)) @ Euler((rad(-14), rad(13), rad(-38))).to_matrix().to_4x4(), True)
    # ---- inside
    for z in (1.0, 1.75): add(plank([(-2.35, y, z + .03 * math.sin(y * 3)) for y in (-1.6, -.4, .8, 1.9)], .48, .07, "#b07a48", (1, 0, 0), n=8), False)
    cs = ["#f0b93a", "#e8693c", "#58b7b0", "#f7ead0", "#c94f7c"]
    for z, n in ((1.04, 5), (1.79, 5)):
        for k in range(n):
            y = -1.35 + k * .66 + rng.uniform(-.08, .08); h = rng.uniform(.24, .40); r = rng.uniform(.10, .16); q = Loft([(-2.35, y, z, r, r), (-2.35, y, z + h * .5, r * 1.12, r * 1.12), (-2.33, y, z + h, r * .95, r * .95)]).mesh("pot", 6, 18, (.1, .1)); col(q, cs[(k + int(z * 3)) % 5], .4); add(q, False)
            q = Loft([(-2.33, y, z + h - .01, r * 1.06, r * 1.06), (-2.33, y, z + h + .05, r * 1.02, r * 1.02)]).mesh("lid", 2, 18, (.2, .2)); col(q, "#cfdadd", .3); add(q, False)
    out.extend(place(gnome(), Matrix.Translation((-1.55, -1.55, .60)) @ Euler((0, 0, rad(18))).to_matrix().to_4x4() @ Matrix.Scale(1.25, 4)))
    q = Loft([(-1.55, -1.5, 0, .36, .34, 6), (-1.55, -1.5, .3, .38, .36, 6), (-1.55, -1.5, .60, .40, .38, 6)]).mesh("crate", 5, 28, (.1, .1)); col(q, "#b07a48", .8); add(q, False)
    L = Loft([(-1.55, -1.5, 0, .36, .34, 6), (-1.55, -1.5, .3, .38, .36, 6), (-1.55, -1.5, .60, .40, .38, 6)])
    for u0, u1 in ((.05, .5), (1.5, 1.95)): b = L.band(u0, u1, .03, 40, 3); col(b, "#d79a5c", .8); add(b, False)
    q = Loft([(.1, .9, 0, .30, .30), (.1, .9, .45, .40, .40), (.1, .9, .95, .31, .31)]); b = q.mesh("barrel", 12, 26, (.1, .1)); col(b, "#a2683c", .7, g=.6); add(b)
    for u in (.35, 1.4): b = q.band(u, u + .22, .018, 28, 3); col(b, "#5a6670", .4); add(b)
    out.extend(burn(o) for o in place(bicycle(), Matrix.Translation((-.75, 1.75, 0)) @ Euler((rad(-10), 0, rad(6))).to_matrix().to_4x4()))
    return out


def gnome():
    out = []; q = Loft([(0, 0, 0, .13, .12), (0, 0, .10, .18, .165), (0, 0, .22, .16, .15), (0, .01, .33, .09, .09)]).mesh("gn", 14, 24, (.3, .3)); col(q, "#3f7fc4", .5); out.append(q)
    q = ball("gh", (0, -.02, .42), .115, (1, .95, .95), 22); col(q, SKIN, .6, g=.4); out.append(q)
    q = Loft([(0, -.09, .40, .11, .05), (0, -.12, .30, .10, .055), (0, -.13, .18, .05, .035), (.02, -.15, .11, .008, .008)]).mesh("gb", 12, 16, (.6, .8)); col(q, "#e8edf0", .8, "#ffffff"); out.append(q)
    q = Loft([(0, -.01, .46, .135, .13), (0, .0, .56, .10, .10), (.02, .03, .70, .058, .058), (.09, .06, .82, .028, .028), (.17, .05, .80, .010, .010)]).mesh("ghat", 20, 22, (.2, .9)); col(q, "#e2552d", .6, g=.6); out.append(q)
    q = ball("gn", (0, -.145, .405), .035, seg=14); col(q, "#ee7f62", .5); out.append(q)
    for s in (-1, 1): out += eye((s * .045, -.105, .455), .034, look=(.7, -1, 0), up=None, low=None, size=24, pupil=20, iris="#3d6f9c")
    q = ball("gm", (0, -.150, .345), .025, (1, .6, 1.4), 14); col(q, "#5a1420", .7, g=0); out.append(q)
    for s in (-1, 1): out.append(swoop("ga", [(s * .14, 0, .28, .045), (s * .22, -.05, .30, .04), (s * .13, -.12, .42, .038)], (0, 0, 1), 10, 12)); col(out[-1], "#3f7fc4", .5); q = ball("ghnd", (s * .125, -.115, .425), .044, seg=14); col(q, SKIN, .6); out.append(q)
    return out


def bicycle():
    out = []
    def tor(x, R, r, c): bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=30, minor_segments=8, location=(x, 0, R + r), rotation=(rad(90), 0, 0)); o = bpy.context.object; o.name = "tor"; smooth(o); col(o, c, .6); out.append(o)
    tor(-.62, .42, .045, "#2c323c"); tor(-.62, .37, .02, "#cfdadd"); tor(.62, .28, .045, "#2c323c"); tor(.62, .23, .02, "#cfdadd")
    for pts, c, r in (([(-.62, 0, .46), (-.35, 0, 1.05), (-.30, 0, 1.18)], "#f0b93a", .03), ([(-.42, 0, .9), (-.1, 0, .55), (.3, 0, .8), (.62, 0, .33)], "#f0b93a", .035), ([(.05, 0, .60), (.12, 0, .95), (.13, 0, 1.0)], "#f0b93a", .028), ([(-.05, 0, 1.14), (-.30, .0, 1.18), (-.42, .2, 1.22), (-.25, .3, 1.20)], "#cfdadd", .02), ([(-.05, 0, 1.14), (-.30, .0, 1.18), (-.42, -.2, 1.22), (-.25, -.3, 1.20)], "#cfdadd", .02)): o = swoop("bk", [(*p, r) for p in pts], None, 14, 8); col(o, c, .3); out.append(o)
    q = Loft([(-.02, 0, 1.03, .04, .04), (.12, 0, 1.04, .08, .05), (.27, 0, 1.07, .12, .05)], (0, 1, 0)).mesh("sad", 8, 14, (.8, .6)); col(q, "#8c4a2c", .5); out.append(q)
    for x, R in ((-.62, .42), (.62, .28)):
        for k in range(5): a = math.pi * k / 5; out.append(tube("sp", (x - R * math.cos(a), 0, R + .045 - R * math.sin(a)), (x + R * math.cos(a), 0, R + .045 + R * math.sin(a)), .006, seg=5)); col(out[-1], "#cfdadd", .3)
    return out


def house(wall="#f4dfb4", roofc="#2f7288", door="#e8693c", shut="#3d9c98", H=3.5, W=3.0, D=2.5, RH=3.3, seed=1, bend=.5, detail=True):
    out = []; add = out.append; L = Loft([(0, 0, 0, W * .93, D * .93, 5), (.0, 0, H * .35, W * .90, D * .90, 5), (.06, 0, H * .75, W * 1.0, D, 5), (.14, 0, H * 1.03, W * 1.12, D * 1.10, 5)])
    q = L.mesh("wall", 14, 56, (.05, .02)); col(q, wall, .8, g=.75); add(q)
    q = L.band(-0 + .0, .38, .07, 64, 5); col(q, "#7e6f8c", .8, g=.5); add(q)
    q = L.band(2.55, 2.85, .06, 64, 4); col(q, "#c98a54", .8, g=.4); add(q)
    # roof: rows of tiles that swing out at the bottom, ridge like a saddle, top leaning over
    rows = 11; NU = 61 if detail else 41; us = np.linspace(-1, 1, NU); R = []; C = []; 
    def rp(u, v, h):  # v -1 front eave .. 0 ridge .. 1 back eave
        k = max(0, 1 - abs(v)); z = H - .30 + RH * (.60 * k + .40 * k ** 2.6) + .42 * u * u * k ** .8 + .16 * u * u * (1 - k) - .12 * (1 - u * u) * k; x = u * W * (1.34 - .30 * k + .07 * k * k) + bend * k ** 2 + .12; y = v * D * 1.42
        nz, ny = .75, .66 * np.sign(v) * (1 if abs(v) > .02 else 0); return x, y + ny * h, z + nz * h
    vs = []
    for i in range(rows): a, b = -1 + i / rows, -1 + (i + 1) / rows; vs += [(a, 0, i), (a, 1, i), ((a + b) / 2, .6, i), (b - .001, .1, i)]
    vs += [(-v, h, i) for v, h, i in vs[::-1]]; cs = []
    base = srgb(roofc)
    for v, h, i in vs:
        sc = np.abs(np.sin((us * 10 + (i % 2) * .5) * math.pi)) ** .6; row = []
        for j, u in enumerate(us):
            vv = v - np.sign(v) * -(.028 * sc[j] * (1 if h in (0, 1) else .3)) if abs(v) > .06 else v; row.append(rp(u, vv, .10 * h * (.6 + .4 * sc[j]) + .02))
            cs.append(base * (.62 + .62 * (1 - abs(v)) + .16 * sc[j] * h - .22 * (h == 0)) * (1 + .10 * math.sin(i * 7.1 + int(u * 10 + (i % 2) * .5 + 20) * 3.7)))
        R.append(A(row))
    q = grid("roof", R, False); mod(q, "SOLIDIFY", thickness=.12, offset=-1); 
    col(q, roofc, .6); P = world_verts(q); import scipy.spatial as sp; _, ii = sp.cKDTree(np.concatenate(R)).query(P); paint(q, np.clip(A(cs)[ii], 0, 1)); add(q)
    q = Loft([(*rp(u, 0, .10), .17, .15) for u in np.linspace(-1.03, 1.03, 7)], (0, 1, 0)).mesh("ridge", 20, 14, (.8, .8)); col(q, roofc, .6, g=1.0); add(q)
    for s in (-1, 1):  # gables: fill, barge boards
        G = [A([rp(s * .86, v, -.10) for v in np.linspace(-.90, .90, 15)]), A([(s * W * 1.10 + .13, v * D * 1.10, H * .98) for v in np.linspace(-1, 1, 15)])]; q = grid("gable", G, False); mod(q, "SOLIDIFY", thickness=.2, offset=0); col(q, wall, .8, g=.4); add(q)
        q = Loft([(*rp(s * 1.0, v, .02), .19 if abs(v) < .95 else .10, .07) for v in (-1.04, -.8, -.5, -.2, 0, .2, .5, .8, 1.04)], (0, 0, 1), 4).mesh("barge", 36, 12, (.6, .6)) if False else None
    def win(u0, u1, a0, a1, F=-90):
        def pt(*a, **k): return L.patch(*a, face=F, na=24, **k)
        def at(u, f, o): return L.at(u, L.fa(F, f), o)
        q = pt(u0, u1, a0, a1, .10, round=5); col(q, "#fff4da", .7, g=.4); add(q); m, h = (a0 + a1) / 2, (a1 - a0) / 2; um, uh = (u0 + u1) / 2, (u1 - u0) / 2
        q = pt(um - uh * .78, um + uh * .80, m - h * .76, m + h * .76, .115, round=5); col(q, "#f2a53c", .2, "#ffe39a", emit=.45); add(q)
        q = pt(um - uh * .8, um + uh * .8, m - h * .09, m + h * .09, .14, round=8); col(q, "#fff4da", .7, g=.2); add(q); q = pt(um - uh * .02, um + uh * .16, m - h * .8, m + h * .8, .14, round=8); col(q, "#fff4da", .7, g=.2); add(q)
        for s in (-1, 1): q = pt(u0 - .02, u1 + .02, m + s * h * 1.52 - h * .42, m + s * h * 1.52 + h * .42, .09, round=6, bend=lambda aa, uu, x, y: (aa + s * y * h * .14, uu)); col(q, shut, .7, g=.6); add(q)
        for k in range(7 if detail else 0): p, n = at(u0 - .03 + .02 * (k % 2), m - h + h * 2 * k / 6, .22); q = ball("fl", p, .13, seg=10); col(q, ["#3f9a62", "#f06a8a", "#3f9a62", "#ffd35a"][k % 4], .8, g=.8); add(q)
        p0, p1 = at(u0 - .10, m - h * 1.2, .16)[0], at(u0 - .10, m + h * 1.2, .16)[0]; q = Loft([(*p0, .10, .12), (*p1, .10, .12)], (0, 0, 1), 5).mesh("box", 4, 14, (.3, .3)); col(q, "#c98a54", .8); add(q)
    win(1.05, 1.95, -.74, -.42); win(1.05, 1.95, .42, .74)
    if detail: win(1.0, 1.85, -.2, .2, 180); win(1.0, 1.85, -.2, .2, 0)
    # round-topped door, lamp glow behind its little window
    q = L.patch(-.1, 1.80, -.23, .23, .13, round=3.2, na=30, face=-90); col(q, "#fff4da", .7, g=.5); add(q); q = L.patch(-.1, 1.68, -.185, .185, .15, round=3.2, na=30, face=-90); col(q, door, .5, g=.9); add(q)
    q = L.patch(1.02, 1.42, -.09, .09, .18, round=2, na=20, face=-90); col(q, "#f2a53c", .2, "#ffe39a", emit=.45); add(q); p = L.at(.75, L.fa(-90, .13), .2)[0]; q = ball("knob", p, .07, seg=12); col(q, "#f0b93a", .2); add(q)
    for k in range(3): q = Loft([(.0, -D * .93 - .25 - k * .22, .0, .80 + k * .12, .42, 5), (.0, -D * .93 - .25 - k * .22, .36 - k * .12, .78 + k * .12, .40, 5)]).mesh("step", 3, 28, (.05, .1)); col(q, "#9a8aa6", .8); add(q)
    # chimney: an S with a hat
    q = Loft([(W * .55, .4, H + .8, .34, .34, 5), (W * .62, .4, H + RH * .75, .30, .30, 5), (W * .50, .4, H + RH + .45, .28, .28, 5), (W * .56, .4, H + RH + 1.15, .36, .36, 5)]); o = q.mesh("chim", 14, 24, (.1, .05)); col(o, "#d9764e", .8, g=.7); add(o); o = q.band(2.6, 2.95, .09, 28, 3); col(o, "#fff4da", .7); add(o)
    for s in (-.13, .13): o = lathe("pot", [(.10, 0), (.12, .1), (.09, .36), (.12, .40), (.08, .40), (.07, .1)], (W * .56 + s, .4, H + RH + 1.18), 16); col(o, "#b0563a", .8); add(o)
    # round window in the gable roof (dormer eye)
    c = A([-.25 + bend * .2, -D * 1.02, H + RH * .30]); o = Loft([(c[0], c[1] - .30, c[2], .52, .50), (c[0], c[1] + 1.0, c[2] + .1, .50, .46)], (1, 0, 0)).mesh("dorm", 4, 28, (.1, .1)); col(o, wall, .8, g=.7); add(o)
    o = Loft([(c[0], c[1] - .33, c[2], .40, .38), (c[0], c[1] - .37, c[2], .39, .37)], (1, 0, 0)).mesh("dormw", 2, 28, (.05, .05)); col(o, "#f2a53c", .2, "#ffe39a", emit=.45); add(o)
    o = Loft([(c[0] - .72, c[1] - .05, c[2] - .18, .50, .10), (c[0] - .46, c[1] - .05, c[2] + .42, .52, .10), (c[0], c[1] - .05, c[2] + .66, .54, .10), (c[0] + .46, c[1] - .05, c[2] + .42, .52, .10), (c[0] + .72, c[1] - .05, c[2] - .18, .50, .10)], (0, 1, 0), 3).mesh("dormr", 20, 14, (.4, .4)); col(o, roofc, .6, g=.9); add(o)
    for a, b in (((-.40, 0), (.40, 0)), ((0, -.38), (0, .38))): o = tube("bar", (c[0] + a[0], c[1] - .41, c[2] + a[1]), (c[0] + b[0], c[1] - .41, c[2] + b[1]), .03, seg=8); col(o, "#fff4da", .7); add(o)
    return out


def church():
    out = []; L = Loft([(0, 0, 0, 1.1, 1.1, 5), (0, 0, 3, .95, .95, 5), (.25, 0, 6, 1.0, 1.0, 5), (.45, 0, 7.6, 1.2, 1.2, 5)]); q = L.mesh("tw", 14, 32, (.05, .05)); col(q, "#f4dfb4", .8, g=.7); out.append(q)
    q = Loft([(.45, 0, 7.4, 1.65, 1.65, 4), (.48, 0, 8.0, 1.15, 1.15, 3), (.42, 0, 9.4, .85, .85, 2.4), (.6, 0, 11.2, .38, .38), (1.15, 0, 12.7, .05, .05)]).mesh("sp", 20, 28, (.1, .8)); col(q, "#2f7288", .5, g=.9); out.append(q)
    for z, r in ((2.1, .5),): 
        q = L.patch(2.35, 2.85, -115, -65, .08, round=2, na=24); col(q, "#fff4da", .5); out.append(q); q = L.patch(1.3, 1.8, -105, -75, .06, round=3, na=24); col(q, "#f2a53c", .3, "#ffe39a", emit=.4); out.append(q)
    q = Loft([(0, 1.0, 1.6, 1.7, 1.6, 5), (0, 4.6, 1.6, 1.8, 1.6, 5)], (1, 0, 0)).mesh("nave", 6, 28, (.05, .05)); col(q, "#f4dfb4", .8, g=.6); out.append(q)
    q = Loft([(0, .9, 3.2, 2.2, .2, 2.0), (0, .95, 3.2, 2.3, 1.7, 1.5), (0, 4.9, 3.2, 2.3, 1.8, 1.5)], (1, 0, 0)).mesh("nr", 8, 28, (.05, .05)); col(q, "#2f7288", .6, g=.9); out.append(q); return out


# ---------- plants
def clump(balls, k, step, target, dark, mid, light, tilt=.0):
    B = A(balls)
    def fn(P):
        d = None
        for x, y, z, r in B: q = s_ball(P, (x, y, z), r); d = q if d is None else join_soft(d, q, k)
        return d
    o = sdf("leaves", fn, (B[:, :3] - B[:, 3:]).min(0), (B[:, :3] + B[:, 3:]).max(0), step, target); col(o, mid, .85, g=0); P = world_verts(o); d = np.stack([(np.linalg.norm(P - b[:3], axis=1) - b[3]) for b in B], 1); i = d.argmin(1); t = (P[:, 2] - B[i, 2]) / B[i, 3]; g = (P[:, 2] - P[:, 2].min()) / np.ptp(P[:, 2]); t = np.clip(.5 + .42 * t, 0, 1) * .62 + g * .38; e = np.sort(d, 1); crease = np.clip((e[:, 1] - e[:, 0]) / .10, 0, 1)
    a, b, c = srgb(dark), srgb(mid), srgb(light); C = mixc(mixc(a, b, t / .5), c, (t - .5) / .42); paint(o, C * (.72 + .28 * crease)[:, None]); return o


def tree(seed=1):
    rng = np.random.RandomState(seed); out = []; q = Loft([(0, 0, -.1, .46, .46), (.03, 0, .30, .27, .27), (.20, .0, 1.3, .19, .19), (.05, 0, 2.3, .16, .16), (-.12, 0, 3.4, .14, .14)]).mesh("trunk", 18, 16, (.1, .3)); col(q, "#7a4a45", .85, g=.7); out.append(q)
    for s in (-1, 1): q = swoop("root", [(0, 0, .35, .16), (s * .34, -.12, .13, .13), (s * .72, -.22, -.03, .05)], (0, 0, 1), 10, 10); col(q, "#7a4a45", .85, g=.5); out.append(q)
    for s, z in ((-1, 1.7), (1, 2.1)): q = swoop("branch", [(.10, 0, z, .10), (s * .5 + .05, -.05, z + .35, .085), (s * .95, -.05, z + .95, .06)], None, 10, 10); col(q, "#7a4a45", .85, g=.5); out.append(q)
    b = [(-.1, 0, 4.0, 1.15), (-1.05, -.05, 3.2, .85), (1.10, .0, 3.35, .92), (.25, 0, 5.05, .78), (-.0, .7, 3.5, .9)]
    for i in range(24):
        q = b[rng.randint(5)]; v = unit(rng.normal(size=3) + A([0, -.5, .1])); b.append((*(A(q[:3]) + v * q[3] * .82), q[3] * rng.uniform(.30, .46)))
    out.append(clump(b, .05, .07, 5200, "#1a626a", "#43a870", "#dfe96a")); return out


def cypress():
    out = []; q = Loft([(0, 0, -.1, .20, .20), (0, 0, .9, .14, .14)]).mesh("tr", 4, 12); col(q, "#7a4a45", .85); out.append(q)
    L = Loft([(0, 0, .45, .30, .30), (0, 0, 1.1, .78, .78), (-.08, 0, 2.2, .80, .80), (.05, 0, 3.5, .58, .58), (.28, 0, 4.7, .34, .34), (.70, 0, 5.5, .17, .17), (1.12, 0, 5.52, .08, .08), (1.20, 0, 5.25, .03, .03)]); R = []; N = 50
    for u in np.linspace(0, 7, 46): a = np.arange(N) * 360 / N; lob = np.abs(np.sin(np.radians(a) * 3.5 + u * 1.15)) ** .7; R.append(L.ring(u, a, off=(lob - .75) * .26 * float(L.frame(u)[4][0])))
    R = [np.tile(R[0].mean(0), (N, 1))] + R + [np.tile(R[-1].mean(0), (N, 1))]; o = grid("cy", R, True); col(o, "#1d7468", .85, g=0); P = world_verts(o); lob = np.r_[np.zeros(0)]; D = np.linalg.norm(P[:, :2] - A([[np.interp(z, [.45, 1.1, 2.2, 3.5, 4.7, 5.5], [0, 0, -.08, .05, .28, .7]), 0] for z in P[:, 2]]), axis=1); r = np.interp(P[:, 2], [.45, 1.1, 2.2, 3.5, 4.7, 5.5], [.3, .78, .8, .58, .34, .17]); t = np.clip((D / r - .80) / .28, 0, 1) * .55 + np.clip(P[:, 2] / 5.6, 0, 1) * .45
    paint(o, mixc(mixc(srgb("#0f4450"), srgb("#1f7f6c"), t / .55), srgb("#8cc46a"), (t - .55) / .45)); out.append(o); return out


def bush(seed=3):
    rng = np.random.RandomState(seed); b = [(0, 0, .42, .55), (-.6, .05, .28, .40), (.62, .0, .30, .42)] + [(rng.uniform(-.9, .9), -.35 + rng.uniform(-.1, .1), rng.uniform(.15, .55), rng.uniform(.16, .26)) for _ in range(9)] + [(rng.uniform(-.5, .5), 0, rng.uniform(.7, .95), .22) for _ in range(4)]
    out = [clump(b, .04, .045, 1700, "#1a626a", "#3fa56c", "#dbe666")]
    for k in range(8): p = b[3 + k]; q = ball("flower", A(p[:3]) + unit((rng.uniform(-.5, .5), -1, .6)) * p[3], .055, seg=8); col(q, ["#ff8f8a", "#ffe08a"][k % 2], .8, g=.4); out.append(q)
    return out


def tuft():
    out = []; rng = np.random.RandomState(1)
    for k in range(6): a = k * 1.05; d = A([math.cos(a), math.sin(a), 0]); h = rng.uniform(.13, .26); q = Loft([(*(d * .02), .022, .008), (*(d * .06 + A([0, 0, h * .65])), .020, .007), (*(d * .17 + A([0, 0, h])), .002, .002)], np.cross(d, (0, 0, 1))).mesh("blade", 3, 3, (None, None)); col(q, "#23766a", .9, "#a9cc58"); out.append(q)
    return out


def flower():
    out = [swoop("stem", [(0, 0, 0, .010), (.02, 0, .14, .008), (0, -.01, .26, .008)], n=3, seg=3, cap=(None, None))]; col(out[0], "#2c8566", .9)
    a = np.arange(20) * math.pi / 10; r = .058 + .026 * np.cos(a * 5); T = lambda r, y: np.stack([r * np.cos(a), np.full(20, -.02 - y), .27 + r * np.sin(a)], 1)
    q = grid("petals", [T(r * .02, .012), T(r, .0), T(r * .02, -.012)], True); col(q, "#fff3d6", .8, g=.2); out.append(q)
    q = ball("mid", (0, -.036, .27), .024, seg=5); col(q, "#ffb83a", .8, g=.2); out.append(q); return out


# ---------- small things
def hydrant():
    out = []; Y, T = "#f3b52f", "#2a8f92"; L = Loft([(0, 0, .02, .27, .27), (0, 0, .10, .26, .26), (0, 0, .16, .19, .19), (0, 0, .34, .20, .20), (.01, 0, .62, .285, .275), (.02, 0, .80, .27, .26), (.02, 0, .86, .21, .21)]); q = L.mesh("hy", 22, 32, (.1, .1)); col(q, Y, .3, g=.8); out.append(q)
    q = lathe("cap", [(.29, 0), (.31, .03), (.29, .07), (.25, .16), (.14, .25), (0, .28)], (.02, 0, .84), 32); col(q, T, .3, g=.8); out.append(q); q = Loft([(.02, 0, 1.08, .06, .06, 6), (.02, 0, 1.2, .075, .075, 6)]).mesh("nut", 3, 12, (.2, .2)); col(q, T, .3); out.append(q)
    for d in ((1, 0, 0), (-1, 0, 0), (0, -1, 0)):
        k = 1.15 if d[1] else .9; q = lathe("out", [(.10, .0), (.10, .10), (.145, .11), (.15, .19), (.12, .23), (.05, .24), (.05, .30), (0, .30)], seg=20); fix(q, frame(A([.01, 0, .62]) + A(d) * .22, d, (0, 0, -1), k)); col(q, T, .3, g=.7); out.append(q)
    for s in (-1, 1): out += eye((.02 + s * .085, -.225, .80), .062, look=(-.5, -1, .3), up=38, low=-50, roll=-s * 14, skin=Y, size=26, pupil=22, tall=1.15)
    b = L.band(.1, .8, .02, 32, 3); col(b, T, .3); out.append(b); return out


def lamp():
    out = []; I = "#24505c"; q = lathe("foot", [(.30, 0), (.30, .08), (.20, .14), (.13, .34), (.15, .40), (.08, .46), (0, .46)], seg=24); col(q, I, .4, g=.8); out.append(q)
    q = swoop("pole", [(0, 0, .4, .085), (.16, 0, 1.3, .065), (-.10, 0, 2.5, .055), (.05, 0, 3.6, .05), (.55, 0, 4.05, .045), (.95, 0, 3.75, .04), (.86, 0, 3.45, .035), (.72, 0, 3.55, .025)], None, 40, 12); col(q, I, .4, g=.8); out.append(q)
    c = (.95, 0, 2.95); L = Loft([(c[0], 0, c[2] - .28, .11, .11, 4), (c[0], 0, c[2] + .22, .25, .25, 4)]); q = L.mesh("glass", 6, 24, (.1, .1)); col(q, "#ffb84a", .2, "#ffeeb0", emit=.7); out.append(q)
    q = lathe("hat", [(.36, 0), (.35, .05), (.20, .16), (.08, .34), (.05, .42), (0, .44)], (c[0], 0, c[2] + .22), 24); col(q, I, .4, g=.8); out.append(q); q = lathe("bot", [(0, -.12), (.05, -.10), (.15, .0), (.14, .05), (0, .05)], (c[0], 0, c[2] - .30), 20); col(q, I, .4); out.append(q)
    for k in range(4): a = rad(45 + 90 * k); q = tube("bar", (c[0] + .15 * math.cos(a), .15 * math.sin(a), c[2] - .28), (c[0] + .33 * math.cos(a), .33 * math.sin(a), c[2] + .24), .018, seg=6); col(q, I, .4); out.append(q)
    return out


def fence():
    """2.4 m of crooked pickets"""
    rng = np.random.RandomState(5); out = []
    for z in (.32, .72): out.append(plank([(-1.25, .06, z), (-.4, .06, z + .05), (.5, .06, z - .03), (1.25, .06, z)], .11, .06, "#d9c69c", (0, 0, 1), n=8))
    for k in range(6): x = -1.0 + k * .4; t = rng.uniform(-.09, .09); h = rng.uniform(.92, 1.18); out.append(Loft([(x, 0, 0, .085, .035, 4), (x + t * .3, 0, h * .5, .10, .035, 4), (x + t, 0, h * .86, .115, .035, 4), (x + t * 1.3, 0, h, .03, .025, 3)]).mesh("picket", 7, 14, (.2, .8))); col(out[-1], "#e0cfa8", .8, g=.9)
    return out


def mailbox():
    out = []; q = swoop("post", [(0, 0, 0, .06), (.05, 0, .5, .05), (0, 0, 1.0, .05)], n=8, seg=10); col(q, "#8a5a3a", .8); out.append(q); q = Loft([(0, -.30, 1.18, .20, .19, 2.6), (0, .28, 1.18, .22, .21, 2.6)], (1, 0, 0)).mesh("box", 6, 24, (.2, .2)); col(q, "#3d9c98", .35, g=.8); out.append(q)
    q = Loft([(0, -.35, 1.18, .20, .19, 2.6), (0, -.38, 1.18, .19, .18, 2.6)], (1, 0, 0)).mesh("lid", 2, 24, (.2, .2)); fix(q); q.data.transform(Matrix.Translation((0, -.35, .99)) @ Matrix.Rotation(rad(62), 4, "X") @ Matrix.Translation((0, .35, -.99))); col(q, "#f0b93a", .35); out.append(q)
    q = ball("dark", (0, -.30, 1.18), .17, (1, .3, 1), 16); col(q, "#20262e", .9, g=0); out.append(q)
    for k in range(3): q = cube("letter", (-.05 + k * .05, -.38, 1.14 + k * .02), (.22, .16, .012), (rad(12 * k), rad(8 * k - 8), rad(20 * k - 15)), .003); col(q, "#fff9ea", .8, g=0); out.append(q)
    return out


def sheep():
    out = []; rng = np.random.RandomState(2); b = [(0, 0, .62, .36), (0, .35, .62, .33), (0, .18, .72, .34)]
    for i in range(30): q = b[rng.randint(3)]; v = unit(rng.normal(size=3)); b.append((*(A(q[:3]) + v * q[3] * .85), .12))
    out.append(clump(b, .03, .035, 2200, "#a9b4c4", "#efe9df", "#fffaf0"))
    for x in (-.17, .17):
        for y in (-.05, .42): q = swoop("leg", [(x, y, .40, .055), (x * 1.1, y, .04, .045)], n=4, seg=10); col(q, "#3a3440", .7); out.append(q)
    q = Loft([(0, -.18, .86, .13, .13), (0, -.36, .84, .14, .15), (0, -.55, .74, .10, .10)], (1, 0, 0)).mesh("head", 10, 18, (.8, .8)); col(q, "#3a3440", .6, g=.6); out.append(q)
    for s in (-1, 1): out += eye((s * .085, -.44, .92), .072, look=(s * .25, -1, .1), up=None, low=None, size=20, pupil=16, iris="#7a5a22", tall=1.15); q = Loft([(s * .10, -.26, .94, .04, .02), (s * .24, -.26, .90, .06, .025), (s * .34, -.26, .80, .02, .015)], (0, 0, 1)).mesh("ear", 8, 10, (.8, .8)); col(q, "#3a3440", .6); out.append(q)
    q = ball("mouth", (0, -.60, .69), .045, (1, .8, 1.3), 12); col(q, "#5a1420", .7, g=0); out.append(q); return out


def cloud(seed):
    rng = np.random.RandomState(seed); b = [(x, 0, .9 + 1.5 * math.exp(-(x - .5) ** 2 / 6) * rng.uniform(.8, 1), rng.uniform(1.35, 1.75) * (1 - abs(x) / 9)) for x in np.linspace(-4.5, 4.5, 8)] + [(rng.uniform(-3, 3), rng.uniform(-.6, .2), rng.uniform(1.4, 3.0), rng.uniform(.5, .9)) for _ in range(8)]
    B = A(b)
    def fn(P):
        d = None
        for x, y, z, r in B: q = s_ball(P, (x, y, z), r); d = q if d is None else join_soft(d, q, .15)
        return np.maximum(d, .55 * (.35 - P[:, 2]))
    o = sdf("cloud", fn, (B[:, :3] - B[:, 3:]).min(0), (B[:, :3] + B[:, 3:]).max(0), .2, 1500); col(o, "#c9e2e2", .9, "#fff8ea"); return [o]


# ---------- first person hands: camera at the origin, looking along +Y
def hands():
    """left hand over the barrel, right hand on a fat D-handle at the back"""
    tip, back = A([.32, .95, -.22]), A([.285, .50, -.288]); d = unit(tip - back); out = hose_nozzle(tip, back, R=.040, body="#dc2f28", Rk=1.0)
    GLV, CUF = "#4a90b4", CREAM; up = unit(A([0, 0, 1]) - d[2] * d); si = unit(np.cross(d, up))
    g, wr, Z = grip(back + d * .115, -d, up * .85 - si * .55, R=.040, size=.84, left=True, c=GLV, cuff=CUF, stitch="#1f4766", step=.0055, target=6000); out += g; e = wr
    out += sleeve([(*e, .092, .088), (*(e + A([-.085, -.10, -.075])), .112, .108), (*(e + A([-.17, -.24, -.18])), .128, .12), (*(e + A([-.25, -.36, -.34])), .135, .13)], GOLD, CREAM, bands=((.35, .85),))
    c = back - d * .085 + up * .015  # middle of the crossbar
    for s in (-1, 1): q = swoop("dh", [(*(back + si * s * .03 - d * .02), .020), (*(back + si * s * .10 - d * .035 + up * .005), .020), (*(c + si * s * .115), .020), (*(c + si * s * .06), .021), (*c, .021)], None, 18, 12); col(q, "#f0b93a", .3); out.append(q)
    g, wr, Z = grip(c, -si, up * .80 - d * .60, R=.022, size=.86, c=GLV, cuff=CUF, stitch="#1f4766", step=.0055, target=6000); out += g; e = wr
    out += sleeve([(*e, .092, .088), (*(e + A([.05, -.05, -.10])), .112, .108), (*(e + A([.13, -.10, -.25])), .125, .12), (*(e + A([.20, -.14, -.40])), .135, .13)], GOLD, CREAM, bands=((.35, .85),))
    q = swoop("hose", [(*(back + d * .02 - up * .02), .045), (*(back - d * .02 - up * .10), .047), (*(back - d * .03 - up * .24), .05), (*(back - d * .03 - up * .45), .05)], None, 24, 18); col(q, "#f1dcae", .85, g=.3); out.append(q)
    q = Loft([(*(back + d * .27 + si * s * w - d * b + up * h), .013, .013) for s, w, h, b in ((1, .055, 0, 0), (1, .072, .06, .0), (1, .035, .105, .03), (-1, .035, .105, .03), (-1, .072, .06, .0), (-1, .055, 0, 0))], None).mesh("lever", 30, 12, (.5, .5)); col(q, "#f0b93a", .3); out.append(q); return out


# ---------- land
def ground_height(x, y):
    """Blender x, y. Flat where the game happens, swinging up into meadows further out"""
    r = np.hypot((x - 0) * .95, y - 7); h = np.clip((r - 24) / 40, 0, 1) ** 1.6 * 9; h = h * (1 + .35 * np.sin(x * .09 + 1) + .3 * np.cos(y * .08)); return h + .0


def ground(spots):
    g = np.r_[-95, -70, -52, -40, -32, -26, -21, np.linspace(-17, 17, 47), 21, 26, 32, 40, 52, 70, 95]; X, Y = np.meshgrid(g, g + 7, indexing="ij"); Zz = ground_height(X, Y); o = grid("ground", [np.stack([X[i], Y[i], Zz[i]], 1) for i in range(len(g))], False)
    if o.data.polygons[0].normal.z < 0: o.data.flip_normals()
    col(o, "#ffffff", .95, g=0); P = world_verts(o); k = np.ones(len(P))
    for x, y, rx, ry, a, s in spots:  # soft contact shadows
        c, sn = math.cos(rad(a)), math.sin(rad(a)); u, v = (P[:, 0] - x) * c + (P[:, 1] - y) * sn, -(P[:, 0] - x) * sn + (P[:, 1] - y) * c; q = np.maximum(np.abs(u) / rx, np.abs(v) / ry) if s > .5 else np.hypot(u / rx, v / ry); k *= 1 - .55 * np.clip((1.35 - q) / .6, 0, 1)
    paint(o, np.tile(k[:, None], (1, 3))); return [o]


def hills():
    out = []; rng = np.random.RandomState(6)
    for R0, H0, c0, c1, f, ph in ((62, 13, "#1f7470", "#62ab72", 5, .3), (92, 24, "#3b8f94", "#7fbf9c", 4, 1.7), (140, 44, "#6aa3b4", "#a8c6c4", 3, 4.0)):
        th = np.linspace(0, 2 * math.pi, 101); pr = H0 * (.42 + .30 * np.abs(np.sin(th * f / 2 + ph)) ** .8 + .22 * np.abs(np.sin(th * f * .87 + ph * 2)) ** 1.0 + .10 * np.sin(th * 9 + ph)); R = []
        for k in np.linspace(0, 1, 9): a = k * math.pi / 2; r = R0 - 12 + (1 - math.cos(a)) * R0 * .42; R.append(np.stack([r * np.cos(th), 7 + r * np.sin(th), pr * math.sin(a) ** .9 - 1], 1))
        o = grid("hill", R, False); 
        if o.data.polygons[5].normal.z < 0: o.data.flip_normals()
        col(o, c0, .95, c1, lohi=(0, H0 * .9)); out.append(o)
    return out


def hose(pts):
    P = A([list(p) for p in pts], float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; Q = CubicSpline(t, P)(np.linspace(0, t[-1], 90)); Q[:, 2] = np.maximum(Q[:, 2], .05)
    q = Loft([(x, y, z, .062, .052) for x, y, z in Q], None).mesh("hose", 150, 10, (.2, .2)); col(q, "#f1dcae", .85, g=.0); P = world_verts(q); paint(q, srgb("#f1dcae") * np.clip(.62 + (P[:, 2:] / .12) * .4, .6, 1.05)); return [q]
