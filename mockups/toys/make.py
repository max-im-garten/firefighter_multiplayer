"""Wooden toy world. Builds out/*.glb: make.py [part ...]   Everything stands in the place it has in the world (W: Godot -> here)"""
from yard import *
import yard
spots = {}; GL2 = "#efe3c8"  # the chief wears white gloves
def G(v): return [round(float(v[0]), 4), round(float(v[2]), 4), round(float(-v[1]), 4)]


def chief():
    """short, round, moustache, mug of tea. Has seen worse"""
    P, on = body(STOUT, NAVY, "#565c70"); R = .275; H = []
    P += buttons(on, (.72, .84, .96), x=.075) + buttons(on, (.72, .84, .96), x=-.075)
    h, f = head(R, SKIN); H.append(h); H += eyes(R, f, x=.33, z=.06, rx=.165, rz=.2, look=(.92, .05), pupil=.5, lid=.42, lidcol="#dba270")
    for s in (-1, 1):
        H.append(decal(band([(s * .16 * R, .34 * R), (s * .36 * R, (.43 if s > 0 else .33) * R), (s * .57 * R, (.36 if s > 0 else .25) * R)], lambda t: .034 * (1 - .4 * t)), f, "#a84412", .004)); H.append(decal(oval(s * .60 * R, -.22 * R, .16 * R, .13 * R), f, "#dd8560", .002))
        # moustache: two carved horns
        o = [(0, .10), (.18, .16), (.42, .06), (.66, .07), (.84, .30), (.92, .24), (.86, -.08), (.58, -.26), (.26, -.24), (0, -.10)]; m = shape([(s * x * R, z * R, .03) for x, z in o], .10, .028, col="#c98f35", kind="raw", grain="x"); x = m.v[:, 0]; m.v[:, 1] += f(np.clip(x, -R * .9, R * .9), np.full_like(x, -.24 * R)) - .034; m.n = normals(m.v, m.f); H.append(m.at((0, 0, -.24 * R)))
        H.append(ball(.055, 16, col=SKIN).at((s * R * .97, .02, -.05 * R)))
    H.append(ball(.062, 20, col="#e08a5c").at((0, -R - .012, -.07 * R))); H.append(decal(band([(-.10 * R, -.50 * R), (0, -.52 * R), (.12 * R, -.49 * R)], .012), f, "#7a3018", .003))
    H += helmet(R, CREAM, shield=RED, mark="#f0c34a", crest=RED)
    P += group(H, (0, 0, 1.46), (3, 0, 14))
    for x, c in ((-.17, RED), (-.235, TEAL), (-.30, MUST)):  # three medals, one of them for cooking
        y = float(on(np.array([x]), np.array([.99]))[0]); a = math.degrees(math.asin(x / .38)); P += group([box((.045, .012, .075), .004, col=c).at((0, 0, .045)), turn([(0, 0), (.030, 0, .004), (.030, .012, .004), (0, .012)], .003, 16, col="#d8a23c", kind="tin").at((0, .004, -.018), (90, 0, 0))], (x, y - .012, .955), (-14, 0, a))
    # hand on the hip (his right = -x), mug in the other
    P += arm((-.31, 0, 1.03), (-.60, .10, .84), (-.435, -.06, .70), NAVY, 1.0, wrist=.10); P += group(palm((.7, -.35, -.35), (0, .2, 1), 0.92, flip=-1, col=GL2), (-.42, -.075, .70))
    hand = np.array((.40, -.47, .98)); P += arm((.31, 0, 1.03), (.50, -.10, .78), hand, NAVY, 1.0); P += group(fist((0, .25, 1), np.array((.50, -.10, .78)) - hand, .95, flip=-1, col=GL2), hand)
    c = hand + np.array((-.085, -.10, .02)); P.append(turn([(0, -.10), (.085, -.10, .015), (.092, .11, .008), (.078, .11, .005), (.072, -.05), (0, -.05)], .01, 32, col=TEAL, cols=[(-.02, TEAL), (.03, CREAM), (1, TEAL)]).at(c)); P.append(turn([(.076, .07), (0, .07)], 0, 24, col="#6b2c0c", kind="gloss").at(c)); P.append(sweep([(.08, .0, .07), (.15, .0, .06), (.15, 0, -.04), (.08, 0, -.05)], .017, 10, col=TEAL).at(c, (0, 0, 50)))
    return P


