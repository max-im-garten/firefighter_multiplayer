"""Truck, shed, house and the rest of the town. Blender coords; Godot (x, y, z) = Blender (x, z, -y)."""
from vox import *
from people import cat_vox, rz, rx, ry

FONT = {  # 3x5 pixel letters
    "A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
    "G": "011100101101011", "I": "111010010010111", "K": "101101110101101", "L": "100100100100111", "M": "101111111101101", "N": "110101101101101",
    "O": "010101101101010", "P": "110101110100100", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010", "U": "101101101101111",
    "H": "101101111101101", "V": "101101101101010", "W": "101101111111101", "Y": "101101010010010", "1": "010110010010111", "2": "110001010100111",
    "!": "010010010000010", " ": "000000000000000"}


def text(s):
    rows = [".".join("".join("#" if FONT[c][r * 3 + i] == "1" else "." for i in range(3)) for c in s) for r in range(5)]
    return rows


# ------------------------------------------------------------------ truck
def wheel(s=0.08):
    w = V(s, (-4, -9, -9), (4, 9, 9))
    X, Y, Z = w.grid(); r = np.hypot(Y, Z)
    w.g[(r <= 8.3) & (np.abs(X) < 3)] = C("BLACK")
    w.g[(r <= 8.3) & (r > 7) & (np.abs(X) < 3) & (((np.arctan2(Z, Y) * 8).astype(int) % 2) == 0)] = C("DARK")
    w.g[(r <= 5) & (np.abs(X) < 3)] = 0
    w.g[(r <= 5) & (X > -3) & (X < 2)] = C("SILVER")
    w.g[(r <= 3.6) & (r > 2.4) & (X > 1) & (X < 2)] = C("SLATE")
    w.g[(r <= 1.8) & (X > 1) & (X < 3)] = C("RED")
    w.put(2, -4, 3, "WHITE"); w.put(1, -4, 3, "WHITE"); w.put(1, -3, 4, "WHITE")
    return w


