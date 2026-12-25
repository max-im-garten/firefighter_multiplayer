"""Slim angular people, about six heads tall."""
from lp import *

SKIN = "#e8a57c"; SKIN2 = "#c9825c"; DARK = "#2a2230"; GLOVE = "#b9804c"; GLOVE_CUFF = "#4a302c"
BOOT = "#2c2830"; SOLE = "#17151b"; STRIPE = "#f4d35e"; SILVER = "#cfd6de"


def frame(fwd, up=UP):
    """columns: side (+X for a person looking to +Z), up, forward"""
    u = norm(up); f = V(fwd) - u * np.dot(V(fwd), u); f = norm(f); s = np.cross(u, f)
    return np.stack([s, u, f], 1)


def oct_ring(c, F, w, d, push=0.0):
    pts = [(1, 0.45), (0.55, 1), (-0.55, 1), (-1, 0.45), (-1, -0.5), (-0.55, -1), (0.55, -1), (1, -0.5)]
    return [V(c) + F @ V(x * w, 0, z * d + (push if z > 0.8 else 0)) for x, z in pts]


def torso(m, pel, neck, fwd, jacket, stripe=STRIPE, girth=1.0, hem=-0.24, belt=DARK):
    pel, neck = V(pel), V(neck); up = neck - pel; F = frame(fwd, up)
    prof = [(hem, .19, .135, 0), (0.02, .165, .12, 0), (0.14, .15, .11, 0), (0.21, .152, .112, 0),
            (0.42, .185, .13, .01), (0.55, .21, .145, .02), (0.64, .225, .15, .025), (0.80, .245, .145, .02),
            (0.93, .235, .12, 0), (1.03, .085, .08, 0)]
    cols = [jacket, jacket, belt, jacket, jacket, stripe, jacket, jacket, jacket]
    rings = [oct_ring(pel + up * t, F, w * girth, d * girth, p) for t, w, d, p in prof]
    m.loft(rings, cols)
    # hem stripe, zip, buckle, collar
    m.loft([oct_ring(pel + up * (hem + 0.03), F, .197 * girth, .142 * girth), oct_ring(pel + up * (hem + 0.1), F, .19 * girth, .137 * girth)], stripe, False)
    L = np.linalg.norm(up)
    zz = [pel + up * t + F[:, 2] * (d * girth + p + 0.006) for t, d, p in ((0.22, .112, 0), (0.42, .13, .01), (0.64, .15, .025), (0.80, .145, .02), (0.93, .12, 0))]
    for a, b in zip(zz, zz[1:]): m.seg(a, b, .011, col=DARK, n=4)
    m.box(pel + up * 0.175 + F[:, 2] * 0.125 * girth, (.07, .05, .03), F, "#e8c25a", .008)
    n0 = pel + up * 0.97
    for s in (-1, 1):
        m.hull([n0 + F @ V(s * a, b, c) for a, b, c in ((.015, -.06, .11), (.1, .0, .07), (.085, .11, .035), (.05, .085, .085), (.095, -.01, -.05), (.04, .1, -.07), (.03, -.02, .06))], jacket)


