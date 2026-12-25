"""The two volunteers, their poses, the first person hands and nozzles. Blender coords: a person looks towards -Y, own right is -X."""
from vox import *

S = 0.043  # voxel of people
LEG = {"k": "BLACK", "w": "WHITE", "e": "SKY", "s": "SKIN", "l": "SKINL", "d": "SKIND", "S": "SKIN3", "p": "PINK", "r": "WINE", "R": "RED", "o": "FLAME", "O": "ORANGE",
       "u": "RUST", "b": "BARK", "B": "DBROWN", "n": "BROWN", "y": "YELLOW", "a": "AMBER", "g": "GREY", "v": "SILVER", "N": "DARK", "t": "TAN", "h": "SAND", "x": "SOOT", "c": "CYAN", "q": "SLATE"}


def rz(a): return Matrix.Rotation(math.radians(a), 3, "Z")
def rx(a): return Matrix.Rotation(math.radians(a), 3, "X")
def ry(a): return Matrix.Rotation(math.radians(a), 3, "Y")


# ------------------------------------------------------------------ heads
def helmet(h, col, lite, dark, z, wx, wy0, wy1, badge=True, goggles=False):
    """brim at height z, dome above"""
    h.rbox(-wx - 1, wx + 1, wy0 - 2, wy1 + 1, z, z + 1, dark, 6)
    h.rbox(-wx, wx, wy0 - 1, wy1, z + 1, z + 3, col, 5)
    h.rbox(-wx + 1, wx - 1, wy0, wy1 - 1, z + 3, z + 5, col, 3.5)
    h.rbox(-wx + 3, wx - 3, wy0 + 2, wy1 - 3, z + 5, z + 6, col, 3)
    h.box(-1, 1, wy0 + 1, wy1 - 2, z + 6, z + 7, lite)  # crest
    h.box(-wx + 1, wx - 1, wy1 - 1, wy1 + 2, z - 4, z + 1, dark)  # neck guard
    h.box(-1, 1, wy1 - 2, wy1 - 1, z + 5, z + 6, lite); h.box(-1, 1, wy0, wy0 + 1, z + 5, z + 6, lite)
    h.box(-wx, wx, wy0 - 1, wy1, z + 1, z + 2, dark)
    # highlights
    for x, y, zz in ((-wx + 2, wy0, z + 3), (-wx + 2, wy0, z + 4), (-wx + 3, wy0 + 1, z + 4), (-wx + 3, wy0 + 2, z + 5)):
        for yy in range(y - 2, y + 4):
            if h.get(x, yy, zz): h.put(x, yy, zz, "WHITE" if zz == z + 4 else lite); break
    if badge:
        h.art([".yy.", "yaay", "yRRy", ".yy."], LEG, -2, z + 4, wy0 - 2)


def head_chief():
    h = V(S, (-11, -11, -2), (11, 10, 20))
    h.box(-3, 3, -3, 3, -2, 1, "SKIND")  # neck
    h.rbox(-7, 7, -6, 6, 0, 13, "SKIN", 5.5)
    h.box(-8, -7, -1, 2, 4, 7, "SKIN"); h.box(7, 8, -1, 2, 4, 7, "SKIN"); h.put(-8, 0, 5, "SKIND"); h.put(7, 0, 5, "SKIND")  # ears
    h.recolor("SKIN", "GREY", lambda X, Y, Z: (Y > 3.5) | ((np.abs(X) > 5.8) & (Y > -2) & (Z > 2)) & ~((np.abs(Y - .5) < 2) & (np.abs(Z - 5.5) < 2)))  # hair
    h.skin([
        "..vvvv..vvvv..",
        ".vvvvv..vvvvv.",
        "..wwww..wwww..",
        "..wkkw..wkkw..",
        "..kkww..kkww..",
        ".ppdd....ddpp.",
        "..............",
        "..............",
        "...krrrrrrk...",
        "....kwwwwk....",
        "..............",
    ], LEG, -7, 11)
    h.skin(["..d.d.d.d.d...", "...d.d.d.d...."], LEG, -7, 1)
    # big nose
    h.box(-2, 2, -8, -6, 5, 8, "SKIN"); h.box(-2, 2, -9, -8, 5, 7, "PINK"); h.put(-2, -9, 6, "SKINL")
    # the moustache, pride of the chief
    for x0, x1, z0, z1, y in ((-5, 5, 3, 5, -8), (-7, -4, 2, 4, -8), (4, 7, 2, 4, -8), (-8, -6, 1, 3, -7), (6, 8, 1, 3, -7), (-9, -8, 2, 5, -7), (8, 9, 2, 5, -7), (-3, 3, 4, 5, -9)):
        h.box(x0, x1, y, y + 2, z0, z1, "SILVER")
    h.dither("SILVER", "GREY", .14, 3); h.dither("SILVER", "WHITE", .45, 4, lambda X, Y, Z: Z > 3.6); h.put(-1, -9, 4, "GREY"); h.put(0, -9, 4, "GREY")
    h.box(-4, 4, -7, -6, 0, 3, "WINE"); h.box(-3, 3, -8, -7, 1, 3, "BARK"); h.box(-3, 3, -8, -7, 2, 3, "WHITE"); h.put(0, -8, 2, "BARK")  # a broad grin
    helmet(h, "RED", "REDL", "REDD", 11, 8, -6, 7)
    return h


