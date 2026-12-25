"""Ground, shed, chalet, trees, fence, mountains."""
from lp import *

GRASS = ["#b08f3e", "#a09240", "#c29a44", "#8f8a42", "#b9823a"]
ROCK = ["#8d8292", "#7b7186", "#9b8f98"]
WOOD = ["#b9783f", "#a96a38", "#c4864a", "#9c6134"]
CHAR = ["#2a2228", "#1f1a20", "#3a2c2e", "#241c22"]
PINE = ["#3f735a", "#4d8260", "#376a60", "#5a8658"]
BIRCH = ["#e8952c", "#f2b134", "#d9701f", "#eda02a"]
STONE = ["#8f8790", "#a69a98", "#7d7684", "#b0a19a"]
pick = lambda l: l[rng.randint(len(l))]


def sm(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)


def streamx(z):
    return 7.3 + 0.9 * math.sin(z * 0.33 + 0.6) + max(0, -z - 12) * 0.55


def height(x, z):
    h = 0.0
    # terraces behind and to the left, leaving the house on its own step
    back = sm(14.6, 15.8, -z + 0.9 * math.sin(x * .45) - max(0, x - 1) * 1.6)
    h += back * 0.9
    h += sm(25.0, 26.4, -z + 1.6 * math.sin(x * .23 + 2)) * 1.3
    h += sm(39, 42, -z + 2 * math.sin(x * .13)) * 1.8
    h += sm(13.0, 14.0, -x + 0.8 * math.sin(z * .4)) * 0.8
    h += sm(21, 23, -x + 1.5 * math.sin(z * .2)) * 1.2
    h += sm(16.5, 18.0, x + 0.9 * math.sin(z * .5)) * 1.0
    h += sm(27, 30, x) * 1.6
    # flat pad for the chalet
    pad = 1 - sm(4.6, 6.2, math.hypot(x - 8.8, (z + 20) * 1.15))
    h = h * (1 - pad) + 0.35 * pad
    d = abs(x - streamx(z))
    h = h * sm(0.8, 2.4, d) - 0.45 * (1 - sm(0.55, 1.25, d))
    return h


def seg_dist(p, a, b):
    a, b, p = V(a), V(b), V(p); t = min(1, max(0, np.dot(p - a, b - a) / np.dot(b - a, b - a))); return np.linalg.norm(p - a - (b - a) * t)


ROAD = [((-9, -3), (-3.5, -3.2)), ((-3.5, -3.2), (0, -5.5)), ((0, -5.5), (0, -9)), ((-3.5, -3.2), (0.5, 1.5)), ((0.5, 1.5), (3, 9)), ((3, 9), (4, 18))]


def axis(lo, a, b, hi, fine, coarse):
    out = [lo]
    while out[-1] < hi:
        x = out[-1]; s = fine if a <= x < b else min(coarse, fine + 0.14 * max(a - x, x - b, 0))
        out.append(x + s)
    return out


def ground():
    g = M()
    xs = axis(-48, -11, 12, 48, .62, 2.4); zs = axis(-80, -16, 5, 20, .62, 2.6)
    P = []
    for i, z in enumerate(zs):
        row = []
        for j, x in enumerate(xs):
            sx = (xs[min(j + 1, len(xs) - 1)] - x) or .6; sz = (zs[min(i + 1, len(zs) - 1)] - z) or .6
            jx = rng.uniform(-.28, .28) * sx + (0.5 * sx if i % 2 else 0); jz = rng.uniform(-.25, .25) * sz
            X, Z = x + jx, z + jz
            y = height(X, Z)
            near = sm(6, 14, math.hypot(X, Z + 6))
            y += rng.uniform(-.09, .11) * near + rng.uniform(-.006, .006)
            row.append(V(X, y, Z))
        P.append(row)
    for i in range(len(zs) - 1):
        for j in range(len(xs) - 1):
            a, b, c, d = P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j]
            tris = ((a, d, b), (b, d, c)) if i % 2 == 0 else ((a, d, c), (a, c, b))
            for t in tris:
                t = list(t)
                n = np.cross(t[1] - t[0], t[2] - t[0])
                if n[1] < 0: t = t[::-1]; n = -n
                n = norm(n); m = sum(t) / 3; x, y, z = m
                k = noise3(V([[x, 0, z]]), 0.28, 2)[0]
                col = GRASS[int(min(4, max(0, (k - .2) * 7.5)))]
                road = min(seg_dist((x, z), a_, b_) for a_, b_ in ROAD) + (k - .5) * 1.6
                if road < 1.25: col = pick(["#b48a62", "#a98260", "#bd946a"])
                elif road < 1.7: col = pick(["#a68a50", "#b48a62"])
                if -3.4 < x < 3.4 and -12 < z < -6.3: col = pick(["#6e5560", "#5e4a52", "#7a5e60"])
                d = abs(x - streamx(z))
                if d < 1.45 + k * .4: col = pick(["#a89c94", "#8d8290", "#bba994"])
                if n[1] < 0.8: col = pick(ROCK)
                g.face(t, col, 0.045)
    # water of the stream
    zz = np.arange(-60, 20, 0.7)
    rows = [[V(streamx(z) + s * .95 + rng.uniform(-.14, .14), -.2 + rng.uniform(-.035, .035), z + rng.uniform(-.2, .2)) for s in (-1, -.35, .35, 1)] for z in zz]
    for i in range(len(zz) - 1):
        for k in range(3):
            a, b, c, d = rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]
            for t in ((a, d, b), (b, d, c)):
                t = list(t)
                if np.cross(t[1] - t[0], t[2] - t[0])[1] < 0: t = t[::-1]
                g.face(t, pick(["#4d7fa0", "#5b93ab", "#47709a", "#6aa3b4"]) if rng.rand() > .025 else "#b9d8dc", 0.08)
    export({"ground": g}, "out/ground.glb", ao=False)


