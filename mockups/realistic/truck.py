"""A modern European fire engine: 6.6 m long, front looks to -Y"""
from rk import *
PARTS = []
RED, WHITE, YEL = "#b0100f", "#e9e9e4", "#dfe22a"


def add(o, m, c, var=0.0): mat(o, m, c, var); PARTS.append(rest(bake(o))); return PARTS[-1]
def rr(w, h, r, n=5):
    p = []
    for cx, cz, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)): p += [(cx + r * math.cos(math.radians(a + 90 * k / n)), cz + r * math.sin(math.radians(a + 90 * k / n))) for k in range(n + 1)]
    return p
def plate(w, h, r, th, M, m, c, bevel=.004, n=3): o = extrude("plate", rr(w, h, r, n), th); mod(o, "BEVEL", width=bevel, segments=1, limit_method="ANGLE", angle_limit=1.2); apply(o); flatnormals(o, 40); add(o, m, c); return xf(o, M)
def at(p, rz=0, rx=0): return Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(rx, 4, "X")
def box(p, s, m, c, bevel=.006, rot=(0, 0, 0), seg=1): return add(cube("b", p, s, rot, bevel, seg), m, c)
def ring(w, h, r, t, M, m, c, th=.006):
    a, b = rr(w, h, r), rr(w - 2 * t, h - 2 * t, max(.002, r - t)); n = len(a); v = [(x, -th / 2, z) for x, z in a] + [(x, -th / 2, z) for x, z in b] + [(x, th / 2, z) for x, z in a] + [(x, th / 2, z) for x, z in b]; f = []
    for i in range(n): j = (i + 1) % n; f += [(i, j, n + j, n + i), (2 * n + j, 2 * n + i, 3 * n + i, 3 * n + j), (j, i, 2 * n + i, 2 * n + j), (n + i, n + j, 3 * n + j, 3 * n + i)]
    o = poly("ring", v, f); fix_normals(o); add(o, m, c); return xf(o, M)
S = -math.pi / 2; E_ = math.pi / 2  # plates for the left and right side


def hull(profile, half, bevel, seg=4, name="hull"):
    """outline in (y, z), extruded along X"""
    n = len(profile); v = [(-half, y, z) for y, z in profile] + [(half, y, z) for y, z in profile]; f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    o = poly(name, v, f); fix_normals(o); mod(o, "BEVEL", width=bevel, segments=seg, limit_method="ANGLE", angle_limit=.18, harden_normals=False); apply(o); smooth(o); return o


def cut(o, others):
    for c in others: b = mod(o, "BOOLEAN", object=c, operation="DIFFERENCE", solver="EXACT"); apply(o); bpy.data.objects.remove(c)
    return o


def flatnormals(o, a=35):
    bpy.context.view_layer.objects.active = o; [x.select_set(False) for x in bpy.context.scene.objects]; o.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(a)); apply(o); return o


