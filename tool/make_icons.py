"""Делает значки приложения из логотипа Smart Store (assets/icon.png).

Запуск из корня проекта: python tool/make_icons.py
"""
import json
import pathlib

from PIL import Image

SOURCE = Image.open("assets/icon.png").convert("RGBA")
BLUE = SOURCE.getpixel((320, 60))[:3]


def glyph():
    """Белый рисунок магазина без синей подложки."""
    alpha = Image.new("L", SOURCE.size, 0)
    for x in range(SOURCE.width):
        for y in range(SOURCE.height):
            r, g, b, a = SOURCE.getpixel((x, y))
            white = max(0, r - BLUE[0]) / (255 - BLUE[0])
            alpha.putpixel((x, y), round(white * a))
    result = Image.new("RGBA", SOURCE.size, (255, 255, 255, 0))
    result.putalpha(alpha)
    return result


def square(size, scale, background):
    canvas = Image.new("RGBA", (size, size), background)
    side = round(size * scale)
    mark = GLYPH.resize((side, side), Image.LANCZOS)
    canvas.alpha_composite(mark, ((size - side) // 2, (size - side) // 2))
    return canvas


GLYPH = glyph()
res = pathlib.Path("android/app/src/main/res")
for name, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3,
                "xxxhdpi": 4}.items():
    folder = res / f"mipmap-{name}"
    SOURCE.resize((round(48 * k),) * 2, Image.LANCZOS).save(
        folder / "ic_launcher.png")
    square(round(108 * k), 0.78, (0, 0, 0, 0)).save(
        folder / "ic_launcher_foreground.png")

(res / "mipmap-anydpi-v26").mkdir(exist_ok=True)
(res / "mipmap-anydpi-v26" / "ic_launcher.xml").write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <background android:drawable="@color/ic_launcher_background"/>\n'
    '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
    "</adaptive-icon>\n", encoding="utf-8")
(res / "values" / "colors.xml").write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
    f'    <color name="ic_launcher_background">#{bytes(BLUE).hex()}</color>\n'
    '    <color name="splash_background">#4057d9</color>\n'
    "</resources>\n", encoding="utf-8")

ios = pathlib.Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
for item in json.loads((ios / "Contents.json").read_text())["images"]:
    points = float(item["size"].split("x")[0])
    pixels = round(points * int(item["scale"][0]))
    square(pixels, 1.0, BLUE + (255,)).convert("RGB").save(ios / item["filename"])
print("значки готовы, цвет", bytes(BLUE).hex())
