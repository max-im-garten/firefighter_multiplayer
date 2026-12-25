"""The volunteer: every player, as the others see them. Moved by src/figure.gd.
Kneaded looking to -Y like everything else, then turned around (in Godot it looks to -Z, the feet at the origin).
Body: one skin over a flat skeleton (no bone hangs on another one, all of them point up), so that figure.gd can lay arms and legs like sausages.
Everything else is a loose piece like in real stop-motion: hands, mouths, eyes, lids, brows, moustache, helmet, boots.
What takes the colour of the player is nearly white here; UV2.y says how much of the tint it takes."""
from clay import *
from people import NAVY, BRASS, YEL, BOOT, helmet, button, surf
U = .82  # the head is kneaded in the size of the mockup and then made smaller
HIP, SHOULDER, ARM, ANKLE = (.135, .47), (.255, .93), .50, .13  # the same numbers stand in figure.gd
WHITE, DARK, LIP = "#f3efec", "#74202a", "#f0a89c"
TOOTH, TONGUE = "#f3e6c4", "#d4555a"
SPINE = [("hips", .50), ("spine", .68), ("chest", .88), ("neck", 1.02)]

def turn(objs):
    for o in objs: o.matrix_basis = Matrix.Rotation(math.pi, 4, "Z") @ o.matrix_basis
    return objs
def mask(objs, m):
    for o in objs: rest_uv(o, m)
    return objs
def shade(objs, dist=.16, strength=.7, others=()):
    """contact shadows; the others only throw shadows"""
    c = []
    for o in others: k = o.copy(); k.data = o.data.copy(); bpy.context.scene.collection.objects.link(k); c.append(k)
    bpy.context.view_layer.update(); bake_ao(list(objs) + c, dist, 48, strength, False)
    for k in c: bpy.data.objects.remove(k)
    return objs
def knead(name, pts, c, sides=12, wob=.006, seed=0, folds=0.0, freq=70, k=6):
    """a rolled sausage of even rings: bends better than a lump. pts = (x, y, z, r). Round ends"""
    q = curve(pts, k); e0, e1 = unit(q[0, :3] - q[1, :3]), unit(q[-1, :3] - q[-2, :3]); r0, r1 = q[0, 3], q[-1, 3]
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]); q[:, 3] *= 1 + folds * np.sin(L * freq + seed)
    q = np.array([(*(q[0, :3] + e0 * r0 * a), r0 * b) for a, b in ((.75, .5), (.45, .86))] + list(q) + [(*(q[-1, :3] + e1 * r1 * a), r1 * b) for a, b in ((.45, .86), (.75, .5))])
    d = np.gradient(q[:, :3], axis=0); up = V(0, 0, 1) if abs(unit(d[0])[2]) < .8 else V(0, 1, 0); v = []; n = len(q)
    for i in range(n):
        t = unit(d[i]); up = unit(up - t * (up @ t)); s = np.cross(t, up)
        for a in np.arange(sides) * 2 * math.pi / sides + (i % 2) * math.pi / sides: v.append(q[i, :3] + (up * math.cos(a) + s * math.sin(a)) * q[i, 3])
    v = np.array(v + [q[0, :3] + e0 * r0 * .2, q[-1, :3] + e1 * r1 * .2]); f = []
    for i in range(n - 1):
        for a in range(sides):
            b = (a + 1) % sides; p, p1, w, w1 = i * sides + a, i * sides + b, (i + 1) * sides + a, (i + 1) * sides + b
            f += [(p, p1, w), (p1, w1, w)] if i % 2 == 0 else [(p, p1, w1), (p, w1, w)]
    for a in range(sides): f += [(n * sides, (a + 1) % sides, a), (n * sides + 1, (n - 1) * sides + a, (n - 1) * sides + (a + 1) % sides)]
    v = v + wob * 2 * (np.stack([noise3(v, 7, seed + i) for i in range(3)], 1) - .5)
    me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], f); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    fix_normals(o); smooth(o); color(o, c); return tint(o, c, seed)


