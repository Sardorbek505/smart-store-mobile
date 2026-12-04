"""Склеивает кадры в GIF: python tool/gif.py out.gif [папка, по умолчанию build/motion]"""
import glob
import sys

from PIL import Image

frames = [Image.open(p).convert("RGB") for p in sorted(glob.glob((sys.argv[2] if len(sys.argv) > 2 else "build/motion") + "/*.png"))]
frames[0].save(sys.argv[1], save_all=True, append_images=frames[1:],
               duration=70, loop=0, optimize=True)
print(len(frames), "кадров")
