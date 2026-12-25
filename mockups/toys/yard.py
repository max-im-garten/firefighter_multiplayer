"""Truck, burning shed, house, trees, fence, hydrant and the giant things of the child's room"""
from dolls import *
def W(x, y, z): return np.array([x, -z, y], float)
rnd = np.random.RandomState(11)
CORAL, SKY, BLACK = "#dd6a45", "#6fa9b8", "#17161a"


def star(r, col, d=.02, n=5): return shape([(r * (1 if i % 2 == 0 else .45) * math.sin(i * math.pi / n), r * (1 if i % 2 == 0 else .45) * math.cos(i * math.pi / n), 0) for i in range(2 * n)], d, min(.008, d * .3), r=0, col=col)


# ---------------------------------------------------------------- truck
TPOS, TYAW = W(-7.3, 0, -9.4), 27
def tw(p): return np.array(Euler((0, 0, math.radians(TYAW))).to_matrix()) @ np.array(p, float) + TPOS
OUTLET = (1.13, .12, 1.18)


def side(outline, width, col, x=0, b=.05, **kw):
    """sawn from a side view: outline (y, z), thickness along x"""
    return shape(outline, width, b, col=col, **kw).at((x, 0, 0), (0, 0, 90))


def wheel(r=.74, w=.44):
    """turned disc, axis along +X, outer side at +"""
    p = [turn([(0, -w / 2), (r - .02, -w / 2, .05), (r, -w / 2 + .06, .03), (r, w / 2 - .06, .03), (r - .03, w / 2, .05), (r * .72, w / 2, .02), (r * .68, w / 2 - .06, .02), (r * .60, w / 2 - .06, .01), (r * .57, w / 2 - .02, .02), (.17, w / 2 + .03, .02), (.17, w / 2 + .0), (0, w / 2)], .02, 28, cols=None, col=BLACK)]
    q = p[0]; rr = np.hypot(q.v[:, 0], q.v[:, 1]); q.c[(rr < r * .705) & (q.v[:, 2] > 0)] = hexcol(MUST)
    p.append(turn([(0, 0), (.115, 0), (.115, w / 2 + .10, .03), (0, w / 2 + .10)], .02, 24, col=RAW, kind="raw")); p.append(turn([(.115, w / 2 + .01), (.19, w / 2 + .01, .015), (.185, w / 2 + .055, .015), (.115, w / 2 + .055)], .01, 28, col=RED))
    p += [turn([(0, 0), (.055, 0), (0, .002)], 0, 14, col="#5b2c0d").at((r * .40 * math.cos(a), r * .40 * math.sin(a), w / 2 + .012)) for a in np.arange(5) * 2 * math.pi / 5]
    return group(p, (0, 0, 0), (0, 90, 0))


def dog():
    """the driver. A wooden dog with a helmet"""
    c = "#f2ead9"; k = "#2a211d"; p = [turn([(0, 0), (.26, 0, .03), (.24, .3, .1), (.17, .62, .1), (.10, .70), (0, .72)], .03, 28, col=RED)]
    h, f = head(.25, c); H = [h, turn([(.13, -.05), (.125, .16, .07), (0, .20)], .03, 24, col=c).at((0, -.18, -.06), (98, 0, 0)), ball(.055, 14, col=k, kind="gloss").at((0, -.39, .0)), decal(oval(-.085, .06, .035, .045), f, k), decal(oval(.085, .06, .085, .09), f, k), decal(oval(.085, .06, .035, .045), f, "#fbf6ea", .005), decal(oval(.085, .055, .02, .028), f, k, .007), decal(oval(-.09, .07, .01, .012), f, "#ffffff", .006)]
    H += [ball(.13, 18, col=k).at(rot=np.diag([.42, .8, 1.35])).at((s * .27, .03, -.06), (0, s * -14, 0)) for s in (-1, 1)]; H.append(decal(band([(-.10, -.145), (-.03, -.175), (.03, -.175), (.10, -.145)], .012), lambda x, z: np.full_like(x, -.33), k)); H.append(sweep([(.03, -.30, -.15), (.035, -.345, -.19), (.035, -.35, -.25)], .034, 10, col="#d8574f"))
    H += helmet(.25, RED, shield="#f0c34a", mark=NAVY, crest=CREAM, brim=1.35); return p + group(H, (0, 0, .92), (0, 0, 22))


