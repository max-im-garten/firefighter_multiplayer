"""A compact, angular alpine fire truck. Local: front towards +Z."""
from chars import *

RED = "#c63428"; RED2 = "#9e2524"; WHITE = "#efe8da"; DK = "#2b2a36"; TYRE = "#3d3a47"; ALU = "#b9c2cc"; GLASS = "#31486a"; GLASS2 = "#6d8fb4"


def wheel(b, x, z, s):
    r = .6; n = 12
    def ring(xx, rr): return [V(xx, r + rr * math.cos(2 * math.pi * i / n), z + rr * math.sin(2 * math.pi * i / n)) for i in range(n)]
    b.loft([ring(x - s * .2, r * .86), ring(x - s * .12, r), ring(x + s * .14, r), ring(x + s * .22, r * .84)], TYRE, True, 0.14)
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n
        b.box((x + s * .01, r + r * math.cos(a), z + r * math.sin(a)), (.36, .07, .13), rot(0, math.degrees(a), 0), "#2e2c38", .015)
    b.loft([ring(x + s * .2, .36), ring(x + s * .25, .32)], ALU, True, 0.15)
    b.loft([ring(x + s * .24, .24), ring(x + s * .29, .13)], RED2, True, 0.15)
    for i in range(6):
        a = 2 * math.pi * i / 6
        b.box((x + s * .26, r + .275 * math.cos(a), z + .275 * math.sin(a)), (.04, .045, .045), None, DK, .01)


def arch(b, x, z, s, col):
    n = 7
    def p(a, r, dx): return V(x + dx, .6 + r * math.sin(a), z + r * math.cos(a))
    angs = [math.radians(8 + i * (164 / n)) for i in range(n + 1)]
    rings = [[p(a, .68, -.24), p(a, .68, s * .1 if s < 0 else .1) if False else p(a, .68, .24), p(a, .8, .24), p(a, .8, -.24)] for a in angs]
    b.loft(rings, col, True, 0.08)


