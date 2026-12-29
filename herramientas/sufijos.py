#!/usr/bin/env python3
"""Hace pkg/claves/sufijos.blood con la lista pública de sufijos de Mozilla.  Uso: sufijos.py lista.dat
La lista se baja de https://publicsuffix.org/list/public_suffix_list.dat. Se quitan los comentarios y las reglas de una sola palabra («com», «es»): sin
ellas, la regla por defecto dice lo mismo. No se pierde nada más. Los nombres con letras de fuera del ASCII van en su forma xn--."""
import sys, unicodedata
crudo = open(sys.argv[1], encoding='utf-8').read()
version = next(l.split('VERSION: ')[1] for l in crudo.splitlines() if 'VERSION: ' in l)
def ascii_de(p): return p if p.isascii() else 'xn--' + unicodedata.normalize('NFC', p.lower()).encode('punycode').decode()
reglas = set()
for l in crudo.splitlines():
    l = l.split()[0] if l.strip() else ''
    if not l or l.startswith('//'): continue
    signo = '!' if l[0] == '!' else ''
    r = signo + '.'.join(ascii_de(p) for p in l[len(signo):].split('.'))
    if '.' in r: reglas.add(r)
assert all(set(r) <= set('abcdefghijklmnopqrstuvwxyz0123456789-.*!') for r in reglas)
with open('pkg/claves/sufijos.blood', 'w') as f:
    f.write(f'''// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0. If a copy of the MPL was not distributed with this file, You can
// obtain one at https://mozilla.org/MPL/2.0/.
/// La lista pública de sufijos de Mozilla (https://publicsuffix.org), versión {version}, hecha con herramientas/sufijos.py. Una regla por
/// renglón, en orden. Faltan las de una sola palabra, que dicen lo mismo que no tener ninguna.
namespace claves

priv const SUFIJOS: str = "\\n{chr(92) + 'n'}"
'''.replace('"\\n\\n"', '"\\n' + '\\n'.join(sorted(reglas)) + '\\n"'))
print(len(reglas), 'reglas')