# ---------------------------------------------------------------- things
def plank(m, a, b, w, t, up, col, ch=.012):
    a, b = V(a), V(b); d = b - a; z = norm(d); y = norm(V(up) - z * np.dot(up, z)); x = np.cross(y, z)
    m.box((a + b) / 2, (w, t, np.linalg.norm(d)), np.stack([x, y, z], 1), col, ch, 0.09)


def shed(m):
    # back wall: upright boards, up to the gable
    x = -3.0
    while x < 2.95:
        w = min(.3, 3.0 - x)
        burnt = x > -0.9
        top = 2.8 + (1.55 * (1 - abs(x + w / 2) / 3.0))
        col = pick(CHAR) if burnt else pick(WOOD)
        if -1.3 < x <= -0.9: col = pick(["#6e4a36", "#5a3c30"])
        if burnt and rng.rand() < .2: top -= rng.uniform(.2, .8)
        xx = x + w / 2
        m.hull([V(xx + s * (w / 2 - .012), y, -11.45 + z) for s in (-1, 1) for y, z in ((0, 0), (0, .12), (top - (.1 if s * xx > 0 else 0), 0), (top - (.1 if s * xx > 0 else 0), .12))], col, .09)
        x += w
    # side walls
    for s in (-1, 1):
        z = -11.45
        while z < -6.6:
            w = min(.34, -6.55 - z)
            col = pick(CHAR) if s > 0 else (pick(WOOD) if z > -10.6 else pick(["#8a5a3a", "#74493a"]))
            h = 2.75 if not (s > 0 and rng.rand() < .2) else rng.uniform(2.0, 2.6)
            m.box((s * 2.92, h / 2, z + w / 2), (.1, h, w - .025), None, col, .012, .1)
            z += w
    # chunky frame
    for x, z in ((-2.93, -6.6), (2.93, -6.6), (-2.93, -11.4), (2.93, -11.4)):
        burnt = x > 0
        m.box((x, 1.42, z), (.3, 2.84, .3), None, "#33272a" if burnt else "#7c4a2a", .05)
        m.box((x, .1, z), (.46, .2, .46), rot(rng.uniform(-8, 8)), pick(STONE), .07)
    for x in (-2.93, 2.93):
        plank(m, (x, 2.84, -6.35), (x, 2.84, -11.65), .26, .24, UP, "#33272a" if x > 0 else "#7c4a2a", .04)
    plank(m, (-3.2, 2.88, -6.58), (0.2, 2.88, -6.58), .24, .28, UP, "#8a5430", .045)
    plank(m, (0.2, 2.88, -6.58), (3.2, 2.88, -6.58), .24, .28, UP, "#4a302c", .045)
    for s in (-1, 1):
        plank(m, (s * 2.82, 1.95, -6.6), (s * 2.05, 2.76, -6.6), .16, .16, (0, 0, 1), "#33272a" if s > 0 else "#7c4a2a", .03)
    plank(m, (0, 2.9, -6.6), (0, 4.3, -6.6), .16, .18, (0, 0, 1), "#6a3e28", .03)
    plank(m, (0, 2.8, -11.4), (0, 4.4, -11.4), .16, .12, (0, 0, 1), "#33272a", .03)
    # roof: rafters and shingles
    def roof(s, x, z, lift=0.0): return V(s * x, 4.42 - x * (4.42 - 2.86) / 3.05 + lift, z)
    for s in (-1, 1):
        for z in (-6.45, -8.1, -9.75, -11.5):
            plank(m, roof(s, 0, z, -.08), roof(s, 3.4, z, -.08), .15, .17, UP, "#33272a" if s > 0 else "#8a5430", .025)
        for r in range(8):
            x0 = 3.55 - r * .45; x1 = max(0.0, x0 - .56)
            z = -11.8
            while z < -6.2:
                w = min(rng.uniform(.32, .5), -6.15 - z)
                burnt = s > 0
                hole = burnt and r in range(1, 7) and rng.rand() < .34 and -11.0 < z < -6.9
                if not hole:
                    col = pick(CHAR) if burnt else pick(["#7d4a4e", "#8e5648", "#6e3f4a", "#955f46"])
                    if burnt and rng.rand() < .07: col = "#e8622a"
                    plank(m, roof(s, x0, z + w / 2, .06 + rng.uniform(0, .03)), roof(s, x1, z + w / 2, .1), w - .025, .045, (s * .46, .89, 0), col, .008)
                z += w
    for z in (-6.2, -11.75):
        for s in (-1, 1):
            plank(m, roof(s, 0, z, .14), roof(s, 3.6, z, .1), .09, .24, UP, "#3a2a2c" if s > 0 else "#b06c3c", .02)
    plank(m, (0, 4.52, -11.85), (0, 4.52, -6.15), .24, .14, UP, "#4a2e30", .03)
    # antlers over the door
    c = V(0, 3.55, -6.48)
    m.hull([c + V(x, y, z) for x, y in ((-.2, .12), (.2, .12), (.14, -.16), (0, -.25), (-.14, -.16)) for z in (0, .06)], "#d8a866")
    m.hull([c + V(x, y, z) for x, y, z in ((-.07, .06, .08), (.07, .06, .08), (0, -.14, .15), (0, .0, .16))], "#efe2c6")
    for s in (-1, 1):
        m.path([c + V(s * .05, .05, .1), c + V(s * .25, .2, .12), c + V(s * .48, .25, .1), c + V(s * .58, .42, .1)], .022, "#efe2c6", 4)
        m.path([c + V(s * .28, .21, .12), c + V(s * .3, .4, .12)], .018, "#efe2c6", 4)
    # inside, left: shelf with jars, crates, skis, a bicycle, a barrel
    for y in (1.15, 1.8):
        plank(m, (-2.72, y, -10.5), (-2.72, y, -8.6), .34, .06, UP, "#c4864a")
        z = -10.35
        while z < -8.7:
            h = rng.uniform(.16, .34)
            m.seg((-2.72, y + .03, z), (-2.72, y + .03 + h, z), .09, .08, pick(["#c8553a", "#4a8a86", "#e0b040", "#7a5a9a", "#b8b0a0"]), 7)
            z += rng.uniform(.24, .34)
    def crate(c, s, yaw):
        R = rot(yaw)
        m.box(c, (s, s, s), R, "#c08a4a", .03, .1)
        for dy in (-s * .36, s * .36): m.box(V(c) + V(0, dy, 0), (s + .04, s * .16, s + .04), R, "#8a5a32", .012)
    crate((-2.35, .32, -7.25), .62, 12); crate((-2.42, .82, -7.3), .42, -16)
    m.seg((-2.3, 0, -10.8), (-2.3, .5, -10.8), .34, .4, "#9a6238", 10); m.seg((-2.3, .5, -10.8), (-2.3, 1.0, -10.8), .4, .33, "#8a5430", 10)
    for y in (.12, .5, .88): m.seg((-2.3, y, -10.8), (-2.3, y + .06, -10.8), .41 if y == .5 else .37, .41 if y == .5 else .37, "#4a4450", 10)
    for dx, col in ((0, "#c8372e"), (.22, "#2f6f8f")):
        plank(m, (-1.55 + dx, 0, -11.0), (-1.62 + dx, 1.9, -11.28), .1, .035, (0, 0, 1), col)
        plank(m, (-1.62 + dx, 1.9, -11.28), (-1.625 + dx, 2.08, -11.22), .09, .03, (0, 0, 1), col)
    # bicycle against the left wall
    def wheel(c):
        pts = [V(c) + V(0, .34 * math.sin(a), .34 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 13)]
        m.path(pts, .03, "#2b2a36", 4)
        for a in np.linspace(0, math.pi, 4)[:-1]:
            d = V(0, math.sin(a), math.cos(a)) * .32; m.path([V(c) - d, V(c) + d], .006, "#c0c8d0", 3)
    bx = -1.95
    wheel((bx, .36, -8.0)); wheel((bx, .36, -9.1))
    F = V(bx, .36, -8.0); R_ = V(bx, .36, -9.1); seat = V(bx, .9, -8.8); head_ = V(bx, .92, -8.2); bb = V(bx, .34, -8.55)
    for a, b in ((R_, seat), (R_, bb), (bb, seat), (bb, head_), (seat, head_), (F, head_)):
        m.path([a, b], .022, "#3f9a7a", 5)
    m.path([head_, head_ + V(0, .14, 0)], .018, "#c0c8d0", 4); m.path([head_ + V(-.22, .14, 0), head_ + V(.22, .14, 0)], .018, "#c0c8d0", 4)
    m.box(seat + V(0, .07, 0), (.09, .06, .24), None, "#4a2e2a", .02)
    # a ladder lying crooked against the burnt wall, and fallen beams
    plank(m, (1.0, .05, -8.3), (2.7, 1.5, -9.4), .14, .14, UP, "#2a2024", .02)
    plank(m, (.5, .06, -9.9), (2.2, .1, -8.7), .16, .12, UP, "#33262a", .02)