# ---------- the body ----------
def body():
    coat = lambda P: join_soft(join_soft(s_egg(P, (0, 0, .64), (.435, .375, .280)), s_egg(P, (0, 0, .87), (.295, .27, .205)), .14), s_limb(P, (-.225, 0, .925), (.225, 0, .925), .112), .08)
    a = dict(area=((-.6, -.6, .1), (.6, .6, 1.3))); dk = "#33496f"
    o = [clay("coat", coat, NAVY, .017, 1300, .010, 4.5, 1, 24, .07, .014, **a)]
    o.append(clay("hem", band(coat, lambda P: .455 + .014 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 3), .040, .024, .02), YEL, .015, 520, .005, 9, 2, 12, .04, .008, **a))
    o.append(clay("belt", band(coat, lambda P: .60 + .02 * P[:, 0], .036, .020, .012), "#6a3f2a", .014, 420, .003, 9, 3, 8, .04, .006, **a))
    p, n = surf(coat, .02, .60); F = frame((1, 0, 0), n); p = p + n * .026
    o.append(clay("buckle", lambda P: cut_soft(s_slab(P, p, (.082, .066, .018), F, .016), s_slab(P, p, (.048, .034, .06), F, .015), .006), BRASS, .008, 200, .003, 11, 3, 4, .03, .005, lo=p - .15, hi=p + .15))
    o.append(clay("placket", lambda P: both(coat(P) - .014, both(np.abs(P[:, 0] - .015) - .066, P[:, 1], .01), .010), dk, .013, 280, .003, 9, 4, 6, .04, .005, lo=(-.10, -.6, .3), hi=(.13, 0, 1.08)))
    for i, z in enumerate((.53, .73, .84)):
        p, n = surf(coat, .015 + .010 * (-1) ** i, z); b = button(p + n * .026, n, r=.034, seed=i); mod(b, "DECIMATE", ratio=.20); o.append(apply(b))
    for s in (-1, 1):
        p, n = surf(coat, s * .215, .765); F = frame((1, 0, 0), n) @ rotm(0, 0, s * 6)
        o.append(clay("pocket", lambda P: join_soft(s_slab(P, p + n * .009, (.080, .066, .018), F, .018), s_slab(P, p + n * .024 + F[:, 1] * .056, (.088, .026, .016), F, .015), .004), dk, .011, 170, .003, 11, 5, 4, .03, .005, lo=p - .16, hi=p + .16))
    mask(o, 0)
    col = [clay("collar", lambda P: s_torus(P, (0, -.02, 1.025), .195, .046, (0, -.20, 1), (1.12, 1.0)), WHITE, .015, 420, .006, 9, 6, 10, .04, .009, **a),
           clay("knot", lambda P: join_soft(s_ball(P, (.02, -.255, .975), .038), s_path(P, [(.02, -.255, .97, .02), (.05, -.295, .925, .034), (.075, -.315, .875, .010)]), .01), WHITE, .011, 150, .003, 9, 6, 3, .03, .005, **a),
           clay("knot", lambda P: s_path(P, [(.02, -.255, .97, .02), (-.02, -.295, .925, .032), (-.06, -.325, .885, .010)]), WHITE, .011, 110, .003, 9, 7, 3, .03, .005, **a)]
    o += mask(col, 1)
    limbs = []
    for s in (-1, 1):
        x0, z0 = SHOULDER; L = ARM
        limbs.append(knead("sleeve", [(s * (x0 - .03), 0, z0, .118), (s * (x0 + L * .2), 0, z0, .118), (s * (x0 + L * .5), 0, z0, .108), (s * (x0 + L * .75), 0, z0, .098), (s * (x0 + L), 0, z0, .088)], NAVY, 10, .007, 3 + s, .035, 62, 5))
        limbs.append(ring((s * (x0 + L * .80), 0, z0), .089, (1, 0, 0), .024, .034, YEL))
        x1, z1 = HIP
        limbs.append(knead("trouser", [(s * x1, 0, z1 + .02, .135), (s * x1, 0, .36, .130), (s * x1, 0, .24, .118), (s * x1, 0, ANKLE + .02, .100)], "#2c3c58", 10, .006, 7 + s, .03, 60, 3))
        limbs.append(ring((s * x1, 0, .285), .117, (0, 0, 1), .018, .022, YEL))
    o += mask(limbs, 0); turn(o)
    for k in o: apply(k); k.data.transform(k.matrix_basis); k.matrix_basis = Matrix.Identity(4)
    for k, m in ((k, 1.0 if k in col else 0.0) for k in o): rest_uv(k, m)
    shade([k for k in o if k not in limbs], .22, .75); shade(limbs, .06, .7)
    skin = []; bones = [("root", (0, 0, 0))] + [(n, (0, 0, z)) for n, z in SPINE] + [("belly", (0, .22, .62))]
    for n, s in (("L", -1), ("R", 1)):
        bones += [("arm%s%d" % (n, k), (s * (SHOULDER[0] + ARM * k / 4), 0, SHOULDER[1])) for k in range(5)]
        bones += [("leg%s%d" % (n, k), (s * HIP[0], 0, HIP[1] + (ANKLE - HIP[1]) * k / 3)) for k in range(4)]
    for k in o:
        P = np.array([v.co[:] for v in k.data.vertices]); W = {}
        if k in limbs:
            s = "R" if P[:, 0].mean() > 0 else "L"; arm = P[:, 2].mean() > .7; n = 4 if arm else 3
            t = np.clip((np.abs(P[:, 0]) - SHOULDER[0]) / ARM if arm else (HIP[1] - P[:, 2]) / (HIP[1] - ANKLE), 0, 1) * n
            if k.name.startswith("ring"): t[:] = t.mean()
            for j in range(n + 1): W["%s%s%d" % ("arm" if arm else "leg", s, j)] = np.clip(1 - np.abs(t - j), 0, 1)
        else:
            z = [q[1] for q in SPINE]; q = P if len(P) > 260 or k.name.startswith(("placket", "coat", "hem", "belt", "collar")) else np.tile(P.mean(0), (len(P), 1))  # buttons and pockets do not bend
            t = np.interp(q[:, 2], z, range(4)); f = t % 1; t = np.floor(t) + f * f * (3 - 2 * f)
            b = .8 * np.exp(-(((q - V(0, .30, .61)) / V(.30, .24, .19)) ** 2).sum(1))
            for j, (n, _) in enumerate(SPINE): W[n] = np.clip(1 - np.abs(t - j), 0, 1) * (1 - b)
            W["belly"] = b
        for n, w in W.items():
            g = k.vertex_groups.new(name=n)
            for i in np.nonzero(w > .004)[0]: g.add([int(i)], float(w[i]), "REPLACE")
    b = join(o, "Body"); arm = bpy.data.armatures.new("Bones"); ao = bpy.data.objects.new("Bones", arm); bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode="EDIT")
    for n, h in bones:
        e = arm.edit_bones.new(n); e.head = h; e.tail = Vector(h) + Vector((0, 0, .1)); e.roll = 0
        if n != "root": e.parent = arm.edit_bones["root"]
    bpy.ops.object.mode_set(mode="OBJECT"); b.parent = ao; mod(b, "ARMATURE", object=ao); return [ao, b]

