"""Склеивает названные снимки: python tool/sheet.py out.png имя=файл ..."""
import sys

from PIL import Image, ImageDraw, ImageFont

W, H, GAP = 390, 845, 20
items = [arg.split("=", 1) for arg in sys.argv[2:]]
cols = min(len(items), 4)
rows = (len(items) + cols - 1) // cols
font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 24)
board = Image.new(
    "RGB", (cols * (W + GAP) + GAP, rows * (H + 56) + GAP), (24, 24, 28))
draw = ImageDraw.Draw(board)
for i, (name, path) in enumerate(items):
    x = GAP + (i % cols) * (W + GAP)
    y = GAP + (i // cols) * (H + 56)
    draw.text((x, y), name, font=font, fill="white")
    board.paste(Image.open(path).convert("RGB").resize((W, H)), (x, y + 40))
board.save(sys.argv[1])