def loose_arm(coat):
    """the arm that came off, from the peg (0,0,0) to the hand, bent, waving"""
    P = [dowel((0, 0, -.34), (0, 0, .02), .034, col=RAW, kind="raw"), ball(.088, 20, col=coat).at((0, 0, .03))]
    e, h = np.array((0, 0, .30)), np.array((-.17, -.05, .60)); P += arm((0, 0, .04), e, h, coat, 1.0); P += group(palm(h - e + np.array((.10, 0, .1)), (1, 0, .3), 1.05), h); return P


def rookie():
    """long, thin, helmet too big. His arm came off again and he does not know what to do with it"""
    P, on = body(SLIM, MUST, NAVY); R = .235; H = []; P += buttons(on, (.86, .98, 1.10, 1.20), col="#d9d4c4")
    h, f = head(R, SKIN2, egg=1.08); H.append(h); H += eyes(R, f, x=.38, z=.12, rx=.25, rz=.29, look=(-.25, -.1), pupil=.36)
    for s in (-1, 1):
        H.append(ball(.062, 16, col=SKIN2).at((s * R * 1.0, .02, -.02 * R)))
        H.append(decal(oval(s * .60 * R, -.30 * R, .15 * R, .12 * R), f, "#ec9272", .002)); H += [decal(oval((s * .60 + a) * R, (-.27 + b) * R, .026 * R, .026 * R, 8), f, "#a85a30", .004) for a, b in ((-.07, .05), (.06, .03), (0, -.05))]
    # embarrassed grin with a gap
    m = [(-.36, -.40), (-.18, -.45), (0, -.465), (.18, -.45), (.38, -.38), (.33, -.60), (.15, -.70), (-.13, -.70), (-.31, -.61)]; H.append(decal([(x * R, z * R) for x, z in m], f, "#6a1712", .002)); H.append(decal([(x * R, z * R) for x, z in [(-.33, -.42), (-.18, -.455), (0, -.475), (.18, -.455), (.345, -.40), (.32, -.53), (.15, -.585), (-.13, -.585), (-.305, -.53)]], f, "#fbf6ea", .0045)); H.append(decal([(x * R, z * R) for x, z in [(-.055, -.46), (.06, -.46), (.055, -.60), (-.05, -.60)]], f, "#6a1712", .006))
    H.append(dowel((0, -R * .9, -.14 * R), (.005, -R * 1.32, -.10 * R), .034, .030, e=.02, col="#eba878", seg=18))
    H += [decal(band([(s * .20 * R, (.50 if s < 0 else .46) * R), (s * .42 * R, .53 * R), (s * .62 * R, .40 * R)], .022), f, "#7b4a1e", .003) for s in (-1, 1)]
    for a in (-1, 0, 1): H.append(sweep([(a * .05, -R * .80, .60 * R), (a * .09, -R * 1.02, .52 * R), (a * .10 + .02, -R * 1.03, .40 * R)], lambda t: .024 * (1 - .75 * t), 8, col="#8a5320"))
    H += group(helmet(R * 1.12, RED, shield="#f0c34a", mark=NAVY, crest=CREAM), (.0, .02, .05), (-9, 9, 0))
    P += group(H, (0, 0, 1.66), (-2, -7, -22))
    # empty shoulder: a hole with a dark inside
    sr = np.array((-.225, 0, 1.18)); P.append(turn([(.105, 0, .01), (.105, .045, .012), (.062, .05, .008), (.058, .0)], .01, 24, col=RAW, kind="raw").at(sr - np.array((.008, 0, 0)), aim((-1, -.35, .12)))); P.append(turn([(.060, .02), (0, .02)], 0, 20, col="#120a06", kind="rubber").at(sr - np.array((.004, 0, 0)), aim((-1, -.35, .12))))
    # his good arm (left = +x) holds the loose one up like a flag
    hand = np.array((.47, -.36, 1.10)); el = np.array((.53, -.02, .86)); P += arm((.245, 0, 1.18), el, hand, MUST, wrist=.12); a = np.array((.16, -.10, 1.0)); a /= np.linalg.norm(a); P += group(fist(a, el - hand, 1.0, flip=-1), hand)
    x = np.array((-1, 0, 0.)); x -= a * (a @ x); x /= np.linalg.norm(x); P += group(loose_arm(MUST), hand + a * .13, np.stack([x, np.cross(a, x), a], 1))
    return P


def make_crew():
    A = group(chief(), W(-.69, 0, -2.15), (0, 0, 13)); B = group(rookie(), W(.62, 0, -2.35), (0, 0, 14)); save("crew", A + B)