def wheel(x, y, s, rear=False):
    r, w = .475, .29; M = Matrix.Translation((x, y, r)) @ Matrix.Rotation(s * math.pi / 2, 4, "Y") @ Matrix.Rotation(.13 * (not rear), 4, "X"); d = -.10 if rear else .05
    t = lathe("tyre", [(.285, -w / 2 + .02), (.30, -w / 2), (.40, -w / 2 - .006), (.452, -w / 2 + .02), (.466, -w / 2 + .045), (.466, -.055), (.455, -.05), (.455, -.035), (.466, -.03), (.466, .03), (.455, .035), (.455, .05), (.466, .055), (.466, w / 2 - .045), (.452, w / 2 - .02), (.40, w / 2 + .006), (.36, w / 2 + .004), (.355, w / 2 + .010), (.31, w / 2 + .006), (.285, w / 2 - .015)], seg=36); add(t, "tyre", "#1b1b1c"); xf(t, M)
    for i in range(44):
        for q in (-1, 1): b = cube("tread", (0, 0, 0), (.020, .038, .080), (0, 0, 0)); b.matrix_basis = Matrix.Rotation((i + .25 * q) / 44 * 2 * math.pi, 4, "Z") @ Matrix.Translation((.462, 0, q * .102)) @ Matrix.Rotation(q * .35, 4, "X"); add(b, "tyre", "#1a1a1b"); xf(b, M)
    m = lathe("rim", [(.287, w / 2 - .018), (.281, w / 2 - .006), (.270, w / 2 - .012), (.262, d + .05), (.235, d + .012), (.20, d + .02), (.165, d + .035), (.12, d + .035), (.115, d + .015), (0, d + .015)], seg=40); add(m, "rim", "#c9cccd"); xf(m, M)
    h = lathe("hub", [(.085, d + .01), (.085, d + .075), (.07, d + .10), (0, d + .105)], seg=20); add(h, "rim", RED if not rear else "#33363a"); xf(h, M)
    for i in range(10):
        a = i / 10 * 2 * math.pi; b = tube("nut", (.142 * math.cos(a), .142 * math.sin(a), d + .03), (.142 * math.cos(a), .142 * math.sin(a), d + .062), .014, None, 6); smooth(b, False); add(b, "steel", "#9fa3a6"); xf(b, M)
        if i % 2: b = tube("hole", (.212 * math.cos(a), .212 * math.sin(a), d + .012), (.212 * math.cos(a), .212 * math.sin(a), d + .022), .024, None, 12); add(b, "tyre", "#0a0a0b"); xf(b, M)


