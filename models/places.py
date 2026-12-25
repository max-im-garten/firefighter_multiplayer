"""The set: truck, shed, house, trees, kneaded ground and the painted backdrop."""
from clay import *
from people import hose, CREAM, RED, BRASS, YEL, HOSE, RUBBER
import clay as clay_mod
GLASS = "#a9dbe0"
def box(c, h): return dict(lo=V(*c) - V(*h) - .1, hi=V(*c) + V(*h) + .1)
def rope(name, pts, c, r=.04, step=None, target=400, **k):
    q = np.array([(*p[:3], p[3] if len(p) > 3 else r) for p in pts], float); m = q[:, 3].max() + .06; q2 = curve(q, 6) if len(q) > 2 else q
    k = dict(dict(wob=r * .12, wf=.5 / r, dents=4, dr=r * 1.3, dd=r * .25), **k)
    return clay(name, lambda P: s_path(P, q2, bend=False), c, step or r * .42, target, lo=q2[:, :3].min(0) - m, hi=q2[:, :3].max(0) + m, **k)


# ---------- truck ----------
def truck():
    o = []; big = dict(lo=(-1.75, -3.7, .2), hi=(1.75, 3.5, 3.4))
    lean = rotm(0, 2.5, 0)
    wells = [(-1.12, -2.0), (1.12, -2.0), (-1.12, 1.95), (1.12, 1.95)]
    def well(P, d, r=.72):
        for x, y in wells: d = cut_soft(d, s_puck(P, (x * 1.1, y, .55), r, .42, (1, 0, 0), .05), .06)
        return d
    # cab: one fat lump, leaning, brow over the windscreen, big belly
    cab0 = lambda P: join_soft(join_soft(s_box(loc(P, (0, -1.95, 1.42), rotm(0, 3.5, 0) @ rotm(3, 0, 0)), (0, 0, 0), (1.13, 1.12, 1.02), .42), s_egg(P, (0, -2.75, 1.02), (1.10, .62, .50)), .22), s_path(P, [(-.95, -2.75, 2.12, .20), (0, -2.95, 2.27, .23), (1.0, -2.75, 2.20, .20)]), .16)
    ws = lambda P: s_box(loc(P, (0.02, -3.0, 1.74), rotm(-4, 3.5, 0)), (0, 0, 0), (.86, .36, .33), .16)
    sw = lambda P: s_box(loc(P, (1.2, -1.95, 1.78), rotm(0, 5, 0) @ rotm(4, 0, 0)), (0, 0, 0), (.30, .48, .31), .14)
    cab = lambda P: cut_soft(cut_soft(well(P, cab0(P)), ws(P), .05), sw(P), .05)
    o.append(clay("cab", cab, RED, .04, 8000, .035, 1.6, 2, 34, .22, .038, **big))
    o.append(clay("glass", lambda P: both(cab0(P) + .13, np.minimum(ws(P), sw(P)) - .03, .02), GLASS, .045, 1400, .02, 2, 3, 5, .2, .02, rough=.2, **big))
    # frames around the windows
    def ring(c, R, a, b, r, col, tg=1100):  # rolled sausage pressed around a rectangle
        q = [(a * math.copysign(abs(math.cos(t)) ** .45, math.cos(t)), 0, b * math.copysign(abs(math.sin(t)) ** .45, math.sin(t))) for t in np.linspace(0, 2 * math.pi, 26)]
        q = [(*(V(*c) + R @ V(*p)), r * (1 + .12 * math.sin(i * 1.7))) for i, p in enumerate(q)]
        return rope("frame", q, col, r, target=tg, wob=.006, wf=5, dents=8)
    o.append(ring((.02, -2.99, 1.735), rotm(-9, 3.5, 0), .86, .36, .06, CREAM)); o.append(ring((1.12, -1.95, 1.78), rotm(0, 4, 0) @ rotm(0, 0, 90), .50, .33, .052, CREAM))
    o.append(rope("wiper", [(-.45, -3.16, 1.42), (-.28, -3.19, 1.62), (-.02, -3.17, 1.80)], RUBBER, .028)); o.append(rope("wiper", [(.30, -3.16, 1.42), (.42, -3.19, 1.60), (.66, -3.13, 1.74)], RUBBER, .028))
    # face: ball headlights, rolled bumper, grille with teeth-like bars
    for s in (-1, 1):
        c = V(s * .74, -3.27 + (.02 if s > 0 else 0), 1.10 + s * .03)
        o.append(clay("lamp", lambda P: s_egg(P, c, (.205, .15, .205)), "#ffd880", .026, 700, .008, 5, 3, 3, .08, .008, rough=.21, lo=c - .3, hi=c + .3))
        o.append(clay("ring", lambda P: s_torus(P, c + V(0, .02, 0), .215, .062, (0, 1, 0)), CREAM, .026, 900, .012, 6, 4 + s, 9, .06, .014, lo=c - .4, hi=c + .4))
        o.append(clay("blink", lambda P: s_ball(P, (s * 1.02, -2.96, .80), .10), "#ef8f2a", .024, 260, .01, 6, 4, 2, .05, .01, rough=.35, lo=(s * 1.02 - .2, -3.2, .6), hi=(s * 1.02 + .2, -2.7, 1.0)))
    o.append(clay("grille", lambda P: s_slab(P, (0, -3.31, 1.02), (.40, .07, .21), rotm(0, -2, 0), .06), "#4a3f45", .026, 700, .01, 5, 3, 3, .1, .012, lo=(-.6, -3.5, .7), hi=(.6, -3.1, 1.3)))
    for i in range(5): x = -.30 + .15 * i; o.append(rope("bar", [(x, -3.375, .86), (x + .02 * math.sin(i * 2), -3.40, 1.02), (x - .01, -3.37, 1.19 - .02 * abs(i - 2))], "#d9d3c4", .042, target=260))
    o.append(rope("bumper", [(-1.22, -2.85, .60, .14), (-1.0, -3.30, .60, .165), (-.3, -3.50, .55, .18), (.4, -3.50, .52, .18), (1.02, -3.30, .58, .165), (1.24, -2.85, .60, .14)], "#d9d3c4", .16, .045, 2000, dents=14, dr=.13, dd=.03))
    o.append(clay("plate", lambda P: s_slab(P, (0.02, -3.69, .54), (.27, .03, .085), rotm(0, 3, 0), .028), YEL, .018, 400, .005, 6, 2, lo=(-.4, -3.8, .4), hi=(.4, -3.55, .7)))
    for i, q in enumerate(([(-.17, .59), (-.07, .59), (-.13, .49)], [(.02, .59), (.10, .59), (.08, .54), (.03, .49), (.11, .49)], [(.19, .55), (.16, .59), (.21, .59), (.19, .54), (.22, .50), (.17, .49)])): o.append(rope("digit", [(x, -3.725, z - .003 * i) for x, z in q], "#3a3134", .0125, .008, 200, dents=0, wob=.001))
    # back: long crooked box
    rb = rotm(0, -2, 0) @ rotm(-1.2, 0, 0)
    back0 = lambda P: s_box(loc(P, (0, 1.22, 1.40), rb), (0, 0, 0), (1.16, 1.96, .90), .22) + .03 * np.sin(P[:, 1] * 2.3 + 1)
    lock = lambda P: np.minimum(np.minimum(s_slab(P, (1.25, .02, 1.50), (.3, .43, .48), None, .08), s_slab(P, (1.25, 1.98, 1.66), (.3, .62, .34), None, .08)), s_slab(P, (1.25, 3.02 - .11, 1.45), (.3, .17, .5), None, .06))
    o.append(clay("back", lambda P: cut_soft(well(P, back0(P)), lock(P), .04), RED, .042, 7000, .035, 1.5, 5, 40, .22, .04, **big))
    # roller shutters
    for y, z, a, b, sd in ((.02, 1.50, .40, .45, 1), (1.98, 1.66, .59, .31, 2), (2.91, 1.45, .15, .47, 3)):
        o.append(clay("shutter", lambda P: s_slab(P, (1.02, y, z), (.055 + .0 * y, a, b), None, .03) - .018 * np.abs(np.sin((P[:, 2] + .015 * np.sin(P[:, 1] * 5)) * 34)), "#cfd3cf", .026, 1500, .006, 4, sd, 6, .1, .018, lo=(.8, y - a - .1, z - b - .1), hi=(1.25, y + a + .1, z + b + .1)))
        if a > .2: o.append(rope("handle", [(1.09, y - .12, z - b + .10), (1.17, y - .08, z - b + .10), (1.17, y + .08, z - b + .11), (1.09, y + .12, z - b + .11)], BRASS, .03, rough=.5))
        o.append(ring((1.135, y, z), rotm(0, 0, 90), a + .03, b + .03, .042, "#a52a22", 900))
    # stripe: two pressed-on strips
    st = lambda P: both(np.minimum(cab(P), cut_soft(well(P, back0(P)), lock(P), .04)) - .035, np.abs(P[:, 2] - .985 - .02 * np.sin(P[:, 1] * 3)) - .055, .02)
    o.append(clay("stripe", lambda P: np.maximum(st(P), -2.62 - P[:, 1]), CREAM, .034, 2600, .008, 4, 5, 12, .1, .014, lo=(-1.4, -2.7, .8), hi=(1.5, 3.4, 1.2)))
    # door
    o.append(ring((1.17, -1.93, 1.40), rotm(0, 2, 0) @ rotm(0, 0, 90), .60, .78, .026, "#a52a22", 1000)); o.append(rope("handle", [(1.16, -1.55, 1.26), (1.25, -1.57, 1.27), (1.25, -1.75, 1.28), (1.16, -1.77, 1.28)], BRASS, .032, rough=.5))
    p = V(1.20, -2.05, 1.17); o.append(clay("emblem", lambda P: s_puck(P, p, .17, .03, (1, 0, .03), .028), YEL, .017, 600, .005, 6, 4, 4, .05, .008, lo=p - .25, hi=p + .25)); o.append(clay("flame", lambda P: s_path(P, [(*(p + V(.04, 0, -.05)), .065), (*(p + V(.045, .015, .03)), .042), (*(p + V(.04, -.015, .11)), .013)]), RED, .014, 300, .003, 6, 4, lo=p - .25, hi=p + .25))
    # wheels: every one different
    for i, ((x, y), r, sq) in enumerate(zip(wells, (.58, .60, .60, .55), (.97, .93, .95, 1.04))):
        s = 1 if x > 0 else -1; T = rotm(0, (-4, 5, 3, -7)[i], (3, -5, 4, 3)[i]); c = V(x, y, r * .97)
        def tyre(P):
            q = loc(P, c, T); q[:, 2] *= sq; a = np.arctan2(q[:, 2], q[:, 1]); rr = np.hypot(q[:, 1], q[:, 2])
            return np.hypot(np.maximum(np.abs(q[:, 0]) - .07, 0), rr - r * .70) - r * .30 - .022 * np.sin(a * 13 + 3 * np.sign(q[:, 0])) * np.clip((rr - r * .8) * 8, 0, 1)
        o.append(clay("tyre", tyre, RUBBER, .034, 2400 if s > 0 else 900, .022, 3, i, 12, .12, .03, lo=c - .72, hi=c + .72))
        e = c + T @ V(s * .15, 0, 0); n = T @ V(s, 0, 0)
        o.append(clay("hub", lambda P: join_soft(s_puck(P, e, r * .47, .07, n, .05), s_ball(P, e + n * .07, r * .20), .05), CREAM, .026, 900 if s > 0 else 200, .010, 5, i, 6, .07, .016, lo=e - .45, hi=e + .45))
        if s > 0:
            for k in range(5): a = k * 1.257 + i; F = frame((0, 1, 0), n); q = e + n * .07 + (F[:, 0] * math.cos(a) + F[:, 1] * math.sin(a)) * r * .31; o.append(clay("nut", lambda P: s_ball(P, q, .045), RED, .018, 110, .004, 9, k, lo=q - .1, hi=q + .1))
        # mudguard
        o.append(rope("guard", [(x * 1.03, y + .80 * math.cos(t), .52 + (.76 + .03 * math.sin(i * 3 + t * 2)) * math.sin(t), .115) for t in np.linspace(-.02, math.pi + .02, 9)], "#a52a22" if i % 3 else RED, .115, .04, 1500 if s > 0 else 500, dents=9, dr=.11, dd=.022))
    o.append(clay("under", lambda P: s_slab(P, (0, .1, .55), (.92, 3.0, .20), None, .1), "#4a3f45", .06, 700, .02, 2, 4, 6, .2, .03, **dict(lo=(-1.2, -3.2, .2), hi=(1.2, 3.4, .9))))
    o.append(rope("step", [(1.18, -1.15, .50), (1.34, -1.0, .47), (1.34, 1.0, .45), (1.18, 1.15, .50)], "#8e8a86", .085, target=900, dents=9))
    # blue lights, horn, bell
    for x, y, s in ((-.62, -2.25, 1.0), (.68, -2.2, 1.1)):
        c = V(x, y, 2.46 + (.02 if x < 0 else .10)); o.append(clay("base", lambda P: s_puck(P, c, .20 * s, .06, (.05, 0, 1), .04), "#4a3f45", .028, 400, .008, 5, 4, 4, .07, .012, lo=c - .35, hi=c + .35))
        b = clay("blue", lambda P: s_egg(P, c + V(0, 0, .13), (.155 * s, .155 * s, .19 * s)), "#2f7fe8", .024, 700, .012, 5, 4, 6, .08, .016, rough=.22, lo=c - .4, hi=c + .5); P = np.array([v.co[:] for v in b.data.vertices]); color(b, "#2f7fe8", .22, 0, .55); o.append(b)
    o.append(clay("horn", lambda P: cut_soft(s_path(P, [(.05, -1.9, 2.60, .045), (.05, -2.2, 2.62, .05), (.05, -2.45, 2.64, .07), (.05, -2.62, 2.66, .15)]), s_path(P, [(.05, -2.55, 2.65, .06), (.05, -2.75, 2.67, .15)]), .015), BRASS, .022, 900, .006, 6, 4, 6, .06, .012, rough=.5, lo=(-.25, -2.95, 2.35), hi=(.35, -1.75, 2.95)))
    o.append(rope("hornleg", [(.05, -2.1, 2.62), (.05, -2.1, 2.40)], BRASS, .04, target=120))
    for s in (-1, 1):
        o.append(rope("arm", [(s * 1.05, -2.78, 1.95), (s * 1.38, -2.95, 2.02), (s * 1.42, -2.95, 1.85)], RUBBER, .03, target=260)); c = V(s * 1.43, -2.96, 1.68); o.append(clay("mirror", lambda P: s_slab(P, c, (.13, .05, .19), rotm(0, s * 6, 0), .05), CREAM, .024, 400, .008, 5, 3, 4, .07, .012, lo=c - .3, hi=c + .3))
    # ladder: rolled, sagging, a bit too long
    lz = lambda y: 2.62 + .10 * math.sin(y * 1.5 + .4) - (.05 * (y - 2.8) ** 2 * (y > 2.8)) * 2
    for x in (-.02, .68): o.append(rope("rail", [(x + .05 * math.sin(y * 1.1 + x), y, lz(y)) for y in np.linspace(-1.75, 3.75, 9)], "#e9c27a", .066, target=1500, dents=16, dr=.09, dd=.018))
    for i in range(9): y = -1.5 + i * .60; o.append(rope("rung", [(-.10, y + .05 * math.sin(i * 4), lz(y) + .02), (.76, y - .05 * math.sin(i * 5), lz(y) + .02)], ("#e9c27a", "#dbae63")[i % 2], .050, target=260))
    for y in (-.45, 2.35): o.append(rope("rack", [(-.75, y, 2.24), (-.72, y, lz(y) - .11), (.95, y, lz(y) - .11), (.98, y, 2.22)], "#8e8a86", .05, target=500))
    # coil of hose on the roof, like a snail
    q = []
    for t in np.linspace(0, 5.6 * math.pi, 60): r = .13 + t * .0195; q.append((-.62 + r * math.cos(t), .75 + r * math.sin(t) * 1.25, 2.33 + .02 * math.sin(t * 1.3), .062))
    o.append(rope("coil", q, HOSE, .062, .026, 3000, dents=16)); 
    # three connections for hoses, each with its clay wheel
    for k, y in enumerate((.16, .63, 1.10)):
        c = V(1.2, y, .72); o.append(clay("outlet", lambda P: join_soft(s_limb(P, c - V(.2, 0, 0), c + V(.14, 0, -.03), .10, .085), s_torus(P, c + V(.12, 0, -.03), .095, .035, (1, 0, -.2)), .02), BRASS, .02, 700, .006, 6, 4 + k, 5, .05, .010, rough=.5, lo=c - .35, hi=c + .35))
        o.append(clay("valve", lambda P: s_torus(P, c + V(.02, 0, .17), .085, .024), ("#4f9a5a", "#2f7fe8", "#f2b53a")[k], .014, 400, .005, 8, 3 + k, lo=c - .2, hi=c + .35))
    # bell at the front corner
    c = V(-.0, -3.02, 2.47); return o


