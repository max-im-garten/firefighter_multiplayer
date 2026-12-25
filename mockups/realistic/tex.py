"""All pictures for the realistic look, made with numpy: out/tex/*.png
x_a.png = colour change (128 = no change), x_n.png = red/green: bumps, blue: roughness change (128 = none)"""
import numpy as np, os, sys, math
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "tex"); os.makedirs(OUT, exist_ok=True)
N = 1024
Y, X = np.mgrid[0:N, 0:N] / N


def nz(seed, lo=1, hi=200, beta=1.0, ax=1.0, ay=1.0, n=N):
    """seamless noise, mean 0, spread 1. lo..hi = waves per picture; ax, ay stretch it"""
    r = np.random.RandomState(seed); f = np.fft.fft2(r.normal(size=(n, n)))
    ky = np.fft.fftfreq(n)[:, None] * n * ay; kx = np.fft.fftfreq(n)[None] * n * ax; k = np.hypot(kx, ky) + 1e-6
    a = k ** -beta * (1 / (1 + (lo / k) ** 6)) * (1 / (1 + (k / hi) ** 6)); a[0, 0] = 0
    g = np.fft.ifft2(f * a).real; return (g - g.mean()) / g.std()


def cells(seed, count, n=N, metric=1.0):
    """seamless cells: distance to the nearest and second nearest point, and which cell"""
    from scipy.spatial import cKDTree
    r = np.random.RandomState(seed); m = int(math.sqrt(count)); g = np.stack(np.meshgrid(range(m), range(m)), -1).reshape(-1, 2)
    p = (g + r.rand(len(g), 2) * .95) / m; i = np.arange(len(p))
    q = np.concatenate([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)]); i = np.tile(i, 9)
    y, x = np.mgrid[0:n, 0:n] / n
    d, k = cKDTree(q * [1, metric]).query(np.stack([x, y * metric], -1).reshape(-1, 2), 2, workers=2)
    return (d[:, 0] * m).reshape(n, n), (d[:, 1] * m).reshape(n, n), i[k[:, 0]].reshape(n, n)


