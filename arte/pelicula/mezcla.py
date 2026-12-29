#!/usr/bin/env python3
"""Banda sonora de la película: la música montada por compases y los efectos clavados en lo que pasa en imagen.

Uso: mezcla.py sonidos salida.wav [efectos.wav]
Todo está hecho con Codex Sound; aquí solo se corta, se coloca y se mezcla.
"""
import sys
from glob import glob
import numpy as np, soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

R = 48000
DURA = 39.5
SONIDOS, SALIDA = sys.argv[1:3]
T_COPIAR = 28.0
music, efectos = np.zeros((int(DURA * R), 2)), np.zeros((int(DURA * R), 2))

def filtro(x, f, tipo, orden=2): return sosfilt(butter(orden, f, tipo, fs=R, output='sos'), x, axis=0)
def lee(nombre):
    x, r = sf.read(glob(f'{SONIDOS}/{nombre}[-.]*')[0], always_2d=True)
    assert r == R
    return x if x.shape[1] == 2 else np.repeat(x, 2, 1)
def envolvente(x): return np.sqrt(np.convolve((x ** 2).sum(1), np.ones(240) / 240, 'same'))
def bordes(x, entra, sale):
    a, z = min(len(x) // 2, int(entra * R)), min(len(x) // 2, int(sale * R))
    if a: x[:a] *= np.sin(np.linspace(0, np.pi / 2, a))[:, None]
    if z: x[-z:] *= np.cos(np.linspace(0, np.pi / 2, z))[:, None]
    return x
def pon(bus, x, t):
    i = int(round(t * R))
    if i < 0: x, i = x[-i:], 0
    n = min(len(x), len(bus) - i)
    bus[i:i + n] += x[:n]

# La música va a 120 y cada compás empieza justo en un segundo par. Cada tramo: segundo de la película, segundo de la música, cuánto dura y cuántos decibelios sube.
# Empieza casi a solas con el bajo, abre en la ventana, se para en el nombre, respira mientras trabaja el asistente y se abre del todo al pulsar «Copiar».
tema = lee('n2')
EMPALME = 0.010
TRAMOS = [(0, 4, 2, 5), (2, 8, 6, 0), (8, 16, 4, 1), (12, 20, 8, 0), (20, 0, 6, 5), (26, 34, 2, 2), (28, 36, 4, 0), (32, 36, 4, 0), (36, 32, 2, -1.5)]
for en, de, dura, sube in TRAMOS:
    a, b = int(round((de - EMPALME) * R)), int(round((de + dura) * R))
    x = np.concatenate([np.zeros((max(0, -a), 2)), tema[max(0, a):b]])
    pon(music, bordes(x.copy(), EMPALME, EMPALME) * 10 ** (sube / 20), en - EMPALME)
# El acorde final se queda sonando en una sala, en vez de cortarse.
azar = np.random.default_rng(7)
sala = azar.standard_normal((int(4 * R), 2)) * np.exp(-np.linspace(0, 5.5, int(4 * R)))[:, None]
acorde = tema[int(32 * R):int(34 * R)] * np.cos(np.linspace(0, np.pi / 2, 2 * R))[:, None] ** .5
eco = np.stack([fftconvolve(acorde[:, c], filtro(sala, 3200, 'low')[:, c]) for c in (0, 1)], 1)
pon(music, bordes(eco / np.abs(eco).max() * .42, .05, .3), 36)

def suena(nombre, t, db, tono=1., en='pico', lado=(0., 0.), ss=0., to=None, entra=.003, sale=.10):
    """Coloca un efecto con su pico, su ataque o su principio en `t`. `lado` recorre el estéreo de un punto a otro."""
    x = lee(nombre)
    x = x[int(ss * R):int(to * R) if to else None].copy()
    x /= np.abs(x).max()
    if tono != 1.: x = resample_poly(x, 1000, int(1000 * tono), axis=0)
    if lado != (0., 0.):
        p, m = np.linspace(*lado, len(x)), x.mean(1)
        x = np.stack([.4 * x[:, 0] + .8 * m * np.cos((p + 1) * np.pi / 4), .4 * x[:, 1] + .8 * m * np.sin((p + 1) * np.pi / 4)], 1)
    e = envolvente(x)
    ancla = {'pico': e.argmax() / R, 'ataque': np.argmax(e > e.max() * .18) / R, 'principio': 0.}[en]
    pon(efectos, bordes(x, entra, sale) * 10 ** (db / 20), t - ancla)

# Pregunta: se teclea la búsqueda, el cursor se suelta y la gota cae hasta la app.
suena('f9', 0.0, -13, en='principio', ss=.30, to=1.30, sale=.05)
suena('g2', 1.72, -17)
suena('g4', 2.0, -9, en='ataque'); suena('f1', 2.02, -13, .9, 'ataque')
suena('g3', 3.15, -20, 1.05); suena('g3', 5.05, -20); suena('g3', 6.15, -19, 1.05)
# El nombre: la cortina tapa y la gota golpea el charco.
suena('04', 7.90, -11); suena('f7', 8.0, -7, en='ataque'); suena('f5', 8.05, -13)
# Copiar: dos teclas a la vez, y lo copiado cae hasta su ficha.
suena('f4', 10.98, -4, en='ataque')
suena('g2', 11.70, -15); suena('g6', 12.0, -6, en='ataque'); suena('g3', 12.45, -20, 1.05)
# La gota lleva el enlace a su colección y el contador sube.
suena('g3', 13.95, -17, lado=(.4, -.6)); suena('g5', 14.2, -13, en='ataque')
suena('g3', 15.85, -20)
# La página ya no está; se pulsa y se abre la copia.
suena('g3', 18.15, -20, .92); suena('g1', 18.98, -9, en='ataque'); suena('g3', 19.18, -17, 1.15)
# Se escribe la petición y se envía.
suena('f9', 20.12, -13, en='principio', ss=.3, to=1.55, sale=.05)
suena('g1', 21.92, -14, en='ataque')
suena('g3', 22.25, -20); suena('g3', 24.50, -19, 1.05); suena('g3', 26.25, -20, 1.1)
# «Copiar»: el remate.
suena('g1', T_COPIAR, -3, en='ataque'); suena('g4', T_COPIAR, -8, en='ataque'); suena('g5', T_COPIAR + .02, -14, .8, 'ataque')
suena('g3', 28.65, -21, .95); suena('g2', 29.85, -19)
# Las cifras: la sangre baja y la nuestra da el golpe.
suena('16', 30.45, -15); suena('g6', 30.82, -13, en='ataque'); suena('17', 31.95, -16); suena('g6', 32.32, -13, 1.1, 'ataque')
for t, tono in [(33, 1.), (34, 1.06), (35, .94)]: suena('g4', t, -7, tono, 'ataque')
suena('04', 35.92, -13); suena('f7', 36.0, -6, .9, 'ataque')

# La música cede un poco debajo de cada golpe.
v = np.sqrt(np.convolve((efectos ** 2).sum(1), np.ones(3600) / 3600, 'same'))
music *= (1 - .38 * np.clip(v / .20, 0, 1))[:, None]
efectos = filtro(efectos, 45, 'high')
final = np.ones(len(music)); z = int(.5 * R); final[-z:] = np.cos(np.linspace(0, np.pi / 2, z))
mezcla = (music * .80 + efectos * .85) * final[:, None]
sf.write(SALIDA, mezcla, R, subtype='FLOAT')
if len(sys.argv) > 3: sf.write(sys.argv[3], efectos * .85, R, subtype='FLOAT')
