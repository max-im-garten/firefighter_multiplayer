"""The brigade: four hand-kneaded volunteers, your own hands, and a cat."""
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


# ---------- the four volunteers ----------
def chief():
    """round, blissful, red moustache, thumb up, mug in hand, cat on the helmet"""
    coat = lambda P: join_soft(join_soft(s_egg(P, (0, .0, .66), (.54, .47, .42)), s_egg(P, (0, .0, 1.0), (.42, .37, .30)), .18), s_limb(P, (-.36, 0, 1.04), (.36, 0, 1.04), .15), .10)
    o = [clay("coat", coat, NAVY, .02, 5200, .012, 4, 1, 26, .08, .018, area=((-.8, -.8, 0), (.8, .8, 1.6)))]
    a = dict(area=((-.8, -.8, 0), (.8, .8, 1.6)))
    hem = lambda P: .34 + .03 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 3)
    o.append(clay("hem", band(coat, hem, .055, .03, .025), YEL, .018, 2000, .006, 8, 2, 14, .05, .010, **a))
    o.append(clay("belt", band(coat, lambda P: .60 + .02 * P[:, 0], .048, .024, .014), "#6a3f2a", .017, 2000, .004, 8, 3, 10, .05, .008, **a))
    p, n = surf(coat, .03, .60); F = frame((1, 0, 0), n); p = p + n * .03
    o.append(clay("buckle", lambda P: cut_soft(s_slab(P, p, (.105, .085, .022), F, .02), s_slab(P, p, (.062, .045, .08), F, .02), .008), BRASS, .010, 900, .004, 9, 3, 4, .03, .006, rough=.5, lo=p - .2, hi=p + .2))
    placket = lambda P: both(coat(P) - .018, both(np.abs(P[:, 0] - .02) - .085, P[:, 1], .01), .012)
    o.append(clay("placket", placket, "#3a527a", .016, 1700, .004, 8, 4, 8, .05, .007, lo=(-.12, -.7, .3), hi=(.16, 0, 1.25)))
    for i, z in enumerate((.42, .76, .92, 1.07)):
        p, n = surf(coat, .02 + .012 * (-1) ** i, z); o.append(button(p + n * .034, n, seed=i))
    for s in (-1, 1):  # pockets
        p, n = surf(coat, s * .27, .84); F = frame((1, 0, 0), n) @ rotm(0, 0, s * 6)
        o.append(clay("pocket", lambda P: join_soft(s_slab(P, p + n * .012, (.10, .085, .022), F, .022), s_slab(P, p + n * .03 + F[:, 1] * .07, (.11, .032, .02), F, .018), .004), "#3a527a", .012, 800, .004, 9, 5, 4, .04, .007, lo=p - .2, hi=p + .2))
    o.append(clay("collar", lambda P: s_torus(P, (0, -.03, 1.17), .25, .065, (0, -.12, 1), (1.15, 1.0)), YEL, .017, 1500, .008, 8, 6, 12, .05, .012, **a))
    o += [clay("trouser", lambda P: s_limb(P, (s * .21, 0, .22), (s * .22, .02, .46), .155, .18), "#28375220"[:7], .022, 700, .008, 6, 7, 5, .06, .010) for s in (-1, 1)]
    o += boots([(-.24, -.02, -14), (.25, -.04, 16)], s=1.12)
    # right arm (left in the picture): thumb up
    o.append(arm([(-.36, 0, 1.03, .15), (-.60, -.06, .86, .14), (-.72, -.25, .84, .125), (-.67, -.43, 1.0, .105)], NAVY, 1, target=2200))
    o += grip((-.66, -.56, 1.165), (0, -.25, .97), .022, (-.67, -.44, 1.03), YEL, 1.12, thumb=1, up=(-.12, -.05, 1), step=.011, target=3600, seed=2, cuff=YEL)
    # left arm: mug
    c = V(.42, -.66, .96)
    o.append(arm([(.36, 0, 1.03, .15), (.62, -.08, .82, .14), (.70, -.32, .78, .125), (.62, -.48, .88, .105)], NAVY, 3, target=2200))
    o += grip(c, (0, -.05, 1), .085, (.60, -.52, .92), YEL, 1.08, thumb=1, step=.011, target=3600, seed=4, cuff=YEL, curl=200)
    mug = lambda P: cut_soft(join_soft(s_puck(P, c + V(0, 0, .055), .096, .17, (0, -.05, 1), .02), s_torus(P, c + V(0, 0, .21), .092, .022), .01), s_puck(P, c + V(0, 0, .20), .070, .12, (0, -.05, 1), .01), .012)
    o.append(clay("mug", mug, "#58b8a8", .011, 1500, .004, 8, 5, 6, .04, .006, rough=.45, lo=c - .22, hi=c + .32))
    o.append(clay("coffee", lambda P: s_puck(P, c + V(0, 0, .185), .074, .012, (0, -.05, 1), .005), "#4a2a1a", .010, 200, .002, 9, 5, rough=.25, lo=c - .22, hi=c + .32))
    h = head("#f0b497", .37, .33, .30, nose=("#e27a62", (0, -.40, .02), (.135, .125, .118)), eye=.108, eyes=((-.10, -.25, .175), (.10, -.25, .175)), look=((-.05, -1, .12), (.0, -1, .16)), iris="#3f7f8c",
             lids=((.50, -17), (.44, 17)), lidcol="#e39a80", mouth=((.01, -.33, -.222), (.185, .11, .082), 4, 0, -3), browcol="#5e3b2c",
             brows=[[(-.255, -.30, .265, .022), (-.15, -.365, .335, .040), (-.045, -.385, .345, .024)], [(.045, -.385, .350, .024), (.15, -.365, .345, .040), (.255, -.30, .275, .022)]], ears=.105, seed=3, target=6200)
    for s in (-1, 1):  # moustache
        h.append(clay("mous", lambda P: s_path(P, [(s * .02, -.385, -.075, .046), (s * .13, -.405, -.095, .070), (s * .26, -.36, -.110, .062), (s * .38, -.28, -.055, .042), (s * .43, -.26, .045, .022)]), "#5e3b2c", .013, 2000, .012, 11, 4 + s, 14, .035, .012, area=((-.6, -.6, -.4), (.6, .1, .3))))
    hm = helmet(RED, YEL, .37, seed=1, target=4200); place(hm, (0, .10, .345), (-13, 0, 0)); ct = place(cat(), (.02, .05, .285 + .325), (0, 0, -14), 1.0)
    place(h + hm + ct, (0, -.05, 1.44), (0, 4, 0)); return o + h + hm + ct


