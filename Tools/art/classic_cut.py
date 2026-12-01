"""Cuts the Classic style's console art from Tyler's paintings.

    python3 Tools/art/classic_cut.py [Media/Textures]

For each wall (stone with gold trim, timber bound in iron), from
Tools/art/source/:
  classic-<wall>.png       the wall, already tiling -> Classic<Wall>.tga,
                           cut to whole courses or planks, brought down to
                           the tile's size and darkened so the console's
                           words read on it (Leather's hide is about as dark)
  classic-<wall>-arch.png  the arch over the portrait with its trim line,
                           on a clear ground -> Classic<Wall>Arch.tga
                           (512x512) and the line alone as the strip along
                           the console's top, Classic<Wall>Edge.tga (16x64)
  classic-<wall>-post.png  (where painted) the small block that stands on
                           the wall at each end of the console ->
                           Classic<Wall>Post.tga (128x128, the block filling
                           the width, standing on the bottom edge; the right
                           end mirrors it), darkened with the wall
The arch is scaled so its opening is OPENING texels in radius (the
portrait's size, as Leather's ring) and laid on ConsoleMedallion.tga's
rows with its trim line on row LINE, so the strip (ConsoleEdge.tga's rows)
carries the line on to the screen's edges. The trim is as painted: it takes
no theme colour. Prints each arch's centre row for Console.lua
(CLASSIC_FILES centre). Textures need a full game restart to load.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "Media/Textures"
SOURCE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "source")

ARCH_W, ARCH_H = 512, 512
OPENING = 100       # the opening's radius in texels
LINE = 263.5        # the trim line's centre row in the arch texture
EDGE_TOP = 221      # the arch row that is the edge strip's row 0
EDGE_W, EDGE_H = 16, 64

WALLS = {
    # rows: the painting's rows kept (whole courses, joint to joint).
    # line: the arch painting's trim line's rows; clean: a column of the
    # line with no rivet on it.
    # Dark and sober: a fortress at dusk, not a sunlit castle.
    # The second wall (dark, weathered, varied blocks), four courses to the
    # tile, so three stand in the console's height.
    "stone": dict(rows=(0, 1254), size=(256, 256), level=38, contrast=0.9, colour=0.9,
                  line=(436, 451), clean=120),
    # Four planks of the painting's seven and a half, and only the stretch
    # between its iron bands (cols), laid out and back so it wraps: in game
    # the bands and their rivets ran under the console's words and bars.
    # Darker and a little greyer than painted, for the same reason.
    "timber": dict(rows=(117, 590), cols=(490, 1285), mirror=True, size=(1024, 256),
                   level=33, contrast=0.85, colour=0.8,
                   line=(470, 497), clean=170),
    # Basalt: dark blue-grey slabs with a steel line; its medallion is a
    # rim alone (classic-basalt-ring.png) and its edge a drawn steel line,
    # so it has no arch painting. The whole painting tiles: six courses of
    # slabs to the tile, two and a half in the console's height.
    "basalt": dict(rows=(0, 1254), size=(512, 512), level=40, contrast=1.8, colour=1.0, grit=5, rim=True),
}


def save(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".tga"), compression=None)


def tile(wall, spec):
    im = Image.open(os.path.join(SOURCE, "classic-" + wall + ".png")).convert("RGB")
    w, h = spec["size"]
    left, right = spec.get("cols", (0, im.width))
    half = w // 2 if spec.get("mirror") else w
    im = im.crop((left, spec["rows"][0], right, spec["rows"][1])).resize((half, h), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    if spec.get("mirror"):
        a = np.concatenate([a, a[:, ::-1]], 1)
    mean = a.mean()
    a = (a - mean) * spec["contrast"] * (spec["level"] / mean) + spec["level"]
    if "colour" in spec:
        grey = a.mean(2, keepdims=True)
        a = grey + (a - grey) * spec["colour"]
    if spec.get("grit"):
        # Fine grain, blurred a touch with wrap-round so the tile stays seamless.
        noise = np.random.default_rng(7).normal(0, 1, (h, w))
        noise = (noise * 2 + np.roll(noise, 1, 0) + np.roll(noise, -1, 0) + np.roll(noise, 1, 1) + np.roll(noise, -1, 1)) / 6
        a = a + noise[..., None] * spec["grit"] * 2.4
    return np.concatenate([a, np.full((h, w, 1), 255.0)], 2)


def fit_opening(rgba, line):
    """The opening's circle: the clear or dark run through the painting's
    middle on each row, fitted. The ring isn't always the same width all
    round, so the portrait is centred on the opening, not the ring."""
    lum = rgba[..., :3].max(2)
    hole = (rgba[..., 3] < 128) | (lum < 30)
    mid = rgba.shape[1] // 2
    width = rgba.shape[1]
    pts = []
    for y in range(rgba.shape[0]):
        row = hole[y]
        if not row[mid]:
            continue
        left = right = mid
        while left > 0 and row[left - 1]:
            left -= 1
        while right < width - 1 and row[right + 1]:
            right += 1
        # Rows outside the ring run to the painting's edges.
        if left > width * 0.15 and right < width * 0.85 and right - left > 40:
            pts += [(left, y), (right, y)]
    p = np.array(pts, float)
    a = np.c_[2 * p[:, 0], 2 * p[:, 1], np.ones(len(p))]
    cx, cy, c = np.linalg.lstsq(a, (p ** 2).sum(1), rcond=None)[0]
    radius = np.sqrt(c + cx * cx + cy * cy)
    # Fit again on the points near the circle (stray runs fall away).
    keep = np.abs(np.hypot(p[:, 0] - cx, p[:, 1] - cy) - radius) < 6
    p = p[keep]
    a = np.c_[2 * p[:, 0], 2 * p[:, 1], np.ones(len(p))]
    cx, cy, c = np.linalg.lstsq(a, (p ** 2).sum(1), rcond=None)[0]
    return cx, cy, np.sqrt(c + cx * cx + cy * cy)


def arch(wall, spec):
    im = Image.open(os.path.join(SOURCE, "classic-" + wall + "-arch.png")).convert("RGBA")
    # The cut-out left a bright fringe on the painting's outline: pull the
    # outline in a pixel and soften it.
    r, g, b, alpha = im.split()
    alpha = alpha.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    im = Image.merge("RGBA", (r, g, b, alpha))
    line = (spec["line"][0] + spec["line"][1]) / 2
    cx, cy, opening = fit_opening(np.asarray(im).astype(float), line)
    scale = OPENING / opening
    # Premultiplied, so the clear ground's colour doesn't bleed in as it shrinks.
    a = np.asarray(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    pm = Image.fromarray(a.astype(np.uint8), "RGBA")
    centre_row = LINE - (line - cy) * scale
    # The painting's corner that lands on the canvas's corner.
    ox = cx - (ARCH_W / 2 - 0.5) / scale
    oy = cy - centre_row / scale
    small = pm.resize((round(pm.width * scale), round(pm.height * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (ARCH_W, ARCH_H))
    canvas.paste(small, (round(-ox * scale), round(-oy * scale)))
    c = np.asarray(canvas).astype(float)
    al = c[..., 3:]
    c[..., :3] = np.where(al > 0, c[..., :3] * 255 / np.maximum(al, 1), 0) * ARCH_SHADE[wall]
    # The opening is backed dark where the painting left it clear, so the
    # world never shows round the portrait.
    yy, xx = np.mgrid[0:ARCH_H, 0:ARCH_W]
    hole = np.clip(OPENING + 4 - np.hypot(xx - (ARCH_W / 2 - 0.5), yy - centre_row), 0, 1) * 255
    back = np.array([12.0, 11.0, 10.0])
    al = c[..., 3]
    merged = np.maximum(al, hole)
    under = (1 - al / 255)[..., None]
    c[..., :3] = c[..., :3] * (1 - under) + back * under
    c[..., :3] = np.where((merged > 0)[..., None], c[..., :3], 0)
    c[..., 3] = merged
    # The strip: the line's rows at a clean column, the same all along.
    col = np.asarray(small).astype(float)
    sx = round(spec["clean"] * scale)
    top = EDGE_TOP - round(-oy * scale)
    strip = np.zeros((EDGE_H, 4))
    rows = col[max(top, 0):top + EDGE_H, sx - 2:sx + 3].mean(1)
    strip[:len(rows)] = rows
    sa = strip[:, 3:]
    strip[:, :3] = np.where(sa > 0, strip[:, :3] * 255 / np.maximum(sa, 1), 0)
    edge = np.repeat(strip[:, None, :], EDGE_W, 1)
    # A soft shadow under the line onto the wall.
    lit = np.where(edge[:, 0, 3] > 128)[0]
    foot = lit.max() + 1
    for i in range(6):
        if foot + i < EDGE_H:
            edge[foot + i, :, 3] = np.maximum(edge[foot + i, :, 3], 110 * (1 - i / 6))
    print("%s: opening radius %.1f at (%.1f, %.1f)" % (wall, opening, cx, cy))
    return c, edge, centre_row


POST = 128
# The arch's stone against the wall: the stone arch was painted in daylight.
ARCH_SHADE = {"stone": 0.42, "timber": 1.0}
# The block's light against its darkened wall.
POST_SHADE = {"stone": 0.45, "timber": 0.85}


def post(wall):
    path = os.path.join(SOURCE, "classic-" + wall + "-post.png")
    if not os.path.exists(path):
        return None
    im = Image.open(path).convert("RGBA")
    r, g, b, alpha = im.split()
    alpha = alpha.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    box = alpha.point(lambda v: 255 if v > 128 else 0).getbbox()
    a = np.asarray(Image.merge("RGBA", (r, g, b, alpha)).crop(box)).astype(float)
    a[..., :3] *= POST_SHADE[wall] * a[..., 3:] / 255
    pm = Image.fromarray(a.astype(np.uint8), "RGBA")
    scale = POST / max(pm.width, pm.height)
    small = pm.resize((round(pm.width * scale), round(pm.height * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (POST, POST))
    canvas.paste(small, ((POST - small.width) // 2, POST - small.height))
    c = np.asarray(canvas).astype(float)
    al = c[..., 3:]
    c[..., :3] = np.where(al > 0, c[..., :3] * 255 / np.maximum(al, 1), 0)
    print("%s: post %dx%d of %d" % (wall, small.width, small.height, POST))
    return c


COURSE_W, COURSE_H = 256, 16


def course(wall_tile):
    """The moulding that runs under the trim line (the cornice) and along
    the console's foot (the plinth): the wall's own colour, a step lighter
    as if it stood proud, a lit top edge and a shadow thrown beneath."""
    body = wall_tile[40:40 + COURSE_H, :COURSE_W, :3]
    # The wall's grain without its joints.
    flat = body.mean((0, 1)) + (body - body.mean(1, keepdims=True)) * 0.5
    a = np.concatenate([flat * 1.05 + 2, np.full((COURSE_H, COURSE_W, 1), 255.0)], 2)
    a[0, :, :3] = a[0, :, :3] * 1.35 + 14
    a[10:12, :, :3] *= 0.55
    for row, alpha in zip(range(12, 16), (150, 105, 60, 25)):
        a[row] = (0, 0, 0, alpha)
    return a


BAY, BAY_MARGIN = 64, 12


def bay():
    """The recess each of the console's sections sits in, sliced by
    BAY_MARGIN: deep under its top lip and growing shallower towards its
    sill, so the wall's courses show faintly low down; a shadow under the
    top and left lips, a dark outline and a faint lit line on the bottom
    and right edges. The middle rows stretch, so the fall is in the slices:
    the top slice darkest, the bottom lightest, the middle between."""
    a = np.zeros((BAY, BAY, 4))
    a[..., :3] = (8, 8, 10)
    rows = np.linspace(0, 1, BAY)
    a[..., 3] = (226 - 66 * rows)[:, None]
    for i in range(1, 12):
        a[i, :, 3] = np.maximum(a[i, :, 3], 250 - i * 5)
    for i in range(1, 7):
        a[:, i, 3] = np.maximum(a[:, i, 3], 232 - i * 8)
    a[0, :] = a[:, 0] = (0, 0, 0, 240)
    a[-1, :] = a[:, -1] = (200, 200, 195, 70)
    return a


# The features that give the wall its levels (stone so far): painted
# straight-on, as dark as the wall, so they are cut as they are.
#   classic-<wall>-tower.png     the tower at each end of the console
#   classic-<wall>-gate.png      the left half of the gatehouse parapet with
#                                its turret, over health and mana
#   classic-<wall>-window.png    the window round At a glance and each page
#   classic-<wall>-pilaster.png  the pilaster on a pier between plain bays
# Each painting brought to the wall's darkness.
FEATURE_SHADE = {"tower": 0.95, "gate": 0.76, "window": 0.95, "pilaster": 0.8, "panel": 0.95, "ring": 0.85,
                 "walkway": 0.8, "gatehouse": 0.8, "banner": 0.85,
                 "rim": 0.95, "crown": 0.9}


def source(wall, part):
    path = os.path.join(SOURCE, "classic-%s-%s.png" % (wall, part))
    return Image.open(path).convert("RGBA") if os.path.exists(path) else None


def cut_out(im, ground):
    """A piece painted on a plain ground. `ground(mean, rough)` is true
    where the picture is the piece: by its tone, or by its stone's grain
    against the ground's flatness (both over a few pixels)."""
    lum = np.asarray(im.convert("L")).astype(float)

    def box(v, r=4):
        for axis in (0, 1):
            c = np.cumsum(np.pad(v, [(r + 1, r) if n == axis else (0, 0) for n in (0, 1)], mode="edge"), axis)
            v = (np.take(c, range(2 * r + 1, c.shape[axis]), axis) - np.take(c, range(0, c.shape[axis] - 2 * r - 1), axis)) / (2 * r + 1)
        return v

    mean = box(lum)
    rough = np.sqrt(np.maximum(box(lum ** 2) - mean ** 2, 0))
    busy = ground(mean, rough).astype(np.uint8) * 255
    mask = Image.fromarray(busy).filter(ImageFilter.MaxFilter(9))
    mask.paste(0, (0, 0, mask.width, 6))
    mask.paste(0, (0, mask.height - 6, mask.width, mask.height))
    mask.paste(0, (0, 0, 6, mask.height))
    mask.paste(0, (mask.width - 6, 0, mask.width, mask.height))
    for corner in ((0, 0), (im.width - 1, 0), (0, im.height - 1), (im.width - 1, im.height - 1)):
        ImageDraw.floodfill(mask, corner, 128)
    alpha = Image.fromarray(np.where(np.asarray(mask) == 128, 0, 255).astype(np.uint8))
    alpha = alpha.filter(ImageFilter.MinFilter(13)).filter(ImageFilter.GaussianBlur(0.8))
    out = im.copy()
    out.putalpha(alpha)
    return out.crop(alpha.point(lambda v: 255 if v > 128 else 0).getbbox())


