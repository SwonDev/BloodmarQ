#!/usr/bin/env python3
"""cifras.py salida.json: mide las cuatro apps en este Mac y deja las medianas que usan la película y el repositorio.

Apertura: de lanzar el proceso a ver su ventana. Una pasada previa que no cuenta y diez intercaladas, app por app.
Memoria: la huella física de todos los procesos de la app a los 24 segundos de abrirla, sin tocar nada. Cinco pasadas, una app cada vez.
Cada app arranca con una carpeta de usuario propia que solo ella usa, así que está recién instalada y vacía.
CIFRAS_APPS: carpeta con BloodmarQ.app, raindrop/, reader/ y obsidian/. CIFRAS_MEDIDA: el medidor («medida ejecutable segundos [args]»).
"""
import datetime, glob, json, os, plistlib, re, statistics, subprocess, sys

A, MEDIDA = os.environ['CIFRAS_APPS'], os.environ['CIFRAS_MEDIDA']
APPS = {'BloodmarQ': f'{A}/BloodmarQ.app', **{n: glob.glob(f'{A}/{n.lower()}/*.app')[0] for n in ('Raindrop', 'Reader', 'Obsidian')}}
info = lambda n: plistlib.load(open(APPS[n] + '/Contents/Info.plist', 'rb'))

def una(n, seg):
    casa = f'{A}/casa-{n.lower()}'
    os.makedirs(casa + '/Library', exist_ok=True); os.makedirs(casa + '/datos', exist_ok=True)
    e = dict(os.environ); args = []
    if n == 'BloodmarQ': e['BLOODMARQ_DATOS'] = casa + '/datos'
    elif n == 'Reader': e.update(HOME=casa, CFFIXED_USER_HOME=casa)
    else: e['HOME'] = casa; args = [f'--user-data-dir={casa}/datos']
    s = subprocess.run([MEDIDA, f"{APPS[n]}/Contents/MacOS/{info(n)['CFBundleExecutable']}", str(seg)] + args, env=e, capture_output=True, text=True).stdout
    v, m = re.search(r'ventana (\S+) s \| memoria (\d+) MB', s).groups()
    return float(v), int(m)

guarda = sys.argv[1]
d = json.load(open(guarda)) if os.path.exists(guarda) else {}
que = sys.argv[2]
if que == 'apertura':
    r = {n: [] for n in APPS}
    for k in range(11):
        for n in APPS:
            v = una(n, .3)[0]
            if k: r[n].append(v)
    d['apertura_s'] = {n: {'mediana': round(statistics.median(v), 2), 'pasadas': v} for n, v in r.items()}
else:
    r = {n: d.get('memoria_mb', {}).get(n, {}).get('pasadas', []) for n in APPS}
    for n in APPS: r[n].append(una(n, 24)[1])
    d['memoria_mb'] = {n: {'mediana': round(statistics.median(v)), 'pasadas': v} for n, v in r.items()}
sal = lambda *c: subprocess.run(c, capture_output=True, text=True).stdout.strip()
d.update(fecha=datetime.date.today().isoformat(), equipo=sal('sysctl', '-n', 'machdep.cpu.brand_string') + ', macOS ' + sal('sw_vers', '-productVersion'),
         versiones={n: info(n)['CFBundleShortVersionString'] for n in APPS})
json.dump(d, open(guarda, 'w'), ensure_ascii=False, indent=2)
print(json.dumps({k: {n: x['mediana'] for n, x in d[k].items()} for k in ('apertura_s', 'memoria_mb') if k in d}, ensure_ascii=False))