def make_truck():
    RING[0] = .45
    P = []; R = .74; F, B = -2.08, 1.72; Z = .74
    def arch(y): return [(y + .87 * math.cos(math.radians(a)), Z + .87 * math.sin(math.radians(a)), 0) for a in range(172, 7, -15)]
    P.append(box((1.5, 6.3, .30), .05, col=RAW, kind="raw", split=1.3).at((0, 0, .74)))
    # cab: block with wheel arch, four posts, roof
    cab = [(-3.18, .80, .06), (-3.18, 1.55, .22), (-3.02, 1.84, .16), (-.82, 1.84, .05), (-.82, .80, .05), *arch(F)[::-1]]; P.append(side(cab, 2.12, RED, split=.55))
    P += [dowel((s * .94, y, 1.80), (s * .92, y2, 2.72), .075, col=CREAM, seg=20) for s in (-1, 1) for y, y2 in ((-2.92, -2.80), (-.95, -.95))]
    P.append(shape([(-1.10, -1.14, .22), (1.10, -1.14, .22), (1.10, 1.14, .1), (-1.10, 1.14, .1)], .24, .07, col=RED, split=.55, grain="x").at((0, -1.90, 2.80), (-90, 0, 0)))
    P.append(shape([(-.98, 0, .02), (.98, 0, .02), (.98, .13, .02), (-.98, .13, .02)], .10, .03, col=CREAM).at((0, -2.93, 1.80)))
    P += group(dog(), (.42, -1.45, 1.36), (0, 0, 10), .95); P.append(sweep([(math.cos(a) * .22, math.sin(a) * .22, 0) for a in np.linspace(0, 2 * math.pi, 14)], .032, 10, 2, col=BLACK).at((.42, -2.32, 2.06), (62, 0, 0))); P.append(dowel((.42, -2.60, 1.8), (.42, -2.32, 2.05), .03, col=RAW, kind="raw"))
    P.append(box((1.75, .22, .95), .06, col=TEAL).at((0, -1.0, 2.1)))
    # rear block
    body_ = [(-.70, .80, .05), (-.70, 2.42, .10), (3.18, 2.42, .16), (3.18, .80, .06), *arch(B)[::-1]]; P.append(side(body_, 2.12, RED, split=.55))
    for s in (-1, 1):
        def on(parts, y, z, s=s): return group(parts, (s * 1.06, y, z), (0, 0, 90 * s))  # front (-Y) of the parts looks outwards
        P += on([box((3.9, .06, .15), .02, col=CREAM, split=.55)], 1.24, 1.69); P += on([box((2.3, .06, .15), .02, col=CREAM, split=.55)], -2.0, 1.69)
        for k in range(3):
            y = -.02 + k * 1.24; P += on([shape([(-.56, -.27, .04), (.56, -.27, .04), (.56, .27, .04), (-.56, .27, .04)], .07, .02, col=NAVY)], y, 2.09); P += on([dowel((-.49, -.04, z), (.49, -.04, z), .046, col=CREAM, seg=8) for z in np.linspace(-.18, .18, 5)], y, 2.09); P += on([ball(.045, 14, col="#d8a23c", kind="tin").at((0, -.10, -.20))], y, 2.09)
        # hose connections and valve
        for y in (OUTLET[1], ) if s > 0 else (.1,):
            P += on([turn([(.0, 0), (.24, 0, .02), (.23, .05, .02), (.15, .06, .01), (.13, .14, .02), (.0, .14)], .02, 32, col="#cfcabb", kind="tin").at((0, 0, 0), (90, 0, 0))], y, OUTLET[2]); q = [turn([(0, 0), (.13, 0, .02), (.13, .05, .02), (0, .05)], .02, 8, col=MUST).at((0, -.10, 0), (90, 0, 0)), dowel((0, 0, 0), (0, -.12, 0), .03, col=RAW, kind="raw")]; P += on(q, y + .46 * 1, OUTLET[2] + .18)
        # door: line, handle, star
        P += on([star(.125, "#f0c34a", .04)], -.975, 1.12); P += on([box((.20, .05, .05), .02, col="#d8a23c", kind="tin").at((0, -.03, 0))], -.975, 1.46)
        for y in (F, B): P += group(wheel(), (s * 1.02, y, Z), (0, 0, 0 if s > 0 else 180))
        # round fender lists above the wheels
        for y in (F, B): P.append(sweep([(s * 1.05, y + .92 * math.cos(math.radians(a)), Z + .92 * math.sin(math.radians(a))) for a in range(2, 180, 16)], .05, 10, 3, col=CREAM))
    P += [dowel((-1.0, y, Z), (1.0, y, Z), .10, col=RAW, kind="raw") for y in (F, B)]
    # front: eyes, grin, bumper, eyelet with string
    for s in (-1, 1):
        P.append(turn([(0, 0), (.27, 0, .03), (.27, .06, .03), (.20, .08), (0, .08)], .02, 32, col=CREAM).at((s * .66, -3.15, 1.36), (90, 0, 0))); P.append(turn([(.20, .05), (.19, .10, .06), (.10, .16, .06), (0, .175)], .04, 28, col="#ffd35a", kind="gloss").at((s * .66, -3.15, 1.36), (90, 0, 0)))
    g = [(-.44, .20, .05), (.44, .20, .05), (.36, -.06, .08), (.16, -.17, .1), (-.16, -.17, .1), (-.36, -.06, .08)]; P.append(shape(g, .06, .015, col=BLACK).at((0, -3.19, 1.18))); P += [dowel((x, -3.215, 1.18 + .18), (x, -3.215, 1.18 - .15 + abs(x) * .28), .032, col=CREAM, seg=12) for x in np.linspace(-.33, .33, 6)]
    P.append(shape([(-1.18, -.13, .12), (1.18, -.13, .12), (1.18, .13, .12), (-1.18, .13, .12)], .22, .06, col=CREAM, grain="x", split=.55).at((0, -3.26, .76)))
    P.append(sweep([(.07 * math.cos(a), 0, .07 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 12)], .018, 8, 2, col="#cfcabb", kind="tin").at((0, -3.44, .76), (0, 0, 90)))
    # roof: two blue lights, bell, ladder on a turntable
    for s in (-1, 1): P.append(turn([(0, 0), (.20, 0, .02), (.20, .07, .02), (0, .07)], .02, 28, col="#cfcabb", kind="tin").at((s * .76, -2.2, 2.91))); P.append(turn([(.155, .0), (.155, .16, .02), (.13, .28, .08), (0, .33)], .05, 28, col="#1f6fe0", kind="blue").at((s * .76, -2.2, 2.96)))
    bell = turn([(.17, 0, .01), (.165, .03, .01), (.11, .10, .04), (.09, .20, .05), (0, .24)], .02, 28, col="#d8a23c", kind="tin"); P += [bell.at((0, -3.02, 2.46)), dowel((0, -3.02, 2.69), (0, -2.85, 2.75), .025, col="#cfcabb", kind="tin"), ball(.035, 12, col="#cfcabb", kind="tin").at((0, -3.02, 2.45))]
    P.append(turn([(0, 0), (.82, 0, .03), (.82, .14, .03), (.55, .16, .02), (.55, .26, .02), (0, .26)], .02, 48, col=MUST, cols=[(.15, MUST), (9, RAW)]).at((0, 1.9, 2.42)))
    for s in (-1, 1): P.append(side([(1.45, 2.62, .05), (2.55, 2.62, .05), (2.35, 3.28, .14), (1.95, 3.28, .14)], .12, TEAL, s * .56, .025))
    a, b = np.array((0, 2.75, 3.02)), np.array((0, -3.75, 3.50)); u = (b - a) / np.linalg.norm(b - a); L = np.linalg.norm(b - a)
    lad = [box((.11, L, .19), .035, col=RAW, kind="raw", split=.5).at((s * .42, 0, 0)) for s in (-1, 1)] + [dowel((-.50, y, 0), (.50, y, 0), .045, col=RAW, kind="raw", seg=14) for y in np.arange(-L / 2 + .25, L / 2 - .1, .46)] + [turn([(0, 0), (.075, 0, .02), (.075, .06, .02), (0, .06)], .01, 16, col=RED).at((s * .47, y, 0), (0, 90 * s, 0)) for s in (-1, 1) for y in (-L / 2 + .25, L / 2 - .3)]
    P += group(lad, (a + b) / 2, (math.degrees(math.atan2(-u[2], -u[1])) , 0, 0)); P.append(dowel((-.66, 2.15, 3.07), (.66, 2.15, 3.07), .06, col=RAW, kind="raw"))
    # cord on a wooden reel at the back, a tin bucket on a peg
    group(P, (0, 0, 0), (0, 0, TYAW)); [p.at(TPOS) for p in P]
    e = tw((0, -3.5, .74)); P.append(sweep([e, e + tw((0, -.35, -.35)) - TPOS, W(-5.3, .05, -4.3), W(-5.2, .05, -3.0), W(-5.6, .05, -1.8), W(-5.2, .12, -.7)], .036, 10, 8, col="#e8dcc0", kind="cord")); P.append(ball(.22, 24, col=RED).at(W(-5.1, .22, -.5))); save("truck", P)