def ring(c, R, n, h, thick, col, sides=12):
    """a flat strip of clay around a limb: 4 corners per side"""
    F = frame((0, 0, 1) if abs(n[2]) < .9 else (1, 0, 0), n); v = []; f = []
    pr = [(R - .004, -h), (R + thick * .62, -h * .8), (R + thick * .62, h * .8), (R - .004, h)]
    for i in range(sides):
        a = i * 2 * math.pi / sides
        for r, y in pr: v.append(V(*c) + F[:, 0] * math.cos(a) * r + F[:, 1] * math.sin(a) * r + F[:, 2] * y)
    for i in range(sides):
        j = (i + 1) % sides; f += [(i * 4 + k, j * 4 + k, j * 4 + k + 1, i * 4 + k + 1) for k in range(3)]
    me = bpy.data.meshes.new("ring"); v = np.array(v); v = v + .005 * 2 * (np.stack([noise3(v, 9, 3 + i) for i in range(3)], 1) - .5)
    me.from_pydata(v.tolist(), [], f); me.update(); o = bpy.data.objects.new("ring", me); bpy.context.scene.collection.objects.link(o); fix_normals(o); smooth(o); color(o, col); return tint(o, col, 3)

def boot():
    o = [clay("boot", lambda P: np.maximum(join_soft(join_soft(s_egg(P, (0, -.115, .085), (.135, .165, .100)), s_egg(P, (0, .045, .095), (.108, .120, .110)), .04), s_limb(P, (0, .03, .10), (0, .03, .215), .100, .106), .04), .03 - P[:, 2]), BOOT, .014, 420, .007, 8, 1, 8, .05, .011, area=((-.3, -.4, -.1), (.3, .3, .4))),
         clay("sole", lambda P: both(join_soft(s_egg(P, (0, -.115, .035), (.158, .192, .08)), s_egg(P, (0, .055, .035), (.126, .142, .08)), .035), np.abs(P[:, 2] - .024) - .025, .01), "#6b5a4a", .013, 180, .003, 10, 1, 3, .03, .005, area=((-.3, -.4, -.1), (.3, .3, .4))),
         clay("top", lambda P: s_torus(P, (0, .03, .215), .102, .026), "#6b5a4a", .013, 130, .004, 12, 1, 4, .03, .006, area=((-.3, -.4, -.1), (.3, .3, .4)))]
    turn(o); mask(o, 0); shade(o, .1, .7); return [part("Boot", o, (0, 0, ANKLE))]


