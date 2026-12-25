from people import *
FR = "#fac4a0"


def noodle_head(expr="panic", helm=(-8, 0, 0, .0), look=(-.4, -1, 0)):
    out = []; hair = "#e06a24"
    def skull(P):
        q = P.copy(); q[:, 0] = np.abs(q[:, 0])
        d = s_egg(q, (0, .02, .06), (.125, .135, .165)); d = join_soft(d, s_limb(q, (0, -.02, .0), (0, -.045, -.17), .108, .066), .06); d = join_soft(d, s_ball(q, (0, -.075, -.215), .036), .04)
        return join_soft(d, s_ball(q, (.07, -.085, -.03), .04), .05)
    def mouth(P):
        x, z = P[:, 0] - .005, P[:, 2] + .130; w = .056 + .010 * np.clip(-z / .06, -1, 1) + .004 * np.sin(z * 90)
        if expr == "panic": k = np.hypot(x / w, z / .070); d = (k - 1) * .05
        else: a = np.hypot(x, z - .02) - .078; b = .16 - np.hypot(x, z - .165); d = -join_soft(-a, -b, .008)
        return np.maximum(d, P[:, 1] + .02)
    o = sdf("head", lambda P: cut_soft(join_soft(skull(P), np.maximum(np.abs(mouth(P)) - .004, skull(P) - .006), .012), mouth(P), .006), (-.17, -.17, -.28), (.17, .18, .24), .0055, 5000); col(o, FR, .65, g=.35)
    rng = np.random.RandomState(4); fre = [(s * rng.uniform(.045, .10), rng.uniform(-.075, -.03)) for s in (-1, 1) for _ in range(6)]
    def skin(P, c):
        r = np.exp(-((np.abs(P[:, 0]) - .075) ** 2 + (P[:, 2] + .045) ** 2) / .0016) * (P[:, 1] < -.03); c = mixc(c, srgb("#ef7d62"), .5 * r); return mixc(c, srgb("#5a1420"), np.minimum((.007 - mouth(P)) / .002, (-.006 - skull(P)) / .004))
    tint(o, skin); out.append(o)
    for z0, z1 in ((-.090, -.05), (-.205, -.182)) if expr == "panic" else ((-.152, .0),):
        t = sdf("teeth", teeth(mouth, skull, z0, z1, .008, .02), (-.10, -.16, -.21), (.10, 0, .02), .0045, 900); col(t, "#fffaf0", .3, g=.1); out.append(t)
    t = sdf("tongue", lambda P: np.maximum(s_egg(P, (.004, -.068, -.160), (.036, .045, .024)), mouth(P) + .002), (-.08, -.14, -.21), (.08, 0, -.10), .005, 700); col(t, "#e2605f", .5, g=.4); out.append(t)
    n = Loft([(0, -.115, .045, .016, .016), (0, -.150, .02, .021, .020), (0, -.205, .006, .024, .022), (0, -.250, -.006, .034, .031), (0, -.270, -.014, .030, .028)], (1, 0, 0)).mesh("nose", 18, 18, (.6, .9)); col(n, FR, .55, "#ee8a6a", axis=1); 
    P = world_verts(n); paint(n, mixc(srgb(FR), srgb("#ee7f62"), (-P[:, 1] - .14) / .11)); out.append(n)
    for s in (-1, 1):
        c = (s * .094, -.128, .038)
        out += eye(c, .062, look=look, up=62, low=-60, roll=-s * 10, iris="#4c9a4a", skin=FR, size=25, pupil=10, tall=1.18, lid=1.06)
        r = bpy.ops.mesh.primitive_torus_add(major_radius=.094, minor_radius=.0125, major_segments=40, minor_segments=10, location=(c[0], c[1] - .042, c[2] - .002), rotation=(rad(90), 0, rad(s * 9))); r = bpy.context.object; smooth(r); r.scale = (1, 1, 1); col(r, "#20262e", .3, g=.3); out.append(r)
        out.append(swoop("temple", [(s * .185, -.155, .05, .008), (s * .182, -.06, .055, .008), (s * .150, .05, .05, .008)], n=10, seg=8)); col(out[-1], "#20262e", .3, g=.3)
        out.append(brow((s * .035, -.178, .170), (s * .095, -.190, .176), (s * .165, -.150, .130), .017, hair, s))
        e = sdf("ear", lambda P: cut_soft(s_egg(P, (0, 0, 0), (.02, .05, .062)), s_egg(P, (s * .016, -.012, .004), (.012, .03, .040)), .008), (-.03, -.07, -.075), (.03, .07, .075), .006, 700); e.location = (s * .150, .015, -.01); e.rotation_euler = (0, rad(s * 24), rad(-s * 42)); col(e, FR, .65, "#f7c6a6"); out.append(e)
        for k, (a, l, dz) in enumerate(((0, .13, -.02), (25, .11, .02), (-30, .10, -.05))):
            p = A([s * .125, .035, .03 + dz * .5]); q = p + l * A([s * math.cos(rad(a)), .35, math.sin(rad(a)) - .25]); m = p * .45 + q * .55 + A([0, 0, .025]); h = Loft([(*p, .036, .03), (*m, .032, .024), (*q, .003, .003)], (0, 0, 1)).mesh("tuft", 12, 10, (.6, .9)); col(h, hair, .85, "#f59a45"); out.append(h)
    b = swoop("bridge", [(-.014, -.176, .055, .009), (0, -.180, .066, .009), (.014, -.176, .055, .009)], (0, 1, 0), 8, 8); col(b, "#20262e", .3, g=.3); out.append(b)
    for x, z, a in ((.0, -.235, 0), (.02, -.24, 20), (-.018, -.237, -25)):
        h = swoop("beard", [(x * .6, -.10, z, .011), (x, -.118, z - .03, .008), (x * 1.6, -.112, z - .058, .002)], n=8, seg=8); col(h, hair, .85, g=.4); out.append(h)
    hm = helmet(.215, "#f2c230", "#2b4a72", badge="#f6e6bd", brim=.27, back=.42, tall=1.08); place(hm, Matrix.Translation((helm[2], .05, .125 + helm[3])) @ Euler((rad(helm[0]), rad(helm[1]), 0)).to_matrix().to_4x4()); out += hm
    return out


