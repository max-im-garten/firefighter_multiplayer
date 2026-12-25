"""The four firefighters, your own hands, nozzles and hoses."""
import json
from people import *

CAM = V(1.1, 1.65, -0.6); CAMF = norm(V(0.1, 1.95, -9) - CAM); CAMR = norm(np.cross(CAMF, UP)); CAMU = np.cross(CAMR, CAMF)
TARGET = V(-1.0, 1.7, -11.0); MINE = V(1.1, 1.0, -10.2)
HOSE = "#e4d8bb"; BRASS = "#d9a43c"; NBODY = "#343846"; RED = "#c8372e"
TRUCK_POS = V(-7.6, 0, -5.5); TRUCK_R = rot(21); PORT_LOCAL = V(1.24, 1.02, -2.75)


def jetdir(a, b):
    """direction in which the water leaves the nozzle (same numbers as tests/mockup.gd)"""
    d = b - a; t = math.hypot(d[0], d[2]) / 13.0
    return norm(V(d[0] / t, (d[1] + 4.9 * t * t) / t, d[2] / t))


def nozzle(m, tip, axis, bail=True, k=1.0):
    a = norm(axis); tip = V(tip)
    u = norm(UP - a * np.dot(a, UP))
    P = lambda s: tip - a * s * k
    m.seg(P(.055), P(0), .038 * k, .032 * k, BRASS, 8, j=0.12)
    m.seg(P(.12), P(.055), .05 * k, .046 * k, RED, 8)
    m.seg(P(.15), P(.12), .038 * k, .038 * k, BRASS, 8)
    m.seg(P(.34), P(.15), .033 * k, .038 * k, NBODY, 8)
    m.seg(P(.385), P(.34), .048 * k, .048 * k, BRASS, 8, j=0.15)
    m.seg(P(.43), P(.385), .045 * k, .045 * k, "#9aa3ad", 8, j=0.15)
    if bail:
        m.path([P(.13) + u * .035 * k, P(.14) + u * .105 * k, P(.3) + u * .1 * k, P(.33) + u * .035 * k], .012 * k, RED, 5)
    return P(.43)


def place(m, local, pos, yaw):
    m.add(local, rot(yaw), pos)


def captain():
    b = M(); fwd = V(0, 0, 1); coat = "#34406e"; lining = "#e9c46a"; pants = "#2f2a42"
    pel, neck = V(0, 1.02, 0), V(-.02, 1.6, -.035)
    leg(b, (-.11, .98, 0), (-.31, .75, .2), (-.37, .37, .2), (-.55, 0, 1), pants)
    leg(b, (.11, .98, 0), (.19, .55, -.01), (.25, .1, -.04), (.35, 0, 1), pants)
    belly_pants(b, pel, fwd, (-.14, .93, 0), (.14, .93, 0), pants)
    torso(b, pel, neck, fwd, coat, STRIPE, 1.03, hem=-0.05)
    tails(b, pel, fwd, coat, "#8c2630", wind=(.3, 0, -.2), length=.5, flare=.5, a0=.7, lift=.15)
    cape(b, [(-.22, 1.56, -.16), (.25, 1.56, -.16)], [(-.36, .55, -.44), (1.22, 1.08, -.42)], "#e2473a", "#8c2630", "#f2c84b", (.12, .05, -.14))
    for s in (-1, 1): b.seg((s * .2, 1.55, .09), (s * .2, 1.55, .13), .04, .04, "#f2c84b", 7, j=.15)
    b.path([(-.2, 1.545, .12), (-.02, 1.47, .175), (.2, 1.545, .12)], .009, "#f2c84b", 4)
    # epaulettes and a big medal
    for s in (-1, 1):
        for i in range(3):
            b.box((s * (.2 + .035 * i), 1.555 - .012 * i, .0), (.035, .035, .19), rot(0, 0, -s * 14), "#e8c25a", .008)
    b.seg((.12, 1.43, .165), (.12, 1.36, .175), .012, .02, "#4a6fd0", 4)
    b.hull([V(.12, 1.33, .18) + V(x, y, z) for x, y, z in ((-.035, 0, 0), (.035, 0, 0), (0, .035, 0), (0, -.035, 0), (0, 0, .015), (0, 0, -.01))], "#f4c542", 0.15)
    # pointing far off (away from the fire)
    sh = V(-.255, 1.5, -.02); el = V(-.54, 1.52, .03); wr = V(-.79, 1.65, .09)
    arm(b, sh, el, wr, coat)
    mitt(b, wr, norm(wr - el) + UP * .25, (0, -.15, 1), k=1.1, spread=True)
    # fist on the hip
    sh = V(.245, 1.5, -.03); el = V(.53, 1.27, -.1); wr = V(.29, 1.11, .04)
    arm(b, sh, el, wr, coat)
    b.rock(wr + V(-.06, -.015, .03), .075, GLOVE, 12, (1, .95, .95), .06)
    b.seg(wr - norm(wr - el) * .06, wr, .062, .07, GLOVE_CUFF, 7)
    # neck and head, chin up, looking where he points
    hf = norm(V(-.45, .12, .9)); hu = norm(V(.05, 1, -.14))
    b.seg((-.02, 1.57, -.03), (-.03, 1.69, -.005), .064, .058, SKIN, 7)
    hc = V(-.035, 1.755, .0)
    head(b, hc, hf, hu, nose=1.35, eyes="dot", mouth="grin", brow=(1.0, .2), tache="#8a5a3c")
    helmet(b, hc + V(0, .022, -.005), hf, norm(hu + V(0, 0, -.08)), "#ece7de", crest=RED, size=1.02)
    return b