def chalet(m):
    b = M()
    # stone foot
    for row in range(4):
        y = .17 + row * .34
        for side, (a, c) in enumerate((((-3.4, 2.4), (3.4, 2.4)), ((3.4, 2.4), (3.4, -2.4)), ((-3.4, -2.4), (-3.4, 2.4)), ((3.4, -2.4), (-3.4, -2.4)))):
            a, c = V(a[0], 0, a[1]), V(c[0], 0, c[1]); L = np.linalg.norm(c - a); d = (c - a) / L; t = -.2 if row % 2 else 0
            while t < L - .1:
                w = rng.uniform(.45, .85); w = min(w, L - t)
                p = a + d * (t + w / 2) + UP * y
                b.box(p, (w - .04, .32, .34), rot(math.degrees(math.atan2(-d[2], d[0]))), pick(STONE), .09, .12)
                t += w
    b.box((0, .7, 0), (6.6, 1.36, 4.6), None, "#5a5060", 0)
    # wooden storey: boards
    y = 1.4
    while y < 3.75:
        b.box((0, y + .14, 0), (6.7, .27, 4.7), None, pick(WOOD), .03, .1); y += .28
    for x in (-3.36, 3.36):
        for z in (-2.36, 2.36): b.box((x, 2.6, z), (.26, 2.45, .26), None, "#6a3e28", .04)
    # gable
    for i in range(14):
        x = -3.2 + i * .47
        t = 3.75 + 2.15 * (1 - abs(x + .22) / 3.45)
        b.hull([V(x + dx, yy, z) for dx in (.01, .45) for yy, z in ((3.7, 2.3), (3.7, 2.1), (t - (dx * .62 if x > -.2 else (.45 - dx) * .62), 2.3), (t - (dx * .62 if x > -.2 else (.45 - dx) * .62), 2.1))], pick(["#8a5232", "#7c482c", "#945a36"]), .09)
    b.hull([V(x, y, z) for x, y in ((-3.3, 3.75), (3.3, 3.75), (0, 5.85)) for z in (-2.3, 2.05)], "#7c482c")
    # roof
    def rp(s, x, z, l=0.0): return V(s * x, 6.2 - x * .62 + l, z)
    for s in (-1, 1):
        for r in range(9):
            x0 = 4.35 - r * .5; x1 = max(0, x0 - .62); z = -3.0
            while z < 3.4:
                w = min(rng.uniform(.4, .7), 3.45 - z)
                plank(b, rp(s, x0, z + w / 2, .02 + rng.uniform(0, .03)), rp(s, x1, z + w / 2, .09), w - .02, .08, (s * .5, .86, 0), pick(["#6d4658", "#7d5060", "#5f3e54", "#885660"]))
                z += w
        plank(b, rp(s, 0, 3.42, .05), rp(s, 4.4, 3.42, -.01), .1, .26, UP, "#e0c9a0", .03)
    plank(b, (0, 6.3, -3.05), (0, 6.3, 3.5), .28, .18, UP, "#4a2e3a", .04)
    def window(x, y, z, w=.8, h=.9):
        b.box((x, y, z), (w + .14, h + .14, .08), None, "#efe2c6", .02)
        b.box((x, y, z + .045), (w, h, .02), None, "#ffd27a", 0, .12, 1)
        b.box((x, y, z + .06), (.05, h, .02), None, "#efe2c6"); b.box((x, y, z + .06), (w, .05, .02), None, "#efe2c6")
        for s in (-1, 1):
            b.box((x + s * (w / 2 + .27), y, z + .02), (.38, h + .08, .06), None, "#3f7a62", .015)
        b.box((x, y - h / 2 - .14, z + .12), (w + .2, .17, .24), None, "#8a5430", .025)
        for i in range(9):
            b.rock((x - w / 2 + i * w / 8, y - h / 2 - .02 + rng.uniform(-.02, .04), z + .16), .085, pick(["#d23c34", "#d23c34", "#e8663a", "#4f8a44"]), 7)
    window(-1.75, 2.6, 2.36); window(1.75, 2.6, 2.36); window(0, 4.45, 2.32, .7, .75)
    b.box((0, 2.35, 2.37), (.95, 1.75, .08), None, "#5a3426", .03); b.box((.3, 2.3, 2.43), (.08, .08, .05), None, "#e8c25a", .015)
    # balcony
    b.box((0, 1.46, 2.9), (7.2, .16, 1.1), None, "#8a5430", .03)
    for i in range(29):
        x = -3.5 + i * .25
        if abs(x) > .55: b.box((x, 1.95, 3.37), (.13, .8, .07), None, pick(WOOD), .025)
    for x in (-3.55, -.62, .62, 3.55):
        b.box((x, 1.6, 3.38), (.2, 2.1 if abs(x) > 1 else 1.5, .2), None, "#6a3e28", .04)
    for a, c in ((-3.6, -.6), (.6, 3.6)): b.box(((a + c) / 2, 2.4, 3.38), (c - a, .13, .18), None, "#6a3e28", .03)
    for x in (-3.4, -.6, .6, 3.4):
        plank(b, (x, .9, 2.55), (x, 1.4, 3.2), .14, .14, UP, "#6a3e28", .02)
    for i in range(5): b.box((0, 1.38 - i * .28, 3.55 + i * .27), (1.15, .12, .34), None, pick(STONE), .03)
    # chimney
    for i in range(6): b.box((-1.9, 4.7 + i * .3, -.6), (.75 - (i % 2) * .03, .28, .75), rot(rng.uniform(-3, 3)), pick(STONE), .06)
    b.box((-1.9, 6.55, -.6), (.95, .12, .95), None, "#5a5060", .03)
    m.add(b, rot(-16), (8.9, height(8.9, -20), -20))


