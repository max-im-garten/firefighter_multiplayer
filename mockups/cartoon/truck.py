from shape import *
RED, CRM, CHR, DARK = "#cf2b28", "#ecdcbc", "#c3cfd3", "#2a313b"
GLASS, GLASS2 = "#1f5f73", "#8fd6d6"


def wheel(x, y, r=.60, w=.46):
    out = []; s = 1 if x > 0 else -1
    def L(prof, c, rough=.8, g=.4, seg=36, **k): o = lathe("wheel", prof, seg=seg); fix(o, Matrix.Translation((x, y, r)) @ Euler((0, rad(90 * s), 0)).to_matrix().to_4x4()); col(o, c, rough, g=g, **k); out.append(o)
    L([(r * .55, -w / 2), (r * .86, -w / 2), (r * .97, -w * .36), (r * 1.0, -w * .12), (r * 1.0, w * .12), (r * .97, w * .36), (r * .86, w / 2), (r * .66, w * .50), (r * .60, w * .40)], "#2c323c", .8, .5)
    L([(r * .62, w * .30), (r * .66, w * .47), (r * .60, w * .50), (r * .54, w * .44), (r * .50, w * .30), (0, w * .30)], CRM, .35, .5)
    L([(r * .40, w * .28), (r * .38, w * .40), (r * .26, w * .52), (r * .12, w * .60), (0, w * .62)], RED, .3, .6)
    for k in range(7):
        a = 2 * math.pi * k / 7; o = ball("nut", (x + s * w * .40, y + r * .47 * math.cos(a), r + r * .47 * math.sin(a)), .035, seg=6); col(o, CHR, .3, g=.3); out.append(o)
    return out


