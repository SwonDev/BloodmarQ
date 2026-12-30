#!/usr/bin/env python3
"""Cuánto gasta BloodmarQ, estado por estado, contando todos sus procesos: la ventana, los ayudantes, WebKit, el motor y la miniapp.

  herramientas/consumo.py programa --datos carpeta [--estados reposo,bajando…] [--segundos 8] [--json salida.json] [--contra antes.json]

`programa` es el binario de la app o su .app. Trabaja con una copia de la biblioteca y una carpeta personal falsa, y al acabar no deja nada. Todos los
estados son unos tres minutos; con --estados se piden solo los que interesen. Pone la ventana delante, así que hay que dejar quieto el Mac. Sale con
error si la app se cierra sola, si algún estado pasa de su tope (TOPES) o, con --contra, si gasta bastante más que la otra vez.

  CPU     de un núcleo, en tanto por ciento.   Minstr/s  instrucciones por segundo: no depende de lo ocupado que esté el Mac.
  desp/s  veces por segundo que despierta al procesador.   GPU  tiempo de gráfica.   mW  energía que macOS le apunta.
"""
import argparse, atexit, ctypes, http.server, json, os, re, shutil, signal, sqlite3, subprocess, sys, tempfile, threading, time
from concurrent.futures import ThreadPoolExecutor

AQUI = os.path.dirname(os.path.abspath(__file__))
# Lo que no debe pasar de aquí, en (CPU %, GPU %, despertares/s, MB). Con margen sobre lo medido en un M5 Max: avisa de un retroceso, no del ruido.
# A la vista la sangre no para, así que en reposo y detrás hay gasto; y el ensayo, por sí solo, ya mantiene la app despierta (18 % tapada).
TOPES = {
    'abrir': (30, 12, 220, 280), 'bajando': (48, 32, 260, 640), 'buscando': (42, 16, 300, 470), 'leyendo': (18, 10, 220, 540),
    'reposo': (32, 14, 110, 480), 'x': (2, .3, 25, 270), 'gota': (12, 9, 90, 460), 'tras gota': (3, 2, 45, 430), 'detras': (32, 14, 110, 480), 'tapada': (1, .3, 28, 230), 'oculta': (1, .3, 28, 230), 'barra': (1, .3, 6, 80),
}
# Fuera de Documentos: una app suelta no puede leer ahí sin que macOS pregunte a la persona, y el motor se quedaría esperando.
PIEZAS = os.environ.get('BLOODMARQ_PIEZAS') or os.path.join(tempfile.gettempdir(), 'bq-consumo-piezas')
COLAS = ['visitas', 'retratos', 'por_copiar', 'por_mirar', 'por_indexar', 'por_ordenar', 'hablas', 'por_fichar']

so = ctypes.CDLL('/usr/lib/libSystem.B.dylib')
class Gasto(ctypes.Structure):
    _fields_ = [('uuid', ctypes.c_uint8 * 16)] + [(n, ctypes.c_uint64) for n in '''user system idle_wk int_wk pageins wired resident footprint start exit
        c_user c_system c_idle c_int c_pageins c_elapsed leido escrito q0 q1 q2 q3 q4 q5 q6 facturado servido logicas pico instr ciclos e_fact e_serv
        pico_i corrible flags p_user p_system p_instr p_ciclos energia p_energia'''.split()] + [('resto', ctypes.c_uint64 * 24)]
class Base(ctypes.Structure): _fields_ = [('n', ctypes.c_uint32), ('d', ctypes.c_uint32)]
base = Base(); so.mach_timebase_info(ctypes.byref(base)); TIC = base.n / base.d / 1e9

def gasto(pid):
    g = Gasto()
    return g if so.proc_pid_rusage(pid, 6, ctypes.byref(g)) == 0 else None

