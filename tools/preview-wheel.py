# Vista previa de la rueda SIN abrir el juego: compone las imágenes de ForeverHeal/Media con los
# mismos tintes, alfas y medidas que Wheel.lua, encima de unos marcos de grupo de mentira.
# Uso: python tools/preview-wheel.py [salida.png] [--media carpeta] [--old] [--wheel h|c|b]
# Sirve para ajustar el aspecto a ojo; lo que se lanza lo decide Wheel.lua, esto solo pinta.
# OJO: las constantes de abajo están copiadas de Wheel.lua. Si cambian allí, cámbialas aquí.
import math
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[1:]
OLD = "--old" in args
MEDIA = os.path.join(HERE, "..", "ForeverHeal", "Media")
if "--media" in args:
    MEDIA = args[args.index("--media") + 1]
LETTER = args[args.index("--wheel") + 1] if "--wheel" in args else "h"
plain = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] not in ("--media", "--wheel"))]
OUT = plain[0] if plain else os.path.join(HERE, "..", "docs", "img", "rueda-preview.png")

# --- Copiado de Wheel.lua ---
DEADZONE = 22
BAND_W = [52, 42, 34, 28, 24]
MARGIN = 24
ICON = 24
REFSIDE = 60
MINSCALE = 0.5
GAP = 3
BANDS = 3
PIECE_IDLE, PIECE_FADE, PIECE_DARK = 0.45, 0.70, 0.70
PIECE_LIT, LIT_WHITEN = 0.80, 0.35
ICON_IDLE = 0.75
ICON_SHRINK, ICON_MIN = 0.13, 0.6
TARGET_COLOR = (1.00, 0.85, 0.25)
TINTS = {"h": (0.30, 0.85, 0.40), "c": (1.00, 0.60, 0.20), "b": (0.35, 0.65, 1.00)}
# Pasada visual (2026-11-29); con --old se pinta como antes.
ROUND_ICONS = not OLD
ICON_LIT = 1.0 if OLD else 1.22
ICON_BORDER = 1.5
COLUMN_LIFT = 1.0 if OLD else 1.45     # alfa de las otras franjas del hechizo apuntado
LABEL_TINT = not OLD
LABEL_GAP = 10
# --- Fin de lo copiado ---


def edge(k):
    return DEADZONE + sum(BAND_W[:k])


ART_RADIUS = edge(5)
OUTER = edge(BANDS) + MARGIN

S = 3                       # px de imagen por px de pantalla
FRAME_W, FRAME_H = 92, 44   # marco de grupo de Javi
SC = max(MINSCALE, min(1.0, min(FRAME_W, FRAME_H) / REFSIDE))   # escala de la rueda
U = S * SC                  # px de imagen por unidad de rueda
W, H = 560 * S, 330 * S
CX, CY = W // 2, H // 2 - 6 * S