# ---------------------------------------------------------------- shed
def burn(p):
    """0 = fresh, 1 = charcoal. p in world of the model"""
    x, y, z = p[:, 0], p[:, 2], -p[:, 1]; d = np.minimum.reduce([np.maximum(0, z + 10.6) + np.maximum(0, -.3 - x) * .75 + .15 * np.maximum(0, y - 2) * (x < 0), np.maximum(0, 2.3 - x) + np.maximum(0, z + 7.6) * .8, np.maximum(0, .55 - x) + np.maximum(0, 3.1 - y) * 1.2])
    return np.clip(1.25 - d * .85, 0, 1)


def scorch(p):
    c = burn(p.v).max()
    if c <= 0 or p.kind not in ("paint", "raw"): return p
    p.kind = "burnt" if p.kind == "paint" else "burntraw"; p.split(.95); b = burn(p.v) ; n = .5 + .5 * np.sin(p.v[:, 0] * 5 + 1.3 * np.sin(p.v[:, 2] * 7)) * np.sin(p.v[:, 2] * 4 + p.v[:, 1] * 5); s = np.clip((b - .12 + .22 * (n - .5)) * 1.7, 0, 1)[:, None]; p.c = p.c * (1 - s) ** 1.5 + .002; return p


def make_shed():
    RING[0] = .5; P = []; pal = [CREAM, TEAL, MUST, LEAF, RAW, CORAL, SKY, CREAM]; H = .56; last = [None]
    def pick():
        c = pal[rnd.randint(len(pal))]
        while c == last[0]: c = pal[rnd.randint(len(pal))]
        last[0] = c; return c
    def row(a, b, y, offs, skip=()):
        """a, b = ends (x, z); blocks of different length with a little play"""
        a, b = np.array(a), np.array(b); L = np.linalg.norm(b - a); d = (b - a) / L; s = 0; k = 0; cuts = [0, *offs, L]
        for k in range(len(cuts) - 1):
            if k in skip: continue
            l = cuts[k + 1] - cuts[k]; m = a + d * (cuts[k] + l / 2) + rnd.uniform(-.018, .018, 2); c = pick(); yaw = math.degrees(math.atan2(-d[1], d[0]))
            P.append(box((l - .012, .5, H - .006), .035, col=c, kind="raw" if c == RAW else "paint", grain="x").at(W(m[0], y + H / 2, m[1]), (0, 0, yaw + rnd.uniform(-1.2, 1.2))))
    A, Bk = (-2.75, -6.95), (-2.75, -11.6)
    row(A, Bk, 0, (1.2, 2.5, 3.6)); row(A, Bk, H, (.7, )); P.pop(); 
    # window arch in the left wall, two rows high
    z0 = 2.0; w = 1.9; P.append(shape([(-w / 2, 0), (-.52, 0), *arc(.52, 180, 0, 14, (0, .38)), (.52, 0), (w / 2, 0), (w / 2, 2 * H - .01), (-w / 2, 2 * H - .01)], .5, .035, col=RED).at(W(-2.75, H, -6.95 - .7 - w / 2), (0, 0, 90))); P.append(box((4.65 - .7 - w - .012, .5, H - .006), .035, col=MUST).at(W(-2.75, H * 1.5, -11.6 + (4.65 - .7 - w) / 2), (0, 0, 90))); P.append(box((.69, .5, H - .006), .035, col=RAW, kind="raw").at(W(-2.75, H * 2.5, -7.3), (0, 0, 90))); P.append(box((4.65 - .7 - w - .012, .5, H - .006), .035, col=CREAM).at(W(-2.75, H * 2.5, -11.6 + (4.65 - .7 - w) / 2), (0, 0, 90)))
    row(A, Bk, 3 * H, (1.3, 2.4, 3.7)); row(A, Bk, 4 * H, (.8, 2.0, 3.2))
    P.append(turn([(0, 0), (.13, 0, .02), (.13, .3, .02), (.09, .34, .02), (.10, .42, .05), (0, .52)], .02, 24, col=CREAM).at(W(-2.75, H + .0, -8.3))); P.append(ball(.13, 18, col=RED).at(W(-2.75, H + .13, -8.75)))
    for k, (o, sk) in enumerate([((1.1, 2.6, 3.9), ()), ((.6, 1.9, 3.3, 4.6), ()), ((1.2, 2.5, 4.1), ()), ((.7, 2.2, 3.4, 4.4), (3,)), ((1.3, 2.7, 3.9), (2,))]): row((-2.5, -11.35), (2.5, -11.35), k * H, o, sk)
    for k, (o, sk) in enumerate([((1.3, 2.4, 3.6), ()), ((.8, 2.1, 3.3), ()), ((1.2, 2.6, 3.7), (2,)), ((.7, 1.9, 3.2), (1,)), ((1.1, 2.4, 3.6), (1, 2))]): row((2.75, -6.95), (2.75, -11.6), k * H, o, sk)
    for s in (-1, 1): P.append(turn([(0, 0), (.36, 0, .03), (.36, .18, .03), (.25, .20, .02), (.25, 1.0, .0), (.27, 1.02, .02), (.27, 1.14, .02), (.25, 1.16, 0), (.25, 2.42, .02), (.35, 2.46, .03), (.35, 2.62, .03), (0, 2.62)], .02, 32, col=RAW, cols=[(.19, RED), (2.44, CREAM if s < 0 else MUST), (9, RED)]).at(W(s * 2.72, 0, -6.72))) 
    P.append(box((6.2, .5, .20), .04, col=RAW, kind="raw").at(W(0, 2.72, -6.72))); 
    # gables: front with a round hole, back plain
    tri = [(-2.95, 0, .05), (2.95, 0, .05), (0, 1.52, .08)]; P.append(shape(tri, .34, .04, holes=[[(p[0], p[1], 0) for p in arc(.40, 0, 345, 23, (0, .56))]], col=MUST, grain="x").at(W(0, 2.825, -6.72)))
    P.append(shape(tri, .34, .04, col=TEAL, grain="x").at(W(0, 2.825, -11.35)))
    # roof: planks from the ridge to the eaves
    a = math.atan(.53); L = 3.55; n = 8
    for k in range(n):
        z = -6.45 - (k + .5) * 5.3 / n; c = RED if k % 2 else "#a92a20"; t = rnd.uniform(-.8, .8); P.append(box((L, 5.3 / n - .02, .15), .035, col=c, grain="x").at(W(-math.cos(a) * L / 2 + .05, 4.36 - math.sin(a) * L / 2 + .06, z), (0, -math.degrees(a) + t * .5, t)))
        l = [3.4, 3.5, 2.7, 1.5, 3.3, 1.1, 2.6, 3.2][k]
        if k in (3, 5): l0 = 0
        P.append(box((l, 5.3 / n - rnd.uniform(.02, .10), .14), .035, col=c, grain="x").at(W(math.cos(a) * l / 2 + .05, 4.36 - math.sin(a) * l / 2 + .04, z), (0, math.degrees(a) + rnd.uniform(-1.5, 1.5), rnd.uniform(-2, 2))))
    P.append(dowel(W(0, 4.46, -6.40), W(0, 4.46, -11.8), .13, col=CREAM, seg=20)); P.append(dowel(W(1.75, 3.30, -6.7), W(1.75, 3.30, -11.5), .09, col=RAW, kind="raw")); P.append(dowel(W(-1.75, 3.30, -6.7), W(-1.75, 3.30, -11.5), .09, col=RAW, kind="raw"))
    P = [scorch(p) for p in P]
    # fallen blocks
    for x, z, r, rr, c in ((1.9, -5.9, 24, 0, "char"), (2.9, -5.6, -35, 0, "char"), (1.2, -7.2, 60, 90, "char")): P.append(box((1.0, .5, .5), .04, col="#040404", kind="burnt", split=1.3).at(W(x, .25, z), (0, 0, r)))
    # inside: rocking horse that wants to leave, shelf with tins, crate, ball
    ho = [(-.62, .52, .1), (-.50, .92, .15), (-.10, .96, .2), (.16, .98, .1), (.34, 1.42, .1), (.42, 1.62, .03), (.50, 1.46, .05), (.84, 1.26, .08), (.80, 1.08, .08), (.56, 1.12, .05), (.50, .84, .1), (.56, .20, .04), (.36, .20, .04), (.24, .54, .1), (-.26, .54, .1), (-.42, .18, .04), (-.64, .18, .04)]
    h = [shape(ho, .17, .035, col=CREAM, grain="x")]; h += [shape([*arc(1.9, -118, -62, 12, (0, 1.98)), *arc(1.74, -62, -118, 12, (0, 1.98))], .09, .02, r=0, col=RED, grain="x").at((0, s * .24, 0)) for s in (-1, 1)] + [dowel((x, -.30, .19), (x, .30, .19), .04, col=RAW, kind="raw") for x in (-.52, .46)]
    h += [turn([(0, 0), (.055, 0), (0, .004)], 0, 16, col=c).at((.53, s * (.087 + q), 1.32), (90 if s < 0 else -90, 0, 0), k) for s in (-1, 1) for c, q, k in ((CREAM, 0, 1.5), (BLACK, .004, .7))] + [shape([(-.34, 0, .05), (.02, 0, .05), (.06, .12, .05), (-.36, .14, .05)], .30, .03, col=TEAL).at((0, 0, .90)), sweep([(-.52, 0, .84), (-.74, 0, .88), (-.86, 0, .66), (-.82, 0, .44)], lambda t: .075 * (1.1 - .6 * t), 10, col=GING, kind="cloth"), sweep([(.40, 0, 1.58), (.27, 0, 1.40), (.18, 0, 1.18), (.08, 0, 1.0)], .07, 10, col=GING, kind="cloth"), dowel((.44, -.2, 1.22), (.44, .2, 1.22), .035, col=RAW, kind="raw")]
    P += group(h, W(-1.25, 0, -7.6), (0, 0, -68), 1.05)
    s = [box((1.5, .45, .10), .025, col=RAW, kind="raw").at((0, 0, z)) for z in (.75, 1.45, 2.1)] + [box((.10, .45, 2.2), .025, col=RAW, kind="raw").at((x, 0, 1.1)) for x in (-.72, .72)]
    for x, z, r, hh, c in ((-.45, .80, .14, .34, TEAL), (-.08, .80, .11, .26, RED), (.32, .80, .16, .30, "#cfcabb"), (-.35, 1.50, .16, .38, MUST), (.10, 1.50, .12, .30, "#cfcabb"), (.42, 1.50, .13, .22, LEAF)): s.append(turn([(0, 0), (r, 0, .01), (r, hh, .01), (r * .9, hh, .005), (r * .9, hh - .02), (0, hh - .02)], .01, 24, col=c, kind="tin" if c == "#cfcabb" else "paint"))or s[-1].at((x, 0, z))
    P += [scorch(p) for p in group(s, W(-1.75, 0, -10.75), (0, 0, 0))]
    P += [scorch(p) for p in group([box((.9, .7, .13), .02, col=RAW, kind="raw").at((0, 0, .09 + k * .17)) for k in range(4)], W(.45, 0, -8.2), (0, 0, 12))]; P.append(turn([(0, 0), (.20, 0, .02), (.27, .42, .01), (.25, .42, .005), (.19, .03), (0, .03)], .01, 28, col="#cfcabb", kind="tin").at(W(.45, .70, -8.2))); save("shed", P)