# ---------- shed ----------
def charred(base, seed=0, extra=0.0):
    """colour by place in the shed: fresh on the left, burnt towards the right and the back"""
    a, b, k = np.array(hexcol(base)), np.array(hexcol("#5a3a26")), np.array(hexcol("#1d1719"))
    def col(P):
        n = noise3(P, 2.2, 7) - .5; n2 = noise3(P, 9, 8) - .5
        f = np.clip((P[:, 0] + .9) / 2.6, 0, 1) * .9 + np.clip((P[:, 1] - .9) / 1.8, 0, 1) * .55 * np.clip((P[:, 0] + 2.6) / 1.5, 0, 1) + n * .8 + n2 * .25 + extra + np.clip((P[:, 2] - 2.6) / 2, 0, 1) * .15 * np.sign(P[:, 0])
        s1, s2 = np.clip((f - .22) / .22, 0, 1)[:, None], np.clip((f - .48) / .22, 0, 1)[:, None]
        ash = (np.clip((noise3(P, 14, 9) - .66) / .1, 0, 1) * .5)[:, None] * s2
        c = a * (1 - s1) + b * s1; c = c * (1 - s2) + k * s2; return c * (1 - ash) + ash * np.array([.28, .26, .25])
    return col

def plank(a, b, up, w=.21, th=.055, c="#c58d52", seed=0, target=330, char=True, step=.042):
    """a rolled and flattened strip from a to b; `up` = normal of its flat side. Wavy, thicker here and there"""
    a, b = V(*a), V(*b); z = unit(b - a); L = np.linalg.norm(b - a); R = frame(np.cross(up, z), z); m = w + .12; r = np.random.RandomState(seed); f1, f2, f3 = r.uniform(0, 6, 3)
    def f(P):
        q = loc(P, (a + b) / 2, R); q[:, 0] += .035 * np.sin(q[:, 2] * 1.7 + f1); q[:, 1] += .03 * np.sin(q[:, 2] * 1.4 + f2)
        return s_box(q, (0, 0, 0), (w * r1, th, L / 2), th * .95) - .012 * np.sin(q[:, 2] * 4 + f3)
    r1 = r.uniform(.94, 1.10)
    return clay("plank", f, c, step, target, .012, 4, seed % 40, 5, .13, .022, col=charred(c, seed) if char else None, lo=np.minimum(a, b) - m, hi=np.maximum(a, b) + m)

