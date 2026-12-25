"""What you see of yourself: gloves and sleeves, in camera space (x right, +Y forward, z up; Godot: -Z forward).
hands.glb: ArmL (front) and ArmR (back) on the nozzle, Tail (start of the hose). The tip of the nozzle is at TIP, it points along DIR. src/player.gd uses the same numbers.
carry.glb: ArmL and ArmR around a rolled-up hose with its middle at (0, .66, -.40)."""
import clay as C
from clay import *
from people import arm, hose, NAVY, YEL, CREAM
TIP = V(.24, .85, -.26); DIR = unit((-.22, .86, .24))

def sleeve(w, elbow, shoulder, seed):
    n = unit(elbow - w); o = []
    for k, (off, R, r, c) in enumerate(((.0, .052, .026, YEL), (.034, .058, .026, YEL), (.105, .064, .027, CREAM))):
        o.append(clay("cuff", lambda P: s_torus(P, w + n * off, R, r, n), c, .010, 1300, .004, 12, seed + k, 7, .035, .007, lo=w - .24, hi=w + .24))
    return o + [arm([(*(w + n * .05), .062), (*(w + n * .15), .080), (*elbow, .098), (*shoulder, .115)], NAVY, seed, .012, 3400)]

def hands():
    at = lambda b: TIP - DIR * b
    g1, g2 = at(.215), at(.395); w1, w2 = g1 + V(-.165, -.080, -.060), g2 + V(.135, -.075, -.080)
    left = grip(g1, DIR, .056, w1, YEL, -.80, thumb=1, step=.0075, target=6000, seed=12, curl=205) + sleeve(w1, V(-.20, .28, -.52), V(-.34, .05, -.86), 1)
    right = grip(g2, DIR, .050, w2, YEL, -.80, thumb=1, step=.0075, target=6000, seed=17, curl=205) + sleeve(w2, V(.66, .20, -.62), V(.78, -.05, -.90), 5)
    e = at(.45); q = [(*e, .046), (*(e - DIR * .10), .047), (.44, .18, -.62, .048), (.46, .02, -.95, .048)]
    p = [part("ArmL", left, g1), part("ArmR", right, g2), part("Tail", hose(q, r=.047, step=.010, target=2600, seed=2), e)]
    bake_ao(p, .22, 64, .72, False); write("hands", p)

def carry():
    p = []
    for s, n in ((-1, "ArmL"), (1, "ArmR")):
        g = V(s * .29, .62, -.40); w = g + V(s * .10, -.13, -.07)
        o = grip(g, (0, 1, .25), .060, w, YEL, .80 * s, thumb=1, step=.0075, target=5200, seed=20 + s, curl=190) + sleeve(w, V(s * .52, .20, -.66), V(s * .62, 0, -.95), 9 + s)
        p.append(part(n, o, g))
    bake_ao(p, .22, 64, .72, False); write("carry", p)

def build(which): new(); C.Q = .45; {"hands": hands, "carry": carry}[which]()
