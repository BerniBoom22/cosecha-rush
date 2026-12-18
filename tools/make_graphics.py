#!/usr/bin/env python3
"""Icono y gráfico destacado procedurales de Cosecha Rush (PIL, sin assets de terceros).
Uso: python3 tools/make_graphics.py"""
from PIL import Image, ImageDraw, ImageFont
import math, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

def lerp(a, b, f):
    return tuple(int(a[i] + (b[i] - a[i]) * f) for i in range(3))

def sky(d, w, h, top=(90, 190, 245), bot=(225, 246, 255)):
    for y in range(h):
        d.line([(0, y), (w, y)], fill=lerp(top, bot, y / h))

def circle(d, cx, cy, r, fill):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)

def leaf(d, cx, cy, s, ang=-0.5):
    pts = []
    for rng in (range(21), range(20, -1, -1)):
        for i in rng:
            t = i / 20
            x = (t - 0.5) * 2 * s
            y = -math.sin(t * math.pi) * s * (0.45 if rng.start == 0 else -0.3)
            pts.append((cx + x * math.cos(ang) - y * math.sin(ang),
                        cy + x * math.sin(ang) + y * math.cos(ang)))
    d.polygon(pts, fill=(70, 165, 60))

def shine(d, cx, cy, r):
    ov = Image.new("RGBA", d._image.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    circle(od, cx - r * 0.38, cy - r * 0.42, r * 0.16, (255, 255, 255, 110))
    circle(od, cx - r * 0.44, cy - r * 0.48, r * 0.07, (255, 255, 255, 190))
    d._image.paste(Image.alpha_composite(d._image.convert("RGBA"), ov).convert("RGB"), (0, 0))

def stem(d, cx, cy, r):
    d.line([(cx, cy), (cx + r * 0.2, cy - r * 0.45)], fill=(122, 74, 33), width=max(4, int(r * 0.1)))
    leaf(d, cx + r * 0.55, cy - r * 0.3, r * 0.5)

def peach(d, cx, cy, r):
    circle(d, cx, cy, r, (240, 120, 70))
    circle(d, cx - r * 0.14, cy - r * 0.16, r * 0.86, (255, 158, 87))
    circle(d, cx - r * 0.34, cy - r * 0.36, r * 0.5, (255, 210, 128))
    d.arc([cx - r * .92, cy - r * .92, cx + r * .92, cy + r * .92], -70, 70,
          fill=(217, 79, 61), width=max(3, int(r * 0.07)))
    stem(d, cx, cy - r * 0.9, r)
    shine(d, cx, cy, r)

def apple(d, cx, cy, r):
    circle(d, cx - r * .34, cy + r * .14, r * .8, (200, 36, 36))
    circle(d, cx + r * .34, cy + r * .14, r * .8, (215, 44, 38))
    circle(d, cx - r * .36, cy - r * .02, r * .72, (237, 61, 51))
    circle(d, cx + r * .32, cy - r * .02, r * .72, (245, 77, 61))
    stem(d, cx, cy - r * 0.65, r)
    shine(d, cx, cy, r)

def pear(d, cx, cy, r):
    circle(d, cx, cy + r * .38, r * .82, (168, 217, 87))
    circle(d, cx, cy - r * .42, r * .52, (184, 224, 102))
    circle(d, cx - r * .3, cy + r * .15, r * .28, (224, 245, 153))
    stem(d, cx, cy - r * 0.9, r * 0.9)
    shine(d, cx, cy, r)

def cherries(d, cx, cy, r):
    for x0, y0 in ((-0.55, 0.25), (0.65, 0.55)):
        d.line([(cx + x0 * r, cy + y0 * r), (cx + r * .7, cy - r * 1.25)],
               fill=(77, 140, 64), width=max(3, int(r * 0.12)))
    circle(d, cx - r * .58, cy + r * .55, r * .78, (216, 26, 66))
    circle(d, cx + r * .68, cy + r * .82, r * .72, (199, 20, 52))
    circle(d, cx - r * .82, cy + r * .3, r * .24, (255, 143, 163))
    circle(d, cx + r * .45, cy + r * .58, r * .2, (255, 143, 163))
    leaf(d, cx + r * .9, cy - r * 1.15, r * .45)

def watermelon(d, cx, cy, r):
    d.ellipse([cx - r, cy - r * .82, cx + r, cy + r * .82], fill=(56, 168, 82))
    for sx in (-0.62, -0.3, 0, 0.3, 0.62):
        d.arc([cx + sx * r - r * .62, cy - r * .62, cx + sx * r + r * .62, cy + r * .62],
              -72, 72, fill=(33, 115, 56), width=max(4, int(r * 0.14)))
    circle(d, cx + r * .42, cy - r * .34, r * .22, (250, 102, 122))
    circle(d, cx + r * .42, cy - r * .34, r * .14, (255, 140, 148))
    shine(d, cx, cy, r * 0.8)

def grapes(d, cx, cy, r):
    for ox, oy in [(-.55, -.45), (.05, -.62), (.62, -.4), (-.62, .08), (0, -.05),
                   (.62, .12), (-.32, .58), (.34, .6), (0, 1.05)]:
        circle(d, cx + ox * r * .72, cy + oy * r * .72, r * .46, (133, 77, 217))
        circle(d, cx + ox * r * .72 - r * .14, cy + oy * r * .72 - r * .14, r * .15, (209, 173, 255))
    stem(d, cx, cy - r * 0.95, r * 0.9)

def pineapple(d, cx, cy, r):
    for a in (-0.7, -0.35, 0, 0.35, 0.7):
        d.polygon([(cx - r * .18, cy - r * .95), (cx + r * .18, cy - r * .95),
                   (cx + math.sin(a) * r * .95, cy - r * 1.75)], fill=(61, 168, 77))
    d.ellipse([cx - r * .82, cy - r * 1.08, cx + r * .82, cy + r * 1.08], fill=(250, 184, 41))
    for dd in (-0.55, -0.18, 0.18, 0.55):
        for sgn in (1, -1):
            d.line([(cx + dd * r - sgn * r * .45, cy - r * .75),
                    (cx + dd * r + sgn * r * .45, cy + r * .85)],
                   fill=(209, 133, 26), width=max(3, int(r * 0.12)))
    shine(d, cx, cy, r * 0.8)

def crate(d, cx, cy, w, h):
    d.polygon([(cx - w / 2, cy), (cx + w / 2, cy), (cx + w / 2 - w * .14, cy + h),
               (cx - w / 2 + w * .14, cy + h)], fill=(181, 121, 59))
    d.rectangle([cx - w / 2 - 6, cy - h * .22, cx + w / 2 + 6, cy + h * .1], fill=(143, 90, 40))
    for i in range(5):
        x = cx - w / 2 + w * (0.14 + i * 0.18)
        d.line([(x, cy + h * .12), (x - w * .03, cy + h * .95)], fill=(143, 90, 40),
               width=max(4, int(w * 0.03)))
    d.line([(cx - w * .44, cy + h * .55), (cx + w * .44, cy + h * .55)],
           fill=(143, 90, 40), width=max(4, int(w * 0.03)))

def make_icon(size):
    S, W = 4, size * 4
    img = Image.new("RGB", (W, W)); d = ImageDraw.Draw(img)
    sky(d, W, W)
    circle(d, W * .86, W * .15, W * .09, (255, 226, 122))
    d.ellipse([-W * .2, W * .82, W * 1.2, W * 1.25], fill=(126, 200, 80))
    watermelon(d, W * .78, W * .62, W * .17)
    apple(d, W * .2, W * .42, W * .13)
    grapes(d, W * .82, W * .34, W * .12)
    cherries(d, W * .2, W * .72, W * .1)
    pineapple(d, W * .5, W * .3, W * .1)
    peach(d, W * .5, W * .52, W * .21)
    crate(d, W * .5, W * .74, W * .56, W * .2)
    return img.resize((size, size), Image.LANCZOS)

def make_feature():
    S, w, h = 2, 2048, 1000
    img = Image.new("RGB", (w, h)); d = ImageDraw.Draw(img)
    sky(d, w, h)
    circle(d, w * .92, h * .18, 60 * S, (255, 226, 122))
    d.ellipse([-w * .1, h * .72, w * .65, h * 1.35], fill=(140, 205, 95))
    d.ellipse([w * .45, h * .78, w * 1.15, h * 1.4], fill=(110, 190, 80))
    apple(d, w * .08, h * .3, 52 * S); pear(d, w * .2, h * .16, 46 * S)
    cherries(d, w * .88, h * .42, 44 * S); grapes(d, w * .76, h * .2, 48 * S)
    watermelon(d, w * .93, h * .72, 62 * S); pineapple(d, w * .62, h * .3, 44 * S)
    peach(d, w * .22, h * .42, 60 * S); crate(d, w * .22, h * .66, 280 * S, 105 * S)
    font = ImageFont.truetype(BOLD, 92 * S); font2 = ImageFont.truetype(BOLD, 33 * S)
    for dx, dy, col in [(3, 4, (120, 50, 20)), (0, 0, (255, 255, 255))]:
        d.text((w * .58 + dx * S, h * .48 + dy * S), "COSECHA\nRUSH", font=font,
               fill=col, anchor="mm", align="center")
    d.text((w * .56, h * .88), "Fruit catch game · Catch · Combo · Dodge!",
           font=font2, fill=(255, 255, 255), anchor="mm",
           stroke_width=2 * S, stroke_fill=(90, 60, 30))
    return img.resize((1024, 500), Image.LANCZOS)

if __name__ == "__main__":
    for path, img in [("assets/store/icon-512.png", make_icon(512)),
                      ("assets/store/icon-1024.png", make_icon(1024)),
                      ("docs/play/graficos/icono-512.png", make_icon(512)),
                      ("docs/play/graficos/grafico-destacado-1024x500.png", make_feature())]:
        full = os.path.join(ROOT, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        img.save(full); print(path, img.size)