def worker():
    """holds the hose, leans back on the edge of his base. Returns parts, tip and end of the nozzle"""
    P, on = body(SLIM, MUST, NAVY); R = .245; H = []; P += buttons(on, (.86, .98, 1.10, 1.20), col="#d9d4c4"); h, f = head(R, SKIN); H.append(h); H += eyes(R, f, look=(0, .1)); H.append(ball(.045, 14, col="#e08a5c").at((0, -R - .01, -.1 * R)))
    for s in (-1, 1): H.append(ball(.055, 14, col=SKIN).at((s * R * .97, .02, 0)))
    H.append(decal(oval(0, -.5 * R, .13 * R, .12 * R), f, "#6a1712")); H += helmet(R, RED, shield="#f0c34a", mark=NAVY, crest=CREAM); H.append(ball(R * 1.03, 40, col="#7a4a22").at((0, .28 * R, .02 * R)))
    P += group(H, (0, 0, 1.66), (-8, 0, 0)); tip = np.array((.04, -.98, 1.27)); d = np.array((-.02, -1, .22)); d /= np.linalg.norm(d); N = group(nozzle(1.15), tip, aim(d)); P += N
    a, b = tip - d * .42, tip - d * .72
    for hand, sh, el, fl in ((a, (-.25, 0, 1.17), (-.40, -.22, .95), 1), (b, (.25, 0, 1.17), (.40, -.02, .90), 1)): el = np.array(el); P += arm(sh, el, hand, MUST); P += group(fist(d, el - hand, 1.0, flip=fl), hand)
    end = tip - d * .88; M = np.array(Euler((math.radians(-13), 0, 0)).to_matrix()); off = np.array((0, .26, 0))
    # lean back over the heel
    for p in P: p.v -= off; p.at((0, 0, 0), M); p.v += off
    return P, M @ (tip - off) + off, M @ (end - off) + off, M @ d


def sausage(L=.42, r=.055):
    n = [(0, 0, -.5 * L), (0, .02, -.3 * L), (0, .035, 0), (0, .02, .3 * L), (0, 0, .5 * L)]; s = sweep(n, lambda t: r * max(.05, 1 - (2 * abs(t - .5)) ** 6) ** .5, 16, 6, col="#8f3416", kind="gloss"); s.g = s.v.copy(); return [s] + [sweep([(-.035, -r * .72 + .03 + .0, z), (.0, -r * .98 + .03, z + .02), (.035, -r * .72 + .03, z + .04)], .007, 6, 3, col="#3a1208") for z in (-.12, -.02, .08)]


def toaster():
    """toasts a sausage at the fire. Bliss"""
    P, on = body(STOUT, TEAL, "#565c70"); R = .265; H = []; h, f = head(R, SKIN3); H.append(h); f2 = f
    for s in (-1, 1):
        H.append(decal(band([(s * .20 * R, .02 * R), (s * .36 * R, .13 * R), (s * .52 * R, .02 * R)], .020), f, INK, .003)); H.append(decal(oval(s * .58 * R, -.2 * R, .16 * R, .12 * R), f, "#b5523a")); H.append(ball(.055, 14, col=SKIN3).at((s * R * .97, .02, -.05 * R)))
    H.append(decal(band([(-.36 * R, -.30 * R), (-.18 * R, -.46 * R), (.05 * R, -.50 * R), (.25 * R, -.43 * R), (.38 * R, -.26 * R)], .022), f, "#3a120c", .003)); H.append(ball(.045, 14, col="#7b4526").at((0, -R - .01, -.08 * R)))
    H.append(ball(R * 1.03, 40, col="#2a1a14").at((0, .28 * R, .02 * R)))
    H += [ball(.105, 18, col="#2a1a14").at((0, R * 1.52, -.30 * R)), turn([(.05, 0), (.075, 0, .01), (.075, .03, .01), (.05, .03)], .01, 18, col=RED).at((0, R * 1.26, -.27 * R), (-90, 0, 0))]
    H += helmet(R, "#f0c34a", shield=CREAM, mark=RED, crest=RED); P += group(H, (0, 0, 1.45), (0, 0, 10))
    hand = np.array((-.36, -.44, .98)); el = np.array((-.52, -.10, .80)); P += arm((-.31, 0, 1.03), el, hand, TEAL); d = np.array((.18, -1, .30)); d /= np.linalg.norm(d); P += group(fist(d, el - hand, 1.0), hand)
    e = hand + d * 1.55; P.append(dowel(hand - d * .35, e, .026, col="#c98f4e", kind="raw")); P.append(ball(.045, 14, col=RED).at(hand - d * .37)); u = np.cross(d, (0, 0, 1)); u /= np.linalg.norm(u)
    P.append(sweep([e - u * .09 + d * .30, e - u * .09 + d * .08, e - d * .02, e + u * .09 + d * .08, e + u * .09 + d * .30], .013, 8, col="#cfcabb", kind="tin")); P += group(sausage(), e + d * .20, aim(u))
    hand = np.array((.44, -.30, .76)); el = np.array((.58, .02, .82)); P += arm((.31, 0, 1.03), el, hand, TEAL, wrist=.11); P += group(fist((0, .2, 1), el - hand, .95, flip=-1), hand)
    P.append(dowel(hand + np.array((0, 0, -.16)), hand + np.array((0, -.02, .16)), .05, .055, col=CREAM)) ; P.append(turn([(0, 0), (.02, 0), (.015, .07), (0, .07)], .004, 12, col=RED).at(hand + np.array((0, -.02, .16))))
    return P


