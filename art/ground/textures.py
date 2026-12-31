"""Hand-painted, seamlessly tiling ground textures in broad brush
strokes: grass in little fans, packed dirt and an autumn leaf-litter
forest floor. No fine grain: from the game's camera it only flickers. Painted with numpy (brush stamps with wrap-around), not
rendered, so every texture tiles perfectly. No bpy needed; run with the
Blender venv's python for numpy.

Output: game/assets/custom/ground_{grass,dirt,leaves}.png"""

import math
import os
import struct
import zlib

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "game", "assets", "custom")
PREVIEW_DIR = os.environ.get("ART_PREVIEW_DIR", os.path.join(ROOT, "build", "art_previews"))
SIZE = 1024


def rgb(*c):
    return np.array(c, dtype=np.float32)


def write_png(path, image):
    """image: HxWx3 (or 4, with alpha) float 0..1 (sRGB)."""
    data = (np.clip(image, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    h, w, channels = data.shape
    raw = b"".join(b"\x00" + data[y].tobytes() for y in range(h))

    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if channels == 4 else 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def tile_noise(rng, beta=3.0, size=SIZE, low_cut=1.0):
    """Periodic 1/f^beta noise in 0..1 (tiles by construction)."""
    white = rng.standard_normal((size, size))
    f = np.fft.fftfreq(size) * size
    fx, fy = np.meshgrid(f, f)
    radius = np.sqrt(fx * fx + fy * fy)
    radius[0, 0] = 1.0
    amp = 1.0 / np.power(np.maximum(radius, low_cut), beta / 2.0)
    amp[0, 0] = 0.0
    field = np.real(np.fft.ifft2(np.fft.fft2(white) * amp))
    field -= field.min()
    return (field / field.max()).astype(np.float32)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blend(canvas, x0, y0, colour, alpha):
    """Alpha-blends an hxw patch (colour hxwx3 or 3, alpha hxw) at (x0, y0), wrapping."""
    h, w = alpha.shape
    ys = (np.arange(h) + int(y0)) % canvas.shape[0]
    xs = (np.arange(w) + int(x0)) % canvas.shape[1]
    region = canvas[np.ix_(ys, xs)]
    a = alpha[..., None]
    canvas[np.ix_(ys, xs)] = region * (1.0 - a) + colour * a


def stroke(canvas, cx, cy, angle, length, width, base, tip, opacity=1.0, taper=0.85):
    """A tapered brush stroke from (cx, cy) toward angle, colour base->tip."""
    pad = int(math.ceil(width)) + 2
    dx, dy = math.cos(angle), math.sin(angle)
    ex, ey = cx + dx * length, cy + dy * length
    x0, x1 = int(math.floor(min(cx, ex))) - pad, int(math.ceil(max(cx, ex))) + pad
    y0, y1 = int(math.floor(min(cy, ey))) - pad, int(math.ceil(max(cy, ey))) + pad
    gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
    rx, ry = gx - cx, gy - cy
    t = np.clip((rx * dx + ry * dy) / length, 0.0, 1.0)
    px, py = rx - dx * t * length, ry - dy * t * length
    dist = np.sqrt(px * px + py * py)
    half = width * 0.5 * (1.0 - t * taper) + 0.35
    alpha = np.clip(half - dist + 0.5, 0.0, 1.0) * opacity
    colour = base[None, None, :] * (1.0 - t[..., None]) + tip[None, None, :] * t[..., None]
    blend(canvas, x0, y0, colour, alpha.astype(np.float32))


def blob(canvas, cx, cy, rx, ry, colour, opacity=1.0, softness=0.35, angle=0.0):
    """Soft ellipse."""
    r = max(rx, ry)
    x0, y0 = int(cx - r) - 2, int(cy - r) - 2
    size = int(2 * r) + 5
    gx, gy = np.meshgrid(np.arange(x0, x0 + size) + 0.5, np.arange(y0, y0 + size) + 0.5)
    ca, sa = math.cos(angle), math.sin(angle)
    lx = ((gx - cx) * ca + (gy - cy) * sa) / rx
    ly = (-(gx - cx) * sa + (gy - cy) * ca) / ry
    d = np.sqrt(lx * lx + ly * ly)
    alpha = np.clip((1.0 - d) / max(softness, 1e-3), 0.0, 1.0) * opacity
    col = np.broadcast_to(colour, (size, size, 3)).copy()
    blend(canvas, x0, y0, col, alpha.astype(np.float32))


def palette_lerp(stops, t):
    """stops: list of (t, colour). t: HxW array."""
    out = np.zeros(t.shape + (3,), dtype=np.float32)
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        k = np.clip((t - t0) / (t1 - t0), 0.0, 1.0)[..., None]
        inside = ((t >= t0) & (t <= t1))[..., None]
        out = np.where(inside, c0 * (1 - k) + c1 * k, out)
    out = np.where((t < stops[0][0])[..., None], stops[0][1], out)
    out = np.where((t > stops[-1][0])[..., None], stops[-1][1], out)
    return out


def norm(field, low=2, high=98):
    """Stretches a noise field to 0..1."""
    a, b = np.percentile(field, [low, high])
    return np.clip((field - a) / (b - a), 0, 1).astype(np.float32)


def pick(rng, mask):
    """A random spot, likelier where the mask is high."""
    while True:
        x, y = rng.uniform(0, SIZE, 2)
        if rng.random() < mask[int(y), int(x)]:
            return x, y


def tuft(canvas, height, rng, x, y, size, foot, tip, blades, spread, width, opacity):
    """A fan of short broad blades, darker at the foot. `height` rises with it."""
    ones = rgb(1, 1, 1)
    for k in rng.permutation(blades):
        side = k / (blades - 1) - 0.5
        angle = -math.pi / 2 + side * 2 * spread + rng.normal(0, 0.1)
        length = size * (1.0 - 0.6 * abs(side)) * rng.uniform(0.8, 1.15)
        shade = rng.uniform(0.95, 1.05)
        stroke(canvas, x + rng.normal(0, size * 0.08), y, angle, length, size * width, foot * shade, tip * shade,
               opacity=opacity, taper=1.0)
        stroke(height, x, y, angle, length, size * width, ones * 0.55, ones, opacity=opacity, taper=1.0)


def brushed(canvas, rng, count, spread, length, width, tones, opacity, bristles=1):
    """Broad sideways brush marks, each a tone off the colour it is laid
    on. With `bristles` a mark is a bundle of thin strokes."""
    for _ in range(count):
        x, y = rng.uniform(0, SIZE, 2)
        colour = canvas[int(y), int(x)] * rng.choice(tones)
        a, n = rng.normal(0, spread), rng.uniform(*length)
        for b in range(bristles):
            off = (b - (bristles - 1) / 2) * 5.0
            stroke(canvas, x - math.sin(a) * off + (rng.normal(0, 9) if bristles > 1 else 0), y + math.cos(a) * off, a,
                   n * rng.uniform(0.7, 1.1), rng.uniform(*width), colour * rng.uniform(0.97, 1.03), colour,
                   opacity=opacity, taper=0.65)


def grass(seed=41):
    """RGB, and in alpha how high the painted grass stands: the ground
    shader lets the high blades lap over the dirt."""
    rng = np.random.default_rng(seed)
    field, patch = norm(tile_noise(rng, 3.4)), norm(tile_noise(rng, 2.8, low_cut=4.0))
    canvas = palette_lerp([(0.0, rgb(0.37, 0.53, 0.155)), (0.45, rgb(0.46, 0.595, 0.17)), (1.0, rgb(0.57, 0.65, 0.195))], field)
    height = np.repeat((patch * 0.3 + 0.2)[..., None], 3, axis=2).astype(np.float32)
    brushed(canvas, rng, 1500, 0.35, (30, 80), (12, 24), (0.86, 0.93, 1.06, 1.12), 0.6)
    # Darker tufts in drifts: few and soft, so that who stands here stands out.
    hollow = smoothstep(0.66, 0.9, patch)
    for _ in range(250):
        x, y = pick(rng, hollow)
        tuft(canvas, height, rng, x, y, rng.uniform(20, 34), rgb(0.25, 0.42, 0.14), rgb(0.33, 0.51, 0.155), 5, 1.0, 0.36, 0.75)
    # All over: jagged little fans, a shade off the field.
    for _ in range(950):
        x, y = rng.uniform(0, SIZE, 2)
        colour = canvas[int(y), int(x)] * rng.choice([0.89, 0.93, 1.05, 1.09])
        tuft(canvas, height, rng, x, y, rng.uniform(13, 24), colour * 0.96, np.minimum(colour * 1.06, 1), 3, 0.7, 0.4, 0.8)
    # Sunlit fans beside the darker drifts.
    beside = smoothstep(0.45, 0.6, patch) * (1 - smoothstep(0.66, 0.84, patch)) + 0.05
    for _ in range(230):
        x, y = pick(rng, np.clip(beside, 0, 1))
        tuft(canvas, height, rng, x, y, rng.uniform(16, 26), rgb(0.52, 0.62, 0.17), rgb(0.73, 0.76, 0.26), 4, 0.8, 0.34, 0.8)
    return np.dstack([canvas, height[..., 0]])


def dirt(seed=43):
    rng = np.random.default_rng(seed)
    field = norm(tile_noise(rng, 3.2))
    canvas = palette_lerp([(0.0, rgb(0.74, 0.47, 0.22)), (0.4, rgb(0.84, 0.57, 0.28)), (1.0, rgb(0.92, 0.66, 0.35))], field)
    brushed(canvas, rng, 420, 0.22, (60, 140), (5, 8), (0.84, 0.91, 1.06, 1.12), 0.6, bristles=6)
    # Trodden flecks, in patches.
    trodden = smoothstep(0.55, 0.85, norm(tile_noise(rng, 2.6, low_cut=4.0)))
    for _ in range(420):
        x, y = pick(rng, trodden + 0.03)
        stroke(canvas, x, y, rng.normal(0, 0.3), rng.uniform(10, 30), rng.uniform(3, 6), rgb(0.70, 0.43, 0.2),
               rgb(0.74, 0.47, 0.22), opacity=0.6, taper=0.5)
    # A few flat stones: a plum shade, a side and a lit top.
    for _ in range(34):
        x, y = rng.uniform(0, SIZE, 2)
        r, a = rng.uniform(6, 15), rng.uniform(-0.4, 0.4)
        stone = rgb(0.66, 0.58, 0.52) * rng.uniform(0.88, 1.12)
        blob(canvas, x + r * 0.2, y + r * 0.4, r * 1.1, r * 0.75, rgb(0.33, 0.18, 0.12), opacity=0.6, angle=a, softness=0.35)
        blob(canvas, x, y, r, r * 0.64, stone * 0.8, angle=a, softness=0.12)
        blob(canvas, x - r * 0.08, y - r * 0.12, r * 0.8, r * 0.46, stone * 1.12, angle=a, softness=0.2)
    return canvas


def leaves(seed=37):
    """Fallen leaves, broad and few, in drifts on brushed forest soil."""
    rng = np.random.default_rng(seed)
    field, drift = norm(tile_noise(rng, 3.2)), norm(tile_noise(rng, 2.8, low_cut=3.0))
    canvas = palette_lerp([(0.0, rgb(0.33, 0.23, 0.13)), (0.5, rgb(0.42, 0.30, 0.15)), (1.0, rgb(0.50, 0.37, 0.18))], field)
    brushed(canvas, rng, 900, 0.4, (40, 100), (12, 24), (0.86, 0.94, 1.06, 1.12), 0.55)
    colours = [rgb(0.64, 0.36, 0.15), rgb(0.56, 0.28, 0.15), rgb(0.68, 0.49, 0.19), rgb(0.53, 0.35, 0.16), rgb(0.44, 0.41, 0.16)]
    for _ in range(420):
        x, y = pick(rng, smoothstep(0.3, 0.75, drift) + 0.06)
        size, angle = rng.uniform(16, 28), rng.uniform(0, math.tau)
        colour = colours[rng.integers(0, len(colours))] * rng.uniform(0.85, 1.05)
        blob(canvas, x + 2, y + size * 0.25, size, size * 0.5, rgb(0.22, 0.13, 0.10), opacity=0.5, angle=angle, softness=0.35)
        # Pointed at both ends, and lighter on the side to the light.
        dx, dy = math.cos(angle), math.sin(angle)
        for shade, off, wide in ((0.86, 0.12, 0.62), (1.07, -0.12, 0.42)):
            for end in (1, -1):
                stroke(canvas, x - dy * off * size, y + dx * off * size, angle if end > 0 else angle + math.pi, size,
                       size * wide, colour * shade, colour * shade, taper=1.0)
    return canvas


def build():
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    made = {}
    for name, fn in (("grass", grass), ("dirt", dirt), ("leaves", leaves)):
        image = fn()
        write_png(os.path.join(OUT_DIR, "ground_%s.png" % name), image)
        made[name] = image
        print("ground_%s.png" % name)
    # Preview: each texture tiled 2x2 so seams would show.
    row = np.concatenate([np.tile(made[n][::2, ::2, :3], (2, 2, 1)) for n in ("grass", "dirt", "leaves")], axis=1)
    write_png(os.path.join(PREVIEW_DIR, "ground_textures.png"), row)


if __name__ == "__main__":
    build()
