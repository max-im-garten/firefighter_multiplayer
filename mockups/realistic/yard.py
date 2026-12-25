"""Everything around: trees, hedge, house, fence, hydrant, hoses"""
from rk import *
import shed as S
R = random.Random(7)
def L_(x, z, y=0): return V((x, -z, y))  # a place as Godot sees it


def leafcards(cards, name="leaves"):
    """cards = (centre of the foot, direction, facing, size, colour, normal, which quarter of the picture)"""
    v, f, uvs, col, nor = [], [], [], [], []
    for p, d, k, s, c, n, q in cards:
        x = d.cross(k).normalized() * s * .5; i = len(v); u0, v0 = (q % 2) * .5, (q // 2) * .5; e = p + d * s + k * s * .12
        v += [p - x, p + x, e - x, e + x]; uvs += [(u0, v0 + .5), (u0 + .5, v0 + .5), (u0, v0), (u0 + .5, v0)]; f.append((i, i + 1, i + 3, i + 2)); col += [c] * 4; nor += [n] * 4
    o = poly(name, v, f); mat(o, "leaves"); paint(o, np.array(col)); uv(o, np.array(uvs)); smooth(o); o.data.normals_split_custom_set_from_vertices([tuple(n) for n in nor]); return o


def tree(name, seed, height=7.5, trunk=.17, spread=1.0, cards=1100, lean=.05, color=(1, 1, 1)):
    global R
    R = random.Random(seed); new(); segs = []; tips = []
    def grow(p, d, l, r, lev):
        n = 5 if lev < 2 else 4; pts = [(p.copy(), r)]; step = l / n
        for i in range(n):
            d = (d + V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))) * (.07 + .06 * lev) + V((0, 0, .05 if lev else .12))).normalized(); p = p + d * step; r2 = r * (1 - .62 * (i + 1) / n); pts.append((p.copy(), r2)); t = (i + 1) / n
            if lev == 0 and t > .34:
                for _ in range(R.choice((2, 2, 3))): a = R.random() * 6.283; e = R.uniform(.55, 1.05); q = V((math.cos(a) * math.sin(e), math.sin(a) * math.sin(e), math.cos(e))); grow(p, q, l * R.uniform(.30, .52) * spread * (1.25 - .6 * t), r2 * .55, 1)
            elif lev in (1, 2) and i > 0:
                for _ in range(2): q = (d + V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(.1, 1))) * .62).normalized(); grow(p, q, l * R.uniform(.42, .62), max(r2 * .6, .006), lev + 1)
            if lev >= 2: tips.append((p.copy(), d.copy()))
        segs.append((pts, lev))
    grow(V((0, 0, -.05)), V((lean, lean * .5, 1)).normalized(), height * .80, trunk, 0); v, f = [], []
    for pts, lev in segs:
        if lev > 2: continue
        k = (10, 6, 4)[lev]; i0 = len(v)
        for j, (p, r) in enumerate(pts):
            d = (pts[min(j + 1, len(pts) - 1)][0] - pts[max(j - 1, 0)][0]).normalized(); x = d.cross(V((.31, .87, .2))).normalized(); y = d.cross(x)
            for a in range(k): an = a / k * 6.283; rr = r * (1 + (.55 * max(0, 1 - p.z / .5) * (.6 + .4 * math.sin(an * 3 + seed)) if lev == 0 else 0)); v.append(p + (x * math.cos(an) + y * math.sin(an)) * rr)
        for j in range(len(pts) - 1): f += [(i0 + j * k + a, i0 + j * k + (a + 1) % k, i0 + (j + 1) * k + (a + 1) % k, i0 + (j + 1) * k + a) for a in range(k)]
    w = poly("bark", v, f); fix_normals(w); smooth(w); mat(w, "bark", "#6d6152"); C = sum((t[0] for t in tips), V((0, 0, 0))) / len(tips); rad = max((t[0] - C).length for t in tips); L = []; R.shuffle(tips); print(name, len(tips), "twigs, crown", round(rad, 2))
    for i in range(cards):
        p, d = tips[i % len(tips)]; o = p - C; o.z *= 1.2; q = min(1, o.length / rad); d2 = (d * .5 + o.normalized() * .55 + V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(-.15, 1))) * .45).normalized(); k = V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))); k = (k - d2 * k.dot(d2)).normalized()
        n = (o.normalized() * .9 + V((0, 0, .35)) + V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))) * .28).normalized(); b = (.45 + .55 * q ** 1.4) * R.uniform(.78, 1.15) * (.80 + .25 * max(-.6, o.normalized().z)); c = np.array(color) * b * np.array([R.uniform(.88, 1.2), 1, R.uniform(.75, 1.0)]); L.append((p + V((R.gauss(0, .1), R.gauss(0, .1), R.gauss(0, .1))), d2, k, R.uniform(.46, .74), c, n, R.randrange(4)))
    leafcards(L); save(out(name))