# ---------- the head: the pivot is the neck, the middle of the skull is .19 above it ----------
W, D, H = .37, .33, .30
EYES, EYE = [(-.10, -.25, .175), (.10, -.25, .175)], .108
AR = dict(area=((-.62, -.7, -.7), (.62, .6, .6)))
def full(P, drop=0.0, wide=1.0):
    """the face without anything on it. drop: how far the jaw hangs down"""
    a = join_soft(s_egg(P, (0, 0, .02), (W, D, H)), s_egg(P, (0, -.075 + drop * .1, -H * .45 - drop * .6), (W * .92 * wide, D * .95, H * .62 + drop * .5)), .10)
    for e in EYES: a = join_soft(a, s_ball(P, V(*e) + V(0, .05, -.01), EYE * .98), .05)
    return a
region = lambda P, g=0.0, drop=0.0: s_egg(P, (0, -.30, -.205 - drop * .5), (.285 + g, .27 + g, .155 + g + drop * .6))

def mouth(name, hole, drop=0.0, wide=1.0, teeth=(), tongue=None, lips=.022, seed=0, target=760, rim=.030):
    """the lower half of the face, a piece for each sound"""
    face = lambda P: full(P, drop, wide)
    def f(P):
        d = join_soft(face(P) - .008, both(face(P) - lips - .008, hole(P) - rim, .02), .012)
        return cut_soft(both(d, region(P, 0, drop), .035), hole(P), .012)
    a, b, c = (np.array(hexcol(x)) for x in (WHITE, LIP, DARK))
    def col(P):
        k = np.clip((.011 - hole(P)) / .007, 0, 1)[:, None]; l = np.clip((rim - .002 - hole(P)) / .010, 0, 1)[:, None] * .75
        return (a * (1 - l) + b * l) * (1 - k) + c * k
    lo, hi = V(-.36, -.62, -.46 - drop * 1.3), V(.36, .02, .02)
    o = [clay("mouth", f, WHITE, .0115, target, .004, 7, seed, 6, .05, .006, col=col, lo=lo, hi=hi)]; mask(o, lambda P: np.clip((hole(P) - .003) / .007, 0, 1))
    ex = []
    for i, (x, z, w, h, up) in enumerate(teeth):
        y = -.02
        for t in np.linspace(-.62, 0, 200):  # just behind the lips
            if face(V(x, t, z)[None])[0] < -.008: y = t; break
        rng = np.random.RandomState(seed * 9 + i); T = rotm(rng.uniform(-6, 6), rng.uniform(-9, 9), math.degrees(math.atan(x / D)) * .8); p = V(x, y + .022, z)
        ex.append(clay("tooth", lambda P: s_slab(P, p, (w, .026, h), T, .016), TOOTH, .011, 44, .003, 14, seed + i, lo=p - .1, hi=p + .1))
    if tongue: ex.append(clay("tongue", lambda P: s_path(P, tongue), TONGUE, .013, 90, .004, 9, seed, area=((-.4, -.8, -.8), (.4, .2, .1))))
    mask(ex, 0); o += ex
    shade(o, .10, .8); place(o, (0, 0, .19), size=U); turn(o); return part(name, o)

