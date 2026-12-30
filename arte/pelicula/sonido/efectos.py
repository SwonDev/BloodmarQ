#!/usr/bin/env python3
"""Efectos de la película, clavados a la imagen. Uso: efectos.py salida.wav marcas.json es|en|zh

La materia viene de Bloodsynth (voces «ref.*», «foley.*» y del motor) y, donde se
indica con codex(), de los efectos de la película anterior. Cada voz de Bloodsynth
se rueda dos veces con la misma toma y otro azar: una para cada oído.
"""
import hashlib, json, os, subprocess, sys
from comun import *
AQUI = os.path.dirname(os.path.abspath(__file__)); BANCO = f'{AQUI}/sonidos/bloodsynth'; os.makedirs(BANCO, exist_ok=True)
seco, humedo, bajos = np.zeros((N, 2)), np.zeros((N, 2)), np.zeros((N, 2))
MARCAS, USADOS, PUESTOS = [], set(), []
azar = np.random.default_rng(1978); IDIOMA = sys.argv[3]

# ── Materia prima ─────────────────────────────────────────────────────────
def rueda(voz, semilla, tono, color, fuerza, tamano, aspero, dura):
    cue = dict(id='c', at=dict(ticks=0, scale=R), sound=voz, length=int(dura * R), color=color, force=fuerza, pitch=tono, pan=0., gain_db=-6., seed=semilla,
               body='', edge='', distance_m=1., obstruction=0., room=0., blend=.5, surface=0, interaction=0, scale=tamano, roughness=aspero, wetness=0.,
               environment=0, travel=0., evolution=0., fade_in=0, fade_out=0)
    hoja = dict(schema=1, start=0, frames=int(dura * R), cues=[cue]); texto = json.dumps(hoja, sort_keys=True)
    n = f"{voz.replace(' ', '_')}-{hashlib.sha1(texto.encode()).hexdigest()[:10]}"; USADOS.add(n); f = f'{BANCO}/{n}'
    if not os.path.exists(f + '.flac'):
        open(f + '.json', 'w').write(texto); w = f"{os.environ['OBRA']}/{n}.wav"
        if os.path.exists(w): os.remove(w)
        r = subprocess.run([os.environ['BS'], 'sound', 'sheet', f + '.json', w], capture_output=True, text=True)
        if r.returncode: sys.exit(f'{voz}: {r.stderr}')
        x = lee(w); os.remove(w); p = np.abs(x).max() + 1e-9
        sf.write(f + '.flac', x / p * .9, R, subtype='PCM_24')
    return lee(f + '.flac')
def voz(nombre, toma=0, tono=.5, color=.5, tamano=.5, aspero=.5, fuerza=.8, dura=1.8):
    """Una voz de Bloodsynth en estéreo. Bajar `tono` y subir `tamano` la hace más grande y más espesa."""
    if nombre.startswith('ref.'):
        a, b = (rueda(nombre, 41 + toma + k, tono, color, fuerza, tamano, aspero, dura)[:, 0] for k in (0, 840))
        m = min(len(a), len(b)); c = (a[:m] + b[:m]) * .5
        return limpia(np.stack([.55 * c + .6 * a[:m], .55 * c + .6 * b[:m]], 1))
    return limpia(rueda(nombre, 41 + toma, tono, color, fuerza, tamano, aspero, dura))
def codex(nombre): return limpia(lee(f'{AQUI}/sonidos/{nombre}.flac'))
def limpia(x):
    x = filtro(x, 24, 'high'); e = rms(x, 6); fin = len(e) - np.argmax(e[::-1] > e.max() * 10 ** -3)
    x = x[:fin].copy(); return x / (np.abs(x).max() + 1e-9)
def ataque(x):
    """Donde el oído sitúa el ataque: el pie de la subida que lleva a la mitad del pico, no el roce que haya antes."""
    e = rms(filtro(x, 60, 'high'), 3); c = int(np.argmax(e > e.max() * .5)); a = max(0, c - int(.025 * R)); bajo = np.nonzero(e[a:c] < e.max() * .2)[0]
    return a + int(bajo[-1]) if len(bajo) else a
def lleva(x, a, b):
    """Recorre el estéreo de a a b, con potencia constante; el ancho propio se queda."""
    p = np.linspace(a, b, len(x)); m = x.mean(1); d = (x[:, 0] - x[:, 1]) / 2 * .7
    return np.stack([m * np.cos((p + 1) * np.pi / 4) * 1.414 + d, m * np.sin((p + 1) * np.pi / 4) * 1.414 - d], 1)