def head_rookie(soot=True):
    h = V(S, (-11, -11, -2), (11, 10, 20))
    h.box(-2, 2, -2, 2, -2, 1, "SKIND")
    h.rbox(-6, 6, -6, 5, 0, 12, "SKINL", 5)
    h.box(-7, -6, -1, 2, 3, 7, "SKINL"); h.box(6, 7, -1, 2, 3, 7, "SKINL"); h.put(-7, 0, 5, "SKIND"); h.put(6, 0, 5, "SKIND")
    # hair: bob with a fringe
    h.recolor("SKINL", "DBROWN", lambda X, Y, Z: (Y > 2.5) | ((np.abs(X) > 4.8) & (Y > -3) & (Z > 1) & ~((np.abs(Y - .5) < 2) & (np.abs(Z - 5) < 2.5))))
    h.box(-7, 7, 2, 6, 0, 4, "DBROWN"); h.box(-8, -6, 2, 5, 0, 3, "DBROWN"); h.box(6, 8, 2, 5, 0, 3, "DBROWN")
    h.skin([
        "BBBBBBBBBBBB",
        "B.BBB..BBB.B",
        ".BBB....BBB.",
        ".wwww..wwww.",
        ".wwkk..kkww.",
        ".wwkk..kkww.",
        ".wwww..wwww.",
        "pp........pp",
        "....kkkk....",
        "....krrk....",
        "....kppk....",
        "............",
    ], LEG, -6, 11)
    h.put(-3, -6, 7, "WHITE"); h.put(2, -6, 7, "WHITE")
    # round glasses that stick out
    frame = [".NNNN..NNNN.", "N....NN....N", "N....NN....N", "N....NN....N", "N....NN....N", ".NNNN..NNNN."]
    h.art(frame, {"N": "BRASSD"}, -6, 9, -7)
    h.put(-6, -7, 8, "WHITE"); h.put(1, -7, 8, "WHITE")
    h.box(-1, 1, -7, -6, 4, 5, "PINK")
    if soot:
        h.skin(["x...........", "............", "............", "............", "............", "............", "............", "............", "..........x.", ".........xx.", "............"], LEG, -6, 11)
    helmet(h, "YELLOW", "SAND", "AMBER", 10, 8, -6, 6)
    return h