def rookie():
    """long and thin, orange plaits, looks into the nozzle to see why no water comes. The bulge in the hose knows why"""
    ar = dict(area=((-.7, -.7, .3), (.7, .7, 1.5)))
    shirt = lambda P: join_soft(join_soft(s_egg(P, (0, 0, .80), (.31, .27, .33)), s_egg(P, (0, .01, 1.05), (.25, .22, .24)), .12), s_limb(P, (-.24, .0, 1.12), (.24, .0, 1.12), .115), .07)
    c1, c2 = np.array(hexcol("#efe3c8")), np.array(hexcol("#3d8f92"))
    stripes = lambda P: c1 + (c2 - c1) * np.clip(np.sin((P[:, 2] + .03 * np.sin(P[:, 0] * 9)) * 52) * 5 + .5, 0, 1)[:, None]
    o = [clay("shirt", shirt, "#efe3c8", .015, 3600, .008, 5, 1, 12, .06, .010, **ar)]
    for i in range(5): o.append(clay("stripe", band(shirt, lambda P, i=i: .955 + i * .072 + .02 * np.sin(P[:, 0] * 6 + i), .017, .009, .008), "#3d8f92", .014, 900, .003, 7, i, 5, .04, .005, **ar))
    pants = lambda P: join_soft(s_egg(P, (0, 0, .72), (.335, .295, .27)), np.minimum(s_limb(P, (-.15, 0, .62), (-.17, 0, .30), .15, .13), s_limb(P, (.15, 0, .62), (.17, 0, .30), .15, .13)), .07)
    bib = lambda P: both(join_soft(shirt(P) - .022, s_egg(P, (0, 0, .78), (.335, .295, .31)), .03), both(both(P[:, 1] + .03, np.abs(P[:, 0]) - .175, .02), P[:, 2] - 1.03, .02), .014)
    def dung(P): return join_soft(both(pants(P), P[:, 2] - .90, .02), both(bib(P), .8 - P[:, 2], .01), .015)
    o.append(clay("dungarees", dung, OCHRE, .017, 5200, .009, 5, 2, 22, .06, .013, area=((-.7, -.7, .1), (.7, .7, 1.4))))
    o.append(clay("waist", band(pants, .885, .032, .018, .012), "#b87824", .016, 1100, .004, 9, 2, 8, .04, .006, **ar))
    for s in (-1, 1):  # straps
        q = []
        for x, z in ((s * .13, .99), (s * .145, 1.10), (s * .16, 1.19)): p, n = surf(shirt, x, z); q.append((*(p + n * .012), .034))
        q += [(s * .17, .02, 1.255, .034), (s * .12, .20, 1.12, .034), (s * .05, .25, .92, .034)]
        o.append(clay("strap", lambda P: s_path(P, q), OCHRE, .014, 900, .004, 10, 3 + s, 6, .04, .006, **ar)); p, n = surf(shirt, s * .13, .985); o.append(button(p + n * .052, n, BRASS, .045, seed=s + 2))
    p, n = surf(dung, 0, .86); F = frame((1, 0, 0), n)
    o.append(clay("pocket", lambda P: s_slab(P, p + n * .01, (.10, .075, .022), F, .022), "#c98629", .012, 700, .004, 9, 5, 4, .04, .008, lo=p - .2, hi=p + .2))
    for k in (0, 1):  # a spanner and a pencil in the pocket
        x = -.03 + .065 * k; o.append(clay("tool", lambda P: s_path(P, [(*(p + n * .02 + V(x, 0, .02)), .016), (*(p + n * .035 + V(x * 1.6, 0, .145)), .018 + .012 * k)], n=3), ("#d9574a", "#9aa3a8")[k], .008, 260, .002, 9, 5, rough=.5, lo=p - .25, hi=p + .25))
    o += boots([(-.19, -.02, -20), (.21, 0, 12)], "#c23a30", 1.12, "#efe3c8")
    o.append(clay("neck", lambda P: s_limb(P, (0, 0, 1.18), (0, -.02, 1.36), .105), "#bd7d51", .016, 400, .004, 8, 2))
    # nozzle in the right hand (left in the picture), pointing at her eye
    na, nb = V(-.60, -.50, .96), V(-.27, -.47, 1.48); nd = unit(nb - na)
    o += nozzle(na, nb, "#c5cbca", RED, r=.068, seed=3)
    g = na + nd * .15
    o.append(arm([(-.23, 0, 1.12, .115), (-.48, -.03, .96, .105), (-.72, -.16, .90, .098), (-.76, -.36, .98, .088)], "#efe3c8", 1, target=2000))
    o += grip(g, nd, .080, (-.735, -.40, 1.02), "#6fae5e", 1.05, thumb=1, step=.011, target=3600, seed=6, cuff="#6fae5e", curl=215)
    # hose with the bulge, held by the left hand
    hz = V(.34, -.50, .93)
    o += (hose([(*(na + nd * .02), .05), (*(na - nd * .16), .052), (-.60, -.56, .70, .056), (-.46, -.60, .50, .056), (-.34, -.62, .43, .072), (-.24, -.64, .40, .150), (-.11, -.65, .38, .178), (.02, -.64, .41, .145), (.12, -.61, .47, .068), (.25, -.57, .68, .054), (*hz, .052), (.42, -.44, 1.06, .055), (.60, -.30, 1.02, .055), (.70, -.16, .72, .055), (.70, -.1, .36, .055)], step=.016, target=4600))
    o += (hose([(.70, -.1, .36, .055), (.70, -.08, .12, .055), (.85, -.16, .055, .055), (1.3, -.3, .055, .055), (1.9, -.1, .055, .055), (2.6, .4, .055, .055), (3.6, .6, .055, .055)], step=.028, target=1500, seed=3))
    o.append(clay("drop", lambda P: s_path(P, [(*(nb + V(.01, -.03, .005)), .012), (*(nb + V(.012, -.04, -.05)), .030)], n=3), "#7cc7ea", .008, 260, 0, 9, 1, rough=.2, lo=nb - .15, hi=nb + .15))
    ht = unit(V(.42, -.44, 1.06) - V(.26, -.55, .82))
    o.append(arm([(.23, 0, 1.12, .115), (.46, .0, .94, .105), (.60, -.16, .84, .098), (.53, -.36, .86, .088)], "#efe3c8", 5, target=2000))
    o += grip(hz, ht, .052, (.52, -.40, .87), "#6fae5e", 1.05, thumb=1, step=.011, target=3400, seed=8, cuff="#6fae5e")
    at = V(-.225, -.44, 1.52) - V(0, -.04, 1.62)
    h = head("#c98a5c", .245, .245, .33, nose=("#b8663f", ((0, -.20, .03, .05), (0, -.36, .0, .058), (0, -.50, -.05, .078)), None), eye=.118, eyes=((-.10, -.16, .20), (.10, -.16, .20)),
             look=((.10, -1, -.42), (-.75, -1, -.40)), iris="#7a4a9c", lids=((.72, 6), (.30, -14)), lidcol="#b5764a", mouth=((.02, -.225, -.185), (.115, .09, .055), 2, 0, -8), browcol="#e8782a",
             brows=[[(-.21, -.23, .35, .018), (-.11, -.29, .385, .03), (-.02, -.30, .365, .018)], [(.03, -.30, .35, .018), (.12, -.30, .335, .03), (.22, -.23, .305, .018)]], ears=.095, seed=5, target=5600, jaw=((0, -.02, -.16), (.235, .235, .20)))
    for s in (-1, 1):  # plaits: twisted ropes sticking out
        P0 = [(s * .20, .06, .10), (s * .36, .05, .13), (s * .52, .0, .05), (s * .60, -.05, -.10), (s * .66, -.06, -.22)]
        q = curve([(*p, .06) for p in P0], 9); t = np.linspace(0, 1, len(q))
        for k in (0, 1):
            ph = t * 17 + math.pi * k; w = .038 * (1 - .35 * t); tw = q.copy(); tw[:, 0] += w * np.sin(ph) * .5; tw[:, 1] += w * np.cos(ph); tw[:, 2] += w * np.sin(ph); tw[:, 3] = .050 * (1 - .3 * t)
            h.append(clay("plait", lambda P: s_path(P, tw, bend=False), ("#e8782a", "#f59340")[k], .012, 1500, .005, 11, k, 6, .03, .007, area=((-.9, -.4, -.5), (.9, .4, .5))))
        e = V(*P0[-1]); h.append(clay("bow", lambda P: s_torus(P, e + V(-s * .02, 0, .05), .042, .022, (s * .4, 0, -1)), "#3d8f92", .010, 300, .003, 9, 1, lo=e - .2, hi=e + .2))
        h.append(clay("tuft", lambda P: s_path(P, [(*(e), .035), (*(e + V(s * .02, 0, -.07)), .055), (*(e + V(s * .05, 0, -.15)), .012)]), "#f59340", .012, 400, .004, 9, 1, 4, .03, .008, lo=e - .25, hi=e + .25))
    hm = helmet(YEL, RED, .345, seed=2, target=4200); place(hm, (.03, .105, .365), (-14, 13, 0))
    place(h + hm, (0, -.04, 1.60), (4, -8, -6)); return o + h + hm


