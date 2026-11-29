# Genera las piezas del quesito de la rueda (ForeverHeal/Media/*.tga). Uso: python tools/make-wheel-art.py
# Todas son cuadradas, del tamaño de la rueda entera (CANVAS px de radio) y se pintan en blanco: el
# color lo pone el addon (SetVertexColor). Las porciones salen de recortar los anillos con dos
# máscaras de medio plano giradas, así que no hace falta una imagen por cada número de porciones.
# Si cambias CENTER/BAND/GAP aquí, cámbialos también en Wheel.lua.
import os
from PIL import Image, ImageDraw

CENTER = 22        # px: radio del círculo central (= DEADZONE en Wheel.lua)
BAND = 40          # px por anillo
MAXBANDS = 5
GAP = 3            # px de separación entre piezas
CANVAS = CENTER + MAXBANDS * BAND   # radio que cubre la imagen (Wheel.lua: ART_RADIUS)
SIZE = 256         # px de la imagen (el juego la estira a 2*CANVAS)
SS = 4             # supermuestreo para bordes suaves

OUT = os.path.join(os.path.dirname(__file__), "..", "ForeverHeal", "Media")


def save(img, name):
    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".tga"))


def annulus(r_in, r_out):
    big = SIZE * SS
    k = big / (2 * CANVAS)
    a = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(a)
    c = big / 2
    d.ellipse([c - r_out * k, c - r_out * k, c + r_out * k, c + r_out * k], fill=255)
    if r_in > 0:
        d.ellipse([c - r_in * k, c - r_in * k, c + r_in * k, c + r_in * k], fill=0)
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    img.putalpha(a)
    return img


def halfplane():
    # Mitad derecha blanca y opaca; la izquierda, negra y transparente (vale para máscaras que
    # miren el alfa o el color).
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([SIZE // 2, 0, SIZE, SIZE], fill=(255, 255, 255, 255))
    img.save(os.path.join(OUT, "half.tga"))


os.makedirs(OUT, exist_ok=True)
for k in range(1, MAXBANDS + 1):
    save(annulus(CENTER + (k - 1) * BAND + GAP / 2, CENTER + k * BAND - GAP / 2), "ring%d" % k)
    save(annulus(CENTER + GAP / 2, CENTER + k * BAND - GAP / 2), "full%d" % k)
save(annulus(0, CENTER - GAP / 2), "center")
halfplane()

# Marco redondo (Skin.lua): disco que ocupa toda la imagen (máscara de la vida y fondo) y aro fino
# del borde (color de clase). Radio en "unidades de imagen": la imagen entera mide 2 * RSKIN.
RSKIN = 100.0
RING_W = 9.0       # grosor del aro, en las mismas unidades (≈ 9 % del radio)


def skin(r_in, r_out, name):
    big = SIZE * SS
    k = big / (2 * RSKIN)
    a = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(a)
    c = big / 2
    d.ellipse([c - r_out * k, c - r_out * k, c + r_out * k, c + r_out * k], fill=255)
    if r_in > 0:
        d.ellipse([c - r_in * k, c - r_in * k, c + r_in * k, c + r_in * k], fill=0)
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    img.putalpha(a)
    save(img, name)


skin(0, RSKIN - 1, "disc")
skin(RSKIN - 1 - RING_W, RSKIN - 1, "ring")
print("ok:", sorted(os.listdir(OUT)))
