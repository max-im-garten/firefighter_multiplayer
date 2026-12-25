"""Equipment. The nozzle: its tip is at the origin, it points to +Y (Godot: -Z), the hose begins 0.46 m behind the tip.
Hands go to 0.17 m (front, on the red grip) and 0.36 m (back) behind the tip."""
from clay import *
from people import BRASS, RED, YEL, CREAM
STEEL = "#c5cbca"
def nozzle():
    Y = V(0, 1, 0); at = lambda y: V(0, y, 0)
    def f(P):
        d = join_soft(s_limb(P, at(-.46), at(-.20), .052, .050), s_limb(P, at(-.20), at(-.02), .047, .040), .02)
        for y, R, r in ((-.45, .050, .020), (-.415, .052, .016), (-.02, .040, .016)): d = join_soft(d, s_torus(P, at(y), R, r, Y), .010)
        for k in range(3): a = k * 2.094 + .5; d = join_soft(d, s_ball(P, (.066 * math.cos(a), -.435, .066 * math.sin(a)), .020), .012)  # claws of the coupling
        return cut_soft(d, s_limb(P, at(-.09), at(.05), .019, .029), .010)
    dk, st, br = (np.array(hexcol(c)) for c in ("#2a1d18", STEEL, BRASS))
    def col(P):
        k = np.clip((.003 - s_limb(P, at(-.09), at(.05), .019, .029)) / .008, 0, 1)[:, None]; b = np.clip((-.385 - P[:, 1]) / .01, 0, 1)[:, None]; return (st * (1 - b) + br * b) * (1 - k) + dk * k
    ar = dict(lo=V(-.13, -.52, -.13), hi=V(.13, .05, .13))
    o = [clay("body", f, STEEL, .0065, 3600, .005, 9, 3, 7, .04, .006, rough=.5, col=col, **ar),
         clay("grip", lambda P: both(s_limb(P, at(-.5), at(0), .060, .056) - .0035 * np.sin(P[:, 1] * 230), np.abs(P[:, 1] + .185) - .058, .012), RED, .0065, 2200, .003, 9, 4, 3, .03, .003, **ar)]
    body = part("Nozzle", o)
    ring = part("Ring", [clay("ring", lambda P: join_soft(s_puck(P, at(-.075), .060, .020, Y, .010), np.minimum.reduce([s_ball(P, (.058 * math.cos(a), -.075, .058 * math.sin(a)), .013) for a in np.arange(8) * math.pi / 4]), .006), YEL, .006, 1300, .002, 9, 5, 3, .03, .003, **ar)], (0, -.075, 0), body)
    lev = [clay("lever", lambda P: s_path(P, [(s * .062, -.285, 0, .013), (s * .060, -.27, .05, .012), (s * .045, -.255, .098, .012), (0, -.25, .112, .013)], n=5), YEL, .006, 500, .002, 9, 6, 2, .03, .003, lo=V(-.12, -.36, -.06), hi=V(.12, -.18, .16)) for s in (-1, 1)]
    lev += [clay("pin", lambda P: s_ball(P, (s * .066, -.285, 0), .019), BRASS, .006, 200, .001, 9, 6, lo=V(-.12, -.36, -.06), hi=V(.12, -.18, .06)) for s in (-1, 1)]
    lever = part("Lever", lev, (0, -.285, 0), body)
    bake_ao([body, ring, lever], .15, 64, .7, False); write("nozzle", [body, ring, lever])


def build(which): new(); {"nozzle": nozzle}[which]()