def tono(x, k): return resample_poly(x, 1000, int(round(1000 * k)), axis=0)

def pega(x, t, nivel, sala=.0, lado=0., sale=.08, grave=False, largo=None):
    """Clava el ataque de `x` en `t`: nada suena antes salvo 4 ms de entrada."""
    i = ataque(x); x = x[max(0, i - 192):].copy()
    if largo: x = x[:int(largo * R)]
    x = bordes(x, .003, sale) * db(nivel)
    if lado: x = lleva(x, lado, lado)
    PUESTOS.append((int(round((t - min(i, 192) / R) * R)), x))
    pon(bajos if grave else seco, x, t - min(i, 192) / R)
    if sala: pon(humedo, x * sala, t - min(i, 192) / R)
def marca(t, que, tipo='golpe', error=None):
    """Apunta el momento y mide, sobre las capas ya sumadas de ese golpe, a cuántos milisegundos queda su ataque."""
    if tipo in ('golpe', 'suave'):
        a = int((t - .05) * R); y = np.zeros((int(.2 * R), 2))
        for i, x in PUESTOS:
            if abs(i / R - t) < .012: pon(y, x, (i - a) / R)
        e = rms(filtro(y, 60, 'high'), 2); error = (np.argmax(e > e.max() * .25) + a - t * R) / R * 1000
    MARCAS.append(dict(t=round(t, 4), que=que, tipo=tipo, error_ms=None if error is None else round(float(error), 1)))

