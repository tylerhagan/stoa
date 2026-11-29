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
    # opening: the opening's radius in the arch painting; line: its trim
    # line's rows; clean: a column of the line with no rivet on it.
    "stone": dict(rows=(0, 885), size=(512, 256), level=56, contrast=0.8,
                  opening=210.0, line=(502, 521), clean=120),
    # Four planks of the painting's seven and a half and both iron bands:
    # twice the stone's width so the knots repeat less.
    "timber": dict(rows=(117, 590), size=(1024, 256), level=42, contrast=0.9,
                   opening=263.0, line=(598, 643), clean=170),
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


def fit_circle(alpha, below):
    """The ring's outer circle, from its outline under the trim line."""
    pts = []
    for y in range(below, alpha.shape[0]):
        xs = np.where(alpha[y] > 128)[0]
        if len(xs):
            pts += [(xs.min(), y), (xs.max(), y)]
    p = np.array(pts, float)
    a = np.c_[2 * p[:, 0], 2 * p[:, 1], np.ones(len(p))]
    cx, cy, c = np.linalg.lstsq(a, (p ** 2).sum(1), rcond=None)[0]
    return cx, cy


def arch(wall, spec):
    im = Image.open(os.path.join(SOURCE, "classic-" + wall + "-arch.png")).convert("RGBA")
    # The cut-out left a bright fringe on the painting's outline: pull the
    # outline in a pixel and soften it.
    r, g, b, alpha = im.split()
    alpha = alpha.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    im = Image.merge("RGBA", (r, g, b, alpha))
    line = (spec["line"][0] + spec["line"][1]) / 2
    cx, cy = fit_circle(np.asarray(alpha), int(line) + 40)
    scale = OPENING / spec["opening"]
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
    return c, edge, centre_row


def main():
    for wall, spec in WALLS.items():
        name = wall.capitalize()
        save(tile(wall, spec), "Classic" + name)
        art, edge, centre = arch(wall, spec)
        save(art, "Classic" + name + "Arch")
        save(edge, "Classic" + name + "Edge")
        print("%s: arch centre row %.1f" % (wall, centre))


if __name__ == "__main__":
    main()