def familia(pid):
    """La app, lo que ha puesto en marcha y lo que macOS pone en marcha para ella, como WebKit."""
    filas = [l.split(None, 2) for l in subprocess.run(['ps', '-axo', 'pid=,ppid=,comm='], capture_output=True, text=True).stdout.splitlines()]
    hijos = {pid}
    for _ in range(6): hijos |= {int(p) for p, pp, _ in filas if int(pp) in hijos}
    return {int(p): os.path.basename(c) for p, _, c in filas if int(p) in hijos or so.responsibility_get_pid_responsible_for_pid(int(p)) == pid}

def grafica(pids):
    x = subprocess.run(['ioreg', '-r', '-c', 'AGXDeviceUserClient', '-l', '-w0'], capture_output=True, text=True).stdout
    t = 0
    for b in x.split('+-o ')[1:]:
        m = re.search(r'"IOUserClientCreator" = "pid (\d+),', b)
        if m and int(m[1]) in pids: t += sum(int(n) for n in re.findall(r'"accumulatedGPUTime"=(\d+)', b))
    return t / 1e9

def foto(pid):
    f = familia(pid)
    return time.time(), {p: (n, g) for p, n in f.items() if (g := gasto(p))}, grafica(set(f))

def entre(a, b):
    """Lo gastado entre dos fotos. Lo que nació y murió por el medio no se ve: de eso solo cuenta lo que su padre recoge."""
    (t0, f0, g0), (t1, f1, g1) = a, b
    dt, cero = t1 - t0, Gasto()
    def va(campos, hijos=()):
        n = 0
        for p, (_, x) in f1.items():
            y = f0[p][1] if p in f0 else cero
            n += sum(getattr(x, c) - getattr(y, c) for c in campos)
            if p in f0: n += sum(getattr(x, c) - getattr(y, c) for c in hijos)
        return n
    quien, despierta = {}, {}
    for p, (n, x) in f1.items():
        quien[n] = quien.get(n, 0) + x.footprint / 1048576; y = f0[p][1] if p in f0 else cero
        despierta[n] = despierta.get(n, 0) + (x.idle_wk + x.int_wk - y.idle_wk - y.int_wk) / dt
    return dict(cpu=100 * va(('user', 'system'), ('c_user', 'c_system')) * TIC / dt, minstr=va(('instr',)) / 1e6 / dt, desp=va(('idle_wk', 'int_wk'), ('c_idle', 'c_int')) / dt,
                gpu=100 * max(0, g1 - g0) / dt, mw=va(('energia',)) / 1e6 / dt, mb=sum(quien.values()), pico=max([x.pico / 1048576 for _, x in f1.values()] or [0]),
                quien={n: f'{round(m)} MB {despierta[n]:.0f}/s' for n, m in sorted(quien.items(), key=lambda x: -x[1])}, segundos=dt, carga=os.getloadavg()[0])

class Aparte(ctypes.Structure): _fields_ = [('x', ctypes.c_void_p)]
def poner(orden, entorno, salida):
    """Como si la abriera Finder: responde ella de sí misma, y así macOS le apunta lo que WebKit hace para ella."""
    at, ac = ctypes.c_void_p(), ctypes.c_void_p()
    so.posix_spawnattr_init(ctypes.byref(at)); so.responsibility_spawnattrs_setdisclaim(ctypes.byref(at), 1)
    so.posix_spawn_file_actions_init(ctypes.byref(ac))
    for n in (1, 2): so.posix_spawn_file_actions_addopen(ctypes.byref(ac), n, salida.encode(), os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
    argv = (ctypes.c_char_p * (len(orden) + 1))(*[o.encode() for o in orden], None)
    env = (ctypes.c_char_p * (len(entorno) + 1))(*[f'{k}={v}'.encode() for k, v in entorno.items()], None)
    pid = ctypes.c_int()
    if (e := so.posix_spawn(ctypes.byref(pid), orden[0].encode(), ctypes.byref(ac), ctypes.byref(at), argv, env)): sys.exit(f'No arranca {orden[0]}: {os.strerror(e)}')
    return pid.value

# Pase lo que pase con la medida, no queda nada abierto.
ABIERTAS = []
@atexit.register
def cerrar_todo():
    for a in list(ABIERTAS): a.cierra()
signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))

