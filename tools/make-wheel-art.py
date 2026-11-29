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
# Línea oscura fina por fuera del aro (Skin.lua la estira a OUTLINE_SCALE = 1.08 del círculo).
skin(RSKIN / 1.08 - 1.5, RSKIN - 1, "outline")


def orb_ring():
    # Aro con relieve: blanco arriba, gris abajo (el color de clase lo tiñe) y un filo claro por
    # dentro. Sigue siendo del mismo grosor que el aro plano de antes.
    from PIL import ImageFilter
    big = SIZE * SS
    k = big / (2 * RSKIN)
    c = big / 2
    a = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(a)
    r_out, r_in = (RSKIN - 1) * k, (RSKIN - 1 - RING_W) * k
    d.ellipse([c - r_out, c - r_out, c + r_out, c + r_out], fill=255)
    d.ellipse([c - r_in, c - r_in, c + r_in, c + r_in], fill=0)
    lum = Image.new("L", (big, big), 0)
    px = lum.load()
    for y in range(big):
        v = int(255 - 105 * (y / big))   # 255 arriba -> 150 abajo
        for x in range(0, big, 1):
            px[x, y] = v
    edge = Image.new("L", (big, big), 0)
    de = ImageDraw.Draw(edge)
    r_e = r_in + 1.2 * k
    de.ellipse([c - r_e, c - r_e, c + r_e, c + r_e], fill=255)
    de.ellipse([c - r_in, c - r_in, c + r_in, c + r_in], fill=0)
    lum = Image.composite(Image.new("L", (big, big), 255), lum, edge)
    img = Image.merge("RGBA", (lum, lum, lum, a))
    save(img, "ring")


def gloss():
    # Brillo de cristal: elipse en la mitad de arriba, blanca, que se desvanece hacia abajo.
    from PIL import ImageFilter
    big = SIZE * SS
    k = big / (2 * RSKIN)
    c = big / 2
    a = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(a)
    w, h = 62 * k, 38 * k
    cy = c - 46 * k
    d.ellipse([c - w, cy - h, c + w, cy + h], fill=255)
    a = a.filter(ImageFilter.GaussianBlur(6 * k))
    fade = Image.linear_gradient("L").resize((big, big))   # 0 arriba -> 255 abajo
    fade = fade.point(lambda v: max(0, 255 - int(v * 2.2)))
    a = Image.composite(a, Image.new("L", (big, big), 0), fade)
    # Que no se salga del círculo.
    disc = Image.new("L", (big, big), 0)
    ImageDraw.Draw(disc).ellipse([c - (RSKIN - 1 - RING_W) * k] * 2 + [c + (RSKIN - 1 - RING_W) * k] * 2, fill=255)
    a = Image.composite(a, Image.new("L", (big, big), 0), disc)
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    img.putalpha(a)
    save(img, "gloss")


def shadow():
    # Sombra: disco difuminado (Skin.lua la estira a SHADOW_SCALE = 1.35 del círculo).
    from PIL import ImageFilter
    big = SIZE * SS
    c = big / 2
    r = big / 2 / 1.35
    a = Image.new("L", (big, big), 0)
    ImageDraw.Draw(a).ellipse([c - r, c - r, c + r, c + r], fill=255)
    a = a.filter(ImageFilter.GaussianBlur(big * 0.06))
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    img.putalpha(a)
    save(img, "shadow")


orb_ring()
gloss()
shadow()
print("ok:", sorted(os.listdir(OUT)))