# ---------------------------------------------------------------- house, trees, fence, hydrant
def make_house():
    RING[0] = .5; P = []; b = .06; D = 4.4
    def bl(x, y, w, h, c, d=D, z=0, **kw): P.append(box((w - .02, d, h - .01), b, col=c, kind="raw" if c == RAW else "paint", split=1.8, **kw).at((x, z, y + h / 2)))
    bl(0, 0, 7.4, .4, RAW, 5.2); bl(-2.75, .4, 1.5, 1.4, MUST); bl(-2.75, 1.8, 1.5, 1.4, CREAM); bl(2.75, .4, 1.5, 1.4, TEAL); bl(2.75, 1.8, 1.5, 1.4, MUST)
    def archb(x, y, w, h, r, up, c): P.append(shape([(-w / 2, 0), (-r, 0), *arc(r, 180, 0, 18, (0, up)), (r, 0), (w / 2, 0), (w / 2, h - .01), (-w / 2, h - .01)], D * .98, b, col=c, split=1.3).at((x, 0, y)))
    archb(0, .4, 2.6, 2.8, .8, 1.35, CORAL); P.append(shape([(-.76, 0), *arc(.76, 180, 0, 18, (0, 1.33)), (.76, 0)], .3, .04, col=NAVY).at((0, -1.4, .4))); P.append(ball(.09, 16, col="#d8a23c", kind="tin").at((.5, -1.6, 1.3)))
    for x in (-1.65, 1.65): P.append(turn([(0, 0), (.42, 0, .04), (.42, .25, .04), (.32, .28, .02), (.32, 2.5, .02), (.42, 2.54, .04), (.42, 2.8, .04), (0, 2.8)], .03, 32, col=CREAM, cols=[(.26, RED), (2.52, CREAM), (9, RED)]).at((x, -D / 2 - .1, .4)))
    bl(0, 3.2, 7.2, .35, RAW, 5.0)
    for x, c in ((-2.75, SKY), (2.75, SKY)):
        for y in (1.1, 2.5): P.append(box((.8, .1, .8), .03, col=CREAM).at((x, -D / 2 - .03, y))); P += [box((.31, .1, .31), .02, col="#8fc4d6", kind="gloss").at((x + a, -D / 2 - .06, y + c2_)) for a in (-.17, .17) for c2_ in (-.17, .17)]
    P.append(shape([(-3.9, 0, .1), (3.9, 0, .1), (0, 2.9, .15)], 5.0, .08, col=RED, grain="y", split=1.8).at((0, 0, 3.56))); P.append(shape([*arc(.75, 0, 180, 18), ], .16, .04, r=.05, col=CREAM).at((0, -2.52, 4.1))); P.append(shape([*arc(.55, 0, 180, 18), ], .16, .03, r=.05, col="#8fc4d6", kind="gloss").at((0, -2.56, 4.18)))
    P.append(turn([(0, 0), (.42, 0, .03), (.42, 1.7, .03), (.52, 1.72, .03), (.52, 1.95, .04), (0, 1.95)], .03, 28, col=TEAL, cols=[(1.71, TEAL), (9, CREAM)]).at((1.9, .4, 4.6)))
    T = [turn([(0, 0), (1.15, 0, .05), (1.15, 1.6, .05), (1.05, 1.62), (1.05, 3.2, .05), (1.2, 3.22, .05), (1.2, 3.6, .05), (0, 3.6)], .04, 40, col=SKY, cols=[(1.61, LEAF), (3.21, CREAM), (9, RAW)]), turn([(0, 3.6), (1.45, 3.6, .06), (.16, 5.7, .08), (.0, 5.75)], .05, 40, col=NAVY), ball(.24, 20, col=MUST).at((0, 0, 5.85))]; P += group(T, (4.6, .2, 0)); save("house", group(P, W(8.5, 0, -20), (0, 0, -20)), dist=1.6)