def pine(m, p, h, sides=8, tiers=5, j=1.0):
    p = V(p); r = h * .24
    m.seg(p, p + UP * h * .25, h * .035, h * .03, "#5e3c30", 5)
    col = pick(PINE); ph = rng.uniform(0, 6)
    for i in range(tiers):
        t = i / tiers
        y0 = h * (.14 + .72 * t); y1 = y0 + h * (.34 - .1 * t); rr = r * (1 - t * .72)
        ring = [p + V(rr * (1 + rng.uniform(-.16, .2)) * math.cos(ph + i * .7 + 2 * math.pi * s / sides), y0 + (-.035 * h if s % 2 else .02 * h) * j,
                      rr * (1 + rng.uniform(-.16, .2)) * math.sin(ph + i * .7 + 2 * math.pi * s / sides)) for s in range(sides)]
        tip = p + V(rng.uniform(-.02, .02) * h, min(y1, h), rng.uniform(-.02, .02) * h); under = p + V(0, y0 + h * .05, 0)
        for s in range(sides):
            a, b = ring[s], ring[(s + 1) % sides]
            m.face([a, tip, b], col, .12); m.face([a, b, under], "#213c40", .08)


def birch(m, p, h):
    p = V(p)
    lean = V(rng.uniform(-.3, .3), 0, rng.uniform(-.2, .2))
    pts = [p, p + UP * h * .3 + lean * .3, p + UP * h * .55 + lean * .5, p + UP * h * .8 + lean]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]; r0 = .14 - i * .03
        for k in range(3):
            u, w = a + (b - a) * k / 3, a + (b - a) * (k + 1) / 3
            m.seg(u, u + (w - u) * .83, r0, r0 * .93, "#e9e2d8", 6)
            m.seg(u + (w - u) * .83, w, r0 * .93, r0 * .9, "#3a3038" if rng.rand() < .7 else "#e9e2d8", 6)
    col = pick(BIRCH)
    for dx, dy, dz, r in ((0, .86, 0, .2), (-.14, .68, .04, .15), (.15, .72, -.05, .14), (.03, 1.02, .02, .13), (.12, .56, .08, .09)):
        c = p + lean * dy + V(dx * h, dy * h, dz * h)
        # crumpled paper ball
        d = rng.normal(size=(22, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
        m.hull(c + d * rng.uniform(.82, 1.12, (22, 1)) * r * h * V(1, 1.05, 1), col if rng.rand() < .7 else pick(BIRCH), .13)
        if dy < .75: m.path([pts[1] if dy < .65 else pts[2], c], .035, "#e9e2d8", 4)
    for _ in range(40):
        a = rng.uniform(0, 6.28); r = rng.uniform(.2, .45) * h
        q = p + V(math.cos(a) * r, 0, math.sin(a) * r); q[1] = height(q[0], q[2]) + .025
        a2 = rng.uniform(0, 6.28)
        m.face([q + V(math.cos(a2), 0, math.sin(a2)) * .09, q + V(math.cos(a2 - 2), .02, math.sin(a2 - 2)) * .06, q + V(math.cos(a2 + 2), 0, math.sin(a2 + 2)) * .06], col, .15)


def fence(m, pts):
    for a, b in zip(pts, pts[1:]):
        a, b = V(a[0], 0, a[1]), V(b[0], 0, b[1]); L = np.linalg.norm(b - a); n = max(1, int(round(L / 1.5)))
        P = [a + (b - a) * i / n for i in range(n + 1)]
        for p in P: p[1] = height(p[0], p[2])
        for p in P:
            t = p + UP * 1.0 + V(rng.uniform(-.04, .04), rng.uniform(-.05, .05), rng.uniform(-.04, .04))
            m.seg(p, t, .11, .09, "#8a5c40", 6); m.seg(t, t + UP * .1, .095, .01, "#c49468", 6)
        for p, q in zip(P, P[1:]):
            for y in (.42, .78):
                plank(m, p + UP * (y + rng.uniform(-.06, .06)), q + UP * (y + rng.uniform(-.06, .06)), .09, .1, UP, pick(["#a8744c", "#96643f", "#b8855a"]), .025)


def hydrant(m, p):
    p = V(p)
    def s(a, b, r0, r1, c): m.seg(p + UP * a, p + UP * b, r0, r1, c, 8, j=.12)
    s(0, .1, .21, .2, "#4a4450"); s(.1, .62, .14, .13, "#cc3a2c"); s(.62, .7, .19, .19, "#a82c28"); s(.7, .84, .15, .08, "#eeb22c"); s(.84, .92, .05, .045, "#a82c28")
    for x in (-1, 1):
        m.seg(p + V(0, .46, 0), p + V(x * .24, .46, 0), .075, .075, "#cc3a2c", 7); m.seg(p + V(x * .22, .46, 0), p + V(x * .29, .46, 0), .095, .095, "#eeb22c", 7)
    m.seg(p + V(0, .42, 0), p + V(0, .42, .22), .095, .095, "#eeb22c", 7)


def house(m, x, z, w, h, yaw, wall="#e8d6b8"):
    b = M()
    b.box((0, .5, 0), (w, 1.0, w * .8), None, "#8f8790", 0)
    b.box((0, 1.0 + h / 2, 0), (w * 1.02, h, w * .82), None, wall, 0)
    top = 1.0 + h
    b.hull([V(sx * w / 2, top, sz * w * .41) for sx in (-1, 1) for sz in (-1, 1)] + [V(0, top + w * .34, sz * w * .41) for sz in (-1, 1)], wall)
    for s in (-1, 1):
        plank(b, (s * w * .66, top - w * .07, 0), (0, top + w * .39, 0), w * 1.0, .2, (s * .55, .83, 0), pick(["#7d4a5a", "#8e5648", "#5f4a68"]))
    for i in (-1, 0, 1):
        b.box((i * w * .28, 1.0 + h * .5, w * .42), (w * .12, h * .35, .06), None, "#ffcf78", 0, .1, 1)
    m.add(b, rot(yaw), (x, height(x, z) - .05, z))


def scene():
    m = M()
    shed(m); chalet(m)
    fence(m, [(-14.5, -12.6), (-10, -13.4), (-4.5, -13.1)])
    fence(m, [(5.7, -13.0), (5.6, -7.5), (5.8, -2.2)])
    fence(m, [(5.8, .2), (5.9, 4.5), (7.5, 8)])
    hydrant(m, (4.6, 0, -1.6))
    for x, z, h in ((-5.6, -14.0, 6.6), (-11.8, -12.8, 7.6), (-8.3, -11.8, 6.0), (-3.6, -18.5, 8.0), (3.4, -18.6, 6.4), (15.0, -14, 6.8), (13.5, -26, 8.0), (-15.5, -5, 7.0), (19, -5, 6.0), (-15, 6, 5.5), (1.0, -24, 7.0), (18, -22, 7.5)):
        pine(m, (x, height(x, z) - .1, z), h, 9, 6)
    for x, z, h in ((-12.8, -10.5, 5.0), (5.2, -14.4, 4.4), (11.8, -9.5, 4.6), (-12.5, 1.5, 4.8), (12.6, -1.5, 3.8), (-15.5, -22, 5.2)):
        birch(m, (x, height(x, z) - .05, z), h)
    # rocks: along the stream and the steps
    for z in np.arange(-24, 10, 1.15):
        for s in (-1, 1):
            if rng.rand() < .72:
                x = streamx(z) + s * rng.uniform(.9, 1.35)
                m.rock((x, height(x, z) + .03, z + rng.uniform(-.4, .4)), rng.uniform(.13, .34), pick(ROCK))
    for _ in range(90):
        x = rng.uniform(-24, 22); z = rng.uniform(-32, 6)
        if (-9 < x < 6.6 and -13 < z < 7) or (4 < x < 13 and -23 < z < -15) or abs(x - streamx(z)) < 1: continue
        m.rock((x, height(x, z) + .02, z), rng.uniform(.12, .55), pick(ROCK))
    for x, z, r in ((-6.6, -1.2, .35), (-6.0, -.9, .2), (5.0, .9, .3), (-4.6, -11.6, .55), (-4.0, -11.0, .28), (4.6, -10.8, .5), (-12, -8, .9)):
        m.rock((x, height(x, z) + r * .3, z), r, pick(ROCK), 14)
    # grass tufts and fallen leaves
    for _ in range(700):
        x = rng.uniform(-18, 17); z = rng.uniform(-24, 8)
        if (-3.3 < x < 3.3 and -12 < z < -6) or abs(x - streamx(z)) < 1.3 or (5 < x < 13 and -23 < z < -16): continue
        onroad = -4.5 < x < 2.5 and -5.5 < z < 2
        y = height(x, z); col = pick(["#c99c3c", "#a38c34", "#d4ac4a", "#8d7a32", "#c4772e"])
        if onroad:
            continue
        for k in range(5):
            a = rng.uniform(0, 6.28); q = V(x, y, z) + V(math.cos(a), 0, math.sin(a)) * .07; hh = rng.uniform(.1, .28)
            tip = q + V(math.cos(a) * .08, hh, math.sin(a) * .08); side = V(-math.sin(a), 0, math.cos(a)) * .03
            m.face([q - side, q + side, tip], col, .12); m.face([q + side, q - side, tip], col, .12)
    for _ in range(500):
        x = rng.uniform(-7, 5.5); z = rng.uniform(-6, 2)
        q = V(x, .022, z); a = rng.uniform(0, 6.28)
        m.face([q + V(math.cos(a), 0, math.sin(a)) * .055, q + V(math.cos(a - 2.2), .012, math.sin(a - 2.2)) * .035, q + V(math.cos(a + 2.2), 0, math.sin(a + 2.2)) * .035], pick(BIRCH + ["#b8502a"]), .15)
    # a firewood stack and a chopping block
    for row in range(5):
        for i in range(9 - row):
            x = -5.6 + i * .24 + row * .12; y = .11 + row * .2
            m.seg((x, y, -10.6), (x, y, -9.9), .115, .11, pick(["#8a5c40", "#7a4e38"]), 7)
            m.seg((x, y, -9.9), (x, y, -9.885), .095, .095, pick(["#e0b478", "#cf9e66"]), 7)
    export({"scene": m}, "out/scene.glb", dist=0.55, strength=0.65)


def mountain(m, R, H, seed, rock, shade, snow, n=64, span=2.35):
    r = np.random.RandomState(seed)
    peaks = []
    a = -span
    while a < span:
        peaks.append((a, r.uniform(.55, 1.0) * H, r.uniform(.14, .26))); a += r.uniform(.17, .33)
    def crest(t):
        return max([h * (1 - abs(t - c) / w) for c, h, w in peaks if abs(t - c) < w] + [H * .2])
    ang = np.linspace(-span, span, n)
    for i, (c, h, w) in enumerate(peaks):
        k = np.argmin(abs(ang - c)); ang[k] = c
    ang = np.sort(ang)
    rows = []
    fr = (0, .2, .4, .58, .74, .88, 1.0)
    for f in fr:
        row = []
        for t in ang:
            rad = R * (0.74 + .26 * f) * (1 + r.uniform(-.035, .035) * (f < 1))
            spur = 1 + .22 * math.sin(t * 37 + seed) * math.sin(math.pi * f)
            y = crest(t) * f ** 1.6 * spur * (1 + r.uniform(-.17, .17) * (0 < f < 1))
            tt = t + r.uniform(-.012, .012) * (f < 1)
            row.append(V((rad - (spur - 1) * R * .2) * math.sin(tt), y - .5, -(rad - (spur - 1) * R * .2) * math.cos(tt)))
        rows.append(row)
    for i in range(len(fr) - 1):
        for k in range(len(ang) - 1):
            a, b, c, d = rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]
            for t in (((a, b, c), (a, c, d)) if (i + k) % 2 else ((a, b, d), (b, c, d))):
                t = list(t); cen = sum(t) / 3
                nn = np.cross(t[1] - t[0], t[2] - t[0])
                if np.dot(nn, -cen * V(1, 0, 1) + V(0, 1, 0)) < 0: t = t[::-1]; nn = -nn
                nn = norm(nn)
                # facets towards the low sun on the left are lit, the others shaded: painted, so that it reads through the haze
                lit = np.dot(nn, norm(V(-.75, .35, .5)))
                col = rock if lit > .25 else shade
                if snow and cen[1] > H * (.6 + .09 * math.sin(math.atan2(cen[0], -cen[2]) * 23) + r.uniform(-.07, .07)): col = "#ffdfc0" if lit > .25 else "#aeaad6"
                m.face(t, col, .05)


def far():
    m = M()
    mountain(m, 74, 16, 5, "#76584e", "#473e5e", False, 110)
    mountain(m, 118, 42, 11, "#7c5e70", "#433f6c", True, 130)
    mountain(m, 185, 74, 23, "#8c7096", "#585690", True, 110)
    # forest on the low ridge and on the steps behind the village
    r = np.random.RandomState(9)
    for _ in range(330):
        x = r.uniform(-52, 52); z = r.uniform(-64, -30)
        if -22 < x < -2 and -52 < z < -36: continue
        if abs(x - streamx(z)) < 2: continue
        pine(m, (x, height(x, z) - .2, z), r.uniform(2.6, 5.2), 6, 3, .5)
    for _ in range(90):
        a = r.uniform(1.15, 2.1) * (1 if r.rand() < .5 else -1); R = r.uniform(34, 52)
        x, z = R * math.sin(a), -R * math.cos(a)
        if abs(x) < 46: pine(m, (x, height(x, z) - .2, z), r.uniform(3, 6), 6, 3, .5)
    # the village
    for x, z, w, h, yaw, col in ((-17, -37, 4.2, 2.2, 20, "#efdcc0"), (-11.5, -41, 3.8, 2.0, -10, "#e4c49a"), (-22, -46, 4.0, 2.4, 35, "#efe6d4"), (-6, -36, 3.6, 1.8, -25, "#d9a880"), (15, -37, 4.2, 2.2, -30, "#efdcc0"), (23, -44, 3.8, 2.0, -20, "#e4c49a")):
        house(m, x, z, w, h, yaw, col)
    # church with a pointed spire
    cx, cz = -14.5, -48; y = height(cx, cz)
    m.box((cx, y + 4.5, cz), (3.0, 9, 3.0), None, "#f2e6d0", .1)
    for s in (-1, 1): m.box((cx + s * .5, y + 7.7, cz + 1.52), (.5, 1.0, .05), None, "#4a3a5a")
    m.seg((cx, y + 9, cz), (cx, y + 15, cz), 2.2, .05, "#7a3c4c", 8)
    m.seg((cx, y + 15, cz), (cx, y + 16, cz), .1, .1, "#ffd27a", 5)
    house(m, cx + 4, cz, 5, 3, 0, "#f2e6d0")
    # flat paper clouds
    for cx_, cy, cz_, s in ((-70, 66, -200, 1.3), (30, 82, -210, 1.0), (105, 55, -190, .8), (-140, 45, -150, .9), (-10, 40, -205, .6), (-62, 24, -120, .5)):
        for i, (dx, dy, rr) in enumerate(((0, 0, 12), (11, -1, 8), (-12, -1.5, 8), (20, -2.5, 4.5), (-21, -3, 4))):
            m.rock((cx_ + dx * s, cy + dy * s, cz_ + i * .5), rr * s, "#ffd9c4" if i % 2 == 0 else "#f4c2c0", 16, (1.2, .36, .5), .05)
    export({"far": m}, "out/far.glb", ao=False)