def make_truck():
    new()
    s = 0.08
    # front is -y. length 84 voxels (y -42..42), width 30 (x -15..15), z from the ground
    t = V(s, (-19, -46, 0), (19, 46, 48))
    t.box(-13, 13, -40, 41, 8, 12, "DARK")  # chassis
    # cab
    t.rbox(-15, 15, -42, -17, 9, 34, "RED", 9)
    t.box(-14, 14, -40, -19, 33, 35, "REDL")
    # body
    t.box(-15, 15, -15, 42, 12, 31, "RED")
    t.box(-14, 14, -14, 41, 31, 32, "SLATE")
    for x in (-15, 14): t.box(x, x + 1, -15, 42, 30, 32, "SILVER")
    # white waist band with yellow line, lower shade
    t.recolor("RED", "WHITE", lambda X, Y, Z: (Z > 18) & (Z < 21))
    t.recolor("RED", "YELLOW", lambda X, Y, Z: (Z > 21) & (Z < 22))
    t.recolor("RED", "WINE", lambda X, Y, Z: Z < 14)
    t.recolor("RED", "REDL", lambda X, Y, Z: (Z > 28) & (Z < 30))
    # roller shutters on the body
    for y0, y1 in ((-12, 3), (6, 22), (25, 39)):
        for x in (-15, 14):
            t.box(x, x + 1, y0, y1, 22, 29, "SILVER")
            for z in (23, 25, 27): t.box(x, x + 1, y0, y1, z, z + 1, "GREY")
            t.box(x, x + 1, (y0 + y1) // 2 - 2, (y0 + y1) // 2 + 2, 22, 23, "DARK")
            if y0 == 6: continue
            t.box(x, x + 1, y0, y1, 13, 18, "WINE"); t.box(x, x + 1, y0 + 2, y0 + 5, 16, 17, "BRASS")
    # wheel arches
    X, Y, Z = t.grid()
    for yw in (-29, 26):
        d = np.hypot(Y - yw, Z - 8)
        t.g[(d < 10) & (np.abs(X) > 8)] = 0
        t.g[(d >= 10) & (d < 12) & (np.abs(X) > 13) & (Z >= 8)] = C("BLACK")
    # side windows of the cab, with a shine
    for x in (-15, 14):
        t.box(x, x + 1, -39, -30, 23, 31, "SKY"); t.box(x, x + 1, -28, -20, 23, 31, "SKY")
    for x in (14,):
        for y0 in (-39, -28):
            for k in range(6): t.put(x, y0 + 1 + k, 24 + k, "CYAN"); t.put(x, y0 + 2 + k, 24 + k, "CYAN")
    # dalmatian at the wheel (sticks its head out of the near window)
    t.rbox(14, 18, -28 + 0, -21, 23, 29, "WHITE", 4)
    t.rbox(16, 19, -28, -23, 23, 26, "CREAM", 5)
    for p in ((17, -27, 25), (17, -23, 25)): t.put(18, p[1], 27, "BLACK")
    t.box(18, 19, -27, -25, 25, 26, "BLACK"); t.box(18, 19, -26, -25, 23, 24, "PINK")
    t.box(15, 17, -22, -20, 26, 30, "BLACK"); t.box(15, 17, -29, -27, 27, 30, "BLACK")
    for p in ((17, -22, 24), (15, -26, 28), (17, -24, 28)): t.put(*p, "BLACK")
    # windscreen
    for x in range(-13, 13):
        for z in range(22, 31):
            for y in range(-43, -36):
                if t.get(x, y, z): t.put(x, y, z, "SKY" if abs(x + .5) > .6 else "DARK"); break
    for k in range(8):
        for x in (-11 + k, -10 + k, -7 + k):
            for y in range(-43, -36):
                if t.get(x, y, 22 + k): t.put(x, y, 22 + k, "CYAN"); break
    # visor, grille, headlights, bumper
    t.box(-14, 14, -44, -41, 31, 33, "WINE")
    t.box(-8, 8, -43, -41, 11, 17, "SILVER")
    for z in (12, 14): t.box(-7, 7, -43, -42, z, z + 1, "DARK")
    for x in (-13, 9):
        t.box(x, x + 4, -43, -42, 14, 18, "SILVER"); t.box(x + 1, x + 3, -44, -43, 15, 17, "YELLOW!")
        t.box(x + 1, x + 3, -43, -42, 12, 13, "AMBER!")
    t.box(-16, 16, -45, -40, 8, 11, "SILVER"); t.box(-16, 16, -45, -44, 9, 10, "WHITE")
    for x in range(-15, 15, 4): t.box(x, x + 2, -45, -44, 8, 9, "RED")
    t.box(-7, 6, -43, -42, 17, 23, "WHITE")
    t.skin(text("112"), {"#": "RED"}, -6, 22)
    # door seams, handles, emblem, number on the door
    for x in (14,):
        for y in (-40, -29, -18):
            for z in range(11, 31):
                if t.get(x, y, z): t.put(x, y, z, "REDD")
        t.box(15, 16, -33, -31, 19, 21, "SILVER")
    t.box(14, 15, -29, -16, 17, 23, "WHITE")
    t.side(text("112"), {"#": "RED"}, -28, 22, 14)
    t.side(["..#..", ".###.", "#####", ".###.", ".#.#."], {"#": "AMBER"}, -38, 22, 14)
    t.side(text("FIRE"), {"#": "RED"}, 7, 28, 14)
    t.side(text("BRIGADE"), {"#": "WHITE"}, -13, 17, 14)
    # steps and mirrors
    t.box(13, 18, -40, -19, 7, 9, "GREY"); t.box(-18, -13, -40, -19, 7, 9, "GREY")
    for x0, x1, px in ((-19, -17, -17), (17, 19, 15)):
        t.box(px, px + 2, -41, -40, 25, 26, "DARK"); t.box(x0, x1, -42, -40, 23, 30, "DARK"); t.box(x0, x1, -40, -39, 24, 29, "SILVER")
    # rear
    for x in (-13, 10): t.box(x, x + 3, 42, 43, 13, 16, "AMBER!")
    t.box(-15, 15, 41, 44, 8, 10, "SILVER")
    # blue lights
    for x in (-11, 6):
        t.box(x, x + 6, -35, -31, 35, 36, "SILVER"); t.box(x, x + 5, -35, -31, 36, 39, "CYAN!"); t.box(x + 1, x + 4, -34, -32, 39, 40, "SKY!")
        t.box(x + 2, x + 3, -35, -34, 36, 39, "WHITE!")
    t.box(-5, 5, -34, -32, 35, 37, "SILVER")
    t.dither("RED", "REDL", .012, 2); t.dither("RED", "WINE", .012, 3)
    t.obj("truck", (0, 0, 0))
    # ladder, resting on two stands
    l = V(s, (-11, -50, -2), (11, 50, 8))
    for x in (-10, 8):
        l.box(x, x + 2, -36, 46, 0, 2, "SILVER"); l.box(x, x + 2, -36, 46, 5, 6, "SILVER")
        for y in range(-30, 46, 10): l.box(x, x + 1, y, y + 1, 2, 5, "GREY")
    for y in range(-34, 46, 5): l.box(-8, 8, y, y + 2, 0, 1, "SILVER")
    l.box(-10, 10, 44, 46, -1, 3, "RED"); l.box(-10, 10, -38, -36, -1, 3, "YELLOW")
    l.obj("ladder", (0, 0, 0), (0, 0.16, 36.5 * s), rx(2.2))
    for y in (-8, 34):
        st = V(s, (-11, -2, 0), (11, 2, 8)); st.box(-10, -8, -1, 1, 0, 6, "DARK"); st.box(8, 10, -1, 1, 0, 6, "DARK"); st.box(-10, 10, -1, 1, 4, 5, "DARK")
        st.obj("stand", (0, 0, 0), (0, y * s, 31 * s))
    # hose reel and connection on the side
    r = V(0.05, (-4, -10, -10), (4, 10, 10))
    X, Y, Z = r.grid(); d = np.hypot(Y, Z)
    r.g[(d < 9) & (X > -3) & (X < 2)] = C("SILVER"); r.g[(d < 8) & (X > -1) & (X < 2)] = 0
    for k, col in enumerate(("TAN", "SAND", "TAN", "SAND")):
        r.g[(d < 7.5 - k * 1.5) & (d >= 6 - k * 1.5) & (X > -1) & (X < 1)] = C(col)
    r.g[(d < 1.8) & (X > -1) & (X < 3)] = C("BRASS"); r.box(1, 2, -8, 8, -1, 1, "DARK"); r.box(1, 2, -1, 1, -8, 8, "DARK")
    r.obj("reel", (0, 0, 0), (15.6 * s, 14 * s, 17.5 * s))
    for x in (-13.5, 13.5):
        for y in (-29, 26):
            wheel(s).obj("wheel", (0, 0, 0), (x * s, y * s, 8.3 * s), rz(0 if x > 0 else 180))
    finish("out/truck.glb")


# ------------------------------------------------------------------ shed
def planks(v, axis, frm=("WOODL", "WOOD", "WOODL", "TAN"), sl=None):
    """vertical boards 4 wide with seams and grain"""
    X, Y, Z = v.grid(); A = (X if axis == 0 else Y).astype(int)
    m = sl(X, Y, Z) if sl else v.g > 0
    for i, c in enumerate(frm):
        v.g[m & (((A + 200) // 4) % len(frm) == i) & (v.g > 0)] = C(c)
    v.g[m & ((A + 200) % 4 == 0) & (v.g > 0)] = C("WOODD")
    r = np.random.RandomState(3).rand(*v.g.shape)
    v.g[m & (r < .01) & (v.g > 0)] = C("BROWN")


def char(v, strength):
    """blacken where strength(X,Y,Z) is high; glowing embers in the black"""
    X, Y, Z = v.grid(); s = strength(X, Y, Z); rng = np.random.RandomState(5)
    n = noise3(np.stack([X, Y, Z], -1).reshape(-1, 3), 0.16, 2).reshape(X.shape); s = s + (n - .5) * .9
    r = rng.rand(*v.g.shape); solid = v.g > 0
    v.g[solid & (s > .25)] = C("DBROWN")
    v.g[solid & (s > .42)] = C("SOOT")
    v.g[solid & (s > .6)] = C("CHAR")
    v.g[solid & (s > .6) & (r < .04)] = C("SOOT")
    v.g[solid & (s > .7) & (r < .022)] = C("FLAME!")
    v.g[solid & (s > .7) & (r > .992)] = C("AMBER!")


def make_shed():
    new()
    s = 0.08
    # x -3..3 (-37.5..37.5), y: Godot z -11.5..-6.5 -> Blender y 6.5..11.5 ; model centred at y=0 (placed at Godot z=-9), depth -31..31. front is -y
    W, D, H = 38, 31, 35
    w = V(s, (-W, -D, 0), (W, D, 58))
    w.box(-W, W, D - 2, D, 0, H, "WOOD")  # back
    w.box(-W, -W + 2, -D, D, 0, H, "WOOD"); w.box(W - 2, W, -D, D, 0, H, "WOOD")
    for x in range(-W, W):  # back gable
        top = int(55 - abs(x + .5) * (20 / W))
        w.box(x, x + 1, D - 2, D, H, top, "WOOD")
    planks(w, 0, sl=lambda X, Y, Z: Y > D - 2)
    planks(w, 1, sl=lambda X, Y, Z: Y <= D - 2)
    # window in the left wall
    w.box(-W, -W + 2, -10, 6, 14, 26, "BARK"); w.box(-W, -W + 1, -8, 4, 16, 24, None)
    w.box(-W + 1, -W + 2, -8, 4, 16, 24, "AMBER!"); w.box(-W, -W + 2, -3, -1, 16, 24, "BARK"); w.box(-W, -W + 2, -8, 4, 19, 21, "BARK")
    # stone footing
    for y0 in range(-D, D, 6):
        for x in (-W - 1, W - 1):
            w.box(x, x + 2, y0, y0 + 5, 0, 3, "GREY" if (y0 // 6) % 2 else "SLATE")
    char(w, lambda X, Y, Z: np.maximum(np.clip((X + 16) / 26, 0, 1) * np.clip((Y - D + 14) / 12, 0, 1), np.clip((X - W + 10) / 8, 0, 1) * np.clip((Y + 30) / 16, 0, 1)) * 1.15)
    # burnt off tops of the boards
    r = np.random.RandomState(8)
    for y in range(-D + 8, D, 3):
        k = r.randint(0, 7); w.box(W - 2, W, y, y + 3, H - k, H, None)
    w.obj("walls")
    # posts and front beam
    b = V(s, (-W - 1, -D - 1, 0), (W + 1, -D + 4, 58))
    for x in (-W - 1, W - 3):
        b.box(x, x + 4, -D - 1, -D + 3, 0, H, "DBROWN"); b.box(x, x + 4, -D - 1, -D + 3, 0, 3, "GREY")
    b.box(-W, W, -D - 1, -D + 2, H - 3, H + 1, "DBROWN")
    for x in range(-W + 2, W - 2):  # front gable: trim only, open
        top = int(55 - abs(x + .5) * (20 / W))
        b.box(x, x + 1, -D, -D + 2, max(H, top - 4), top, "DBROWN")
    b.box(-2, 2, -D, -D + 2, H, 52, "DBROWN")
    b.dither("DBROWN", "BARK", .04, 1); b.dither("DBROWN", "BROWN", .02, 2)
    char(b, lambda X, Y, Z: np.clip((X - 14) / 22, 0, 1) * .8 * np.clip((Z - 16) / 20, 0, 1) * 1.3)
    b.obj("beams")
    # sign, hanging crooked
    sg = V(0.045, (-32, -3, -9), (32, 2, 9))
    sg.box(-30, 30, -1, 1, -7, 7, "CREAM"); sg.box(-30, 30, -1, 1, 6, 7, "DBROWN"); sg.box(-30, 30, -1, 1, -7, -6, "DBROWN"); sg.box(-30, -29, -1, 1, -7, 7, "DBROWN"); sg.box(29, 30, -1, 1, -7, 7, "DBROWN")
    sg.art(text("NO SMOKING"), {"#": "WINE"}, -19, 3, -2)
    sg.art([".aaaaa.", "a.....a", "a..o..a", "a.oyo.a", ".aaaaa."], {"a": "RED", "o": "FLAME", "y": "YELLOW"}, -28, 3, -2) if False else None
    sg.dither("CREAM", "SAND", .04, 2)
    sg.obj("sign", (0, 0, 0), (-0.8, (-D - 1.6) * s, 2.88), ry(-6))
    # roof: stepped shingles from eaves to ridge
    rf = V(s, (-W - 5, -D - 4, 30), (W + 5, D + 3, 60))
    def zroof(x): return 55.6 - abs(x + .5) * (20 / W)
    for x in range(-W - 4, W + 4):
        z = int(zroof(x))
        rf.box(x, x + 1, -D - 3, D + 2, z - 1, z + 1, "RED")
    X, Y, Z = rf.grid(); step = (np.abs(X) // 6).astype(int); tile = ((Y + 100 + 3 * step) // 6).astype(int)
    for i, c in enumerate(("RED", "WINE", "RUST")):
        rf.g[(rf.g > 0) & (((tile * 5 + step * 3) % 7) % 3 == i)] = C(c)
    rf.g[(rf.g > 0) & ((Y + 100 + 3 * step) % 6 < 1)] = C("REDD")
    rf.g[(rf.g > 0) & (np.abs(X) % 6 < 1)] = C("REDD")
    # moss on the good side
    rf.g[(rf.g > 0) & (X < -8) & (np.random.RandomState(4).rand(*rf.g.shape) < .008)] = C("GREEN")
    rf.box(-2, 2, -D - 4, D + 3, 55, 57, "DBROWN")
    # right half burns: black, with holes to the rafters
    char(rf, lambda X, Y, Z: np.clip((X + 1) / 12, 0, 1) * np.clip((Y + 34) / 22, 0, 1) * 1.05)
    X, Y, Z = rf.grid()
    n = noise3(np.stack([X, Y, Z * 0], -1).reshape(-1, 3), 0.11, 9).reshape(X.shape)
    rafter = ((Y + 100) % 12 < 2) | ((np.abs(X - 20) < 1.1))
    hole = (X > 4) & (X < W) & (Y > -20) & (n > .56)
    rf.g[hole & ~rafter] = 0
    rf.g[hole & rafter] = C("CHAR"); rf.g[hole & rafter & (np.random.RandomState(6).rand(*rf.g.shape) < .12)] = C("FLAME!")
    rf.obj("roof")
    # weathervane: a cockerel
    v = V(0.05, (-8, -2, 0), (8, 2, 24))
    v.box(0, 1, 0, 1, 0, 9, "DARK"); v.box(-6, 7, 0, 1, 8, 9, "DARK")
    v.art(["..r........", ".rrr.....k.", "yrrk....kk.", ".kkk...kkk.", "..kkkkkkkk.", "..kkkkkkk..", "...kkkkk...", "....k.k...."], {"k": "BLACK", "r": "RED", "y": "AMBER"}, -6, 17, 0)
    v.obj("vane", (0, 0, 0), (0, (-D + 3) * s, 56 * s))
    stuff(s, W, D)
    finish("out/shed.glb")


def stuff(s, W, D):
    """the things inside"""
    a = V(0.05, (-20, -6, 0), (20, 6, 50))  # shelf on the left part of the back wall
    for z in (16, 29, 42):
        a.box(-18, 18, -5, 4, z, z + 2, "BARK")
    for x in (-18, 16): a.box(x, x + 2, -5, -3, 0, 44, "BARK")
    r = np.random.RandomState(2)
    for z in (18, 31):
        x = -15
        while x < 11:
            w = r.randint(3, 7); h = r.randint(4, 9); c = ["SKY", "LIME", "AMBER", "SILVER", "MAUVE", "CYAN"][r.randint(6)]
            a.rbox(x, x + w, -4, 1, z, z + h, c, 5); a.box(x + 1, x + w - 1, -3, 0, z + h, z + h + 2, "DARK"); a.box(x + 1, x + w - 1, -5, -4, z + 2, z + h - 2, "CREAM"); x += w + 2
    duck = ["...yy...", "..yyky..", "..yyyoo.", "y..yy...", "yyyyyyy.", "yyyyyyy.", ".yyyyy.."]
    for d in range(4): a.art(duck, {"y": "YELLOW", "k": "BLACK", "o": "FLAME"}, -5, 50 - 1, -4 + d)
    a.obj("shelf", (0, 0, 0), (-1.65, (D - 5) * s, 0))
    # crate with apples
    c = V(0.05, (-9, -9, 0), (9, 9, 18))
    c.box(-8, 8, -7, 7, 0, 13, "WOODL"); c.box(-7, 7, -6, 6, 6, 13, None)
    for z in (0, 6, 11): c.box(-8, 8, -7, -6, z, z + 2, "DBROWN"); c.box(7, 8, -7, 7, z, z + 2, "DBROWN")
    for x in (-8, 6): c.box(x, x + 2, -7, -6, 0, 13, "DBROWN")
    for x, y, z, col in ((-4, -3, 12, "RED"), (1, -2, 12, "LIME"), (4, 2, 12, "RED"), (-2, 2, 13, "RED"), (0, -4, 11, "RED")):
        c.ball((x, y, z), (2.6, 2.6, 2.6), col); c.put(x, y, z + 3, "BARK")
    c.obj("crate", (0, 0, 0), (-2.25, -0.9, 0), rz(12))
    # tools on the left wall (front part)
    t = V(0.05, (-3, -20, 0), (3, 20, 40))
    t.box(0, 1, -14, -13, 8, 36, "WOODL"); t.box(0, 1, -17, -10, 4, 8, "GREY"); t.box(0, 1, -16, -11, 36, 38, "DBROWN")  # spade
    t.box(0, 1, -2, -1, 4, 34, "WOODL"); t.box(0, 1, -6, 4, 34, 35, "SLATE")
    for y in range(-6, 4, 2): t.box(0, 1, y, y + 1, 35, 38, "SLATE")  # rake
    X, Y, Z = t.grid(); d = np.hypot(Y - 11, Z - 24)
    t.g[(d < 7) & (d > 4.5) & (np.abs(X - .5) < .6)] = C("LIME")  # a garden hose, coiled
    t.box(0, 1, 10, 12, 30, 33, "DARK")
    t.obj("tools", (0, 0, 0), ((-W + 2.6) * s, -1.2, 0))
    # bicycle leaning at the back
    bi = V(0.04, (-27, -3, -1), (27, 3, 30))
    X, Y, Z = bi.grid()
    for cx in (-15, 15):
        d = np.hypot(X - cx, Z - 10)
        bi.g[(d < 10.5) & (d > 8.6) & (np.abs(Y) < 1.1)] = C("BLACK")
        bi.g[(d < 8.6) & (d > 7.6) & (np.abs(Y - .5) < .6)] = C("SILVER")
        bi.box(cx - 8, cx + 8, 0, 1, 10, 11, "GREY"); bi.box(cx, cx + 1, 0, 1, 2, 18, "GREY")
    def line(x0, z0, x1, z1, col, th=2):
        for k in np.linspace(0, 1, 60):
            x, z = int(round(x0 + (x1 - x0) * k)), int(round(z0 + (z1 - z0) * k)); bi.box(x, x + th, -1, 1, z, z + th, col)
    for p in ((-15, 9, -4, 19), (-15, 9, -1, 9), (-1, 9, -5, 21), (-4, 18, 10, 19), (-1, 9, 10, 20), (15, 9, 9, 23)):
        line(*p, "SKY")
    bi.box(-9, -2, -2, 2, 21, 23, "DBROWN"); bi.box(7, 13, -1, 1, 24, 26, "SILVER"); bi.box(6, 8, -3, 3, 25, 26, "BLACK"); bi.box(-2, 2, -2, 2, 8, 10, "DARK")
    bi.obj("bike", (0, 0, 0), (-0.55, (D - 9) * s, 0), rz(6))
    # a red fuel can right where it should not be
    f = V(0.045, (-7, -5, 0), (7, 5, 18))
    f.rbox(-6, 6, -3, 3, 0, 13, "RED", 6); f.box(-5, -1, -1, 1, 13, 16, "RED"); f.box(-4, -2, -1, 1, 13, 14, None); f.box(2, 4, -1, 1, 13, 16, "YELLOW")
    f.art(text("!"), {"#": "YELLOW"}, -2, 9, -4)
    f.obj("can", (0, 0, 0), (1.15, -1.9, 0), rz(-20))


# ------------------------------------------------------------------ house
def make_house():
    new()
    s = 0.14
    W, D, H = 25, 16, 27
    h = V(s, (-W - 6, -D - 6, 0), (W + 6, D + 6, 60))
    h.box(-W, W, -D, D, 0, H, "SAND")
    X, Y, Z = h.grid()
    h.dither("SAND", "CREAM", .07, 1); h.dither("SAND", "TAN", .03, 2)
    h.recolor("SAND", "SLATE", lambda X, Y, Z: Z < 3); h.recolor("CREAM", "GREY", lambda X, Y, Z: Z < 3); h.recolor("TAN", "NAVY", lambda X, Y, Z: Z < 3)
    for x in (-W - 1, W - 1):  # corner timbers and floor beam
        for y in (-D - 1, D - 1): h.box(x, x + 2, y, y + 2, 0, H, "DBROWN")
    h.box(-W - 1, W + 1, -D - 1, D + 1, 14, 16, "DBROWN")
    def window(x0, z0, w=8, hh=8, lit="AMBER!", y=-D):
        h.box(x0 - 1, x0 + w + 1, y - 1, y, z0 - 1, z0 + hh + 1, "WHITE")
        h.box(x0, x0 + w, y - 1, y, z0, z0 + hh, None); h.box(x0, x0 + w, y, y + 1, z0, z0 + hh, lit)
        if lit.endswith("!"): h.box(x0, x0 + w, y, y + 1, z0 + hh // 2, z0 + hh, "YELLOW!")
        h.box(x0 + w // 2 - 1 + 1, x0 + w // 2 + 1, y - 1, y, z0, z0 + hh, "WHITE"); h.box(x0, x0 + w, y - 1, y, z0 + hh // 2, z0 + hh // 2 + 1, "WHITE")
        h.box(x0 - 2, x0 + w + 2, y - 3, y, z0 - 3, z0 - 1, "DBROWN")
        for k in range(x0 - 1, x0 + w + 1):
            h.put(k, y - 2, z0 - 1, "GREEN" if k % 2 else "DGREEN"); 
            if k % 3 == 0: h.put(k, y - 2, z0, "PINK" if k % 2 else "RED")
    window(-20, 4); window(12, 4); window(-20, 17, 8, 7); window(12, 17, 8, 7); window(-4, 17, 8, 7, "BLUE")
    # door with a step and a lamp
    h.box(-6, 6, -D - 1, -D, 0, 13, "DBROWN"); h.box(-5, 5, -D - 2, -D - 1, 0, 12, "TEAL")
    for x in (-3, 0, 3): h.box(x, x + 1, -D - 2, -D - 1, 1, 11, "DGREEN")
    h.put(3, -D - 3, 6, "YELLOW"); h.box(-7, 7, -D - 5, -D, 0, 1, "GREY")
    h.box(8, 10, -D - 2, -D, 9, 12, "YELLOW!"); h.box(8, 10, -D - 2, -D, 12, 13, "DARK")
    # gables and roof (ridge along x)
    for y in range(-D - 3, D + 3):
        top = int(H + 20 - abs(y + .5) * (20 / (D + 3)))
        if -D <= y < D: h.box(-W, W, y, y + 1, H, top - 1, "SAND")
        col = ("BLUE", "NAVY", "SLATE")[((y + 40) // 3) % 3]
        h.box(-W - 3, W + 3, y, y + 1, top - 1, top + 1, col)
    X, Y, Z = h.grid(); roof = lambda c: (h.g == C(c)) & (Z > H - 2)
    for c in ("BLUE", "NAVY", "SLATE"):
        h.g[roof(c) & (((X + 100 + 3 * ((Y + 40) // 3)) % 6) < 1)] = C("DARK")
    h.box(-W - 3, W + 3, -2, 2, H + 19, H + 21, "DARK")
    # attic windows in the gables, chimney
    h.box(-W - 1, -W, -4, 4, H + 4, H + 10, "AMBER!")
    h.box(12, 20, 2, 9, H + 8, H + 27, "RUST"); h.dither("RUST", "WINE", .3, 4); h.box(11, 21, 1, 10, H + 27, H + 29, "DBROWN"); h.box(14, 18, 4, 7, H + 28, H + 29, "BLACK")
    h.obj("house")
    finish("out/house.glb")
    new()
    c = cat_vox(0.055)
    c.obj("cat")
    finish("out/cat.glb")


# ------------------------------------------------------------------ nature and small things
def make_trees():
    greens = (("DGREEN", "GREEN", "LEAF", "LIME"), ("TEAL", "DGREEN", "GREEN", "LEAF"), ("WINE", "RUST", "ORANGE", "AMBER"))
    for k in range(3):
        new()
        s = 0.2
        t = V(s, (-16, -16, 0), (16, 16, 36))  # the clumps below are made a little coarser than they look
        dk, md, lt, hi = greens[k]
        t.box(-2, 2, -2, 2, 0, 14, "DBROWN"); t.box(-3, 3, -2, 2, 0, 2, "DBROWN"); t.box(-2, 2, -3, 3, 0, 1, "DBROWN"); t.dither("DBROWN", "BARK", .3)
        rng = np.random.RandomState(k + 3)
        if k == 1:  # fir: tiers
            for i, (z, r) in enumerate(((7, 9.5), (13, 8), (19, 6), (24, 4))):
                for dz in range(8):
                    rr = r * (1 - dz / 9)
                    X, Y, Z = t.grid(); m = (np.hypot(X, Y) < rr + rng.rand(*t.g.shape) * .35) & (np.abs(Z - z - dz - .5) < .5)
                    t.g[m] = C(dk if dz < 2 else (md if dz < 5 else lt))
        else:
            balls = [((0, 0, 19), 8.5), ((-6, -1, 16), 5.5), ((6, 2, 17), 5.5), ((2, -5, 22), 5), ((-3, 3, 25), 5), ((3, -2, 14), 5)]
            for c, r in balls: t.ball(c, (r, r, r * .85), md)
            for c, r in balls:  # light from above: caps of each clump
                t.ball((c[0] - r * .25, c[1] - r * .3, c[2] + r * .3), (r * .7, r * .7, r * .55), lt, only=md)
                t.ball((c[0] - r * .35, c[1] - r * .45, c[2] + r * .45), (r * .42, r * .42, r * .35), hi, only=lt)
            X, Y, Z = t.grid(); t.recolor(md, dk, lambda X, Y, Z: Z < 15)
            t.dither(md, dk, .02, 2); t.dither(md, lt, .02, 3); t.dither(lt, md, .03, 4)
            if k == 0:
                for _ in range(16):
                    a = rng.rand() * 6.28; z = rng.randint(15, 23)
                    for r in np.arange(14, 0, -.5):
                        x, y = int(r * math.cos(a)), int(r * math.sin(a))
                        if t.get(x, y, z): t.put(x + int(round(math.cos(a))), y + int(round(math.sin(a))), z, "RED"); break
        t.g = t.g.copy(); t.nobottom = k == 1
        t.obj("tree")
        finish("out/tree%d.glb" % k)


def make_small():
    new()  # fence section, 2 m
    f = V(0.06, (0, -3, 0), (34, 3, 19))
    for x in range(1, 32, 6):
        f.box(x, x + 3, -2, 0, 0, 15, "CREAM"); f.box(x + 1, x + 2, -2, 0, 15, 17, "CREAM")
    for z in (4, 11): f.box(0, 33, 0, 1, z, z + 2, "SAND")
    f.recolor("CREAM", "TAN", lambda X, Y, Z: Z < 2)
    f.obj("fence", (16.5, 0, 0)); finish("out/fence.glb")

    new()  # hydrant
    h = V(0.045, (-9, -9, 0), (9, 9, 24))
    h.rbox(-6, 6, -6, 6, 0, 3, "WINE", 6); h.rbox(-4, 4, -4, 4, 2, 14, "RED", 4); h.rbox(-6, 6, -6, 6, 13, 15, "YELLOW", 5)
    h.rbox(-5, 5, -5, 5, 15, 19, "RED", 2.5); h.box(-1, 1, -1, 1, 18, 21, "YELLOW")
    for x in (-8, 4): h.rbox(x, x + 4, -2, 2, 8, 12, "YELLOW", 4)
    h.rbox(-3, 3, -7, -3, 7, 13, "AMBER", 4); h.box(-1, 1, -8, -7, 9, 11, "DARK")
    h.art(["ww", "w.", "w.", "w."], {"w": "REDL"}, -3, 12, -4)
    h.obj("hydrant"); finish("out/hydrant.glb")

    for k, (petal, mid) in enumerate((("WHITE", "YELLOW"), ("PINK", "YELLOW"), ("YELLOW", "FLAME"), (None, None))):
        new()
        g = V(0.035, (-6, -6, 0), (7, 7, 10))
        for x, y, z in ((-3, 0, 3), (-1, 2, 4), (2, -2, 3), (3, 2, 2), (0, -3, 2), (-4, -3, 2)):
            g.box(x, x + 1, y, y + 1, 0, z, "GREEN" if (x + y) % 2 else "LEAF")
        if petal:
            for x, y, z in ((-1, 0, 6), (3, -1, 4)):
                g.box(x, x + 1, y, y + 1, 0, z, "DGREEN")
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): g.put(x + dx, y + dy, z, petal)
                g.put(x, y, z, mid)
        g.obj("tuft"); finish("out/tuft%d.glb" % k)

    new()  # deck of small things: bucket
    b = V(0.04, (-8, -8, 0), (8, 8, 18))
    X, Y, Z = b.grid(); r = np.hypot(X, Y)
    b.g[(r < 5 + Z * .12) & (Z < 11)] = C("SILVER"); b.g[(r < 4 + Z * .12) & (Z > 2) & (Z < 11)] = 0; b.g[(r < 4 + Z * .1) & (Z > 2) & (Z < 9)] = C("SKY")
    b.recolor("SILVER", "GREY", lambda X, Y, Z: (np.abs(Z - 3.5) < .5) | (np.abs(Z - 8.5) < .5))
    for x in (-7, 6): b.box(x, x + 1, 0, 1, 10, 15, "DARK")
    b.box(-7, 7, 0, 1, 15, 16, "DARK")
    b.obj("bucket"); finish("out/bucket.glb")

    new()  # moon
    m = V(1.0, (-6, -1, -6), (6, 2, 6))
    m.rbox(-5, 5, 0, 1, -5, 5, "CREAM!", 8)
    for x, z, w in ((-3, 1, 2), (1, -3, 3), (2, 2, 1), (-2, -3, 1)): m.box(x, x + w, 0, 1, z, z + w, "SAND!")
    m.obj("moon"); finish("out/moon.glb")

    for k in range(2):  # puffy clouds with flat bottoms
        new()
        c = V(0.6, (-22, -9, 0), (22, 9, 14))
        for x, y, r in (((-11, 0, 4.5), (-4, 0, 7), (4, 1, 6), (11, 0, 4), (17, 0, 2.5), (-17, 1, 2.5), (0, -3, 4)) if k == 0 else ((-7, 0, 3.5), (0, 0, 5.5), (7, 0, 3))):
            c.ball((x, y, 0), (r * 1.25, r * .8, r), "PINK")
        c.obj("cloud"); finish("out/cloud%d.glb" % k)


def hose(path_godot):
    """a fat voxel hose lying on the ground; path in Godot (x, y, z)"""
    new()
    s = 0.045
    pts = [np.array((x, -z, y)) for x, y, z in path_godot]
    dense = []
    n = len(pts)
    for i in range(n - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, n - 1)]
        for t in np.linspace(0, 1, 80, endpoint=False):
            dense.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    D = np.array(dense)
    cells = {}
    R = 0.06; acc = 0.0; last = D[0]
    for p in D:
        acc += np.linalg.norm(p - last); last = p
        col = "BRASS" if (acc % 1.9) < 0.1 else ("SAND" if int(acc / 0.18) % 2 else "TAN")
        r = R + (0.015 if col == "BRASS" else 0)
        c = np.floor(p / s).astype(int)
        for dx in range(-2, 3):
            for dy in range(-2, 3):
                for dz in range(-2, 3):
                    q = c + (dx, dy, dz)
                    if np.linalg.norm((q + .5) * s - p) < r and q[2] >= 0: cells[tuple(q)] = col
    keys = np.array(list(cells)); lo = keys.min(0); hi = keys.max(0) + 1
    v = V(s, lo, hi)
    for k, col in cells.items(): v.put(*k, col)
    v.obj("hose"); finish("out/hose.glb")


def make_hills():
    """stepped hills all around, with a few tiny houses with lit windows"""
    new()
    s = 2.2
    N = 44
    g = V(s, (-N, -N, 0), (N, N, 20))
    X, Y = np.meshgrid(np.arange(-N, N) + .5, np.arange(-N, N) + .5, indexing="ij")
    # centre of the scene is Blender (0, 8)
    r = np.hypot(X * s, Y * s - 8)
    P2 = np.stack([X * s, Y * s, X * 0], -1).reshape(-1, 3)
    n1 = noise3(P2, 0.07, 1).reshape(X.shape); n2 = noise3(P2, 0.16, 2).reshape(X.shape)
    near = np.clip((r - 36) / 10, 0, 1) * np.clip((66 - r) / 8, 0, 1)
    far = np.clip((r - 58) / 12, 0, 1)
    hgt = (near * (0.3 + n1 * 5.0 + n2 * 1.5) + far * (2 + n1 * n1 * 13 + n2 * 2)).astype(int)
    hgt = (np.minimum(hgt, 19) * .7).astype(int) * (r < 80)  # nothing behind the last ridge: never seen
    Z = g.grid()[2]
    for band, cols in ((far <= .3, ("TEAL", "DGREEN")), (far > .3, ("DARK", "NAVY"))):
        for i, c in enumerate(cols):
            g.g[(Z < hgt[..., None]) & (band & ((n2 > .62) == bool(i)))[..., None]] = C(c)
    # lighter tops
    top = (Z.astype(int) == (hgt[..., None] - 1))
    for a, b in (("TEAL", "DGREEN"), ("DGREEN", "GREEN"), ("DARK", "NAVY"), ("NAVY", "PLUM")):
        g.g[top & (g.g == C(a))] = C(b)
    g.nobottom = True
    g.obj("hills", (0, 0, 0))
    rng = np.random.RandomState(7)
    for k in range(34):
        a = rng.uniform(-math.pi * .5, math.pi * .5) if k < 26 else rng.uniform(0, 6.28)
        d = rng.uniform(31, 44)
        x, y = math.sin(a) * d, 8 + math.cos(a) * d
        i, j = min(2 * N - 1, int(x / s) + N), min(2 * N - 1, int(y / s) + N)
        z = hgt[i, j] * s
        h = V(0.5, (-6, -5, -1), (6, 5, 16))
        col = ["SAND", "BROWN", "SILVER", "TAN", "MAUVE"][k % 5]; roof = ["WINE", "BLUE", "DBROWN", "PLUM"][k % 4]
        h.box(-4, 4, -3, 3, -1, 5, col)
        for q in range(4): h.box(-5, 5, -4 + q, 4 - q, 5 + q, 6 + q, roof)
        h.box(-3, -1, -4, -3, 2, 4, "AMBER!"); h.box(1, 3, -4, -3, 2, 4, "YELLOW!" if k % 3 else "DARK")
        if k == 4:  # church tower
            h.box(-2, 2, -2, 2, 5, 13, "SILVER"); h.box(-1, 1, -3, -2, 9, 11, "YELLOW!"); h.box(-2, 2, -2, 2, 13, 14, "WINE"); h.box(-1, 1, -1, 1, 14, 16, "WINE")
        h.obj("vh", (0, 0, 0), (x, y, z), rz(math.degrees(-a) + rng.uniform(-20, 20)))
    finish("out/hills.glb")


def make_garden():
    """the clutter of a lived-in garden"""
    new()  # pumpkins and cabbages in a bed
    g = V(0.06, (-22, -14, 0), (22, 14, 16))
    g.box(-20, 20, -12, 12, 0, 2, "DBROWN"); g.dither("DBROWN", "BARK", .35, 1)
    for x0 in (-21, 20): g.box(x0, x0 + 1, -13, 13, 0, 3, "WOODL")
    for y0 in (-13, 12): g.box(-21, 21, y0, y0 + 1, 0, 3, "WOODL")
    for cx, cy, r in ((-13, -4, 5), (-3, 4, 4), (-12, 6, 3.4)):
        g.ball((cx, cy, 2 + r * .7), (r, r, r * .8), "FLAME")
        g.recolor("FLAME", "ORANGE", lambda X, Y, Z: (np.abs(((X - cx) % 3) - 1.5) < .5) & (np.abs(X - cx) <= r) & (np.abs(Y - cy) <= r))
        g.box(cx - 1, cx, cy, cy + 1, int(2 + r * 1.4), int(2 + r * 1.4) + 3, "DGREEN")
    for cx, cy in ((7, -6), (15, -5), (8, 5), (16, 6)):
        g.ball((cx, cy, 4), (4, 4, 2.6), "GREEN"); g.ball((cx, cy, 5), (2.6, 2.6, 2.4), "LIME")
    g.obj("bed"); finish("out/bed.glb")

    new()  # garden gnome
    n = V(0.035, (-9, -9, 0), (9, 9, 30))
    n.box(-5, -1, -5, 2, 0, 3, "BARK"); n.box(1, 5, -5, 2, 0, 3, "BARK")
    n.rbox(-6, 6, -4, 4, 2, 12, "SKY", 4); n.box(-6, 6, -4, 4, 5, 6, "BARK"); n.box(-1, 1, -5, -4, 5, 6, "YELLOW")
    n.rbox(-5, 5, -4, 4, 11, 19, "SKINL", 4)
    n.rbox(-5, 5, -6, -3, 7, 14, "WHITE", 4); n.box(-1, 1, -6, -4, 14, 16, "PINK"); n.put(-3, -5, 16, "BLACK"); n.put(2, -5, 16, "BLACK")
    for i in range(10):
        r = 6 - i * .55; n.rbox(int(-r) - 0, int(r) + 1, int(-r) + 1, int(r) + 1, 18 + i, 19 + i, "RED", 3)
    n.obj("gnome"); finish("out/gnome.glb")

    new()  # bench
    b = V(0.06, (-16, -6, 0), (16, 7, 20))
    for x in (-14, 12): b.box(x, x + 2, -4, -2, 0, 7, "DARK"); b.box(x, x + 2, 3, 5, 0, 17, "DARK")
    for y in (-5, -2, 1): b.box(-15, 15, y, y + 2, 7, 8, "WOODL")
    for z in (11, 14): b.box(-15, 15, 2, 3, z, z + 2, "WOODL")
    b.dither("WOODL", "WOOD", .2)
    b.obj("bench"); finish("out/bench.glb")

    new()  # street lamp
    l = V(0.07, (-7, -7, 0), (7, 7, 48))
    l.box(-3, 3, -3, 3, 0, 3, "DARK"); l.box(-1, 1, -1, 1, 3, 36, "DARK")
    l.box(-4, 4, -4, 4, 36, 37, "DARK"); l.box(-3, 3, -3, 3, 37, 44, "YELLOW!")
    for x in (-4, 3):
        for y in (-4, 3): l.box(x, x + 1, y, y + 1, 37, 44, "DARK")
    l.box(-5, 5, -5, 5, 44, 45, "DARK"); l.box(-3, 3, -3, 3, 45, 46, "DARK"); l.box(-1, 1, -1, 1, 46, 48, "BRASS")
    l.obj("lamp"); finish("out/lamp.glb")

    new()  # washing on the line: spare long johns
    w = V(0.06, (-32, -3, 0), (32, 3, 36))
    for x in (-30, 28): w.box(x, x + 2, -1, 1, 0, 33, "DBROWN")
    w.box(-30, 30, 0, 1, 31, 32, "SILVER")
    w.art(["rrrrrrrr", "rrrrrrrr", "rrrwwrrr", "rrrrrrrr", "rrrrrrrr", "rrr..rrr", "rrr..rrr", "rrr..rrr", "rrr..rrr", "rrr..rrr", "rr....rr"], {"r": "RED", "w": "CREAM"}, -22, 30, 0)
    w.art(["ww.........ww", "wwwwwwwwwwwww", "..wwwwwwwww..", "..wwwhwhwww..", "..wwwwhwwww..", "..wwwwwwwww..", "..wwwwwwwww.."], {"w": "WHITE", "h": "PINK"}, -9, 30, 0)
    w.art(["bbbbbbbb", "bbbbbbbb", "bbb..bbb", "bbb..bbb", "bbb..bbb", "bbb..bbb"], {"b": "SKY"}, 9, 30, 0)
    w.art(["yy..", "yy..", "yy..", "yy..", "yyyy", "yyyy"], {"y": "YELLOW"}, 21, 30, 0)
    w.obj("wash"); finish("out/wash.glb")