def bent(c, r, k):
    """an egg whose ends bend up (k > 0) or down"""
    def f(P): q = P - V(*c); q = q.copy(); q[:, 2] -= k * q[:, 0] ** 2; return s_egg(q, (0, 0, 0), r)
    return f

def mouths():
    line = lambda pts: (lambda P: np.minimum.reduce([np.linalg.norm((P - (V(*a) + np.clip(((P - V(*a)) @ (V(*b) - V(*a))) / ((V(*b) - V(*a)) @ (V(*b) - V(*a))), 0, 1)[:, None] * (V(*b) - V(*a)))) * V(1, .16, 1), axis=1) for a, b in zip(pts[:-1], pts[1:])]) - .017)
    sm = [(x, -.38 + x * x * 1.1, -.240 + 2.2 * x * x + (.010 if abs(x) > .17 else 0)) for x in np.linspace(-.19, .19, 9)]
    sad = [(x, -.38 + x * x * 1.1, -.205 - 2.6 * x * x + .014 * math.sin(x * 62)) for x in np.linspace(-.15, .15, 13)]
    return [mouth("Smile", line(sm), lips=.014, rim=.022, seed=1, target=620),
            mouth("Grin", bent((.0, -.36, -.250), (.205, .14, .088), 1.5), teeth=[(x, -.194 + 1.5 * x * x - .4 * abs(x), .043, .036 - .05 * abs(x), 1) for x in (-.135, -.046, .046, .135)], tongue=[(-.09, -.30, -.305, .035), (0, -.33, -.310, .042), (.09, -.30, -.305, .035)], seed=2, target=760),
            mouth("Shout", bent((.0, -.36, -.275), (.165, .16, .115), .5), .10, teeth=[(x, -.190, .040, .034, 1) for x in (-.085, .0, .085)], tongue=[(0, -.24, -.355, .05), (.0, -.33, -.370, .060), (.01, -.405, -.372, .046)], seed=3, target=760),
            mouth("Oh", bent((0, -.40, -.235), (.062, .15, .070), 0), .03, .86, lips=.050, rim=.036, seed=4, target=620),
            mouth("Sad", line(sad), lips=.022, rim=.036, seed=5, target=660)]