def worker(file_nozzle):
    """colleague A at work: leaning back, legs apart. Seen from behind most of the time. Returns the tip of the nozzle"""
    ar = dict(area=((-.8, -.8, .1), (.8, .9, 1.7)))
    B = lambda P: loc(P, (0, .06, .55), rotm(-13, 0, 0))  # upper body leans back (to +Y)
    coat0 = lambda P: join_soft(join_soft(s_egg(P, (0, 0, .10), (.40, .36, .36)), s_egg(P, (0, 0, .42), (.35, .31, .28)), .15), s_limb(P, (-.30, 0, .50), (.30, 0, .50), .14), .08)
    coat = lambda P: coat0(B(P)); up = lambda x, y, z: V(0, .06, .55) + rotm(-13, 0, 0) @ V(x, y, z)
    o = [clay("coat", coat, NAVY, .02, 3400, .011, 4, 11, 22, .08, .017, **ar)]
    for z, c, w in ((-.14, YEL, .05), (.12, CREAM, .035)): o.append(clay("band", lambda P: both(coat(P) - .022, np.abs(B(P)[:, 2] - z) - w, .015), c, .018, 1300, .005, 8, 2, 8, .05, .008, **ar))
    for s in (-1, 1):
        o.append(clay("strap", lambda P: both(coat(P) - .028, both(np.abs(B(P)[:, 0] - s * (.17 - .30 * np.maximum(0, .5 - B(P)[:, 2]) * (B(P)[:, 1] > 0))) - .038, .12 - B(P)[:, 2], .01), .014), "#6a3f2a", .017, 900, .004, 8, 2, 4, .05, .006, **ar))
    p = up(-.02, .36, .20); o += [clay("tank", lambda P: s_limb(P, up(0, .40, .12), up(0, .37, .50), .125, .12), "#d8d2c4", .017, 1300, .006, 8, 1, 10, .06, .012, rough=.5), clay("tankband", lambda P: s_torus(P, up(0, .39, .30), .122, .024, up(0, .37, .5) - up(0, .40, .12)), RED, .014, 500, .003, 8, 1), clay("valve", lambda P: s_path(P, [(*up(0, .37, .60), .05), (*up(.0, .36, .68), .035)]), BRASS, .013, 260, .004, 9, 1, rough=.5)]
    hipz = .52
    for s, (kx, ky), (fx, fy, yaw) in ((-1, (-.34, -.16), (-.42, -.30, -16)), (1, (.32, .14), (.42, .42, 28))):
        o.append(clay("leg", lambda P: s_path(P, [(s * .19, .04, hipz, .185), (kx, ky, .40, .155), (fx, fy, .22, .13)]), "#28374f", .02, 900, .009, 6, 3, 6, .06, .012)); o += boots([(fx, fy, yaw)], s=1.1, target=1000)
    o.append(clay("collar", lambda P: s_torus(B(P), (0, 0, .64), .20, .058), YEL, .017, 900, .006, 8, 6, 7, .05, .01, **ar))
    na, nb = V(.02, -.42, 1.02), V(.05, -.86, 1.22); nd = unit(nb - na); o += nozzle(na, nb, "#c5cbca", RED, r=.055, seed=4, target=1500)
    g1, g2 = na + nd * .14, na - nd * .16 + V(0, 0, -.02)
    o.append(arm([(*up(-.30, 0, .50), .135), (-.50, -.05, .92, .125), (-.42, -.34, .90, .115), (-.22, -.50, 1.0, .10)], NAVY, 1, target=1300)); o += grip(g1, nd, .06, (-.19, -.50, 1.02), YEL, 1.1, thumb=1, step=.014, target=2200, cuff=YEL, seed=3)
    o.append(arm([(*up(.30, 0, .50), .135), (.54, .06, .92, .125), (.46, -.16, .84, .115), (.25, -.27, .90, .10)], NAVY, 2, target=1300)); o += grip(g2, nd, .055, (.21, -.28, .92), YEL, -1.1, thumb=1, step=.014, target=2200, cuff=YEL, seed=4)
    o += (hose([(*na, .05), (*g2, .052), (.02, -.02, .74 - .06, .055), (.10, .28, .52, .055), (.12, .42, .20, .055), (.0, .7, .06, .055), (-.3, 1.1, .055, .055)], target=1500))
    h = head("#e9b183", .32, .30, .29, eye=.10, eyes=((-.09, -.22, .16), (.09, -.22, .16)), lids=((.6, 0), (.6, 0)), look=((0, -1, -.1), (0, -1, -.1)), mouth=((0, -.30, -.17), (.13, .09, .05), 4, 0, 0), brows=[], ears=.10, seed=7, step=.016, target=2600)
    h.append(clay("hair", lambda P: both(s_egg(P, (0, .03, .0), (.345, .325, .31)), -P[:, 1] + .02, .03), "#5a3524", .017, 1500, .016, 9, 3, 16, .04, .014, area=((-.6, -.6, -.6), (.6, .6, .6))))
    hm = helmet("#3f8f86", CREAM, .36, seed=3, target=2400, step=.017); place(hm, (0, .03, .20), (-8, 0, 0)); c = up(0, -.02, .90); place(h + hm, tuple(c), (10, 0, 4))
    o += h + hm; return o, nb