def cab():
    prof = [(-3.22, .62), (-3.24, 1.42), (-3.20, 1.52), (-2.98, 2.50), (-2.88, 2.66), (-2.70, 2.74), (-.95, 2.76), (-.95, .62)]
    o = hull(prof, 1.17, .085, 5); o = cut(o, [tube("w", (s * .82, -2.32, .475), (s * 1.4, -2.32, .475), .60, None, 40) for s in (-1, 1)]); flatnormals(o, 32); subdivide(o, .32); add(o, "paint", RED)
    rake = math.atan2(.22, .98)  # windscreen leans back
    W = lambda x, z, off=.0: V((x, -3.20 + (z - 1.52) * .2245 - off, z))
    plate(2.12, .97, .10, .012, at(W(0, 2.045, .002), 0, -rake), "plastic", "#0b0c0d", .004, 7); plate(2.02, .88, .08, .014, at(W(0, 2.045, .006), 0, -rake), "glass", "#4a4c4e", .003, 7)
    G = lambda x, z, w, h, r_, c, k=0: plate(w, h, r_, .003, at(W(x, z, .0145 + k * .001), 0, -rake), "glass", c, .0008, 5)
    G(0, 1.655, 1.94, .11, .02, "#7c8084"); [(G(x, 1.93, .44, .46, .10, "#8d9296"), G(x, 2.24, .25, .17, .06, "#9da2a6", 1)) for x in (-.58, .55)]
    ring(.44, .33, .16, .028, at(W(.52, 1.80, .017), 0, -rake), "glass", "#d2d6d9", .002); G(.52, 1.80, .13, .07, .03, "#d2d6d9", 3); G(-.05, 2.33, .24, .09, .03, "#b4b9bd", 1); G(-.30, 1.79, .13, .15, .06, "#ffd23a", 3); G(-.30, 1.89, .09, .09, .044, "#ffd23a", 4); G(-.245, 1.88, .05, .022, .010, "#ff7a2a", 5)  # seats, wheel, mirror and a duck on the dashboard
    for x in (-.52, .42):  # wipers
        a, b = W(x, 1.60, .03), W(x + .50, 1.68, .022); add(tube("wip", a, b, .008, None, 8), "blackpl", "#101112"); add(tube("blade", W(x + .12, 1.665, .018), W(x + .88, 1.70, .018), .007, None, 6), "blackpl", "#0c0c0d"); add(tube("wipj", W(x, 1.60, -.0), W(x, 1.60, .045), .02, None, 12), "blackpl", "#141516")
    # face: grille with slats, emblem, name of the brigade in big letters
    plate(1.90, .30, .06, .03, at((0, -3.232, 1.185)), "blackpl", "#101113", .008, 6)
    for i in range(4): box((0, -3.262, 1.082 + i * .068), (1.76, .036, .034), "blackpl", "#1c1e21", .010, (.35, 0, 0), 2)
    plate(1.94, .016, .007, .02, at((0, -3.246, 1.345)), "chrome", "#e4e6e8", .004)
    t = text("brig", "FIRE BRIGADE", .125, .004, (0, 0, 0), bold=.004, spacing=1.12); add(t, "reflexw", "#f6f6f2"); xf(t, at((0, -3.2455, 1.425), 0, 0))
    sh = [(-.10, .10), (.10, .10), (.10, -.02), (.065, -.085), (0, -.125), (-.065, -.085), (-.10, -.02)]
    for k, (sc, c, m) in enumerate(((1.12, "#e9ebec", "chrome"), (1.0, RED, "paintplain"))): o = extrude("shield", [(x * sc, z * sc) for x, z in sh], .03, (0, -3.272 - k * .006, 1.20), bevel=.005); add(o, m, c)
    for r_ in (0, math.pi / 2, math.pi / 4, -math.pi / 4): add(cube("cross", (0, -3.294, 1.205), (.024, .006, .125), (0, r_, 0), .003), "plastic", "#f4f4f0")
    for s in (-1, 1):  # blue flashers in the grille
        plate(.20, .085, .018, .035, at((s * .70, -3.268, 1.185)), "blackpl", "#0f1012", .004); plate(.180, .065, .014, .02, at((s * .70, -3.284, 1.185)), "blue", "#1b46ff", .004)
    # bumper with steps, lamps, number plate
    b = hull([(-3.42, .42), (-3.46, .62), (-3.44, .92), (-3.36, 1.0), (-2.98, 1.0), (-2.98, .42)], 1.19, .055, 4); flatnormals(b, 32); subdivide(b, .3); add(b, "paint", WHITE); [plate(.12, .07, .008, .012, at((s_ * 1.0, -3.466, .555), s_ * .02), "reflexw", "#c3141a", .003) for s_ in (-1, 1)]; plate(1.15, .26, .03, .03, at((0, -3.452, .60)), "blackpl", "#17181a", .008)
    for i in range(3): box((0, -3.475, .52 + i * .08), (1.06, .016, .028), "blackpl", "#232528", .004)
    plate(.54, .125, .012, .010, at((0, -3.462, .845), 0, -.02), "plastic", "#f1f1ec", .002); t = text("num", "HTH 112", .095, .003, (0, -3.470, .845)); add(t, "blackpl", "#0b0b0c")
    for s in (-1, 1):
        x = s * .86; plate(.46, .235, .05, .03, at((x, -3.448, .795), s * .03), "blackpl", "#0d0e10", .008, 6)
        for k, dx in enumerate((-.125, .035)):
            c = (x + s * dx, -3.462, .800); add(lathe("refl", [(0, -.035), (.03, -.030), (.058, -.006), (.066, .004), (.072, .002)], c, 24, (math.pi / 2, 0, 0)), "chrome", "#ffffff"); add(lathe("bulb", [(0, .008), (.034, .004), (.040, -.012)], c, 14, (math.pi / 2, 0, 0)), "lampon", "#fff4da"); add(lathe("lensg", [(0, .016), (.045, .012), (.068, .003)], c, 24, (math.pi / 2, 0, 0)), "clear", "#ffffff")
        plate(.42, .022, .008, .014, at((x, -3.470, .900), s * .03), "lampon", "#fffaf0", .002); plate(.09, .11, .015, .02, at((x + s * .155, -3.462, .795), s * .10), "amber", "#e07a10", .004); add(lathe("fog", [(0, .012), (.045, .010), (.055, 0)], (s * .80, -3.455, .56), 20, (math.pi / 2, 0, 0)), "chrome", "#dfe2e4")
    # roof: visor above the screen, light bar
    v = hull([(-3.10, 2.60), (-3.16, 2.52), (-3.13, 2.50), (-2.96, 2.60)], 1.02, .012, 2); add(v, "blackpl", "#141517"); box((0, -2.55, 2.795), (1.90, .30, .06), "blackpl", "#1a1c1f", .02, seg=2)
    for s in (-1, 1):
        o = cube("bar", (s * .60, -2.55, 2.885), (.70, .28, .125), bevel=.035, segments=4); smooth(o); add(o, "blue", "#1540ff")
        for k in range(4): box((s * (.33 + k * .18), -2.55, 2.88), (.05, .22, .08), "chrome", "#d9dcde", .01)
    o = cube("barm", (0, -2.55, 2.88), (.48, .27, .115), bevel=.03, segments=3); smooth(o); add(o, "plastic", "#e4e6e6"); add(text("barT", "FIRE", .10, .004, (0, -2.688, 2.88), bold=.003), "paintplain", RED)
    for s in (-1, 1): add(lathe("horn", [(.012, 0), (.016, .22), (.03, .30), (.055, .34)], (s * .42, -2.22, 2.80), 16, (math.pi / 2, 0, 0)), "chrome", "#dfe2e4")
    for s in (-1, 1):
        rz = E_ * s; X = lambda y, z, off=0.0: V((s * (1.17 + off), y, z)); q = lambda *a: (at(X(*a), rz))
        for y0, w, hh in ((-2.36, .94, 1), (-1.43, .80, 0)):  # doors: window, frame, gap, handle
            zt = 2.62; wz = 1.98; ring(w, 1.98 if y0 > -2 else 1.56, .07, .010, at(X(y0, 1.67 if y0 > -2 else 1.88, .0015), rz), "blackpl", "#120506", .004); plate(w - .13, .90, .09, .010, q(y0, 2.12, .003), "plastic", "#0b0c0d", .004, 6); plate(w - .20, .83, .07, .012, q(y0, 2.12, .006), "glass", "#4a4c4e", .003, 6)
            plate(.20, .085, .03, .016, q(y0 + w / 2 - .17, 1.47, .004), "blackpl", "#101113", .004); plate(.15, .028, .012, .03, q(y0 + w / 2 - .17, 1.485, .012), "blackpl", "#26292c", .006)
            box((s * 1.215, y0 - w / 2 + .05, 1.86), (.026, .026, .62), "yellowrail", "#d9c318", .010, seg=2)
        for z in (.52, .30): box((s * 1.06, -1.42, z), (.26, .74, .045), "checker", "#a9adb0", .008)
        box((s * .98, -1.42, .42), (.06, .78, .30), "blackpl", "#17181a", .01)
        # mirrors
        a, b = V((s * 1.10, -2.98, 2.52)), V((s * 1.40, -3.16, 2.46)); add(pipe("marm", [a, a.lerp(b, .5) + V((0, -.05, .04)), b, V((s * 1.41, -3.17, 2.30))], .017, 10), "blackpl", "#141517")
        for z, h in ((2.13, .40), (1.80, .22)): o = cube("mir", (s * 1.42, -3.17, z), (.24, .11, h), (0, 0, s * .18), .035, 4); smooth(o); add(o, "blackpl", "#17181b"); plate(.20, h - .05, .02, .008, at((s * 1.42 + s * .010, -3.112, z), s * .18), "mirror", "#e8ecef", .001)
        add(pipe("marm2", [(s * 1.12, -3.12, 1.62), (s * 1.30, -3.20, 1.60), (s * 1.41, -3.18, 1.70)], .014, 8), "blackpl", "#141517")
        # wheel arch lip
        o = param("arch", lambda u, v: np.stack([s * (1.165 + .045 * np.sin(v * np.pi)), -2.32 + np.cos(u * np.pi) * (.60 + .05 * (v - .3)), .475 + np.sin(u * np.pi) * (.60 + .05 * (v - .3))], -1), 26, 5, thick=.012); add(o, "blackpl", "#17181a"); o = param("liner", lambda u, v: np.stack([s * (.80 + .37 * v), -2.32 + np.cos(u * np.pi) * .597, .475 + np.sin(u * np.pi) * .597], -1), 20, 2); add(o, "blackpl", "#0d0d0e")
        # stripes and letters on the side
        box((s * 1.1715, -1.86, 1.335), (.005, 1.70, .10), "reflexw", YEL, 0); box((s * 1.1715, -1.86, 1.255), (.005, 1.70, .022), "reflexw", "#f0f0ea", 0)
        t = text("fire", "FIRE", .21, .004, (0, 0, 0), bold=.006); add(t, "reflexw", "#f2f2ee"); xf(t, at(X(-1.43, 1.10, .003), rz))
    box((0, -2.1, .68), (1.6, 2.2, .3), "blackpl", "#0f1011", 0)