def make_play():
    P, tip, end, d = worker(); yaw = 180 - 16; pos = W(-2.2, 0, -3.4); M = np.array(Euler((0, 0, math.radians(yaw))).to_matrix()); group(P, pos, M); tip, end, d = M @ tip + pos, M @ end + pos, M @ d; spots["nozzle"] = G(tip); spots["hose_end"] = G(end); print(spots)
    o = tw(OUTLET); u = tw((OUTLET[0] + 1, OUTLET[1], OUTLET[2])) - o  # from the truck, along the ground, with one loop too many
    h = [end + d * .05, end - d * .10, end - d * .35 - np.array((0, 0, .15)), W(-2.55, .22, -2.35), W(-3.0, .055, -1.7), W(-3.9, .055, -1.75), W(-4.2, .055, -2.6), W(-3.5, .055, -3.2), W(-3.0, .12, -2.6), W(-3.3, .15, -1.9), W(-4.3, .055, -2.05), W(-4.6, .055, -3.0), W(-4.1, .055, -4.6), W(-4.3, .055, -6.2), W(-4.2, .055, -7.6), o + u * .95 + (0, 0, .055 - o[2]), o + u * .55 + (0, 0, -.55), o + u * .22, o - u * .02]
    P.append(sweep(h, .055, 12, 6, col=CREAM, kind="cord"))
    B = group(toaster(), W(3.7, 0, -3.6), (0, 0, 180 + 20)); save("play", P + B)


def make_hands():
    """camera: Godot -Z is forward, so forward here is +Y"""
    tip = np.array((.32, .95, -.22)); aimp = np.array((0.03, 8.4, .1)); d = aimp - tip; d /= np.linalg.norm(d); s = .84; N = group(nozzle(s, .80), tip, aim(d)); P = N; spots["my_nozzle"] = [.32, -.22, -.95]
    a, b = tip - d * .33, tip - d * .525
    for hand, el, fl, th in ((a, np.array((-.02, .20, -.52)), 1, -222), (b, np.array((.84, .12, -.50)), 1, -178)):
        w = el - hand; w /= np.linalg.norm(w); sc = .64; P += group(fist(d, w, sc, flip=fl, seg=14, thumb=th), hand); L = np.linalg.norm(el - hand); k = .062
        P.append(dowel(hand + w * .07, hand + w * .17, .030, col=RAW, kind="raw", seg=24))
        P.append(turn([(0, .125), (.046, .125, .010), (.057, .145, .012), (.057, .17, .008), (.050, .175, 0), (.051, .21, 0), (.050, .215, 0), (.058, L, .01), (0, L)], .008, 36, cols=[(.173, MUST), (.212, SILV), (9, MUST)]).at(hand, aim(w)))
    end = tip - d * .80 * s; P.append(sweep([end + d * .03, end - d * .12, end - d * .28 + np.array((.03, 0, -.10)), end + np.array((.12, -.42-.0, -.55))], .040, 20, 8, col=CREAM, kind="cord")); save("hands", P, ground=False, dist=.35)


ALL = dict(crew=make_crew, play=make_play, hands=make_hands, **yard.ALL)
if __name__ == "__main__":
    f = OUT + "/spots.json"; spots.update(json.load(open(f)) if os.path.exists(f) else {})
    for n in sys.argv[1:] or ALL: RING[0] = .14; DETAIL[0] = dict(house=.75, green=.5, things=.62, room=.7).get(n, 1.0); ALL[n]()
    os.makedirs(OUT, exist_ok=True); json.dump(spots, open(f, "w"))