class App:
    """La app con su propia copia de la biblioteca. `al_dia` le quita lo que tuviera por visitar, retratar y leer."""
    def __init__(s, m, guion=None, al_dia=True, programa=None, ajustes=(), entorno=()):
        s.dir = tempfile.mkdtemp(prefix='bq-consumo-', dir='/tmp'); shutil.copytree(AQUI + '/../apps/bloodmarq/sonidos', s.dir + '/sonidos'); os.makedirs(s.dir + '/casa/Library/Caches')  # sin ella, Metal lo recompila todo en cada arranque
        subprocess.run(['cp', '-Rc', m.al_dia if al_dia else m.datos, s.dir + '/d'], check=True)
        c = sqlite3.connect(s.dir + '/d/biblioteca.sqlite')
        for k, v in ajustes: c.execute('INSERT OR REPLACE INTO ajustes VALUES(?,?)', (k, v))
        c.commit(); c.close()
        e = {k: os.environ[k] for k in ('PATH', 'TMPDIR', 'USER', 'LANG', 'LOGNAME') if k in os.environ}
        # Una carpeta de modelos que no es la de la biblioteca: así un ensayo usa los que haya, pero no descarga ninguno.
        e |= {'HOME': s.dir + '/casa', 'BLOODMARQ_DATOS': s.dir + '/d', 'BLOODMARQ_SONIDOS': s.dir + '/sonidos', 'BLOODMARQ_PIEZAS': PIEZAS, 'MODELOS_LOCALES': os.environ.get('CONSUMO_MODELOS', s.dir + '/modelos')} | dict(entorno)
        if guion: e['BLOODMARQ_ENSAYO'] = guion
        s.salida = s.dir + '/salida'; s.nace = time.time(); s.pid = poner(m.jaula + [programa or m.programa], e, s.salida); s.ayuda = None; ABIERTAS.append(s)
    def pone(s, m, como):
        """Deja la ventana delante, detrás, tapada u oculta."""
        if s.ayuda: s.ayuda.kill(); s.ayuda.wait(); s.ayuda = None
        if como in ('detras', 'tapa'): s.ayuda = subprocess.Popen([m.ventana, como, str(s.pid)]); return
        for _ in range(8):
            if subprocess.run([m.ventana, como, str(s.pid)], capture_output=True, text=True).stdout.strip() == 'si': return
            time.sleep(.3)
        print(f'  aviso: la ventana no se ha puesto «{como}»', file=sys.stderr)
    def mide(s, segundos):
        a = foto(s.pid); time.sleep(segundos); return entre(a, foto(s.pid))
    def cierra(s):
        if s in ABIERTAS: ABIERTAS.remove(s)
        if s.ayuda: s.ayuda.kill(); s.ayuda.wait()
        f = familia(s.pid)
        for p in f:
            try: os.kill(p, 9)
            except OSError: pass
        try: os.waitpid(s.pid, 0)
        except OSError: pass
        for _ in range(20):
            shutil.rmtree(s.dir, ignore_errors=True)
            if not os.path.exists(s.dir): return
            time.sleep(.2)

