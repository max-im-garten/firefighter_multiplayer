"""Builds the clay mockup. make.py [parts...]: chief rookie worker sausage hands truck shed house plants ground backdrop"""
import sys, time
import clay, people
try: import places
except ImportError: places = None
P = ["chief", "rookie", "worker", "sausage", "hands"]
Q = ["truck", "shed", "things", "house", "plants", "ground", "backdrop", "line"]
for w in sys.argv[1:] or P + Q:
    t = time.time(); (people if w in P else places).build(w); print(w, round(time.time() - t, 1), "s", flush=True)
