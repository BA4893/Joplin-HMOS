#!/usr/bin/env python3
"""Generate neutral note-sheet launcher art for the Joplin HarmonyOS port.

The project deliberately does not bundle Joplin's logo. The launcher art is a
simple white sheet with cut-out text lines on a slate gradient.

Usage:
    python3 tools/generate_app_icon.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
TOP_LEFT = (72, 88, 114)
BOTTOM_RIGHT = (26, 35, 49)


def gradient(size: int) -> Image.Image:
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            t = min(1.0, (y / (size - 1)) * 0.68 + (x / (size - 1)) * 0.32)
            pixels[x, y] = tuple(
                int(TOP_LEFT[i] + (BOTTOM_RIGHT[i] - TOP_LEFT[i]) * t) for i in range(3)
            )
    return image


def page_glyph(size: int = 1024, scale: float = 1.0) -> Image.Image:
    """White note sheet with a folded corner and transparent text lines."""
    supersample = 3
    full = size * supersample
    factor = (size / 1024) * scale * supersample
    page_w = int(410 * factor)
    page_h = int(520 * factor)
    left = (full - page_w) // 2
    top = (full - page_h) // 2
    right = left + page_w
    bottom = top + page_h
    radius = int(30 * factor)
    fold = int(86 * factor)

    mask = Image.new("L", (full, full), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((left, top, right, bottom), radius=radius, fill=255)
    # Remove the top-right corner so it reads as a folded page.
    draw.polygon(
        [(right - fold, top - 1), (right + 1, top - 1), (right + 1, top + fold)],
        fill=0,
    )
    line_height = int(24 * factor)
    line_radius = line_height // 2
    for offset in (int(205 * factor), int(280 * factor), int(355 * factor)):
        draw.rounded_rectangle(
            (
                left + int(70 * factor),
                top + offset,
                right - int(70 * factor),
                top + offset + line_height,
            ),
            radius=line_radius,
            fill=0,
        )
    # A shorter final line.
    draw.rounded_rectangle(
        (
            left + int(70 * factor),
            top + int(430 * factor),
            left + int(250 * factor),
            top + int(430 * factor) + line_height,
        ),
        radius=line_radius,
        fill=0,
    )

    page = Image.new("RGBA", (full, full), (255, 255, 255, 0))
    page.putalpha(mask)
    shadow = Image.new("RGBA", (full, full), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_draw.rounded_rectangle(
        (left, top + int(22 * factor), right, bottom + int(22 * factor)),
        radius=radius,
        fill=(0, 0, 0, 70),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(18 * factor)))
    combined = Image.alpha_composite(shadow, page)
    # Folded flap.
    flap = ImageDraw.Draw(combined)
    flap.polygon(
        [
            (right - fold, top),
            (right - fold, top + fold),
            (right, top + fold),
        ],
        fill=(198, 208, 220, 255),
    )
    return combined.resize((size, size), Image.LANCZOS)


def rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size - 1, size - 1), radius=radius, fill=255
    )
    return mask


def save(image: Image.Image, relative: str) -> None:
    target = ROOT / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target)
    print("wrote", relative, image.size)


def main() -> None:
    background = gradient(1024)
    save(background, "AppScope/resources/base/media/background.png")
    for module in ("desktop-entry", "mobile-entry"):
        save(background, f"{module}/src/main/resources/base/media/background.png")

    foreground = page_glyph(1024, 1.05)
    save(foreground, "AppScope/resources/base/media/foreground.png")
    for module in ("desktop-entry", "mobile-entry"):
        save(foreground, f"{module}/src/main/resources/base/media/foreground.png")

    icon = gradient(144).convert("RGBA")
    icon.putalpha(rounded_mask(144, 34))
    icon.alpha_composite(page_glyph(144, 1.12))
    for module in ("desktop-entry", "mobile-entry"):
        save(icon, f"{module}/src/main/resources/base/media/startIcon.png")


if __name__ == "__main__":
    main()
