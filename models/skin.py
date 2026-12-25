"""Bakes the surface of the clay into one picture that can be repeated (assets/clay/skin.png): thumb prints, lumps, scratches.
R, G = slope along u and v (0.5 is flat, 1 metre per metre at 0 and 1), B = height (dark in the grooves), A = distance to the next crack (for burnt clay)."""
import os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
N, SIZE = 1024, 0.8  # pixels, metres per repeat
rng = np.random.RandomState(4)
def cloud(s): g = gaussian_filter(rng.rand(N, N), s, mode="wrap"); return (g - g.mean()) / g.std()
h = cloud(34) * .0016 + cloud(12) * .00055 + cloud(3) * .00010
Y, X = np.mgrid[0:N, 0:N] / N
def near(cx, cy): return ((X - cx + .5) % 1 - .5) * SIZE, ((Y - cy + .5) % 1 - .5) * SIZE
spots = []
while len(spots) < 15:  # thumb prints, not on top of each other
    c = rng.rand(2)
    if all(np.hypot(*(((c - o + .5) % 1 - .5) * SIZE)) > .135 for o in spots): spots.append(c)
for k, (cx, cy) in enumerate(spots):
    x, y = near(cx, cy); a = rng.uniform(0, 6.28); u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)
    r = rng.uniform(.060, .085); u, v = u / r, v / r * .72; d = np.hypot(u, v)
    w = np.hypot((u - .05) * 1.4, (v - .2) * .68) + .07 * np.sin(u * 6 + k) * v + .03 * np.sin(v * 7)  # loops around a point above the middle
    m = np.clip((.98 - d) / .3, 0, 1); m = m * m * (3 - 2 * m) * rng.uniform(.55, 1)
    h += m * (.00055 * np.sin(w * r / .0088 * 6.283) - .0032) + .0011 * np.exp(-((d - 1.08) / .13) ** 2)
for k in range(26):  # scratches of the tools
    cx, cy = rng.rand(2); x, y = near(cx, cy); a = rng.uniform(0, 6.28); u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)
    l = rng.uniform(.03, .10); v = v + .12 * u * u / l; h -= .0008 * np.exp(-(v / .0022) ** 2) * np.clip(1 - (u / l) ** 2, 0, 1)
px = SIZE / N; gu = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px); gv = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * px)
p = rng.rand(46, 2); d1 = np.full((N, N), 9.); d2 = d1.copy(); wx, wy = cloud(16) * .010, cloud(16) * .010
for cx, cy in p:
    x, y = near(cx, cy); d = np.hypot(x + wx, y + wy); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
crack = np.clip((d2 - d1) / .05, 0, 1)
b = np.clip(.5 + h / .010, 0, 1)
im = np.stack([.5 + gu * .5, .5 + gv * .5, b, np.maximum(crack, 1 / 255)], -1); print("steepest", np.abs(gu).max(), "height", h.min(), h.max())
Image.fromarray((np.clip(im, 0, 1) * 255).round().astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "clay", "skin.png"), optimize=True)