def head():
    def skull(P): return join_soft(cut_soft(full(P), region(P, -.035), .012), s_limb(P, (0, .02, -.18), (0, .0, -.42), .165), .03)  # hollow where the mouth sits
    o = [clay("skull", skull, WHITE, .0135, 980, .007, 5, 3, 16, .055, .009, **AR)]
    for s in (-1, 1):
        o.append(clay("ear", lambda P: cut_soft(s_egg(P, (s * (W + .046), .02, .0), (.092, .055, .122)), s_egg(P, (s * (W + .068), -.055, .0), (.050, .040, .072)), .02), WHITE, .012, 150, .004, 9, 3 + s, 2, .03, .005, **AR))
    mask(o, 1); nose = [clay("nose", lambda P: s_egg(P, (0, 0, 0), (.140, .130, .122)), "#ee8670", .013, 260, .006, 8, 6, 5, .05, .010, area=((-.3, -.3, -.3), (.3, .3, .3)))]; mask(nose, .5); place(nose, (0, -.40, .045))
    hair = [clay("hair", lambda P: both(both(s_egg(P, (0, .02, .0), (W + .028, D + .035, .325)), .02 - P[:, 1] - .12 * np.clip(P[:, 2] - .05, 0, 1) - .03 * np.sin(P[:, 2] * 40), .03), -.17 + .03 * np.sin(P[:, 0] * 45) - P[:, 2], .03), WHITE, .017, 340, .012, 9, 3, 12, .04, .012, **AR)]; mask(hair, 1)
    curl = [clay("curl", lambda P: np.minimum.reduce([s_path(P, [(x, -.27, .33, .03), (x + .05, -.33, .30, .034), (x + .11, -.335, .255, .022)]) for x in (-.16, -.06, .05)]), WHITE, .013, 240, .004, 10, 4, 4, .03, .006, **AR)]; mask(curl, 1)
    bun = [clay("bun", lambda P: s_egg(P, (0, .45, .02), (.15, .13, .14)) + .010 * np.sin(np.arctan2(P[:, 2] - .02, P[:, 0]) * 3 + 30 * np.hypot(P[:, 0], P[:, 2] - .02)), WHITE, .014, 330, .005, 9, 4, 5, .04, .008, area=((-.3, .2, -.3), (.3, .8, .3)))]; mask(bun, 1)
    ball_ = [clay("eye", lambda P: s_ball(P, (0, 0, 0), EYE), "#f7f1e2", .018, 190, .0015, 9, 1, rough=.25, mott=.35, area=((-.15,) * 3, (.15,) * 3)),
             clay("iris", lambda P: s_puck(P, (0, -EYE * .90, 0), EYE * .52, EYE * .11, (0, 1, 0), EYE * .06), "#4a8fa0", .008, 110, .002, 15, 1, rough=.25, area=((-.15,) * 3, (.15,) * 3)),
             clay("pupil", lambda P: s_puck(P, (0, -EYE * .95, 0), EYE * .30, EYE * .10, (0, 1, 0), EYE * .06), "#1b1416", .006, 56, .001, 9, 1, rough=.25, area=((-.15,) * 3, (.15,) * 3)),
             clay("glint", lambda P: s_ball(P, (-EYE * .15, -EYE * 1.03, EYE * .17), EYE * .09), "#ffffff", .006, 16, 0, 9, 1, rough=.25, mott=0, area=((-.15,) * 3, (.15,) * 3))]; mask(ball_, 0)
    lid = [clay("lid", lambda P: cut_soft(both(s_ball(P, (0, 0, 0), EYE * 1.17), -P[:, 2] - .008, .014), s_ball(P, (0, 0, -.02), EYE * .97), .004), "#efd6ca", .0115, 170, .002, 10, 1, 3, .04, .004, area=((-.17,) * 3, (.17,) * 3))]; mask(lid, 1)
    brow = [clay("brow", lambda P: s_path(P, [(-.108, .035, -.030, .022), (0, -.015, .018, .040), (.105, .010, -.012, .026)]), WHITE, .012, 130, .007, 13, 3, 4, .03, .007, area=((-.2,) * 3, (.2,) * 3))]; mask(brow, 1)
    st = [clay("stache", lambda P: s_path(P, [(.015, 0, .005, .046), (.13, -.020, -.005, .058), (.25, .025, -.020, .052), (.35, .105, .025, .040), (.40, .125, .115, .020)]), WHITE, .013, 340, .010, 12, 4, 10, .035, .010, area=((-.2, -.3, -.3), (.6, .4, .4)))]; mask(st, 1)
    wal = [clay("walrus", lambda P: join_soft(s_path(P, [(.02, 0, .01, .050), (.12, -.010, -.02, .072), (.205, .045, -.10, .058), (.235, .075, -.19, .026)]) + .006 * np.sin(P[:, 0] * 95 + P[:, 2] * 40), s_ball(P, (.05, -.005, -.02), .06), .03), WHITE, .013, 340, .008, 12, 5, 10, .035, .008, area=((-.2, -.3, -.4), (.6, .4, .4)))]; mask(wal, 1)
    hm = helmet(WHITE, YEL, .37, seed=1, target=1150, tall=.96); he, tr = [hm[0], hm[5]], hm[1:5]
    for k, r in zip(tr, (.30, .28, .28, .28)): mod(k, "DECIMATE", ratio=r); apply(k)
    mod(hm[5], "DECIMATE", ratio=.4); apply(hm[5]); mask(he, 1); mask(tr, 0)
    for k in tr[:3]: tint(k, "#f1e2c0", 2)
    shade(he + tr, .14, .7); hc = place(he + tr, (0, .085, .335), (-8, 0, 0))
    shade(o + nose, .26, .75, hc); shade(hair + curl, .12, .6); shade(bun, .1, .5); shade(lid, .05, .4); shade(brow, .05, .4); shade(st, .08, .5); shade(wal, .08, .5)
    out = []
    for name, l, piv in (("Skull", o, None), ("Nose", nose, (0, -.33, .045)), ("Hair", hair, None), ("Curls", curl, None), ("Bun", bun, None), ("Helmet", he, (0, .085, .335)), ("Trim", tr, (0, .085, .335))):
        l = [k for k in l if k]; M = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Translation((0, 0, .19)) @ Matrix.Scale(U, 4)
        for k in l: k.matrix_basis = M @ k.matrix_basis
        out.append(part(name, l, tuple(M @ Vector(piv)) if piv else (0, 0, 0)))
    for name, l in (("Eye", ball_), ("Lid", lid), ("Brow", brow), ("Stache", st), ("Walrus", wal)):
        out.append(part(name, turn(place(l, size=U))))  # figure.gd puts them where they belong, on both sides
    return out


