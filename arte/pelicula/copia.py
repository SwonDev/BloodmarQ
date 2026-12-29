#!/usr/bin/env python3
"""copia.py conv.dia copia.dia: hace con la app la copia permanente del Fuji rojo y da la página por desaparecida.

La copia es la que hace la app, con su botón. Lo único puesto a mano es que el sitio ya no la tiene, porque Wikipedia la sigue teniendo.
BQ_APP: el binario. BQ_PIEZAS: la carpeta con los motores."""
import os, shutil, sqlite3, subprocess, sys, time
de, a = sys.argv[1:3]
shutil.copytree(de, a)
base = a + '/biblioteca.sqlite'
c = sqlite3.connect(base)
c.executemany('insert into ajustes values(?,?) on conflict(clave) do update set valor=excluded.valor', [('capturar', 'no'), ('enriquecer', 'no'), ('ordenar', 'no'), ('orden', '3'), ('modelo', '')])
c.commit()
(fuji,) = c.execute("select id from bookmarks where url like '%/Fuji_rojo'").fetchone()
e = dict(os.environ, BLOODMARQ_DATOS=a, BLOODMARQ_PIEZAS=os.environ['BQ_PIEZAS'], BLOODMARQ_ENSAYO='medida 880 560|espera 1500|primero|espera 500|otra copia|espera 200000')
p = subprocess.Popen([os.environ['BQ_APP']], env=e, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
fin, hechas = time.time() + 90, 0
while time.time() < fin and not hechas:
    time.sleep(2)
    (hechas,) = c.execute('select count(*) from page_copies where bookmark=?', (fuji,)).fetchone()
time.sleep(2); p.terminate(); p.wait()
if not hechas: sys.exit('la copia no ha llegado a hacerse')
c.execute("update bookmarks set health='rota' where id=?", (fuji,))
c.execute('insert into salud values(?,?,3) on conflict(id) do update set mirada=excluded.mirada', (fuji, int(time.time() * 1000)))
c.commit()
print('copia hecha')