def make():
    b = M()
    b.box((0, .72, -.1), (1.7, .34, 6.1), None, DK, .06)
    # cab: a faceted shell
    def hw(y): return 1.14 if y <= 1.7 else 1.14 - (y - 1.7) / (2.72 - 1.7) * .14
    prof = [(.82, 1.15), (.82, 3.12), (1.45, 3.22), (1.7, 3.05), (2.55, 2.66), (2.74, 2.4), (2.74, 1.32), (2.6, 1.15), (1.7, 1.15)]
    b.hull([V(s * hw(y), y, z) for s in (-1, 1) for y, z in prof], RED, 0.06)
    # windscreen, two panes
    A = V(0, 1.8, 3.02); B = V(0, 2.5, 2.7); n = norm(np.cross(B - A, V(1, 0, 0)))
    if n[2] < 0: n = -n
    for s in (-1, 1):
        q = [V(s * .04, *A[1:]), V(s * (hw(1.8) - .1), *A[1:]), V(s * (hw(2.5) - .1), *B[1:]), V(s * .04, *B[1:])]
        q = [p + n * .022 for p in q]
        q = q if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), n) > 0 else q[::-1]
        b.face(q, GLASS)
        g = [q[0] * .3 + q[1] * .7, q[0] * .05 + q[1] * .95, q[3] * .45 + q[2] * .55, q[3] * .7 + q[2] * .3]
        g = [p + n * .008 for p in g]
        g = g if np.dot(np.cross(g[1] - g[0], g[2] - g[0]), n) > 0 else g[::-1]
        b.face(g, GLASS2, 0.03)
        b.path([V(s * .5, 1.84, 3.07), V(s * .15, 2.2, 2.93)], .013, DK, 4)
        # side windows, door, handle, mirror, emblem
        def side(y, z, off=.014): return V(s * (hw(y) + off), y, z)
        win = [side(1.82, 1.6), side(1.82, 2.86), side(2.46, 2.57), side(2.55, 2.4), side(2.55, 1.6)]
        if s > 0: win = win[::-1]
        b.face(win, GLASS)
        gl = [side(1.88, 2.2, .02), side(1.88, 2.5, .02), side(2.48, 2.1, .02), side(2.48, 1.85, .02)]
        if s > 0: gl = gl[::-1]
        b.face(gl, GLASS2, 0.03)
        for za, zb in ((1.5, 1.52), (2.9, 2.92)):
            b.box((s * 1.142, 1.34, za), (.012, .7, .025), None, RED2)
        b.box((s * 1.17, 1.62, 1.75), (.04, .05, .2), None, ALU, .008)
        b.path([V(s * 1.1, 1.9, 2.98), V(s * 1.45, 1.98, 3.08)], .022, DK, 5)
        b.box((s * 1.48, 2.05, 3.08), (.1, .36, .2), rot(0, 0, s * 4), DK, .03)
        e = V(s * 1.175, 1.62, 2.28)
        b.hull([e + V(0, y, z) for y, z in ((.2, 0), (0, .18), (-.22, 0), (0, -.18))] + [e + V(s * .03, 0, 0)], "#f2c042", .15)
        b.hull([e + V(s * .035, y, z) for y, z in ((.12, -.01), (0, .07), (-.09, 0), (-.01, -.07))] + [e + V(s * .05, -.02, 0)], RED2, .15)
        # step
        b.box((s * 1.12, .68, 1.32), (.28, .1, .5), None, ALU, .025)
    # white band round the whole truck
    b.box((0, 1.04, 2.15), (2.33, .17, 1.9), None, WHITE, .01)
    # front face
    b.box((0, 1.3, 3.2), (1.25, .46, .07), None, DK, .02)
    for i in range(5): b.box((0, 1.14 + i * .082, 3.245), (1.14, .033, .03), None, ALU, .006)
    b.box((0, 1.62, 3.14), (.34, .12, .1), rot(0, -38, 0), "#f2c042", .02)
    for s in (-1, 1):
        for rr, col, z, g in ((.17, ALU, 3.2, 0), (.115, "#ffe9a8", 3.262, 1)):
            c = V(s * .87, 1.3, z); nn = 8
            ring = lambda zz, r: [c + V(r * math.cos(2 * math.pi * i / nn), r * math.sin(2 * math.pi * i / nn), zz) for i in range(nn)]
            if g:
                for i in range(nn): b.face([c + V(0, 0, .045), ring(0, rr)[i], ring(0, rr)[(i + 1) % nn]], col, .08, 0)
            else:
                b.loft([ring(-.05, rr), ring(.05, rr * .85)], col, True, .15)
        b.box((s * .87, 1.07, 3.21), (.22, .08, .06), None, "#ff9a2e", .015)
    b.box((0, .78, 3.3), (2.45, .3, .3), None, ALU, .09)
    b.box((0, .78, 3.46), (.55, .17, .03), None, WHITE, .006)
    # roof: blue lights, a horn
    for s in (-1, 1):
        b.box((s * .72, 2.78, 2.22), (.34, .08, .34), None, DK, .02)
        c = V(s * .72, 2.82, 2.22)
        b.loft([[c + V(r * math.cos(2 * math.pi * i / 6), y, r * math.sin(2 * math.pi * i / 6)) for i in range(6)] for y, r in ((0, .15), (.16, .13), (.23, .06))], "#3f86ff", True, .2)
        for t in b.t[-36:]: pass
        b.g[-36:] = [1] * 36
    b.seg((0, 2.82, 2.35), (0, 2.86, 2.7), .05, .14, ALU, 8)
    # rear body with roller shutters
    b.box((0, 1.56, -1.12), (2.36, 1.42, 4.35), None, RED, .09)
    b.box((0, 1.04, -1.12), (2.385, .17, 4.3), None, WHITE, .01)
    b.box((0, 2.3, -1.12), (2.2, .1, 4.2), None, DK, .03)
    for s in (-1, 1):
        for z, w in ((.33, 1.05), (-.87, 1.15), (-2.12, 1.15)):
            b.box((s * 1.175, 1.66, z), (.03, .92, w), None, RED2, .006)
            for i in range(9): b.box((s * 1.19, 1.25 + i * .1, z), (.028, .075, w - .1), rot(0, 0, s * 16), ALU, .008)
            b.box((s * 1.215, 1.24, z), (.03, .045, w * .45), None, DK, .006)
        for z in (-3.2, -2.1, -1.0, .1, .95):
            b.seg((s * 1.07, 2.33, z), (s * 1.07, 2.58, z), .025, .025, ALU, 5)
        b.path([V(s * 1.07, 2.58, -3.2), V(s * 1.07, 2.58, .95)], .028, ALU, 5)
        b.box((s * .9, 1.3, -3.34), (.24, .16, .06), None, "#ff5a3a", .02)
    # ladder
    for s in (-1, 1):
        for y in (2.93, 3.13):
            b.box((s * .36, y, -.9), (.075, .06, 5.0), None, ALU, .015)
        for i in range(8): b.box((s * .36, 3.03, -3.2 + i * .66), (.05, .2, .05), rot(0, 35 if i % 2 else -35, 0), ALU, .008)
    for i in range(17): b.box((0, 2.93, -3.3 + i * .305), (.72, .045, .06), None, ALU, .01)
    for z, y0 in ((-2.6, 2.33), (.3, 2.33), (1.35, 2.72)):
        for s in (-1, 1): b.box((s * .36, (y0 + 2.9) / 2, z), (.08, 2.9 - y0, .1), None, DK, .012)
    # wheels and mudguards
    for s in (-1, 1):
        for z in (2.15, -1.95):
            wheel(b, s * 1.14, z, s); arch(b, s * 1.19, z, s, DK)
    # hose port and reel at the back
    b.seg((1.16, 1.02, -2.75), PORT_LOCAL, .11, .11, BRASS, 8, j=.15)
    b.seg((1.14, 1.02, -2.75), (1.19, 1.02, -2.75), .17, .17, ALU, 8)
    b.seg((1.16, 1.02, -2.35), (1.25, 1.02, -2.35), .08, .08, BRASS, 8, j=.15)
    for s in (-1, 1):
        b.seg((s * .45, 1.62, -3.34), (s * .45, 1.62, -3.42), .48, .48, ALU, 10)
        b.box((s * .52, 1.3, -3.36), (.08, .7, .08), None, DK, .01)
    b.seg((-.42, 1.62, -3.38), (.42, 1.62, -3.38), .34, .34, "#b23a30", 10)
    for i in range(6): b.seg((-.4 + i * .14, 1.62, -3.38), (-.28 + i * .14, 1.62, -3.38), .39, .39, HOSE, 10)
    b.box((0, .72, -3.3), (2.3, .2, .16), None, ALU, .04)
    # the mascot: a marmot on the cab roof
    m = M(); fur = "#8d6238"; belly = "#d9ab6c"
    m.loft([[V(r * math.cos(2 * math.pi * i / 7), y, r * .9 * math.sin(2 * math.pi * i / 7) + z) for i in range(7)] for y, r, z in ((0, .14, 0), (.1, .19, 0), (.3, .13, .02), (.42, .085, .03))], fur)
    m.hull([V(x, y, z) for x, y, z in ((-.09, .04, .13), (.09, .04, .13), (-.06, .34, .13), (.06, .34, .13), (0, .18, .2))], belly)
    m.hull([V(x, y, z) for x, y, z in ((-.11, .46, 0), (.11, .46, 0), (-.07, .58, 0), (.07, .58, 0), (-.06, .4, .1), (.06, .4, .1), (0, .47, .19), (0, .55, .1), (0, .4, -.07))], fur)
    m.box((0, .485, .19), (.045, .03, .03), None, DK, .008); m.box((0, .425, .15), (.04, .045, .02), None, "#f6f0e0", .005)
    for s in (-1, 1):
        m.box((s * .06, .525, .11), (.025, .03, .02), None, DK, .006); m.rock((s * .095, .59, 0), .035, fur, 8)
        m.seg((s * .1, .26, .08), (s * .04, .24, .2), .038, .03, fur, 5); m.seg((s * .09, .04, .06), (s * .12, .02, .2), .06, .045, "#5e4026", 5)
    b.add(M().add(m, np.eye(3) * 1.3), rot(14), (.12, 2.73, 2.2))
    out = M(); out.add(b, TRUCK_R, TRUCK_POS)
    export({"truck": out}, "out/truck.glb", dist=0.45, strength=0.65)