# ---------- hands: right ones. The wrist is at 0, the arm comes from -X, thumb to +Y (Godot -Z), palm down ----------
def hold(c, R, seed, target):
    """a hand around a stick along Y, the thumb lies over the fingers"""
    S = .92; c = V(*c); fr, gap = .040 * S, .073 * S; pc = c - V(R + .045 * S, 0, 0)
    at = lambda th, off, r: c + V(-math.cos(math.radians(th)) * r, off, math.sin(math.radians(th)) * r)
    fingers = [[(*at(th, gap * i * (1 - .10 * k / 4), R + fr * (1.05 if k else .9)), fr * (1.08 - .05 * k)) for k, th in enumerate(np.linspace(35, 215 + 10 * i, 6))] for i in (-1, 0, 1)]
    th = [(*at(x, gap * y, R + fr * z), fr * w) for x, y, z, w in ((-15, .7, .5, 1.25), (-50, 1.25, .95, 1.25), (-85, 1.40, 1.1, 1.15), (-118, 1.30, 1.15, 1.25))]
    def f(P):
        d = join_soft(s_slab(P, pc, (.05 * S, .115 * S, .085 * S), None, .045 * S), s_limb(P, pc, (0, 0, 0), .062 * S, .058 * S), .05 * S)
        for q in fingers: d = join_soft(d, s_path(P, q, n=4), .007 * S)
        return join_soft(d, s_path(P, th, n=4), .014 * S)
    return clay("hand", f, YEL, .011, target, .003, 12, seed, 8, .04, .004, area=((-.12, -.22, -.22), (.42, .3, .22)))

