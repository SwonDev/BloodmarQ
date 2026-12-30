#!/usr/bin/env python3
"""Escribe la partitura (JSON de Bloodsynth) y la rueda por pistas.

Uso: partitura.py propia|refuerzo   (BS = ruta del binario bloodsynth)
«propia» es la música entera de Bloodsynth; «refuerzo» son solo las capas que
acompañan a n2.flac, sin terceras, para no pisar su armonía.
"""
import json, os, shutil, subprocess, sys

R, FIN, COLA = 48000, 39.5, 3.5
MODO = sys.argv[1]
PROPIA = MODO == 'propia'
AQUI = os.path.dirname(os.path.abspath(__file__))

class Partitura:
    def __init__(self, nombre, sala=2.6): self.nombre, self.sala, self.pistas = nombre, sala, {}
    def pista(self, nombre, instrumento, db=-8, pan=0., send=0., articulacion='natural', **extra):
        self.pistas[nombre] = dict(name=nombre, instrument=instrumento, level_db=db, pan=pan, send=send,
                                   articulation=articulacion, round_robin=True, dynamics=.8, notes=[], **extra)
        def toca(t, dura, midi, fuerza, **mas):
            if t < 0: dura, t = dura + t, 0.
            t = min(t, FIN - .1); dura = min(dura, FIN - t)
            self.pistas[nombre]['notes'].append(dict(at=round(t * R), frames=max(64, round(dura * R)), midi=midi, velocity=round(min(1, max(.02, fuerza)), 3), **mas))
        return toca
    def rueda(self):
        pistas = [p for p in self.pistas.values() if p['notes']]
        for p in pistas: p['notes'].sort(key=lambda n: n['at'])
        doc = dict(schema=1, frames=round(FIN * R), tail=round(COLA * R), bpm=120., seed=8, gain_db=-3., hall_s=self.sala, hall_db=-9., tracks=pistas)
        f = f'{AQUI}/partitura/{MODO}-{self.nombre}.json'
        json.dump(doc, open(f, 'w'), indent=1)
        d = f"{os.environ['OBRA']}/pistas/{MODO}-{self.nombre}"
        shutil.rmtree(d, ignore_errors=True); os.makedirs(os.path.dirname(d), exist_ok=True)
        r = subprocess.run([os.environ['BS'], 'score', 'stems', f, d], capture_output=True, text=True)
        if r.returncode: sys.exit(f'{self.nombre}: {r.stderr or r.stdout}')
        print(self.nombre, len(pistas), 'pistas', sum(len(p['notes']) for p in pistas), 'notas')

# Compás a compás (2 s cada uno): fundamental en grave y acorde. RE menor que acaba en RE mayor.
Dm, Bb, F, Gm, A, D = [50, 57, 62, 65], [46, 53, 58, 62], [41, 53, 57, 60], [43, 50, 58, 62], [45, 52, 57, 61], [50, 57, 62, 66]
if PROPIA:
    RAIZ = [26, 26, 26, 22, 26, 22, 26, 22, 31, 33, 26, 22, 29, 33, 26, 22, 31, 33, 26, 26]
    ACORDE = [Dm, Dm, Dm, Bb, Dm, Bb, Dm, Bb, Gm, A, Dm, Bb, F, A, Dm, Bb, Gm, A, D, D]
else:  # las fundamentales de n2 ya montada
    RAIZ = [26, 26, 26, 26, 31, 33, 26, 26, 26, 26, 26, 26, 26, 26, 33, 33, 33, 33, 26, 26]
    ACORDE = [[r + 24, r + 31, r + 36] for r in RAIZ]