def shrink(im, size, part):
    """Premultiplied, so the clear ground doesn't bleed in, and back."""
    a = np.asarray(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    small = np.asarray(Image.fromarray(a.astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)).astype(float)
    al = small[..., 3:]
    small[..., :3] = np.where(al > 0, small[..., :3] * 255 / np.maximum(al, 1), 0) * FEATURE_SHADE[part]
    return small


def tower(wall):
    im = source(wall, "tower")
    if im is None:
        return None
    piece = cut_out(im, lambda mean, rough: mean < 76)
    print("%s: tower %dx%d" % (wall, piece.width, piece.height))
    return shrink(piece, (128, 512), "tower")


GATE_FOOT = 0.775   # the piece is kept down to the joint under its top course


def gate(wall):
    im = source(wall, "gate")
    if im is None:
        return None
    piece = cut_out(im, lambda mean, rough: (rough > 3.5) | (abs(mean - 57.5) > 7))
    piece = piece.crop((0, 0, piece.width, round(piece.height * GATE_FOOT)))
    print("%s: gate %dx%d" % (wall, piece.width, piece.height))
    return shrink(piece, (512, 128), "gate")


# The window, in three runs across (left jamb, the head between, right
# jamb: the console stretches the middle) and three down (the arched head,
# the jambs, the sill), each brought to its share of the texture.
WINDOW_COLS = ((133, 400, 64), (400, 1374, 384), (1374, 1641, 64))
# Fitted to the console's height at its fixed 171 units: the head 24, the
# sill 12, the reveals between.
WINDOW_ROWS = ((45, 280, 36), (280, 683, 202), (683, 760, 18))


def magenta_clear(im):
    """The pure magenta ground made clear, with a pixel's soft edge."""
    a = np.asarray(im.convert("RGB")).astype(float)
    ground = (a[..., 0] > 170) & (a[..., 1] < 110) & (a[..., 2] > 170)
    alpha = Image.fromarray(np.where(ground, 0, 255).astype(np.uint8))
    alpha = alpha.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    out = im.convert("RGB").convert("RGBA")
    out.putalpha(alpha)
    return out


def window_shape(im):
    """The painting is a whole wall with the window in it: only the
    surround is kept (the arch's stones over the head, the jambs, the
    sill), so the console's own wall shows round it."""
    w, h = im.size
    yy, xx = np.mgrid[0:h, 0:w]
    # The arch's outer edge: a circle through its springing and its crown.
    half, rise, crown = (1625 - 150) / 2, 85, 80
    radius = (half ** 2 + rise ** 2) / (2 * rise)
    extrados = crown + radius - np.sqrt(np.maximum(radius ** 2 - (xx - 887.5) ** 2, 0))
    keep = (xx >= 150) & (xx <= 1625) & (yy >= extrados) & (yy < 683)
    keep |= (xx >= 822) & (xx <= 945) & (yy >= 45) & (yy < 200)
    keep |= (xx >= 133) & (xx <= 1641) & (yy >= 683) & (yy < 760)
    alpha = Image.fromarray(np.where(keep, 255, 0).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1))
    out = im.convert("RGB").convert("RGBA")
    out.putalpha(alpha)
    return out


