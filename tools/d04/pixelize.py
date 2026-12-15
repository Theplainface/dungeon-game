#!/usr/bin/env python3
"""D04 pixel pipeline: turn AI-generated source stills into true-grid, palette-locked sprites.

Reproducible: same sources + same script = same PNGs. Run from the repo root:
    python3 tools/d04/pixelize.py            # original set  -> assets/d04/
    python3 tools/d04/pixelize.py --crisp    # crisp variant -> assets/d04/crisp/
Requires Pillow (pip install pillow).

Crisp variant (same sources, same sizes, same palette file):
  - quantizes to a 20-colour subset of the palette (CRISP_SUBSET), so fewer in-between ramp tones
    that read like anti-aliasing;
  - removes isolated single pixels (a pixel unlike all 8 neighbours takes the most common neighbour
    colour; stray opaque specks and pinholes in the silhouette are cleared/filled);
  - adds a 1 px selective outline around sprites (Gravewarden, beetle, card): each outline pixel is the
    darkest tone of the ramp it touches, so it reads dark but not flat black. Sprites grow by 1 px per
    side; the benchmark offsets them by (-1, -1) so they stay in place;
  - stamps the card title on a flat bone plate (no textured pixels behind the letters).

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
FULL_PALETTE = list(PALETTE)
_cache: dict = {}
CRISP = False

# 20 of the 36 palette colours: 2-6 tones per ramp instead of 4-9.
CRISP_SUBSET = [
    "07060f", "141228", "2b2550", "4b4580",   # indigo/black
    "1a2236", "3a4660", "56637e", "7a87a0", "a3afc2", "c8d3e0",   # slate/moon
    "e8dfc8", "7d6e56",                       # bone/earth
    "a04a1e", "f08a3a", "ffc870",             # ember
    "6a2ab8", "a24dff", "d4a8ff",             # mana purple
    "24804e", "4ce08a",                       # moss green
]
# Ramps, dark to light, for the selective outline (darkest member is the outline colour).
RAMPS = [
    ["000000", "07060f", "0b0a1a", "141228", "1f1a3c", "2b2550", "3a3366", "4b4580"],
    ["0b1020", "1a2236", "2a3450", "3a4660", "56637e", "7a87a0", "a3afc2", "c8d3e0", "ffffff", "5ce1e6"],
    ["4a3f33", "7d6e56", "b8a888", "e8dfc8"],
    ["5a2a12", "a04a1e", "f08a3a", "ffc870", "9c2f2a", "d9504a"],
    ["3d1670", "6a2ab8", "a24dff", "d4a8ff"],
    ["13402a", "24804e", "4ce08a", "b0ffd0"],
]


def nearest(c):
    if c not in _cache:
        r, g, b = c
        # weighted RGB distance (rough perceptual weighting)
        _cache[c] = min(PALETTE, key=lambda p: 2 * (p[0] - r) ** 2 + 4 * (p[1] - g) ** 2 + 3 * (p[2] - b) ** 2)
    return _cache[c]


def use_crisp() -> None:
    global CRISP, PALETTE, OUT
    CRISP = True
    PALETTE = [hexc(h) for h in CRISP_SUBSET]
    assert all(c in FULL_PALETTE for c in PALETTE), "crisp subset must come from the palette file"
    _cache.clear()
    OUT = os.path.join(OUT, "crisp")


def despeckle(im: Image.Image, passes: int = 2) -> Image.Image:
    """Replace pixels that match none of their 8 neighbours with the most common neighbour value."""
    w, h = im.size
    for _ in range(passes):
        src = im.load()
        out = im.copy()
        dst = out.load()
        changed = 0
        for y in range(h):
            for x in range(w):
                me = src[x, y]
                nb = [src[x + dx, y + dy] for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                      if (dx or dy) and 0 <= x + dx < w and 0 <= y + dy < h]
                if me in nb:
                    continue
                # transparent pixels at the image border stay transparent
                best = max(set(nb), key=nb.count)
                if nb.count(best) >= 3:
                    dst[x, y] = best
                    changed += 1
        im = out
        if not changed:
            break
    return im


def outline(im: Image.Image) -> Image.Image:
    """Grow 1 px per side; transparent pixels 4-adjacent to the sprite get the darkest tone of that ramp."""
    darkest = {}
    for ramp in RAMPS:
        for hx in ramp:
            darkest[hexc(hx)] = hexc(ramp[0]) if hexc(ramp[0]) in PALETTE or not CRISP else hexc("07060f")
    # in crisp mode the outline must stay inside the subset: map to its darkest subset member
    def dark_for(c):
        d = darkest.get(c, hexc("07060f"))
        return d if d in PALETTE else nearest_dark(d)
    src = Image.new("RGBA", (im.width + 2, im.height + 2), (0, 0, 0, 0))
    src.paste(im, (1, 1))
    out = src.copy()
    sp, dp = src.load(), out.load()
    for y in range(src.height):
        for x in range(src.width):
            if sp[x, y][3]:
                continue
            votes = []
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < src.width and 0 <= ny < src.height and sp[nx, ny][3]:
                    votes.append(dark_for(sp[nx, ny][:3]))
            if votes:
                dp[x, y] = max(set(votes), key=votes.count) + (255,)
    return out


def nearest_dark(c):
    """Darkest subset colour of similar hue: fall back to the darkest indigo."""
    for ramp in RAMPS:
        if any(hexc(h) == c for h in ramp):
            for h in ramp:
                if hexc(h) in PALETTE:
                    return hexc(h)
    return hexc("07060f")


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
    im = quantize(src.resize((w, height), Image.Resampling.BOX), alpha=True)
    return despeckle(im) if CRISP else im


def backdrop(path: str) -> Image.Image:
    src = Image.open(path).convert("RGB")
    im = quantize(src.resize((640, 360), Image.Resampling.BOX), alpha=False)
    return despeckle(im) if CRISP else im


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


def draw_text(im: Image.Image, text: str, cx: int, top: int, colour: str, plate: str | None = None) -> None:
    c = hexc(colour) + (255,)
    width = len(text) * 6 - 1
    x0 = cx - width // 2
    px = im.load()
    if plate:  # flat plate 2 px around the letters so no source texture sits behind them
        p = hexc(plate) + (255,)
        for y in range(top - 2, top + 9):
            for x in range(x0 - 2, x0 + width + 2):
                if px[x, y][3]:
                    px[x, y] = p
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
    import sys
    if "--crisp" in sys.argv:
        use_crisp()
    os.makedirs(OUT, exist_ok=True)
    edge = outline if CRISP else (lambda im: im)
    save(backdrop(os.path.join(SRC, "room.webp")), "room_crypt.png")
    save(backdrop(os.path.join(ROOT, "docs", "demo-plan", "media", "d04", "a2-menu.jpg")), "menu_a2.png")

    gw = pad_top(sprite("gravewarden", 190), 1)
    lantern_hi = {"f08a3a": "ffc870", "a04a1e": "f08a3a"}
    lantern_lo = {"ffc870": "f08a3a", "f08a3a": "a04a1e"}
    split = int(gw.height * 0.55)  # waist line: torso breathes, legs stay planted
    frames = [gw, shift_rows(gw, split, 1), swap(shift_rows(gw, split, 1), lantern_hi), swap(gw, lantern_lo)]
    for i, f in enumerate(frames):
        save(edge(f), f"gravewarden_idle_{i}.png")

    bt = pad_top(sprite("beetle", 100), 1)
    glow = {"a24dff": "d4a8ff", "6a2ab8": "a24dff", "4ce08a": "b0ffd0"}
    if CRISP:  # stay inside the subset: brighten the moss one step instead
        glow = {"a24dff": "d4a8ff", "6a2ab8": "a24dff", "24804e": "4ce08a"}
    bsplit = int(bt.height * 0.6)  # carapace bobs, claws stay planted
    bframes = [bt, shift_rows(bt, bsplit, 1), swap(shift_rows(bt, bsplit, 1), glow), swap(bt, glow)]
    for i, f in enumerate(bframes):
        save(edge(f), f"beetle_idle_{i}.png")

    card = sprite("card", 104)
    cx, cy = find_banner(card)
    if CRISP:
        draw_text(card, "BULWARK", cx, cy - 3, "141228", plate="e8dfc8")
    else:
        draw_text(card, "BULWARK", cx, cy - 3, "1f1a3c")
    save(edge(card), "card_bulwark.png")

    if not CRISP:  # particle sparks are tinted in Godot and shared by both sets
        save(spark(5), "spark_5.png")
        save(spark(3), "spark_3.png")


if __name__ == "__main__":
    main()