def hedge():
    """one metre of a cut hedge, 1.7 m high; is repeated. Dark inside, leaves outside"""
    new(); L = []; o = cube("core", (0, 0, .78), (1.02, .40, 1.5)); subdivide(o, .5); mat(o, "leather", "#141a0c")
    for i in range(330):
        a = R.random(); x = R.uniform(-.55, .55)
        if a < .42: p, n = V((x, -.22, R.uniform(.02, 1.55))), V((0, -1, .25))
        elif a < .60: p, n = V((x, .22, R.uniform(.02, 1.55))), V((0, 1, .25))
        else: p, n = V((x, R.uniform(-.25, .25), 1.52)), V((0, 0, 1))
        d = (n * .5 + V((R.gauss(0, 1), R.gauss(0, .6), R.gauss(.5, .8))) * .6).normalized(); k = V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))) * .4 + n; k = (k - d * k.dot(d)).normalized(); z = min(1, p.z / 1.5); b = (.35 + .6 * z) * R.uniform(.7, 1.15); L.append((p - d * .12, d, k, R.uniform(.26, .42), np.array([.62, .82, .62]) * b, (n + V((R.gauss(0, .3), R.gauss(0, .3), .2))).normalized(), R.randrange(4)))
    leafcards(L); save(out("hedge"))


P_ = []
def add(o, m, c="#ffffff", var=0.0): mat(o, m, c, var); P_.append(rest(bake(o))); return P_[-1]
def box(p, s, m, c, bevel=.0, rot=(0, 0, 0)): return add(cube("b", p, s, rot, bevel, 1), m, c)
def done(name, dist=.8, rays=32):
    wake(P_); bake_ao(P_, dist, rays, .85); g = {}
    for o in P_: g.setdefault(o.data.materials[0].name, []).append(o)
    print(name, {k: sum(len(p.vertices) - 2 for o in v for p in o.data.polygons) for k, v in g.items()}); [join(v, k) for k, v in g.items()]; P_.clear(); save(out(name))