def window(wall):
    im = source(wall, "window")
    if im is None:
        return None
    im = window_shape(im)
    rows = []
    for top, bottom, high in WINDOW_ROWS:
        rows.append(np.concatenate([shrink(im.crop((left, top, right, bottom)), (wide, high), "window")
                                    for left, right, wide in WINDOW_COLS], 1))
    return np.concatenate(rows, 0)


PANEL_W, PANEL_H = 512, 128


def panel(wall):
    """The sunken panel behind chat and the bars, sliced in Console.lua
    (CLASSIC_PANEL_SLICE): its frame keeps its width, the face stretches."""
    im = source(wall, "panel")
    if im is None:
        return None
    im = magenta_clear(im)
    im = im.crop(im.split()[3].point(lambda v: 255 if v > 128 else 0).getbbox())
    return shrink(im, (PANEL_W, PANEL_H), "panel")


def ring(wall, centre_row):
    """The arch over the portrait painted as a ring alone: its opening
    brought to OPENING and centred where the arch's was, so the seal and
    the edge strip stay as they are."""
    im = source(wall, "ring")
    if im is None:
        return None
    im = magenta_clear(im)
    a = np.asarray(im).astype(float)
    dark = (a[..., :3].mean(2) < 14) & (a[..., 3] > 128)
    ys, xs = np.where(dark)
    cx, cy = xs.mean(), ys.mean()
    opening = np.sqrt(dark.sum() / np.pi)
    scale = OPENING / opening
    small = shrink(im, (round(im.width * scale), round(im.height * scale)), "ring")
    canvas = np.zeros((ARCH_H, ARCH_W, 4))
    ox = round((ARCH_W / 2 - 0.5) - cx * scale)
    oy = round(centre_row - cy * scale)
    h, w = small.shape[:2]
    y0, x0 = max(oy, 0), max(ox, 0)
    y1, x1 = min(oy + h, ARCH_H), min(ox + w, ARCH_W)
    canvas[y0:y1, x0:x1] = small[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    print("%s: ring opening %.1f at (%.1f, %.1f)" % (wall, opening, cx, cy))
    return widen_ring(canvas, centre_row)


# The ring's stone band, painted RING_BAND[0] texels wide, is drawn out to
# RING_BAND[1] (the opening kept), so the level ring's ticks cover only
# its inner half.
RING_BAND = (20, 28)


def widen_ring(canvas, centre_row):
    painted, wide = RING_BAND
    cx = ARCH_W / 2 - 0.5
    ys, xs = np.mgrid[0:ARCH_H, 0:ARCH_W].astype(float)
    dx, dy = xs - cx, ys - centre_row
    r = np.hypot(dx, dy)
    band = (r > OPENING) & (r < OPENING + wide + 2)
    scale = np.where(band, (OPENING + (r - OPENING) * painted / wide) / np.maximum(r, 1), 1)
    sx, sy = cx + dx * scale, centre_row + dy * scale
    x0, y0 = np.clip(np.floor(sx).astype(int), 0, ARCH_W - 2), np.clip(np.floor(sy).astype(int), 0, ARCH_H - 2)
    fx, fy = (sx - x0)[..., None], (sy - y0)[..., None]
    out = (canvas[y0, x0] * (1 - fx) * (1 - fy) + canvas[y0, x0 + 1] * fx * (1 - fy)
           + canvas[y0 + 1, x0] * (1 - fx) * fy + canvas[y0 + 1, x0 + 1] * fx * fy)
    canvas = canvas.copy()
    canvas[band] = out[band]
    return canvas


# The pilaster's capital and base keep their shape; the shaft takes up
# the console's height.
PILASTER_ROWS = ((0, 150, 11), (150, 1625, 236), (1625, None, 9))
# Basalt's pilaster: a wide capital and base on a plain shaft.
PILASTER_ROWS_BY_WALL = {"basalt": ((0, 132, 14), (132, 1926, 232), (1926, None, 10))}


def pilaster(wall):
    im = source(wall, "pilaster")
    if im is None:
        return None
    if im.split()[3].getextrema() == (255, 255):
        im = magenta_clear(im)
    alpha = im.split()[3]
    im = im.crop(alpha.point(lambda v: 255 if v > 128 else 0).getbbox())
    return np.concatenate([shrink(im.crop((0, top, im.width, bottom or im.height)), (32, high), "pilaster")
                           for top, bottom, high in PILASTER_ROWS_BY_WALL.get(wall, PILASTER_ROWS)], 0)


# Seen nearly straight on, from a little above (horizontals level):
#   classic-<wall>-walkway.png   the rampart's top: the front lip with its
#       brass line, the walkway, the far parapet and merlons. WALK_COLS are
#       four merlon periods from a crenel's middle; the cut is blended over
#       BLEND columns so it repeats. WALK_ROWS run from the merlons' tops to
#       the lip's foot; WALK_LINE is the brass line's row.
#   classic-<wall>-gatehouse.png the gatehouse over the portrait, kept down
#       to its opening's centre row (GATE_ROWS' last), where the console's
#       top line runs; the arch's ring draws the opening's lower half.
WALK_COLS, WALK_ROWS, WALK_LINE, BLEND = (412, 1498), (289, 392), 381, 48
# GATE_COLS are centred on the opening.
GATE_COLS, GATE_ROWS = (12, 1428), (262, 599)
FEATURE_W, FEATURE_H = 512, 256


def bottom_canvas(a):
    canvas = np.zeros((FEATURE_H, FEATURE_W, 4))
    canvas[FEATURE_H - a.shape[0]:] = a
    return canvas


def walkway(wall):
    im = source(wall, "walkway")
    if im is None:
        return None
    im = magenta_clear(im)
    left, right = WALK_COLS
    top, bottom = WALK_ROWS
    a = np.asarray(im.crop((left, top, right + BLEND, bottom))).astype(float)
    period = right - left
    # The columns past the cut fade into the first ones, so the right edge
    # runs on into the left.
    ramp = np.linspace(1, 0, BLEND)[None, :, None]
    a[:, :BLEND] = a[:, period:period + BLEND] * ramp + a[:, :BLEND] * (1 - ramp)
    a = a[:, :period]
    scale = FEATURE_W / period
    piece = Image.fromarray(a.astype(np.uint8), "RGBA")
    small = shrink(piece, (FEATURE_W, round(piece.height * scale)), "walkway")
    print("%s: walkway %d texels high, line %.1f texels over its foot" % (wall, small.shape[0], (bottom - WALK_LINE) * scale))
    return bottom_canvas(small)


def gatehouse(wall):
    im = source(wall, "gatehouse")
    if im is None:
        return None
    im = magenta_clear(im)
    left, right = GATE_COLS
    top, bottom = GATE_ROWS
    piece = im.crop((left, top, right, bottom))
    small = shrink(piece, (FEATURE_W, round(piece.height * FEATURE_W / piece.width)), "gatehouse")
    print("%s: gatehouse %d texels high" % (wall, small.shape[0]))
    return wall_up_arch(bottom_canvas(small))


# The gatehouse is built lower than painted (Console.lua, GATEHOUSE_DROP),
# with the medallion standing in front of it, so its arch is walled up:
# the merlons and the coursed stone carried across from the left, a
# merlon's or a block's step at a time.
ARCH_COLS = (160, 352)
ARCH_STEPS = (((140, 160), 48), ((160, 256), 70))


def wall_up_arch(canvas):
    for (top, bottom), step in ARCH_STEPS:
        for x in range(*ARCH_COLS):
            canvas[top:bottom, x] = canvas[top:bottom, x - step]
    return canvas


# The Menu and Bags banners (classic-banner-menu.png, -bags.png): a cloth
# on a rod between two short iron posts, painted on magenta, the same for
# every wall. Cut to their painting's edges and laid on the foot of a
# 256x128 canvas, so the posts stand on the console's top.
BANNER_W, BANNER_H = 256, 128


def banner(kind):
    path = os.path.join(SOURCE, "classic-banner-%s.png" % kind)
    if not os.path.exists(path):
        return None
    im = magenta_clear(Image.open(path).convert("RGBA"))
    piece = im.crop(im.getchannel("A").getbbox())
    small = shrink(piece, (BANNER_W, round(piece.height * BANNER_W / piece.width)), "banner")
    canvas = np.zeros((BANNER_H, BANNER_W, 4))
    canvas[BANNER_H - small.shape[0]:] = small
    print("banner %s: %d texels high" % (kind, small.shape[0]))
    return canvas


# Basalt's own pieces. Its colours, for what is drawn rather than painted.
BASALT_FACE = (9, 11, 14)
BASALT_EDGE = (48, 60, 72)
BASALT_LIT = (70, 86, 102)
STEEL = ((150, 175, 198), (104, 124, 142), (60, 72, 84), (14, 16, 19))
RIM_CENTRE = 264.5   # the opening's row, as the stone arch's


def rim(wall):
    """The medallion's rim alone, painted round a clear opening: the
    opening fitted from the clear pixels inside the band, brought to
    OPENING and centred on RIM_CENTRE, and backed dark."""
    im = source(wall, "ring")
    if im is None:
        return None
    im = magenta_clear(im)
    a = np.asarray(im).astype(float)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    near = np.hypot(xx - w / 2, yy - h / 2) < min(w, h) * 0.42
    hole = (a[..., 3] < 128) & near
    cy, cx = yy[hole].mean(), xx[hole].mean()
    opening = np.sqrt(hole.sum() / np.pi)
    scale = OPENING / opening
    small = shrink(im, (round(w * scale), round(h * scale)), "rim")
    canvas = np.zeros((ARCH_H, ARCH_W, 4))
    ox = round((ARCH_W / 2 - 0.5) - cx * scale)
    oy = round(RIM_CENTRE - cy * scale)
    sh, sw = small.shape[:2]
    y0, x0 = max(oy, 0), max(ox, 0)
    y1, x1 = min(oy + sh, ARCH_H), min(ox + sw, ARCH_W)
    canvas[y0:y1, x0:x1] = small[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    gy, gx = np.mgrid[0:ARCH_H, 0:ARCH_W]
    back = np.clip(OPENING + 4 - np.hypot(gx - (ARCH_W / 2 - 0.5), gy - RIM_CENTRE), 0, 1) * 255
    al = canvas[..., 3]
    under = (1 - al / 255)[..., None]
    canvas[..., :3] = canvas[..., :3] * (1 - under) + np.array(BASALT_FACE, float) * under
    canvas[..., 3] = np.maximum(al, back)
    print("%s: rim opening %.1f at (%.1f, %.1f)" % (wall, opening, cx, cy))
    return canvas


def steel_edge():
    """The steel line along the console's top, on the arch's line row."""
    edge = np.zeros((EDGE_H, EDGE_W, 4))
    top = int(LINE - EDGE_TOP) - 1
    for i, colour in enumerate(STEEL):
        edge[top + i, :, :3] = colour
        edge[top + i, :, 3] = 255
    for i in range(6):
        edge[top + len(STEEL) + i, :, 3] = 110 * (1 - i / 6)
    return edge


def chamfer_panel(width, height, cut=9, foot=None):
    """A flat dark plate with its corners cut, a fine edge and a lit line
    under its top edge; drawn four times over and brought down, so the
    cuts are smooth."""
    k = 4
    im = Image.new("RGBA", (width * k, height * k))
    d = ImageDraw.Draw(im)
    c = cut * k
    x1, y1 = width * k - 1, height * k - 1
    shape = [(c, 0), (x1 - c, 0), (x1, c), (x1, y1 - c), (x1 - c, y1), (c, y1), (0, y1 - c), (0, c)]
    d.polygon(shape, fill=BASALT_EDGE + (255,))
    inset = [(c + k * 0.4, k), (x1 - c - k * 0.4, k), (x1 - k, c + k * 0.4), (x1 - k, y1 - c - k * 0.4),
             (x1 - c - k * 0.4, y1 - k), (c + k * 0.4, y1 - k), (k, y1 - c - k * 0.4), (k, c + k * 0.4)]
    d.polygon(inset, fill=BASALT_FACE + (250,))
    d.line((c + k, 2 * k, x1 - c - k, 2 * k), fill=BASALT_LIT + (255,), width=k)
    return np.asarray(im.resize((width, height), Image.LANCZOS)).astype(float)


def crown(wall):
    """The low crown piece standing on the top line over the portrait."""
    im = source(wall, "crown")
    if im is None:
        return None
    im = magenta_clear(im)
    im = im.crop(im.split()[3].point(lambda v: 255 if v > 128 else 0).getbbox())
    small = shrink(im, (FEATURE_W, round(im.height * FEATURE_W / im.width)), "crown")
    print("%s: crown %d texels high" % (wall, small.shape[0]))
    return bottom_canvas(small)


# The segments of Basalt's nav bar (straight since 2026-11-30: SKEW 0) along the console's top (chat
# tabs, Menu and Bags): a parallelogram SKEW texels aslant at each end,
# sliced so its ends keep their slant, with a thin divider down its right
# slant; and the glow that lights the open one from its foot.
TAB_W, TAB_H, SKEW = 128, 32, 0


def tab_shape(fill_rows):
    k = 4
    im = Image.new("RGBA", (TAB_W * k, TAB_H * k))
    d = ImageDraw.Draw(im)
    w, h, s = TAB_W * k, TAB_H * k, SKEW * k
    fill_rows(d, w, h, s, k)
    return np.asarray(im.resize((TAB_W, TAB_H), Image.LANCZOS)).astype(float)


def nav_tab():
    def draw(d, w, h, s, k):
        d.polygon([(s, 0), (w, 0), (w - s, h), (0, h)], fill=(12, 15, 19, 215))
        d.line((0, h - k / 2, w - s, h - k / 2), fill=(70, 82, 96, 255), width=k)
        d.line((w - s - k / 2, h, w - k / 2, 0), fill=(70, 80, 92, 255), width=k)
    return tab_shape(draw)


def nav_glow():
    """White, for the theme's accent to colour; strongest at the foot."""
    def draw(d, w, h, s, k):
        for y in range(h):
            t = y / h
            x0 = s - s * y / h
            d.line((x0, y, x0 + w - s, y), fill=(255, 255, 255, round(60 + 130 * t)))
        d.line((0, h - k, w - s, h - k), fill=(255, 255, 255, 255), width=2 * k)
    return tab_shape(draw)


GLYPH = 64
GLYPH_BOXES = {"menu": (700, 300, 1075, 650), "bags": (695, 295, 1090, 638)}


def glyph(kind):
    """Menu's book and Bags' satchel, from the banners' emblems: the brass
    alone as a light shape, for the nav bar."""
    path = os.path.join(SOURCE, "classic-banner-%s.png" % kind)
    if not os.path.exists(path):
        return None
    a = np.asarray(Image.open(path).convert("RGB").crop(GLYPH_BOXES[kind])).astype(float)
    gold = (a[..., 0] > 150) & (a[..., 1] > 100) & (a[..., 2] < 120) & (a[..., 0] - a[..., 2] > 60)
    mask = Image.fromarray((gold * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    box = mask.point(lambda v: 255 if v > 60 else 0).getbbox()
    mask = mask.crop(box)
    side = max(mask.size)
    square = Image.new("L", (side, side))
    square.paste(mask, ((side - mask.width) // 2, (side - mask.height) // 2))
    square = square.resize((GLYPH, GLYPH), Image.LANCZOS)
    out = np.zeros((GLYPH, GLYPH, 4))
    out[..., :3] = 255
    out[..., 3] = np.asarray(square).astype(float)
    return out


CARD_R = 8          # the cards' bottom corners' radius
FOOT_ROWS, FOOT_BAND = 12, 3


def card_mask(width, height, k=4):
    """Coverage of a card square at the top and rounded at the foot."""
    yy, xx = np.mgrid[0:height * k, 0:width * k] + 0.5
    r = CARD_R * k
    cx = np.clip(xx, r, width * k - r)
    cy = np.minimum(yy, height * k - r)
    inside = np.hypot(xx - cx, np.maximum(yy - cy, 0)) <= r
    inside |= yy < height * k - r
    edge = np.hypot(xx - cx, np.maximum(yy - cy, 0))
    return inside, edge, k


def shrink_mask(m, k):
    h, w = m.shape[0] // k, m.shape[1] // k
    return m.reshape(h, k, w, k).mean((1, 3))


def glossy_card(width=256, height=128):
    """Basalt's card: square at the top, rounded at the foot; its face lit
    from the top and darkening down, a soft sheen over the upper part, a
    bright hairline along the top, a lit left edge and a shaded right."""
    t = np.linspace(0, 1, height)[:, None]
    face = np.stack([62 - 40 * t, 70 - 45 * t, 82 - 52 * t], 2) * np.ones((1, width, 1))
    face = face + (np.clip(1 - t / 0.45, 0, 1) ** 2 * 22)[..., None]
    face[0], face[1] = (120, 134, 150), (78, 88, 100)
    face[:, 0], face[:, -1] = (70, 80, 92), (40, 46, 54)
    for x, y in ((7, 7), (width - 8, 7), (9, height - 10), (width - 10, height - 10)):
        screw(face, x, y)
    inside, _, k = card_mask(width, height)
    alpha = shrink_mask(inside.astype(float), k) * 245
    return np.concatenate([face, alpha[..., None]], 2)


def screw(face, cx, cy, r=2.6):
    """A small screw set flush in a shallow hole: the hole's rim shaded at
    the top left and caught by the light at the bottom right, the head a
    dull steel dome with a slot across it."""
    k = 8
    n = int(r * 2 + 4)
    x0, y0 = int(cx - n / 2), int(cy - n / 2)
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / k
    dx, dy = xx + x0 - cx - 0.5, yy + y0 - cy - 0.5
    d = np.hypot(dx, dy)
    layer = np.zeros((n * k, n * k, 4))
    # The hole: a ring a little wider than the head, dark above, lit below.
    ring = (d <= r + 1.0) & (d > r - 0.2)
    light = np.clip((dx + dy) / (r * 1.4), -1, 1)
    hole = np.where(light[..., None] > 0, [96, 108, 124], [8, 10, 13])
    layer[ring, :3] = hole[ring]
    layer[ring, 3] = 0.85
    head = d <= r - 0.2
    shade = np.clip(1 - (dx + dy + r) / (2.6 * r), 0, 1)
    layer[head, :3] = (np.array([46, 52, 60]) + shade[..., None] * np.array([58, 62, 68]))[head]
    layer[head, 3] = 1
    slot = head & (np.abs(dx - dy) < 0.45)
    layer[slot, :3] = [14, 16, 19]
    small = layer.reshape(n, k, n, k, 4).mean((1, 3))
    a = small[..., 3:4]
    rgb = small[..., :3] / np.maximum(a, 1e-6)
    region = face[y0:y0 + n, x0:x0 + n]
    region[:] = region * (1 - a) + rgb * a


def card_foot(width=256):
    """The coloured foot bar, white for the code to tint: a band FOOT_BAND
    deep along the card's rounded foot, the bottom FOOT_ROWS of the card."""
    height = 64
    inside, edge, k = card_mask(width, height)
    r = CARD_R * k
    yy = np.mgrid[0:height * k, 0:width * k][0] + 0.5
    # Depth inside the outline: from the bottom edge, or round the corner.
    depth = np.where(yy > height * k - r, r - edge, height * k - yy)
    depth = np.minimum(depth, height * k - yy)
    band = inside & (depth <= FOOT_BAND * k)
    alpha = shrink_mask(band.astype(float), k)[-FOOT_ROWS:] * 255
    rgb = np.full((FOOT_ROWS, width, 3), 255.0)
    return np.concatenate([rgb, alpha[..., None]], 2)


# Iron and slate (the "basalt" wall since 2026-11-30): stand-ins drawn here
# until the paintings come; a gunmetal rail with rivets for the cornice
# course, a recessed panel in a bevelled iron frame with a rivet in each
# corner, and dark chips for the tabs.
GUN = np.array([74, 80, 88])


def rivet(face, cx, cy, r=2.4):
    """A round iron rivet head: a dome lit from the top left."""
    k = 8
    n = int(r * 2 + 4)
    x0, y0 = int(cx - n / 2), int(cy - n / 2)
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / k
    dx, dy = xx + x0 - cx - 0.5, yy + y0 - cy - 0.5
    d = np.hypot(dx, dy)
    layer = np.zeros((n * k, n * k, 4))
    shadow = (d <= r + 1.1) & (d > r)
    layer[shadow] = [6, 7, 9, 0.7]
    head = d <= r
    lit = np.clip(1 - (dx + dy + r) / (2.4 * r), 0, 1)
    layer[head, :3] = (np.array([40, 44, 50]) + lit[..., None] * np.array([110, 114, 120]))[head]
    layer[head, 3] = 1
    small = layer.reshape(n, k, n, k, 4).mean((1, 3))
    a = small[..., 3:4]
    rgb = small[..., :3] / np.maximum(a, 1e-6)
    region = face[y0:y0 + n, x0:x0 + n, :3]
    region[:] = region * (1 - a) + rgb * a


def iron_rail(width=256, height=16):
    """The cornice course: a gunmetal rail, its bevelled top lit, rivets
    every 64 texels, its foot throwing a shadow on the wall."""
    t = np.linspace(0, 1, height)[:, None, None]
    face = (GUN * (1.15 - 0.45 * t)) * np.ones((1, width, 1))
    face[0], face[1] = (150, 156, 164), (112, 118, 126)
    face[-4] = (18, 20, 23)
    alpha = np.full((height, width, 1), 255.0)
    alpha[-3:, :, 0] = [[150], [80], [30]]
    face[-3:] = 0
    rgba = np.concatenate([face, alpha], 2)
    for x in range(32, width, 64):
        rivet(rgba, x, 6)
    return rgba


def iron_panel(size=128, border=10):
    """A recessed panel: a bevelled gunmetal frame, lit on its top and left,
    shaded on its bottom and right, a dark lip, and a near-black centre."""
    face = np.zeros((size, size, 4))
    face[..., :3] = GUN
    face[..., 3] = 255
    yy, xx = np.mgrid[0:size, 0:size]
    top = (yy < border) & (yy <= xx) & (yy <= size - 1 - xx)
    left = (xx < border) & (xx < yy) & (xx <= size - 1 - yy)
    bottom = (yy >= size - border) & ~top & ~left
    right = (xx >= size - border) & ~top & ~left & ~bottom
    face[top, :3] = GUN * 1.3
    face[left, :3] = GUN * 1.12
    face[right, :3] = GUN * 0.7
    face[bottom, :3] = GUN * 0.55
    inner = (xx >= border) & (xx < size - border) & (yy >= border) & (yy < size - border)
    face[inner] = [10, 11, 13, 235]
    lip = inner & ((xx == border) | (yy == border))
    face[lip, :3] = (2, 2, 3)
    face[0, :, :3] = (170, 176, 184)
    face[:, 0, :3] = (120, 126, 134)
    face[-1, :, :3] = face[:, -1, :3] = (16, 18, 21)
    c = border / 2
    for x, y in ((c, c), (size - 1 - c, c), (c, size - 1 - c), (size - 1 - c, size - 1 - c)):
        rivet(face, x, y, r=2.2)
    return face


def chip():
    """A dark tab chip with softly rounded corners and a fine grey edge."""
    def draw(d, w, h, s, k):
        d.rounded_rectangle((k, k, w - k, h - k), radius=5 * k, fill=(20, 22, 26, 235), outline=(78, 82, 90, 255), width=k)
    return tab_shape(draw)


def chip_lit():
    """The open chip's outline, white for the code to colour gold."""
    def draw(d, w, h, s, k):
        d.rounded_rectangle((k, k, w - k, h - k), radius=5 * k, fill=(255, 255, 255, 26), outline=(255, 255, 255, 255), width=round(1.5 * k))
    return tab_shape(draw)


# Iron and slate from Tyler's paintings (2026-12-01): the rail, the joint
# block that stands on it where two panels meet, the panel's iron frame
# and the level badge. The rail is cut four rivets long, from midway
# between two rivets, and its ends cross-faded so it repeats; the joint at
# the rail's scale, its bar on the canvas's middle row.
RAIL_ROWS, RAIL_FROM, RAIL_PERIOD = (292, 434), 419, 268.8
RAIL_W, RAIL_H = 256, 32
JOINT_BOX, JOINT_BAR = (140, 460, 1114, 793), (591, 730)


def premul_resize(im, size):
    a = np.asarray(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    small = np.asarray(Image.fromarray(a.astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)).astype(float)
    al = small[..., 3:]
    small[..., :3] = np.where(al > 0, small[..., :3] * 255 / np.maximum(al, 1), 0)
    return small


def painted_rail(wall):
    im = source(wall, "rail")
    if im is None:
        return None
    im = magenta_clear(im)
    span = round(RAIL_PERIOD * 4)
    fade = 24
    a = np.asarray(im.crop((RAIL_FROM - fade, RAIL_ROWS[0], RAIL_FROM + span, RAIL_ROWS[1]))).astype(float)
    body = a[:, fade:].copy()
    # The last few columns blend into the run before the start, so the
    # tile's right edge meets its left.
    w = np.linspace(0, 1, fade)[None, :, None]
    body[:, -fade:] = body[:, -fade:] * (1 - w) + a[:, :fade] * w
    return premul_resize(Image.fromarray(body.astype(np.uint8), "RGBA"), (RAIL_W, RAIL_H))


def painted_joint(wall):
    im = source(wall, "joint")
    if im is None:
        return None
    im = magenta_clear(im).crop(JOINT_BOX)
    scale = RAIL_H / (RAIL_ROWS[1] - RAIL_ROWS[0])
    small = premul_resize(im, (round(im.width * scale), round(im.height * scale)))
    canvas = np.zeros((128, 256, 4))
    bar = ((JOINT_BAR[0] + JOINT_BAR[1]) / 2 - JOINT_BOX[1]) * scale
    y0, x0 = round(64 - bar), (256 - small.shape[1]) // 2
    canvas[y0:y0 + small.shape[0], x0:x0 + small.shape[1]] = small
    print("%s: joint %dx%d on 256x128" % (wall, small.shape[1], small.shape[0]))
    return canvas


def painted_piece(wall, part, size):
    im = source(wall, part)
    if im is None:
        return None
    im = magenta_clear(im)
    im = im.crop(im.split()[3].point(lambda v: 255 if v > 128 else 0).getbbox())
    return premul_resize(im, size)


def basalt_parts(wall):
    save(steel_edge(), "Classic" + wall.capitalize() + "Edge")
    name = "Classic" + wall.capitalize()
    for part, art, stand_in in (("Panel", painted_piece(wall, "frame", (256, 128)), iron_panel),
                                ("Course", painted_rail(wall), iron_rail),
                                ("Joint", painted_joint(wall), None),
                                ("Badge", painted_piece(wall, "badge", (128, 128)), None)):
        art = art if art is not None else (stand_in() if stand_in else None)
        if art is not None:
            save(art, name + part)
    save(chip(), "Classic" + wall.capitalize() + "Tab")
    save(chip_lit(), "Classic" + wall.capitalize() + "TabLit")
    for kind in ("menu", "bags"):
        art = glyph(kind)
        if art is not None:
            save(art, "ClassicGlyph" + kind.capitalize())


# Forge (the fifth Style, 2026-12-01): its plaques, cast bar and pips from
# Tyler's paintings, shared by both looks (gilded and riveted) until the
# riveted ones come; the gilded console edge with its wing at the centre,
# and its panel cut from the edge's straight run.
def forge_source(name):
    path = os.path.join(SOURCE, "forge-%s.png" % name)
    return magenta_clear(Image.open(path).convert("RGBA")) if os.path.exists(path) else None


def on_canvas(art, w, h, bottom=False):
    canvas = np.zeros((h, w, 4))
    y0 = h - art.shape[0] if bottom else (h - art.shape[0]) // 2
    x0 = (w - art.shape[1]) // 2
    canvas[y0:y0 + art.shape[0], x0:x0 + art.shape[1]] = art
    return canvas


def stretch_middle(art, size, margins):
    """Nine-slice art out to size, keeping its margins (l, t, r, b)."""
    w, h = size
    l, t, r, b = margins
    ah, aw = art.shape[:2]
    def axis(n, lo, hi, total):
        mid = np.linspace(lo, n - hi - 1, total - lo - hi).round().astype(int)
        return np.concatenate([np.arange(lo), mid, np.arange(n - hi, n)])
    return art[axis(ah, t, b, h)][:, axis(aw, l, r, w)]


FORGE_BOXES = {
    "crown": (9, 138, 2163, 579),
    "rivet-crown": (551, 313, 1405, 432),
    "rivet-chat": (17, 311, 493, 588),
    "rivet-rail": (104, 806, 844, 833),
    "wing": (48, 108, 2447, 525),
    "ring": (98, 75, 1147, 1143),
    "plate": (78, 91, 2095, 653),
    "cast": (42, 270, 2129, 453),
    "lit": (242, 78, 736, 803),
    "dark": (1040, 78, 1533, 803),
    "minimap": (62, 36, 1192, 1200),
}


def forge_parts():
    out = {}
    wing = forge_source("gilded-wing")
    if wing is not None:
        piece = wing.crop(FORGE_BOXES["wing"])
        small = premul_resize(piece, (1024, round(piece.height * 1024 / piece.width)))
        out["ForgeWing"] = on_canvas(small, 1024, 256, bottom=True)
        # The panel: the straight run's left end, its middle, and the left
        # end again mirrored for the right.
        run = wing.crop((48, 240, 1500, 425))
        end = run.crop((0, 0, 150, run.height))
        mid = run.crop((150, 0, 400, run.height))
        panel = Image.new("RGBA", (550, run.height))
        panel.paste(end, (0, 0)); panel.paste(mid, (150, 0)); panel.paste(end.transpose(Image.FLIP_LEFT_RIGHT), (400, 0))
        out["ForgePanel"] = premul_resize(panel, (256, 128))
    for name, src, box, size in (("ForgeRing", "gilded-ring", "ring", (256, 256)),
                                 ("ForgePlate", "gilded-plate", "plate", (512, 128)),
                                 ("ForgeCast", "gilded-cast", "cast", (512, 64)),
                                 ("ForgePipLit", "gilded-pips", "lit", (44, 64)),
                                 ("ForgePipDark", "gilded-pips", "dark", (44, 64)),
                                 ("ForgeMinimap", "riveted-minimap", "minimap", (256, 256))):
        im = forge_source(src)
        if im is None:
            continue
        art = premul_resize(im.crop(FORGE_BOXES[box]), size)
        out[name] = on_canvas(art, 64, 64) if name.startswith("ForgePip") else art
    # Riveted's window: a slate plate screwed at its corners, its foot
    # rounded; cut whole, drawn nine-sliced.
    plate = forge_source("riveted-panel")
    if plate is not None:
        plate = plate.crop(plate.split()[3].point(lambda v: 255 if v > 128 else 0).getbbox())
        out["ForgeRivetPanel"] = premul_resize(plate, (256, 128))
    # The crown: one painting across the console's centre, its two pods
    # (ring, level socket, name strip, two bar channels) and the cast-bar
    # cradle with its five pip sockets. Painted on a clear ground.
    path = os.path.join(SOURCE, "forge-gilded-crown.png")
    if os.path.exists(path):
        crown = Image.open(path).convert("RGBA").crop(FORGE_BOXES["crown"])
        small = premul_resize(crown, (1024, round(crown.height * 1024 / crown.width)))
        out["ForgeCrown"] = on_canvas(small, 1024, 256, bottom=True)
    # Riveted's crown, from the iron kit: rings, two bar strips a side
    # and the cast frame, kept at its painted size on its canvas.
    path = os.path.join(SOURCE, "forge-riveted-kit.png")
    if os.path.exists(path):
        piece = Image.open(path).convert("RGBA").crop(FORGE_BOXES["rivet-crown"])
        out["ForgeRivetCrown"] = on_canvas(np.asarray(piece).astype(float), 1024, 128, bottom=True)
        kit = Image.open(path).convert("RGBA")
        # The chat frame, the console's left end: crenellated top, a column
        # of four button sockets, the tab strip and input box painted out
        # so the opening is one dark well inside its gold line.
        chat = kit.crop(FORGE_BOXES["rivet-chat"])
        draw = ImageDraw.Draw(chat)
        draw.rectangle((76, 62, 452, 260), fill=(66, 57, 40, 252))
        draw.rectangle((77, 63, 451, 259), fill=(97, 82, 60, 252))
        draw.rectangle((78, 64, 450, 258), fill=(6, 7, 8, 228))
        # Drawn at seven tenths, one texel a pixel: its middle stretched out
        # to the canvas so the slice margins (55, 45, 18, 13) stay as cut.
        small = premul_resize(chat, (333, 194))
        out["ForgeRivetChat"] = stretch_middle(small, (512, 256), (55, 45, 18, 13))
        # A plain well for the other windows: the chat frame's right and
        # bottom edges, mirrored for the left and top, round a dark opening.
        src = np.asarray(chat).astype(float)
        h, w = src.shape[:2]
        e = 30
        right = src[:, w - e:]
        bottom = src[h - e:, :]
        well = np.zeros((200, 300, 4))
        well[:, :] = (6, 7, 8, 228)
        mid_rows = np.linspace(80, h - e - 1, 200).round().astype(int)
        mid_cols = np.linspace(100, w - e - 1, 300).round().astype(int)
        well[:, 300 - e:] = right[mid_rows]
        well[:, :e] = right[mid_rows][:, ::-1]
        well[200 - e:, :] = bottom[:, mid_cols]
        well[:e, :] = bottom[:, mid_cols][::-1]
        corner = src[h - e:, w - e:]
        well[200 - e:, 300 - e:] = corner
        well[200 - e:, :e] = corner[:, ::-1]
        well[:e, 300 - e:] = corner[::-1]
        well[:e, :e] = corner[::-1, ::-1]
        small = premul_resize(Image.fromarray(well.astype(np.uint8), "RGBA"), (210, 140))
        out["ForgeRivetWell"] = stretch_middle(small, (256, 128), (21, 21, 21, 21))
        # The rail: the riveted bar's middle, one stud, end caps left off
        # so it repeats.
        rail = kit.crop(FORGE_BOXES["rivet-rail"])
        out["ForgeRivetRail"] = premul_resize(rail, (512, 32))
    return out


def main():
    for name, art in forge_parts().items():
        save(art, name)
    save(bay(), "ClassicBay")
    for kind in ("menu", "bags"):
        art = banner(kind)
        if art is not None:
            save(art, "ClassicBanner" + kind.capitalize())
    for wall, spec in WALLS.items():
        name = wall.capitalize()
        wall_tile = tile(wall, spec)
        save(wall_tile, "Classic" + name)
        save(course(wall_tile), "Classic" + name + "Course")
        if spec.get("rim"):
            save(rim(wall), "Classic" + name + "Arch")
            basalt_parts(wall)
            for part, cut in (("Pilaster", pilaster), ("Crown", crown)):
                piece = cut(wall)
                if piece is not None:
                    save(piece, "Classic" + name + part)
            continue
        art, edge, centre = arch(wall, spec)
        art = ring(wall, centre) if source(wall, "ring") else art
        save(art, "Classic" + name + "Arch")
        save(edge, "Classic" + name + "Edge")
        block = post(wall)
        if block is not None:
            save(block, "Classic" + name + "Post")
        for part, cut in (("Tower", tower), ("Gate", gate), ("Window", window), ("Pilaster", pilaster), ("Panel", panel),
                          ("Walkway", walkway), ("Gatehouse", gatehouse)):
            piece = cut(wall)
            if piece is not None:
                save(piece, "Classic" + name + part)
        print("%s: arch centre row %.1f" % (wall, centre))


if __name__ == "__main__":
    main()
