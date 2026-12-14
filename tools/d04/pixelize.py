#!/usr/bin/env python3
"""D04 pixel pipeline: turn AI-generated source stills into true-grid, palette-locked sprites.

Reproducible: same sources + same script = same PNGs. Run from the repo root:
    python3 tools/d04/pixelize.py
Requires Pillow (pip install pillow). Writes into assets/d04/.

Steps per asset:
  1. (sprites) crop to the opaque bounding box of the source alpha.
  2. downscale with a box (area-average) filter to the target pixel size on the 640x360 base grid.
  3. alpha threshold at 50% (pixels are either fully opaque or fully transparent).
  4. map every opaque pixel to the nearest colour of assets/d04/moonlit_palette.hex (no dithering).
  5. build idle frames by whole-pixel shifts and palette swaps, so frames stay palette-only.
"""
from __future__ import annotations
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "tools", "d04", "source")
OUT = os.path.join(ROOT, "assets", "d04")
PALETTE_FILE = os.path.join(OUT, "moonlit_palette.hex")


def load_palette() -> list[tuple[int, int, int]]:
    cols = []
    with open(PALETTE_FILE) as fh:
        for line in fh:
            line = line.strip()
            if line:
                cols.append(tuple(int(line[i:i + 2], 16) for i in (0, 2, 4)))
    return cols


PALETTE = load_palette()
_cache: dict = {}


def nearest(c):
    if c not in _cache:
        r, g, b = c
        # weighted RGB distance (rough perceptual weighting)
        _cache[c] = min(PALETTE, key=lambda p: 2 * (p[0] - r) ** 2 + 4 * (p[1] - g) ** 2 + 3 * (p[2] - b) ** 2)
    return _cache[c]


def quantize(im: Image.Image, alpha: bool) -> Image.Image:
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if alpha and a < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = nearest((r, g, b)) + (255,)
    return im


def sprite(name: str, height: int) -> Image.Image:
    src = Image.open(os.path.join(SRC, name + ".webp")).convert("RGBA")
    a = src.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    src = src.crop(a.getbbox())
    w = max(1, round(src.width * height / src.height))
    return quantize(src.resize((w, height), Image.Resampling.BOX), alpha=True)


def backdrop(path: str) -> Image.Image:
    src = Image.open(path).convert("RGB")
    return quantize(src.resize((640, 360), Image.Resampling.BOX), alpha=False)


def hexc(h: str):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def swap(im: Image.Image, mapping: dict[str, str]) -> Image.Image:
    m = {hexc(k): hexc(v) for k, v in mapping.items()}
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in m:
                px[x, y] = m[(r, g, b)] + (255,)
    return out


def shift_rows(im: Image.Image, split_y: int, dy: int) -> Image.Image:
    """Move rows above split_y down by dy whole pixels (a 'breath'); rows below stay put."""
    top = im.crop((0, 0, im.width, split_y))
    out = im.copy()
    out.paste((0, 0, 0, 0), (0, 0, im.width, split_y))
    out.paste(top, (0, dy), top)
    return out


def pad_top(im: Image.Image, n: int) -> Image.Image:
    out = Image.new("RGBA", (im.width, im.height + n), (0, 0, 0, 0))
    out.paste(im, (0, n))
    return out


# 5x7 bitmap glyphs for the placeholder title (only the letters we need).
GLYPHS = {
    "B": ["1111.", "1...1", "1...1", "1111.", "1...1", "1...1", "1111."],
    "U": ["1...1", "1...1", "1...1", "1...1", "1...1", "1...1", ".111."],
    "L": ["1....", "1....", "1....", "1....", "1....", "1....", "11111"],
    "W": ["1...1", "1...1", "1...1", "1.1.1", "1.1.1", "11.11", "1...1"],
    "A": [".111.", "1...1", "1...1", "11111", "1...1", "1...1", "1...1"],
    "R": ["1111.", "1...1", "1...1", "1111.", "1.1..", "1..1.", "1...1"],
    "K": ["1...1", "1..1.", "1.1..", "11...", "1.1..", "1..1.", "1...1"],
}


def draw_text(im: Image.Image, text: str, cx: int, top: int, colour: str) -> None:
    c = hexc(colour) + (255,)
    width = len(text) * 6 - 1
    x0 = cx - width // 2
    px = im.load()
    for i, ch in enumerate(text):
        for y, row in enumerate(GLYPHS[ch]):
            for x, bit in enumerate(row):
                if bit == "1":
                    px[x0 + i * 6 + x, top + y] = c


def find_banner(card: Image.Image) -> tuple[int, int]:
    """Locate the blank bone-coloured title ribbon: the row band in the top 30% with most bone pixels."""
    bone = {hexc("e8dfc8"), hexc("b8a888")}
    px = card.load()
    best = []
    for y in range(int(card.height * 0.3)):
        n = sum(1 for x in range(card.width) if px[x, y][3] and px[x, y][:3] in bone)
        best.append((n, y))
    rows = sorted(y for n, y in sorted(best, reverse=True)[:7])
    return card.width // 2, (rows[0] + rows[-1]) // 2


def spark(size: int) -> Image.Image:
    """Tiny pixel spark (white core, silver arms); tinted by particle colour in Godot."""
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = size // 2
    for i in range(size):
        im.putpixel((i, c), hexc("a3afc2") + (255,))
        im.putpixel((c, i), hexc("a3afc2") + (255,))
    im.putpixel((c, c), (255, 255, 255, 255))
    if size >= 5:
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            im.putpixel((c + d[0], c + d[1]), hexc("c8d3e0") + (255,))
    return im


def save(im: Image.Image, name: str) -> None:
    path = os.path.join(OUT, name)
    im.save(path, optimize=True)
    print(f"{name:32s} {im.width}x{im.height}  {os.path.getsize(path)} bytes")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(backdrop(os.path.join(SRC, "room.webp")), "room_crypt.png")
    save(backdrop(os.path.join(ROOT, "docs", "demo-plan", "media", "d04", "a2-menu.jpg")), "menu_a2.png")

    gw = pad_top(sprite("gravewarden", 190), 1)
    lantern_hi = {"f08a3a": "ffc870", "a04a1e": "f08a3a"}
    lantern_lo = {"ffc870": "f08a3a", "f08a3a": "a04a1e"}
    split = int(gw.height * 0.55)  # waist line: torso breathes, legs stay planted
    frames = [gw, shift_rows(gw, split, 1), swap(shift_rows(gw, split, 1), lantern_hi), swap(gw, lantern_lo)]
    for i, f in enumerate(frames):
        save(f, f"gravewarden_idle_{i}.png")

    bt = pad_top(sprite("beetle", 100), 1)
    glow = {"a24dff": "d4a8ff", "6a2ab8": "a24dff", "4ce08a": "b0ffd0"}
    bsplit = int(bt.height * 0.6)  # carapace bobs, claws stay planted
    bframes = [bt, shift_rows(bt, bsplit, 1), swap(shift_rows(bt, bsplit, 1), glow), swap(bt, glow)]
    for i, f in enumerate(bframes):
        save(f, f"beetle_idle_{i}.png")

    card = sprite("card", 104)
    cx, cy = find_banner(card)
    draw_text(card, "BULWARK", cx, cy - 3, "1f1a3c")
    save(card, "card_bulwark.png")

    save(spark(5), "spark_5.png")
    save(spark(3), "spark_3.png")


if __name__ == "__main__":
    main()