def hands():
    n = V(-1, 0, 0); S = .92; GL = dict(area=((-.12, -.22, -.22), (.42, .3, .22))); out = []
    def cuff(): return clay("cuff", lambda P: join_soft(s_torus(P, (.004, 0, 0), .062, .034, n), s_torus(P, (-.038, 0, 0), .071, .035, n), .008), YEL, .013, 200, .004, 12, 2, 3, .04, .006, area=((-.15, -.15, -.15), (.15, .15, .15)))
    def flat(curl, spread, thumb, seed):
        ends = []
        for i in (-1, 0, 1):
            q = [(.105, i * .050, 0, .036)]; a = 0; x, z = .105, 0
            for k in range(3): a += curl * (1 + .12 * i); l = .046 - .006 * abs(i); x += l * math.cos(a); z -= l * math.sin(a); q.append((x, i * (.050 + spread * (k + 1) * .33), z, .037 - .002 * k))
            ends.append(q)
        def f(P):
            d = join_soft(s_slab(P, (.072, 0, 0), (.052, .078, .040), None, .036), s_limb(P, (0, 0, 0), (.06, 0, 0), .054, .056), .04)
            for q in ends: d = join_soft(d, s_path(P, q, n=4), .008)
            return join_soft(d, s_path(P, thumb, n=4), .014)
        return clay("hand", f, YEL, .011, 700, .003, 12, seed, 8, .04, .004, **GL)
    fist = grip((.112, 0, 0), (0, 1, 0), .022, (0, 0, 0), YEL, -S, thumb=1, up=(-.10, 1, 0), step=.011, target=800, seed=2)
    pt = lambda P: s_path(P, [(.075, .058, .030, .038), (.15, .060, .036, .037), (.215, .062, .034, .036), (.272, .064, .030, .034)], n=4)
    for name, l in (("Grip", [hold((.152, 0, 0), .054, 4, 800)]),
                    ("Thumb", fist),
                    ("Point", [hold((.112, 0, 0), .022, 5, 650), clay("finger", pt, YEL, .011, 150, .003, 12, 5, 3, .03, .004, **GL)]),
                    ("Open", [flat(-.10, .055, [(.045, .045, 0, .036), (.075, .105, .0, .037), (.100, .150, .006, .036)], 6)]),
                    ("Rest", [flat(.62, .004, [(.045, .045, -.005, .036), (.085, .080, -.035, .037), (.125, .078, -.055, .035)], 7)])):
        l = l + [cuff()]; mask(l, 0); shade(l, .07, .75); out.append(part(name, l))
    c = V(.150, 0, 0)  # the mug: its axis is that of the grip
    mug = lambda P: cut_soft(join_soft(join_soft(s_puck(P, c + V(0, .045, 0), .066, .115, (0, 1, 0), .015), s_torus(P, c + V(0, .155, 0), .068, .016, (0, 1, 0)), .01), s_path(P, [(.20, .10, 0, .013), (.262, .085, 0, .013), (.262, .02, 0, .013), (.20, -.01, 0, .013)]), .01), s_puck(P, c + V(0, .15, 0), .053, .09, (0, 1, 0), .01), .008)
    m = [clay("mug", mug, "#58b8a8", .009, 520, .003, 8, 5, 6, .04, .004, lo=c - .22, hi=c + .25), clay("coffee", lambda P: s_puck(P, c + V(0, .130, 0), .056, .010, (0, 1, 0), .005), "#4a2a1a", .010, 60, .002, 9, 5, lo=c - .22, hi=c + .25)]
    mask(m, 0); shade(m, .1, .7); out.append(part("Mug", m)); return out


def build(which):
    new(); b = body(); o = b + boot() + head() + mouths() + hands()
    for k in o:  # one surface for each piece: figure.gd gives it its material
        if k.type == "MESH":
            m = k.data.materials[0]; k.data.polygons.foreach_set("material_index", [0] * len(k.data.polygons)); k.data.materials.clear(); k.data.materials.append(m)
    for k in o:
        if k.type == "MESH": print("  %-8s %5d" % (k.name, sum(len(p.vertices) - 2 for p in k.data.polygons)), [len(k.data.materials)])
    write("person", o)