def tree(kind, h, c):
    r = h * .2; p = [turn([(0, 0), (r * .85, 0, .05), (r * .85, .16, .05), (r * .3, .22, .04), (r * .16, .26), (r * .16, h * .4)], .03, 32, col=RAW, kind="raw")]
    if kind == 0:
        for k in range(3): q = 1 - k * .24; z = h * (.24 + k * .22); p.append(turn([(0, z), (r * 1.5 * q, z, .10), (r * .30 * q, z + h * .34 * (1 - k * .05), .06), (0, z + h * .34)], .06, 40, col=c))
        p.append(ball(r * .16, 18, col=MUST).at((0, 0, h * 1.02)))
    elif kind == 1: p += [ball(h * .30, 40, col=c).at((0, 0, h * .62)), ball(h * .035, 14, col=RED).at((h * .19, -h * .22, h * .70)), ball(h * .035, 14, col=RED).at((-h * .14, -h * .26, h * .58)), ball(h * .035, 14, col=RED).at((.02, -h * .23, h * .82))]
    else: p.append(turn([(0, h * .30), (r * .9, h * .33, .2), (r * 1.25, h * .52, .5), (r * .7, h * .85, .4), (0, h)], .3, 36, col=c)); p.append(turn([(r * 1.17, h * .5), (r * 1.33, h * .5, .04), (r * 1.33, h * .54, .04), (r * 1.17, h * .54)], .03, 36, col=CREAM))
    return p


