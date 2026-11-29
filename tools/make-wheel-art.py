# Genera las piezas del quesito de la rueda (ForeverHeal/Media/*.tga). Uso: python tools/make-wheel-art.py
# Todas son cuadradas, del tamaño de la rueda entera (CANVAS px de radio) y se pintan en blanco: el
# color lo pone el addon (SetVertexColor). Las porciones salen de recortar los anillos con dos
# máscaras de medio plano giradas, así que no hace falta una imagen por cada número de porciones.
# Si cambias CENTER/BAND_W/GAP aquí, cámbialos también en Wheel.lua.
import os
from PIL import Image, ImageDraw

CENTER = 22        # px: radio del círculo central (= DEADZONE en Wheel.lua)
BAND_W = [52, 42, 34, 28, 24]   # px de cada anillo, de dentro afuera (= BAND_W en Wheel.lua)
MAXBANDS = 5
GAP = 3            # px de separación entre piezas
def edge(k):
    return CENTER + sum(BAND_W[:k])


CANVAS = edge(MAXBANDS)   # radio que cubre la imagen (Wheel.lua: ART_RADIUS)
SIZE = 256         # px de la imagen (el juego la estira a 2*CANVAS)
SS = 4             # supermuestreo para bordes suaves

OUT = os.path.join(os.path.dirname(__file__), "..", "ForeverHeal", "Media")


def save(img, name):
    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".tga"))


# Relieve de las piezas (pasada visual, 2026-11-29): en vez de un blanco plano, cada anillo lleva
# el cuerpo algo más transparente y un filo fino más opaco en el borde de fuera (y otro más suave en
# el de dentro). Tapa menos y la pieza queda mejor dibujada. Va en el alfa: el color lo pone el addon.
BODY_IN = 0.62     # alfa del cuerpo pegado al borde interior...
BODY_OUT = 0.80    # ...y pegado al exterior (sube hacia fuera)
RIM_OUT = 2.2      # px de filo exterior (alfa 1)
RIM_IN = 1.2       # px de filo interior
RIM_IN_A = 0.90


def annulus(r_in, r_out, flat=False):
    big = SIZE * SS
    k = big / (2 * CANVAS)
    a = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(a)
    c = big / 2

    def disc(r, v):
        d.ellipse([c - r * k, c - r * k, c + r * k, c + r * k], fill=int(round(255 * v)))

    if flat:
        disc(r_out, 1)
    else:
        # De fuera adentro, discos concéntricos: filo, cuerpo en degradado, filo interior.
        disc(r_out, 1)
        r = r_out - RIM_OUT
        span = max(1e-6, (r_out - RIM_OUT) - (r_in + RIM_IN))
        while r > r_in + RIM_IN:
            t = (r - (r_in + RIM_IN)) / span
            disc(r, BODY_IN + (BODY_OUT - BODY_IN) * t)
            r -= 1.0 / k
        disc(r_in + RIM_IN, RIM_IN_A)
    if r_in > 0:
        disc(r_in, 0)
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
    save(annulus(edge(k - 1) + GAP / 2, edge(k) - GAP / 2), "ring%d" % k)
    save(annulus(CENTER + GAP / 2, edge(k) - GAP / 2), "full%d" % k)
save(annulus(0, CENTER - GAP / 2, flat=True), "center")
halfplane()

# Disco que ocupa toda la imagen: máscara redonda de los iconos de la rueda (Wheel.lua).
# (El marco redondo y su arte se quitaron el 2026-11-30: orbes descartados.)
def disc():
    big = SIZE * SS
    a = Image.new("L", (big, big), 0)
    c = big / 2
    r = c * 0.99
    ImageDraw.Draw(a).ellipse([c - r, c - r, c + r, c + r], fill=255)
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    img.putalpha(a)
    save(img, "disc")


disc()
print("ok:", sorted(os.listdir(OUT)))