def nivel(t):
    """Cuánta energía pide la película en cada momento."""
    for a, b, x, y in [(0, 2, .2, .3), (2, 6, .45, .55), (6, 7.6, .6, .85), (7.6, 8, 0, 0), (8, 10, .9, .5), (10, 12, .5, .62), (12, 17.8, .62, .74), (17.8, 19, .12, .12),
                       (19, 19.7, .6, .7), (19.7, 20, 0, 0), (20, 24, .3, .36), (24, 26, .4, .5), (26, 27.35, .55, .8), (27.35, 28, .15, .2), (28, 29.7, .92, .95), (29.7, 30, 0, 0),
                       (30, 32.8, .96, 1), (32.8, 33, 0, 0), (33, 33.8, .9, .9), (33.8, 34, 0, 0), (34, 34.8, .95, .95), (34.8, 35, 0, 0), (35, 35.6, 1, 1), (35.6, 36, 0, 0)]:
        if a <= t < b: return x + (y - x) * (t - a) / (b - a)
    return 0.
def dado(*k):
    import zlib; return (zlib.crc32(repr(k).encode()) % 1000) / 1000

# ── Percusión ─────────────────────────────────────────────────────────────
p = Partitura('percusion', 2.2)
taiko, taiko2, tom = p.pista('Taiko', 'taiko', -5, send=.25), p.pista('Taiko ancho', 'taiko', -9, .35, .35), p.pista('Timbal', 'floor_tom', -9, -.35, .3)
bombo, membrana = p.pista('Bombo', 'studio_kick', -6, punch=.8), p.pista('Membrana', 'drum', -7, send=.3)
djembe, madera, metal = p.pista('Djembe', 'djembe', -13, .3, .3), p.pista('Madera', 'wood', -20, -.4, .4, tight=.7), p.pista('Metal', 'metal', -25, .5, .6, bright=.4)
q = Partitura('bateria', 1.2)
palma, caja = q.pista('Palmas', 'clap', -12, 0, .3), q.pista('Caja', 'wire_snare', -14, .05, .25)
platillo, abierto = q.pista('Platillo', 'hat', -10, .25, .08), q.pista('Platillo abierto', 'open_hat', -15, -.2, .12)
aire, plato = p.pista('Agitador', 'shaker', -24, .25, .2), p.pista('Plato', 'crash', -20, 0, .5)
for t, f in [(2, .8), (8, 1), (12, .85), (20, .6), (28, .95), (30, 1), (33, .85), (34, .93), (35, 1), (36, 1)]:
    taiko(t, 1.6, 50, f); taiko2(t + .004, 1.6, 53, f * .8); membrana(t, 1.4, 45, f)
for t, f in [(8, .7), (28, .7), (30, .85), (36, .9)]: plato(t, 2.5, 57, f)
for s in range(0, 316):
    t = s / 8; n = nivel(t); paso = s % 16
    if not n or t in (2, 8, 12, 20, 28, 30, 33, 34, 35): continue
    if 2 <= t < 20 or t >= 28:
        # Un galope pesado: negra, y el empujón antes del tercer tiempo.
        if paso in (0, 8) and n > .4: bombo(t, .5, 57, .55 + .4 * n)
        if paso in (6, 14) and n > .55: taiko(t, .9, 55, (.3 + .3 * n) * (1 if PROPIA else .6))
        if paso in (3, 11, 13) and n > .58: tom(t, .6, 57 + (paso == 13) * 3, .25 + .35 * n)
        if paso in (7, 10, 15) and n > .6: djembe(t, .3, 57 + 4 * dado(s), .2 + .4 * n * dado(s, 1))
        if paso in (4, 12) and n > .7: taiko2(t, .9, 60, .35 + .3 * n); madera(t, .2, 50, .4 * n)
        if not PROPIA:
            if paso in (4, 12) and t >= 4 and n > .4: palma(t, .3, 57, .55 + .4 * n); caja(t, .25, 60, .3 + .5 * n)
            if t >= 4: platillo(t, .05, 57, (.75 if paso % 4 == 2 else .4) * (.5 + .5 * n))
            if t >= 12 and paso % 4 == 2: abierto(t, .15, 57, .35 + .4 * n)
        if n > .5: aire(t, .1, 57, (.5 if paso % 4 == 2 else .22) * n)
        if t >= 30 and paso % 2 == 0: tom(t, .4, 62, .3 + .1 * (paso % 4 == 0))
    elif 20 <= t < 28:
        if paso in (0, 6) and n: bombo(t, .5, 54, .35 + .3 * n)
        if paso in (4, 11) and n > .3: madera(t, .15, 57 + 5 * dado(s), .25 + .2 * n)
        if t >= 26 and paso % 2 == 0: tom(t, .5, 52 + (t - 26) * 5, .2 + .3 * (t - 26))
        if t >= 24: aire(t, .1, 57, .3 * n * (1 if paso % 4 == 2 else .5))