def shed():
    o = []; rng = np.random.RandomState(5); W = ("#cf9659", "#bf8447", "#d8a468", "#b97c45")
    # left wall (fresh) and right wall (burnt, gaps), planks upright and crooked
    for s in (-1, 1):
        for i in range(11):
            y = -2.15 + i * .44; h = 2.85 + rng.uniform(-.10, .10); l = rng.uniform(-.09, .09)
            if s > 0 and i in (3, 8): h = (1.25, 1.9)[i == 8]
            o.append(plank((s * (3.0 + rng.uniform(-.03, .03)), y, -.05), (s * (3.0 + .05), y + l, h), (1, 0, 0), .21, .06, W[rng.randint(4)], i + 20 * (s > 0)))
        for z in (.75, 2.2): o.append(plank((s * 2.88, -2.3, z), (s * 2.88, 2.3, z + rng.uniform(-.12, .12)), (1, 0, 0), .10, .045, W[1], 50 + s + int(z), 260))
    for i in range(13):  # back wall up into the gable
        x = -2.75 + i * .458; h = 2.75 + (1 - abs(x) / 3) * 1.45 + rng.uniform(-.12, .05); 
        if i in (8, 11): h *= .6
        o.append(plank((x, 2.45, -.05), (x + rng.uniform(-.08, .08), 2.48, h), (0, 1, 0), .215, .06, W[rng.randint(4)], 60 + i, 360))
    # posts and beams: rolled logs
    log = lambda *q, r=.15, c="#a8713c", t=700, sd=0: rope("log", q, c, r, target=t, col=charred(c), seed=sd, dents=9, dr=.13, dd=.025, wob=.02, wf=3)
    o += [log((-3.02, -2.5, -.1, .19), (-3.10, -2.52, 1.4, .165), (-2.98, -2.5, 2.92, .17)), log((3.05, -2.5, -.1, .19), (2.95, -2.45, 1.5, .15), (3.12, -2.5, 2.85, .16), sd=2), log((-3.35, -2.52, 2.90), (0, -2.55, 2.80), (3.3, -2.5, 2.92), r=.14, sd=3, t=800),
          log((0, -2.95, 4.33), (0, 0, 4.22), (0, 2.9, 4.36), r=.14, sd=4), log((.02, -2.5, 2.85), (-.03, -2.5, 4.25), r=.12, sd=5, t=400)]
    for s in (-1, 1):
        for y in (-2.5, -.85, .85, 2.45): o.append(log((s * .05, y, 4.30), (s * 1.75, y + .04, 3.42 + .05 * s), (s * 3.45, y, 2.60), r=.095, t=420, sd=int(y * 3) + 9))
    # gable boards and the sign
    for z, xl in ((3.12, 2.35), (3.52, 1.60), (3.90, .85)): o.append(plank((-xl, -2.56, z - .02), (xl, -2.56, z + .03), (0, 1, 0), .20, .055, W[int(z * 7) % 4], int(z * 10), 520))
    # roof of flat pats, like fish scales; the right half has mostly fallen in
    T = ("#6d8fa6", "#5f7f99", "#7d9cae", "#6a7f9f")
    for s in (-1, 1):
        n = unit((s * .53, 0, 1)); d = unit((s, 0, -.53))
        for row in range(7):
            for k in range(11):
                if s > 0 and k == 0 and row < 2: continue
                if s > 0 and (rng.rand() < .55 + .06 * row or row in (2, 3)): continue
                if s < 0 and (row, k) in ((2, 7), (3, 7), (1, 3)): continue
                y = -2.82 + k * .565 + (row % 2) * .28 - .14; t = 3.70 - row * .555; p = V(0, y, 4.42) + d * t + n * (.06 + .022 * (row % 2)) + rng.normal(size=3) * .02
                F = frame(d, unit(n + rng.normal(size=3) * .07)); a, b = rng.uniform(.38, .43), rng.uniform(.30, .335); c = T[rng.randint(4)]
                o.append(clay("tile", lambda P: s_puck((loc(P, p, F) / V(a, b, 1)) * .36, (0, 0, 0), .36, .05, (0, 0, 1), .04), c, .062, 130, .012, 4, rng.randint(40), 2, .13, .02, col=charred(c, 0, -.12), lo=p - .52, hi=p + .52))
    o.append(rope("ridge", [(0, -3.0, 4.52), (.03, -1, 4.46), (-.02, 1, 4.50), (0, 3.0, 4.55)], "#53708a", .15, target=900, col=charred("#53708a", 0, -.15), dents=12, dr=.14, dd=.03))
    finish(o, "shed", .9, .85)
    return []

