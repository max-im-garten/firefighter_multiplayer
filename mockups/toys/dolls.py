"""Peg dolls: one turned body, round head, painted face, stick arms, ball hands. Built facing -Y, standing on z = 0"""
from wood import *
RED, MUST, NAVY, CREAM, TEAL, LEAF, RAW, INK, GLOVE = "#c4291f", "#f2bd1c", "#2b487a", "#f3e6cb", "#2f8f8d", "#6f9f45", "#dcb27a", "#1b1a1f", "#2f8583"
SILV, GING, SKIN, SKIN2, SKIN3 = "#e9e4cf", "#c2571a", "#ecbd8b", "#f0c79c", "#8d5a34"


def surf(prof, r=.02):
    P, _ = fillet([tuple(p) for p in prof], r, closed=False); h = np.maximum.accumulate(P[:, 1] + np.arange(len(P)) * 1e-7)
    return lambda x, z: -np.sqrt(np.maximum(np.interp(z, h, P[:, 0]) ** 2 - x ** 2, 1e-5))


def fist(axis, wrist, s=1.0, col=GLOVE, flip=1, seg=8, kind="paint", thumb=-215):
    """wooden hand around a stick through (0,0,0) with direction axis: round palm, four bent pegs as fingers, thumb from the other side. The arm comes from `wrist`"""
    b = turn([(0, -.095), (.080, -.095, .035), (.086, .095, .035), (0, .095)], .03, seg * 2, col=col, kind=kind).at((0, .008, -.052), aim((1, 0, 0))); b.v[:, 2] = -.052 + (b.v[:, 2] + .052) * .82; q = [b]
    def bent(x, a0, a1, r, t, dx=0, n=9): pts = [(x + dx * k / (n - 1), r * math.cos(math.radians(a0 + (a1 - a0) * k / (n - 1))), r * math.sin(math.radians(a0 + (a1 - a0) * k / (n - 1)))) for k in range(n)]; e = lambda u: t * (1 if u < .86 else max(.02, 1 - ((u - .86) / .14) ** 2) ** .5); p = sweep(pts, e, seg, 2, col=col, kind=kind); p.g = p.v.copy(); return p
    for i in range(4): x = (i - 1.5) * .050; q.append(bent(x, -65, (196, 206, 206, 190)[i], .073, .0265))
    q.append(bent(-.075 * flip, -100, thumb, .092, .032, .085 * flip)); q.append(dowel((0, .008, -.085), (0, .008, -.15), .050, .046, col=col, kind=kind, seg=seg * 2))
    x = np.array(axis, float); x /= np.linalg.norm(x); z = -np.array(wrist, float); z -= x * (x @ z); z /= np.linalg.norm(z); return group(q, (0, 0, 0), np.stack([x, np.cross(z, x), z], 1), s)


def palm(d, up, s=1.0, col=GLOVE, flip=1, spread=10, kind="paint", bend=0):
    """open hand: round palm, four pegs, thumb. d = where the fingers point, up = where the thumb points"""
    b = turn([(0, -.045), (.092, -.045, .035), (.092, .045, .035), (0, .045)], .035, 24, col=col, kind=kind).at((0, 0, 0), (90, 0, 0)); q = [b, dowel((0, 0, -.05), (0, 0, -.125), .048, .046, col=col, kind=kind, seg=18)]
    for i in range(4): a = math.radians((i - 1.5) * spread); x = (i - 1.5) * .043; q.append(dowel((x, 0, .055), (x + math.sin(a) * .125, -bend, .055 + math.cos(a) * (.125 if i in (1, 2) else .105)), .0235, e=.019, col=col, kind=kind, seg=12))
    q.append(dowel((.06, 0, -.01), (.155, -.02, .055), .029, .026, e=.022, col=col, kind=kind, seg=14))
    z = np.array(d, float); z /= np.linalg.norm(z); x = np.array(up, float); x -= z * (z @ x); x /= np.linalg.norm(x); return group(q, (0, 0, 0), np.stack([x, np.cross(z, x), z], 1), s)


