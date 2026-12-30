#!/usr/bin/env python3
"""Mezcla y master: −14 LUFS, pico verdadero ≤ −1,5 dBTP, 24 bits. Uso: mezcla.py musica.wav efectos.wav sonido.wav"""
import subprocess, sys, re
from comun import *
from scipy.ndimage import minimum_filter1d, uniform_filter1d
musica, efectos = lee(sys.argv[1])[:N], lee(sys.argv[2])[:N]
# La música cede bajo los efectos: mucho en su grave, algo menos arriba, y vuelve sin bombear.
v = rms(efectos, 25); v = np.maximum(v, 0); k = np.exp(-1 / (.16 * R / 48)); e = v[::48].copy()
for i in range(1, len(e)): e[i] = max(e[i], e[i - 1] * k)
e = np.clip(np.interp(np.arange(N), np.arange(len(e)) * 48, e) / .22, 0, 1)
e = uniform_filter1d(e, 240)
g = filtro(musica, 150, 'low'); alto = musica - g
musica = g * (1 - .52 * e)[:, None] + alto * (1 - .32 * e)[:, None]
M, F = db(-3.6), db(-.6)
# En el tramo fuerte la música deja sitio; al final se posa en vez de quedarse arriba.
sitio = curva([(0, -2.5), (1.9, -2.5), (2, 0), (20, 0), (20.3, -3), (24, -2.5), (27.3, -.5), (27.4, -.5), (28, -2.2), (32.9, -2.2), (33, -1.8), (36, -2.5), (37.2, -4), (39.5, -11)])
musica *= db(sitio)[:, None]
mezcla = (musica * M + efectos * F)
fin = np.ones(N); z = int(.5 * R); fin[-z:] = np.cos(np.linspace(0, np.pi / 2, z)) ** 2
mezcla = filtro(mezcla, 26, 'high') * fin[:, None]

def mide(x):
    p = subprocess.run(['ffmpeg', '-hide_banner', '-f', 'f64le', '-ar', str(R), '-ac', '2', '-i', '-', '-af', 'ebur128=peak=true:framelog=quiet', '-f', 'null', '-'], input=x.astype('<f8').tobytes(), capture_output=True).stderr.decode()
    return float(re.findall(r'I:\s+(-?[\d.]+)', p)[-1]), float(re.findall(r'Peak:\s+(-?[\d.]+)', p)[-1]), float(re.findall(r'LRA:\s+(-?[\d.]+)', p)[-1])
def limita(x, techo=-2.0):
    """Limitador con 2 ms de anticipación y sobremuestreo ×4: no retrasa nada."""
    pico = np.abs(resample_poly(x, 4, 1, axis=0)).max(1).reshape(-1, 4).max(1)
    g = np.minimum(1, db(techo) / np.maximum(pico, 1e-9)); g = minimum_filter1d(g, 193); r = np.exp(-1 / (.07 * R / 16)); h = g[::16].copy()
    for i in range(1, len(h)): h[i] = min(h[i], 1 - (1 - h[i - 1]) * r)
    h = np.minimum(np.interp(np.arange(len(x)), np.arange(len(h)) * 16, h), g)
    h = uniform_filter1d(h, 97); return x * h[:, None], 20 * np.log10(h.min()), 20 * np.log10(np.mean(h))
gan = -14 - mide(mezcla)[0]
for _ in range(4):
    y = mezcla * db(gan); y = np.where(np.abs(y) > .5, np.sign(y) * (.5 + .5 * np.tanh((np.abs(y) - .5) / .5)), y)   # redondeo suave antes del límite
    y, peor, media = limita(y); i, tp, lra = mide(y); gan += -14 - i
assert len(y) == N
sf.write(sys.argv[3], y, R, subtype='PCM_24')
sf.write(sys.argv[3].replace('.wav', '-musica.flac'), musica * M, R, subtype='PCM_24') if '--pistas' in sys.argv else None
print(f'{i} LUFS · {tp} dBTP · LRA {lra} · limitador: máx {peor:.1f} dB, media {media:.2f} dB · {len(y)} muestras')