def things():
    """what is in the shed (same origin as the shed)"""
    o = []
    # sign over the door: a slab with a sausage-letter word
    o.append(clay("sign", lambda P: s_slab(P, (0.0, -2.76, 3.02), (1.62, .05, .27), rotm(0, -2.5, 0), .048), CREAM, .034, 1600, .014, 3, 2, 14, .13, .018, col=charred(CREAM, 0, -.22), lo=(-1.8, -3.0, 2.5), hi=(1.8, -2.5, 3.6)))
    L = dict(S=[[(.9, .85), (.5, 1), (.1, .75), (.5, .5), (.9, .25), (.5, 0), (.1, .15)]], H=[[(.1, 0), (.1, 1)], [(.9, 0), (.9, 1)], [(.1, .5), (.9, .5)]], E=[[(.1, 0), (.1, 1)], [(.1, 1), (.85, 1)], [(.1, .5), (.75, .5)], [(.1, 0), (.85, 0)]], D=[[(.1, 0), (.1, 1)], [(.1, 1), (.7, .9), (.9, .5), (.7, .1), (.1, 0)]], O=[[(.5, 0), (.1, .5), (.5, 1), (.9, .5), (.5, 0)]], K=[[(.1, 0), (.1, 1)], [(.85, 1), (.15, .45)], [(.35, .6), (.9, 0)]], U=[[(.1, 1), (.15, .2), (.5, 0), (.85, .2), (.9, 1)]], Y=[[(.1, 1), (.5, .5), (.9, 1)], [(.5, .5), (.5, 0)]], R=[[(.1, 0), (.1, 1)], [(.1, 1), (.85, .85), (.8, .55), (.1, .5)], [(.4, .5), (.9, 0)]], N=[[(.1, 0), (.1, 1)], [(.1, 1), (.9, 0)], [(.9, 0), (.9, 1)]])
    L["M"] = [[(.05, 0), (.1, 1), (.5, .35), (.9, 1), (.95, 0)]]; L["I"] = [[(.5, 0), (.5, 1)]]; L["G"] = [[(.9, .85), (.5, 1), (.1, .5), (.5, 0), (.9, .15), (.9, .45), (.6, .45)]]
    word = "NO SMOKING"
    for i, ch in enumerate(word):
        for q in L.get(ch, []): x0 = -1.50 + i * .305; o.append(rope("letter", [(x0 + x * .235, -2.84, 2.87 + z * .30 + .044 * x0 + .012 * (-1) ** i) for x, z in q], RED, .034, .015, 260, dents=2, col=charred(RED, 0, -.3)))
    # bicycle leaning at the left wall: ropes and rings
    bx = -2.40; B = lambda y, z, k=0: (bx - .10 * z + k, y, z); n = (1, 0, .1)
    for y, r in ((-1.55, .40), (-.35, .43)):
        o.append(clay("wheel", lambda P: s_torus(P, B(y, r + .03), r, .05, n), RUBBER, .026, 1100, .012, 4, 3, 10, .08, .02, lo=V(*B(y, r)) - .6, hi=V(*B(y, r)) + .6)); o.append(rope("spoke", [B(y - r, r), B(y + r, r + .04)], "#d9d3c4", .016, .012, 100, dents=0)); o.append(rope("spoke", [B(y, .05), B(y + .04, 2 * r)], "#d9d3c4", .016, .012, 100, dents=0))
        o.append(clay("hub", lambda P: s_ball(P, B(y, r), .06), BRASS, .02, 120, lo=V(*B(y, r)) - .1, hi=V(*B(y, r)) + .1))
    t = "#3fa39a"; 
    for q in ([B(-1.55, .43), B(-1.32, .95), B(-1.27, 1.12)], [B(-1.33, .92), B(-.85, .42), B(-.35, .46)], [B(-.85, .42), B(-.66, .98)], [B(-1.33, .90), B(-.68, .86)], [B(-.68, .86), B(-.35, .46)]): o.append(rope("tube", q, t, .038, .018, 260))
    o.append(rope("handlebar", [B(-1.05, 1.18, .28), B(-1.25, 1.14, .12), B(-1.25, 1.14, -.08), B(-1.05, 1.2, -.2)], "#d9d3c4", .028, .015, 260)); o.append(clay("saddle", lambda P: s_egg(P, B(-.60, 1.03), (.10, .17, .06)), "#6a3f2a", .022, 260, .008, 6, 2, 2, .05, .01, lo=V(*B(-.60, 1.03)) - .25, hi=V(*B(-.60, 1.03)) + .25))
    # shelf on the back wall with pots
    o.append(plank((-2.75, 2.12, 1.35), (-.55, 2.12, 1.42), (0, 0, 1), .22, .045, "#b97c45", 3, 360)); o.append(plank((-2.75, 2.12, 2.0), (-.75, 2.12, 1.92), (0, 0, 1), .2, .045, "#b97c45", 4, 360))
    for x, z, r, h, c in ((-2.45, 1.40, .14, .17, "#d86f4a"), (-2.05, 1.40, .11, .24, "#5fa08c"), (-1.62, 1.42, .16, .14, "#e8c04a"), (-1.05, 1.43, .12, .20, "#9a6fb0"), (-2.3, 2.03, .15, .13, "#e8dcc2"), (-1.75, 2.0, .10, .2, "#c8372b"), (-1.2, 1.98, .14, .15, "#5f87b5")):
        c0 = V(x, 2.08, z + h); o.append(clay("pot", lambda P: cut_soft(join_soft(s_egg(P, c0, (r, r, h)), s_torus(P, c0 + V(0, 0, h * .85), r * .55, .03), .02), s_ball(P, c0 + V(0, 0, h * 1.05), r * .5), .01), c, .026, 330, .010, 6, int(x * 9) % 30, 4, .06, .012, col=charred(c, 0, -.3), lo=c0 - .35, hi=c0 + .35))
    # crate, barrel and burnt logs under the fire
    for i in range(4): o.append(plank((-1.95, 1.35, .13 + i * .21), (-.95, 1.30, .13 + i * .21 + .02 * (-1) ** i), (0, 1, 0), .095, .04, "#cf9659", i, 220))
    for x in (-1.95, -.95): o.append(plank((x, 1.27, 0), (x + .03, 1.27, .92), (0, 1, 0), .07, .05, "#b97c45", 9, 200))
    o.append(clay("crate", lambda P: s_slab(P, (-1.45, 1.75, .42), (.52, .38, .40), None, .06), "#a8713c", .05, 500, .02, 3, 1, 5, .15, .03, lo=(-2.1, 1.2, -.1), hi=(-.8, 2.3, 1)))
    for i, (x, y, z, a) in enumerate(((1.2, .3, .14, 20), (1.7, .2, .14, -35), (1.45, .5, .36, 70), (2.3, -.6, .13, 100))): c, s = math.cos(math.radians(a)) * .55, math.sin(math.radians(a)) * .55; o.append(rope("wood", [(x - c, y - s, z), (x + c, y + s, z + .03)], "#5a3a26", .13, target=300, col=charred("#5a3a26", 0, .5)))
    # a garden gnome who has seen it coming
    g = V(-1.35, -.95, 0); a = dict(lo=g + V(-.45, -.45, -.05), hi=g + V(.45, .45, 1.45))
    o.append(clay("gbody", lambda P: s_egg(P, g + V(0, 0, .32), (.26, .23, .33)), "#4f7fc0", .024, 900, .010, 5, 3, 8, .07, .014, **a)); o.append(clay("ghead", lambda P: s_ball(P, g + V(0, -.02, .72), .20), "#f0b497", .02, 600, .008, 6, 3, 4, .05, .01, **a))
    o.append(clay("gbeard", lambda P: join_soft(s_egg(P, g + V(0, -.12, .60), (.17, .11, .13)), s_path(P, [(*(g + V(0, -.17, .55)), .09), (*(g + V(.03, -.24, .34)), .02)]), .04), "#f3ede0", .018, 700, .012, 12, 3, 9, .03, .012, **a))
    o.append(clay("ghat", lambda P: s_path(P, [(*(g + V(0, 0, .86)), .20), (*(g + V(.02, .02, 1.08)), .11), (*(g + V(.10, .05, 1.30)), .035)]), RED, .022, 700, .010, 6, 3, 8, .06, .014, **a)); o.append(clay("gmouth", lambda P: s_egg(P, g + V(0, -.225, .60), (.055, .04, .07)), "#54161c", .012, 200, 0, 5, 1, **a))
    o.append(clay("gnose", lambda P: s_ball(P, g + V(0, -.23, .71), .055), "#e27a62", .014, 200, .003, 9, 1, **a))
    for s in (-1, 1):
        e = g + V(s * .075, -.18, .80); o.append(clay("geye", lambda P: s_ball(P, e, .068), "#f7f1e2", .012, 260, 0, 5, 1, rough=.25, lo=e - .1, hi=e + .1)); o.append(clay("gp", lambda P: s_ball(P, e + V(0, -.058, .0), .02), "#1b1416", .007, 80, 0, 5, 1, rough=.25, lo=e - .1, hi=e + .1))
        o.append(clay("garm", lambda P: s_path(P, [(*(g + V(s * .20, 0, .46)), .075), (*(g + V(s * .36, -.08, .50)), .065), (*(g + V(s * .22, -.17, .68)), .06)]), "#4f7fc0", .018, 400, .006, 7, 1, 3, .05, .01, **a)); o.append(clay("ghand", lambda P: s_ball(P, g + V(s * .185, -.17, .74), .068), "#f0b497", .016, 200, .004, 7, 1, **a))
    finish(o, "things", .5, .8)


