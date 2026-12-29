#!/usr/bin/env python3
"""tomas.py nombre-formato…: graba las tomas de la película con la app de verdad, siempre sobre copias de bibliotecas de demostración.

El formato es «h» (para 16:9) o «v» (para 4:5). La ventana se graba pequeña, para que entera en pantalla se lea: las medidas están en MEDIDA.
BQ_APP: el binario. BQ_BIBLIOTECAS: la carpeta con «ola.dia» (la de partida), «fuji.dia» (con el Fuji rojo ya guardado),
«conv.dia» (además, con la conversación del proyecto) y «copia.dia» (con la copia permanente hecha y la página dada por desaparecida).
BQ_PIEZAS: la carpeta con los motores. BQ_GRABAR: el grabador de ventanas («grabar pid segundos salida.mov»). BQ_FOTO: el que hace una foto («foto pid salida.png»). BQ_TOMAS: dónde se dejan.
«sinred» corre en un cajón de arena que solo deja hablar con este Mac. «fuera» y «copia» son fotos: WebKit deja la página en blanco mientras se graba.
"""
import os, shutil, sqlite3, subprocess, sys, time

APP, BIBLIOTECAS, PIEZAS, GRABAR, FOTO, P = (os.environ[k] for k in ('BQ_APP', 'BQ_BIBLIOTECAS', 'BQ_PIEZAS', 'BQ_GRABAR', 'BQ_FOTO', 'BQ_TOMAS'))
FUJI = 'https://es.wikipedia.org/wiki/Fuji_rojo'
PIDE = 'Una web de Hokusai: junta lo mío, busca imágenes libres y dame el prompt'
SIN_RED = '(version 1)(allow default)(deny network-outbound (remote ip "*:*"))(allow network-outbound (remote ip "localhost:*"))(allow network-outbound (remote unix-socket))'

def teclea(t, cmd, ms=50):
    return [x for i in range(1, len(t) + 1) for x in (f'{cmd}{t[:i]}', f'espera {ms}')]

AZUL = 'el azul que salió por error'
LIBRE = 'https://commons.wikimedia.org/wiki/File:The_Great_Wave_off_Kanagawa.jpg'
# Cuánto hay que subir en la conversación para ver lo que ya tienes, y cuánto bajar luego hasta el encargo.
RUEDA = {'h': (2200, 1000), 'v': (1700, 900)}
# Lo que se lee en un lateral pide la ventana ancha en 16:9, y en 4:5 la estrecha, donde el lateral ocupa todo el panel.
LATERAL = {'h': '1200 620', 'v': '720 720'}
LISTA = {'h': '920 570', 'v': '880 720'}
# La petición tiene que caber entera en su campo.
PETICION = {'h': '920 570', 'v': '920 720'}
ANCHA = {'h': '1200 720', 'v': '1200 720'}

# nombre: (biblioteca, ventana, pasos, segundos, orden de la lista, si se ordena y resume sola). Con «foto» en vez de segundos, una foto a los tantos segundos.
T = {
    'busca': ('ola', LISTA, ['espera 1500'] + teclea('la ola japonesa', 'buscar ') + ['espera 20000'], 12, '1', 'no'),
    'azul': ('ola', LISTA, ['buscar la ola japonesa', 'espera 3000', f'buscar {AZUL}', 'espera 20000'], 14, '1', 'no'),
    'guarda': ('ola', LISTA, ['espera 1500', FUJI, 'espera 60000'], 24, '3', 'si'),
    'ficha': ('fuji', LATERAL, ['espera 1500', 'primero', 'espera 60000'], 9, '3', 'no'),
    # La página dada por desaparecida, y su copia abierta.
    'rota': ('copia', ANCHA, ['espera 1000', 'primero', 'espera 60000'], 9, '3', 'no'),
    'copia': ('copia', ANCHA, ['espera 1000', 'primero', 'espera 1500', 'ver copia', 'espera 60000'], ('foto', 13), '3', 'no'),
    'pide': ('fuji', PETICION, ['espera 1200'] + teclea(PIDE, 'escribe ', 26) + ['espera 300000'], 14, '3', 'no'),
    'proyecto': ('fuji', LATERAL, ['espera 1200'] + teclea(PIDE, 'escribe ', 26) + ['espera 500', PIDE, 'espera 300000'], 150, '3', 'no'),
    # La conversación que dejó «proyecto», parada a parada, y la página que abrió el asistente.
    'charla': ('conv', LATERAL, ['modelos', 'modelos', 'espera 900', 'SUBE', 'espera 5000', 'BAJA', 'espera 5000', 'rodar charla -9000', 'espera 60000'], 18, '3', 'no'),
    'fuera': ('conv', LISTA, ['espera 900', 'abre ' + LIBRE, 'espera 60000'], ('foto', 16), '3', 'no'),
    'sinred': ('fuji', LATERAL, ['espera 1200', '¿Quién pintó la gran ola?', 'espera 90000'], 45, '3', 'no'),
}

