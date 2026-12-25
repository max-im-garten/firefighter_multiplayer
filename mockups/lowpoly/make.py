"""Builds all models:  python make.py [chars] [ground] [scene] [truck] [far]   (nothing = all)"""
import os, sys
os.chdir(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.getcwd())
import chars, land, truck

parts = sys.argv[1:] or ["chars", "ground", "scene", "truck", "far"]
for p in parts:
    {"chars": chars.make, "ground": land.ground, "scene": land.scene, "truck": truck.make, "far": land.far}[p]()