def arm(sh, el, ha, coat, s=1.0, trim=SILV, wrist=.13):
    """coat sleeve in two turned sticks with a bead as elbow; ends `wrist` before the hand"""
    sh, el, ha = (np.array(a, float) for a in (sh, el, ha)); d = ha - el; L = np.linalg.norm(d); d /= L; e = L - wrist * s; k = s
    return [ball(.088 * k, 20, col=coat).at(sh), dowel(sh, el, .068 * k, .060 * k, col=coat, seg=20), ball(.074 * k, 20, col=RAW, kind="raw").at(el),
            turn([(0, 0), (.054 * k, 0, .01), (.066 * k, e - .13 * k, 0), (.069 * k, e - .13 * k, .0), (.071 * k, e - .075 * k, .0), (.080 * k, e - .06 * k, .012), (.086 * k, e, .012), (0, e)], .01, 22, cols=[(e - .13 * k, coat), (e - .07 * k, trim), (9, coat)]).at(el, aim(d)),
            dowel(el + d * (e - .02), ha - d * .06 * k, .034 * k, col=RAW, kind="raw", seg=14)]


def helmet(R, col, shield=CREAM, mark=RED, crest=None, brim=1.45, bell=1.0):
    """turned bowl with brim, comb and a badge. Middle of the head = (0,0,0), radius R"""
    b = .36 * R; pr = [(R * .9, b - .02), (R * brim, b - .06 * R, .012), (R * brim * 1.01, b + .05 * R, .012), (R * 1.19, b + .17 * R, .015), (R * 1.15, b + .24 * R, 0), (R * 1.15, b + .40 * R, 0), (R * 1.13, b + .42 * R, 0),
        *[(R * 1.12 * math.cos(a), b + .42 * R + R * .86 * bell * math.sin(a), 0) for a in np.linspace(.08, math.pi / 2, 12)]]
    h = turn(pr, .012, 34, cols=[(b + .23 * R, col), (b + .41 * R, crest or INK), (9, col)]); y = h.v[:, 1]; out = np.hypot(h.v[:, 0], y) / R; k = np.clip((out - 1.15) / (brim - 1.15), 0, 1) * np.clip(y / R / brim, 0, 1); h.v[:, 1] += k * R * .30; h.v[:, 2] -= k * R * .16
    inside = turn([(R * brim * .97, b - .058 * R), (R * .8, b - .01)][::-1], 0, 40, col=RAW, kind="raw"); 
    top = b + .42 * R; H = R * .86 * bell; out_ = arc(1, 0, 180, 18); c = [(x * R * 1.24, top + z * (H + .17 * R), 0) for x, z, _ in out_] + [(-x * R * .98, top + z * (H - .1 * R), 0) for x, z, _ in out_]
    comb = shape(c, R * .16, .014, r=0, col=crest or col, grain="x").at(rot=(0, 0, 90))
    sh = [(-.30, .42), (0, .52), (.30, .42), (.30, -.02), (0, -.32), (-.30, -.02)]; y0 = -R * 1.27
    badge = [shape([(x * R, z * R, .02) for x, z in sh], .05 * R + .012, .007, col=shield).at((0, y0, b + .60 * R), (-9, 0, 0)), shape([(R * .17 * (1 if i % 2 else .45) * math.sin(i * math.pi / 5 + math.pi), R * .17 * (1 if i % 2 else .45) * -math.cos(i * math.pi / 5 + math.pi) * -1, 0) for i in range(10)], .012, .003, r=0, col=mark).at((0, y0 - .036 * R - .008, b + .68 * R), (-9, 0, 0))]
    return [h, inside, comb, *badge]


def eyes(R, on, x=.36, z=.02, rx=.17, rz=.21, look=(0, 0), pupil=.5, white="#fbf6ea", lid=0, lidcol=None, tilt=0):
    p = []
    for s in (-1, 1):
        o = oval(s * x * R, z * R, rx * R, rz * R, 26); p.append(decal(o, on, white, .002))
        if lid:
            cutz = z * R + rz * R * (1 - 2 * lid); p.append(decal([q for q in oval(s * x * R, z * R, rx * R * 1.1, rz * R * 1.08, 40) if q[1] > cutz - .002] , on, lidcol, .0045)); 
            w = math.sqrt(max(0, 1 - (1 - 2 * lid) ** 2)) * rx * R * 1.18; p.append(decal(band([(s * x * R - w, cutz), (s * x * R, cutz + .002), (s * x * R + w, cutz)], .011), on, INK, .006))
        px, pz = s * x * R + look[0] * rx * R * (1 - pupil), z * R + look[1] * rz * R * (1 - pupil)
        p.append(decal(oval(px, pz, rx * R * pupil, rz * R * pupil * 1.05, 20), on, INK, .0035)); p.append(decal(oval(px - rx * R * .16, pz + rz * R * .2, rx * R * .15, rz * R * .15, 10), on, "#ffffff", .005))
    return p