def rookie():
    b = M(); fwd = V(0, 0, 1); coat = "#2e7d7a"; pants = "#8d6c4a"
    pel, neck = V(0, .85, -.02), V(.085, 1.36, .03)
    leg(b, (-.1, .8, -.02), (-.035, .48, .12), (-.23, .105, .0), (.45, 0, 1), pants)
    leg(b, (.1, .8, -.02), (.06, .47, .07), (.25, .105, -.02), (-.5, 0, 1), pants)
    belly_pants(b, pel, fwd, (-.13, .76, -.02), (.13, .76, -.02), pants)
    torso(b, pel, neck, fwd, coat, STRIPE, 1.08, hem=-0.2)
    # pinned arm, hand sticking out below the coils
    sh = V(-.18, 1.3, .0); el = V(-.27, 1.04, .05); wr = V(-.33, .84, .12)
    arm(b, sh, el, wr, coat); mitt(b, wr, (-.6, -.5, .3), (0, 0, 1), spread=True)
    # free arm holds the nozzle and he peers into it
    hc = V(.1, 1.515, .075); tip = V(.33, 1.41, .36); ax = norm(hc + V(.02, -.05, .1) - tip)
    butt = nozzle(b, tip, ax, False, 1.12)
    gc = tip - ax * .27
    wr = grip(b, gc, ax, V(.6, -.7, .1), .037)
    sh = V(.3, 1.3, -.0); el = V(.56, 1.06, .1)
    arm(b, sh, el, wr, coat)
    b.seg((.085, 1.33, .025), (.095, 1.45, .06), .06, .055, SKIN, 7)
    hf = norm(V(.3, -.04, 1)); hu = norm(V(.14, 1, .02))
    head(b, hc, hf, hu, nose=1.05, eyes="wide", mouth="o", brow=(1.4, .3))
    # helmet far too big, slipped to one side
    helmet(b, hc + V(-.028, .045, -.012), hf, norm(V(-.24, 1, -.08)), "#efae24", crest="#2f4668", badge=RED, size=1.14)
    # sweat drops
    for p in ((-.25, 1.73, .1), (-.32, 1.62, .08), (-.2, 1.83, .08)):
        b.hull([V(p) + V(x, y, z) for x, y, z in ((0, .035, 0), (-.018, -.01, 0), (.018, -.01, 0), (0, -.03, 0), (0, -.01, .018), (0, -.01, -.018))], "#a9dcf0", .1)
    # the hose: around and around
    loop = []
    for i in range(50):
        t = i / 49; a = -2.2 + t * 2 * math.pi * 2.6
        y = 1.2 - .33 * t + .045 * math.sin(a * 1.3)
        rx = .262 - .025 * t + (.05 if y > 1.15 else 0); rz = .19 + .01 * math.sin(a * 2)
        loop.append((.06 * (y - .85) / .4 + rx * math.sin(a) - .01, y, rz * math.cos(a) + .0))
    start = [butt, butt - ax * .12 + V(.02, -.08, 0), (.42, 1.02, .34), (.25, 1.1, .26)]
    legs = [(-.3, .7, .06), (-.14, .52, .24), (.13, .45, .18), (.12, .36, -.08), (-.14, .3, -.06), (-.2, .25, .16), (.05, .2, .19), (.3, .14, .12),
            (.4, .04, .28), (.12, .035, .44), (-.3, .035, .42), (-.52, .035, .12), (-.3, .035, -.4), (.3, .035, -.75), (1.3, .035, -.9), (2.6, .035, -1.2)]
    b.path(spline(start + loop + legs, .09), .033, HOSE, 6)
    return b