def duck(small):
    """pull-along duck on wheels, looks towards -Y"""
    c = MUST if small else CREAM; o = [(-.62, .30, .1), (.52, .30, .15), (.74, .62, .1), (.98, .86, .05), (.50, .92, .2), (.10, .82, .2), (-.18, .98, .15), (-.12, 1.22, .15), (-.24, 1.52, .16), (-.56, 1.54, .16), (-.68, 1.26, .12), (-.56, 1.02, .12), (-.66, .74, .15)]
    p = [shape(o, .34, .07, col=c, split=.5), shape([(-.62, 1.34, .04), (-.62, 1.16, .04), (-.96, 1.18, .05), (-.94, 1.27, .05)], .24, .04, col="#e2641f"), box((1.5, .5, .12), .04, col=RED).at((.05, 0, .27))]
    for s in (-1, 1):
        p += [turn([(0, 0), (.21, 0, .03), (.21, .12, .03), (0, .12)], .02, 24, col=TEAL).at((x, s * .32, .21), (90 * -s, 0, 0)) for x in (-.42, .52)] + [turn([(0, 0), (.055, 0, .01), (.05, .02, .01), (0, .02)], .01, 14, col=INK, kind="gloss").at((-.42, s * .165, 1.32), (90 * -s, 0, 0)), shape([(-.18, 0, .1), (.30, -.10, .1), (.46, .20, .08), (.0, .18, .1)], .06, .02, col=SKY).at((.18, s * .18, .56))]
    return group(p, rot=(0, 0, 90))


def sheep():
    p = [turn([(0, -.62), (.40, -.60, .25), (.46, 0, .3), (.40, .60, .25), (0, .62)], .2, 28, col=CREAM).at((0, 0, .92), (90, 0, 0))] + [dowel((x, y, 0), (x * .9, y, .7), .075, col=INK, seg=14) for x in (-.2, .2) for y in (-.35, .35)]
    h, f = head(.23, INK, egg=1.2); H = [h, ball(.17, 18, col=CREAM).at((0, .02, .22))] + [ball(.09, 12, col=INK).at(rot=np.diag([1.4, .5, .7])).at((s * .27, .04, .08), (0, s * 20, 0)) for s in (-1, 1)] + eyes(.23, f, x=.38, z=.12, rx=.24, rz=.26, look=(.2, .2), pupil=.42)
    return p + group(H, (0, -.72, 1.28), (8, 0, 12))


def make_green():
    RING[0] = .4; P = []; G1, G2, G3 = "#4f8a3f", "#7fae45", "#2f6b52"
    for x, z, k, h, c in ((-5.4, -14.2, 0, 6.6, G1), (-9.6, -16.5, 1, 6.4, G2), (-13.0, -12.0, 0, 7.4, G3), (4.6, -14.0, 2, 5.6, G2), (12.6, -14.5, 0, 6.8, G1), (3.0, -20.5, 1, 6.5, G1), (-1.8, -19.5, 0, 7.2, G3), (12.3, -8.0, 1, 5.0, G2), (-12.4, -4.0, 2, 5.2, G1), (-11.2, -7.6, 1, 4.4, G2)): P += group(tree(k, h, c), W(x, 0, z), (0, 0, rnd.uniform(-30, 30)))
    def fence(): return [box((2.3, .09, .16), .03, col=CREAM).at((0, .09, z)) for z in (.42, .92)] + [shape([(-.13, .06, .03), (.13, .06, .03), (.13, 1.16, .05), (0, 1.34, .06), (-.13, 1.16, .05)], .10, .025, col=CREAM).at((x, 0, 0)) for x in (-.92, -.46, 0, .46, .92)] + [box((.26, .8, .12), .03, col=RED).at((x, .05, .06)) for x in (-.92, .92)]
    LO[0] = True
    for x, z, a in [(-12.8 + k * 2.42, -13.0 - .25 * math.sin(k * 1.4), 4 * math.sin(k * 2)) for k in range(4)] + [(5.6 + k * 2.4, -11.4 + (.9 if k == 0 else 0) * 0, 5 * math.cos(k * 2)) for k in range(1)] + [(11.4, -11.2, -4)]: P += group(fence(), W(x, 0, z), (0, 0, a))
    f = group(fence(), (0, 0, 0)); P += group(f, W(8.6 + 2.6, .06, -5.2), (86, 0, 70))  # one lies on its back, as always
    LO[0] = False; hy = [turn([(0, 0), (.30, 0, .03), (.30, .10, .03), (.20, .13, .02), (.20, .66, .02), (.25, .69, .02), (.25, .77, .02), (.21, .80, .03), (.17, .94, .06), (.07, 1.0, .02), (.07, 1.07, .02), (0, 1.07)], .02, 36, col=RED, cols=[(.115, INK), (.675, RED), (.785, CREAM), (9, RED)])]
    for d in ((1, 0, 0), (-1, 0, 0), (0, -1, 0)): v = np.array(d, float); hy.append(turn([(.10, 0), (.10, .10, .01), (.125, .11, .015), (.125, .18, .015), (0, .18)], .01, 24, col="#d8a23c", kind="tin").at(v * .17 + (0, 0, .48), aim(v))); hy.append(dowel(v * .33 + (0, 0, .48), v * .40 + (0, 0, .48), .035, col=RED))
    P += group(hy, W(4.6, 0, -1.6), (0, 0, -25), 1.05)
    for x, z, k, a in ((-.4, 2.7, 1.0, 95), (-1.75, 2.95, .5, 88), (-2.65, 2.9, .5, 97), (-3.5, 3.1, .5, 80), (-4.9, 2.6, .5, 170)): P += group(duck(k < 1), W(x, 0, z), (0, 0, a), k)
    P += group(sheep(), W(6.6, 0, -8.6), (0, 0, -40)); P += group(sheep(), W(-9.4, 0, -.6), (0, 0, 35)); save("green", P, dist=1.0)


# ---------------------------------------------------------------- the room
def crayon(col, L=2.5, r=.17):
    q = np.array(hexcol(col)); return [turn([(0, 0), (r, 0, .02), (r, L * .86, .01), (r * .82, L * .865, .01), (r * .36, L - .02, .03), (0, L)], .02, 28, col=col, kind="wax"), turn([(r, L * .06), (r + .008, L * .06), (r + .008, L * .76), (r, L * .76)], 0, 28, col=q * .55 + hexcol(CREAM) * .45, kind="paper"), *[turn([(r, z), (r + .012, z), (r + .012, z + .05), (r, z + .05)], 0, 28, col=INK, kind="paper") for z in (L * .10, L * .70)]]