def truck():
    out = []; add = out.append
    # ---- body: a loaf that gets fatter and taller to the back. Lofts run from front (-Y) to back; angle 90 = up, 0 = its left side (+X), 180 = right
    def body(keys, c, name, n=22, seg=56, cap=(.5, .35), g=.75, rough=.3):
        L = Loft([(0, y, (z0 + z1) / 2, w / 2, (z1 - z0) / 2, p) for y, z0, z1, w, p in keys], (1, 0, 0)); o = L.mesh(name, n, seg, cap); col(o, c, rough, g=g); add(o); return L
    # Loft with T = +Y, S = +X: D = T x S = -Z, so "up" is angle -90
    B = body([(-.75, .62, 2.50, 2.20, 5), (.2, .56, 2.66, 2.46, 5), (1.4, .54, 2.78, 2.56, 5), (2.4, .60, 2.76, 2.46, 5), (3.0, .74, 2.60, 2.22, 5)], RED, "body")
    # cab: leans forward, big forehead
    C = body([(-2.42, .62, 2.70, 2.20, 4.0), (-2.36, .60, 2.78, 2.28, 4.0), (-2.22, .56, 2.90, 2.38, 4.0), (-1.80, .56, 3.02, 2.42, 4.0), (-1.20, .56, 2.98, 2.34, 4.0), (-.86, .60, 2.86, 2.18, 4.0)], RED, "cab", 30, 64, (.1, .4))
    r = body([(-2.62, 2.46, 2.90, 1.90, 3), (-2.2, 2.50, 3.09, 2.26, 3.6), (-1.6, 2.50, 3.13, 2.34, 3.6), (-.92, 2.46, 3.02, 2.18, 3.6)], CRM, "roof", 16, 48, (.6, .6))
    # white stripe round the body, thin gold lines
    for s in (0, 180):
        q = sheet_(B, .12, 3.95, s - 9, s + 5, .014); col(q, CRM, .3, g=.3); add(q)
        for a in (-11.5, 6.0) if s == 0 else (-7.5, 10): pass
    # ---- windscreen: two big "eyes" on the front of the cab, made as a curved plate
    F = Loft([(0, -2.42, 1.52, 1.12, .50, 3.0), (0, -2.46, 1.75, 1.15, .54, 3.0), (0, -2.50, 2.32, 1.16, .58, 3.0), (0, -2.42, 2.68, 1.08, .52, 3.0)], (1, 0, 0))
    q = F.mesh("face", 14, 56, (.2, .2)); col(q, RED, .3, g=.5); add(q)
    for s in (-1, 1):
        a = -90 + s * 32
        q = F.patch(.35, 2.62, a - 31, a + 31, .035, round=3.6, na=28); col(q, CRM, .3, g=.4); add(q)
        q = F.patch(.50, 2.48, a - 28, a + 28, .050, round=3.4, na=28); col(q, GLASS, .12, GLASS2); add(q)
        for k, w in ((-10, 5), (2, 2.2)): q = F.patch(.75, 2.25, a + k - w, a + k + w, .056, round=6, na=24, bend=lambda aa, uu, x, y: (aa + y * 7, uu)); col(q, "#d9f3ee", .3, g=0); add(q)
        # wiper
        add(swoop("wiper", [(s * .12, -3.06, 1.64, .016), (s * .40, -3.09, 1.80, .014), (s * .74, -3.02, 1.90, .010)], n=8, seg=8)); col(out[-1], DARK, .6)
        # visor "eyebrow"
        add(Loft([(s * .06, -3.06, 2.80, .05, .10), (s * .50, -3.12, 2.84, .065, .17), (s * 1.02, -2.86, 2.72, .055, .16), (s * 1.27, -2.45, 2.46, .03, .06)], (0, 0, 1)).mesh("brow", 18, 14, (.8, .8))); col(out[-1], CRM, .3, g=.6)
        # headlights: round, sticking out, with chrome lids
        c = A([s * .82, -2.98, 1.17])
        q = lathe("lamp", [(0, -.30), (.20, -.28), (.27, -.12), (.285, .02), (.30, .06), (.285, .10), (.25, .10), (.245, .06)], seg=36); fix(q, frame(c, (s * .12, -1, .03), (0, 0, -1))); col(q, CHR, .2, g=.9); add(q)
        q = lathe("glass", [(.25, .05), (.22, .13), (.13, .18), (0, .20)], seg=36); fix(q, frame(c, (s * .12, -1, .03), (0, 0, -1))); col(q, "#ffe9a8", .2, "#fffbe6", emit=.35); add(q)
        q = grid("lampring", [r_ for r_ in cap((s * .14, .10, 1), 0, 72, 1.0, 10, 32)] + [r_ for r_ in cap((s * .14, .10, 1), 72, 72, .93, 1, 32)], True); fix(q, Matrix.Translation(c + A([s * .012, -.10, .02])) @ Matrix.Scale(.325, 4)); col(q, RED, .3, g=.6); add(q)
        # orange indicator, mirror, horn
        q = ball("ind", (s * 1.05, -2.78, 1.50), .085, (1, .8, 1.1), 16); col(q, "#ff9d2e", .2, g=.5); add(q)
        add(swoop("mirrorarm", [(s * 1.10, -2.45, 2.20, .022), (s * 1.42, -2.68, 2.30, .022), (s * 1.46, -2.66, 2.05, .022)], n=12, seg=8)); col(out[-1], CHR, .3)
        q = Loft([(s * 1.47, -2.68, 1.62, .11, .05), (s * 1.47, -2.68, 1.80, .15, .07), (s * 1.47, -2.68, 2.05, .15, .07), (s * 1.47, -2.68, 2.18, .10, .05)], (1, 0, 0), 3).mesh("mirror", 10, 20, (.6, .6)); col(q, RED, .3); add(q)
        # side door and window of the cab. Sides of the loft along Y: angle 0 = +X, 180 = -X, up = -90
        a0 = 0 if s > 0 else 180; up = -1 if s > 0 else 1
        q = C.patch(1.95, 4.35, a0 + up * 4 - 24, a0 + up * 4 + 24, .022, round=7, na=30); col(q, RED, .3, g=.6); add(q)
        q = C.patch(2.1, 4.2, a0 + up * 24 - 12, a0 + up * 24 + 12, .040, round=4, na=28); col(q, CRM, .3, g=.4); add(q)
        q = C.patch(2.22, 4.08, a0 + up * 24 - 10, a0 + up * 24 + 10, .052, round=4, na=28); col(q, GLASS, .12, GLASS2); add(q)
        add(swoop("handle", [(s * 1.23, -1.20, 1.66, .02), (s * 1.27, -1.27, 1.66, .026), (s * 1.27, -1.42, 1.66, .026), (s * 1.23, -1.50, 1.66, .02)], (0, 0, 1), 10, 8)); col(out[-1], CHR, .2)
        # crest on the door
        q = Loft([(s * 1.225, -1.62, 1.02, .02, .02), (s * 1.235, -1.62, 1.12, .02, .13), (s * 1.24, -1.62, 1.28, .02, .20), (s * 1.235, -1.62, 1.44, .02, .17)], (1, 0, 0), 2.4).mesh("crest", 12, 20, (.4, .3)); col(q, "#f0b93a", .3); add(q)
        q = Loft([(s * 1.25, -1.62, 1.12, .02, .06), (s * 1.255, -1.62, 1.22, .02, .09), (s * 1.255, -1.62, 1.30, .02, .055), (s * 1.25, -1.62, 1.41, .01, .008)], (1, 0, 0)).mesh("drop", 12, 16, (.9, .4)); col(q, "#2a86a8", .3); add(q)
        # lockers with rolling shutters
        for u0, u1 in ((.42, 1.62), (2.45, 3.45)):
            um = lambda t: u0 + (u1 - u0) * t
            q = B.patch(u0, u1, a0 + up * 5 - 27, a0 + up * 5 + 27, .030, round=8, na=30); col(q, CHR, .3, g=.5); add(q)
            q = B.patch(um(.07), um(.93), a0 + up * 5 - 24, a0 + up * 5 + 24, .036, round=8, na=30); col(q, DARK, .5); add(q)
            for k in range(7):
                aa = a0 + up * (5 - 19 + k * 6.6); q = B.patch(um(.10), um(.90), aa - 3.1, aa + 3.1, .062, round=8, na=24, flat=3); col(q, "#b9c8cb", .35, g=.8); add(q)
            y = B.frame(um(.5))[0][1]; z = B.at(um(.5), a0 - up * 17)[0]; add(swoop("grip", [(z[0] + s * .05, y - .20, z[2], .018), (z[0] + s * .10, y - .16, z[2], .022), (z[0] + s * .10, y + .16, z[2], .022), (z[0] + s * .05, y + .20, z[2], .018)], (0, 0, 1), 10, 8)); col(out[-1], "#f0b93a", .3)
        # hose reel between the lockers
        c = B.at(2.02, a0 - up * 3)[0]
        for rr, d, cc in ((.40, .05, CHR), (.33, .09, "#e2552d")): 
            for k in range(3 if rr < .4 else 1):
                q = bpy.ops.mesh.primitive_torus_add(major_radius=rr - .085 * k, minor_radius=.052 if rr < .4 else .045, major_segments=36, minor_segments=10, location=(c[0] + s * (d - .02), c[1], c[2]), rotation=(0, rad(90), 0)); q = bpy.context.object; q.name = "reel"; smooth(q); col(q, cc, .6 if rr < .4 else .25, g=.5); add(q)
        q = ball("hub", (c[0] + s * .06, c[1], c[2]), .12, (.6, 1, 1), 18); col(q, "#f0b93a", .25); add(q)
        # fenders like eyebrows over the wheels
        for y, h in ((-1.62, 0), (1.62, 0)):
            pts = [(s * 1.20, y + .84 * math.cos(rad(a)), .52 + .80 * math.sin(rad(a)), .30 * (.55 + .45 * math.sin(rad(a))), .10) for a in np.linspace(-6, 186, 9)]
            q = Loft(pts, (1, 0, 0), 2.6).mesh("fender", 34, 18, (.6, .6)); col(q, RED if y < 0 else RED, .3, g=.55); add(q)
            pts = [(s * 1.44, y + .87 * math.cos(rad(a)), .52 + .83 * math.sin(rad(a)), .030, .030) for a in np.linspace(-4, 184, 9)]
            q = Loft(pts, (1, 0, 0)).mesh("lip", 34, 8, (.6, .6)); col(q, CRM, .3, g=.3); add(q)
            q = cube("well", (s * .92, y, .70), (.5, 1.42, 1.1), bevel=.1); col(q, "#20262e", .9, g=0); add(q)
            out.extend(wheel(s * 1.22, y))
        # step
        q = cube("step", (s * 1.20, -.36, .50), (.34, .62, .09), bevel=.035); col(q, CHR, .3); add(q)
        # tail lights
        for z, cc in ((1.2, "#ff4a30"), (1.42, "#ff9d2e")): q = ball("tail", (s * .85, 3.10, z), .095, (1, .6, 1), 14); col(q, cc, .2, g=.4); add(q)
    # ---- grille: a wide grin
    G = Loft([(0, -2.58, .74, 1.00, .42, 3.2), (0, -2.64, 1.05, 1.10, .50, 3.2), (0, -2.60, 1.40, 1.10, .48, 3.2)], (1, 0, 0)); q = G.mesh("snout", 10, 56, (.35, .35)); col(q, RED, .3, g=.5); add(q)
    smile = lambda aa, uu, x, y: (aa, uu + .42 * abs(x) ** 2)
    q = G.patch(.42, 1.42, -90 - 25, -90 + 25, .045, round=2.8, na=32, bend=smile); col(q, CHR, .2, g=.9); add(q)
    q = G.patch(.55, 1.30, -90 - 22, -90 + 22, .056, round=2.8, na=32, bend=smile); col(q, "#20262e", .6, g=0); add(q)
    for k in range(-4, 5):
        a = -90 + k * 4.5; h = .30 * (1 - abs(k / 6.0) ** 2.2); m = .925 + .42 * abs(k * 4.5 / 23) ** 2; q = G.patch(m - h, m + h, a - 1.5, a + 1.5, .088, round=5, na=24); col(q, CRM, .3, g=.5); add(q)
    # bumper: an enormous lower lip
    pts = [(-1.42, -1.98, .62, .15, .13), (-1.34, -2.62, .60, .21, .19), (-.80, -3.10, .56, .25, .22), (0, -3.24, .54, .27, .23), (.80, -3.10, .56, .25, .22), (1.34, -2.62, .60, .21, .19), (1.42, -1.98, .62, .15, .13)]
    U = Loft(pts, (0, 0, 1), 3.0); q = U.mesh("bumper", 44, 28, (.8, .8)); col(q, CRM, .25, g=.95); add(q)
    q = U.band(.25, 5.75, .012, 28, 40); bpy.data.objects.remove(q)
    for s in (-1, 1):
        q = Loft([(s * .62, -3.36, .36, .07, .07), (s * .62, -3.42, .60, .085, .085), (s * .62, -3.38, .86, .07, .07)]).mesh("horn", 8, 18, (.8, .8)); col(q, DARK, .6); add(q)
        q = lathe("fog", [(0, -.05), (.12, -.04), (.13, .04), (.11, .06), (.08, .09), (0, .10)], seg=24); fix(q, frame((s * 1.10, -3.02, .60), (s * .45, -1, 0), (0, 0, -1))); col(q, "#ffdf8a", .2, emit=.15); add(q)
    # number plate
    q = cube("plate", (0, -3.50, .54), (.62, .05, .19), bevel=.02); col(q, "#fbf6ea", .5, g=.2); add(q)
    t = bpy.data.curves.new("t", "FONT"); t.body = "HOT 112"; t.size = .15; t.extrude = .008; t.align_x = "CENTER"; t.align_y = "CENTER"; t.resolution_u = 2; to = kit._obj("txt", t); to.location = (0, -3.53, .54); to.rotation_euler = (rad(90), 0, 0); to = kit.to_mesh(to); smooth(to, False); col(to, DARK, .6, g=0); add(to)
    # ---- blue lights: far too big
    for x in (-.70, .70):
        q = lathe("base", [(0, 0), (.36, 0), (.37, .05), (.31, .13), (0, .13)], (x, -1.98, 3.06), 32); col(q, CHR, .25); add(q)
        q = lathe("blue", [(.29, .10), (.33, .20), (.335, .34), (.28, .50), (.16, .60), (0, .63)], (x, -1.98, 3.06), 32); col(q, "#1a55d8", .12, "#63b4ff", emit=.55); add(q)
        for k in range(3): q = lathe("ring", [(.325 - k * .0, .17 + k * .11), (.352 - k * .008, .19 + k * .11), (.352 - k * .008, .215 + k * .11), (.325 - k * .0, .235 + k * .11)], (x, -1.98, 3.06), 32); col(q, "#1c48b4", .2, "#3b84f0", emit=.3); add(q)
    # bell and horns between the lights
    q = lathe("bell", [(0, .34), (.07, .33), (.12, .25), (.14, .12), (.20, .02), (.21, -.01), (.17, -.01), (.10, .10)], (0, -2.20, 3.16), 28); col(q, "#f0b93a", .2, g=.8); add(q)
    q = ball("clap", (0, -2.20, 3.15), .055, seg=12); col(q, DARK, .5); add(q)
    add(swoop("bow", [(-.27, -2.20, 3.08, .022), (-.27, -2.20, 3.42, .022), (0, -2.20, 3.56, .026), (.27, -2.20, 3.42, .022), (.27, -2.20, 3.08, .022)], (0, 1, 0), 22, 8)); col(out[-1], CHR, .25)
    # ---- ladder: tiny steps between fat rails, bent like a banana, and much too long
    def rail(y): t = (y + 3.0) / 6.9; return 3.36 + .16 * math.sin(t * math.pi) * -1 + .34 * t ** 3
    ys = np.linspace(-1.15, 3.9, 9)
    for s in (-1, 1): add(Loft([(s * .36, y, rail(y), .045, .085) for y in ys], (1, 0, 0), 3.2).mesh("rail", 26, 12, (.5, .5))); col(out[-1], "#f0b93a", .35, g=.5)
    for y in np.arange(-1.0, 3.85, .21): add(tube("rung", (-.34, y, rail(y)), (.34, y, rail(y)), .024, seg=8)); col(out[-1], CHR, .3)
    ys = np.linspace(-.55, 4.25, 8)
    for s in (-1, 1): add(Loft([(s * .25, y, rail(y) + .17, .035, .065) for y in ys], (1, 0, 0), 3.2).mesh("rail", 22, 10, (.5, .5))); col(out[-1], "#f7c95a", .35, g=.5)
    for y in np.arange(-.45, 4.2, .21): add(tube("rung", (-.24, y, rail(y) + .17), (.24, y, rail(y) + .17), .020, seg=8)); col(out[-1], CHR, .3)
    for y in (-.2, 2.5):
        for s in (-1, 1): add(Loft([(s * .42, y, 2.60, .10, .10), (s * .38, y, 2.95, .06, .07), (s * .38, y, rail(y) - .05, .07, .10)]).mesh("stand", 8, 12, (.3, .3))); col(out[-1], RED, .3)
    # rolled mattress and a rubber duck on the roof: volunteers
    q = Loft([(-1.0, 1.0, 3.0, .24, .24), (-.72, 1.0, 3.0, .26, .26), (-.62, 1.0, 3.0, .25, .25)], (0, 1, 0)); 
    # hose connection at the side near the back and one at the back
    for c, d in (((1.30, .72, .98), (1, 0, 0)),):
        q = lathe("valve", [(0, -.1), (.13, -.08), (.13, 0), (.10, .03), (.10, .14), (.145, .15), (.145, .22), (.09, .22), (0, .20)], seg=24); fix(q, frame(c, d, (0, -1, 0))); col(q, "#f0b93a", .25, g=.6); add(q)
    return out


def sheet_(L, u0, u1, a0, a1, d):
    from people import sheet
    return sheet(L, u0, u1, a0, a1, d, 34, 7)