def noodle(pose):
    up, legs, info = [], [], {}
    # coat: far too wide, like a bell on a stick
    T = Loft([(0, -.01, .76, .225, .195, 2.2), (0, -.02, .84, .210, .18, 2.2), (0, -.045, .97, .140, .13, 2.2), (0, -.045, 1.10, .122, .115, 2.2), (0, -.01, 1.24, .145, .125, 2.2), (0, .03, 1.36, .160, .125, 2.2), (0, .035, 1.43, .100, .09, 2)])
    up += coat(T, NAVY, "#f2c230", bands=((.35, .9), (3.6, 4.05)), pockets=((1.15, 2.0, -148, -112), (1.15, 2.0, -68, -32)), flap=(.03, 5.3), buttons=4, w=11, seg=40)
    b = T.band(2.15, 2.6, .016, 48, 4); col(b, "#c9512c", .6, g=.3); up.append(b)
    q = T.patch(2.05, 2.7, -106, -74, .035, round=6); col(q, "#e2ae3a", .3, g=.5); up.append(q)
    c = Loft([(0, .035, 1.395, .118, .105), (0, .02, 1.455, .108, .10), (0, .01, 1.50, .122, .11)]).mesh("collar", 8, 32, (.1, .1)); col(c, "#c9512c", .8, g=.5); up.append(c)
    hp = A(pose.get("head", (0, -.09, 1.95))); nk = Loft([(0, .03, 1.38, .062, .062), (0, .015, 1.49, .046, .046), (hp[0] * .4, -.045, 1.60, .050, .060), (hp[0] * .8, hp[1] * .75 + .02, hp[2] - .19, .046, .046), (hp[0], hp[1] + .02, hp[2] - .05, .06, .06)]).mesh("neck", 18, 20, (.2, .2)); col(nk, "#d98f6c", .65, FR); up.append(nk)
    q = Loft([(0, .02, 1.47, .08, .075), (0, .0, 1.50, .078, .072)]).mesh("scarf", 4, 28, (.5, .5)); col(q, "#f6e6bd", .8, g=.4); up.append(q)
    H = Matrix.Translation(hp) @ Euler((rad(pose.get("nod", 0)), rad(pose.get("tilt", 0)), rad(pose.get("turn", 0)))).to_matrix().to_4x4(); up += place(noodle_head(pose.get("face", "panic"), pose.get("helm", (-8, 0, 0, 0)), pose.get("look", (-.4, -1, 0))), H)
    w, sb = "#d9482f", CREAM
    def arm(pts, cut, kind, z, palm, size, left, **k):
        """sleeve ends too early: a bare thin wrist, then a huge glove"""
        L = Loft(pts, None); q = Loft([(*L.frame(u)[0], .030, .030) for u in np.linspace(cut - .3, len(pts) - 1, 5)], None).mesh("wrist", 14, 14); col(q, FR, .65, g=.4); up.append(q)
        S = Loft([(*L.frame(u)[0], *(L.frame(u)[4][:2])) for u in np.linspace(0, cut, 6)], None); o = S.mesh("sleeve", 26, 20, (.9, .1)); col(o, NAVY, .75, g=.55); up.append(o); q = S.band(4.1, 4.95, .010, 24, 4); col(q, "#f2c230", .45, g=.2); up.append(q)
        if kind: up.extend(place(glove(kind, w, sb, **k), frame(A(pts[-1][:3]) + unit(z) * .11 * size, z, palm, size, left)))
    if pose["name"] == "crew":
        arm([(-.13, .03, 1.345, .064, .064), (-.27, .02, 1.17, .052, .052), (-.39, -.06, 1.17, .054, .054), (-.47, -.14, 1.36, .060, .060), (-.53, -.18, 1.56, .05, .05)], 3.1, "point", (-1, -.30, .22), (-.1, .6, -1), 1.05, False)
        arm([(.13, .03, 1.345, .064, .064), (.30, .04, 1.27, .052, .052), (.52, .03, 1.42, .054, .054), (.52, -.02, 1.70, .060, .060), (.40, -.06, 1.93, .05, .05)], 3.0, "claw", (-.35, -.10, 1), (-1, -.1, -.35), 1.05, True)
    if pose["name"] == "play":
        # a sausage on a very long fork, the phone in the other hand
        a, b = A([-.30, -.36, 1.18]), A([.10, -2.05, 1.62]); d = unit(b - a); g, wr, Z = grip(a, d, (.6, 0, -.8), R=.022, size=1.0, c=w, cuff=sb); up.extend(g); e = wr
        arm([(-.13, .03, 1.345, .064, .064), (-.33, .05, 1.19, .052, .052), (-.42, .0, 1.06, .054, .054), (*(A([-.42, 0, 1.06]) * .35 + e * .65), .060, .060), (*e, .05, .05)], 3.0, None, 0, 0, 1, False)
        info["fork"] = b; q = swoop("stick", [(*(a - d * .38), .016), (*a, .015), (*(a * .5 + b * .5 + A([0, 0, -.05])), .013), (*b, .012)], n=16, seg=10); col(q, "#9a5b30", .7, g=.3); up.append(q)
        for s in (-1, 1): q = swoop("prong", [(*b, .009), (*(b + A([s * .045, -.03, 0])), .009), (*(b + d * .16 + A([s * .045, 0, 0])), .006)], n=8, seg=8); col(q, "#c4ccd2", .3, g=.3); up.append(q)
        s0 = b + d * .12; q = swoop("sausage", [(*(s0 + A([-.31, 0, .12])), .055), (*(s0 + A([-.17, 0, .01])), .066), (*(s0 + A([.0, 0, -.025])), .070), (*(s0 + A([.17, 0, .01])), .066), (*(s0 + A([.31, 0, .12])), .055)], (0, 1, 0), 24, 16, (1, 1)); col(q, "#8c2f1c", .35, "#c9572f"); up.append(q)
        arm([(.13, .03, 1.345, .064, .064), (.30, .06, 1.17, .052, .052), (.37, .03, 1.00, .054, .054), (.31, -.08, .93, .060, .060), (.24, -.14, .93, .05, .05)], 3.0, "fist", (-1, -.25, -.1), (0, .4, -1), .95, True)
    for s in (-1, 1):
        f = A(pose.get("feet", {}).get(s, (s * .17, 0, 0))); k = A(pose.get("knee", {}).get(s, (s * .14, -.05, .46)))
        L = Loft([(s * .075, 0, .86, .085, .09), (*(k * .5 + A([s * .08, 0, .86]) * .5), .066, .068), (*k, .056, .058), (*(k * .45 + (f + A([0, .01, .36])) * .55), .066, .068), (*(f + A([0, .01, .33])), .088, .088)]); o = L.mesh("leg", 26, 20, (.2, .05)); col(o, "#d99a2c", .8, g=.55); legs.append(o)
        q = L.band(3.3, 3.8, .010, 24, 4); col(q, CREAM, .45, g=.2); legs.append(q)
        q = Loft([(*(f + A([0, .01, .2])), .038, .038), (*(f + A([0, .01, .40])), .036, .036)]).mesh("sock", 4, 14); col(q, "#d9482f", .8, g=.3); legs.append(q)
        legs += place(boot(c="#d9482f", top="#f6e6bd", h=.20), Matrix.Translation(f) @ Euler((0, 0, rad(pose.get("toes", {}).get(s, s * 14)))).to_matrix().to_4x4() @ Matrix.Scale(1.22, 4))
    return up + legs, info