def lie(parts, x, z, yaw, r, y=0): return group(group(parts, (0, 0, 0), (90, 0, 0)), W(x, y + r, z), (0, 0, yaw))


def book(w, d, h, col, band_=MUST):
    p = [box((w, d, .16), .05, col=col, kind="cloth_flat", split=3.5).at((0, 0, .08)), box((w, d, .16), .05, col=col, kind="cloth_flat", split=3.5).at((0, 0, h - .08)), shape([(-.0, 0), (.0, 0), (.16, .1, .1), (.16, h - .1, .1), (0, h), (-.14, h, .1), (-.14, 0, .1)], d, .04, col=col, kind="cloth_flat", split=3.5).at((-w / 2, 0, 0)), box((w - .5, d - .4, h - .3), .02, col="#e9dcbc", kind="pages", split=3.5).at((.05, 0, h / 2))]
    return p + [box((.02, d * .96, .1), .005, col=band_, kind="paper").at((-w / 2 - .145, 0, z)) for z in (.3, h - .3)]


def teddy():
    f = lambda P: P * np.array((1, 1, 1))
    def fn(Q):
        P = np.abs(Q * np.array((1, 0, 0))) + Q * np.array((0, 1, 1)); d = s_egg(P, (0, 0, 2.3), (1.9, 1.7, 2.3)); d = uni(d, s_egg(P, (0, -.25, 5.6), (1.75, 1.55, 1.55)), .35); d = uni(d, s_ball(P, (1.35, .1, 6.95), .62), .15); d = cut(d, s_ball(P, (1.42, -.75, 7.0), .5), .1)
        d = uni(d, s_egg(P, (0, -1.6, 5.2), (.78, .72, .6)), .15); d = uni(d, s_limb(P, (1.65, -.1, 3.6), (2.35, -1.3, 2.0), .72, .62), .2); d = uni(d, s_limb(P, (1.0, -.9, .85), (1.7, -3.1, .8), .85, .78), .2); return uni(d, s_egg(P, (1.78, -3.6, 1.0), (.85, .5, 1.05)), .15)
    def cf(v):
        c = np.tile(hexcol("#b27a3f"), (len(v), 1)); a = np.abs(v[:, 0]); m = (np.linalg.norm((v - (0, -1.6, 5.2)) / (.86, .8, .68), axis=1) < 1.03) | ((v[:, 1] < -3.95) & (np.hypot(a - 1.78, v[:, 2] - 1.0) < .72)) | (np.linalg.norm(np.stack([a, v[:, 1], v[:, 2]], 1) - (1.42, -.75, 7.0), axis=1) < .56); c[m] = hexcol("#e3bf8a"); return c
    p = [carve(fn, (-3.2, -4.3, -.05), (3.2, 1.9, 7.8), .125, 9000, cf, kind="felt")]; p += [ball(.2, 18, col=BLACK, kind="gloss").at((s * .62, -1.62, 5.95)) for s in (-1, 1)] + [ball(.26, 18, col="#3b2114", kind="gloss").at(rot=np.diag([1.2, .7, .8])).at((0, -2.28, 5.45)), sweep([(0, -2.3, 5.2), (0, -2.30, 4.98), (-.25, -2.2, 4.85)], .035, 6, col=BLACK, kind="felt"), sweep([(0, -2.30, 4.98), (.25, -2.2, 4.85)], .035, 6, col=BLACK, kind="felt")]
    for s in (-1, 1): p.append(ball(.55, 22, col=RED, kind="felt").at(rot=np.diag([1.25, .45, .8])).at((s * .62, -1.62, 4.25), (0, s * 16, 0)))
    p.append(ball(.24, 16, col=RED, kind="felt").at((0, -1.78, 4.25))); return p