def shutter(s, y, w, z0, z1, closed=1.0):
    zc = z1 - (z1 - z0) * closed; n = int((z1 - zc) / .042); prof = []
    for i in range(n): z = z1 - i * (z1 - zc) / n; h = (z1 - zc) / n; prof += [(0, z), (.010, z - h * .18), (.012, z - h * .5), (.009, z - h * .82), (0, z - h * .97)]
    v = [(s * (1.150 + a), yy, z) for yy in (y - w / 2, y + w / 2) for a, z in prof]; m = len(prof); o = poly("shut", v, [(i, i + 1, m + i + 1, m + i) for i in range(m - 1)]); fix_normals(o); add(o, "alu", "#b9bdc0")
    box((s * 1.166, y, zc + .025), (.034, w, .055), "alu", "#a5a9ac", .008); add(tube("sbar", (s * 1.195, y - w * .32, zc + .03), (s * 1.195, y + w * .32, zc + .03), .011, None, 10), "blackpl", "#1a1b1d")
    for q in (-1, 1): box((s * 1.158, y + q * (w / 2 + .012), (z0 + z1) / 2), (.036, .032, z1 - z0 + .05), "alu", "#c3c7c9", .005)
    box((s * 1.158, y, z1 + .03), (.036, w + .05, .07), "alu", "#c3c7c9", .006)