def norm01(a): return (a - a.min()) / (a.max() - a.min())
def sstep(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def warp(a, dx, dy):
    n = len(a); y, x = np.mgrid[0:n, 0:n]; return ndi.map_coordinates(a, [y + dy, x + dx], order=1, mode="grid-wrap")


def write(name, col, height, rough=None, bump=1.0):
    """height in pixels"""
    col = np.asarray(col, float)
    if col.ndim == 2: col = np.repeat(col[..., None], 3, 2)
    Image.fromarray((np.clip(col * .5, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}_a.png")
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * .5 * bump; gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * .5 * bump
    l = np.sqrt(gx * gx + gy * gy + 1); r = np.zeros_like(height) if rough is None else rough
    Image.fromarray((np.clip(np.stack([-gx / l * .5 + .5, -gy / l * .5 + .5, r * .5 + .5], -1), 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}_n.png")


def cloth():  # heavy crumpled fabric with a square rip-stop grid; one picture = 40 cm
    h = np.zeros((N, N)); r = np.random.RandomState(5); w1, w2 = nz(1, 1, 5, 1.5), nz(2, 1, 5, 1.5)
    for i in range(14):
        kx, ky = r.randint(-5, 6), r.randint(-5, 6)
        s = np.sin(2 * np.pi * (kx * X + ky * Y) + r.rand() * 7 + w1 * r.uniform(.6, 1.6) + w2 * r.uniform(-1.2, 1.2))
        h += (1 - np.abs(s)) ** 5 * sstep(-.2, 1.2, nz(20 + i, 1, 6, 1.0)) * r.uniform(.4, 1)
    h = ndi.gaussian_filter(h, 3, mode="wrap") * 13 + nz(3, 2, 14, 1.6) * 3.5
    g = np.maximum(np.abs(np.sin(np.pi * X * 64)) ** 30, np.abs(np.sin(np.pi * Y * 64)) ** 30); fine = nz(4, 60, 400, .3)
    write("cloth", 1 + .05 * nz(6, 1, 8, 1) + .05 * fine + .10 * g + .014 * np.clip(h - h.mean(), -4, 6), h + g * .5 + fine * .22, -.05 * g + .1 * nz(7, 1, 10, 1))


def leather():  # gloves, boots, rubber; one picture = 25 cm
    d, e, c = cells(1, 5000); wr = np.zeros((N, N)); w = nz(1, 1, 8, 1.4)
    for i in range(7):
        r = np.random.RandomState(i); s = np.sin(2 * np.pi * (r.randint(-7, 8) * X + r.randint(-7, 8) * Y) + w * 1.6); wr += (1 - np.abs(s)) ** 9 * sstep(0, 1, nz(40 + i, 1, 7))
    h = np.clip(e - d, 0, .5) * 3.2 - ndi.gaussian_filter(wr, 1.5, mode="wrap") * 5 + nz(3, 2, 20, 1.4) * 2
    write("leather", 1 + .13 * nz(8, 1, 40, 1) + .10 * np.clip(e - d, 0, .5) - .12 * wr + .10 * sstep(.8, 2, nz(9, 2, 60, .8)), h, .25 * nz(9, 1, 30, 1) - .2 * wr)


def wood():  # picture along x = 1 m of board, across y = 25 cm. Weathered silver-brown
    def grain(dy): pass
    y = Y * 1.0; dis = nz(1, 1, 3, 1.5, 1, .6) * .012 + nz(2, 1, 12, 1.4, .25, 2) * .004; r = np.random.RandomState(3); kn = np.zeros((N, N))
    for i in range(5):
        cx, cy = r.rand(2); dx = (X - cx + .5) % 1 - .5; dy = (Y - cy + .5) % 1 - .5; q = np.sqrt((dx * 2.2) ** 2 + dy ** 2); s = r.uniform(.03, .05)
        dis = dis + np.sign(dy) * np.minimum(np.abs(dy), s) * np.exp(-(q / s / 1.5) ** 2) * .85; kn = np.maximum(kn, sstep(s * .75, s * .35, q))
    v = (y - dis) % 1; ring = nz(5, 6, 200, .55, 1, 1)[:, 0]; ring = np.interp(v.ravel() * N, np.arange(N + 1), np.append(ring, ring[0])).reshape(N, N)
    fib = nz(6, 30, 500, .4, .02 * 12, 1); crack = sstep(1.35, 2.3, nz(7, 14, 200, .5, .05 * 6, 1)) * sstep(.1, 1.2, nz(8, 1, 6, 1, .5, 1))
    h = ring * 1.5 + fib * .9 - crack * 9 + kn * 1.5; tone = 1 + .16 * ring + .09 * fib - .75 * crack - .5 * kn + .10 * nz(9, 1, 5, 1.3, .3, 1)
    warmth = np.clip(nz(10, 1, 6, 1.2, .3, 1) * .5, -1, 1)[..., None]
    write("wood", tone[..., None] * (1 + warmth * np.array([.07, .0, -.09])), h, .1 * fib)


def char():  # burnt wood: square blocks with deep cracks; one picture = 60 cm
    wx, wy = nz(1, 1, 10, 1.3) * 10, nz(2, 1, 10, 1.3) * 10; d, e, c = cells(3, 520, metric=.72); g = warp(e - d, wx, wy); cr = sstep(.02, .26, g)
    r = np.random.RandomState(1).rand(600); lum = warp(r[c % 600], wx, wy); dome = np.sqrt(np.clip(g, 0, 1))
    ash = sstep(.9, 2.2, nz(5, 3, 40, 1)) * cr
    write("char", (.45 + .55 * cr) * (.75 + .5 * lum) + .9 * ash + .1 * nz(6, 20, 200, .5), dome * 7 + nz(7, 10, 200, .8) * 1.4 + nz(8, 2, 14, 1.2) * 3, -.45 * (1 - ash) * lum + .2)


def bark():  # one picture = 50 cm, cracks along y
    wx = nz(1, 1, 12, 1.3) * 14; a = nz(2, 5, 60, .9, 1, .22); a = warp(a, wx, wx * 0); r = np.abs(a); h = sstep(0, .75, r); f = nz(4, 20, 300, .6)
    write("bark", (.45 + .62 * h + .1 * f)[..., None] * (1 + (sstep(.3, 1.6, nz(6, 1, 9, 1.2)))[..., None] * np.array([-.1, .12, -.18])), h * 11 + f * 1.5)


def grunge():  # stains, streaks (along y), scratches, dust: red, green, blue, used as masks 0..1
    a = nz(1, 1, 60, 1.25); s = nz(2, 8, 300, .8, 1, .035); d = nz(3, 40, 480, .3)
    g = np.stack([norm01(np.clip(a, -2.2, 2.2)), norm01(np.clip(s * .8 + a * .3, -2, 2.4)), norm01(np.clip(d, -2, 3))], -1); Image.fromarray((g * 255).astype(np.uint8)).save(f"{OUT}/grunge.png")


def stones(name, seed, count, spread, base, gap, bump):
    H = np.zeros((N, N)); C = np.ones((N, N, 3)) * np.array(gap); rs = np.random.RandomState(seed)
    for k, (cnt, sc) in enumerate(((count * 5, .45), (count, 1.0))):
        d, e, c = cells(seed + k, cnt); w = nz(seed + 9 + k, 4, 40, 1) * 4; d, g = warp(d, w, w[::-1]), warp(e - d, w, w[::-1]); on = rs.rand(int(cnt) + 9)[c % int(cnt)] > (.1 if k == 0 else .45)
        m = sstep(.03, .10, g) * on; dome = np.sqrt(np.clip(g, 0, 1)) * sc; t = rs.normal(size=(cnt + 9, 3)) * np.array([spread * .35] * 3) + rs.normal(size=(cnt + 9, 1)) * spread
        col = (np.array(base) * (1 + t))[c % cnt] * (1 + .1 * nz(seed + 30 + k, 20, 300, .6))[..., None]; up = (dome + .35 * k > H) & (m > .02)
        C = np.where(up[..., None], C * (1 - m[..., None]) + col * m[..., None], C); H = np.where(up, np.maximum(H, (dome + .35 * k) * m), H)
    write(name, C, H * bump + nz(seed + 50, 30, 300, .6) * .6, -.1 * H)


def soil():  # wet mud with prints; one picture = 1.5 m
    a = nz(1, 1, 30, 1.35); b = nz(2, 12, 200, .9); d, e, c = cells(8, 900)
    st = sstep(.05, .2, e - d) * (np.random.RandomState(2).rand(1000)[c] > .82) * np.sqrt(np.clip(e - d, 0, 1))
    write("soil", (1 + .16 * a + .13 * b)[..., None] * np.array([1, 1, 1]) + st[..., None] * .5, a * 7 + b * 2.4 + st * 9, -.35 * sstep(.3, -1.2, a) + .1 * b)


def lawn():  # ground below the grass: moss, dry blades; one picture = 1.2 m
    im = Image.new("RGB", (N, N), (70, 74, 34)); dr = ImageDraw.Draw(im); r = np.random.RandomState(1)
    for i in range(26000):
        x, y = r.rand(2) * N; a = r.rand() * 6.3; l = r.uniform(12, 46); t = i / 26000; dry = r.rand() < .16
        c = np.array((150, 134, 78) if dry else (66 + r.randint(40), 92 + r.randint(44), 30 + r.randint(20))) * (.35 + .75 * t) * r.uniform(.8, 1.15)
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -50 < x + ox < N + 50 and -50 < y + oy < N + 50: dr.line([x + ox, y + oy, x + ox + l * math.cos(a), y + oy + l * math.sin(a)], fill=tuple(int(q) for q in c), width=r.randint(1, 4))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(.6)), float) / 255; lum = a.mean(2); write("lawn", (a ** 2.2) / (a ** 2.2).mean((0, 1)) * 1.0, ndi.gaussian_filter(lum, 1) * 22 + nz(3, 1, 10, 1.3) * 3)


def plaster():  # one picture = 1 m
    d, e, c = cells(4, 9000); h = np.clip(.8 - d, 0, 1) * 3 + nz(1, 30, 300, .5) * .7
    write("plaster", 1 + .05 * nz(2, 1, 20, 1.2) + .05 * (h - h.mean()), h)


def metal():  # sheet metal: nearly flat, a few dents, fine scratches; one picture = 1 m
    s = np.zeros((N, N)); im = Image.new("L", (N * 2, N * 2)); dr = ImageDraw.Draw(im); r = np.random.RandomState(2)
    for i in range(260): x, y = r.rand(2) * N * 2; a = r.normal() * .5 + r.randint(2) * 1.57; l = r.exponential(90); dr.line([x, y, x + l * math.cos(a), y + l * math.sin(a)], fill=r.randint(40, 200))
    s = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    write("metal", 1 + .03 * nz(1, 1, 40, 1) + .3 * s, nz(3, 1, 5, 1.6) * 2.0 - s * 1.0, .18 * nz(4, 1, 30, 1.1) + .4 * s)


def rust():
    a = nz(1, 1, 60, 1.2); b = nz(2, 20, 300, .6); m = sstep(-.7, .7, a)[..., None]
    write("rust", m * np.array([1.0, .52, .30]) * (.75 + .16 * b)[..., None] + (1 - m) * np.array([1.05, 1.05, 1.06]), (sstep(-.6, .7, a)) * 3 + b * m[..., 0] * 1.6, .7 * (m[..., 0] - .5))


def tiles():  # clay roof tiles are real geometry, this is their dirt and moss; one picture = 1.5 m
    a = nz(1, 1, 60, 1.2); m = sstep(.6, 1.7, a)[..., None]
    write("tiles", (1 + .13 * nz(2, 2, 200, .8))[..., None] * (1 - m) + m * np.array([.42, .62, .35]), nz(3, 10, 300, .8) + m[..., 0] * 3)


def _leaf(dr, x, y, a, l, w, c, S):
    pts, tip = [], []
    for t in np.linspace(0, 1, 9): b = math.sin(math.pi * t ** .75) * w * (1 + .12 * (int(t * 8) % 2)); pts.append((t * l, b)); tip.append((t * l, -b))
    ca, sa = math.cos(a), math.sin(a); f = lambda p: ((x + p[0] * ca - p[1] * sa) * S, (y + p[0] * sa + p[1] * ca) * S)
    k = [int(q) for q in c]; dk = tuple(int(q * .80) for q in c)
    dr.polygon([f(p) for p in pts] + [f((0, 0))], fill=tuple(k)); dr.polygon([f(p) for p in tip] + [f((0, 0))], fill=dk)
    dr.line([f((0, 0)), f((l, 0))], fill=tuple(int(min(255, q * 1.25)) for q in c), width=max(1, S * 2))
    for t in (.25, .42, .6):
        for s in (1, -1): dr.line([f((t * l, 0)), f((t * l + l * .16, s * w * .75))], fill=tuple(int(q * 1.1) for q in c), width=S)


def fill_edges(a):  # colour also where the picture is see-through, so that small mip levels stay green
    m = a[..., 3] > 10; i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); a[..., :3] = a[i[0], i[1], :3]; return a


def leaves():  # a twig with leaves, 2 x 2 different ones. The twig starts at the bottom middle
    r = np.random.RandomState(4); S = 2; n = 512; big = Image.new("RGBA", (N, N))
    for q in range(4):
        im = Image.new("RGBA", (n * S, n * S), (0, 0, 0, 0)); dr = ImageDraw.Draw(im); ends = []
        def twig(x, y, a, l, w):
            for i in range(9):
                x2, y2 = x + math.cos(a) * l / 9, y + math.sin(a) * l / 9; dr.line([x * S, y * S, x2 * S, y2 * S], fill=(84, 66, 44, 255), width=max(2, int(w * S * (1 - i / 11)))); x, y = x2, y2; a += r.normal() * .09
                if i > 0: ends.append((x, y, a))
                if w > 4 and i in (1, 2, 3, 4, 5, 6, 7): twig(x, y, a + (1 if i % 2 else -1) * r.uniform(.6, 1.0), l * (.56 - .03 * i), 3)
        twig(n / 2, n - 4, -math.pi / 2 + r.normal() * .1, n * .78, 6); r.shuffle(ends)
        for i, (x, y, a) in enumerate(ends):
            for s in (-1, 1, -1, 1):
                t = .62 + .55 * i / len(ends); c = np.array((96, 134, 46)) * t * r.uniform(.85, 1.15) + (r.uniform(0, 26), 0, 0); L = r.uniform(34, 54)
                _leaf(dr, x, y, a + s * r.uniform(.35, 1.2), L, L * .27, np.clip(c, 0, 255), S)
        big.paste(im.resize((n, n), Image.LANCZOS), ((q % 2) * n, (q // 2) * n))
    Image.fromarray(fill_edges(np.array(big))).save(f"{OUT}/leaves.png")


def grass():  # 2048 x 512: two pieces of cut lawn (seamless to the sides), two tufts of high grass
    r = np.random.RandomState(6); S = 2; W, H = 2048, 512; im = Image.new("RGBA", (W * S, H * S))
    for q in range(4):
        t_ = Image.new("RGBA", (512 * S, H * S)); dr = ImageDraw.Draw(t_); lawn = q < 2; m = 260 if lawn else 130
        for i in range(m):
            t = i / m
            if lawn: x = 256 + np.clip(r.normal() * 105, -215, 215); e = abs(x - 256) / 256; l = r.uniform(.25, .85) * H * (1 - .75 * e ** 1.5); a = (x - 256) / 256 * .55 + r.normal() * .22; bend = r.normal() * .8; w = r.uniform(4, 8)
            else: x = 256 + r.normal() * 85; l = r.uniform(.35, .97) * H * (1 - .35 * abs(x - 256) / 256); a = (x - 256) / 256 * .45 + r.normal() * .16; bend = r.normal() * .5 + a; w = r.uniform(4, 8)
            dry = r.rand() < .12; c = np.array((158, 146, 96) if dry else (88 + r.randint(36), 108 + r.randint(34), 36 + r.randint(22))) * (.55 + .5 * t); L, R = [], []; y = H; k = 14
            for j in range(k + 1):
                f = j / k; ww = w * (1 - f ** 1.8) * .5 + .3; L.append((x - ww, y)); R.append((x + ww, y)); an = a + bend * f * f; x += math.sin(an) * l / k; y -= math.cos(an) * l / k
            for o in (0,):
                for j in range(k): f = j / k; cc = tuple(int(min(255, v * (.42 + .68 * f ** .7))) for v in c) + (255,); dr.polygon([((p[0] + o) * S, p[1] * S) for p in (L[j], L[j + 1], R[j + 1], R[j])], fill=cc)
        im.paste(t_, (q * 512 * S, 0))
    Image.fromarray(fill_edges(np.array(im.resize((W, H), Image.LANCZOS)))).save(f"{OUT}/grass.png")


def sky():  # the whole sky as 32 bit numbers: 2048 x 1024 x rgb. Broken clouds, haze and a line of far woods. The sun is at Godot yaw 35 / pitch 32
    W, H = 2048, 1024; v, u = np.mgrid[0:H, 0:W]; u = (u + .5) / W; v = (v + .5) / H; th = v * np.pi; ph = u * 2 * np.pi
    d = np.stack([-np.sin(ph) * np.sin(th), np.cos(th), np.cos(ph) * np.sin(th)], -1)  # see sky.gdshader
    d = np.stack([np.sin(ph) * np.sin(th), np.cos(th), -np.cos(ph) * np.sin(th)], -1)
    yaw, pit = math.radians(SUN[0]), math.radians(SUN[1]); s = np.array([math.sin(yaw) * math.cos(pit), math.sin(pit), math.cos(yaw) * math.cos(pit)]); mu = np.clip(d @ s, -1, 1); up = np.clip(d[..., 1], 0, 1)
    zen, hor = np.array([.27, .42, .66]), np.array([.80, .86, .92]); g = (1 - up) ** 3.2; base = zen * (1 - g[..., None]) + hor * g[..., None]
    base = base + np.array([1, .82, .60]) * (.30 * np.clip(mu, 0, 1) ** 6 + .45 * np.clip(mu, 0, 1) ** 90)[..., None]
    n1 = nz(11, 2, 400, 1.55, n=2048); n2 = nz(12, 2, 400, 1.6, n=2048)
    def smp(n, sc, o=(0, 0)): k = np.maximum(d[..., 1], .02) + .10; return ndi.map_coordinates(n, [(d[..., 2] / k * sc + o[0]) * 2048 % 2048, (d[..., 0] / k * sc + o[1]) * 2048 % 2048], order=1, mode="grid-wrap")
    c = smp(n1, .085); cs = smp(n1, .085, (s[2] * .012, s[0] * .012)); thin = smp(n2, .05, (.3, .1)); D = sstep(-.35, .95, c + .25 * thin); lit = np.clip(.62 + (c - cs) * 1.1, 0, 1.25)
    shade = np.array([.50, .55, .64]); light = np.array([1.12, 1.06, .97]); cc = shade + (light - shade) * (lit * (1 - .55 * sstep(.6, 2.2, c)))[..., None]; cc = cc + np.array([1, .85, .65]) * (np.clip(mu, 0, 1) ** 8 * .3)[..., None]
    f = (D * .93 * sstep(.0, .16, d[..., 1]))[..., None]; col = base * (1 - f) + cc * f; hz = sstep(.22, .0, d[..., 1])[..., None]; col = col * (1 - hz * .75) + np.array([.80, .82, .84]) * hz * .75
    # far woods and hills, only seen in reflections and at the very end of the world
    sil = np.interp(u[0] * 512, np.arange(513), np.append(*(lambda q: (q, q[:1]))(nz(21, 1, 120, 1.0, n=512)[0]))) ; h = .034 + .008 * sil; trees = sstep(h + .004, h - .004, d[..., 1])[..., None]; col = col * (1 - trees) + np.array([.17, .20, .15]) * trees
    gr = sstep(.004, -.03, d[..., 1])[..., None]; col = col * (1 - gr) + np.array([.24, .26, .13]) * gr
    np.concatenate([col, np.ones((H, W, 1))], -1).astype(np.float16).tofile(f"{OUT}/sky.f16")
    Image.fromarray((np.clip(col, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save("/tmp/claude-0/s/105690473163/scratchpad/sky.png")


def ground():
    """map of the yard, 64 x 64 m around the middle. red: gravel, green: mud, blue: water, alpha: burnt"""
    n = 1024; z, x = np.mgrid[0:n, 0:n] / n * 64 - 32; w = nz(1, 2, 90, 1.2); w2 = nz(2, 4, 200, .9)
    def way(pts, half, soft=.35):
        d = np.full((n, n), 99.)
        for (ax, az), (bx, bz) in zip(pts, pts[1:]): t = np.clip(((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1); d = np.minimum(d, np.hypot(x - ax - t * (bx - ax), z - az - t * (bz - az)))
        return d
    k = np.array([.574, .819]); c = np.array([-7.3, -6.6]); A, B = c - k * 40, c + k * 40; dl = way([A, B], 1); lane = sstep(2.2, 1.7, dl + w * .22 + w2 * .10); side = (x - c[0]) * k[1] - (z - c[1]) * k[0]
    path = sstep(.75, .5, way([(8.4, -20.5), (7.6, -16), (5.2, -12), (4.6, -7.5), (3.2, -4.8), (1.5, -4.2)], 1) + w * .10 + w2 * .06); fore = sstep(1.25, .75, np.hypot((x - .0) / 3.7, (z + 4.7) / 2.3) + w * .13 + w2 * .06)
    ruts = np.maximum(sstep(.30, .12, np.abs(np.abs(side) - .98) + w2 * .05) * lane, 0); trk = np.zeros((n, n))
    for o in (-.95, .95): trk = np.maximum(trk, sstep(.24, .12, way([(-4.4 + o * .6, -2.6 - o * .5), (-2.0 + o * .3, -.6 - o), (1.5, .6 - o), (6, 1.6 - o), (14, 2.0 - o)], 1) + w2 * .05))
    mud = np.maximum.reduce([fore, trk * .95, ruts * .5, sstep(.7, .2, np.maximum(np.abs(x) - 3.2, np.abs(z + 9) - 2.7) + w * .15) * .9]); pud = nz(5, 5, 60, 1.3); wet = sstep(.35, .75, pud + 1.1 * sstep(1.3, .2, np.hypot((x + .3) / 2.9, (z + 4.9) / 1.6)) - .55) * mud; wet = np.maximum(wet, sstep(.7, 1.0, nz(6, 6, 60, 1.2)) * ruts); wet = np.maximum(wet, sstep(.9, .55, np.hypot(x - 4.75, (z + 1.35) * 1.2) + w2 * .07))
    burnt = sstep(1.9, .1, np.maximum(np.maximum(x - 3.0, -x - .5), np.maximum(-z - 11.5, z + 6.8)) + w * .3)
    Image.fromarray((np.clip(np.stack([np.maximum(lane, path), mud, wet, burnt], -1), 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/ground.png")


def far():  # four trees from far away, side by side, for the woods at the horizon
    tw = Image.open(f"{OUT}/leaves.png"); r = np.random.RandomState(8); im = Image.new("RGBA", (2048, 512))
    for q in range(4):
        t = Image.new("RGBA", (512, 512)); dr = ImageDraw.Draw(t); dr.polygon([(248, 512), (264, 512), (259, 250), (253, 250)], fill=(58, 50, 40, 255)); hgt = (430, 470, 380, 450)[q]; wd = (185, 140, 200, 165)[q]; items = []
        blobs = [(256 + r.normal() * wd * .45, 512 - hgt * r.uniform(.35, .84), r.uniform(.30, .50) * wd) for _ in range(9)]
        for i in range(620):
            b = blobs[r.randint(9)]; a = r.rand() * 6.28; d = math.sqrt(r.rand()) * b[2]; x, y = b[0] + math.cos(a) * d, b[1] + math.sin(a) * d * .8; l = .52 + .50 * (-(y - b[1]) / b[2] * .6 + (x - b[0]) / b[2] * .35) + .25 * (1 - (y - 512 + hgt) / hgt); items.append((r.rand() + l * .6, x, y, np.clip(l, .28, 1.25)))
        for _, x, y, l in sorted(items):
            k = r.randint(4); a = tw.crop(((k % 2) * 512, (k // 2) * 512, (k % 2) * 512 + 512, (k // 2) * 512 + 512)).resize((74, 74), Image.BILINEAR).rotate(r.rand() * 360); g = np.array(a, float); g[..., :3] *= l * np.array([.80, .82, .80]); a = Image.fromarray(np.clip(g, 0, 255).astype(np.uint8)); t.alpha_composite(a, (int(np.clip(x - 37, 0, 437)), int(np.clip(y - 37, 0, 437))))
        im.paste(t, (q * 512, 0))
    Image.fromarray(fill_edges(np.array(im))).save(f"{OUT}/far.png")


SUN = (38, 30)  # where the light comes from: yaw to the right of the camera, height above the horizon
if __name__ == "__main__":
    todo = sys.argv[1:] or ["cloth", "leather", "wood", "char", "bark", "grunge", "gravel", "asphalt", "soil", "lawn", "plaster", "metal", "rust", "tiles", "leaves", "grass", "ground", "far", "sky"]
    for t in todo:
        if t == "gravel": stones("gravel", 3, 1500, .16, (1.05, 1.0, .93), (.38, .34, .28), 9)
        elif t == "asphalt": stones("asphalt", 7, 9000, .20, (1.05, 1.03, 1.0), (.75, .75, .76), 4)
        else: globals()[t]()
        print("texture", t, flush=True)