def make_things():
    RING[0] = .8; P = []; f = -.12
    P += lie(crayon("#2f63c0"), 6.6, .35, 62, .17); P += lie(crayon(LEAF), -11.2, -1.3, -35, .17); P += lie(crayon(CORAL), 10.2, -7.2, 120, .17); P += lie(crayon("#efb52c"), -14.6, -20.2, 50, .17, f)
    n = 24; b = turn([(3.0 * math.sin(math.pi * k / n), -3.0 * math.cos(math.pi * k / n), 0) for k in range(n + 1)], 0, 48, col=RED, kind="rubber"); a = np.degrees(np.arctan2(b.v[:, 1], b.v[:, 0])) // 45 % 4; z = np.abs(b.v[:, 2]) > 2.72; pal = [hexcol(c) for c in ("#cf3326", CREAM, "#2f6fb0", "#f0b52d")]
    # every segment its own colour: corners are doubled, so that the borders are sharp
    F = b.f; V = b.v[F].reshape(-1, 3); N = b.n[F].reshape(-1, 3); c = V.reshape(-1, 3, 3).mean(1); s = (np.degrees(np.arctan2(c[:, 1], c[:, 0])) // 45 % 4).astype(int); col = np.array(pal)[s]; col[np.abs(c[:, 2]) > 2.75] = hexcol(CREAM); P.append(Part(V, np.arange(len(V)).reshape(-1, 3), N, col=np.repeat(col, 3, 0), kind="gloss2").at(W(-17.5, 3.0 + f, -23.5), (25, 18, 40)))
    P += group(teddy(), W(18.5, f, -26.8), (0, 0, -24), 1.15)
    st = book(8.5, 6.2, 1.5, "#2c4f7c") + group(book(7.6, 5.6, 1.1, "#a63a2a", CREAM), (.2, .1, 1.5), (0, 0, 8)) + group(book(6.4, 5.0, 1.3, "#4c7f55"), (-.3, 0, 2.6), (0, 0, -6)); P += group(st, W(24.0, f, -14.5), (0, 0, 70))
    # sock, thrown away
    so = sweep([(0, 0, .55), (0, 1.6, .55), (.1, 3.0, .5), (.5, 4.0, .5), (1.6, 4.5, .5), (2.7, 4.6, .48), (3.1, 4.6, .42)], lambda t: (.95 if t < .5 else 1.05 if t < .68 else .95) * (1 if t < .93 else max(.12, (1 - ((t - .93) / .07) ** 2) ** .5)), 20, 6, flat_=.5, col="#d9d2c2", kind="cloth"); L = so.g[:, 2]; so.c[(L // .55) % 2 == 1] = hexcol("#c8453a"); so.c[L < .9] = hexcol("#e9e2d2"); so.c[L > 6.6] = hexcol("#2f6fb0"); P += group([so], W(-21.0, f, -10.5), (0, 0, -30), 1.1)
    # building blocks at the wall: the skyline of this town
    def blk(x, y, w, h, c, z=-25.0, d=2.4, yaw=0): P.append(box((w, d, h), .10, col=c, kind="raw" if c == RAW else "paint", split=1.7).at(W(x, y + h / 2 + f, z), (0, 0, yaw)))
    for x, y, w, h, c, yw in ((-9.5, 0, 2.6, 2.6, TEAL, 8), (-9.4, 2.6, 2.2, 2.2, MUST, -6), (-6.4, 0, 2.6, 2.6, RED, -7), (-6.5, 2.6, 2.4, 1.3, CREAM, 5), (-12.6, 0, 2.6, 1.4, CREAM, -12), (5.6, 0, 2.4, 2.4, MUST, 5), (5.4, 2.4, 2.4, 2.4, SKY, -8), (5.6, 4.8, 2.0, 2.0, RED, 9), (13.4, 0, 2.6, 2.6, LEAF, 14), (13.3, 2.6, 2.4, 1.4, RAW, -5)): blk(x, y, w, h, c, yaw=yw)
    P.append(turn([(0, 0), (1.3, 0, .08), (.1, 2.6, .1), (0, 2.65)], .08, 36, col=NAVY).at(W(-9.4, 4.8 + f, -25))); P.append(turn([(0, 0), (1.0, 0, .08), (1.0, 2.4, .08), (0, 2.4)], .08, 36, col=TEAL).at(W(-6.5, 3.9 + f, -25))); P.append(ball(1.0, 28, col=MUST).at(W(-6.5, 7.3 + f, -25))); P.append(shape([(-1.3, 0, .1), (1.3, 0, .1), (0, 2.0, .15)], 2.2, .09, col=CORAL, split=1.7).at(W(5.6, 6.8 + f, -25), (0, 0, 12)))
    P.append(shape([(-3.0, 0), (-1.5, 0), *arc(1.5, 180, 0, 20), (1.5, 0), (3.0, 0), *arc(3.0, 0, 180, 30)[1:-1]], 2.2, .09, r=.05, col=MUST, split=1.7).at(W(-.4, f, -26), (0, 0, 6)))
    save("things", P, dist=2.0)


def make_room():
    """skirting board, window with curtains, all white wood"""
    RING[0] = 2.0; P = []; w = "#efe9da"
    prof = [(0, 0), (.42, 0, .05), (.42, 1.7, .05), (.30, 1.82, .04), (.30, 2.1, .08), (.14, 2.35, .05), (0, 2.35)]
    def skirt(a, b, inward):
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); s = shape([(y, z, *(r or [0])) for y, z, *r in prof], L, .02, col=w, kind="white", split=12.0, grain="y"); d = (b - a) / L; M = np.stack([np.array(inward, float), d, (0, 0, 1.)], 1)
        if np.linalg.det(M) < 0: M[:, 1] *= -1
        P.append(s.at((a + b) / 2, M))
    skirt(W(-27, -.12, -31), W(30, -.12, -31), (0, -1, 0)); skirt(W(-27, -.12, -31), W(-27, -.12, 30), (1, 0, 0)); skirt(W(30, -.12, -31), W(30, -.12, 30), (-1, 0, 0))
    # window in the left wall: x = -27, z -27..-9, y 6..26
    z0, z1, y0, y1 = -27.0, -8.0, 6.0, 26.0; m = (z0 + z1) / 2; Lz = z1 - z0
    def bar(y, z, h, l, d=.6, t=.12): P.append(box((d, l, h), t, col=w, kind="white", split=12.0, grain="y" if l > h else "z").at(W(-27 + d / 2 - .1, y, z)))
    for y in (y0, y1): bar(y, m, 1.0, Lz + 1.6, 1.0)
    for z in (z0, z1): bar((y0 + y1) / 2, z, y1 - y0 + 1.0, 1.0, .9)
    bar((y0 + y1) / 2, m, y1 - y0, .9, .7)
    for y in (12.4, 19.2): bar(y, m, .45, Lz, .5)
    for z in (z0 + Lz * .25, z0 + Lz * .75): bar((y0 + y1) / 2, z, y1 - y0, .4, .5)
    bar(y0 - .6, m, .5, Lz + 3.4, 2.6)
    # curtains: folded sheets
    for zc, wd in ((z0 - .6, 4.2), (z1 + 1.2, 4.6)):
        n = 60; nz = 12; V = []; F = []
        for j in range(nz + 1):
            for i in range(n + 1): u = i / n; y = 3.2 + (27.6 - 3.2) * j / nz; pin = 1 - .30 * math.exp(-((y - 10) / 3.5) ** 2); V.append(W(-25.6 + .42 * math.sin(u * 44) * (1 + .3 * math.sin(j * .5 + u * 5)) + .1, y, zc + (u - .5) * wd * pin))
        for j in range(nz):
            for i in range(n): a = j * (n + 1) + i; F += [(a, a + 1, a + n + 2), (a, a + n + 2, a + n + 1)]
        c = Part(np.array(V), np.array(F), col="#c96a4a", kind="curtain"); P.append(c)
    P.append(dowel(W(-25.6, 27.8, z0 - 4), W(-25.6, 27.8, z1 + 5), .3, col=RAW, kind="raw"))
    # shoe on the skirting: a ball of wool would be too much; a pinned drawing instead, see world.gd
    P += [ball(.32, 18, col=RED, kind="gloss").at(W(x, 16.45 - (x + 23.0) * .07, -30.6)) for x in (-23.0, -16.0)]
    save("room", P, dist=2.5, rays=32)


ALL = dict(truck=make_truck, shed=make_shed, house=make_house, green=make_green, things=make_things, room=make_room)