def sausage_man():
    """colleague B: sits in a deck chair in striped trunks, boots and helmet, toasts a sausage. Fork tip at about -Y 2.0"""
    skin = "#eeb08e"; ar = dict(area=((-.8, -.8, .1), (.8, .9, 1.7))); Rb = rotm(-24, 0, 0); B = lambda P: loc(P, (0, .16, .48), Rb); up = lambda x, y, z: V(0, .16, .48) + Rb @ V(x, y, z)
    belly = lambda P: join_soft(join_soft(s_egg(B(P), (0, -.05, .22), (.42, .40, .36)), s_egg(B(P), (0, 0, .50), (.36, .29, .24)), .14), s_limb(B(P), (-.28, 0, .56), (.28, 0, .56), .13), .08)
    c1, c2 = np.array(hexcol(CREAM)), np.array(hexcol(RED))
    o = [clay("belly", belly, CREAM, .02, 2600, .009, 5, 21, 14, .07, .012, **ar)]
    for i in range(6): o.append(clay("stripe", lambda P: both(belly(P) - .012, np.abs(B(P)[:, 2] - .04 - i * .115 - .02 * np.sin(P[:, 0] * 5 + i)) - .028, .01), RED, .017, 900, .004, 7, i, 6, .05, .006, **ar))
    for s in (-1, 1):
        o.append(clay("thigh", lambda P: s_path(P, [(s * .18, .10, .50, .185), (s * .27, -.38, .60, .15), (s * .30, -.50, .46, .13), (s * .32, -.56, .24, .115)]), skin, .018, 1400, .008, 6, 3, 8, .06, .012, **ar))
        o.append(clay("trunk", lambda P: s_path(P, [(s * .17, .12, .49, .205), (s * .22, -.16, .57, .185)]), RED, .018, 800, .008, 6, 3, 6, .06, .012, **ar)); o += boots([(s * .33, -.60, s * 14)], YEL, 1.1, RUBBER, 1000)
    # fork with a sausage, held in the right hand, left hand behind... the left holds a bun
    fa, fb = V(-.42, -.30, .80), V(-.20, -1.85, 1.30); fd = unit(fb - fa)
    o.append(clay("fork", lambda P: join_soft(np.minimum(s_path(P, [(*(fa - fd * .12), .022), (*(fa + fd * .8 + V(0, 0, .03)), .018), (*fb, .015)]), np.minimum(s_path(P, [(*fb, .013), (*(fb + V(.07, -.06, .02)), .013), (*(fb + V(.06, -.22, .06)), .010)]), s_path(P, [(*fb, .013), (*(fb + V(-.05, -.07, .02)), .013), (*(fb + V(-.05, -.22, .08)), .010)]))), s_ball(P, fa - fd * .13, .038), .01), "#9aa0a2", .011, 1500, .002, 8, 3, rough=.45, lo=(-.65, -2.2, .6), hi=(.05, 0, 1.6)))
    sc = fb + V(0, -.17, .06); bk, sa = np.array(hexcol("#4b2317")), np.array(hexcol("#c25a35"))
    o.append(clay("sausage", lambda P: s_path(P, [(*(sc + V(-.31, .04, .08)), .035), (*(sc + V(-.24, .03, .03)), .085), (*sc, .092), (*(sc + V(.24, .03, .03)), .085), (*(sc + V(.31, .04, .08)), .035)]), "#c25a35", .012, 1300, .004, 8, 3, 3, .04, .006, rough=.35, col=lambda P: sa + (bk - sa) * np.clip((np.sin(P[:, 0] * 52) - .55) * 4, 0, 1)[:, None], lo=sc - .5, hi=sc + .5))
    g = fa + fd * .10
    o.append(arm([(*up(-.28, 0, .56), .13), (-.52, .10, .78, .12), (-.58, -.08, .72, .108), (-.50, -.20, .76, .09)], CREAM, 1, target=1300, folds=.5)); o += grip(g, fd, .026, (-.52, -.18, .74), YEL, 1.05, thumb=1, step=.014, target=2200, cuff=YEL, seed=3)
    o.append(arm([(*up(.28, 0, .56), .13), (.56, .18, .78, .12), (.62, -.02, .66, .108), (.58, -.18, .66, .09)], CREAM, 2, target=1300, folds=.5))
    bc = V(.55, -.36, .74); o += grip(bc, (1, -.3, 0), .05, (.59, -.20, .68), YEL, 1.05, thumb=-1, step=.014, target=2000, cuff=YEL, seed=4, curl=150)
    o.append(clay("bun", lambda P: cut_soft(s_egg(P, bc + V(0, -.02, .05), (.19, .09, .08)), s_slab(P, bc + V(0, -.02, .12), (.3, .018, .08), None, .01), .012), "#dba254", .013, 900, .004, 8, 3, 4, .04, .006, area=((0, -.8, .4), (1, 0, 1.2))))
    h = head(skin, .31, .29, .29, nose=("#e27a62", (0, -.33, .0), (.12, .12, .11)), eye=.10, eyes=((-.09, -.22, .16), (.09, -.22, .16)), lids=((.05, 0), (.05, 0)), look=((0, -1, .1), (0, -1, .1)), mouth=((0, -.29, -.17), (.16, .10, .055), 3, 0, 0), brows=[], ears=.12, seed=8, step=.016, target=2600)
    hm = helmet("#e8782f", CREAM, .35, seed=4, target=2400, step=.017); place(hm, (0, .05, .21), (-10, -6, 0)); place(h + hm, tuple(up(0, -.05, .93)), (14, 0, -8)); o += h + hm
    # deck chair: rolled frame and a sagging striped cloth
    wood = "#b9824e"
    for s in (-1, 1):
        x = s * .47
        for q in ([(x, .86, 1.22, .036), (x, .10, .42, .04), (x, -.42, .04, .036)], [(x * .92, .62, .04, .036), (x * .92, .10, .40, .036), (x * .92, -.36, .52, .036)]): o.append(clay("frame", lambda P: s_path(P, q, bend=False), wood, .016, 620, .008, 9, 3, 6, .04, .010, area=((-.8, -.8, -.1), (.8, 1.1, 1.5))))
    for y, z in ((.86, 1.22), (-.36, .52), (.62, .05)): o.append(clay("bar", lambda P: s_limb(P, (-.52, y, z), (.52, y, z), .036), wood, .016, 420, .008, 8, 4, 4, .04, .010, area=((-.8, -.8, -.1), (.8, 1.1, 1.5))))
    q = curve([(0, .86, 1.21, .02), (0, .72, .74, .02), (0, .50, .32, .02), (0, .06, .20, .02), (0, -.36, .50, .02)], 8); blue = np.array(hexcol("#3d8f92"))
    def cloth(P): R = P.copy(); R[:, 0] = 0; return both(s_path(R, q, bend=False), np.abs(P[:, 0]) - .40, .02)
    o.append(clay("cloth", cloth, CREAM, .02, 1500, .003, 6, 3, 6, .08, .010, area=((-.6, -.6, .1), (.6, 1.1, 1.4))))
    for i in range(4): x0 = -.30 + i * .20; o.append(clay("cloths", lambda P: both(cloth(P) - .010, np.abs(P[:, 0] - x0 - .012 * np.sin(P[:, 2] * 7 + i)) - .042, .008), "#3d8f92", .017, 700, .002, 6, 3, 4, .06, .006, area=((-.6, -.6, .1), (.6, 1.1, 1.4))))
    place(o, (0, 0, .56)); rng = np.random.RandomState(4)
    for i in range(6): y = -.86 + i * .385; z = .47 + rng.uniform(-.015, .015); o.append(clay("plank", lambda P: s_slab(P, (rng.uniform(-.04, .04) * 0, y, z), (.80 + .05 * math.sin(i * 2.3), .185, .065), rotm(0, 1.5 * math.sin(i * 3.1), 2.5 * math.sin(i * 1.7)), .06), ("#c08a52", "#a9743f", "#cf9c62")[i % 3], .024, 700, .012, 4, i, 7, .08, .014, area=((-1.1, -1.3, .2), (1.1, 1.5, .8))))
    for x in (-.62, .62):
        for y in (-.72, .92): o.append(clay("leg", lambda P: s_limb(P, (x * 1.05, y * 1.05, .06), (x, y, .42), .13, .11), "#8f6238", .024, 420, .014, 5, int(x * 9 + y * 5) % 50, 5, .07, .014, area=((-1.1, -1.3, -.2), (1.1, 1.5, .8))))
    return o