def head(m, c, fwd, up=UP, nose=1.0, eyes="dot", mouth="flat", brow=(0.0, 0.0), tache=None, skin=SKIN, k=1.12):
    F = frame(fwd, up); c = V(c)
    P = lambda *a: c + F @ V(a) * k
    pts = [P(0, -.135, .085), P(0, .12, .05)]
    for s in (-1, 1):
        pts += [P(s * .045, -.125, .075), P(s * .085, -.07, .01), P(s * .102, -.005, .065), P(s * .085, .052, .098), P(s * .075, .11, .035),
                P(s * .085, .07, -.085), P(s * .065, -.04, -.085), P(s * .04, -.08, .102), P(s * .1, .03, -.02)]
    m.hull(pts, skin, 0.04)
    m.hull([P(0, .045, .1), P(0, -.038, .1 + .072 * nose), P(-.028 * nose, -.048, .095), P(.028 * nose, -.048, .095), P(0, -.062, .09)], SKIN2, 0.05)
    for s in (-1, 1):
        if eyes == "dot": m.box(P(s * .043, .016, .107), (.02, .026, .012), F, DARK, .006)
        elif eyes == "wide":
            m.box(P(s * .045, .018, .103), (.045, .048, .014), F, "#f4efe4", .012, 0.02)
            m.box(P(s * .036, .014, .113), (.016, .02, .008), F, DARK, .004)
        elif eyes == "shut": m.box(P(s * .045, .016, .108), (.038, .008, .008), F @ rot(0, 0, -s * 8), DARK)
        h = brow[0 if s < 0 else 1]
        m.box(P(s * .045, .052 + h * 0.025, .112), (.058, .016, .02), F @ rot(0, 0, s * h * 18), DARK if tache is None else tache, .004)
        m.hull([P(s * .098, .04, -.01), P(s * .128, .035, -.035), P(s * .105, -.045, -.015), P(s * .095, -.01, .012)], SKIN2)
        if tache:
            m.hull([P(0, -.055, .12), P(s * .02, -.082, .122), P(s * .085, -.085, .09), P(s * .135, -.05, .055), P(s * .06, -.058, .11), P(s * .03, -.07, .09)], tache, 0.12)
    if mouth == "o":
        m.hull([P(0, -.072, .104), P(.03, -.096, .1), P(-.03, -.096, .1), P(0, -.122, .092), P(0, -.096, .085)], "#4a1c22")
    elif mouth == "grin":
        m.hull([P(-.05, -.072, .098), P(.05, -.072, .098), P(0, -.115, .095), P(0, -.085, .11), P(0, -.085, .08)], "#4a1c22")
        m.box(P(0, -.078, .105), (.055, .014, .01), F, "#f4efe4")
    elif mouth == "flat":
        m.box(P(0, -.092, .097), (.055, .009, .01), F @ rot(0, 0, 6), "#7a3b34")


def helmet(m, c, fwd, up, col, crest="#e8c25a", badge="#e8c25a", size=1.0):
    F = frame(fwd, up); c = V(c); k = size
    P = lambda x, y, z: c + F @ (V(x, y, z) * k)
    def ring(y, rx, rz, z=0.0, n=10): return [P(rx * math.sin(2 * math.pi * s / n), y, z + rz * math.cos(2 * math.pi * s / n)) for s in range(n)]
    m.loft([ring(.062, .138, .152), ring(.135, .128, .14, -.005), ring(.188, .085, .1, -.012), ring(.212, .02, .035, -.018)], col)
    # brim: short in front, long over the neck
    def brim(rx, zf, zb, yf, yb, n=10): return [P(rx * math.sin(2 * math.pi * s / n), yf if math.cos(2 * math.pi * s / n) > 0 else yf + (yb - yf) * -math.cos(2 * math.pi * s / n),
                                              math.cos(2 * math.pi * s / n) * (zf if math.cos(2 * math.pi * s / n) > 0 else zb)) for s in range(n)]
    m.loft([brim(.185, .215, .25, .052, -.035), brim(.14, .155, .16, .1, .06)], col, False)
    m.loft([brim(.13, .145, .15, .072, .04), brim(.185, .215, .25, .052, -.035)], "#4a2a30", False)
    # crest
    for a, b in (((0, .13, .15), (0, .235, .075)), ((0, .235, .075), (0, .25, -.05)), ((0, .25, -.05), (0, .16, -.155))):
        m.hull([P(a[0] - .018, a[1], a[2]), P(a[0] + .018, a[1], a[2]), P(b[0] - .018, b[1], b[2]), P(b[0] + .018, b[1], b[2]),
                P(a[0], a[1] - .06, a[2] * 0.9), P(b[0], b[1] - .06, b[2] * 0.9)], crest)
    m.hull([P(0, .18, .148), P(-.05, .122, .162), P(0, .07, .165), P(.05, .122, .162), P(0, .122, .178), P(0, .122, .13)], badge, 0.1)