# ---------- house ----------
def house():
    o = []; big = dict(lo=(-4.2, -3.3, -.2), hi=(4.2, 3.3, 6.6)); rng = np.random.RandomState(2)
    walls = lambda P: join_soft(s_box(loc(P, (0, 0, 1.05), rotm(0, 3, 0)), (0, 0, 0), (3.35, 2.4, 1.35), .30), np.maximum(np.maximum(np.abs(P[:, 0]) * .80 + (P[:, 2] - 5.35) * .80 * 1.0, np.abs(P[:, 1]) - 2.2), 2.4 - P[:, 2]) - .1, .3)
    o.append(clay("walls", walls, "#f0c9a8", .11, 4200, .08, .8, 3, 30, .5, .07, **big))
    o.append(clay("base", lambda P: both(walls(P) - .10, P[:, 2] - .45 - .08 * np.sin(P[:, 0] * 3), .06), "#a9886f", .1, 1500, .03, 1.5, 3, 16, .3, .05, **big))
    T = ("#c9573f", "#b84a38", "#d66a4a", "#c04f45")
    for s in (-1, 1):
        n = unit((s * .95, 0, 1)); d = unit((s, 0, -.95))
        for row in range(6):
            for k in range(8):
                y = -2.75 + k * .75 + (row % 2) * .37 - .18; p = V(0, y, 5.65) + d * (4.55 - row * .82) + n * (.10 + .03 * (row % 2)) + rng.normal(size=3) * .03; F = frame(d, unit(n + rng.normal(size=3) * .07)); c = T[rng.randint(4)]
                o.append(clay("tile", lambda P: s_puck(loc(P, p, F) / V(1.45, 1.0, 1), (0, 0, 0), .44, .075, (0, 0, 1), .06), c, .11, 100, .02, 2.5, rng.randint(40), 1, .2, .03, lo=p - .85, hi=p + .85))
    o.append(rope("ridge", [(0, -3.0, 5.85), (.05, 0, 5.72), (0, 3.0, 5.88)], T[1], .2, target=500))
    def window(x, z, w, h, seed):
        q = [(x + w * math.copysign(abs(math.cos(t)) ** .4, math.cos(t)), -2.50, z + h * math.copysign(abs(math.sin(t)) ** .4, math.sin(t)), .10) for t in np.linspace(0, 2 * math.pi, 22)]
        o.append(rope("frame", q, "#fbf1dc", .10, .05, 800, wob=.012, wf=4, dents=8)); o.append(clay("pane", lambda P: s_slab(P, (x, -2.44, z), (w, .06, h), None, .05), "#86c3cf", .05, 260, .01, 3, 1, rough=.2, **box((x, -2.44, z), (w, .1, h))))
        o.append(rope("bar", [(x, -2.53, z - h), (x + .02, -2.53, z + h)], "#fbf1dc", .06, target=160)); o.append(rope("bar", [(x - w, -2.53, z), (x + w, -2.53, z + .03)], "#fbf1dc", .06, target=160))
    window(-1.75, 1.75, .62, .68, 1); window(1.95, 1.75, .62, .68, 2); window(0.05, 3.85, .5, .5, 3)
    for x in (-1.75, 1.95):
        o.append(rope("box", [(x - .75, -2.68, .82), (x + .75, -2.68, .86)], "#8f5a3c", .17, target=400))
        for k in range(6): p = V(x - .62 + k * .25, -2.72, 1.05 + .06 * (k % 2)); o.append(clay("flower", lambda P: s_ball(P, p, .13), ("#e8506a", "#f2c23d", "#f6f0e2")[k % 3], .05, 120, .02, 6, k, 2, .08, .02, lo=p - .2, hi=p + .2))
        for s in (-1, 1): o.append(clay("shutter", lambda P: s_slab(P, (x + s * .98, -2.50, 1.76), (.24, .06, .72), rotm(0, s * 3, 0), .06) - .012 * np.sin(P[:, 2] * 28), "#4f8f7f", .05, 420, .015, 3, 3, 4, .15, .03, **box((x + s * .98, -2.5, 1.76), (.3, .1, .8))))
    o.append(clay("door", lambda P: np.minimum(s_slab(P, (.1, -2.50, .95), (.50, .09, .75), None, .08), s_puck(P, (.1, -2.50, 1.62), .50, .09, (0, 1, 0), .07)), "#3f8f86", .05, 700, .015, 3, 3, 6, .15, .03, **box((.1, -2.5, 1.2), (.6, .15, 1.2)))); 
    o.append(rope("arch", [(-.50, -2.55, 0), (-.50, -2.58, 1.6), (-.25, -2.58, 2.12), (.1, -2.58, 2.28), (.45, -2.58, 2.12), (.70, -2.58, 1.6), (.70, -2.55, 0)], "#fbf1dc", .12, target=700)); o.append(clay("knob", lambda P: s_ball(P, (.43, -2.63, 1.05), .07), BRASS, .03, 100, **box((.43, -2.63, 1.05), (.1, .1, .1))))
    o.append(clay("chimney", lambda P: cut_soft(s_path(P, [(1.7, .4, 3.8, .40), (1.75, .4, 5.4, .36), (1.95, .4, 6.3, .38)]), s_ball(P, (1.98, .4, 6.75), .33), .05), "#b8705a", .08, 800, .04, 2, 2, 10, .2, .05, **big)); o.append(clay("rim", lambda P: s_torus(P, (1.95, .4, 6.5), .36, .11), "#8f5a4a", .06, 400, .02, 2, 2, lo=(1.3, -.3, 6.2), hi=(2.6, 1.1, 6.8)))
    o += [clay("step", lambda P: s_puck(P, (.1, -2.95, .06), .8, .12, (0, 0, 1), .08), "#b9a894", .07, 260, .02, 3, 2, 4, .2, .03, **box((.1, -2.95, .1), (.9, .9, .2)))]
    finish(o, "house", 1.4, .85)