# ------------------------------------------------------------------ bodies
def torso(wx, y0, y1, h, belly=0, tie=None):
    """pivot: hips (0,0,0); belly: extra voxels in front"""
    t = V(S, (-14, -14, -2), (14, 10, 22))
    t.rbox(-wx + 1, wx - 1, y0, y1, -1, 5, "TROUS", 6)
    t.rbox(-wx, wx, y0 - (1 if belly else 0), y1, 2, h, "COAT", 5)
    t.rbox(-wx + 1, wx - 1, y0, y1, h - 3, h + 1, "COAT", 3)
    if belly:
        t.ball((0, y0 + 1, 6), (wx - 1, belly + 2, 5), "COAT")
    t.dither("COAT", "COATD", .07, 5)
    t.recolor("COAT", "COATD", lambda X, Y, Z: Z < 4)
    t.recolor("COAT", "COATL", lambda X, Y, Z: (Z > h - 2) & (Y < 1))
    # reflective stripes and belt all around
    for z0, c in ((5, "YELLOW"), (6, "SILVER"), (h - 4, "YELLOW")):
        for f in ("COAT", "COATD", "COATL"): t.recolor(f, c, lambda X, Y, Z: np.abs(Z - z0 - .5) < .5)
    for f in ("COAT", "COATD", "YELLOW"):
        t.recolor(f, "BARK", lambda X, Y, Z: (Z > 1) & (Z < 3.2))
    front = ["....aaaa....", "....akka....", "....aaaa....."]
    t.skin(["yaay", "a..a", "yaay"], LEG, -2, 3, out=1)
    # zipper, buttons, pockets, name badge
    for z in range(3, h - 1):
        t.skin(["N"], LEG, 0, z)
    for z in (4, 8, h - 3):
        t.skin(["a"], LEG, -1, z, out=1)
    t.skin(["NNNN", "a..N"], LEG, -wx + 2, 9 if h > 12 else 8)
    t.skin(["RRRR", "RwwR"], LEG, 2, h - 2)
    # collar
    t.box(-4, -1, y0 - 1, y0 + 2, h - 1, h + 2, "COATL"); t.box(1, 4, y0 - 1, y0 + 2, h - 1, h + 2, "COATL")
    t.box(-4, 4, y1 - 2, y1, h, h + 2, "COATL")
    # big letters on the back
    top = h - 2
    for j, row in enumerate(["...........", ".#..#..###.", "##.##....#.", ".#..#..###.", ".#..#..#...", ".#..#..###.", "..........."]):
        for i, ch in enumerate(row):
            ys = [y for y in range(9, -12, -1) if t.get(5 - i, y, top - j)]
            if ys: t.put(5 - i, ys[0], top - j, "YELLOW" if ch == "#" else "BARK")
    if tie:  # neckerchief
        t.art(["RRRRRR", ".RwRR.", "..RR..", "..R..."], LEG, -3, h, y0 - 2)
    return t


