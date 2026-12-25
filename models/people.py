"""Pieces of people: heads, helmets, sleeves, boots, buttons, a cat, and what they hold. The volunteer himself is in person.py, your own hands are in hands.py."""
from clay import *
import clay as clay_mod

NAVY, OCHRE, CREAM, RED, BRASS, YEL = "#3a5684", "#f2b544", "#f1e2c0", "#c8372b", "#e0ab3a", "#f0bd3c"
HOSE, HOSE2 = "#3f8fc4", "#f1e2c0"
BOOT, RUBBER = "#3a3134", "#40383c"


def head(skin, w=.36, d=.33, h=.30, nose=("#e08a72", (0, -.36, -.02), (.13, .13, .12)), eye=.105, eyes=((-.095, -.23, .17), (.095, -.23, .17)), look=((0, -1, 0), (0, -1, 0)),
         iris="#4a7a5c", lids=((.35, 0), (.35, 0)), lidcol=None, brows=None, browcol="#6b3a22", mouth=None, ears=.1, seed=0, step=.0125, target=5200, jaw=None, extra=None):
    """All pieces of a head, centre at 0, looking to -Y. mouth = (centre, radii, teeth top, teeth bottom, tilt)"""
    out = []; lidcol = lidcol or skin
    def skull(P):
        a = join_soft(s_egg(P, (0, 0, .02), (w, d, h)), s_egg(P, jaw[0] if jaw else (0, -.04, -h * .45), jaw[1] if jaw else (w * .92, d * .92, h * .62)), .10)
        for e in eyes: a = join_soft(a, s_ball(P, V(*e) + V(0, .05, -.01), eye * .98), .05)
        return a
    if mouth:
        mc, mr, tt, tb, mt = mouth; R = rotm(0, mt, 0); hole = lambda P: s_egg(loc(P, mc, R), (0, 0, 0), mr)
        def f(P):
            lip = both(skull(P) - .022, hole(P) - .030, .02)  # rolled lips
            return cut_soft(join_soft(skull(P), lip, .012), hole(P), .014)
        dark, sk = np.array(hexcol("#54161c")), np.array(hexcol(skin)); pink = np.array(hexcol(nose[0]))
        def col(P):
            k = np.clip((.004 - hole(P)) / .012, 0, 1)[:, None]; l = np.clip((.034 - hole(P)) / .012, 0, 1)[:, None] * .45
            return (sk * (1 - l) + pink * l) * (1 - k) + dark * k
        nt = max(1, tt or 0)
        for n, sgn in ((tt, 1), (tb, -1)):
            if not n: continue
            tw = mr[0] * 1.5 / n
            for i in range(n):
                x = (i - (n - 1) / 2) * tw; hh = min(mr[2] * .62, tw * .95) * (1.0 if sgn > 0 else .8); zz = sgn * mr[2] * math.sqrt(max(0, 1 - (x / mr[0]) ** 2)) - sgn * hh * .55
                y = -math.sqrt(max(.05, 1 - ((x + mc[0]) / (w * 1.1)) ** 2)) * d * .93 + .02 - mc[1]
                rng = np.random.RandomState(seed * 9 + i + n); T = rotm(rng.uniform(-6, 6), rng.uniform(-9, 9), math.degrees(math.atan(x / d)) * .8)
                out.append(clay("tooth", lambda P, p=R @ V(x, y, zz) + V(*mc), T=T, hh=hh: s_slab(P, p, (tw * .45, .03, hh), T, .018), "#f3e6c4", .009, 220, .003, 14, seed + i, rough=.45, lo=R @ V(x, y, zz) + V(*mc) - .1, hi=R @ V(x, y, zz) + V(*mc) + .1))
        out.append(clay("tongue", lambda P: s_egg(loc(P, mc, R), (.02, .03, -mr[2] * .62), (mr[0] * .62, mr[1] * .5, mr[2] * .42)), "#d4555a", .012, 300, .005, 9, seed, rough=.45, area=((-.5, -.6, -.5), (.5, .5, .5))))
    else: f, col = skull, None
    ar = ((-.62, -.7, -.6), (.62, .6, .6))
    out.append(clay("skull", f, skin, step, target, .008, 5, seed, 16, .055, .010, col=col, area=ar))
    nc, np_, nr = nose; nl = np_ if isinstance(np_[0], (tuple, list)) else None
    nf = (lambda P: s_path(P, nl)) if nl else (lambda P: s_egg(P, np_, nr))
    out.append(clay("nose", nf, nc, .012, 1100, .007, 7, seed + 3, 4, .05, .010, area=ar))
    for i, (e, l) in enumerate(zip(eyes, look)):
        e = V(*e); l = unit(l); r = eye * (1 + .06 * (-1) ** i); a = dict(lo=e - r * 1.35, hi=e + r * 1.35)
        out.append(clay("eye", lambda P: s_ball(P, e, r), "#f7f1e2", .014, 600, .002, 9, seed + i, rough=.25, mott=.35, **a))
        out.append(clay("iris", lambda P: s_puck(P, e + l * r * .93, r * .50, r * .10, l, r * .06), iris, .008, 320, .002, 15, seed + i, rough=.25, **a))
        out.append(clay("pupil", lambda P: s_puck(P, e + l * r * 1.0, r * .29, r * .09, l, r * .06), "#1b1416", .007, 200, .001, 9, seed, rough=.25, **a))
        g = e + l * r * 1.09 + V(-.17, 0, .2) * r
        out.append(clay("glint", lambda P: s_ball(P, g, r * .10), "#ffffff", .005, 60, 0, 9, seed, rough=.25, mott=0, lo=g - r * .2, hi=g + r * .2))
        lid, tilt = lids[i] if len(lids) > i else (.3, 0)
        if lid is not None:  # upper lid: a shell cut by a slanted plane. lid = height of its edge (-1..1)
            nrm = rotm(-28, tilt, 0) @ V(0, 0, 1)
            out.append(clay("lid", lambda P: both(s_ball(P, e, r * 1.17), lid * r - (P - e) @ nrm, .012), lidcol, .011, 520, .003, 10, seed + i, 2, .04, .005, **a))
    for i, b in enumerate(brows or []):
        out.append(clay("brow", lambda P: s_path(P, b), browcol, .011, 520, .008, 13, seed + i, 4, .03, .008, area=ar))
    if ears:
        for s in (-1, 1):
            out.append(clay("ear", lambda P: cut_soft(s_egg(P, (s * (w + ears * .42), .02, .0), (ears * .85, ears * .5, ears * 1.15)), s_egg(P, (s * (w + ears * .62), -.05 * ears / .1, .0), (ears * .45, ears * .36, ears * .66)), .02), skin, .012, 600, .004, 9, seed + s, 2, .03, .005, area=ar))
    return out + (extra or [])