def mitt(m, wrist, d, palm, col=GLOVE, k=1.0, spread=False):
    """a flat open glove: d = direction of the fingers, palm = normal of the palm"""
    d = norm(d); n = norm(V(palm) - d * np.dot(palm, d)); s = np.cross(d, n); w = V(wrist)
    P = lambda a, b, c: w + (s * a + n * b + d * c) * k
    m.seg(P(0, 0, -.06), P(0, 0, .01), .058 * k, .066 * k, GLOVE_CUFF, 6)
    m.hull([P(x * a, y, z) for x, y, z, a in ((-1, .03, 0, .045), (1, .03, 0, .045), (-1, -.03, 0, .045), (1, -.03, 0, .045), (-1, .022, .095, .065), (1, .022, .095, .065), (-1, -.022, .095, .065), (1, -.022, .095, .065))], col)
    for i, x in enumerate((-.045, -.015, .015, .045)):
        sp = x * (1.2 if spread else 0.2)
        m.seg(P(x, 0, .09), P(x + sp, .012, .15 - abs(x) * .3), .019 * k, .014 * k, col, 5)
    m.seg(P(.055, .0, .025), P(.11, .035, .085), .024 * k, .017 * k, col, 5)


def grip(m, c, axis, side, radius, col=GLOVE, k=1.0, angs=(0.55, 2.0, 3.45, 4.6)):
    """a fist around a bar. c = point on the bar's axis, axis = direction of the bar, side = direction from the bar to the wrist.
    Returns the wrist"""
    a = norm(axis); b = norm(V(side) - a * np.dot(side, a)); e = np.cross(a, b); c = V(c)
    P = lambda ang, r, h: c + (b * math.cos(ang) + e * math.sin(ang)) * r + a * h
    r = radius + .022 * k
    for i, h in enumerate((-.051, -.017, .017, .051)):
        h *= k
        for j, (x, y) in enumerate(zip(angs, angs[1:])):
            m.seg(P(x, r + (.012 if j == 0 else 0), h), P(y, r, h), .0165 * k, .0135 * k, col, 5)
    m.seg(P(-0.3, r + .005, -.055 * k), P(-1.35, r, -.01 * k), .026 * k, .02 * k, col, 5)
    m.seg(P(-1.35, r, -.01 * k), P(-2.1, r, .03 * k), .02 * k, .016 * k, col, 5)
    wrist = c + b * (r + .085 * k)
    m.hull([P(x, rr, h * k) for x, rr in ((-0.55, r - .012), (0.95, r - .008), (-0.35, r + .045), (0.6, r + .05)) for h in (-.062, .062)], col)
    m.seg(c + b * (r + .02), wrist, .052 * k, .056 * k, col, 7)
    m.seg(wrist - b * .012, wrist + b * .05, .06 * k, .068 * k, GLOVE_CUFF, 7)
    return wrist + b * .03


def arm(m, sh, el, wr, jacket, stripe=STRIPE, k=1.0):
    sh, el, wr = V(sh), V(el), V(wr)
    m.rock(sh, .098 * k, jacket, 12, (1, 1, 1), 0.06)
    m.seg(sh, el, .09 * k, .064 * k, jacket, 6, .08)
    m.rock(el, .068 * k, jacket, 9, (1, 1, 1), 0.06)
    d = wr - el
    m.seg(el, el + d * 0.66, .068 * k, .066 * k, jacket, 6, .06)
    m.seg(el + d * 0.66, el + d * 0.8, .07 * k, .068 * k, stripe, 6)
    m.seg(el + d * 0.8, wr, .068 * k, .07 * k, jacket, 6)


def leg(m, hip, kn, an, toe, pants, stripe=STRIPE, k=1.0):
    hip, kn, an = V(hip), V(kn), V(an)
    m.seg(hip, kn, .108 * k, .074 * k, pants, 6, .06)
    m.rock(kn, .078 * k, pants, 9, (1, 1, 1), 0.06)
    d = an - kn
    m.seg(kn, kn + d * 0.55, .08 * k, .082 * k, pants, 6, .05)
    m.seg(kn + d * 0.55, kn + d * 0.67, .086 * k, .086 * k, stripe, 6)
    m.seg(kn + d * 0.67, kn + d * 0.74, .082 * k, .084 * k, pants, 6)
    f = norm(V(toe[0], 0, toe[2])); s = np.cross(UP, f)
    m.seg(kn + d * 0.7, an, .09 * k, .072 * k, BOOT, 6)
    g = an - UP * .1
    def P(a, b, c): return g + (s * a + UP * b + f * c) * k
    m.hull([P(x, y, z) for x, y, z in ((-.07, .0, -.09), (.07, .0, -.09), (-.08, .0, .15), (.08, .0, .15), (-.035, .0, .215), (.035, .0, .215),
                                      (-.07, .14, -.085), (.07, .14, -.085), (-.065, .13, .06), (.065, .13, .06), (-.05, .065, .19), (.05, .065, .19))], BOOT)
    m.hull([P(x, y, z) for y in (-.025, .012) for x, z in ((-.078, -.1), (.078, -.1), (-.09, .15), (.09, .15), (-.04, .228), (.04, .228))], SOLE)