def poner_al_dia(m):
    """Una copia ya abierta por esta versión y sin nada pendiente de visitar, retratar ni leer: lo que gasta quieta es solo suyo."""
    m.al_dia = m.datos; a = App(m); time.sleep(14 if os.path.getsize(m.datos + '/biblioteca.sqlite') > 2e7 else 5); os.kill(a.pid, 9); os.waitpid(a.pid, 0)
    m.al_dia = tempfile.mkdtemp(prefix='bq-consumo-dia-', dir='/tmp') + '/d'; shutil.move(a.dir + '/d', m.al_dia); a.cierra()
    atexit.register(shutil.rmtree, os.path.dirname(m.al_dia), True)  # también si se corta a medias
    c = sqlite3.connect(m.al_dia + '/biblioteca.sqlite')
    for t in COLAS:
        try: c.execute(f'DELETE FROM {t}')
        except sqlite3.Error: pass
    t = int(time.time() * 1000)
    c.execute("INSERT OR REPLACE INTO iconos SELECT DISTINCT site, ?, 64 FROM bookmarks", (t,)); c.execute('INSERT OR REPLACE INTO salud(id, mirada) SELECT id, ? FROM bookmarks', (t,))
    # Lo que nunca se intentó se vuelve a pedir en cada apertura: se da por intentado.
    for q in ('INSERT OR IGNORE INTO vectores(id, sello, v) SELECT id, 1 << 60, (SELECT v FROM vectores LIMIT 1) FROM bookmarks', 'UPDATE vectores SET sello = 1 << 60',
              'INSERT OR IGNORE INTO partidos(id, sello, huella) SELECT id, sello, 0 FROM vectores', 'INSERT OR IGNORE INTO portadas(id, w, h) SELECT id, 0, 0 FROM bookmarks', 'UPDATE x_posts SET falta = 0', "INSERT OR REPLACE INTO ajustes VALUES('dibujos_repaso', 'si')"):
        try: c.execute(q)
        except sqlite3.Error: pass
    # Leer imágenes con Vision se estrena una vez por versión, y dura un minuto.
    x = os.stat(m.programa); c.execute("INSERT OR REPLACE INTO ajustes VALUES('vision', ?)", (f'{x.st_size}-{x.st_mtime_ns}',)); c.commit(); c.close()

def delante(m, a): return subprocess.run([m.ventana, 'mira', str(a.pid)], capture_output=True, text=True).stdout.strip() == 'delante'

def usando(m, paso, nombre):
    """Un gesto repetido, como lo haría una persona, sin que el guion pinte nada por su cuenta. Si otra app se pone delante no vale: se repite."""
    for _ in range(3):
        a = App(m, paso); time.sleep(3.5); a.pone(m, 'delante'); time.sleep(.5)
        r = a.mide(m.segundos); r['delante'] = delante(m, a); a.cierra()
        if r['delante']: break
    m.apunta(nombre, r)

def quieta(m):
    a = App(m); a.pone(m, 'delante'); time.sleep(max(0, 6 - (time.time() - a.nace)))
    r = entre((a.nace, {}, 0), foto(a.pid)); m.apunta('abrir', r)
    return a

def reposos(m, a):
    # La sangre se remansa a los quince segundos de no tocar nada, y macOS suelta un poco después la memoria de la gráfica.
    a.pone(m, 'delante'); time.sleep(max(4, 24 - (time.time() - a.nace)))
    for nombre, como in [('reposo', 'delante'), ('detras', 'detras'), ('tapada', 'tapa'), ('oculta', 'oculta')]:
        if como != 'delante': a.pone(m, como); time.sleep(4)
        if nombre in m.estados: m.apunta(nombre, a.mide(m.segundos))
        # Una gota que cuelga la miniapp: mientras se estira, y cuando ya ha caído y no debe quedar nada moviéndose.
        if nombre == 'reposo' and 'gota' in m.estados:
            c = sqlite3.connect(a.dir + '/d/biblioteca.sqlite', timeout=5)
            c.execute("INSERT INTO gotas(clave, que, url, titulo, total, queda, nacida) VALUES('gota', 'enlace', 'https://gota.invalid/pan', 'Pan', 5000, 5000, ?)", (int(time.time() * 1000),)); c.commit(); c.close()
            time.sleep(1.2); g = a.mide(3); g['delante'] = delante(m, a); m.apunta('gota', g); time.sleep(12); m.apunta('tras gota', a.mide(m.segundos))
    a.cierra()

def en_x(m):
    """La sección de X, quieta y a la vista: tiene que costar lo mismo que la biblioteca."""
    a = App(m, 'x|reposo'); a.pone(m, 'delante'); time.sleep(max(4, 24 - (time.time() - a.nace)))
    r = a.mide(m.segundos); r['delante'] = delante(m, a); m.apunta('x', r); a.cierra()