def segment(L, w, d, col, cuff=None, extra=2, stripe=None):
    """a limb piece hanging from its pivot along -Z, length L voxels"""
    a = V(S, (-8, -8, -L - 6), (8, 8, 5))
    x0, y0 = -(w // 2), -(d // 2)
    a.rbox(x0, x0 + w, y0, y0 + d, -L - extra // 2, extra // 2 + 1, col, 6)
    if stripe:
        a.recolor(col, stripe, lambda X, Y, Z: np.abs(Z + L * .55) < .5)
    if cuff:
        a.box(x0 - 0, x0 + w, y0, y0 + d, -L, -L + 3, cuff)
        a.box(x0, x0 + w, y0, y0 + d, -L + 1, -L + 2, "YELLOW")
    return a


def boot(w=6):
    """pivot at the ankle, sole 5 below"""
    b = V(S, (-6, -10, -7), (6, 6, 4))
    h = w // 2
    b.rbox(-h, h, -6, 3, -5, -1, "BARK", 4)
    b.rbox(-h, h, -3, 3, -2, 2, "BARK", 6)
    b.box(-h, h, -6, 3, -5, -4, "BLACK")
    b.box(-h + 1, h - 1, -6, -4, -2, -1, "DBROWN"); b.put(-h + 1, -5, -2, "BROWN")
    b.box(-h, h, -3, 3, 1, 2, "YELLOW")
    return b


def glove(kind, side=1, col="GLOVE"):
    """pivot at the wrist, hand hangs along -Z. side: +1 = the thumb is towards +x"""
    g = V(S, (-7, -11, -10), (7, 7, 3))
    g.rbox(-3, 3, -3, 3, -1, 2, "GLOVED", 6)
    if kind == "thumb":  # fist, thumb up = towards local -y after aiming forward
        g.rbox(-3, 3, -3, 3, -5, 0, col, 5)
        for z in (-4, -2): g.box(-3, 3, -3, -2, z, z + 1, "GLOVED")
        g.rbox(-1, 2, -10, -2, -3, 0, "GLOVE", 5); g.box(-1, 2, -5, -4, -3, 0, "GLOVED")
    elif kind == "open":
        g.rbox(-3, 3, -2, 2, -5, 0, col, 6)
        for x in (-3, -1, 1): g.box(x, x + 2, -1, 1, -8 if x != -3 else -7, -4, col); g.box(x, x + 2, -1, 1, -8 if x != -3 else -7, -7 if x != -3 else -6, "GLOVEL")
        g.box(side * 3 - 1, side * 3 + 1, -1, 1, -4, -1, "GLOVEL")
    else:  # fist
        g.rbox(-3, 3, -3, 3, -5, 0, col, 4.5)
        for z in (-4, -2): g.box(-3, 3, -3, -2, z, z + 1, "GLOVED")
        g.box(side * 3 - 1, side * 3 + 1, -3, 0, -3, -1, "GLOVEL")
    return g


def place(vox, loc, rot=None, name="p"):
    return vox.obj(name, (0, 0, 0), loc, rot)


def person(spec, hips, lean, head_rot, hands, feet, poles=None, offset=Matrix.Identity(4)):
    """hips: metres. lean: 3x3 of the upper body. hands: two (wrist position, hand direction or None, kind, roll). feet: two (x, y, yaw) on the ground.
    index 0 = the hand/foot at -x, 1 = at +x. returns the objects, moved by offset"""
    s = S; objs = []
    hips = Vector(hips)
    wx, th = spec["wx"], spec["th"]
    T = torso(wx, spec["y0"], spec["y1"], th, spec.get("belly", 0), spec.get("tie"))
    objs += place(T, hips, lean)
    neck = hips + lean @ Vector((0, -0.2 * s, (th + 2) * s))
    objs += place(spec["head"](), neck, head_rot)
    A, F = spec["arm"]
    for i, side in enumerate((-1, 1)):
        sh = hips + lean @ Vector((side * (wx + 1.3) * s, 0, (th - 2.2) * s))
        objs += place(ball_vox(3), sh, lean)
        wrist, hdir, kind, roll = hands[i]
        wrist = Vector(wrist)
        pole = poles[i] if poles else (side, .5, -.3)
        el = ik(sh, wrist, A * s, F * s, pole)
        objs += place(segment(A, 5, 5, "COAT", stripe="YELLOW"), sh, aim(el - sh))
        objs += place(segment(F, 5, 5, "COATL", cuff="COATD", extra=1), el, aim(wrist - el))
        d = Vector(hdir) if hdir else (wrist - el)
        R = aim(d) @ rz(roll)
        if kind == "thumb":  # thumb straight up
            z = -d.normalized(); y = -(Vector((0, 0, 1)) - z * z.z).normalized(); R = Matrix((y.cross(z), y, z)).transposed()
        objs += place(glove(kind, -side), wrist + d.normalized() * .02, R)
    for i, side in enumerate((-1, 1)):
        x, y, yaw = feet[i]
        hp = hips + Vector((side * (wx * .48) * s, 0, 0))
        ankle = Vector((x, y, 5 * s))
        knee = ik(hp, ankle, spec["leg"] * s, spec["leg"] * s, (side * .25, -1, 0))
        objs += place(segment(spec["leg"], spec["lw"], spec["lw"], "TROUS"), hp, aim(knee - hp))
        objs += place(segment(spec["leg"], spec["lw"], spec["lw"], "TROUS", extra=1, stripe="YELLOW"), knee, aim(ankle - knee))
        objs += place(boot(spec["boot"]), ankle, rz(yaw))
    bpy.context.view_layer.update()
    for o in objs: o.matrix_world = offset @ o.matrix_world
    return objs


def ball_vox(r):
    b = V(S, (-5, -5, -5), (5, 5, 5)); b.rbox(-r, r, -r, r, -r, r, "COAT", 3); return b


CHIEF = dict(head=head_chief, wx=8, y0=-4, y1=5, th=14, belly=2, arm=(8, 7), leg=7, lw=6, boot=6)
ROOKIE = dict(head=head_rookie, wx=6, y0=-3, y1=4, th=13, tie=True, arm=(8, 7), leg=8, lw=5, boot=6)


# ------------------------------------------------------------------ props in hands
def nozzle_vox(s):
    """tip at local y = 0, body towards -Y"""
    n = V(s, (-6, -20, -8), (6, 1, 7))
    def ring(y0, y1, r, c): n.rbox(-r, r, y0, y1, -r, r, c, 4)
    ring(-3, 0, 3, "BRASS"); ring(-1, 0, 3, "YELLOW"); n.box(-1, 1, -1, 0, -1, 1, "BLACK")
    ring(-6, -3, 2, "SILVER"); ring(-8, -6, 3, "DARK"); ring(-13, -8, 2, "BRASS")
    ring(-15, -13, 3, "RED"); ring(-18, -15, 2, "SILVER"); ring(-20, -18, 3, "BRASSD")
    n.box(-1, 1, -12, -10, 2, 4, "RED"); n.box(-1, 1, -14, -9, 4, 5, "RED")  # bail lever
    n.box(-1, 1, -12, -9, -6, -2, "DARK")  # pistol grip
    n.box(-3, -2, -12, -9, 0, 1, "YELLOW")
    n.dither("BRASS", "AMBER", .25, 2)
    return n


def cat_vox(s=0.028, mood="grumpy"):
    """sits, looks towards -Y, pivot under its bottom"""
    c = V(s, (-9, -9, -1), (13, 9, 22))
    c.rbox(-5, 5, -3, 5, 0, 9, "FUR", 3)
    c.rbox(-5, 5, -6, 2, 7, 15, "FUR", 4)
    for x in (-5, 3): c.box(x, x + 2, -4, -2, 15, 17, "FUR"); c.put(x + (0 if x < 0 else 1), -4, 17, "FUR")
    c.put(-4, -4, 15, "PINK"); c.put(3, -4, 15, "PINK")
    for z in (13, 10, 4, 2):
        c.recolor("FUR", "FURD", lambda X, Y, Z: (np.abs(Z - z - .5) < .5) & ((np.abs(X) > 3) | ((Z > 14) & (np.abs(X) < 3)) | (Y > 3)))
    c.skin(["BB......BB", ".BBB..BBB.", ".yky..yky.", ".yky..yky.", "...wppw...", "..wwkkww..", "...wwww..."], {"B": "DARK", "y": "YELLOW", "k": "BLACK", "w": "CREAM", "p": "PINK"}, -5, 14)
    for x in (-7, 5): c.box(x, x + 2, -7, -6, 9, 10, "WHITE")
    c.rbox(-3, 3, -4, -2, 0, 7, "CREAM", 4)
    c.box(-4, -1, -5, -3, 0, 2, "CREAM"); c.box(1, 4, -5, -3, 0, 2, "CREAM")
    for i, (x, z) in enumerate(((4, 0), (6, 0), (8, 1), (9, 3), (9, 5), (9, 7), (8, 9), (8, 11))):
        c.box(x, x + 2, 1, 3, z, z + 2, "FURD" if i % 2 else "FUR")
    return c


# ------------------------------------------------------------------ scenes
def make_crew():
    new()
    s = S
    # the chief: chest out, big thumbs up, axe over the other shoulder
    base = Matrix.Identity(4)
    hips = (0.0, 0.0, 0.62)
    lean = ry(-5) @ rx(-6)
    right = ((-0.68, -0.30, 1.14), (-0.55, -0.8, 0.0), "thumb", 180)
    left = ((0.54, -0.25, 1.10), (-0.35, -0.6, 1), "fist", 0)
    person(CHIEF, hips, lean, ry(-7) @ rz(8), [right, left], [(-0.33, -0.08, -18), (0.34, 0.06, 20)], [(-1, .2, -1), (1, .6, -1)], base)
    a = V(0.038, (-10, -4, -30), (10, 4, 12))
    a.box(-1, 1, -1, 1, -26, 6, "WOODL"); a.dither("WOODL", "WOOD", .3); a.box(-1, 1, -1, 1, -26, -20, "RED")
    a.box(-2, 2, -2, 2, 4, 10, "RED"); a.box(2, 7, -1, 1, 3, 11, "SILVER"); a.box(6, 7, -1, 1, 2, 12, "WHITE"); a.box(-5, -2, -1, 1, 5, 8, "GREY")
    hand = Vector((0.52, -0.3, 1.16)); axd = Vector((0.1, 0.5, 0.86)).normalized()
    for o in a.obj("axe", (0, 0, -18), hand, Vector((0, 0, 1)).rotation_difference(axd).to_matrix() @ rz(10)):
        bpy.context.view_layer.update(); o.matrix_world = base @ o.matrix_world
    finish("out/chief_crew.glb", ao=dict(strength=.3))

    new()
    # the rookie: knock-kneed, holding a rescued cat that is not happy, surprised
    base = Matrix.Identity(4)
    hips = (0.0, 0.03, 0.66)
    lean = ry(7) @ rx(-3)
    hz = 0.90
    person(ROOKIE, hips, lean, ry(13) @ rx(3) @ rz(-6),
           [((-0.25, -0.36, hz), (1, -.1, 0.05), "fist", 0), ((0.27, -0.34, hz + .05), (-1, -.15, .1), "fist", 0)],
           [(-0.14, -0.04, 16), (0.17, -0.02, -12)], [(-1, .1, -.6), (1, .1, -.5)], base)
    for o in cat_vox(0.027).obj("cat", (0, 0, 0), (0.0, -0.41, hz - 0.07), ry(-6)):
        bpy.context.view_layer.update(); o.matrix_world = base @ o.matrix_world
    finish("out/rookie_crew.glb", ao=dict(strength=.3))


def make_play(nozzle_a):
    """A: chief with the hose, seen from behind. B: rookie toasting a sausage."""
    new()
    s = S
    tip = Vector(nozzle_a["tip"]); d = Vector(nozzle_a["dir"]).normalized()  # local of the figure
    hips = (0.03, 0.14, 0.58)
    lean = rz(-8) @ rx(10)  # leaning back (towards +y)
    for o in nozzle_vox(0.028).obj("nozzle", (0, 0, 0), tip, fwd(d)): pass
    rear = tip - d * 0.46; front = tip - d * 0.25
    person(CHIEF, hips, lean, rz(-42) @ rx(2),
           [((rear + Vector((-0.16, 0.05, -0.07))), (1, -.3, .2), "fist", 0), ((front + Vector((0.17, 0.05, -0.02))), (-1, -.3, 0), "fist", 0)],
           [(-0.42, 0.30, -28), (0.36, -0.32, 8)], [(-1, .1, -.6), (1, .2, -.6)])
    finish("out/chief_play.glb", ao={})

    new()
    hips = (0.0, 0.05, 0.66)
    fork_hand = Vector((0.46, -0.36, 1.26))
    person(ROOKIE, hips, rx(-4), rz(68) @ ry(6),
           [((-0.42, 0.02, 0.86), (.6, -.1, -.8), "fist", 0), (fork_hand, (0, -1, 0.15), "fist", 0)],
           [(-0.17, -0.1, -8), (0.2, 0.06, 18)], [(-1, .7, .1), (1, .2, -.5)])
    f = V(0.034, (-12, -4, -7), (12, 68, 9))
    f.box(-1, 1, -3, 6, -1, 1, "WOOD"); f.box(-1, 1, 6, 52, -1, 0, "SILVER")
    for x in (-3, 2): f.box(x, x + 1, 50, 57, -1, 0, "SILVER")
    f.box(-3, 3, 50, 51, -1, 0, "SILVER")
    for k in range(-9, 10):
        bend = int(round(k * k / 22))
        r = 3 if abs(k) < 8 else 2
        f.rbox(k, k + 1, 53 - r + bend, 53 + r + bend, -r, r, "DBROWN" if k % 4 == 0 else ("RED" if abs(k) < 8 else "WINE"), 3)
    f.box(-10, -9, 56, 58, -1, 1, "SAND"); f.box(10, 11, 56, 58, -1, 1, "SAND")
    f.box(-6, -2, 52, 54, 2, 3, "PINK")
    for x, y, z, c in ((5, 54, 3, "FLAME!"), (5, 54, 4, "AMBER!"), (6, 55, 3, "AMBER!"), (4, 54, 3, "FLAME!"), (5, 54, 5, "YELLOW!"), (8, 56, 3, "FLAME!")):
        f.put(x, y, z, c)
    f.obj("fork", (0, 0, 0), fork_hand + Vector((0.0, -0.07, -0.0)), fwd((0.85, -1, 0.42)))
    finish("out/rookie_play.glb", ao={})


# ------------------------------------------------------------------ first person
def make_hands(tip, d):
    """camera space, given in Blender coords (x right, y forward, z up): tip of the nozzle and its direction.
    The nozzle is turned a little more to the side than the water, so that you can see it."""
    new()
    s = 0.0135
    tip = Vector(tip); R = fwd(Vector((-0.15, 0.35, 0.135)))
    for o in nozzle_vox(0.019).obj("nozzle", (0, 0, 0), tip, R): pass
    def at(x, y, z): return tip + R @ Vector((x, y, z))

    def knit(g):
        g.dither("GLOVE", "GLOVED", .05, 7)

    def right_hand():  # a fist around the pistol grip
        g = V(s, (-9, -10, -9), (9, 9, 9))
        g.rbox(1, 6, -4, 3, -5, 3, "GLOVE", 5)
        for z0 in (-5, -2, 1):
            g.rbox(-4, 5, 2, 5, z0, z0 + 2, "GLOVE", 6); g.rbox(-5, -2, -1, 4, z0, z0 + 2, "GLOVE", 6)
            g.box(1, 4, 4, 5, z0, z0 + 2, "GLOVEL")
        g.rbox(1, 4, -4, 3, 2, 5, "GLOVE", 4); g.box(1, 4, 1, 3, 3, 5, "GLOVEL")
        g.rbox(1, 7, -7, -3, -5, 2, "GLOVED", 5)
        knit(g); return g

    def left_hand():  # cupped under the back end
        g = V(s, (-10, -9, -11), (10, 9, 6))
        g.rbox(-6, 4, -4, 5, -8, -4, "GLOVE", 5)
        for y in (-4, -1, 2):
            g.rbox(-8, -4, y, y + 2, -7, 3, "GLOVE", 6); g.box(-8, -7, y, y + 2, -2, 0, "GLOVEL"); g.rbox(-7, -3, y, y + 2, 2, 5, "GLOVE", 6)
        g.rbox(3, 7, -1, 3, -7, 0, "GLOVE", 5); g.box(4, 6, 0, 2, -1, 1, "GLOVEL")
        g.rbox(-5, 4, -7, -3, -8, -3, "GLOVED", 5)
        knit(g); return g

    def arm(a, b, w):
        """sleeve from the wrist a to the elbow b"""
        L = int((Vector(b) - Vector(a)).length / s)
        v = V(s, (-9, -9, -L - 3), (9, 9, 4))
        v.rbox(-w, w, -w, w, -L, 1, "COAT", 5)
        v.rbox(-w - 1, w + 1, -w - 1, w + 1, -7, -1, "COATD", 6)
        v.recolor("COATD", "YELLOW", lambda X, Y, Z: np.abs(Z + 4) < 1.1)
        v.recolor("COAT", "YELLOW", lambda X, Y, Z: np.abs(Z + 16) < 1.6); v.recolor("COAT", "SILVER", lambda X, Y, Z: np.abs(Z + 18.5) < .9)
        v.dither("COAT", "COATL", .08, 3); v.dither("COAT", "COATD", .08, 4)
        v.obj("arm", (0, 0, 0), a, aim(Vector(b) - Vector(a)))

    c = at(0, -0.20, -0.085)
    right_hand().obj("hand", (0, 0, 0), c, R)
    arm(c + R @ Vector((0.05, -0.085, -0.02)), (0.62, 0.34, -0.55), 4)
    c = at(0, -0.355, 0)
    left_hand().obj("hand", (0, 0, 0), c, R @ ry(10))
    arm(c + R @ Vector((-0.01, -0.085, -0.085)), (0.12, 0.34, -0.62), 4)
    # hose out of the back of the nozzle, down and away
    h = V(0.018, (-40, -40, -50), (40, 40, 20))
    p0 = at(0, -0.38, 0); p1 = at(0, -0.52, 0); p2 = Vector((0.42, 0.40, -0.80))
    X, Y, Z = h.grid(); P_ = np.stack([X, Y, Z], -1) * 0.018 + np.array(p0)
    for t in np.linspace(0, 1, 50):
        q = np.array(p0 * (1 - t) ** 2 + p1 * 2 * t * (1 - t) + p2 * t * t)
        h.g[np.linalg.norm(P_ - q, axis=-1) < .036] = C("TAN")
    h.dither("TAN", "SAND", .2, 1); h.dither("TAN", "BROWN", .1, 2)
    h.obj("hose", (0, 0, 0), p0)
    finish("out/hands.glb", ao=dict(ground=False, strength=.5, dist=.12, nudge=.005))