for s in range(12): tom(6.9 + s / 16, .3, 50 + s, .12 + .035 * s)   # redoble hacia el título
for t in (4, 6, 10, 14, 16, 24): metal(t, 1.2, 38, .5) if PROPIA else None
p.rueda()
if not PROPIA: q.rueda()

# ── Graves y pulso ────────────────────────────────────────────────────────
g = Partitura('graves', 1.6)
sub, reese = g.pista('Subgrave', 'sine_drop', -7), g.pista('Lengua', 'reese', -10, warm=.6, grit=.45)
motor, sierra = g.pista('Motor', 'pulse_motor', -12, warm=.6, grit=.35), g.pista('Hierro', 'iron_stack', -16, grit=.5)
arco, arco2 = g.pista('Contrabajos', 'double_bass', -9, -.2, .25, 'short'), g.pista('Chelos', 'cello', -13, .25, .3, 'short')
sub(0, 1.8, 26, .75)
for c, raiz in enumerate(RAIZ):
    t = 2. * c; bajo = raiz if raiz > 22 else 34
    if 1 <= c < 18:
        if c not in (3, 9, 13, 17): sub(t, 1.7, bajo, .75 if 10 <= c < 14 else .9)
        else: sub(t, 1.1, bajo, .8)
    if c in (4, 14, 15, 16, 17): reese(t, 1.6 if c != 17 else 1.55, bajo, .8)
    for s in range(16):
        u = t + s / 8; n = nivel(u)
        if not n or u >= 36 or u < 2 or 8 <= u < 10: continue
        calma = 20 <= u < 26
        salto = [0, 0, 12, 0, 0, 7, 0, 12, 0, 0, 12, 0, 7, 0, 12, 10 if PROPIA else 12][s]
        if s % 2 == 0 or n > .8: motor(u, .11, bajo + (12 if bajo < 28 else 0), (.35 + .5 * n) * (1 if s % 4 == 0 else .75))
        if u >= 4 and not calma: arco(u, .13, bajo + 12 + salto, (.25 + .6 * n) * (1 if s % 4 == 0 else .7 + .2 * dado(s, c)))
        if u >= 12 and not calma and n > .6: arco2(u, .12, bajo + 24 + salto, (.2 + .6 * n) * (1 if s % 4 == 2 else .7))
        if n > .9 and s % 2 == 0: sierra(u, .2, bajo + 12, .6)
sub(36, 3.3, 26, 1); reese(36, 2.8, 26, .7)
g.rueda()