def head(R, skin, neck=.13, egg=1.0):
    n = 18; pr = [(R * math.sin(math.pi * k / n), -R * egg * math.cos(math.pi * k / n), 0) for k in range(n + 1)]
    return turn(pr, 0, 32, col=skin), lambda x, z: -R * np.sqrt(np.maximum(1 - (x / R) ** 2 - (z / R / egg) ** 2, 1e-4))


def buttons(on, zs, col="#d8a23c", x=0, r=.022):
    return [ball(r, 12, col=col, kind="tin").at((x, float(on(np.array([x]), np.array([z]))[0]) - r * .1, z), scale=1) for z in zs]


def boots(r, col=INK, x=.15, s=1.0):
    return [carve(lambda P: np.maximum(s_egg(P, (0, 0, .0), (.125 * s, .19 * s, .125 * s)), -P[:, 2]), (-.13 * s, -.2 * s, 0), (.13 * s, .2 * s, .13 * s), .016, col=col).at((k * x, -r + .02, .001)) for k in (-1, 1)]


STOUT = [(0, 0), (.33, 0, .02), (.33, .10, .02), (.27, .13, .01), (.30, .46, .0), (.30, .47, 0), (.375, .47, .02), (.385, .56, 0), (.390, .63, 0), (.405, .78, .3), (.385, .93, .2), (.27, 1.15, .13), (.15, 1.20, .02), (.15, 1.28, 0)]
SLIM = [(0, 0), (.27, 0, .02), (.27, .10, .02), (.175, .14, .02), (.185, .58, 0), (.185, .59, 0), (.265, .59, .02), (.262, .68, 0), (.255, .75, 0), (.232, .98, .3), (.232, 1.12, .1), (.235, 1.28, .12), (.115, 1.36, .02), (.11, 1.48, 0)]


def body(prof, coat, trous, trim=SILV, hem=None, belt=None, line=True):
    hs = [p[1] for p in prof]; z = hs[5] + .005; c = [(hs[3] - .005, INK), (z, trous), (hs[7], coat), (hs[8], trim), (9, coat)]
    b = turn(prof, .02, 34, cols=c); on = surf(prof); top = hs[11]; p = [b, *boots(prof[1][0], x=prof[1][0] * .47, s=prof[1][0] / .33)]
    if line: p.append(decal(band([(0, hs[8] + .01), (0, (hs[8] + top) / 2), (0, top - .04)], .010), on, INK, .002))
    r = prof[12][0]; zc = prof[12][1]; p.append(turn([(r - .02, zc - .05), (r + .055, zc - .045, .02), (r + .045, zc + .05, .02), (r - .02, zc + .055)], .02, 32, col=coat)); p.append(turn([(r - .02, zc + .045), (r + .03, zc + .045, .012), (r + .025, zc + .075, .012), (r - .03, zc + .08)], .01, 32, col=trim))
    return p, on


def nozzle(s=1.0, L=.78):
    """turned nozzle, tip at (0,0,0), pointing to +Z"""
    old = RING[0]; RING[0] = .045; t = [(.0, -L), (.046, -L, .01), (.046, -L + .12, .01), (.062, -L + .12, .01), (.062, -L + .20, .01), (.040, -L + .22, .01), (.036, -.34, .02), (.040, -.30, 0), (.058, -.29, .01), (.058, -.25, .01)]
    a = turn([*t, (.040, -.24)], .01, 26, cols=[(-L + .12, "#c79a3c"), (-L + .21, "#c79a3c"), (9, RAW)], kind="raw"); a.c[:] = hexcol("#c98f4e")
    ring = turn([(.03, -L + .1), (.066, -L + .1, .012), (.066, -L + .2, .012), (.03, -L + .2)], .01, 26, col="#d8a23c", kind="tin")
    b = turn([(.03, -.31), (.060, -.31, .012), (.062, -.235, .012), (.050, -.22, 0), (.046, -.15, .01)], .01, 26, col=RED); c = turn([(.03, -.17), (.049, -.165, .01), (.034, -.045, .0), (.048, -.035, .008), (.048, .0, .008), (.030, .0, .004), (.026, -.03)], .008, 26, col="#d8a23c", kind="tin")
    d = turn([(0, -.028), (.028, -.028)][::-1], 0, 20, col="#050505", kind="rubber"); d.f = d.f; d.n[:] = (0, 0, 1)
    RING[0] = old; return group([a, ring, b, c, d], scale=s)
