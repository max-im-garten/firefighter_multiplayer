"""Builds the models of the cartoon style. make.py [part ...]; without a part everything."""
import sys, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shape import *


def info(name, d):
    p = os.path.join(OUT, "places.json"); a = json.load(open(p)) if os.path.exists(p) else {}
    a[name] = {k: [float(x) for x in (v[0], v[2], -v[1])] for k, v in d.items()}; json.dump(a, open(p, "w"), indent=1)


def big_crew():
    from people import big
    o, _ = big(dict(name="crew", turn=6, tilt=-5, nod=6)); finish(o, "big_crew", ao=.35, lean=.27)
def big_play():
    from people import big
    o, i = big(dict(name="play", face="work", singed=False, lean=13, shift=-.02, stance=.22, feet={-1: (-.36, .24, 0), 1: (.36, -.24, 0)}, toes=16)); finish(o, "big_play", ao=.35, lean=.27); info("big_play", i)
def noodle_crew():
    from noodle import noodle
    o, _ = noodle(dict(name="crew", turn=-14, tilt=6, head=(.0, -.10, 1.94), look=(-.55, -1, -.15), helm=(-20, 8, .02, .02), knee={-1: (-.10, -.03, .52), 1: (.16, -.10, .53)}, feet={-1: (-.15, -.04, 0), 1: (.20, .02, 0)}, toes={-1: 18, 1: -10})); finish(o, "noodle_crew", ao=.35, lean=.27)
def noodle_play():
    from noodle import noodle
    o, i = noodle(dict(name="play", face="grin", turn=-14, head=(-.02, -.14, 1.92), look=(-.3, -1, -.1), helm=(-6, 6, 0, 0), knee={-1: (-.10, -.05, .52), 1: (.20, -.10, .53)}, feet={-1: (-.12, .02, 0), 1: (.26, -.10, 0)}, toes={-1: -10, 1: 30})); finish(o, "noodle_play", ao=.35, lean=.27); info("noodle_play", i)

def truck():
    from truck import truck
    finish(truck(), "truck", ao=.5, dist=.5, lean=.30)

def shed():
    from things import shed
    finish(shed(), "shed", ao=.6, dist=.7, lean=.33)
def houses():
    import things as t
    finish(t.house(), "house", ao=.6, dist=.8, lean=.24)
    for i, a in enumerate((dict(wall="#f2c9a0", roofc="#3a5f86", door="#3d9c98", shut="#e2a53a", H=3.0, W=2.4, D=2.2, RH=3.6, bend=-.7), dict(wall="#cfe3d2", roofc="#7a5a8c", door="#f0b93a", shut="#d9764e", H=4.6, W=2.2, D=2.2, RH=3.0, bend=.6))):
        new(); kit._mats.clear(); finish(t.house(detail=False, **a), "house%d" % (i + 2), ao=.5, dist=.8, lean=.13, far=.42)
    new(); kit._mats.clear(); finish(t.church(), "church", ao=.5, dist=1, lean=.4)
def plants():
    import things as t
    for n, f in (("tree", t.tree), ("tree2", lambda: t.tree(8)), ("cypress", t.cypress), ("bush", t.bush), ("tuft", t.tuft), ("flower", t.flower), ("sheep", t.sheep), ("cloud1", lambda: t.cloud(1)), ("cloud2", lambda: t.cloud(5))): new(); kit._mats.clear(); finish(f(), n, ao=0 if "cloud" in n or n in ("tuft", "flower") else .5, dist=.6, lean=0 if n in ("tuft", "flower") else .5 if "cloud" in n else .32)
def small():
    import things as t
    for n, f in (("hydrant", t.hydrant), ("lamp", t.lamp), ("fence", t.fence), ("mailbox", t.mailbox)): new(); kit._mats.clear(); finish(f(), n, ao=.5, dist=.3, lean=.24)
def hands():
    from things import hands
    finish(hands(), "hands", ao=.75, dist=.10, ground=False, lean=.45)
def land():
    import things as t
    T = Matrix.Translation((-7.6, 5.5, 0)) @ Matrix.Rotation(rad(35), 4, "Z")
    finish(t.ground([(0, 9, 3.3, 2.8, 0, 1), (-7.6, 5.5, 1.5, 3.1, 35, 1), (8.5, 20, 3.6, 3.0, 0, 1), (4.6, 1.6, .4, .4, 0, 0), (-2.2, 3.4, .55, .45, 0, 0), (3.7, 3.6, .45, .35, 0, 0)]), "ground", ao=0)
    new(); kit._mats.clear(); finish(t.hills(), "hills", ao=0)
    new(); kit._mats.clear(); pl = json.load(open(os.path.join(OUT, "places.json")))["big_play"]; M = Matrix.Translation((-2.2, 3.4, 0)) @ Matrix.Rotation(rad(172), 4, "Z"); g = lambda k: A((M @ Vector((pl[k][0], -pl[k][2], pl[k][1])))[:])
    b, tip = g("back"), g("tip"); d = unit(b - tip); v = A((T @ Vector((1.45, .72, .98)))[:]); n = A((T.to_3x3() @ Vector((1, 0, 0)))[:])
    pts = [b + d * .02, b + d * .20 + A([0, 0, -.03]), b + d * .42 + A([.05, -.05, -.38]), (*(b + d * .62)[:2] + A([.12, -.10]), .08), (-1.0, 1.9, .06), (-.6, 1.0, .06), (-1.5, .4, .06), (-2.9, .9, .06), (-3.3, 2.2, .06), (-4.4, 2.6, .06), (-4.7, 4.0, .06), (*(v + n * .9)[:2], .10), v + n * .42 + A([0, 0, -.28]), v + n * .14, v]
    finish(t.hose(pts), "hose", ao=0, lean=.5)


PARTS = {k: v for k, v in list(globals().items()) if callable(v) and getattr(v, "__module__", "") == "__main__" and k not in ("info",)}
if __name__ == "__main__":
    for p in sys.argv[1:] or PARTS: new(); kit._mats.clear(); PARTS[p]()
