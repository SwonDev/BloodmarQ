#!/usr/bin/env python3
"""Mezcla la música. Uso: musica.py propia|mixta|n2 salida.wav"""
import json, os, sys
from comun import *
MODO, SALIDA = sys.argv[1:3]
AQUI = os.path.dirname(os.path.abspath(__file__)); PISTAS = os.environ['OBRA'] + '/pistas'

def grupo(nombre, ganancias={}, solo=None):
    d = f"{PISTAS}/{nombre}"; bus = np.zeros((N, 2)); eco = lee(f'{d}/hall.wav')[:N]
    doc = json.load(open(f"{AQUI}/partitura/{nombre}.json"))
    for i, p in enumerate(doc['tracks']):
        if solo and p['name'] not in solo: continue
        bus += lee(f'{d}/track-{i + 1}.wav')[:N] * db(ganancias.get(p['name'], 0))
    return bus, eco

def cola(x, corte):
    """Los huecos antes de cada golpe: la música se corta en seco y solo queda la sala."""
    g = np.ones(N)
    for a, b in corte:
        i, j = int(a * R), int(b * R); n = int(.03 * R)
        g[i:j] = 0; g[i - n:i] = np.linspace(1, 0, n); g[j - 48:j] = np.linspace(0, 1, 48)
    return x * g[:, None]
HUECOS = [(7.70, 7.995), (27.32, 27.40), (29.75, 29.995), (32.86, 32.995), (33.86, 33.995), (34.86, 34.995), (35.72, 35.995)]
# Mientras la página «ha desaparecido» todo se oye como detrás de una pared; al aparecer la copia se abre.
def apaga(x, a=17.86, b=18.93, f=420):
    y = filtro(filtro(x, f, 'low'), f * 1.3, 'low') * .8
    m = curva([(0, 0), (a, 0), (a + .12, 1), (b, 1), (b + .06, 0), (40, 0)])[:, None]
    return x * (1 - m) + y * m

if MODO == 'n2' or MODO == 'mixta':
    tema = lee(f'{AQUI}/sonidos/n2.flac'); n2 = np.zeros((N, 2)); EMP = .010
    TRAMOS = [(0, 4, 2, 5), (2, 8, 6, 0), (8, 16, 4, 1), (12, 20, 8, 0), (20, 0, 6, 5), (26, 34, 2, 2), (28, 36, 4, 0), (32, 36, 4, 0), (36, 32, 2, -1.5)]
    for en, de, dura, sube in TRAMOS:
        a, b = int(round((de - EMP) * R)), int(round((de + dura) * R))
        x = np.concatenate([np.zeros((max(0, -a), 2)), tema[max(0, a):b]])
        pon(n2, bordes(x.copy(), EMP, EMP) * db(sube), en - EMP)
    acorde = tema[32 * R:34 * R] * np.cos(np.linspace(0, np.pi / 2, 2 * R))[:, None] ** .5
    x = np.zeros((int(3.5 * R), 2)); x[:2 * R] = acorde; x = reverbera(x, sala(3.6, 3600, 7))
    pon(n2, bordes(x / np.abs(x).max() * .42, .05, .3), 36)
    if MODO == 'n2': sf.write(SALIDA, n2, R, subtype='FLOAT'); sys.exit()

M = 'propia' if MODO == 'propia' else 'refuerzo'
perc, eco_p = grupo(f'{M}-percusion', {'Timbal': -2, 'Bombo': 1, 'Djembe': 3, 'Agitador': 4, 'Madera': 3})
sub, _ = grupo(f'{M}-graves', {'Subgrave': 0, 'Lengua': -2}, ['Subgrave', 'Lengua'])
pulso, eco_g = grupo(f'{M}-graves', {'Motor': 0, 'Hierro': 2, 'Contrabajos': 3, 'Chelos': 5}, ['Motor', 'Hierro', 'Contrabajos', 'Chelos'])
moti, eco_m = grupo(f'{M}-motivo', {} if MODO == 'propia' else {'Campanas': -12, 'Cuenco': -10, 'Marimba': 1, 'Pulsado': 4})
ir = sala(2.4, 6000, 3); grande = sala(4.2, 4500, 5)