def house():
    """a plain suburban house, 7.4 m wide, front looks to -Y, ridge along X"""
    new(); W, D, H = 7.4, 7.0, 3.0; rise = 3.3; sl = math.atan2(rise, D / 2 + .5); wl = "#e4dcc8"
    f = box((0, D / 2, H / 2), (W, D, H), "plaster", wl); subdivide(f, .5); o = hull_([(0, H - .02), (D / 2, H + rise * D / (D + 1)), (D, H - .02)], W / 2); subdivide(o, .5); add(o, "plaster", wl); b = box((0, D / 2, .20), (W + .04, D + .04, .42), "plaster", "#8d877c"); subdivide(b, .5)
    ez = H + .12; L = (D / 2 + .5) / math.cos(sl); up = V((0, math.cos(sl), math.sin(sl))); n = V((0, -math.sin(sl), math.cos(sl))); o0 = V((0, -.5, ez - .10)); v, fc, col, ny = [], [], [], 16; nx = 27; tw = (W + .7) / nx; th = L / ny
    for j in range(ny):
        for i in range(nx):
            p = o0 + V(((i - nx / 2) * tw, 0, 0)) + up * (j * th) + V((R.gauss(0, .003), 0, 0)) + n * R.gauss(0, .003); k = len(v); c = np.array(hexcol("#9c4a30")) * R.uniform(.72, 1.18) * np.array([1, R.uniform(.92, 1.1), 1]); pr = [(0, .0), (.16, .038), (.34, .052), (.52, .038), (.70, .004), (.88, -.004), (1.04, .012)]
            for e, h2 in ((0, .034), (1.10, .0)): v += [p + V((a * tw, 0, 0)) + up * (e * th) + n * (h + h2) for a, h in pr]
            v += [p + V((a * tw, 0, 0)) + n * (h + .012) for a, h in pr]; m = len(pr); fc += [(k + a, k + a + 1, k + m + a + 1, k + m + a) for a in range(m - 1)] + [(k + 2 * m + a, k + 2 * m + a + 1, k + a + 1, k + a) for a in range(m - 1)]; col += [c] * (3 * m)
    t = poly("tiles", v, fc); smooth(t); mat(t, "tiles"); paint(t, np.array(col)); P_.append(rest(t))
    box((0, D / 2, 0), (.01, .01, .01), "tiles", "#9c4a30"); b = cube("backroof", (0, D * .75 + .25, ez + rise / 2 - .06), (W + .7, L, .06), (-sl, 0, 0)); add(b, "tiles", "#8a4029"); add(cube("under", (0, D * .25 - .25, ez + rise / 2 - .16), (W + .6, L, .05), (sl, 0, 0)), "plastic", "#d8d3c6")
    for i in range(24): x = -W / 2 - .33 + i * (W + .66) / 23; add(tube("ridge", (x - .17, D / 2, ez + rise - .07), (x + .19, D / 2, ez + rise - .07), .115, .10, 10), "tiles", "#8f432b", .15)
    for s in (-1, 1): add(cube("barge", (s * (W / 2 + .33), D * .25 - .25, ez + rise / 2 - .10), (.035, L, .22), (sl, 0, 0)), "paintplain", "#e9e6dc")
    add(param("gutter", lambda u, v: np.stack([(u - .5) * (W + .72), -.58 - .065 * np.cos(v * np.pi), ez - .13 - .065 * np.sin(v * np.pi)], -1), 14, 7, thick=.004), "steel", "#8e9496"); add(pipe("down", [(W / 2 + .1, -.56, ez - .2), (W / 2 + .1, -.45, ez - .4), (W / 2 - .12, -.08, ez - .62), (W / 2 - .12, -.07, .3), (W / 2 - .12, -.18, .12)], .042, 12), "steel", "#8e9496")
    b = box((1.9, D / 2 - .5, H + rise + .25), (.62, .62, 1.5), "brick", "#8a4a35"); box((1.9, D / 2 - .5, H + rise + 1.02), (.74, .74, .08), "plaster", "#8b867c"); [add(tube("pot", (1.9 + s * .14, D / 2 - .5, H + rise + 1.05), (1.9 + s * .14, D / 2 - .5, H + rise + 1.32), .09, .08, 12), "tiles", "#a35238") for s in (-1, 1)]
    def window(x, z, w, h, y=0, cr=True):
        box((x, y - .012, z), (w + .20, .03, h + .20), "plaster", "#f3efe4", .006); box((x, y - .03, z), (w, .02, h), "glass", "#4a4c4e"); m = .055
        for q in (-1, 1): box((x + q * (w / 2 - m / 2), y - .052, z), (m, .035, h), "paintplain", "#f4f3ee", .006); box((x, y - .052, z + q * (h / 2 - m / 2)), (w, .035, m), "paintplain", "#f4f3ee", .006)
        if cr: box((x, y - .055, z), (.05, .035, h), "paintplain", "#f4f3ee", .006)
        box((x, y - .10, z - h / 2 - .06), (w + .26, .20, .045), "plaster", "#a7a196", .008)
        for q in (-1, 1): box((x + q * w * .36, y - .043, z), (w * .17, .004, h - .1), "tshirt", "#dcd6c8")
        box((x, y - .043, z + h * .38), (w - .1, .004, h * .14), "tshirt", "#e6e0d2")
    window(-2.45, 1.62, 1.35, 1.25); window(2.35, 1.62, 1.5, 1.25)
    box((.05, -.02, 1.24), (1.16, .06, 2.24), "plaster", "#f3efe4", .008); box((.05, -.05, 1.20), (.98, .05, 2.10), "paintplain", "#2d5140", .01); box((.05, -.08, 1.72), (.52, .02, .72), "glass", "#4a4c4e", .004); add(tube("knob", (.42, -.08, 1.12), (.42, -.15, 1.12), .028, None, 12), "chrome", "#d8d2bc")
    box((.05, -.45, .07), (1.7, .95, .15), "plaster", "#8b867c", .012); box((.05, -.34, .21), (1.4, .62, .14), "plaster", "#9a948a", .012); o = cube("canopy", (.05, -.45, 2.62), (1.9, .95, .06), (.16, 0, 0), .01); add(o, "tiles", "#8a4029"); add(lathe("lampw", [(0, .1), (.06, .08), (.07, -.06), (.05, -.09), (0, -.09)], (.95, -.10, 2.05), 14), "lampon", "#fff1cf")
    for q in (-1, 1): o = cube("sky", (q * 1.5 - .3, D * .25 - .26, ez + rise / 2 + .02), (.78, 1.0, .07), (sl, 0, 0), .01); add(o, "blackpl", "#2a2c2f"); o = cube("skyg", (q * 1.5 - .3, D * .25 - .29, ez + rise / 2 + .055), (.64, .86, .03), (sl, 0, 0)); add(o, "glass", "#4a4c4e")
    add(lathe("dish", [(0, .0), (.14, .02), (.27, .075), (.36, .14)], (-3.2, -.42, 2.55), 24, (math.radians(62), 0, .5)), "plastic", "#cfd0cc"); add(tube("dishp", (-3.2, 0, 2.45), (-3.2, -.42, 2.55), .02), "steel", "#8e9496")
    for x in (-2.45, 2.35): box((x, -.24, .90), (1.3, .20, .17), "wood", "#6d5a43", .01)
    for x0 in (-2.45, 2.35):  # flowers in the window boxes
        for i in range(60): p = V((x0 + R.uniform(-.62, .62), -.26 + R.uniform(-.10, .10), 1.0 + R.uniform(-.06, .14))); add(ball("fl", p, R.uniform(.022, .038), seg=5), "leather", R.choice(("#c0203a", "#d8325a", "#c0203a", "#35551f", "#3e6326")))
    done("house", 1.2)