PAGINA = ('<!doctype html><meta charset=utf-8><title>Pan %s</title><h1>Pan de masa madre</h1><form><input name=a><textarea></textarea></form>' + '<p>' + 'Harina, agua, sal y tiempo. ' * 60)
def en_web(m):
    """El navegador con tres pestañas y una página quieta a la vista; después, detrás y oculta; y otra vez dentro de la ventana. La página la sirve este mismo programa."""
    class Sirve(http.server.BaseHTTPRequestHandler):
        def do_GET(s): d = (PAGINA % s.path[1:]).encode(); s.send_response(200); s.send_header('Content-Type', 'text/html'); s.send_header('Content-Length', str(len(d))); s.end_headers(); s.wfile.write(d)
        def log_message(s, *_): pass
    h = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Sirve); threading.Thread(target=h.serve_forever, daemon=True).start(); u = f'http://127.0.0.1:{h.server_port}'
    for sitio, casos in [('', [('web', 'delante'), ('web detras', 'detras'), ('web oculta', 'oculta')]), ('iman dentro|', [('web dentro', 'delante')])]:
        if not any(n in m.estados for n, _ in casos): continue
        a = App(m, f'{sitio}web ir {u}/1|espera 900|web atajo t|web ir {u}/2|espera 900|web atajo t|web ir {u}/3|espera 1500|reposo'); a.pone(m, 'delante'); time.sleep(max(4, 26 - (time.time() - a.nace)))
        for nombre, como in casos:
            if como != 'delante': a.pone(m, como); time.sleep(4)
            if nombre in m.estados: m.apunta(nombre, a.mide(m.segundos))
        a.cierra()
    h.shutdown()

def fondo(m, nombre='fondo', guion=None):
    """Con lo pendiente por hacer: cada cosa que llega vuelve a leer lo que se está viendo."""
    a = App(m, guion, al_dia=False); a.pone(m, 'delante'); time.sleep(max(0, 14 - (time.time() - a.nace)))
    m.apunta(nombre, a.mide(max(12, m.segundos))); a.cierra()

def barra(m):
    if not m.barra: return
    a = App(m, programa=m.barra, ajustes=[('barra_sesion', 'no')]); time.sleep(5); m.apunta('barra', a.mide(m.segundos * 2)); a.cierra()

def tabla(r, contra=None):
    print(f'{"estado":<11}{"CPU %":>8}{"Minstr/s":>10}{"desp/s":>8}{"GPU %":>8}{"mW":>7}{"MB":>7}   quién ocupa')
    for n, x in r.items():
        print(f'{n:<11}{x["cpu"]:>8.2f}{x["minstr"]:>10.1f}{x["desp"]:>8.1f}{x["gpu"]:>8.2f}{x["mw"]:>7.0f}{x["mb"]:>7.0f}   ' + ', '.join(f'{k} {v}' for k, v in list(x['quien'].items())[:5]) + ('' if x.get('delante', True) else '   (perdió el foco)'))
        if contra and n in contra: y = contra[n]; print(f'{"  antes":<11}{y["cpu"]:>8.2f}{y["minstr"]:>10.1f}{y["desp"]:>8.1f}{y["gpu"]:>8.2f}{y["mw"]:>7.0f}{y["mb"]:>7.0f}')

ESTADOS = ['abrir', 'bajando', 'buscando', 'leyendo', 'reposo', 'gota', 'tras gota', 'detras', 'tapada', 'oculta', 'x', 'web', 'web detras', 'web oculta', 'web dentro', 'fondo', 'fondo x', 'barra']

