#!/bin/sh
# Genera empaquetado/BloodmarQ.icns desde el dibujo vectorial.  Uso: empaquetado/icono.sh
# El dibujo sale de herramientas/icono_svg.py; se puede retocar BloodmarQ.svg a mano.
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
swiftc -O herramientas/svgpng.swift -o "$T/svgpng"
"$T/svgpng" empaquetado/BloodmarQ.svg "$T/icono.png" 1024
mkdir "$T/B.iconset"
for n in 16 32 128 256 512; do
  sips -z $n $n "$T/icono.png" --out "$T/B.iconset/icon_${n}x${n}.png" >/dev/null
  sips -z $((n*2)) $((n*2)) "$T/icono.png" --out "$T/B.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$T/B.iconset" -o empaquetado/BloodmarQ.icns
cp "$T/icono.png" empaquetado/icono.png
