"""Склеивает снимки build/shots/1..5.png в одну картинку с номерами."""
import sys

from PIL import Image, ImageDraw, ImageFont

NAMES = ["1 Товары", "2 Продажа", "3 Сканер", "4 Долги", "5 Отчёт"]
W, H, GAP = 432, 960, 24

font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 36)
board = Image.new("RGB", (len(NAMES) * (W + GAP) + GAP, H + 110), (24, 24, 28))
draw = ImageDraw.Draw(board)
for i, name in enumerate(NAMES):
    x = GAP + i * (W + GAP)
    shot = Image.open(f"build/shots/{i + 1}.png").convert("RGB")
    board.paste(shot.resize((W, H)), (x, 80))
    draw.text((x, 18), name, font=font, fill="white")
board.save(sys.argv[1])
