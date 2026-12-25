"""Builds the clay models into assets/clay/. make.py [names]: without a name everything. Needs Blender as a Python module, see docs/CLAY.md"""
import sys, time
import gear, places
WHO = {gear: ["nozzle"], places: ["truck", "shed", "things", "house", "plants"]}
for w in sys.argv[1:] or [n for l in WHO.values() for n in l]:
    t = time.time(); [m for m, l in WHO.items() if w in l][0].build(w); print(w, round(time.time() - t, 1), "s", flush=True)