def toma(cual, veces=0):
    n, f = cual.split('-')
    de, ventana, guion, seg, orden, solo = T[n]
    d = f'{P}/d_{cual}'
    shutil.rmtree(d, ignore_errors=True)
    shutil.copytree(f'{BIBLIOTECAS}/{de}.dia', d)
    c = sqlite3.connect(d + '/biblioteca.sqlite')
    c.executemany('insert into ajustes values(?,?) on conflict(clave) do update set valor=excluded.valor', [('enriquecer', solo), ('ordenar', solo), ('orden', orden), ('capturar', 'no'), ('permisos', ''), ('modelo', ''), ('vista', 'tarjetas')])
    c.commit(); c.close()
    pasos = [{'SUBE': f'rodar charla -{RUEDA[f][0]}', 'BAJA': f'rodar charla {RUEDA[f][1]}'}.get(x, x) for x in guion]
    e = dict(os.environ, BLOODMARQ_DATOS=d, BLOODMARQ_ENSAYO='|'.join([f'medida {ventana[f]}', 'vista tarjetas', 'espera 1500'] + pasos), BLOODMARQ_PIEZAS=PIEZAS)
    p = subprocess.Popen((['sandbox-exec', '-p', SIN_RED] if n == 'sinred' else []) + [APP], env=e, stdout=subprocess.DEVNULL, stderr=open(f'{P}/{cual}.log', 'w'))
    if isinstance(seg, tuple):
        time.sleep(seg[1]); subprocess.run([FOTO, str(p.pid), f'{P}/{cual}.png']); p.kill(); p.wait()
        shutil.rmtree(d, ignore_errors=True)
        return print(cual, 'foto', flush=True)
    time.sleep(.6)
    quien = f'tell application "System Events" to tell (first process whose unix id is {p.pid}) to'
    subprocess.run(['osascript', '-e', f'{quien} set frontmost to true'], capture_output=True)
    # Asoma por la esquina: si otra ventana la tapara del todo, macOS la frenaría a un fotograma por segundo.
    subprocess.run(['osascript', '-e', f'{quien} set position of window 1 to {{{720 if f == "h" else 1110}, {440 if f == "h" else 370}}}'], capture_output=True)
    time.sleep(.3)
    # A veces el grabador se queda esperando y no llega a escribir nada: se nota enseguida y se repite la toma.
    salida = f'{P}/{cual}.mov'
    if os.path.exists(salida): os.remove(salida)
    g = subprocess.Popen([GRABAR, str(p.pid), str(seg), salida], stdout=subprocess.PIPE, text=True)
    time.sleep(3.5)
    if not os.path.exists(salida) or not os.path.getsize(salida):
        g.kill(); p.kill()
        print(cual, 'se repite', flush=True)
        return veces < 3 and toma(cual, veces + 1)
    try: r = g.communicate(timeout=seg + 15)[0].strip()
    except subprocess.TimeoutExpired: g.kill(); r = 'no ha terminado'
    p.kill(); p.wait()
    shutil.rmtree(d, ignore_errors=True)
    print(cual, r, flush=True)

for n in sys.argv[1:]: toma(n)