# La percusión lleva mucho cuerpo: se satura en paralelo y se le da sala propia.
golpe = campana(perc, 58, 1., 2) + .5 * satura(filtro(perc, 90, 'high') * 4, 1.6)
golpe = campana(golpe, 2600, .8, 5) + reverbera(filtro(perc, 160, 'high'), ir) * .5 + eco_p * 1.2
# El pulso se distorsiona un poco para que el bajo se oiga también en altavoces pequeños.
pulso = filtro(pulso, 45, 'high'); pulso = pulso + .7 * filtro(satura(pulso * 6, 1.4), [180, 5200], 'band')
pulso = ancho(campana(pulso, 1500, .7, 3), 1.6) + eco_g + reverbera(filtro(pulso, 250, 'high'), ir) * .22
sub = filtro(sub, 28, 'high'); sub = satura(sub * 1.6, 1.2)
ceden = 1 - .55 * np.clip(rms(filtro(perc, 160, 'low'), 30) / .25, 0, 1)
motivo = moti + eco_m * 1.6 + reverbera(moti, grande) * .5 if MODO == 'propia' else moti + eco_m * .6 + reverbera(moti, ir) * .18

if MODO == 'propia':
    cue, eco_c = grupo('propia-cuerdas'); met, eco_t = grupo('propia-metales')
    arm = cue * 1.1 + met * 1.1 + eco_c * 1.5 + eco_t * 1.5
    arm = filtro(arm, 70, 'high') + .5 * filtro(satura(met * 5, 1.5), [300, 5000], 'band')
    arm = ancho(arm + reverbera(arm, grande) * .45, 1.35)
    cama = (pulso * .95 + sub * 1.0) * ceden[:, None] + arm * 1.35 * (.6 + .4 * ceden)[:, None] + motivo * 1.5
    mezcla = golpe * .9 + cama
    mezcla = cola(apaga(mezcla), HUECOS) + reverbera(filtro(mezcla, 200, 'high'), ir) * .10
    mezcla *= db(curva([(0, 5), (1.9, 5), (2, 3), (7.6, 1), (8, 0), (12, 1), (19.9, 1), (20, 6), (26, 4), (27.9, 2), (28, -1), (40, -1)]))[:, None]
else:
    # n2 manda; Bloodsynth pone el cuerpo debajo y los acentos.
    capas = golpe * curva([(0, 0), (1.99, 0), (2, .55), (8, .75), (12, .4), (20, .3), (26, .4), (28, .5), (36, .65), (40, .6)])[:, None]
    capas += sub * ceden[:, None] * curva([(0, .4), (8, .42), (20, .3), (28, .42), (40, .55)])[:, None]
    capas += pulso * ceden[:, None] * curva([(0, 0), (4, .3), (8, .5), (20, .35), (28, .55), (36, .3), (40, 0)])[:, None]
    capas += motivo * curva([(0, .8), (8, .9), (19.9, .9), (20, .6), (26, .75), (28, 1.0), (40, .9)])[:, None]
    met, eco_t = grupo('refuerzo-metales', {'Cuerda': -5, 'Metal ancho': -3, 'Unisono': 5}); met = campana(ancho(filtro(met, 130, 'high') + eco_t + reverbera(met, ir) * .3, .9), 4000, .6, 4)
    capas += met * ceden[:, None] * curva([(0, 0), (7.9, 0), (8, .8), (10, .55), (19.9, .6), (20, .45), (26, .6), (28, .75), (36, .85), (40, .8)])[:, None]
    bat, eco_b = grupo('refuerzo-bateria', {'Palmas': 4, 'Caja': 7, 'Platillo': 16, 'Platillo abierto': 13})
    capas += (bat + eco_b + reverbera(bat, ir) * .15) * curva([(0, 0), (3.9, 0), (4, .8), (8, 1), (12, 1.1), (19.9, 1.1), (28, 1.2), (36, 1.2), (40, 1)])[:, None]
    g = 1 - .22 * np.clip(rms(filtro(golpe, 160, 'low'), 30) / .3, 0, 1)
    mezcla = cola(apaga(n2 * g[:, None] + capas), HUECOS) + reverbera(filtro(n2 + capas, 200, 'high'), ir) * .09
if MODO == 'mixta': mezcla = campana(mezcla, 6500, .5, 2.5)   # aire y brillo
mezcla = grave_mono(mezcla)
mezcla = comprime(mezcla, -15, 1.8)
sf.write(SALIDA, mezcla, R, subtype='FLOAT')
