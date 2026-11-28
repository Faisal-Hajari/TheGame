"""2D sprite helpers. Run with: uv run --with pillow sprite_tool.py <command> ...

Commands:
  sheet OUT.png FRAME.png [FRAME.png ...] [--cols N]
      Pack equal-size frames left-to-right, top-to-bottom. Prints the hframes/vframes
      and frame size to use in Sprite2D / SpriteFrames.
  check IMG.png [--palette PAL.hex] [--max-colors N] [--grid N]
      Pixel-art lint: colour count, colours outside a palette (.hex = one RRGGBB per
      line, as exported by Lospec), semi-transparent pixels (break crisp edges),
      size not a multiple of the tile grid. Exit 1 if any check fails.
  preview IMG.png OUT.png [--scale N]
      Nearest-neighbour upscale (default x8) on a checkerboard, for looking at small
      sprites without blur.
"""

import argparse
import math
import sys

from PIL import Image


def cmd_sheet(a: argparse.Namespace) -> int:
    frames = [Image.open(p).convert("RGBA") for p in a.frames]
    w, h = frames[0].size
    bad = [p for p, f in zip(a.frames, frames) if f.size != (w, h)]
    if bad:
        print(f"frames differ in size from {w}x{h}: {', '.join(bad)}")
        return 1
    cols = a.cols or len(frames)
    rows = math.ceil(len(frames) / cols)
    sheet = Image.new("RGBA", (cols * w, rows * h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, ((i % cols) * w, (i // cols) * h))
    sheet.save(a.out)
    print(f"{a.out}: {sheet.width}x{sheet.height}, frame {w}x{h}, hframes={cols} vframes={rows}, {len(frames)} frames")
    return 0


def load_palette(path: str) -> set[tuple[int, int, int]]:
    pal = set()
    for line in open(path, encoding="utf-8"):
        line = line.strip().lstrip("#")
        if len(line) >= 6:
            pal.add(tuple(int(line[i:i + 2], 16) for i in (0, 2, 4)))
    return pal


def cmd_check(a: argparse.Namespace) -> int:
    img = Image.open(a.img).convert("RGBA")
    getter = getattr(img, "get_flattened_data", None) or img.getdata  # Pillow 12+ renamed it
    px = list(getter())
    opaque = [p for p in px if p[3] == 255]
    semi = sum(1 for p in px if 0 < p[3] < 255)
    colours = {p[:3] for p in opaque}
    ok = True
    print(f"{a.img}: {img.width}x{img.height}, {len(colours)} opaque colours, {semi} semi-transparent pixels")
    if semi:
        print("FAIL: semi-transparent pixels (anti-aliased edges); pixel art should use alpha 0 or 255")
        ok = False
    if a.max_colors and len(colours) > a.max_colors:
        print(f"FAIL: {len(colours)} colours > limit {a.max_colors}")
        ok = False
    if a.palette:
        pal = load_palette(a.palette)
        off = colours - pal
        if off:
            sample = ", ".join("#%02x%02x%02x" % c for c in sorted(off)[:8])
            print(f"FAIL: {len(off)} colours not in palette, e.g. {sample}")
            ok = False
    if a.grid and (img.width % a.grid or img.height % a.grid):
        print(f"FAIL: size is not a multiple of the {a.grid}px grid")
        ok = False
    if ok:
        print("ok")
    return 0 if ok else 1


def cmd_preview(a: argparse.Namespace) -> int:
    img = Image.open(a.img).convert("RGBA")
    big = img.resize((img.width * a.scale, img.height * a.scale), Image.NEAREST)
    bg = Image.new("RGBA", big.size)
    cell = max(a.scale, 8)
    for y in range(0, big.height, cell):
        for x in range(0, big.width, cell):
            shade = 200 if (x // cell + y // cell) % 2 else 160
            bg.paste((shade, shade, shade, 255), (x, y, x + cell, y + cell))
    bg.alpha_composite(big)
    bg.save(a.out)
    print(f"{a.out}: {bg.width}x{bg.height}")
    return 0


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("sheet")
    s.add_argument("out")
    s.add_argument("frames", nargs="+")
    s.add_argument("--cols", type=int, default=0)
    c = sub.add_parser("check")
    c.add_argument("img")
    c.add_argument("--palette")
    c.add_argument("--max-colors", type=int, default=0)
    c.add_argument("--grid", type=int, default=0)
    v = sub.add_parser("preview")
    v.add_argument("img")
    v.add_argument("out")
    v.add_argument("--scale", type=int, default=8)
    a = p.parse_args()
    return {"sheet": cmd_sheet, "check": cmd_check, "preview": cmd_preview}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
