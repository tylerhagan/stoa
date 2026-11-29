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
from PIL import Image, ImageFilter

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
    "stone": dict(rows=(0, 885), size=(512, 256), level=56, contrast=0.8,
                  line=(436, 451), clean=120),
    # Four planks of the painting's seven and a half and both iron bands:
    # twice the stone's width so the knots repeat less.
    "timber": dict(rows=(117, 590), size=(1024, 256), level=42, contrast=0.9,
                   line=(470, 497), clean=170),
}


def save(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".tga"), compression=None)


def tile(wall, spec):
    im = Image.open(os.path.join(SOURCE, "classic-" + wall + ".png")).convert("RGB")
    w, h = spec["size"]
    im = im.crop((0, spec["rows"][0], im.width, spec["rows"][1])).resize((w, h), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    mean = a.mean()
    a = (a - mean) * spec["contrast"] * (spec["level"] / mean) + spec["level"]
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
    c[..., :3] = np.where(al > 0, c[..., :3] * 255 / np.maximum(al, 1), 0)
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
# The block's light against its darkened wall.
POST_SHADE = {"stone": 0.62, "timber": 0.85}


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


def main():
    for wall, spec in WALLS.items():
        name = wall.capitalize()
        save(tile(wall, spec), "Classic" + name)
        art, edge, centre = arch(wall, spec)
        save(art, "Classic" + name + "Arch")
        save(edge, "Classic" + name + "Edge")
        block = post(wall)
        if block is not None:
            save(block, "Classic" + name + "Post")
        print("%s: arch centre row %.1f" % (wall, centre))


if __name__ == "__main__":
    main()