def colleague_a():
    pos = V(-2.2, 0, -3.4); yaw = 171.0; R = rot(yaw)
    b = M(); fwd = V(0, 0, 1); coat = "#30486e"; pants = "#2e2c40"
    tip_l = V(-.08, 1.13, .6); tip = R @ tip_l + pos
    axl = R.T @ jetdir(tip, TARGET)
    pel, neck = V(0, .88, -.14), V(-.02, 1.4, -.33)
    leg(b, (.11, .85, -.13), (.26, .51, .22), (.29, .11, .26), (.2, 0, 1), pants)       # front, bent
    leg(b, (-.11, .85, -.15), (-.25, .49, -.34), (-.37, .11, -.56), (-.75, 0, .65), pants)  # back, braced
    belly_pants(b, pel, fwd, (.14, .8, -.13), (-.14, .8, -.15), pants)
    torso(b, pel, neck, fwd, coat, SILVER, 1.08)
    # air bottle on the back
    b.seg((-.01, .98, -.42), (-.01, 1.37, -.53), .11, .11, "#d8b13a", 8)
    b.seg((-.01, 1.37, -.53), (-.01, 1.44, -.55), .11, .04, "#d8b13a", 8)
    for y, z in ((1.05, -.44), (1.27, -.5)): b.seg((-.01, y, z), (-.01, y + .04, z - .011), .122, .122, DARK, 8)
    butt = nozzle(b, tip_l, axl)
    wl = grip(b, tip_l - axl * .19, axl, V(.75, .1, -.3), .037)
    wr = grip(b, tip_l - axl * .36, axl, V(-.8, -.2, -.2), .04)
    arm(b, (.24, 1.31, -.3), (.38, 1.03, -.06), wl, coat, SILVER)
    arm(b, (-.28, 1.31, -.3), (-.45, 1.03, -.3), wr, coat, SILVER)
    hc = V(-.02, 1.55, -.3)
    b.seg((-.02, 1.37, -.32), (-.02, 1.48, -.3), .062, .058, SKIN, 7)
    head(b, hc, (.1, -.02, 1), nose=1.1, eyes="dot", mouth="grin", brow=(-.6, -.6))
    helmet(b, hc + V(0, .02, 0), (.1, -.02, 1), UP, RED, crest="#e8c25a", size=1.05)
    local = b; out = M(); place(out, local, pos, yaw)
    # hose to the truck
    port = TRUCK_R @ PORT_LOCAL + TRUCK_POS
    bw = R @ butt + pos; a = R @ axl
    pts = [bw, bw - a * .2 - V(0, .08, 0), (-2.25, .55, -2.75), (-2.35, .05, -2.35), (-2.9, .045, -2.0), (-3.8, .045, -2.5), (-4.0, .045, -3.9),
           (-4.6, .045, -5.3), (-5.4, .045, -6.6), (-6.0, .045, -7.5), port + V(.55, -.93, -.1), port + V(.3, -.15, -.1), port]
    out.path(spline(pts, .12), .045, HOSE, 6)
    return out, tip