def hull_(pr, half):
    n = len(pr); v = [(-half, y, z) for y, z in pr] + [(half, y, z) for y, z in pr]; o = poly("gable", v, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]); fix_normals(o); return o


def fence():
    """rails and posts at the end of the garden, and a gate that hangs on one hinge"""
    new(); S.PARTS.clear(); pts = [L_(x, z) for x, z in ((-17, -11), (-13.5, -14.2), (-9, -16.0), (-4, -16.9), (1.5, -17.2), (4.6, -17.0))]
    for a, b in zip(pts, pts[1:]):
        n = max(1, round((b - a).length / 2.1))
        for i in range(n):
            p, q = a.lerp(b, i / n), a.lerp(b, (i + 1) / n); t = V((R.gauss(0, .03), R.gauss(0, .03), 1)); S.board(p - V((0, 0, .1)), p + t * 1.22, .11, .11, (1, 0, 0), "#7d7467", burn=False, n=3)
            for z in (.38, .72, 1.06): S.board(p + V((0, -.07, z + R.gauss(0, .015))), q + V((0, -.07, z + R.gauss(0, .015))), .125, .026, (0, 0, 1), "#8d8576", burn=False, n=3)
    P_.extend(S.PARTS); done("fence", .5)


def props():
    """hydrant, hoses, cool box, chair, wheelie bin"""
    new(); h = lambda p: L_(4.6, -1.6) + V(p); Z = lambda n, pr, m, c, p=(0, 0, 0), rot=(0, 0, 0), s=28: add(lathe(n, pr, h(p), s, rot), m, c)
    Z("base", [(0, 0), (.19, 0), (.19, .025), (.12, .035), (.115, .06)], "castiron", "#2a2c2e"); Z("pillar", [(.095, .03), (.095, .50), (.115, .52), (.115, .56), (.10, .58), (.10, .86), (.125, .88), (.125, .92), (.115, .95), (.085, 1.01), (.03, 1.04), (.03, 1.08), (0, 1.08)], "castiron", "#b5201a"); Z("bandh", [(.0965, .30), (.0975, .30), (.0975, .40), (.0965, .40)], "reflexw", "#efefe9")
    for i in range(8): a = i / 8 * 6.283; add(tube("bolt", h((.155 * math.cos(a), .155 * math.sin(a), .02)), h((.155 * math.cos(a), .155 * math.sin(a), .045)), .013, None, 6), "steel", "#7d8082")
    for a, z, r in ((0, .73, .052), (math.pi, .73, .052), (-math.pi / 2, .70, .066)):
        d = V((math.cos(a), math.sin(a), 0)); o = lathe("out", [(r * .82, .05), (r * .82, .15), (r * 1.15, .155), (r * 1.15, .185), (r * 1.05, .19), (r * 1.05, .215), (0, .222)], (0, 0, 0), 22); o.matrix_basis = Matrix.Translation(h((0, 0, z))) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(); add(o, "steel", "#a9acae")
        if a != 0: add(pipe("chain", [h((0, 0, z)) + d * .12 + V((0, 0, -.04)), h((0, 0, z)) + d * .16 + V((0, 0, -.12)), h((0, 0, z)) + d * .20 + V((0, 0, -.03))], .004, 6), "steel", "#7d8082")
    add(tube("nut", h((0, 0, 1.07)), h((0, 0, 1.12)), .024, None, 5), "castiron", "#2a2c2e")
    # hoses. From the hydrant to the truck, and from the truck to the colleague
    T = Matrix.Translation(L_(*TRUCK)) @ Matrix.Rotation(math.radians(35), 4, "Z"); N = Matrix.Translation(L_(-2.2, -3.4)) @ Matrix.Rotation(math.radians(171), 4, "Z"); z = .075
    def hose(pts, c, r=.033): add(pipe("hose", pts, r, 12, res=5), "hose", c)
    o1, o2 = T @ V((1.31, -.42, .60)), T @ V((1.31, -.02, .60)); d = T.to_3x3() @ V((1, 0, 0)); e = N @ V((-.9, 1.4, .034)); e0 = N @ V((-.55, 1.1, .034))
    hose([o1, o1 + d * .12, o1 + d * .35 + V((0, 0, -.12)), o1 + d * .6 + V((0, 0, -.50)), o1 + d * .95 - V((0, 0, .565)), L_(-3.6, -5.5, z), L_(-3.2, -4.3, z), L_(-4.0, -3.2, z), L_(-3.9, -2.0, z), L_(-3.0, -1.4, z), e, e0], "#c8bfa6"); g = L_(4.6, -1.6, .73) + V((.2, 0, 0))
    hose([o2, o2 + d * .12, o2 + d * .3 + V((0, 0, -.12)), o2 + d * .5 + V((0, 0, -.50)), o2 + d * .9 - V((0, 0, .565)), L_(-4.2, -6.6, z), L_(-3.7, -5.0, z), L_(-4.7, -3.6, z), L_(-4.4, -1.2, z), L_(-1.5, -.7, z), L_(1.2, -2.9, z), L_(2.6, -2.2, z), L_(3.4, -.6, z), L_(5.2, -.5, z), L_(5.6, -1.2, z), g + V((.38, 0, -.55)), g + V((.28, 0, -.08)), g], "#a5352c", .038)
    # cool box with the lid open, folding chair
    M = Matrix.Translation(L_(4.75, -4.35)) @ Matrix.Rotation(-.5, 4, "Z"); n0 = len(P_)
    b = cube("cool", (0, 0, .19), (.56, .36, .34), bevel=.03, segments=3); smooth(b); add(b, "plastic", "#2c5f9e"); box((0, 0, .362), (.50, .30, .004), "plastic", "#dfe6ea"); o = cube("lid", (0, .23, .50), (.57, .37, .06), (1.25, 0, 0), .02, 3); smooth(o); add(o, "plastic", "#e8ebec")
    for i in range(5): add(pipe("sau", [(-.16 + i * .07, -.09, .385), (-.155 + i * .07, 0, .392), (-.16 + i * .07, .09, .385)], .018, 10), "sausage", "#b0582c")
    add(tube("mustard", (.20, .03, .36), (.20, .03, .50), .028, .026, 14), "plastic", "#e0b51a"); add(tube("mustardt", (.20, .03, .50), (.20, .03, .55), .016, .004, 12), "plastic", "#b3201c")
    for o in P_[n0:]: o.data.transform(M)
    M = Matrix.Translation(L_(4.85, -3.25)) @ Matrix.Rotation(math.radians(200), 4, "Z"); n0 = len(P_)
    for s in (-1, 1):
        for a, b_ in (((s * .27, -.26, .02), (-s * .27, .24, .46)), ((s * .27, .24, .02), (s * .27, -.26, .46)), ((s * .27, .22, .02), (s * .29, .30, .95)), ((s * .27, -.26, .02), (s * .27, -.26, .66)), ((s * .27, -.28, .66), (s * .28, .26, .68))): add(tube("ct", a, b_, .010, None, 8), "steel", "#8f9294")
        add(ball("foot", (s * .27, -.26, .015), .018, seg=8), "blackpl", "#121314"); box((s * .275, -.02, .685), (.05, .50, .018), "cloth_plain", "#27563c", .005)
    add(param("seat", lambda u, v: np.stack([(u - .5) * .54, -.27 + v * .50, .46 - .05 * np.sin(u * np.pi) * np.sin(v * np.pi)], -1), 12, 10, thick=.006), "cloth_plain", "#27563c"); add(param("back", lambda u, v: np.stack([(u - .5) * .56, .235 + v * .07 + .05 * np.sin(u * np.pi), .52 + v * .42], -1), 12, 8, thick=.006), "cloth_plain", "#27563c")
    for o in P_[n0:]: o.data.transform(M)
    # wheelie bin, half melted by the heat
    def melt(P): h_ = np.clip(P[:, 2] / 1.05, 0, 1); m = np.clip(.5 - P[:, 0], 0, 1.0); k = h_ ** 2 * .15; Q = P.copy(); Q[:, 0] += k * 1.1; Q[:, 2] = P[:, 2] * (1 - -.0 + .16 * h_ * np.clip(.5 - P[:, 0] * 1.6, 0, 1)); Q[:, 1] += .05 * np.sin(P[:, 0] * 9) * h_ ** 2; return Q
    M = Matrix.Translation(L_(3.85, -7.3)) @ Matrix.Rotation(.15, 4, "Z"); n0 = len(P_)
    for o, m, c in ((cube("bin", (0, 0, .52), (.52, .62, .90), bevel=.05, segments=3), "plastic", "#2c3a30"), (cube("binlid", (0, -.02, 1.00), (.56, .70, .08), bevel=.03, segments=3), "plastic", "#2f4a3a"), (tube("binh", (-.22, .37, .98), (.22, .37, .98), .018, None, 8), "plastic", "#2c3a30")): subdivide(o, .09); smooth(o); bake(o); P = coords(o); P[:, :2] *= (.80 + .2 * np.clip(P[:, 2:3], 0, 1)); set_coords(o, melt(P)); add(o, m, c)
    for q in (-1, 1): add(tube("binw", (q * .20, .30, .11), (q * .26, .30, .11), .11, None, 18), "tyre", "#161617")
    for o in P_[n0:]: o.data.transform(M)
    done("props", .5)


TRUCK = (-7.3, -6.6)
if __name__ == "__main__":
    for w in sys.argv[1:] or ["trees", "hedge", "house", "fence", "props"]:
        if w == "trees": tree("tree1", 3, 8.0, .19, 1.0, 2400); tree("tree2", 11, 6.6, .15, 1.15, 2100, .10, (1.15, 1.02, .8)); 
        else: globals()[w]()