# ---------- plants ----------
def plants():
    def twist(z, r, c, seed, lean=(.1, 0)):
        out = []
        for k in (0, 1, 2): out.append(rope("trunk", [(lean[0] * t * z + r * .62 * (1.25 - .6 * t) * math.cos(t * 7 + k * 2.094), lean[1] * t * z + r * .62 * (1.25 - .6 * t) * math.sin(t * 7 + k * 2.094), t * z - .05, r * (.78 - .25 * t)) for t in np.linspace(0, 1, 10)], c[k % len(c)], r * .7, r * .30, 420, dents=6))
        return out
    BR = ("#8a5a3a", "#a06b45", "#7a4d33")
    # A: rolled balls
    new(); o = twist(2.1, .24, BR, 1)
    for i, (x, y, z, r, c) in enumerate(((.15, 0, 3.0, 1.15, "#6fa03f"), (-.75, -.2, 2.65, .72, "#82b04a"), (.95, -.25, 2.75, .70, "#5f9038"), (.25, -.35, 3.95, .70, "#8fbb52"))): o.append(clay("ball", lambda P: s_egg(P, (x, y, z), (r, r * .95, r * .92)), c, .12, 720, .08, 1.3, i, 22, .30, .085, lo=V(x, y, z) - r * 1.2, hi=V(x, y, z) + r * 1.2))
    for i in range(7): a = i * 2.4; p = V(.15, 0, 3.0) + unit((math.cos(a), -.9 * (-1) ** (i // 4), .75 * math.sin(a))) * 1.10; o.append(clay("apple", lambda P: s_ball(P, p, .13), RED, .05, 90, .01, 5, i, 1, .08, .02, lo=p - .2, hi=p + .2))
    finish(o, "tree_a", 1.0, .85)
    # B: a coil, like a snail shell on its head
    new(); o = twist(1.0, .22, BR, 2, (0, 0)); q = []; N = 7
    for t in np.linspace(0, N * 2 * math.pi, N * 13): k = t / (N * 2 * math.pi); r = 1.18 * (1 - k) ** .85 + .02; q.append((r * math.cos(t) + .22 * k * k, r * math.sin(t), .95 + 3.6 * k ** .92, .30 * (1 - k) + .085))
    P0 = np.array(q); o.append(clay("coil", lambda P: s_path(P, P0, bend=False), "#3f8a6a", .075, 3600, .03, 2, 4, 60, .17, .05, lo=(-1.6, -1.6, .5), hi=(1.7, 1.6, 4.9), col=lambda P: np.array(hexcol("#3a8468")) + (np.array(hexcol("#74b57e")) - np.array(hexcol("#3a8468"))) * np.clip((P[:, 2] - 1) / 3.4, 0, 1)[:, None]))
    finish(o, "tree_b", .8, .85)
    # C: tall flame-shaped one with pressed-on leaves
    new(); o = twist(1.3, .2, BR, 3, (0, 0)); body = lambda P: s_path(P, [(0, 0, 1.75, .72), (.05, 0, 2.7, .80), (0, 0, 3.8, .55), (.12, 0, 4.75, .14)]); o.append(clay("body", body, "#a8b540", .12, 700, .05, 1.5, 2, 12, .3, .05, lo=(-1.2, -1.2, .8), hi=(1.2, 1.2, 5.2)))
    rng = np.random.RandomState(3)
    for i in range(46):
        z = 1.3 + 3.2 * (i / 46); a = i * 2.4; ys = np.linspace(1.4, 0, 90); d = V(math.cos(a), math.sin(a), 0); hit = body(d * ys[:, None] + V(.04, 0, z)); r = ys[np.argmax(hit < 0)]; p = d * r + V(.04, 0, z); n = unit(d + V(0, 0, .45)); F = frame(V(0, 0, 1), n)
        o.append(clay("leaf", lambda P: s_puck(loc(P, p, F) / V(1.3, .8, 1), (0, 0, 0), .24, .05, (0, 0, 1), .04), ("#c2c94e", "#b3bf46", "#98a93a")[i % 3], .075, 70, .01, 3, i % 30, 1, .12, .03, lo=p - .42, hi=p + .42))
    finish(o, "tree_c", .8, .85)
    # small things for many()
    new(); finish([clay("picket", lambda P: s_path(P, [(0, 0, 0, .11), (.02, 0, .55, .10), (-.01, 0, 1.0, .105), (0, 0, 1.2, .045)]), "#f1e2c0", .055, 190, .015, 4, 2, 5, .1, .02, lo=(-.25, -.25, -.1), hi=(.25, .25, 1.4))], "picket", .5, .85)
    new(); o = [rope("blade", [(x, y, -.03, .035), (x * 1.6, y * 1.6, h * .6, .028), (x * 3, y * 3, h, .008)], c, .03, .022, 44, dents=0) for x, y, h, c in ((.05, 0, .30, "#7fae45"), (-.05, .03, .26, "#6b9a3a"), (0, -.06, .22, "#92bb55"), (-.02, .06, .34, "#77a640"))]; finish(o, "tuft", .3, .8)
    new(); o = [rope("stem", [(0, 0, -.03), (.03, 0, .16), (0, 0, .30)], "#6b9a3a", .02, .018, 40, dents=0)] + [clay("petal", lambda P: s_egg(P, (.085 * math.cos(a), .085 * math.sin(a), .31), (.065, .065, .028)), "#ffffff", .026, 46, .004, 9, 1, lo=(-.2, -.2, .2), hi=(.2, .2, .42)) for a in np.linspace(0, 2 * math.pi, 5, endpoint=False)]; o.append(clay("mid", lambda P: s_ball(P, (0, 0, .33), .05), YEL, .024, 50, lo=(-.1, -.1, .2), hi=(.1, .1, .42))); finish(o, "flower", .2, .7)
    new(); finish([clay("stone", lambda P: s_egg(P, (0, 0, .05), (.2, .16, .11)), "#b7aa9c", .04, 230, .02, 5, 2, 4, .1, .03, lo=(-.3, -.3, -.1), hi=(.3, .3, .3))], "stone", .3, .8)
    # a sheep: small rolled balls, astonished
    new(); rng = np.random.RandomState(3); L = []
    for i in range(46): z = 1 - 2 * (i + .5) / 46; a = i * 2.4; r = math.sqrt(1 - z * z); L.append((.30 * r * math.cos(a), .46 * r * math.sin(a), .62 + .28 * z, rng.uniform(.085, .125)))
    def wool(P):
        d = s_egg(P, (0, 0, .62), (.31, .47, .29))
        for x, y, z, r in L: d = join_soft(d, s_ball(P, (x, y, z), r), .012)
        return d
    o = [clay("wool", wool, "#f5ecd9", .032, 2400, .006, 5, 2, 10, .06, .012, lo=(-.5, -.7, .1), hi=(.5, .7, 1.1)), clay("face", lambda P: join_soft(s_path(P, [(0, -.48, .86, .13), (0, -.66, .78, .115)]), s_path(P, [(-.24, -.47, .86, .045), (0, -.48, .92, .06), (.24, -.47, .88, .045)]), .03), "#4a3f45", .025, 900, .006, 6, 2, 6, .05, .01, lo=(-.4, -.9, .5), hi=(.4, -.2, 1.1))]
    for x in (-.17, .17):
        for y in (-.24, .26): o.append(rope("leg", [(x, y, .42), (x * 1.1, y, .0)], "#4a3f45", .065, target=140))
        e = V(x * .42, -.60, .92); o += [clay("eye", lambda P: s_ball(P, e, .068), "#f7f1e2", .018, 160, 0, rough=.25, lo=e - .1, hi=e + .1), clay("pup", lambda P: s_ball(P, e + V(-.01, -.055, .01), .026), "#1b1416", .009, 80, 0, rough=.25, lo=e - .1, hi=e + .1)]
    o.append(clay("tuft", lambda P: s_ball(P, (0, -.46, 1.0), .10), "#f5ecd9", .03, 160, .02, 9, lo=(-.2, -.7, .8), hi=(.2, -.3, 1.2))); finish(o, "sheep", .5, .85)
    # hydrant
    new(); o = [clay("hyd", lambda P: join_soft(join_soft(s_path(P, [(0, 0, .0, .24), (.02, 0, .35, .20), (0, 0, .72, .21)]), s_torus(P, (0, 0, .08), .20, .08), .04), s_limb(P, (-.36, 0, .52), (.36, 0, .54), .105), .05), "#e0662c", .026, 2600, .014, 4, 2, 22, .09, .022, lo=(-.6, -.5, -.1), hi=(.6, .5, 1.05)),
                clay("cap", lambda P: join_soft(s_egg(P, (0, 0, .80), (.27, .27, .15)), s_ball(P, (.02, 0, .98), .075), .03), YEL, .024, 900, .010, 5, 2, 8, .07, .016, lo=(-.4, -.4, .6), hi=(.4, .4, 1.15))]
    for s in (-1, 1): o.append(clay("nut", lambda P: s_puck(P, (s * .40, 0, .53), .13, .06, (1, 0, 0), .04), YEL, .022, 400, .006, 6, 2, 4, .05, .01, lo=(s * .4 - .2, -.2, .3), hi=(s * .4 + .2, .2, .75)))
    o.append(clay("front", lambda P: join_soft(s_puck(P, (0, -.22, .55), .12, .08, (0, 1, 0), .04), s_ball(P, (0, -.30, .55), .055), .02), YEL, .022, 500, .006, 6, 2, 4, .05, .01, lo=(-.2, -.5, .35), hi=(.2, -.1, .75)))
    finish(o, "hydrant", .4, .85)


# ---------- ground and backdrop ----------
def path_mask(x, y):
    """> 0 on the trodden yard (Blender coordinates: y = -Godot z)"""
    P = np.stack([x, y, x * 0], 1); n = (noise3(P, .45, 4) - .5) * 1.7 + (noise3(P, 1.6, 5) - .5) * .5
    yard = 1 - np.hypot((x + .1) / 4.3, (y - 5.4) / 3.4); tr = 1 - np.hypot((x + 6.2) / 4.0, (y - 5.6) / 3.0)
    way = 1 - np.abs(x - .1 * y - .6 - 1.1 * np.sin(y * .30)) / 1.6 - np.clip(y - 5, 0, 9); h = 1 - np.abs(x - 3.0 - (y - 5) * .36) / 1.0; h = np.where((y > 5) & (y < 17), h, -1)
    return np.maximum(np.maximum(yard, tr) * 2.2, np.maximum(way, h) * 1.4) + n * .55

def line():
    """the colleague's hose on the ground up to the truck (world coordinates, y = -Godot z)"""
    pts = [(-2.03, 2.50, .06), (-2.2, 2.0, .055), (-3.2, 1.8, .055), (-4.3, 2.6, .055), (-3.9, 3.7, .055), (-3.0, 4.4, .055), (-3.3, 5.4, .055), (-3.75, 6.5, .055), (-4.0, 7.8, .055), (-4.9, 8.75, .055), (-5.7, 9.1, .12), (-6.15, 9.3, .5), (-6.46, 9.41, .67)]
    finish(hose(pts, r=.055, step=.03, target=2600, every=.45, ring=90, seed=6), "line", .3, .85)

def ground():
    rng = np.random.RandomState(8); ax = np.concatenate([np.arange(-36, -14, 1.4), np.arange(-14, 14.01, .52), np.arange(15.4, 37, 1.4)]); ay = np.concatenate([np.arange(-20, -10, 1.2), np.arange(-10, 15, .52), np.arange(15, 37, 1.4)])
    def dents(x, y, n, lo, hi, seed, r0, r1, dep):
        r = np.random.RandomState(seed); z = np.zeros_like(x)
        for _ in range(n):
            cx, cy = r.uniform(lo[0], hi[0]), r.uniform(lo[1], hi[1]); a = r.uniform(0, 3.14); R = r.uniform(r0, r1); u = ((x - cx) * math.cos(a) + (y - cy) * math.sin(a)) / R; v = (-(x - cx) * math.sin(a) + (y - cy) * math.cos(a)) / (R * .62); d = np.hypot(u, v)
            z += np.where(d < 1, -(1 - d * d) ** 2, 0) * dep + .28 * dep * np.exp(-((d - 1.1) / .22) ** 2)
        return z
    X, Y = np.meshgrid(ax, ay, indexing="ij"); x, y = X.ravel(), Y.ravel(); P = np.stack([x, y, x * 0], 1)
    far = np.clip((np.hypot(x, y - 7) - 11) / 9, 0, 1)
    z = dents(x, y, 560, (-14, -10), (14, 16), 1, .6, 1.1, .10) - .06 + (noise3(P, .8, 3) - .5) * .05 + far * (noise3(P, .16, 2) - .35) * 1.6
    m = path_mask(x, y); z = np.where(m > 0, z * .5 - .05, z) - np.clip(m * 3, 0, 1) * .05
    n = len(ay); f = [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1) for i in range(len(ax) - 1) for j in range(n - 1)]
    g = poly("ground", np.stack([x, y, z], 1).tolist(), f); smooth(g); color(g, "#86a845")
    a, b, c = (np.array(hexcol(h)) for h in ("#95ab63", "#7c9c57", "#b3bc6c")); k1, k2 = noise3(P, .35, 6)[:, None], np.clip((noise3(P, .9, 7) - .6) / .15, 0, 1)[:, None]
    paint(g, (a * k1 + b * (1 - k1)) * (1 - k2 * .6) + c * k2 * .6)
    # the yard: a second, brown sheet pressed on top
    s = .155; xs, ys = np.arange(-14, 11, s), np.arange(-15, 17.5, s); X, Y = np.meshgrid(xs, ys, indexing="ij"); x, y = X.ravel(), Y.ravel(); m = path_mask(x, y); P = np.stack([x, y, x * 0], 1)
    z = np.where(m > 0, -.10 + .118 * np.sqrt(np.clip(m * 4, 0, 1)), -.10 + m * .9) + dents(x, y, 260, (-10, -9), (10, 11), 3, .22, .5, .035) + (noise3(P, 2.0, 3) - .5) * .02; n = len(ys)
    f = [q for i in range(len(xs) - 1) for j in range(n - 1) for q in [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1)] if m[list(q)].max() > -.45]
    import fast_simplification
    F = np.array(f); F = np.concatenate([F[:, :3], F[:, [0, 2, 3]]]); used, inv = np.unique(F, return_inverse=True); V3 = np.stack([x, y, z], 1)[used].astype(np.float32); F = inv.reshape(-1, 3)
    vv, ff = fast_simplification.simplify(V3, F, max(0, 1 - 8000 / len(F))); w = poly("yard", vv.tolist(), ff.tolist()); smooth(w); color(w, "#d3b48f"); tint(w, "#d3b48f", 3, 1.5)
    # stand-ins so that the big things throw soft shadows on the sheet
    prox = [cube("a", (0, 11.4, 1.5), (6.2, .2, 3)), cube("b", (-3, 9, 1.5), (.2, 5, 3)), cube("c", (3, 9, 1.5), (.2, 5, 3)), cube("d", (-7.4, 6.6, 1.5), (2.3, 6.6, 1.9), rad(0, 0, 38)), cube("h", (8.5, 20, 2), (7, 5, 4), rad(0, 0, -14))]
    fix = [g, w]; [fix_normals(q) for q in fix]
    for q in fix:
        q.data.update()
        if q.data.vertices and sum(p.normal.z for p in q.data.polygons) < 0: q.data.flip_normals()
    bake_ao(fix + prox, 1.6, 64, .9, False); save(os.path.join(HERE, "out", "ground.glb"), fix)

def backdrop():
    o = []; seg, rows, R = 72, 18, 36; v, f = [], []
    for i in range(seg + 1):
        for j in range(rows + 1): a = 2 * math.pi * i / seg; h = j / rows; r = R - 9 * h ** 3; v.append((r * math.sin(a), 9 + r * math.cos(a), -1 + 34 * h))
    for i in range(seg):
        for j in range(rows): f.append((i * (rows + 1) + j, i * (rows + 1) + j + 1, (i + 1) * (rows + 1) + j + 1, (i + 1) * (rows + 1) + j))
    s = poly("sky", v, f); smooth(s); color(s, "#7fc0cf", .9); P = np.array(v); h = np.clip((P[:, 2] + (noise3(P * V(1, 1, 3), .16, 3) - .5) * 9 + (noise3(P * V(1, 1, 3), .5, 4) - .5) * 3.5) / 24, 0, 1)[:, None]
    c0, c1, c2 = (np.array(hexcol(k)) for k in ("#fbe3b6", "#b5dcd6", "#79b6cf")); paint(s, np.where(h < .35, c0 + (c1 - c0) * h / .35, c1 + (c2 - c1) * (h - .35) / .65))
    if sum(p.normal.dot(p.center - Vector((0, 9, 8))) for p in s.data.polygons) > 0: s.data.flip_normals()
    rng = np.random.RandomState(6); at = lambda az, r, z=0: V(r * math.sin(math.radians(az)), 9 + r * math.cos(math.radians(az)), z)
    # hills in three colours
    for i, (az, r, w, hh, c) in enumerate(((-62, 31, 9, 6.0, "#8fb8a0"), (-38, 32, 11, 7.5, "#86b09c"), (-10, 32, 10, 6.2, "#8fb8a0"), (18, 32, 12, 8.0, "#86b09c"), (48, 32, 10, 6.5, "#8fb8a0"), (78, 31, 11, 6.5, "#86b09c"), (-88, 31, 11, 6, "#86b09c"), (-115, 31, 11, 6, "#8fb8a0"), (110, 31, 11, 6, "#8fb8a0"),
                                             (-52, 27, 8, 3.8, "#8fb35c"), (-22, 28, 9, 4.0, "#7fa652"), (6, 27.5, 8, 3.2, "#98ba60"), (36, 27, 8, 3.6, "#7fa652"), (62, 27, 9, 3.8, "#8fb35c"), (-78, 27, 9, 3.6, "#7fa652"), (92, 27, 9, 3.6, "#98ba60"), (-98, 27, 12, 3.4, "#98ba60"))):
        p = at(az, r); T = rotm(0, 0, -az); o.append(clay("hill", lambda P: s_egg(loc(P, p, T), (0, 0, -.6), (w, 2.6, hh)), c, .55, 420, .35, .3, i, 22, 1.3, .38, lo=p - V(w + 1, w + 1, 2), hi=p + V(w + 1, w + 1, hh + 1), rough=.9))
    # a village on the hill
    FR = ((-52, 8, 3.8), (-22, 9, 4.0), (6, 8, 3.2), (36, 8, 3.6), (62, 9, 3.8), (-98, 12, 3.4))
    top = lambda az: max(-.6 + hh * math.sqrt(max(0, .93 - (27 * math.radians(az - a) / w) ** 2)) for a, w, hh in FR)
    for i, (az, r, z, sz) in enumerate(((-30, 25.2, 2.4, 1.0), (-26.5, 25.0, 3.0, .85), (-22, 25.2, 3.2, 1.0), (-17.5, 25.4, 2.7, .9), (32, 24.5, 2.6, .95), (37, 24.6, 2.9, 1.05), (-86, 0, 0, 1.0), (-91, 0, 0, .9), (-99, 0, 0, 1.1), (-104, 0, 0, .9), (-108.5, 0, 0, 1.0))):
        r = 26.2; z = top(az) + .55 * sz; p = at(az, r, z); T = rotm(0, rng.uniform(-6, 6), -az); c = ("#f6e6c8", "#efc7a4", "#e8d59a")[i % 3]; bx = dict(lo=p - 2.2 * sz, hi=p + 3.6 * sz)
        o.append(clay("hut", lambda P: s_slab(P, p, (1.0 * sz, .8 * sz, .9 * sz), T, .2), c, .2, 150, .06, 1, i, 4, .5, .1, rough=.9, **bx)); o.append(clay("roof", lambda P: (lambda q: np.maximum(np.abs(q[:, 0]) * .75 + (q[:, 2] - 2.0 * sz) * .8, np.maximum(np.abs(q[:, 1]) - 1.0 * sz, .85 * sz - q[:, 2])) - .12)(loc(P, p, T)), ("#c9573f", "#b84a38", "#d66a4a")[i % 3], .2, 130, .05, 1, i, 4, .4, .08, rough=.9, **bx))
        q = p + T @ V(0, -.82 * sz, .1); o.append(clay("win", lambda P: s_ball(P, q, .22), "#5f7f8f", .12, 40, 0, rough=.9, lo=q - .4, hi=q + .4))
    for az in (-24.4, -95): p = at(az, 26.6, top(az)); o.append(clay("tower", lambda P: s_path(P, [(*p, .75), (*(p + V(.1, 0, 3.0)), .68)]), "#f6e6c8", .2, 220, .07, 1, 3, 7, .5, .1, rough=.9, lo=p - 1.5, hi=p + V(1.5, 1.5, 4.5))); o.append(clay("spire", lambda P: s_path(P, [(*(p + V(.1, 0, 3.5)), .90), (*(p + V(.3, 0, 5.6)), .12)], bend=False), "#5f7f99", .2, 200, .07, 1, 3, 5, .5, .1, rough=.9, lo=p + V(-1.5, -1.5, 2), hi=p + V(1.6, 1.5, 6.5)))
    # clouds: lumps stuck on
    for i, (az, r, z, sz) in enumerate(((-46, 32, 13, 1.25), (-20, 31, 17.5, .9), (27, 31.5, 15.5, 1.25), (52, 32, 11.5, 1.0), (4, 29, 21, 1.1), (-72, 32, 15.5, 1.1), (78, 32, 16, 1.2), (-105, 32, 13, 1.1), (100, 32, 12, 1.0))):
        p = at(az, r, z); T = rotm(0, 0, -az); L = [(rng.uniform(-3.2, 3.2), rng.uniform(-.1, .9), rng.uniform(1.0, 1.7)) for _ in range(5)] + [(-1.4, .2, 1.7), (1.2, .3, 1.8), (0, .9, 1.7)]
        def f(P):
            q = loc(P, p, T); d = s_egg(q, (0, 0, -.3), (4.2 * sz, .8, .9 * sz))
            for x, zz, rr in L: d = join_soft(d, s_egg(q, (x * sz, 0, zz * sz), (rr * sz, .9, rr * sz * .92)), .12)
            return d
        o.append(clay("cloud", f, "#fbf4e6", .30, 900, .10, .6, i, 24, .8, .20, rough=.9, lo=p - 6.5 * sz, hi=p + 6.5 * sz))
    # the sun: a coil of yellow clay with stubby rays
    p = at(-33, 32.5, 18.6); T = rotm(0, 0, 33); q = [(*(p + T @ V((.2 + t * .083) * math.cos(t), 0, (.2 + t * .083) * math.sin(t))), .30) for t in np.linspace(0, 7 * math.pi, 80)]
    o.append(clay("sun", lambda P: s_path(P, q, bend=False), "#f7c640", .17, 1500, .04, 1, 2, 16, .4, .10, rough=.9, lo=p - 3, hi=p + 3))
    for k in range(11): a = k * 2 * math.pi / 11; d = T @ V(math.cos(a), 0, math.sin(a)); o.append(rope("ray", [(*(p + d * 2.75), .34), (*(p + d * 3.7), .16)], "#f2a93a", .3, .15, 90, rough=.9))
    for q in o: tint_done = q
    bake_ao(o, 2.5, 40, .6, False); groups = join(o, "hills"); save(os.path.join(HERE, "out", "backdrop.glb"), [s, groups])
    new(); finish([rope('rail', [(-.30, 0, 0), (0, .02, .015), (.30, 0, 0)], '#e6d3ac', .05, target=70, dents=2)], 'rail', .1, .3, False)


def build(w):
    new(); clay_mod.Q = {"truck": .47, "shed": .70, "things": .55, "house": .52, "backdrop": .5, "line": .55, "plants": .52}.get(w, 1.0)
    if w == "truck": finish(truck(), "truck", .8, .85)
    elif w != "plants": o = globals()[w]()
    else: plants()
