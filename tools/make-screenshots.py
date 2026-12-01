# Recorta las capturas de Javi para README/CurseForge y difumina los nombres de personaje
# de los marcos de grupo (no publicar nombres de jugadores).
# Uso: python tools/make-screenshots.py "<carpeta de capturas>"
import sys
from pathlib import Path
from PIL import Image, ImageFilter

SRC = Path(sys.argv[1] if len(sys.argv) > 1 else r"C:\Users\Javi\Pictures\Screenshots")
OUT = Path(__file__).resolve().parent.parent / "docs" / "img"
PREFIX = "Captura de pantalla 2026-12-01 "

# nombre de salida: (captura, recorte, [rectángulos a difuminar en coords originales])
SHOTS = {
    "wheel-heal.png": ("165858", (66, 75, 460, 372), [(78, 228, 192, 243), (213, 228, 310, 244)]),
    "wheel-buffs.png": ("165910", (46, 75, 420, 376), [(50, 226, 164, 241), (184, 226, 282, 242)]),
    "wheel-cds.png": ("165921", (20, 60, 395, 360), [(24, 210, 104, 225), (158, 210, 243, 225)]),
    "options-general.png": ("165528", (8, 36, 758, 750), []),
}
SCALE = {"options-general.png": 1}


def blur(im, box):
    region = im.crop(box).filter(ImageFilter.GaussianBlur(4))
    im.paste(region, box[:2])


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, (stamp, crop, blurs) in SHOTS.items():
        im = Image.open(SRC / f"{PREFIX}{stamp}.png").convert("RGB")
        for b in blurs:
            blur(im, b)
        im = im.crop(crop)
        s = SCALE.get(name, 2)
        if s != 1:
            im = im.resize((im.width * s, im.height * s), Image.LANCZOS)
        im.save(OUT / name, optimize=True)
        made[name] = im
        print(name, im.size)
    # Imagen principal: las tres ruedas lado a lado, a la misma altura
    wheels = [made[n] for n in ("wheel-heal.png", "wheel-cds.png", "wheel-buffs.png")]
    h = min(w.height for w in wheels)
    wheels = [w.resize((round(w.width * h / w.height), h), Image.LANCZOS) for w in wheels]
    gap = 12
    banner = Image.new("RGB", (sum(w.width for w in wheels) + gap * 2, h), (20, 20, 20))
    x = 0
    for w in wheels:
        banner.paste(w, (x, 0))
        x += w.width + gap
    if banner.width > 1600:
        banner = banner.resize((1600, round(banner.height * 1600 / banner.width)), Image.LANCZOS)
    banner.save(OUT / "wheels.png", optimize=True)
    print("wheels.png", banner.size)


if __name__ == "__main__":
    main()