# ── Armonía ───────────────────────────────────────────────────────────────
if PROPIA:
    a, b = Partitura('cuerdas', 3.4), Partitura('metales', 3.4)
    chelo, viola, violin = a.pista('Chelo', 'cello', -10, .3, .45), a.pista('Viola', 'viola', -14, -.15, .5), a.pista('Violines', 'dawn_strings', -13, -.3, .55)
    trompa, trombon, tuba = b.pista('Trompas', 'french_horn', -11, -.25, .5), b.pista('Trombones', 'trombone', -14, .25, .45), b.pista('Tuba', 'tuba', -11, 0, .35)
    cine, coro, coro2 = b.pista('Metal ancho', 'cinema_brass', -9, 0, .5), b.pista('Coro grave', 'bass_chant', -13, 0, .6), b.pista('Coro', 'cloud_choir', -13, 0, .6)
    sombra, niebla = a.pista('Sombra', 'shadow_bloom', -13, 0, .5), a.pista('Niebla', 'tape_haze', -16, 0, .5)
    sombra(0, 2.2, 38, .5); sombra(0, 2.2, 45, .35)
    for c, ac in enumerate(ACORDE[:18]):
        t = 2. * c; n = nivel(t + .5); hasta = 1.95 if c not in (3, 9, 14, 17) else 1.6
        if c == 8: hasta = 1.8
        if c >= 1: sombra(t, hasta + .1, ac[0] - 12 if ac[0] > 45 else ac[0], .4 + .3 * n)
        if 2 <= c < 18 and c != 8: niebla(t, hasta + .1, ac[1], .35 + .25 * n); niebla(t, hasta + .1, ac[2], .35 + .25 * n)
        if c in (1, 2, 3, 5, 6, 7, 9): chelo(t - .04, hasta, ac[0], .35 + .4 * n, crest=.6); viola(t - .04, hasta, ac[2], .25 + .4 * n, crest=.6)
        if c in (3, 7, 13): trompa(t, hasta, ac[1], .4); trompa(t, hasta, ac[2], .4)
        if c in (4, 14, 15, 16, 17):
            for v in ac: cine(t - .02, hasta, v, .75)
            tuba(t, hasta, ac[0] - 12, .85); trombon(t, hasta, ac[0], .8); trombon(t, hasta, ac[1], .75); trompa(t, hasta, ac[2], .8); trompa(t, hasta, ac[3], .8)
            coro(t, hasta, ac[0], .8); coro(t, hasta, ac[1], .7); coro2(t, hasta, ac[2] + 12, .7); coro2(t, hasta, ac[3] + 12, .7)
            for v in ac[1:]: violin(t, hasta, v + 12, .75)
        if 10 <= c < 14: violin(t, hasta + .1, ac[2] + 12, .25 + .05 * (c - 10)); coro2(t, hasta + .1, ac[1] + 12, .25 + .06 * (c - 10))
        if c in (8, 9): coro2(t + (1 if c == 9 else 0), 1.6 if c == 8 else .7, ac[2], .4)
    for v in (38, 45, 50, 54, 57, 62):
        cine(36, 2.6, v, .85); violin(36, 3.2, v + 12, .7)
    for v in (26, 38): tuba(36, 2.4, v, .9)
    for v in (45, 50, 54): trombon(36, 2.4, v, .8); trompa(36, 2.6, v + 12, .75); coro(36, 3, v - 7 if v == 45 else v, .75)
    for v in (62, 66, 69, 74): coro2(36, 3.2, v, .75)
    sombra(36, 3.4, 38, .8); chelo(36, 3.2, 50, .7); viola(36, 3.2, 57, .7)
    a.rueda(); b.rueda()
else:
    # Metales abiertos y luminosos: fundamental, quinta y novena; la tercera, siempre mayor. Sin coro ni tubas.
    b = Partitura('metales', 2.6)
    cine, unisono, cuerda = b.pista('Metal ancho', 'cinema_brass', -11, 0, .45), b.pista('Unisono', 'neon_unison', -15, 0, .4), b.pista('Cuerda', 'dawn_strings', -13, 0, .55)
    ABIERTO = {26: (50, 57, 62, 64, 69), 31: (50, 55, 59, 62, 67), 33: (52, 57, 61, 64, 69)}
    for c in range(4, 18):
        t = 2. * c; ac = ABIERTO[RAIZ[c]]; fuerte = c in (4, 14, 15, 16, 17); calma = 10 <= c < 14; hasta = 1.6 if c in (3, 9, 14, 17) else 1.95
        for v in ac[1:]: cuerda(t, hasta, v + 12, .7 if fuerte else .3 + .04 * (c - 10) if calma else .45)
        if fuerte:
            for v in ac: cine(t - .02, .85 if c > 14 else hasta, v, .7)
        # Acordes cortos y sincopados: empujan hacia delante en vez de amenazar.
        if c >= 6 and not calma:
            for s in (0, 3, 6, 10, 12):
                if nivel(t + s / 8):
                    for v in ac[1:4]: unisono(t + s / 8, .16, v + 12, (.75 if fuerte else .5) * (1 if s in (0, 6) else .8))
    for v in (38, 50, 57, 62, 66, 69, 74): cine(36, 2.8, v, .75); cuerda(36, 3.2, v + 12, .7)
    for v in (62, 66, 69, 74): unisono(36, .5, v, .7)
    b.rueda()

