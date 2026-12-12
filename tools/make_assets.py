#!/usr/bin/env python3
"""Generate the কর্য logo + Android launcher icons for Qard Hasanah.

Design (approved by the user 2026-12-12, HisabBoi-style family, original mark):
emerald gradient (#0B8A5F -> #10B981) rounded square, faint white circle
accent top-right, white কর্য in Noto Serif Bengali Bold centered, white
rounded ledger bars above and below the word.

Outputs (relative to repo root):
  assets/icon/logo.png                              512x512, transparent corners
  android-icons/res/mipmap-*/ic_launcher.png        48/72/96/144/192 legacy icons
  android-icons/res/mipmap-*/ic_launcher_foreground.png  108/162/216/324/432
  android-icons/res/mipmap-anydpi-v26/ic_launcher.xml    adaptive icon
  android-icons/res/values/ic_launcher_background.xml    background color

Usage: python3 tools/make_assets.py [--font /path/to/NotoSerifBengali-Bold.ttf]
Requires Pillow with libraqm (Bengali conjunct shaping for কর্য).
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw, ImageFont, features

TOP = (11, 138, 95)      # #0B8A5F
BOT = (16, 185, 129)     # #10B981
BG_COLOR = "#0E9F6E"     # adaptive-icon background (mid emerald)
WORD = "কর্য"

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_bold_font(font_path, px):
    font = ImageFont.truetype(font_path, px)
    try:
        # Variable font (google/fonts NotoSerifBengali[wdth,wght]):
        # axes are Weight then Width; Bold = wght 700, normal width.
        font.set_variation_by_axes([700, 100])
    except Exception:
        pass  # static Bold TTF: nothing to set
    return font


def draw_word_group(draw, size, font_path, scale=1.0):
    """Draw bars + কর্য centered in a size x size canvas. scale<1 shrinks the
    group toward the center (adaptive-icon safe zone)."""
    font_px = int(size * 0.371 * scale)          # 190px at 512 in the preview
    font = load_bold_font(font_path, font_px)
    bbox = draw.textbbox((0, 0), WORD, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    bar_w = size * 0.273 * scale                 # 140 at 512
    bar_h = max(2.0, size * 0.039 * scale)       # 20 at 512
    gap = size * 0.094 * scale                   # 48 at 512
    group_h = bar_h + gap + th + gap + bar_h
    gy = (size - group_h) / 2
    cx = size / 2
    white = (255, 255, 255, 255)
    draw.rounded_rectangle(
        [cx - bar_w / 2, gy, cx + bar_w / 2, gy + bar_h],
        radius=bar_h / 2, fill=white)
    draw.text(((size - tw) / 2 - bbox[0], gy + bar_h + gap - bbox[1]),
              WORD, font=font, fill=white)
    draw.rounded_rectangle(
        [cx - bar_w / 2, gy + bar_h + gap + th + gap,
         cx + bar_w / 2, gy + bar_h + gap + th + gap + bar_h],
        radius=bar_h / 2, fill=white)


def make_logo(size, font_path):
    """Full logo: gradient rounded square + circle accent + word group."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / size
        d.line([(0, y), (size, y)],
               fill=tuple(int(TOP[i] + (BOT[i] - TOP[i]) * t) for i in range(3)))
    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(overlay).ellipse(
        [size * 0.60, -size * 0.30, size * 1.28, size * 0.38],
        fill=(255, 255, 255, 26))
    img = Image.alpha_composite(img, overlay)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size, size], radius=int(size * 0.22), fill=255)
    img.putalpha(mask)
    draw_word_group(ImageDraw.Draw(img), size, font_path)
    return img


def make_foreground(size, font_path):
    """Adaptive-icon foreground: word group only, transparent, safe-zone scaled.
    Android masks adaptive icons to the center ~66%; scale 0.62 keeps the
    whole group visible under circle/squircle masks."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw_word_group(ImageDraw.Draw(img), size, font_path, scale=0.62)
    return img


def save(img, *parts):
    path = os.path.join(REPO, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print(f"{os.path.relpath(path, REPO)}  {img.size[0]}x{img.size[1]}  "
          f"{os.path.getsize(path)} bytes")
    return path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--font",
        default=os.path.join(REPO, "assets", "fonts", "NotoSerifBengali.ttf"),
        help="Noto Serif Bengali TTF (variable or static Bold). In CI the "
             "workflow downloads it into assets/fonts/ first; locally the "
             "system copy /usr/share/fonts/truetype/noto/"
             "NotoSerifBengali-Bold.ttf also works.")
    args = ap.parse_args()
    if not features.check("raqm"):
        sys.exit("Pillow lacks libraqm; কর্য conjunct would shape wrongly.")
    if not os.path.exists(args.font):
        sys.exit(f"font not found: {args.font}")

    save(make_logo(512, args.font), "assets", "icon", "logo.png")

    densities = [("mdpi", 48, 108), ("hdpi", 72, 162), ("xhdpi", 96, 216),
                 ("xxhdpi", 144, 324), ("xxxhdpi", 192, 432)]
    for name, legacy, fg in densities:
        save(make_logo(legacy, args.font),
             "android-icons", "res", f"mipmap-{name}", "ic_launcher.png")
        save(make_foreground(fg, args.font),
             "android-icons", "res", f"mipmap-{name}",
             "ic_launcher_foreground.png")

    adaptive = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="'
        'http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n')
    path = os.path.join(REPO, "android-icons", "res",
                        "mipmap-anydpi-v26", "ic_launcher.xml")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(adaptive)
    print(os.path.relpath(path, REPO))

    values = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<resources>\n'
        f'    <color name="ic_launcher_background">{BG_COLOR}</color>\n'
        '</resources>\n')
    path = os.path.join(REPO, "android-icons", "res", "values",
                        "ic_launcher_background.xml")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(values)
    print(os.path.relpath(path, REPO))


if __name__ == "__main__":
    main()
