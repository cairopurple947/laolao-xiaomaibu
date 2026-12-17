"""把 bg_day1.png 拆成上下两层。
  bg_A_top.png  (640×285) — 后墙、货架、冰柜、柜台；_occlude_counter 用这张
  bg_B_floor.png (640×75) — 地砖+地面道具（台扇、汽水筐、折叠凳等）；以后改地面小东西只动这张
用法：python split_bg.py
"""
from PIL import Image
import os

HERE = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(HERE, "bg_day1.png")
img = Image.open(src).convert("RGB")
W, H = img.size          # 640, 360
SPLIT = 285              # 屏幕 Y：分割线，以上是墙/柜台，以下是地面

top   = img.crop((0, 0, W, SPLIT))
floor = img.crop((0, SPLIT, W, H))

top.save(os.path.join(HERE, "bg_A_top.png"))
floor.save(os.path.join(HERE, "bg_B_floor.png"))
print(f"bg_A_top.png  {top.size}")
print(f"bg_B_floor.png {floor.size}")