def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('programa'); p.add_argument('--datos', required=True, help='una biblioteca de prueba; se trabaja con una copia'); p.add_argument('--estados', default=','.join(ESTADOS))
    p.add_argument('--segundos', type=float, default=8); p.add_argument('--json'); p.add_argument('--contra'); p.add_argument('--barra')
    p.add_argument('--sin-red', action='store_true', help='que la app no pueda salir a internet')
    m = p.parse_args(); m.estados = m.estados.split(','); m.jaula = ['/usr/bin/sandbox-exec', '-p', '(version 1)(allow default)(deny network-outbound (remote ip "*:*"))'] if m.sin_red else []; m.programa = os.path.abspath(m.programa)
    if m.programa.endswith('.app'):
        m.barra = m.barra or os.path.join(m.programa, 'Contents/Library/LoginItems/BloodmarQ Barra.app/Contents/MacOS/BloodmarQ Barra'); m.programa += '/Contents/MacOS/BloodmarQ'
    m.ventana = os.path.join(tempfile.gettempdir(), 'bq-consumo-ventana'); f = os.path.join(AQUI, 'ventana.swift')
    if not os.path.exists(m.ventana) or os.path.getmtime(m.ventana) < os.path.getmtime(f): subprocess.run(['swiftc', '-O', '-suppress-warnings', f, '-o', m.ventana], check=True)
    if 'BLOODMARQ_PIEZAS' not in os.environ:
        shutil.rmtree(PIEZAS, ignore_errors=True); subprocess.run(['cp', '-Rc', os.path.realpath(os.path.join(AQUI, '../.tools/motor')), PIEZAS], check=True)
    poner_al_dia(m); r = {}
    def apunta(n, x): r[n] = x
    m.apunta = apunta
    ids = [i for i, in sqlite3.connect(f'file:{m.datos}/biblioteca.sqlite?mode=ro', uri=True).execute("SELECT id FROM bookmarks WHERE deleted_ms = 0 ORDER BY length(body) DESC LIMIT 3")]
    quieto = any(e in m.estados for e in ('abrir', 'reposo', 'gota', 'detras', 'tapada', 'oculta'))
    with ThreadPoolExecutor(2) as aparte:
        # La miniapp no usa la pantalla: se mide mientras lo demás.
        b = aparte.submit(barra, m) if 'barra' in m.estados else None
        a = quieta(m) if quieto else None
        n = int(m.segundos + 16)
        for e, g in {'bajando': 'espera 3000|' + '|'.join(['rodar 60|espera 16'] * 70 * 3 + ['rodar -60|espera 16'] * 70 * 3) + '|' + '|'.join(['rodar 60|espera 16'] * 400),
                     'buscando': 'espera 3000|' + '|'.join('busca ' + 'pan casero'[:k % 10 + 1] + '|espera 160' for k in range(n * 6)),
                     'leyendo': f'espera 1500|leer {ids[0]}|espera 900000'}.items():
            if e in m.estados: usando(m, g, e)
        if a: reposos(m, a)
        if 'x' in m.estados: en_x(m)
        if any(e.startswith('web') for e in m.estados): en_web(m)
        if 'fondo' in m.estados: fondo(m)
        if 'fondo x' in m.estados: fondo(m, 'fondo x', 'x|reposo')
        if b: b.result()
    shutil.rmtree(os.path.dirname(m.al_dia), ignore_errors=True); r = {e: r[e] for e in ESTADOS if e in r}
    antes = json.load(open(m.contra)) if m.contra else {}
    tabla(r, antes)
    if m.json: json.dump(r, open(m.json, 'w'), indent=1)
    mal = []
    for e, x in r.items():
        if x['mb'] < 1: mal.append(f'{e}: la app se ha cerrado sola'); continue
        for campo, tope, que in zip(('cpu', 'gpu', 'desp', 'mb'), TOPES.get(e, ()), ('% de CPU', '% de GPU', 'despertares/s', 'MB')):
            if x[campo] > tope: mal.append(f'{e}: {x[campo]:.1f} {que}, y el tope es {tope}')
        if e in antes:
            for campo, margen, suelo in (('minstr', 1.25, 15), ('gpu', 1.3, .5), ('desp', 1.4, 8), ('mb', 1.15, 15)):
                if x[campo] > antes[e][campo] * margen + suelo: mal.append(f'{e}: {campo} ha pasado de {antes[e][campo]:.1f} a {x[campo]:.1f}')
    for x in mal: print('EMPEORA ·', x)
    return 1 if mal else 0

if __name__ == '__main__': sys.exit(main())