def colleague_b():
    """sits on a stump and grills a sausage on a very long fork"""
    b = M(); fwd = V(0, 0, 1); coat = "#b9853f"; pants = "#3d3a52"
    wood = "#8a5a34"
    b.seg((0, 0, -.04), (0, .42, -.04), .28, .23, "#6e4a30", 9)
    b.seg((0, .42, -.04), (0, .46, -.04), .23, .21, "#d2a466", 9)
    for a in (0.3, 2.3, 4.2):
        b.seg((.2 * math.cos(a), .12, -.04 + .2 * math.sin(a)), (.46 * math.cos(a), .0, -.04 + .46 * math.sin(a)), .11, .03, "#6e4a30", 5)
    pel, neck = V(0, .6, -.04), V(-.02, 1.12, -.14)
    leg(b, (.11, .6, -.02), (.22, .63, .38), (.27, .11, .5), (.3, 0, 1), pants)
    leg(b, (-.11, .6, -.02), (-.27, .57, .4), (-.45, .11, .78), (-.35, 0, 1), pants)
    belly_pants(b, pel, fwd, (.13, .57, -.02), (-.13, .57, -.02), pants)
    torso(b, pel, neck, fwd, coat, STRIPE, 1.06)
    # right hand: the fork
    tip = V(-.34, 1.52, 1.45); handle = V(-.3, .86, .34)
    ax = norm(tip - handle)
    wr = grip(b, handle, ax, V(-.5, -.8, -.1), .02)
    arm(b, (-.27, 1.05, -.12), (-.45, .8, .02), wr, coat)
    b.seg(handle - ax * .2, handle + ax * .22, .024, .022, wood, 6)
    b.path([handle + ax * .2, tip - ax * .12], .019, "#8f9aa8", 5)
    side = norm(np.cross(ax, UP))
    for s in (-1, 1): b.path([tip - ax * .12, tip - ax * .09 + side * s * .035, tip + ax * .04 + side * s * .035], .008, "#8f9aa8", 4)
    up2 = norm(np.cross(side, ax))
    d = norm(ax * .75 + up2 * .65); n2 = norm(np.cross(d, side))
    cuts = (-.25, -.215, -.13, -.1, -.015, .015, .1, .13, .215, .25)
    radii = (.035, .066, .078, .08, .082, .082, .08, .078, .066, .035)
    rings = [[tip + d * t + n2 * (t * t * .9) + (side * math.cos(2 * math.pi * k / 8) + n2 * math.sin(2 * math.pi * k / 8)) * r for k in range(8)] for t, r in zip(cuts, radii)]
    meat, mark = "#c4683a", "#5e2a1c"
    b.loft(rings, [meat, meat, mark, meat, mark, meat, mark, meat, meat], True, .08)
    for e, t in ((-1, -.25), (1, .25)): b.seg(tip + d * t + n2 * (t * t * .9), tip + d * (t + e * .045) + n2 * (t * t * .9 + .01), .03, .008, mark, 5)
    # left hand: a mug
    mug = V(.34, .82, .2)
    b.seg(mug, mug + V(0, .13, 0), .055, .062, "#e8e2d4", 8); b.seg(mug + V(0, .128, 0), mug + V(0, .134, 0), .05, .05, "#4a2a1c", 8)
    wl = grip(b, mug + V(0, .065, 0), UP, V(.6, 0, -.8), .058)
    arm(b, (.25, 1.05, -.13), (.45, .8, -.08), wl, coat)
    hc = V(-.01, 1.27, -.1); hf = norm(V(-.25, .08, 1)); hu = norm(V(.16, 1, -.06))
    b.seg((-.02, 1.09, -.14), (-.012, 1.2, -.12), .062, .058, SKIN, 7)
    head(b, hc, hf, hu, nose=1.2, eyes="shut", mouth="grin", tache=None)
    helmet(b, hc + V(0, .02, -.01), hf, norm(hu + V(.04, 0, -.14)), "#e2632b", crest="#f1e3c0", size=1.04)
    # thermos and a plate with more sausages
    b.seg((.52, 0, .05), (.52, .34, .05), .075, .075, "#2f7a6b", 8); b.seg((.52, .34, .05), (.52, .42, .05), .05, .045, "#d7dce0", 8)
    out = M(); place(out, b, (3.7, 0, -3.6), -127)
    return out


