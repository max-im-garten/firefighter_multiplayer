"""Builds all voxel models: make.py [people|hands|truck|shed|house|trees|small|hills|hose ...]; no argument = everything"""
import json, math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.chdir(os.path.dirname(os.path.abspath(__file__)))
from vox import *
import people, props

A_POS = (-2.2, 0, -3.4); A_YAW = 164.0; A_TIP = (-0.02, -0.82, 1.08)  # tip in the figure's own Blender coords
B_POS = (3.4, 0, -3.8); B_YAW = 166.0
TARGET_A = (-1.0, 1.7, -11.0); TARGET_ME = (1.1, 1.0, -10.2)
CAM = ((1.1, 1.65, -0.6), (0.1, 1.95, -9.0))
MY_TIP = (0.32, -0.22, -0.95)  # camera coords, Godot


def to_world(local, pos, yaw):
    x, y, z = local[0], local[2], -local[1]  # Blender -> Godot
    a = math.radians(yaw)
    return np.array((pos[0] + x * math.cos(a) + z * math.sin(a), pos[1] + y, pos[2] - x * math.sin(a) + z * math.cos(a)))


def launch(frm, to):
    """direction of the water leaving the nozzle (same sum as tests/mockup.gd), world"""
    d = np.array(to) - frm; t = math.hypot(d[0], d[2]) / 13.0
    v = np.array((d[0] / t, (d[1] + 4.9 * t * t) / t, d[2] / t)); return v / np.linalg.norm(v)


tip_w = to_world(A_TIP, A_POS, A_YAW)
dw = launch(tip_w, TARGET_A)
a = math.radians(-A_YAW)
gx, gz = dw[0] * math.cos(a) + dw[2] * math.sin(a), -dw[0] * math.sin(a) + dw[2] * math.cos(a)
nozzle_a = dict(tip=A_TIP, dir=(gx, -gz, dw[1]))

# first person: camera basis
p, t = np.array(CAM[0]), np.array(CAM[1])
f = (t - p) / np.linalg.norm(t - p); r = np.cross(f, (0, 1, 0)); r /= np.linalg.norm(r); u = np.cross(r, f)
mine = p + r * MY_TIP[0] + u * MY_TIP[1] - f * MY_TIP[2]
dm = launch(mine, TARGET_ME)
d_cam = (dm @ r, dm @ u, -(dm @ f))  # Godot camera coords
hands_tip = (MY_TIP[0], -MY_TIP[2], MY_TIP[1]); hands_dir = (d_cam[0], -d_cam[2], d_cam[1])

B_w = np.array(B_POS)
hose_path = [to_world((0.0, -0.36, 1.0), A_POS, A_YAW), to_world((0.02, -0.1, 0.55), A_POS, A_YAW), to_world((0.05, 0.35, 0.09), A_POS, A_YAW),
             (-2.6, 0.06, -2.5), (-3.8, 0.06, -2.7), (-4.3, 0.06, -4.2), (-5.4, 0.06, -5.0), (-6.0, 0.3, -5.6), (-6.6, 0.95, -6.1)]

parts = dict(
    people=lambda: (people.make_crew(), people.make_play(nozzle_a)),
    hands=lambda: people.make_hands(hands_tip, hands_dir),
    truck=props.make_truck, shed=props.make_shed, house=props.make_house, trees=props.make_trees, small=props.make_small, hills=props.make_hills, garden=props.make_garden,
    hose=lambda: props.hose(hose_path))
os.makedirs("out", exist_ok=True)
json.dump(dict(a_pos=A_POS, a_yaw=A_YAW, b_pos=B_POS, b_yaw=B_YAW, nozzle=list(map(float, tip_w))), open("out/info.json", "w"))
for n in (sys.argv[1:] or parts):
    parts[n]()
