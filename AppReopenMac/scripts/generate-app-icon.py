#!/usr/bin/env python3
"""Generate macOS App Icon master and iconset.

Master spec:
  - Canvas: 1024×1024, transparent background (RGBA)
  - Icon: solid single-color squircle + white window artwork
  - No gradient stack, no outline/stroke
  - Downscale master to all AppIcon.appiconset sizes
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 1024
SQUIRCLE_N = 5.0

ROOT = Path(__file__).resolve().parents[1]

# Single brand color (matches AccentColor)
BG_COLOR = (58, 123, 213)
# Grid tiles: lighter tint of same hue, not a second gradient layer
GRID_COLOR = (140, 185, 245)


def squircle_mask(size: int, exponent: float = SQUIRCLE_N) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    px = mask.load()
    half = size / 2.0
    for y in range(size):
        ny = (y - half + 0.5) / half
        for x in range(size):
            nx = (x - half + 0.5) / half
            if abs(nx) ** exponent + abs(ny) ** exponent <= 1.0:
                px[x, y] = 255
    return mask


def draw_windows(canvas: Image.Image, size: int) -> None:
    d = ImageDraw.Draw(canvas)

    margin = int(size * 0.14)
    inner = size - margin * 2
    w, h = int(inner * 0.82), int(inner * 0.62)
    r = max(18, size // 22)
    step = inner // 9
    ox = margin + (inner - w) // 2 - step
    oy = margin + (inner - h) // 2

    def window(box, fill=(255, 255, 255)):
        x0, y0, x1, y1 = box
        d.rounded_rectangle(box, radius=r, fill=fill + (255,))
        bar = int((y1 - y0) * 0.16)
        d.rounded_rectangle((x0, y0, x1, y0 + bar + 6), radius=r, fill=(248, 250, 255, 255))
        dot_y = y0 + bar // 2
        dot_x = x0 + r
        for i, c in enumerate([(255, 92, 88), (255, 185, 46), (68, 205, 90)]):
            cx = dot_x + i * (r + 2)
            d.ellipse((cx - 6, dot_y - 6, cx + 6, dot_y + 6), fill=c + (255,))

    window((ox, oy + step * 2, ox + w, oy + step * 2 + h), (245, 247, 252))
    window((ox + step, oy + step, ox + step + w, oy + step + h), (250, 251, 255))
    front = (ox + step * 2, oy, ox + step * 2 + w, oy + h)
    window(front)

    x0, y0, x1, y1 = front
    top = y0 + int((y1 - y0) * 0.16) + 24
    pad = int(size * 0.032)
    gw, gh = x1 - x0 - pad * 2, y1 - top - pad
    cell = min(gw, gh) // 3 - 12
    gap = 12
    sx = x0 + pad + (gw - (3 * cell + 2 * gap)) // 2
    sy = top + (gh - (3 * cell + 2 * gap)) // 2
    for row in range(3):
        for col in range(3):
            gx = sx + col * (cell + gap)
            gy = sy + row * (cell + gap)
            d.rounded_rectangle(
                (gx, gy, gx + cell, gy + cell),
                radius=max(8, cell // 4),
                fill=GRID_COLOR + (255,),
            )


def compose_master(size: int = SIZE) -> Image.Image:
    mask = squircle_mask(size)

    # Solid fill inside squircle only — no second color layer, no stroke
    solid = Image.new("RGBA", (size, size), BG_COLOR + (255,))
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(solid, mask=mask)

    draw_windows(canvas, size)

    # Clip to squircle; transparent outside, no fringe
    r, g, b, _ = canvas.split()
    alpha = mask.copy()
    return Image.merge("RGBA", (r, g, b, alpha))


def export_iconset(master: Image.Image, out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    sizes = [
        (16, "icon_16x16.png"),
        (32, "icon_16x16@2x.png"),
        (32, "icon_32x32.png"),
        (64, "icon_32x32@2x.png"),
        (128, "icon_128x128.png"),
        (256, "icon_128x128@2x.png"),
        (256, "icon_256x256.png"),
        (512, "icon_256x256@2x.png"),
        (512, "icon_512x512.png"),
        (1024, "icon_512x512@2x.png"),
    ]
    for px, name in sizes:
        master.resize((px, px), Image.Resampling.LANCZOS).save(out_dir / name, "PNG", optimize=True)


def main() -> None:
    master = compose_master(SIZE)
    assets = ROOT / "assets"
    assets.mkdir(exist_ok=True)

    master_path = assets / "app-icon-master-1024.png"
    master.save(master_path, "PNG", optimize=True)

    iconset = ROOT / "AppReopen" / "Assets.xcassets" / "AppIcon.appiconset"
    export_iconset(master, iconset)

    px = master.load()
    print(f"master: {master_path} ({master.size[0]}×{master.size[1]} RGBA)")
    print(f"corner alpha: {px[0,0][3]}, {px[512,512][3]}")


if __name__ == "__main__":
    main()