def body():
    y0, y1 = -.88, 3.25; zb, zt = .72, 2.86; Y = (y0 + y1) / 2; L = y1 - y0
    b = [cube("top", (0, Y, zt - .10), (2.36, L, .20), bevel=.05, segments=4), cube("mid", (0, Y, 1.7), (.7, L - .1, 2.0)), cube("floor", (0, Y, .82), (2.34, L, .16), bevel=.012), cube("rear", (0, y1 - .06, 1.75), (2.34, .12, 2.0), bevel=.03, segments=3), cube("front", (0, y0 + .05, 1.75), (2.34, .10, 2.0), bevel=.03, segments=3)]
    for y in (.44, 1.86): b.append(cube("post", (0, y, 1.75), (2.33, .13, 2.0), bevel=.01))
    for o in b: subdivide(o, .35); smooth(o); flatnormals(o, 32); add(o, "paint", RED)
    cols = [(-.215, 1.10), (1.15, 1.18), (2.52, 1.12)]
    for s in (-1, 1):
        for k, (y, w) in enumerate(cols): shutter(s, y, w, .93, 2.58, .34 if (s > 0 and k == 0) else 1.0)
        # skirt with wheel cut-out
        o = hull([(y0, .36), (y0, .76), (y1, .76), (y1, .36)], .025, .010, 2); o = cut(o, [tube("w", (-.3, 1.55, .475), (.3, 1.55, .475), .60, None, 40)]); o.location = (s * 1.155, 0, 0); subdivide(o, .3); flatnormals(o, 32); add(o, "paint", RED)
        o = param("arch", lambda u, v: np.stack([s * (1.165 + .045 * np.sin(v * np.pi)), 1.55 + np.cos(u * np.pi) * (.60 + .05 * (v - .3)), .475 + np.sin(u * np.pi) * (.60 + .05 * (v - .3))], -1), 26, 5, thick=.012); add(o, "blackpl", "#17181a"); o = param("liner", lambda u, v: np.stack([s * (.72 + .45 * v), 1.55 + np.cos(u * np.pi) * .597, .475 + np.sin(u * np.pi) * .597], -1), 20, 2); add(o, "blackpl", "#0d0d0e")
        box((s * 1.183, .06, .655), (.006, 1.75, .09), "reflexw", YEL, 0); box((s * 1.183, 2.72, .655), (.006, .95, .09), "reflexw", YEL, 0); box((s * 1.183, Y, 2.665), (.006, L - .12, .045), "reflexw", "#f0f0ea", 0)
        for y in (-.5, .5, 2.4, 3.1): plate(.10, .04, .008, .012, at((s * 1.186, y, .46), E_ * s), "amber", "#e07a10", .003)
        t = text("n112", "112", .36, .004, (0, 0, 0), bold=.012); add(t, "reflexw", "#c3141a"); xf(t, at((s * 1.171, 2.52, 1.95), E_ * s))
        t = text("vol", "VOLUNTEER FIRE BRIGADE", .115, .004, (0, 0, 0), bold=.003); add(t, "reflexw", "#f4f4ef"); xf(t, at((s * 1.182, Y, 2.765), E_ * s))
        for y in (y0 + .30, y1 - .25): box((s * 1.187, y, 2.72), (.012, .22, .06), "lampon", "#fff8ea", .004)
        box((s * 1.10, 3.27, 1.62), (.10, .05, 1.5), "reflexw", YEL, .004)
    # pump panel and hose outlets below the open shutter on the right (+X)
    box((1.176, -.215, .585), (.02, .72, .24), "alu", "#9a9ea1", .004)
    for y in (-.42, -.02):
        for pr, m, c in (([(.05, 0), (.052, .05), (.034, .052), (.034, .10), (.046, .102), (.046, .125), (.036, .13), (.0, .13)], "steel", "#b3b6b8"),): add(lathe("outlet", pr, (1.18, y, .60), 24, (0, math.pi / 2, 0)), m, c)
        add(tube("valve", (1.24, y, .65), (1.24, y + .07, .74), .008, None, 8), "steel", "#a0a3a6"); add(ball("knob", (1.24, y + .07, .745), .018, seg=12), "plastic", "#c3141a")
    # inside of the open locker
    for z in (1.30, 1.72): box((.80, -.215, z), (.70, 1.10, .025), "alu", "#8f9396", .003)
    for z, ys in ((1.02, (-.55, -.18, .12)), (1.44, (-.58, -.24, .10))):
        for y in ys:
            r_ = .125; pts = [((.98), y + math.cos(a) * r, z + .02 + math.sin(a) * r) for a, r in ((k * .42, .035 + .0058 * k * .42) for k in range(38))]; o = ribbonroll(pts, .075); add(o, "hose", random.choice(("#c8bfa6", "#a5352c", "#c9bfa2")))
    for y, c in ((-.56, "#b5141a"), (-.38, "#b5141a")): add(lathe("ext", [(0, 0), (.055, 0), (.06, .02), (.06, .30), (.04, .36), (.018, .38), (.018, .42), (0, .42)], (1.0, y, 1.735), 18), "paintplain", c); box((1.0, y, 2.14), (.03, .11, .02), "blackpl", "#121314", .004)
    for k, y in enumerate((-.18, -.02, .14)): add(tube("cone", (1.0, y, 1.735), (1.0, y, 2.10), .075, .015, 16), "vinyl", "#e2571a"); add(tube("cone2", (1.0, y, 1.86), (1.0, y, 1.95), .056, .037, 16), "reflexw", "#f2f2ee")
    # roof: rail, boxes, ladder, hoses
    for s in (-1, 1):
        add(pipe("rail", [(s * 1.08, y0 + .1, zt), (s * 1.08, y0 + .1, zt + .16), (s * 1.08, y0 + .3, zt + .18), (s * 1.08, Y, zt + .18), (s * 1.08, y1 - .3, zt + .18), (s * 1.08, y1 - .1, zt + .16), (s * 1.08, y1 - .1, zt)], .016, 8), "alu", "#c4c8ca")
        for y in (.4, 1.2, 2.0): add(tube("rp", (s * 1.08, y, zt - .02), (s * 1.08, y, zt + .18), .013, None, 8), "alu", "#c4c8ca")
    box((-.62, 1.0, zt + .16), (.62, 1.9, .32), "alu", "#aeb2b5", .012); box((-.62, 1.0, zt + .335), (.66, 1.94, .03), "checker", "#b9bdc0", .006)
    for y in (.3, 1.7): box((-.30, y, zt + .26), (.02, .08, .05), "blackpl", "#1a1b1d", .004)
    for k in (0, 1):  # two part ladder, sticks out over the cab
        x0, w, z, a, b = .42, .46 - .07 * k, zt + .30 + .085 * k, -2.35 + .35 * k, 3.45
        for q in (-1, 1): box((x0 + q * w / 2, (a + b) / 2, z), (.028, b - a, .075), "alu", "#cdd1d3", .006)
        for i in range(int((b - a) / .28)): add(tube("rung", (x0 - w / 2, a + .16 + i * .28, z), (x0 + w / 2, a + .16 + i * .28, z), .016, None, 8), "alu", "#c1c5c8")
    for y in (-.2, 2.9): box((.42, y, zt + .13), (.66, .06, .26), "alu", "#9a9ea1", .006)
    for q in (-1, 1): box((.42 + q * .23, -2.36, zt + .30), (.05, .04, .10), "vinyl", "#d8391c", .008)
    for i in range(2): add(tube("suction", (.93, -.4, zt + .10 + i * .0), (.93, 2.7, zt + .10), .055, None, 14), "rubber", "#1d1e20"); break
    add(pipe("mon", [(0, 2.35, zt), (0, 2.35, zt + .30), (0, 2.25, zt + .42), (0, 1.9, zt + .46)], .05, 12), "paintplain", RED); add(lathe("mont", [(.052, 0), (.045, .25), (.07, .30), (.07, .42), (.05, .42)], (0, 1.92, zt + .46), 20, (math.pi / 2, 0, 0)), "blackpl", "#17181a")
    for s in (-1, 1): add(lathe("beacon", [(0, .15), (.05, .145), (.075, .12), (.08, .0)], (s * .98, 3.0, zt + .18), 20), "blue", "#1540ff")
    # back
    for i in range(9): box((0, y1 + .001, .95 + i * .0), (.01, .01, .01), "blackpl", "#111111", 0); break
    box((0, y1 + .04, .50), (2.3, .12, .16), "blackpl", "#17181a", .012)


def ribbonroll(pts, w):
    v = [(x + d, y, z) for x, y, z in pts for d in (-w / 2, w / 2)]; n = len(pts); o = poly("roll", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n - 1)]); fix_normals(o); smooth(o); mod(o, "SOLIDIFY", thickness=.010, offset=0); return apply(o)


if __name__ == "__main__":
    new(); random.seed(2); cab(); body()
    for s in (-1, 1): wheel(s * 1.02, -2.32, s); wheel(s * 1.0, 1.55, s, True)
    box((0, .4, .55), (.9, 5.6, .22), "blackpl", "#0f1011", 0)
    print("parts", len(PARTS)); wake(PARTS); bake_ao(PARTS, .7, 40, .85); g = {}
    for o in PARTS: g.setdefault(o.data.materials[0].name, []).append(o)
    print({k: sum(len(p.vertices) - 2 for o in v for p in o.data.polygons) for k, v in g.items()})
    for k, v in g.items(): join(v, k)
    save(out("truck"))