def helmet(c, trim, r=.37, badge="flame", seed=0, tall=1.0, step=.014, target=3400):
    """squashed out of one lump; middle of the opening at 0"""
    ar = ((-.65, -.75, -.3), (.65, .75, .6))
    def dome(P): return s_egg(P, (0, .02, -.02), (r, r * 1.06, .30 * tall))
    def f(P):
        q = P.copy(); q[:, 2] += .32 * np.maximum(0, P[:, 1] - .05) ** 2 * 1.6 + .22 * P[:, 0] ** 2 - .05 * np.sin(P[:, 0] * 6 + seed)
        brim = s_egg(q, (0, .07, .0), (r * 1.33, r * 1.50, .046))
        return join_soft(both(dome(P), -P[:, 2] - .02, .02), brim, .05)
    out = [clay("helmet", f, c, step, target, .009, 4, seed, 11, .08, .011, rough=.6, area=ar)]
    out.append(clay("comb", lambda P: s_path(P, [(0, -r * .98, .10 * tall, .022), (0, -r * .72, .235 * tall, .036), (0, 0, .315 * tall, .045), (0, r * .75, .235 * tall, .036), (0, r * 1.05, .08 * tall, .022)]), trim, .014, 900, .007, 10, seed, 6, .035, .010, rough=.6, area=ar))
    for s in (-1, 1): out.append(clay("rib", lambda P: s_path(P, [(s * r * .62, -r * .78, .07 * tall, .014), (s * r * .62, 0, .245 * tall, .02), (s * r * .60, r * .82, .07 * tall, .014)]), trim, .012, 420, .005, 10, seed, rough=.6, area=ar))
    T = rotm(-24, 0, 0); p = V(0, -r * 1.06, .135 * tall)
    out.append(clay("badge", lambda P: s_puck(P, p, .092, .022, T @ V(0, -1, 0), .018), trim, .010, 700, .004, 10, seed, 3, .03, .005, rough=.6, area=ar))
    e = p + T @ V(0, -.026, 0)
    out.append(clay("flame", lambda P: s_path(P, [(*(e + T @ V(0, 0, -.022)), .034), (*(e + T @ V(.006, 0, .02)), .022), (*(e + T @ V(-.008, 0, .058)), .008)], n=4), c, .008, 260, .002, 10, seed, rough=.6, area=ar))
    return out


