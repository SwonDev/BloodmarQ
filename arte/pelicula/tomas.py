#!/usr/bin/env python3
"""tomas.py es,en,zh [nombres]: graba las tomas de la película con la app de verdad, siempre sobre una copia de una biblioteca de demostración.

BQ_APP: el binario. BQ_BIBLIOTECAS: la carpeta con una biblioteca por idioma. BQ_CASA: una carpeta personal vacía, para que la app no lea la tuya.
BQ_GRABAR: el grabador de ventanas (grabar.swift: «grabar pid segundos salida.mov»). BQ_TOMAS: dónde se dejan.
Se graba de una en una: dos grabaciones a la vez se cuelgan. Las que no se mueven son fotos de la ventana: «rota», «copia» y las tres webs
(«web ir https://opencode.ai», «https://zed.dev» y «https://clayengine.com», con «medida 1500 860»).
Después, prepara.sh corta cada toma para que lo que cuenta caiga en su golpe: el resultado, un segundo después de empezar «busca» y «juego»;
la gota que se suelta, a los 1,4 de «guarda»; las fechas, a los 0,45 de «ficha».
"""
import os, shutil, subprocess, sys, tempfile, time

APP, BIBLIOTECAS, CASA, GRABAR, TOMAS = (os.environ[k] for k in ('BQ_APP', 'BQ_BIBLIOTECAS', 'BQ_CASA', 'BQ_GRABAR', 'BQ_TOMAS'))
BUSCA = {'es': ('escribir con la voz', 'programar un juego en 3D'), 'en': ('talk instead of typing', 'make a video game with AI'), 'zh': ('用说话代替打字', '用 AI 做游戏')}


def teclea(que, idioma):
    return [x for i in range(1, len(que) + 1) for x in ('buscar ' + que[:i], f'espera {105 if idioma == "zh" else 52}')]


def guion(nombre, idioma):
    """Los pasos, lo que se espera antes de grabar y los segundos que se graban."""
    a, b = BUSCA[idioma]
    lista = ['medida 920 570', 'vista mosaico']
    return {
        'busca': (lista + ['espera 2600'] + teclea(a, idioma), 2.2, 8),
        'juego': (lista + ['espera 1200', 'buscar ' + a, 'espera 2500'] + teclea(b, idioma), 3.4, 8),
        'guarda': (lista + ['espera 4200', 'copia https://webkit.org/blog/ WebKit'], 3.2, 13),
        'ficha': (['medida 1200 620', 'vista mosaico', 'espera 3400', 'elige 30'], 2.8, 7),
    }[nombre]


for idioma in sys.argv[1].split(','):
    for nombre in sys.argv[2].split(',') if len(sys.argv) > 2 else ['busca', 'juego', 'guarda', 'ficha']:
        pasos, espera, segundos = guion(nombre, idioma)
        with tempfile.TemporaryDirectory() as d:
            datos = shutil.copytree(f'{BIBLIOTECAS}/{idioma}', f'{d}/datos')
            entorno = {'PATH': os.environ['PATH'], 'TMPDIR': d, 'HOME': CASA, 'CFFIXED_USER_HOME': CASA, 'BLOODMARQ_DATOS': datos, 'BLOODMARQ_ENSAYO': '|'.join(pasos + ['espera 600000'])}
            app = subprocess.Popen([APP], env=entorno)
            try:
                time.sleep(espera)
                subprocess.run([GRABAR, str(app.pid), str(segundos), f'{TOMAS}/crudo-{nombre}-{idioma}.mov'], check=True, timeout=segundos + 20)
            finally:
                app.kill()
                app.wait()