def my_hands():
    """camera space: x right, y forward (+Y), z up. Tip of the nozzle at (.32,.95,-.22)"""
    b = V(.32, .95, -.22); a = V(.58, .52, -.43); d = unit(b - a); o = nozzle(a, b, "#c5cbca", RED, r=.048, seed=9, step=.009, target=5000)
    q = [(*(a + d * .02), .042), (*(a - d * .12), .043), (.72, .24, -.62, .045), (.84, .05, -.90, .046)]
    o += (hose(q, r=.045, step=.010, target=3000, seed=2))
    g1, g2 = a + d * .285, a + d * .035
    w1, w2 = g1 + V(-.165, -.085, -.055), g2 + V(.135, -.07, -.085)
    o += grip(g1, d, .052, w1, YEL, -.80, thumb=-1, step=.0075, target=6000, seed=12, cuff=None, curl=205)
    o += grip(g2, d, .046, w2, YEL, -.80, thumb=1, step=.0075, target=6000, seed=17, cuff=None, curl=205)
    for w, e, sh, sd in ((w1, V(.15, .38, -.60), V(.04, .22, -.90), 1), (w2, V(.80, .33, -.66), V(.92, .20, -.92), 2)):
        n = unit(e - w)
        for k, (off, R, r) in enumerate(((.0, .052, .027), (.030, .058, .027))): o.append(clay("cuff", lambda P: s_torus(P, w + n * off, R, r, n), YEL, .010, 1500, .004, 12, sd + k, 7, .035, .007, lo=w - .16, hi=w + .16))
        o.append(clay("band", lambda P: s_torus(P, w + n * .10, .062, .028, n), CREAM, .010, 1500, .004, 12, sd, 7, .035, .007, lo=w - .24, hi=w + .24))
        o.append(arm([(*(w + n * .04), .064), (*(w + n * .14), .080), (*e, .098), (*sh, .11)], NAVY, sd, .012, 3800))
    return o


PARTS = {}
def build(which):
    new()
    clay_mod.Q = {"chief": .50, "rookie": .46, "worker": .42, "sausage": .40, "hands": .48}[which]
    if which == "chief": finish(chief(), "chief", .5, .8)
    if which == "rookie": finish(rookie(), "rookie", .5, .8)
    if which == "worker": o, tip = worker(None); finish(o, "worker", .5, .8); print("tip", tip)
    if which == "sausage": finish(sausage_man(), "sausage", .5, .8)
    if which == "hands": finish(my_hands(), "hands", .22, .75, ground=False)
