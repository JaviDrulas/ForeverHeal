# Genera el logo del addon (ForeverHeal/Media/logo.tga): una rueda en miniatura con seis porciones
# en los colores de las tres ruedas (curas verde, CDs naranja, bufos azul; = TINTS en Wheel.lua)
# sobre un disco oscuro. Va en el botón del minimapa y como IconTexture del .toc.
# Uso: python tools/make-logo.py
import math
import os
from PIL import Image, ImageDraw

SIZE = 64
SS = 8
OUT = os.path.join(os.path.dirname(__file__), "..", "ForeverHeal", "Media", "logo.tga")

GREEN = (77, 217, 102)
ORANGE = (255, 153, 51)
BLUE = (89, 166, 255)
# De arriba y siguiendo el reloj: tres curas, un CD, dos bufos (la de curas es la que más se usa).
SLICES = [GREEN, GREEN, ORANGE, BLUE, BLUE, GREEN]

big = SIZE * SS
c = big / 2
img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

R_BG = 31.5 * SS     # disco de fondo
R_OUT = 28.5 * SS    # borde de fuera de las porciones
R_IN = 10.5 * SS     # hueco central
R_DOT = 7 * SS       # punto del centro
GAP = 4              # grados de separación entre porciones

d.ellipse([c - R_BG, c - R_BG, c + R_BG, c + R_BG], fill=(20, 24, 30, 255))
n = len(SLICES)
step = 360 / n
for i, col in enumerate(SLICES):
    # PIL mide los ángulos desde las 3 en punto y en sentido del reloj; la 1 centrada arriba.
    mid = -90 + i * step
    d.pieslice([c - R_OUT, c - R_OUT, c + R_OUT, c + R_OUT],
               mid - step / 2 + GAP / 2, mid + step / 2 - GAP / 2, fill=col + (255,))
d.ellipse([c - R_IN, c - R_IN, c + R_IN, c + R_IN], fill=(20, 24, 30, 255))
d.ellipse([c - R_DOT, c - R_DOT, c + R_DOT, c + R_DOT], fill=(240, 240, 240, 255))

img = img.resize((SIZE, SIZE), Image.LANCZOS)
img.save(OUT)
print("ok", OUT)
