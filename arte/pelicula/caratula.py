#!/usr/bin/env python3
"""caratula.py película.mp4 salida.webp quieta.webp portada.jpg: la carátula animada del README, con trozos de la película y su botón.

Empieza y acaba con la cortina de sangre cerrada, así que el bucle no se nota. Necesita ffmpeg, cwebp, webpmux y Pillow.
Los fotogramas se comprimen enteros, uno a uno: img2webp dejaba restos de una escena en la siguiente.
"""
import subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

PELICULA, SALIDA, QUIETA, PORTADA = sys.argv[1:5]
TROZOS = [(8.03, 9.40), (5.95, 6.95), (15.86, 17.10), (22.20, 23.50), (28.00, 29.99)]
FPS, ANCHO, ALTO, CALIDAD = 12, 1000, 562, '58'


def boton(imagen, r):
    """El triángulo de reproducir, dibujado al cuádruple para que no tenga escalones."""
    k, lado = 4, r * 2 + 8
    m = Image.new('RGBA', (lado * k, lado * k))
    d, c = ImageDraw.Draw(m), lado * k // 2
    d.ellipse([c - r * k, c - r * k, c + r * k, c + r * k], fill=(214, 28, 44, 240), outline=(255, 255, 255, 235), width=3 * k)
    d.polygon([(c - r * k * .30, c - r * k * .46), (c - r * k * .30, c + r * k * .46), (c + r * k * .52, c)], fill=(255, 255, 255, 255))
    m = m.resize((lado, lado), Image.LANCZOS)
    imagen.paste(m, ((imagen.width - lado) // 2, round(imagen.height * .68) - lado // 2), m)
    return imagen


with tempfile.TemporaryDirectory() as d:
    d = Path(d)
    for n, (a, b) in enumerate(TROZOS):
        subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(b - a), '-i', PELICULA, '-vf', f'fps={FPS},scale={ANCHO}:{ALTO}:flags=lanczos', f'{d}/{n}-%03d.png'], check=True)
    fotogramas = sorted(d.glob('*.png'))

    def comprime(f):
        boton(Image.open(f).convert('RGB'), 44).save(f)
        o = f.with_suffix('.webp')
        subprocess.run(['cwebp', '-quiet', '-q', CALIDAD, '-m', '6', '-sharp_yuv', f, '-o', o], check=True)
        return o

    with ThreadPoolExecutor(8) as hilos:
        partes = [x for o in hilos.map(comprime, fotogramas) for x in ('-frame', str(o), f'+{round(1000 / FPS)}+0+0+0-b')]
    subprocess.run(['webpmux', *partes, '-loop', '0', '-o', SALIDA], check=True, capture_output=True)
    # Sin animación y antes de reproducir: el nombre sobre el charco.
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', '9.0', '-i', PELICULA, '-frames:v', '1', f'{d}/quieta.png'], check=True)
    foto = Image.open(d / 'quieta.png').convert('RGB')
    foto.save(PORTADA, quality=88)
    boton(foto.resize((ANCHO, ALTO), Image.LANCZOS), 44).save(QUIETA, quality=82, method=6)
print(f'{len(fotogramas)} fotogramas, {Path(SALIDA).stat().st_size / 1e6:.2f} MB')