# ── Motivo: la gota ───────────────────────────────────────────────────────
m = Partitura('motivo', 2.8)
piano, cristal, arpa = m.pista('Fieltro', 'felt_piano', -8, -.1, .55), m.pista('Cristal', 'kalimba', -12, .3, .6), m.pista('Arpa', 'concert_harp', -13, -.35, .5)
campana, cuenco = m.pista('Campanas', 'tubular_bells', -15, 0, .7), m.pista('Cuenco', 'singing_bowl', -14, .1, .6)
cuenco(0, 1.9, 50, .5)
for t, f in [(8, .7), (28, .55), (30, .65), (36, .8)]: campana(t, 3, 62, f); cuenco(t, 3, 50, f)
if PROPIA:
    # Tres notas que caen, como una gota: LA, FA, RE… y al final suben a FA sostenido.
    for t, notas in [(1.0, (69, 0, 0)), (4.5, (74, 69, 65)), (8.5, (74, 69, 65)), (10.5, (70, 65, 62)), (14.5, (74, 70, 65)), (16.5, (70, 67, 62)), (19.0, (73, 76, 81))]:
        for i, v in enumerate(notas):
            if v: piano(t + i * .25, 1.2, v, .6 - .08 * i); cristal(t + i * .25 + .375, .8, v + 12, .28 - .05 * i)
    for t, v in [(28, 74), (28.75, 77), (29.25, 76), (30, 74), (30.75, 70), (31.25, 74), (31.5, 77), (32, 79), (32.5, 74)]: piano(t, 1, v, .7); arpa(t, 1, v + 12, .5); campana(t, 1, v, .35)
    for i, v in enumerate((62, 66, 69, 74, 78, 81)): arpa(36 + i * .09, 2.5, v, .65); piano(36 + i * .09, 2.5, v, .5)
    piano(37.0, 2.3, 78, .5); piano(37.25, 2.2, 74, .45); cristal(37.5, 1.8, 86, .3)
if not PROPIA:
    # El gancho: cinco notas que suben, como la gota que rebota. Suena en cuanto la app encuentra algo y vuelve entero al final.
    marimba, pulsado = m.pista('Marimba', 'marimba', -9, .2, .35), m.pista('Pulsado', 'laser_pluck', -15, -.25, .4)
    GANCHO = {26: (62, 69, 74, 76, 81), 31: (62, 67, 71, 74, 79), 33: (64, 69, 73, 76, 81)}
    for c in [2, 3, 4, 5, 6, 7, 8, 14, 15, 16, 17]:
        nota = GANCHO[RAIZ[c]]
        for k, s in enumerate((0, 3, 6, 8, 11, 14)):
            t = 2. * c + s / 8
            if not nivel(t): continue
            f = .45 + .4 * nivel(t); v = nota[(0, 1, 2, 4, 3, 2)[k]]
            marimba(t, .5, v, f)
            if c >= 6: pulsado(t, .3, v + (12 if c >= 14 else 0), f)
    for i, v in enumerate((62, 69, 74, 78, 81, 86)): marimba(36 + i * .125, 1.5, v, .8 - .05 * i); pulsado(36 + i * .125, .6, v, .6); arpa(36 + i * .125, 2, v, .6)
for s in range(64):
    t = 20 + s / 8; ac = ACORDE[int(t // 2)]
    if t >= 27.3: break
    v = (ac + [ac[0] + 12])[[0, 2, 1, 3, 2, 4, 1, 3][s % 8] % (len(ac) + 1)] + 12
    while v < 57: v += 12
    f = .24 + .2 * (s % 4 == 0) + .02 * (t - 20) + .1 * dado(s)
    (cristal if s % 2 else piano)(t, .6, v, f)
    if t >= 24: arpa(t, .5, v + 12, f * .6)
m.rueda()