def belly_pants(m, pel, fwd, hipL, hipR, pants):
    F = frame(fwd); pel = V(pel)
    m.hull([pel + F @ V(x, y, z) for x, y, z in ((-.15, .05, .09), (.15, .05, .09), (-.15, .05, -.1), (.15, .05, -.1), (0, -.15, .05), (0, -.15, -.07))] + [V(hipL), V(hipR)], pants)


def tails(m, pel, fwd, col, lining, wind=(0, 0, 0), length=0.75, flare=0.5, a0=1.0, seg_n=10, top=0.16, w=.19, lift=0.0):
    """the long coat below the belt, open in front, blown by the wind. Both sides have their own colour"""
    F = frame(fwd); pel = V(pel); rows = 5; grid = []
    for i in range(rows + 1):
        t = i / rows; row = []
        for s in range(seg_n + 1):
            a = a0 + (2 * math.pi - 2 * a0) * s / seg_n
            r = 1 + flare * t * (1 + 0.28 * math.sin(s * 2.4 + 1))
            p = pel + F @ V(w * math.sin(a) * r, top - length * t, .14 * math.cos(a) * r)
            back = max(0, -math.cos(a)) * 0.75 + 0.25
            p = p + V(wind) * (t ** 1.6) * back + UP * (lift * t * t * back + 0.045 * t * math.sin(s * 3.1))
            p[1] = max(p[1], 0.04)
            row.append(p)
        grid.append(row)
    mid = F @ V(0, 0, .0)
    off = {id(p): norm(V((p - pel)[0], 0, (p - pel)[2])) * .008 for row in grid for p in row}
    for i in range(rows):
        for s in range(seg_n):
            a, b, c, d = grid[i][s], grid[i][s + 1], grid[i + 1][s + 1], grid[i + 1][s]
            cc = STRIPE if i == rows - 1 else col
            for tri in ((a, c, b), (a, d, c)):
                n = np.cross(tri[1] - tri[0], tri[2] - tri[0])
                if np.dot(n, sum(off[id(x)] for x in tri)) < 0: tri = tri[::-1]
                m.face([x + off[id(x)] for x in tri], cc); m.face([x - off[id(x)] for x in tri][::-1], lining)


def cape(m, pts_top, pts_bot, col, lining, hem, billow, rows=6, folds=.07):
    """from the shoulders (top: two points) down to a ragged hem that the wind has taken (bottom: two points)"""
    a, b = V(pts_top[0]), V(pts_top[1]); c, d = V(pts_bot[0]), V(pts_bot[1]); n = 8; g = []
    for i in range(rows + 1):
        v = i / rows; row = []
        for s in range(n + 1):
            u = s / n
            p = (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v + V(billow) * math.sin(math.pi * v)
            p = p + V(0, 0, folds * math.sin(u * 11 + v * 2) * v) + UP * (-.05 * math.sin(math.pi * u) * (1 - v) + (.07 if s % 2 else -.03) * (i == rows))
            row.append(p)
        g.append(row)
    for i in range(rows):
        for s in range(n):
            q = g[i][s], g[i][s + 1], g[i + 1][s + 1], g[i + 1][s]
            for tri in (((q[0], q[2], q[1]), (q[0], q[3], q[2])) if (i + s) % 2 else ((q[0], q[3], q[1]), (q[1], q[3], q[2]))):
                nn = norm(np.cross(tri[1] - tri[0], tri[2] - tri[0]))
                if nn[2] < 0: tri = tri[::-1]; nn = -nn
                m.face([x + V(0, 0, .007) for x in tri], hem if i == rows - 1 else col, .1)
                m.face([x - V(0, 0, .007) for x in tri][::-1], lining, .1)