FP = "#735a5e"


def hands():
    """camera space: -Z forward, +X right"""
    b = M()
    tip = V(.32, -.22, -.95)
    w_tip = CAM + CAMR * tip[0] + CAMU * tip[1] - CAMF * tip[2]
    d = jetdir(w_tip, MINE)
    ax = norm(V(np.dot(d, CAMR), np.dot(d, CAMU), -np.dot(d, CAMF)))
    ax = norm(ax + V(-.34, .1, 0))
    butt = nozzle(b, tip, ax, True, .92)
    coat = "#2f4668"
    down = norm(-UP + ax * np.dot(UP, ax))
    top = tip - ax * .31 + down * .028
    pist = norm(down - ax * .35)
    b.seg(top, top + pist * .14, .027, .024, "#343846", 8)
    b.seg(top + pist * .14, top + pist * .16, .03, .028, BRASS, 8)
    wl = grip(b, tip - ax * .185, ax, V(-.95, -.3, .1), .033, col=FP, k=.74)
    wr = grip(b, top + pist * .08, pist, V(.8, -.1, .6), .025, col=FP, k=.76)
    for wrist, el in ((wl, V(.02, -.66, -.62)), (wr, V(.76, -.6, -.45))):
        d = el - wrist
        b.seg(wrist, wrist + d * .14, .04, .048, coat, 8)
        b.seg(wrist + d * .14, wrist + d * .25, .052, .055, STRIPE, 8)
        b.seg(wrist + d * .25, wrist + d * .31, .056, .058, SILVER, 8)
        b.seg(wrist + d * .31, wrist + d * .68, .06, .076, coat, 8, .1)
        b.seg(wrist + d * .68, el + d * .25, .075, .09, coat, 8, .08)
    b.path(spline([butt, butt - ax * .07 + V(0, -.05, 0), (.45, -.6, -.62), (.4, -.9, -.6), (.3, -1.2, -.6)], .05), .031, HOSE, 8)
    return b


def make():
    a, tip = colleague_a()
    cap = M(); cap.add(captain(), rot(12) * 1.06, (-.75, 0, -2.6))
    rock = M()
    c = rot(12) @ V(-.39, 0, .21) * 1.06 + V(-.75, 0, -2.6)
    pts = [c + V(x, y, z) for x, y, z in ((-.3, 0, -.2), (.22, 0, -.24), (.3, 0, .18), (-.24, 0, .26), (-.4, 0, 0), (-.2, .24, -.16), (.16, .28, -.12), (.14, .275, .15), (-.18, .25, .14), (-.33, .14, .02))]
    cap.hull(pts, "#8c8494", 0.12)
    rk = M(); rk.add(rookie(), rot(-9) * 1.08, (.8, 0, -2.9))
    export({"crew": cap, "rookie": rk}, "out/crew.glb", dist=0.25, strength=0.6)
    export({"a": a, "b": colleague_b()}, "out/play.glb", dist=0.25, strength=0.6)
    export({"hands": hands()}, "out/hands.glb", ground=False, dist=0.12, strength=0.55)
    json.dump({"nozzle": tip.tolist()}, open("out/meta.json", "w"))


if __name__ == "__main__":
    make()
