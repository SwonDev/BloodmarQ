#!/usr/bin/env python3
"""Escribe apps/bloodmarq/catalogo.blood a partir de catalogo.json, donde cada texto en español lleva su inglés y su chino.
`{}` es un hueco; si el orden cambia de un idioma a otro, se numeran: `{1}`, `{2}`…
Lo que ha escrito la persona no se traduce. Lo que va entre «» se da por suyo; para lo demás, el tercer texto dice qué hay en cada hueco, una letra por hueco:
`=` algo suyo o un nombre propio, `#` una cantidad (empieza por cifra), `@` una colección suya o un sitio de la app, `.` texto de la app, que se traduce.   Uso: python3 herramientas/catalogo.py"""
import json, re
from pathlib import Path

AQUI = Path(__file__).resolve().parent
textos = json.loads((AQUI / "catalogo.json").read_text())

fijos, moldes = [], []
for es, (en, zh, *mas) in textos.items():
    trozos = es.split("{}")[:-1]
    tipos = mas[0] if mas else "".join("=" if t.endswith("«") else "." for t in trozos)
    assert len(tipos) == len(trozos) and set(tipos) <= set("=#@."), f"No cuadra lo que va en cada hueco: {es!r} → {tipos!r}"
    for t in (en, zh):
        assert len(re.findall(r"\{\d?\}", t)) == es.count("{}"), f"No cuadran los huecos: {es!r} → {t!r}"
        assert not (re.search(r"\{\d\}", t) and "{}" in t), f"Huecos numerados y sin numerar a la vez: {t!r}"
    (moldes if "{}" in es else fijos).append((es, en, zh, tipos) if "{}" in es else (es, en, zh))
fijos.sort(key=lambda x: x[0].encode())  # se busca por bisección
moldes.sort(key=lambda x: (x[0].startswith("{}"), -len(x[0].replace("{}", ""))))  # el más concreto, antes
moldes = [(len(x[0].split("{}")[0].encode()), *x) for x in moldes]  # delante, dónde está su primer hueco: se descartan cientos por cada texto que se pinta


def cita(s):
    return str(s) if isinstance(s, int) else '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("$", "\\$") + '"'


sale = "/// Los textos de la app en inglés y chino, por orden para buscarlos rápido. Lo escribe `herramientas/catalogo.py`.\nnamespace bloodmarq\n\n"
for nombre, lista in (("CATALOGO", fijos), ("MOLDES", moldes)):
    sale += f"const {nombre}: [({'u64, ' if lista is moldes else ''}str, str, str{', str' if lista is moldes else ''}); {len(lista)}] = [\n"
    sale += "".join(f"    ({', '.join(map(cita, x))})\n" for x in lista) + "]\n\n"
(AQUI.parent / "apps/bloodmarq/catalogo.blood").write_text(sale.rstrip() + "\n")
print(len(fijos), "textos y", len(moldes), "con huecos")
