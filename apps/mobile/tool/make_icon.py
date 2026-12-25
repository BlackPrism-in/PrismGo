"""Draws the PrismGo mark everywhere it is used, from one set of measurements.

The mark is a "P" drawn as a route that ends at the coral drop-off square.
The same path is written by hand in apps/web/src/components/Logo.tsx and lib/app/logo.dart.

Run from apps/mobile: python3 tool/make_icon.py && dart run flutter_launcher_icons
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SIGN = (12, 74, 59, 255)  # #0c4a3b
CREAM = (255, 246, 218, 255)  # #fff6da
CORAL = (252, 107, 63, 255)  # #fc6b3f
MIST = (185, 217, 207, 255)  # #b9d9cf
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)

MOBILE = Path(__file__).resolve().parent.parent
REPO = MOBILE.parent.parent
WEB = REPO / "apps/web/public"
PLAY = REPO / "docs/play-store"
RES = MOBILE / "android/app/src/main/res"
LAUNCH = MOBILE / "ios/Runner/Assets.xcassets/LaunchImage.imageset"

# On a 48 x 48 grid.
ROUTE = "M14.5 38V11.5H26a8.25 8.25 0 0 1 0 16.5"
STROKE = 6
SQUARE = (19.5, 24, 8, 1.6)  # x, y, side, corner


def mark(size: int, route=CREAM, square=CORAL, background=CLEAR, scale=1.0) -> Image.Image:
    """The mark centred on a square canvas, `scale` 1 being its size inside the app icon."""
    over = 4
    n = size * over
    img = Image.new("RGBA", (n, n), background)
    d = ImageDraw.Draw(img)
    u = n / 48 * scale
    o = n / 2 - 24 * u

    def p(v: float) -> float:
        return o + v * u

    half = STROKE / 2

    def dot(x: float, y: float) -> None:
        d.ellipse((p(x - half), p(y - half), p(x + half), p(y + half)), fill=route)

    d.rectangle((p(14.5 - half), p(11.5), p(14.5 + half), p(38)), fill=route)
    d.rectangle((p(14.5), p(11.5 - half), p(26), p(11.5 + half)), fill=route)
    dot(14.5, 38)
    dot(14.5, 11.5)
    r = 8.25 + half
    d.arc((p(26 - r), p(19.75 - r), p(26 + r), p(19.75 + r)), -90, 90, fill=route, width=round(STROKE * u))
    x, y, side, corner = SQUARE
    if square is None:  # one colour: a gap keeps the square readable
        g = 1.6
        d.rectangle((p(x - 0.4), p(y - g), p(x + side + g), p(y + side + g)), fill=background)
        square = route
    d.rounded_rectangle((p(x), p(y), p(x + side), p(y + side)), corner * u, fill=square)
    return img.resize((size, size), Image.LANCZOS)


def tile(size: int) -> Image.Image:
    """The icon with rounded corners, for places that don't round it themselves."""
    big = mark(size * 4, background=SIGN)
    mask = Image.new("L", big.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), size * 4 * 10.5 / 48, fill=255)
    big.putalpha(mask)
    return big.resize((size, size), Image.LANCZOS)


def font(weight: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(MOBILE / f"assets/fonts/Overpass_{weight}.ttf"), size)


def banner(w: int, h: int) -> Image.Image:
    """Mark, name and one line, on the green sign."""
    img = Image.new("RGBA", (w, h), SIGN)
    d = ImageDraw.Draw(img)
    m = round(h * 0.62)
    symbol = mark(m, scale=1.3)
    left = round(w * 0.07)
    img.alpha_composite(symbol, (left, (h - m) // 2))
    x = left + m + round(w * 0.02)
    name = font("800ExtraBold", round(h * 0.2))
    line = font("400Regular", round(h * 0.074))
    y = round(h * 0.47)
    d.text((x, y), "Prism", font=name, fill=CREAM, anchor="ls")
    d.text((x + d.textlength("Prism", font=name), y), "Go", font=name, fill=CORAL, anchor="ls")
    d.text((x + 3, y + round(h * 0.135)), "Request a vehicle, get it approved,", font=line, fill=MIST, anchor="ls")
    d.text((x + 3, y + round(h * 0.235)), "follow it to your pickup.", font=line, fill=MIST, anchor="ls")
    return img.convert("RGB")


def vector(name: str, route: str, square: str, dp: int, view: float = 48) -> None:
    """An Android vector drawable of the mark."""
    x, y, s, c = SQUARE
    off = (view - 48) / 2
    box = (
        f"M{x + c},{y}h{s - 2 * c}a{c},{c} 0 0 1 {c},{c}v{s - 2 * c}a{c},{c} 0 0 1 -{c},{c}"
        f"h-{s - 2 * c}a{c},{c} 0 0 1 -{c},-{c}v-{s - 2 * c}a{c},{c} 0 0 1 {c},-{c}z"
    )
    (RES / "drawable" / f"{name}.xml").write_text(f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Written by tool/make_icon.py -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="{dp}dp"
    android:height="{dp}dp"
    android:viewportWidth="{view:g}"
    android:viewportHeight="{view:g}">
    <group android:translateX="{off:g}" android:translateY="{off:g}">
        <path
            android:pathData="{ROUTE}"
            android:strokeColor="{route}"
            android:strokeWidth="{STROKE}"
            android:strokeLineCap="round"
            android:strokeLineJoin="round" />
        <path android:pathData="{box}" android:fillColor="{square}" />
    </group>
</vector>
""")


def main() -> None:
    icons = MOBILE / "assets/icon"
    mark(1024, background=SIGN).convert("RGB").save(icons / "icon.png")  # iOS rejects alpha
    mark(1024).save(icons / "icon_foreground.png")
    mark(1024, WHITE, None).save(icons / "icon_monochrome.png")
    vector("launch_mark", "#FFF6DA", "#FC6B3F", 128)
    vector("ic_notification", "#FFFFFF", "#FFFFFF", 24, view=42)
    for n, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        mark(128 * n).save(LAUNCH / f"LaunchImage{suffix}.png")

    x, y, s, c = SQUARE
    (WEB / "favicon.svg").write_text(f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
  <rect width="48" height="48" rx="10.5" fill="#0c4a3b" />
  <path d="{ROUTE}" fill="none" stroke="#fff6da" stroke-width="{STROKE}" stroke-linecap="round" stroke-linejoin="round" />
  <rect x="{x}" y="{y}" width="{s}" height="{s}" rx="{c}" fill="#fc6b3f" />
</svg>
""")
    tile(48).save(WEB / "favicon.ico", sizes=[(16, 16), (32, 32), (48, 48)], append_images=[tile(16), tile(32)])
    mark(180, background=SIGN).convert("RGB").save(WEB / "apple-touch-icon.png")
    tile(192).save(WEB / "icon-192.png")
    tile(512).save(WEB / "icon-512.png")
    mark(512, background=SIGN, scale=0.85).convert("RGB").save(WEB / "icon-maskable-512.png")
    banner(1200, 630).save(WEB / "og.png")

    mark(512, background=SIGN).convert("RGB").save(PLAY / "icon-512.png")
    banner(1024, 500).save(PLAY / "feature-graphic-1024x500.png")


if __name__ == "__main__":
    main()
