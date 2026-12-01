# Relevo — capturas para CurseForge y GitHub (2026-12-01)

## Encargo de Javi (literal)
"te he dejado un monton de screenshots en C:\Users\Javi\Pictures\Screenshots ahora mismo, cogete las
ultimas fotos y las recortas y las sacas como necesites"

## Qué fotos
Las 7 de hoy por la tarde (las anteriores son de pruebas viejas, no usarlas):
- `Captura de pantalla 2026-12-01 165528.png` … `170015.png` (165528, 165858, 165910, 165921,
  165947, 170000, 170015).

## Qué hacer
1. Mirar las 7 y elegir las mejores: la rueda abierta sobre el grupo (curas, y si hay, Shift/Ctrl),
   la ventana `/fh` (General y una pestaña de rueda) y el botón del minimapa.
2. Recortarlas con Python/PIL (sin datos personales: si sale chat con nombres de otros jugadores,
   nombre del reino o de la cuenta, recortarlo o taparlo). Guardar en `docs/img/` como PNG con nombres
   claros (`wheel-heal.png`, `options-general.png`…). Tamaño razonable (≤1600 px de ancho).
3. Una imagen principal en el README (arriba, tras la primera frase) y quizá 1-2 más en "Features".
   El README está en inglés primero (no cambiar eso). La vieja `docs/img/rueda-antes-despues.png` es un
   montaje de prueba: no usarla en el README.
4. Apuntar en `docs/PUBLICAR.md` (sección CurseForge) qué fichero subir como logo/avatar del proyecto
   (CurseForge pide un logo cuadrado: se puede sacar de `ForeverHeal/Media/logo.tga` a PNG 400x400,
   regenerándolo a ese tamaño con `tools/make-logo.py` adaptado, sin pisar el .tga de 64 px) y qué
   capturas como imágenes de la ficha.
5. Gate (`powershell -NoProfile -File tools\validate.ps1`), commit y push. No hace falta nueva release.

## Estado
- Beta 0.9.0 publicada en GitHub Releases; repo público (email ya anónimo en git config).
- CurseForge: lo crea Javi a mano con estas capturas; descripción lista en `docs/PUBLICAR.md` (EN primero).
- Después: probar en mazmorra/banda → 1.0 → vídeo del moguri en VideosCanal.