def font(size):
    for name in ("arialbd.ttf", "arial.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, int(size))
        except OSError:
            pass
    return ImageFont.load_default()


def background():
    # Suelo oscuro con manchas + fila de marcos de grupo con la vida en verde (el peor caso para
    # una rueda verde) y uno con color de clase.
    img = Image.new("RGBA", (W, H), (38, 44, 36, 255))
    d = ImageDraw.Draw(img)
    for i in range(70):
        x, y = (i * 733) % W, (i * 397) % H
        r = (40 + (i * 37) % 90) * S // 3
        c = (30 + (i * 13) % 40, 38 + (i * 7) % 45, 28 + (i * 5) % 30, 255)
        d.ellipse([x - r, y - r // 2, x + r, y + r // 2], fill=c)
    colors = [(40, 190, 60), (40, 190, 60), (40, 190, 60), (245, 140, 186), (40, 190, 60)]
    fill = [1.0, 0.55, 0.8, 1.0, 0.3]
    names = ["Thalia", "Edkas", "Javi", "Morwen", "Brann"]
    f = font(10 * S)
    for i in range(5):
        x0 = CX + (i - 2) * (FRAME_W + 2) * S - FRAME_W * S // 2
        y0 = CY - FRAME_H * S // 2
        d.rectangle([x0, y0, x0 + FRAME_W * S, y0 + FRAME_H * S], fill=(12, 12, 12, 255))
        d.rectangle([x0 + S, y0 + S, x0 + S + int((FRAME_W - 2) * S * fill[i]), y0 + (FRAME_H - 1) * S], fill=colors[i] + (255,))
        d.text((x0 + FRAME_W * S // 2, y0 + 12 * S), names[i], font=f, fill=(255, 255, 255, 255), anchor="mm")
    return img


def halfplane(a):
    # Lo que queda a la DERECHA de la recta por el centro que apunta en `a` (0 = arriba, sentido
    # del reloj), apartada GAP/2 hacia dentro. Igual que HalfMask en Wheel.lua.
    dx, dy = math.sin(a), math.cos(a)
    rx, ry = dy, -dx
    ox, oy = CX + rx * GAP / 2 * U, CY - ry * GAP / 2 * U
    big = W + H
    pts = [(ox - dx * big, oy + dy * big), (ox + dx * big, oy - dy * big),
           (ox + dx * big + rx * big, oy - dy * big - ry * big), (ox - dx * big + rx * big, oy + dy * big - ry * big)]
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m


def piece(name, masks, rgb, alpha):
    # Textura tintada como en el juego: color = textura × color del vértice; alfa = alfa × alfa.
    size = int(round(ART_RADIUS * 2 * U))
    tex = Image.open(os.path.join(MEDIA, name + ".tga")).convert("RGBA").resize((size, size), Image.BILINEAR)
    r, g, b, a = tex.split()
    r = r.point(lambda v: int(v * rgb[0]))
    g = g.point(lambda v: int(v * rgb[1]))
    b = b.point(lambda v: int(v * rgb[2]))
    a = a.point(lambda v: int(v * alpha))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    layer.paste(Image.merge("RGBA", (r, g, b, a)), (CX - size // 2, CY - size // 2))
    la = layer.getchannel("A")
    for m in masks:
        la = ImageChops.multiply(la, m)
    layer.putalpha(la)
    return layer


def icon_image(seed, size):
    # Icono de mentira: cuadrado de color con una inicial (los de verdad los pone el juego).
    hues = [(230, 200, 90), (250, 240, 170), (120, 220, 130), (240, 240, 255), (150, 190, 255), (255, 170, 80), (200, 140, 255), (120, 230, 230)]
    c = hues[seed % len(hues)]
    px = max(8, int(round(size * U)))
    im = Image.new("RGBA", (px, px), c + (255,))
    d = ImageDraw.Draw(im)
    for y in range(px):
        k = 1 - 0.45 * y / px
        d.line([(0, y), (px, y)], fill=(int(c[0] * k), int(c[1] * k), int(c[2] * k), 255))
    d.rectangle([0, 0, px - 1, px - 1], outline=(30, 30, 30, 255))
    d.text((px / 2, px / 2), "LDRPEC SM"[seed % 9], font=font(px * 0.6), fill=(40, 30, 20, 255), anchor="mm")
    return im


def draw_icon(img, seed, x, y, size, alpha, rank, lit, tint):
    px = max(8, int(round(size * U)))
    im = icon_image(seed, size)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if ROUND_ICONS:
        pad = max(2, int(round(ICON_BORDER * U)))
        ring = Image.new("RGBA", (px + 2 * pad, px + 2 * pad), (0, 0, 0, 0))
        col = tuple(int(255 * (t + (1 - t) * 0.25)) for t in tint) + (255,) if lit else (0, 0, 0, 215)
        ImageDraw.Draw(ring).ellipse([0, 0, px + 2 * pad - 1, px + 2 * pad - 1], fill=col)
        layer.paste(ring, (int(x - px / 2 - pad), int(y - px / 2 - pad)))
        mask = Image.new("L", (px, px), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, px - 1, px - 1], fill=255)
        im.putalpha(mask)
        layer.alpha_composite(im, (int(x - px / 2), int(y - px / 2)))
    else:
        layer.paste(im, (int(x - px / 2), int(y - px / 2)))
    if rank:
        d = ImageDraw.Draw(layer)
        d.text((x + px / 2 - 1 * U, y - px / 2 + 1 * U), str(rank), font=font(9 * U), fill=(255, 255, 255, 255),
               anchor="mm", stroke_width=max(1, int(S * 0.6)), stroke_fill=(0, 0, 0, 255))
    la = layer.getchannel("A").point(lambda v: int(v * alpha))
    layer.putalpha(la)
    img.alpha_composite(layer)


def render():
    img = background()
    tint = TINTS[LETTER]
    # Rueda de ejemplo: 6 hechizos; el 4º, de un solo rango (porción entera). Rangos de mentira.
    slots = [dict(ranks=[7, 6, 5]), dict(ranks=[4, 3, 2]), dict(ranks=[6, 5, 4]),
             dict(ranks=[1], single=True), dict(ranks=[5, 4, 3]), dict(ranks=[3, 2, 1])]
    n = len(slots)
    lit_s, lit_k = 2, 2      # la pieza "bajo el ratón"
    # Remarco dorado del marco al que curas.
    d = ImageDraw.Draw(img)
    pad = 3 * S
    x0, y0 = CX - FRAME_W * S // 2 - pad, CY - FRAME_H * S // 2 - pad
    d.rectangle([x0, y0, x0 + FRAME_W * S + 2 * pad, y0 + FRAME_H * S + 2 * pad],
                outline=tuple(int(255 * c) for c in TARGET_COLOR) + (255,), width=2 * S)
    icons = []
    for s in range(1, n + 1):
        slot = slots[s - 1]
        ang = (s - 1) * 2 * math.pi / n
        masks = [halfplane(ang - math.pi / n), halfplane(ang + math.pi / n + math.pi)]
        single = slot.get("single")
        for k in range(1, (1 if single else len(slot["ranks"])) + 1):
            kk = 2 if single else k
            lit = s == lit_s and (single or k == lit_k)
            if lit:
                rgb = tuple(c + (1 - c) * LIT_WHITEN for c in tint)
                alpha = PIECE_LIT
            else:
                dk = PIECE_DARK ** (kk - 1)
                rgb = tuple(c * dk for c in tint)
                alpha = PIECE_IDLE * PIECE_FADE ** (kk - 1)
                if s == lit_s:
                    alpha = min(1.0, alpha * COLUMN_LIFT)
            img.alpha_composite(piece("full%d" % BANDS if single else "ring%d" % k, masks, rgb, alpha))
            radius = (DEADZONE + edge(BANDS)) / 2 if single else (edge(k - 1) + edge(k)) / 2
            size = ICON if single else ICON * max(ICON_MIN, 1 - ICON_SHRINK * (k - 1))
            if lit:
                size *= ICON_LIT
            icons.append((s * 3 + k, CX + math.sin(ang) * radius * U, CY - math.cos(ang) * radius * U, size,
                          1.0 if lit else ICON_IDLE, None if single else slot["ranks"][k - 1], lit))
    for seed, x, y, size, alpha, rank, lit in icons:
        draw_icon(img, seed, x, y, size, alpha, rank, lit, tint)
    d = ImageDraw.Draw(img)
    col = tuple(int(255 * (c + (1 - c) * 0.45)) for c in tint) if LABEL_TINT else (255, 255, 255)
    d.text((CX, CY + ((OUTER + 4) if OLD else (edge(BANDS) + LABEL_GAP)) * U + 7 * U), "Destello curativo (R3)", font=font(12 * U), fill=col + (255,), anchor="mm",
           stroke_width=0 if OLD else max(1, int(S * 0.7)), stroke_fill=(0, 0, 0, 255))
    os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
    img.convert("RGB").save(OUT)
    print("ok:", os.path.abspath(OUT), "escala de la rueda:", round(SC, 2))


render()