def forma(x, dura, cima, sube=2., baja=2.):
    """Aplana la voz y le pone una curva con la cima en la fracción `cima`: el pico de energía cae donde manda la imagen."""
    n = int(dura * R)
    while len(x) < n * 1.05:  # se prolonga solapando la propia textura, al revés para que no se repita
        k = min(len(x) // 3, int(.12 * R)); y = x[::-1].copy(); w = np.sin(np.linspace(0, np.pi / 2, k))[:, None]
        x = np.concatenate([x[:-k], x[-k:] * w[::-1] + y[:k] * w, y[k:]])
    x = x[:n]; e = rms(x, 90); x = x / (e + e.max() * .08)[:, None] ** .85
    s = np.linspace(0, 1, n); c = np.where(s < cima, (s / cima) ** sube, ((1 - s) / (1 - cima)) ** baja)
    x = x * c[:, None]; brillo = filtro(x, 900, 'high'); x = x - brillo + brillo * (c ** .8)[:, None] * 1.15
    return x / np.abs(x).max()
def aire(centro, dura, nivel, capas, lado=(0, 0), cima=.5, sube=2., baja=2., sala=.12, que=None, calla=None):
    """Un soplo hecho de varias voces, con el máximo de energía justo en `centro`."""
    n = int(dura * R); y = np.zeros((n, 2))
    for x, g in capas: y += forma(x, dura, cima, sube, baja) * db(g)
    y = lleva(y / np.abs(y).max(), *lado); e = rms(y, 40); i = int(np.average(np.arange(n), weights=np.where(e > e.max() * .97, e, 0)))
    y = bordes(y, .01, .02) * db(nivel)
    if calla:   # se hace a un lado justo antes del golpe, para que el golpe entre limpio, y después solo escurre
        s = centro + (np.arange(n) - i) / R - calla; y *= np.interp(s, [-.030, -.012, .06, .25], [1, .16, .16, .55])[:, None]
    pon(seco, y, centro - i / R); pon(humedo, y * sala, centro - i / R)
    if que:   # la cima se mide otra vez, con una ventana distinta de la que sirvió para colocarla
        f = rms(y, 60); cima_real = np.average(np.arange(n), weights=np.where(f > f.max() * .95, f, 0)); marca(centro, que, 'soplo', (cima_real - i) / R * 1000)
def sub(t, nivel, f=36.7, dura=.9, salto=1.6):
    """El fondo de los golpes grandes: un seno que cae hasta RE y se apaga; en mono."""
    s = np.arange(int(dura * R)) / R; h = f * (1 + (salto - 1) * np.exp(-s / .035)); y = np.sin(2 * np.pi * np.cumsum(h) / R)
    y = y + .55 * np.sin(4 * np.pi * np.cumsum(h) / R) * np.exp(-s / (dura * .16))   # la octava, para altavoces pequeños
    y = np.tanh(1.5 * y * np.exp(-s / (dura * .28))) * np.minimum(1, s / .003); y *= np.minimum(1, (dura - s) / .1)
    pon(bajos, np.repeat(y[:, None], 2, 1) * db(nivel), t)

# ── Paleta ────────────────────────────────────────────────────────────────
# Todo lo líquido baja entre media octava y octava y media: el agua se vuelve espesa.
def chapoteo(i): return voz('ref.splash.plunge', 0, [.20, .12, .26, .16][i % 4], .42, [.75, .9, .7, .85][i % 4])
def barro(i): return voz('ref.step.puddle', [1, 2, 3][i % 3], [.12, .2, .06][i % 3], .34, .85)
def fango(i): return voz('ref.step.mud', [1, 2, 3][i % 3], [.15, .08, .2][i % 3], .38, .8)
def glup(i, t=.4): return voz('ref.water.plop', i % 3, t, .45, .65)
def burbujas(i, t=.2): return voz('ref.straw.bubbles', i % 3, t, .4, .8)
def vertido(i, t=.0, d=2.8): return voz('ref.drink.pour', i % 3, t, .34, .95, dura=d)
def sorbo(t=.1): return voz('ref.drain.gurgle', 0, t, .36, .8, dura=2.8)
def cuero(i, t=.2): return voz('ref.leather.grab', i % 2, t, .4, .7)
def baba(t=.15): return voz('ref.egg.crack', 0, t, .34, .8)
def cuerpo(i, t=.35): return voz('ref.punch.body', [4, 5, 6, 7][i % 4], t, .5, .6)
def peso(i, t=.35): return voz('ref.bass_drum.orchestral', i % 4, t, .45, .6)
def trueno(i, t=.3): return voz('ref.explosion.far', [0, 3, 2][i % 3], t, .4, .7)
def masa(t=.3): return voz('ref.heavy_drop.floor', 0, t, .45, .7)

def golpe(t, fuerza, i, que, lado=0., sala=.35, mojado=0., largo=1.4):
    """Un golpe de sangre: chasquido, cuerpo, fondo, salpicadura y cola. `fuerza` va de 0 a 1."""
    g = 14 * (fuerza - 1)
    pega(cuerpo(i, .45), t, -5 + g, .15, lado)
    pega(tono(codex('g4-golpe'), .86 + .05 * (i % 3)), t, -9 + g, .2)
    if fuerza > .45: pega(peso(i), t, -4 + g, sala, grave=False); sub(t, -7.5 + g, 36.7, .5 + .55 * fuerza)
    if fuerza > .6: pega(trueno(i, .42), t, -12 + g, sala, largo=1.2, sale=.6); pega(masa(.2 + .05 * (i % 2)), t, -9 + g, sala)
    pega(chapoteo(i), t + .004, -8 + g + mojado, sala * .8, lado)
    pega(barro(i), t + .010, -11 + g + mojado, sala, -lado * .6)
    pega(voz('ref.splash.plunge', 1, .30 + .05 * (i % 3), .4, .6), t + .002, -14 + g + mojado, sala, -lado * .5)   # el brillo de lo mojado
    pega(voz('ref.step.puddle', [3, 1, 2][i % 3], .42, .5, .5), t + .018, -15 + g + mojado, sala, .4 if i % 2 else -.4)
    pega(glup(i, .22), t + .030, -13 + g + mojado, sala, .35 if i % 2 else -.35)
    # Las gotas que vuelven a caer, cada vez más tenues y repartidas.
    for k in range(int(3 + 5 * fuerza)):
        d = .11 + largo * .75 * azar.random() ** 1.3; pega(glup(k + i, .30 + .12 * int(3 * azar.random())), t + d, -21 + g - 9 * d / largo + mojado, .7, azar.uniform(-.85, .85))
    marca(t, que)

def recuadro(t, i, grande=False, lado=.3, nivel=0., que='recuadro'):
    """Algo se despega de la ventana y viene hacia quien mira: ventosa, empuje de aire y, si es grande, peso."""
    n = nivel + (1.5 if grande else -1)
    pega(glup(i, .30 - (.1 if grande else 0)), t, -14 + n, .25, lado * .6)
    pega(cuero(i, .15), t + .002, -19 + n, .2, lado)
    pega(voz('ref.tap.fingertip', 0, .3, .4, .6), t, -15 + n, .2)
    aire(t + (.13 if grande else .09), .42 if grande else .30, -21 + n, [(voz('ref.whoosh.stick', i % 5, .4, .55, .6), 0), (voz('ref.cloth.flag', i % 3, .3, .4, .6), -7)], (0, lado), .34, 1.3, 1.8)
    if grande: pega(cuerpo(i, .2), t, -15 + n, .3); sub(t, -19 + n, 49, .4, 1.4)
    marca(t, que, 'suave')

def recoge(c, i, lado, nivel=0.):
    """El recuadro vuelve a la ventana: un sorbo corto de aire que se cierra."""
    aire(c, .24, -15 + nivel, [(voz('ref.whoosh.stick', i, .5, .55, .5), 0), (voz('ref.cloth.flag', i, .45, .5, .5), -5)], (lado, 0), .62, 1.4, 1.4, .15, 'se recoge el recuadro')
def vuelco(c, i, de=-.8, a=.8, nivel=0., oscuro=False, que='vuelco'):
    capas = [(voz('ref.whoosh.heavy', 0, .42 + .05 * (i % 3), .5, .5), 0), (voz('ref.whoosh.low', [0, 2, 1][i % 3], .4, .5, .55), -2), (vertido(i, .02), -9 if not oscuro else -6)]
    if not oscuro: capas += [(voz('ref.whoosh.airy', [0, 3, 2][i % 3], .5, .6, .5), -4), (codex(['g3-aire-b', 'g2-aire-a'][i % 2]), -3)]
    aire(c, .62, -5.5 + nivel, capas, (de, a), .52, 2.4, 2.2, .2, que)

def cortina(t, i, nivel=0.):
    """Sangre espesa que cae en 0,36 s y escurre en 0,48."""
    aire(t - .035, .74, -6 + nivel, [(vertido(0, 0.), 0), (sorbo(.15), -6), (burbujas(i, .15), -5), (voz('ref.toilet.flush', i % 2, .25, .4, .7), -4), (chapoteo(i), -5), (voz('ref.whoosh.low', i % 4, .2, .4, .8), -3)], (-.35 if i % 2 else .35, 0), .56, 1.7, 1.5, .25, calla=t)
    x = codex('04-telon-a'); e = rms(x, 40).argmax() / R; x = bordes(x, .02, .2) * db(-15 + nivel); s = np.arange(len(x)) / R - .05 - e
    pon(seco, x * np.interp(s, [-.030, -.012, .06, .25], [1, .16, .16, .7])[:, None], t - .05 - e)
    escurre = tono(sorbo(.12), .95 + .06 * i)[int(.3 * R):int(1.15 * R)]
    y = bordes(escurre / np.abs(escurre).max(), .04, .5) * db(-19 + nivel); pon(seco, y, t + .02); pon(humedo, y * .4, t + .02)
    for k in range(6): d = .10 + .62 * azar.random(); pega(burbujas(k, .2 + .15 * int(2 * azar.random())), t + d, -25 + nivel - 5 * d, .4, azar.uniform(-.8, .8), largo=.35)

def cae(t0, t1, nivel, i=0, lado=(0, 0)):
    """Algo cae y se acerca: el aire crece y se corta justo antes del golpe."""
    d = t1 - t0; x = sum(forma(a, d, .97, 1.9, .5) * db(g) for a, g in [(voz('ref.whoosh.rope', i % 2, .15, .45, .7), 0), (voz('ref.whoosh.spin', 0, .1, .4, .8), -3), (vertido(1, .05), -7), (voz('ref.pass.flyby', 0, .35, .4, .6), -3)])
    x = lleva(x / np.abs(x).max(), *lado) * db(nivel); pon(seco, bordes(x, .02, .015), t1 - d - .014); pon(humedo, x * .15, t1 - d - .006)

TECLAS = [('ref.keyboard.mechanical', 0), ('ref.keyboard.laptop', 1), ('ref.keyboard.mechanical', 1), ('ref.keyboard.desktop', 1), ('ref.keyboard.laptop', 3), ('ref.keyboard.desktop', 4)]
def tecla(t, i, nivel, lado=0.):
    v, k = TECLAS[i % len(TECLAS)]
    pega(voz(v, k, .34 + .03 * (i * 5 % 4), .36, .6), t, nivel, .12, lado, .03, largo=.12)
    pega(voz('ref.tap.fingertip', 0, .32 + .04 * (i * 3 % 5), .4, .6), t, nivel - 5, .1, lado, .03, largo=.09)
    pega(glup(i, .62 + .03 * (i % 3)), t + .004, nivel - 19, .25, -lado, .03, largo=.10)

# ── La película ───────────────────────────────────────────────────────────
# 0-2 · Se teclea la búsqueda: cada letra, en el fotograma en que aparece. En t = 0 ya hay dos puestas.
frase = dict(es='escribir con la voz', en='talk instead of typing', zh='用说话代替打字')[IDIOMA]
veces, dedos = len(frase) - 2, np.random.default_rng(17)   # azar propio: el resto de la película suena igual en los tres idiomas
for k in range(1, veces + 1):
    t = .90 * k / veces; letra, antes = frase[k + 1], frase[k]
    fuerza = 0 if IDIOMA == 'zh' else (3 if antes == ' ' else -1 if letra == ' ' else 0) + (-5 if k % 2 else 0) + dedos.uniform(-2, .5)
    tecla(t, k, -14 + fuerza + (1.5 if IDIOMA == 'zh' else 0), -.25 + .5 * k / veces)
    if k in (1, veces): marca(t, 'primera tecla' if k == 1 else 'última tecla')
# El cursor se derrite: burbujas, cuero mojado y un hilo que se estira.
pega(burbujas(0, .25), .98, -14, .3, largo=.5); pega(fango(1), 1.02, -18, .3); pega(burbujas(1, .05), 1.10, -19, .3, .2, largo=.5)
aire(1.22, .42, -21, [(cuero(0, .02), 0), (vertido(2, .0), -4)], (0, .1), .6); marca(.98, 'el cursor se derrite', 'suave')
cae(1.26, 2.0, -8)
golpe(2.0, .80, 0, 'la gota da en la ventana', mojado=1)
recuadro(2.28, 0, lado=.35); recuadro(3.05, 1, True, .3, que='resultado grande')
vuelco(5.0, 0, -.8, .8)
recuadro(5.22, 2, lado=.35); recuadro(6.05, 3, True, .3, que='resultado grande')
# 8 · El título.
cortina(8.0, 0, 0)
golpe(8.0, 1.0, 1, 'el título', sala=.5, mojado=2, largo=1.6); pega(cuerpo(3, .5), 8.0, -4, .3); pega(codex('f7-golpe-final'), 8.0, -11, .3); pega(codex('f5-chapoteo-alegre'), 8.09, -15, .4)
for k, t in enumerate((8.42, 8.80, 9.16)): aire(t + .1, .55, -25 - 2 * k, [(burbujas(k, .02), 0), (voz('ref.whoosh.low', 1, .05, .3, .9), -4)], (-.5 + .5 * k, .5 - .5 * k), .4)
aire(9.93, .52, -6, [(voz('ref.whoosh.heavy', 0, .5, .55), 0), (voz('ref.whoosh.low', 3, .45, .5), -3), (voz('ref.whoosh.stick', 2, .4, .6), -3), (vertido(0, .1), -9)], (0, 0), .72, 2.2, 1.6, .15, 'el título viene a cámara')
# 10-12 · Copiar un enlace.
aire(10.32, .34, -11, [(cuero(1, .4), 0), (voz('ref.cloth.rustle', 1, .3, .4), -4)], (-.4, .4), .45); marca(10.20, 'se marca el enlace', 'entrada')
for i, (l, g) in enumerate(((-.22, 0), (.22, -1.5))):
    pega(voz('ref.keyboard.mechanical', i, .22, .42, .7), 11.0 + .006 * i, -6 + g, .2, l); pega(voz('ref.keyboard.space', i, .24, .4, .7), 11.0 + .003 * i, -10 + g, .2, l)
pega(codex('f4-tecla-dos'), 11.0, -9, .1); pega(cuerpo(0, .3), 11.0, -15, .2); marca(11.0, 'comando C')
pega(burbujas(0, .3), 11.18, -16, .3, largo=.45); aire(11.36, .4, -22, [(vertido(2, 0.), 0), (cuero(0, .05), -2)], (0, 0), .5)
cae(11.42, 12.0, -9, 1)
golpe(12.0, .70, 2, 'la gota da en la ventana', .1, mojado=1)
recuadro(12.32, 4, lado=-.35)
# La gota cuelga: tensión que crece y no se resuelve hasta que se suelta.
aire(13.10, .82, -15, [(cuero(1, .0), 0), (voz('ref.swell.air', 1, .2, .4, .7), -2), (burbujas(2, .0), -4)], (-.35, -.3), .94, 1.6, .6, .3)
pega(glup(0, .5), 13.14, -12, .3, -.35); pega(voz('ref.pop.mouth', 1, .25, .4, .7), 13.14, -17, .3, -.35); marca(13.14, 'la gota se suelta', 'suave')
cae(13.16, 13.5, -11, 0, (-.35, .1))
golpe(13.5, .62, 3, 'guardado', .1, mojado=2.5); pega(cuerpo(3, .5), 13.5, -5, .25, .1); pega(codex('g5-cristal'), 13.5, -20, .3)
aire(13.95, .95, -16, [(vertido(1, .18), 0), (burbujas(0, .3), -3)], (.1, .1), .3, 1.2, 1.5)   # la ficha se llena
recuadro(13.62, 5, lado=.3)
aire(15.22, .75, -15, [(sorbo(.25), 0), (vertido(2, .1), -5)], (.2, 0), .4, 1.4, 1.6); marca(15.1, 'se vacía y sale la portada', 'entrada')
vuelco(16.0, 1, .8, -.8); recuadro(16.40, 6, lado=-.4)
# 18 · La página ha desaparecido: todo cae y se apaga. 19 · La copia: vuelve el aire.
vuelco(18.0, 2, 0, 0, -1, True); pega(trueno(2, .15), 18.02, -17, .6, largo=1.); recuadro(18.26, 7, lado=-.2, nivel=-2)
vuelco(19.0, 3, -.7, .7, 0); pega(codex('g5-cristal'), 19.02, -21, .5); recuadro(19.24, 8, True, 0, nivel=-1)
# 20 · El asistente.
cortina(20.0, 1, -2)
letras = 54
for i in range(letras):   # la petición: un murmullo de teclas, no teclas sueltas
    t = 20.35 + 1.10 * (i + .35 * azar.random()) / letras; v, k = TECLAS[i % 6]
    x = voz(v, k, .30 + .03 * (i % 5), .34, .6); pega(x, t, -20 + 2.5 * np.sin(i * .9) + azar.uniform(-3, 0), .15, azar.uniform(-.5, .5), .02, largo=.07)
aire(20.95, 1.15, -25, [(voz('gesture.typing', 0, .3, .35), 0), (vertido(1, .1), -4)], (-.3, .3), .5, .5, .5); marca(20.35, 'petición', 'entrada')
pega(voz('ref.keyboard.space', 0, .3, .42, .6), 21.60, -10, .2); pega(cuerpo(1, .4), 21.60, -17, .2); marca(21.60, 'se envía')
aire(21.86, .56, -8, [(voz('ref.whoosh.heavy', 0, .5), 0), (voz('ref.whoosh.airy', 0, .5), -2), (codex('g2-aire-a'), -3)], (-.4, .7), .55, 2., 2., .2); marca(21.75, 'entra el panel', 'entrada')
for i, (t, l) in enumerate(((22.25, .25), (22.40, -.05), (22.55, -.35), (24.35, .15), (24.50, -.25))):
    pega(glup(i, .34 + .06 * (i % 3)), t, -8, .35, l); pega(cuerpo(i, .5), t, -20, .2, l); pega(cuero(i, .3), t, -20, .2, l)
    aire(t + .07, .24, -23, [(voz('ref.whoosh.stick', i % 5, .5), 0)], (.5, l), .35); marca(t, 'sale una ficha', 'suave')
for t, d in ((24.0, 1), (26.0, -1)):
    aire(t + .14, .5, -9, [(voz('ref.whoosh.low', 0 if d > 0 else 2, .45), 0), (voz('ref.curtain.draw', 0, .5), -6), (vertido(1, .1), -6), (codex('g3-aire-b'), -4)], (.6 * d, -.4 * d), .38, 1.5, 2.); marca(t, 'el panel se desliza', 'entrada')
recuadro(26.62, 9, True, .2, que='sale el prompt')
# 27,40 · Copiar.
pega(voz('ref.click.mouse', 0, .1, .3, .8), 27.40, -14, .1); pega(codex('g1-clic'), 27.40, -9, .1); golpe(27.40, .78, 4, 'clic en Copiar', .3, mojado=1.5, largo=.9)
recoge(27.77, 0, .2)
vuelco(27.95, 1, .8, -.8, 1)
pega(cuerpo(2, .4), 28.0, -7, .3); pega(chapoteo(2), 28.0, -12, .4); pega(peso(2), 28.0, -5, .4); sub(28.0, -8, 55, .8); marca(28.0, 'entra el navegador')
recuadro(28.34, 10, True, .35, que='sale la página')
for i, t in enumerate((28.72, 29.36)):
    pega(voz('ref.click.trackpad', i, .3, .4), t, -7, .15, .2); pega(cuerpo(i, .4), t, -9, .2); aire(t + .06, .26, -10, [(voz('ref.swish.fast', i, .4), 0), (voz('ref.cloth.rustle', i, .3, .4), -4)], (.4, -.4), .35); marca(t, 'cambia de página', 'suave')
recoge(29.84, 1, .35, -4)
# 30 · Cuatro chorros que bajan, rebotan y se quedan colgando.
cortina(30.0, 2, 0); pega(peso(1), 30.0, -7, .4); sub(30.0, -7, 36.7, 1.)
for tanda, t0 in enumerate((30.0, 31.5)):
    for i in range(4):
        a = t0 + .02 + .05 * i; l = -.75 + .5 * i
        aire(a + .30, .62, -10 - (2 if tanda else 0), [(vertido(i, .05 * i), 0), (tono(codex(['16-chorro-a', '17-chorro-b'][i % 2]), 1.1 + .06 * i), -4), (voz('ref.whoosh.rope', i % 2, .2), -6)], (l, l), .55, 1.5, 1.7, .2)
        pega(fango(i + tanda), a + .36, -13, .3, l); pega(burbujas(i, .1 + .08 * i), a + .55, -21, .4, l, largo=.4)
    marca(t0 + .02, 'bajan los chorros' if not tanda else 'cambian de largo', 'entrada')
golpe(30.82, .80, 5, 'golpe del primer chorro', -.5, largo=.8); golpe(32.32, .80, 6, 'golpe del segundo chorro', -.2, largo=.7)
# 33-35 · El mismo golpe, cada vez con más peso.
for i, t in enumerate((33., 34., 35.)):
    cae(t - .30, t, -20 + 2 * i, i); golpe(t, .84 + .08 * i, 7 + i, ['Sin cuenta', 'Sin nube', 'Sin cuota'][i], sala=.4 + .05 * i, mojado=i, largo=.8)
# 36 · Final.
cortina(36.0, 3, 1)
golpe(36.0, .95, 1, 'final', sala=.6, mojado=1, largo=2.2); pega(cuerpo(3, .5), 36.0, -3, .3); pega(codex('f7-golpe-final'), 36.0, -10, .4); pega(trueno(0, .3), 36.0, -12, .6, sale=.8); sub(36.0, -8, 36.7, 1.8)
aire(36.55, 1.9, -22, [(voz('ref.whoosh.low', 3, .15), 0), (voz('ref.fire.whoosh', 0, .3, .3), -3)], (0, 0), .22, 1.2, 1.4, .5)
for i, t in enumerate((36.8, 37.1)): pega(glup(i, .5 + .12 * i), t, -11, .7, -.1 + .2 * i); pega(voz('ref.tap.fingertip', 0, .4), t, -18, .5); marca(t, 'nombre' if not i else 'dirección', 'suave')
for k in range(5): pega(glup(k, .4 + .1 * k), 37.6 + .33 * k, -27 - k, .9, [-.5, .4, -.2, .6, 0][k])

# ── Suma ──────────────────────────────────────────────────────────────────
habitacion = sala(1.5, 5200, 21); eco = reverbera(filtro(humedo, 140, 'high'), habitacion)
total = grave_mono(seco + eco * .85 + bajos, 140)
total = campana(total, 320, .9, -2.) ; total = campana(total, 3000, .6, 3.5)
total = comprime(total, -12, 2., 4, 120)
sf.write(sys.argv[1], total, R, subtype='FLOAT'); json.dump(MARCAS, open(sys.argv[2], 'w'), ensure_ascii=False, indent=0)
print(len(MARCAS), 'marcas;', len(USADOS), 'voces de Bloodsynth')