def arm(pts, c, seed=0, step=.017, target=1500, folds=1.0):
    """sleeve: thick sausage with squeezed folds"""
    q = curve([(*p[:3], p[3]) for p in pts], 7); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))])
    q[:, 3] *= 1 + folds * .055 * np.sin(L * 52 + seed)
    m = q[:, 3].max() + .05
    return clay("sleeve", lambda P: s_path(P, q, bend=False), c, step, target, .009, 7, seed, 8, .05, .012, lo=q[:, :3].min(0) - m, hi=q[:, :3].max(0) + m)


def boots(places, c=BOOT, s=1.0, sole="#6b5a4a", target=1300):
    out = []
    for i, (x, y, yaw) in enumerate(places):
        o = [clay("boot", lambda P: np.maximum(join_soft(join_soft(s_egg(P, (0, -.13, .10), (.155, .19, .125)), s_egg(P, (0, .06, .12), (.125, .14, .14)), .05), s_limb(P, (0, .05, .12), (0, .05, .30), .115, .125), .05), .035 - P[:, 2]), c, .017, target, .008, 7, i, 8, .06, .014, rough=.55),
             clay("sole", lambda P: both(join_soft(s_egg(P, (0, -.13, .04), (.18, .22, .09)), s_egg(P, (0, .07, .04), (.145, .165, .09)), .04), np.abs(P[:, 2] - .028) - .030, .012), sole, .016, target // 3, .004, 9, i, 3, .04, .006),
             clay("top", lambda P: s_torus(P, (0, .05, .30), .118, .032), sole, .016, 360, .005, 11, i, 3, .04, .008)]
        out += place(o, (x, y, 0), (0, 0, yaw), s)
    return out


def button(p, n, c=BRASS, r=.042, seed=0):
    n = unit(n); p = V(*p); fr = frame((0, 0, 1), n); 
    def f(P):
        d = join_soft(s_puck(P, p, r, .013, n, .012), s_torus(P, p + n * .012, r * .78, .009, n), .006)
        for k in (-1, 1): d = cut_soft(d, s_ball(P, p + n * .018 + fr[:, 1] * k * r * .32, r * .20), .004)
        return d
    return clay("button", f, c, .0075, 460, .002, 9, seed, rough=.6, lo=p - r * 1.7, hi=p + r * 1.7)

def surf(fn, x, z, y0=-1.2):
    """front point of a body and its outward direction"""
    ys = np.linspace(y0, .2, 700); d = fn(np.stack([np.full(700, x), ys, np.full(700, z)], 1)); y = ys[np.argmax(d < 0)]; e = .01
    p = V(x, y, z); g = np.array([fn((p + V(*v))[None])[0] - fn((p - V(*v))[None])[0] for v in ((e, 0, 0), (0, e, 0), (0, 0, e))]); return p, unit(g)


def cat(c="#e9dfcf", spot="#6d6470", seed=0):
    ar = ((-.4, -.5, -.3), (.4, .5, .5)); o = []
    body = lambda P: join_soft(s_egg(P, (0, .06, .06), (.15, .20, .11)), s_egg(P, (0, -.14, .17), (.135, .115, .115)), .04)
    def f(P):
        d = body(P)
        for s in (-1, 1):
            d = join_soft(d, s_path(P, [(s * .07, -.15, .24, .055), (s * .105, -.14, .335, .016)]), .02)
            d = join_soft(d, s_path(P, [(s * .10, -.05, .04, .05), (s * .15, -.20, -.02, .042), (s * .13, -.27, -.10, .04)]), .02)
            d = join_soft(d, s_path(P, [(s * .13, .14, .02, .06), (s * .20, .10, -.07, .045)]), .02)
        return d
    a, b = np.array(hexcol(c)), np.array(hexcol(spot))
    def col(P):
        k = np.clip((noise3(P, 6.3, 5) - .56) / .05, 0, 1)[:, None]; return a * (1 - k) + b * k
    o.append(clay("cat", f, c, .011, 3600, .005, 8, seed, 10, .04, .008, col=col, area=ar))
    o.append(clay("tail", lambda P: s_path(P, [(0, .24, .08, .045), (.04, .36, .18, .042), (.10, .34, .36, .04), (.02, .30, .46, .045), (-.06, .34, .50, .03)]), spot, .012, 900, .005, 10, seed, 5, .03, .008, area=((-.4, 0, -.1), (.4, .6, .7))))
    for s in (-1, 1):
        e = V(s * .056, -.225, .215); l = unit((s * .12, -1, .10))
        o += [clay("ce", lambda P: s_ball(P, e, .054), "#e8e25a", .010, 260, 0, 5, seed, rough=.25, lo=e - .08, hi=e + .08), clay("cp", lambda P: s_puck(P, e + l * .052, .020, .008, l, .004), "#17120f", .005, 160, 0, 5, seed, rough=.25, lo=e - .08, hi=e + .08)]
    o.append(clay("cn", lambda P: s_egg(P, (0, -.265, .160), (.026, .02, .018)), "#d9737a", .006, 160, 0, 5, seed, area=ar))
    o.append(clay("cm", lambda P: s_egg(P, (0, -.245, .115), (.035, .02, .026)), "#54161c", .007, 160, 0, 5, seed, area=ar))
    return o


def nozzle(a, b, col=BRASS, grips=RED, r=.05, seed=0, step=.012, target=2600):
    """nozzle from a (hose) to b (tip): a fat turned lump"""
    a, b = V(*a), V(*b); n = unit(b - a); L = np.linalg.norm(b - a); m = r * 3.2
    lo, hi = np.minimum(a, b) - m, np.maximum(a, b) + m
    def f(P):
        d = s_limb(P, a, a + n * L * .62, r * 1.05, r * .9)
        d = join_soft(d, s_limb(P, a + n * L * .60, b - n * r * .5, r * .95, r * .82), .02)
        for t, rr, w in ((.06, 1.25, .30), (.60, 1.35, .34), (.985, .92, .30)): d = join_soft(d, s_torus(P, a + n * L * t, r * rr * .86, r * w, n), .012)
        return cut_soft(d, s_limb(P, b - n * r * 1.6, b + n * r, r * .44, r * .54), .012)
    dk, bc = np.array(hexcol("#2a1d18")), np.array(hexcol(col))
    def c(P): k = np.clip((.004 - s_limb(P, b - n * r * 1.6, b + n * r, r * .44, r * .54)) / .01, 0, 1)[:, None]; return bc * (1 - k) + dk * k
    return [clay("nozzle", f, col, step, target, .006, 8, seed, 8, .05, .008, rough=.5, col=c, lo=lo, hi=hi),
            clay("grip", lambda P: both(s_limb(P, a, b, r * 1.22), np.abs((P - a) @ n - L * .33) - L * .20, .02), grips, step, target // 3, .005, 9, seed, 5, .04, .006, lo=lo, hi=hi)]


def hose(pts, c=HOSE, r=.055, seed=0, step=.018, target=2400, every=.30, n=7, ring=150):
    """a rolled sausage with rings of cream clay pressed around it. Gives a list"""
    q = curve([(*p[:3], p[3] if len(p) > 3 else r) for p in pts], n); lo, hi = q[:, :3].min(0) - .3, q[:, :3].max(0) + .3
    o = [clay("hose", lambda P: s_path(P, q, bend=False), c, step, target, .006, 8, seed, 10, .05, .010, lo=lo, hi=hi)]
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]); T = np.gradient(q, axis=0)
    for s in np.arange(every * .6, L[-1] - .03, every):
        p = np.array([np.interp(s, L, q[:, k]) for k in range(4)]); t = unit([np.interp(s, L, T[:, k]) for k in range(3)]); m = p[3] + .05
        if p[3] > .075: continue
        o.append(clay("ring", lambda P: s_torus(P, p[:3], p[3] - .004, .017, t, (1, 1)), HOSE2, min(.016, step), ring, .003, 9, seed, 2, .03, .004, lo=p[:3] - m, hi=p[:3] + m))
    return o
