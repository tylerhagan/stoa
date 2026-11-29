"""Stand-in art for the Classic style's console, until Tyler's paintings.

    python3 Tools/art/classic_parts.py [Media/Textures]

Draws, for each material (Stone: dressed grey blocks with gold trim;
Timber: dark planks bound with iron):
  Classic<Mat>.tga        512x256 tile, drawn one texel per screen pixel
                          under the console (Console.lua BuildArt)
  Classic<Mat>Edge.tga    16x64, the moulding along the console's top edge,
                          on the rows of ConsoleEdge.tga (line at row 43)
  Classic<Mat>Arch.tga    512x512, the raised arch over the portrait, on
                          the rows of ConsoleMedallion.tga (top line at row
                          263, the ring's centre at 267.6, ring radius 106),
                          half its width: the trim's long line needs no stone
and the shared white-with-alpha trim, tinted in game (gold for Stone by the
theme's accent, iron for Timber):
  ClassicEdgeLines.tga, ClassicArchLines.tga
Textures need a full game restart to load.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "Media/Textures"
rng = np.random.default_rng(7)

TILE_W, TILE_H = 512, 256
MED_W, MED_H = 1024, 512
CX, CY = MED_W / 2 - 0.5, 267.6
RING = 106          # the portrait ring's radius, as Leather's
ARCH = 152          # the arch stone's outer radius
ARCH_W = 512        # the arch stone's canvas width
LINE = 263          # the top trim's row in the arch texture
EDGE_LINE = 43      # and in the edge strip


def save(arr, name):
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    img.save(os.path.join(OUT, name + ".tga"), compression=None)


def noise(w, h, blur, wrap=True):
    n = rng.random((h, w))
    img = Image.fromarray((n * 255).astype(np.uint8))
    if wrap:
        # Blur a 3x3 tiling so the noise wraps without a seam.
        big = Image.new("L", (w * 3, h * 3))
        for i in range(3):
            for j in range(3):
                big.paste(img, (i * w, j * h))
        big = big.filter(ImageFilter.GaussianBlur(blur))
        img = big.crop((w, h, 2 * w, 2 * h))
    else:
        img = img.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(img).astype(float) / 255
    return (a - a.mean()) / (a.std() + 1e-6)


def stone_tile():
    w, h = TILE_W, TILE_H
    rows = 4
    rh = h // rows
    base = np.array([58, 56, 52], float)
    y, x = np.mgrid[0:h, 0:w]
    tone = np.zeros((h, w))
    shade = np.zeros((h, w))
    for r in range(rows):
        # Blocks of uneven width filling the tile exactly, each course
        # shifted, so the wall wraps without a seam.
        widths = rng.integers(150, 230, 3)
        widths[-1] += w - widths.sum()
        cuts = np.concatenate([[0], np.cumsum(widths)])
        offset = int(rng.integers(0, w))
        top = r * rh
        band = slice(top, top + rh)
        xs = (x[band] - offset) % w
        idx = np.searchsorted(cuts, xs, side="right") - 1
        left = cuts[idx]
        bw = widths[idx]
        dx = xs - left
        dy = y[band] - top
        tones = rng.normal(0, 7, len(widths))
        tone[band] = tones[idx]
        s = np.zeros(dx.shape)
        s += (dy < 3) * 12 + (dx < 3) * 7 - (dy > rh - 4) * 16 - (dx > bw - 4) * 11
        s -= ((dy < 1) | (dx < 1)) * 34
        shade[band] = s
    grain = noise(w, h, 1.2) * 4 + noise(w, h, 6) * 5
    out = np.zeros((h, w, 3))
    for c in range(3):
        out[..., c] = base[c] + tone + shade + grain
    alpha = np.full((h, w, 1), 255.0)
    return np.concatenate([out, alpha], 2)


def timber_tile(bands=True):
    w, h = TILE_W, TILE_H
    planks = 8
    ph = h // planks
    base = np.array([52, 36, 23], float)
    y, x = np.mgrid[0:h, 0:w]
    streak = noise(w, h * 1, 0.8)
    # Grain runs along the plank: stretch the noise sideways.
    grain = np.asarray(Image.fromarray(((streak - streak.min()) / np.ptp(streak) * 255).astype(np.uint8)).resize((w // 16, h)).resize((w, h), Image.BICUBIC)).astype(float)
    grain = (grain - grain.mean()) / (grain.std() + 1e-6)
    out = np.zeros((h, w, 3))
    tone = np.zeros((h, w))
    shade = np.zeros((h, w))
    for p in range(planks):
        top = p * ph
        band = (y >= top) & (y < top + ph)
        tone[band] = rng.normal(0, 5)
        dy = y - top
        shade[band & (dy < 2)] += 9
        shade[band & (dy > ph - 3)] -= 18
        shade[band & (dy < 1)] -= 26
    # Two iron bands across the planks, with rivets.
    iron = np.zeros((h, w), bool)
    for bx in ((110, 366) if bands else ()):
        iron |= (x >= bx) & (x < bx + 34)
    for c in range(3):
        out[..., c] = base[c] * (1 + 0.0) + tone + shade + grain * 5 * (1 + c * 0.0)
    metal = np.array([46, 47, 49], float)
    for c in range(3):
        out[..., c][iron] = metal[c] + noise(w, h, 1.0)[iron] * 4
    for bx in ((110, 366) if bands else ()):
        out[:, bx:bx + 2] += 18
        out[:, bx + 32:bx + 34] -= 20
        for ry in range(ph // 2, h, ph * 2):
            d = np.hypot(x - (bx + 17), y - ry)
            rivet = d < 5
            light = np.clip(1 - np.hypot(x - (bx + 15), y - (ry - 2)) / 5, 0, 1)
            for c in range(3):
                out[..., c][rivet] = 70 + light[rivet] * 60
    alpha = np.full((h, w, 1), 255.0)
    return np.concatenate([out, alpha], 2)


def soft_mask(dist, width=1.2):
    """1 inside (dist < 0), fading to 0 over `width` texels outside."""
    return np.clip(0.5 - dist / width, 0, 1)


def arch_shape(width=MED_W):
    """Signed distance (negative inside) to the arch stone: a disc of
    radius ARCH round the ring, with shoulders sweeping down into the top
    line on either side."""
    y, x = np.mgrid[0:MED_H, 0:width].astype(float)
    x += (MED_W - width) / 2
    disc = np.hypot(x - CX, y - CY) - ARCH
    # Shoulders: above the line, out to SPAN either side, their top a
    # smooth curve from the arch's flank down to the line.
    span = 240
    t = np.clip((np.abs(x - CX) - 60) / (span - 60), 0, 1)
    top = LINE - (1 - t) ** 2 * (CY - 116 - (LINE - CY)) - 4 * (1 - t)
    shoulder = np.maximum(top - y, y - (LINE + 2))
    shoulder = np.where(np.abs(x - CX) > span, 99, shoulder)
    return np.minimum(disc, shoulder), x, y


def arch(tile):
    d, x, y = arch_shape(ARCH_W)
    inside = soft_mask(d)
    # The stone's face: the tile itself, lifted a touch so the arch stands
    # forward of the wall, darker toward its rim.
    face = tile[(y.astype(int)) % TILE_H, (x.astype(int) + 300) % TILE_W, :3].copy()
    rim = np.clip(-d / 14, 0, 1)
    face *= (0.82 + 0.28 * rim)[..., None]
    # Voussoir joints: radial cuts through the arch above the ring.
    ang = np.degrees(np.arctan2(y - CY, x - CX))
    r = np.hypot(x - CX, y - CY)
    joint = (np.abs(((ang + 180) % 18) - 9) > 8.4) & (r > RING + 8) & (r < ARCH - 2) & (y < CY)
    face[joint] *= 0.55
    # The portrait's recess: dark inside the ring.
    hole = r < RING - 2
    face[hole] = np.array([14, 13, 12])
    out = np.zeros((MED_H, ARCH_W, 4))
    out[..., :3] = face
    out[..., 3] = inside * 255
    # A soft shadow cast down onto the wall below the arch.
    shadow = np.clip(1 - np.maximum(d, 0) / 10, 0, 1) * 0.5 * (y > LINE)
    sh = (1 - inside) * shadow
    out[..., 3] = np.maximum(out[..., 3], sh * 255)
    out[..., :3] = np.where((inside > 0)[..., None], out[..., :3], 0)
    return out


def arch_lines():
    d, x, y = arch_shape()
    r = np.hypot(x - CX, y - CY)
    a = np.zeros((MED_H, MED_W))
    # The ring round the portrait, doubled like Leather's brass.
    a = np.maximum(a, soft_mask(np.abs(r - RING) - 3.0))
    a = np.maximum(a, soft_mask(np.abs(r - (RING + 9)) - 1.0) * 0.8)
    # The arch's outline, above the top line.
    a = np.maximum(a, soft_mask(np.abs(d + 2.5) - 1.6) * (y < LINE + 1))
    # The top line across the whole texture, fading at its ends into the
    # edge strip's own line.
    fade = np.clip(np.minimum(x, MED_W - 1 - x) / 24, 0, 1)
    a = np.maximum(a, soft_mask(np.abs(y - LINE) - 1.6) * fade * (r > ARCH - 3))
    # A keystone diamond at the arch's crown.
    kd = np.abs(x - CX) + np.abs(y - (CY - ARCH + 2)) * 1.3 - 12
    a = np.maximum(a, soft_mask(kd))
    out = np.zeros((MED_H, MED_W, 4))
    out[..., :3] = 255
    out[..., 3] = a * 255
    return out


def edge(tile, line_rows=True):
    w, h = 16, 64
    y = np.arange(h)[:, None].repeat(w, 1).astype(float)
    out = np.zeros((h, w, 4))
    # The moulding: a band of the material over the top line, rounded by light.
    band = (y >= 36) & (y < 52)
    col = tile[40:40 + h, 0:w, :3]
    light = np.clip(1.25 - (y - 36) / 20, 0.6, 1.25)
    out[..., :3] = col * light[..., None]
    out[..., 3] = band * 255
    # Shadow under the moulding onto the wall.
    under = (y >= 52) & (y < 60)
    out[..., 3] = np.where(under, (1 - (y - 52) / 8) * 120, out[..., 3])
    out[..., :3] = np.where(under[..., None], 0, out[..., :3])
    return out


def edge_lines():
    w, h = 16, 64
    y = np.arange(h)[:, None].repeat(w, 1).astype(float)
    a = np.maximum(soft_mask(np.abs(y - EDGE_LINE) - 1.6), soft_mask(np.abs(y - 37) - 0.6) * 0.7)
    out = np.zeros((h, w, 4))
    out[..., :3] = 255
    out[..., 3] = a * 255
    return out


def main():
    stone = stone_tile()
    # The arch is one timber piece: no iron bands across its face.
    for name, tile, face in (("Stone", stone, stone), ("Timber", timber_tile(), None)):
        if face is None:
            rng.bit_generator.state = np.random.default_rng(11).bit_generator.state
            face = timber_tile(bands=False)
        save(tile, "Classic" + name)
        save(edge(tile), "Classic" + name + "Edge")
        save(arch(face), "Classic" + name + "Arch")
    save(arch_lines(), "ClassicArchLines")
    save(edge_lines(), "ClassicEdgeLines")


if __name__ == "__main__":
    main()
